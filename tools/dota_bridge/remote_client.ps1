<#
.SYNOPSIS
    PowerShell 5.1 remote client for Winter Coop Autonomous Dota 2 Test Bridge (WcDotaBridge).
.DESCRIPTION
    Supports all bridge endpoints over Tailscale/localhost using System.Net.HttpWebRequest so
    exact HTTP statuses (202/401/403/409/423/503), custom headers (X-WC-Capture-Tier), and
    raw binary JPEG/PNG frames are handled cleanly with zero external dependencies.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$BaseUrl,
    [string]$Token = "",
    [string]$TokenFile = "",
    [string]$AgentId = "remote_agent",
    [string]$LeaseId = "",
    [string]$TicketId = "",
    [string]$Purpose = "winter_coop_test",
    [int]$TtlSec = 120,
    [int]$WaitSec = 0,
    [int]$ExtendSec = 120,

    [Parameter(Mandatory = $true)]
    [ValidateSet(
        "health", "status",
        "lease_acquire", "lease_heartbeat", "lease_release", "lease_status",
        "launch", "stop", "restart",
        "console", "logs", "capture", "burst",
        "move", "click", "key", "hold",
        "run_start", "run_finish", "run_list", "run_download",
        "pilot_drow_g2", "kill"
    )]
    [string]$Action,

    # Launch / Console / Logs
    [string]$Addon = "winter_coop",
    [string]$Map = "winter_coliseum",
    [int]$Width = 1280,
    [int]$Height = 720,
    [int]$NetconPort = 0,
    [string]$AutotestCase = "",
    [switch]$SvCheats,
    [double]$HostTimescale = 0,
    [string[]]$ExtraFlags = @(),
    [string]$Command = "",
    [int]$TimeoutMs = 400,
    [long]$SinceOffset = 0,
    [int]$MaxBytes = 65536,
    [string]$Filter = "",

    # Capture / Burst / Run Artifacts
    [string]$CaptureMode = "auto",
    [string]$CaptureFormat = "jpeg",
    [int]$Quality = 82,
    [int]$BurstCount = 6,
    [int]$BurstIntervalMs = 350,
    [string]$FramePrefix = "burst",
    [switch]$NoSheet,
    [switch]$SkipLaunch,
    [string]$RunId = "",
    [string]$FrameName = "",
    [string]$Outcome = "completed",
    [string]$Summary = "",
    [string]$OutDir = "",

    # Input
    [double]$X = -1,
    [double]$Y = -1,
    [double]$NX = -1,
    [double]$NY = -1,
    [string]$Button = "left",
    [int]$Count = 1,
    [string]$Key = "",
    [string[]]$Modifiers = @(),
    [string]$KeyAction = "tap",
    [int]$DurationMs = 50,
    [int]$HoldMs = 500,
    [string]$MovesJson = "",
    [switch]$Focus,

    # Kill
    [string]$KillReason = "remote_client_kill"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BaseUrl = $BaseUrl.TrimEnd('/')

function Assert-SafeBridgeBaseUrl {
    param([string]$Url)
    $uri = $null
    if (-not [System.Uri]::TryCreate($Url, [System.UriKind]::Absolute, [ref]$uri)) {
        throw "Invalid BaseUrl: $Url"
    }
    if ($uri.Scheme -ne "http" -and $uri.Scheme -ne "https") {
        throw "Refusing unsupported BaseUrl scheme '$($uri.Scheme)'. Only http/https allowed."
    }
    $ip = $null
    if (-not [System.Net.IPAddress]::TryParse($uri.Host, [ref]$ip) -or $ip.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) {
        throw "Refusing BaseUrl host '$($uri.Host)'. Must be literal IPv4 127.0.0.1 or Tailscale 100.64.0.0/10."
    }
    $b = $ip.GetAddressBytes()
    $isLoopback = ($b[0] -eq 127 -and $b[1] -eq 0 -and $b[2] -eq 0 -and $b[3] -eq 1)
    $isTailscale = ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127)
    if (-not ($isLoopback -or $isTailscale)) {
        throw "Refusing to send Bearer token to non-local/non-Tailscale IP '$($uri.Host)'."
    }
}

function Assert-SafeRelativePath {
    param([string]$RelPath, [string]$DestDir)
    if ([string]::IsNullOrWhiteSpace($RelPath)) { throw "Refusing empty artifact path" }
    if ($RelPath.Contains(":") -or $RelPath.Contains("`0") -or $RelPath.Contains("%")) {
        throw "Refusing unsafe artifact path: $RelPath"
    }
    $unified = $RelPath -replace '\\', '/'
    if ($unified.StartsWith("/") -or $unified.EndsWith("/")) {
        throw "Refusing rooted/trailing-slash artifact path: $RelPath"
    }
    $reserved = @("CON","PRN","AUX","NUL","COM1","COM2","COM3","COM4","COM5","COM6","COM7","COM8","COM9","LPT1","LPT2","LPT3","LPT4","LPT5","LPT6","LPT7","LPT8","LPT9")
    foreach ($seg in ($unified -split '/')) {
        if (-not $seg -or $seg -eq "." -or $seg -eq ".." -or $seg.Contains("..")) {
            throw "Refusing traversal segment in artifact path: $RelPath"
        }
        if ($seg.EndsWith(" ") -or $seg.EndsWith(".")) {
            throw "Refusing unsafe trailing char in artifact path: $RelPath"
        }
        $dot = $seg.IndexOf('.')
        $stem = if ($dot -ge 0) { $seg.Substring(0, $dot) } else { $seg }
        if ($reserved -contains $stem.TrimEnd(' ', '.').ToUpperInvariant()) {
            throw "Refusing reserved device name in artifact path: $RelPath"
        }
        if ($seg.IndexOfAny([System.IO.Path]::GetInvalidFileNameChars()) -ge 0) {
            throw "Refusing invalid filename char in artifact path: $RelPath"
        }
    }
    $destFull = [System.IO.Path]::GetFullPath($DestDir)
    if (-not $destFull.EndsWith([System.IO.Path]::DirectorySeparatorChar.ToString())) {
        $destFull = $destFull + [System.IO.Path]::DirectorySeparatorChar
    }
    $localFull = [System.IO.Path]::GetFullPath((Join-Path $destFull ($unified -replace '/', '\')))
    if (-not $localFull.StartsWith($destFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing artifact path escaping destination directory: $RelPath"
    }
    return $localFull
}

Assert-SafeBridgeBaseUrl -Url $BaseUrl

if (-not $Token -and $TokenFile) {
    if (-not (Test-Path $TokenFile)) {
        Write-Error "TokenFile not found: $TokenFile"
        exit 2
    }
    $Token = (Get-Content -Path $TokenFile -Raw).Trim()
}
if (-not $Token) {
    Write-Error "Either -Token or -TokenFile is required."
    exit 2
}

function Invoke-BridgeRaw {
    param(
        [string]$Method,
        [string]$PathAndQuery,
        [string]$JsonBody = "",
        [string]$ActiveLeaseId = ""
    )

    $url = $BaseUrl + $PathAndQuery
    $req = [System.Net.HttpWebRequest]::Create($url)
    $req.Method = $Method
    $req.AllowAutoRedirect = $false
    $req.Timeout = 45000
    $req.ReadWriteTimeout = 45000
    $req.Headers.Add("Authorization", "Bearer " + $Token)
    if ($ActiveLeaseId) {
        $req.Headers.Add("X-WC-Lease-Id", $ActiveLeaseId)
    }

    if ($Method -eq "POST" -or $Method -eq "PUT") {
        $req.ContentType = "application/json; charset=utf-8"
        if (-not $JsonBody) { $JsonBody = "{}" }
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($JsonBody)
        $req.ContentLength = $bytes.Length
        $rs = $req.GetRequestStream()
        try {
            $rs.Write($bytes, 0, $bytes.Length)
        } finally {
            $rs.Dispose()
        }
    }

    $resp = $null
    try {
        $resp = [System.Net.HttpWebResponse]$req.GetResponse()
    } catch [System.Net.WebException] {
        if ($_.Exception.Response) {
            $resp = [System.Net.HttpWebResponse]$_.Exception.Response
        } else {
            throw
        }
    }

    try {
        $statusCode = [int]$resp.StatusCode
        $ms = New-Object System.IO.MemoryStream
        $st = $resp.GetResponseStream()
        try {
            if ($st) { $st.CopyTo($ms) }
        } finally {
            if ($st) { $st.Dispose() }
        }
        $rawBytes = $ms.ToArray()
        $ms.Dispose()

        $headers = @{}
        foreach ($hk in $resp.Headers.AllKeys) {
            $headers[$hk] = [string]$resp.Headers[$hk]
        }

        return [pscustomobject]@{
            StatusCode  = $statusCode
            ContentType = [string]$resp.ContentType
            Headers     = $headers
            Bytes       = $rawBytes
            Text        = [System.Text.Encoding]::UTF8.GetString($rawBytes)
        }
    } finally {
        $resp.Dispose()
    }
}

function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

function Download-RunArtifacts {
    param([string]$TargetRunId, [string]$DestDir)
    if (-not $TargetRunId) { throw "RunId is required for run_download" }
    if (-not $DestDir) { $DestDir = Join-Path (Get-Location).Path ("bridge_run_" + $TargetRunId) }
    if (-not (Test-Path $DestDir)) { New-Item -ItemType Directory -Path $DestDir -Force | Out-Null }

    $mResp = Invoke-BridgeRaw -Method "GET" -PathAndQuery ("/run/file?run_id=" + [Uri]::EscapeDataString($TargetRunId) + "&path=manifest.json")
    if ($mResp.StatusCode -ne 200) {
        throw "Failed to fetch manifest.json (HTTP $($mResp.StatusCode)): $($mResp.Text)"
    }
    Write-Utf8NoBom -Path (Join-Path $DestDir "manifest.json") -Text $mResp.Text
    $manifest = $mResp.Text | ConvertFrom-Json

    $fileList = New-Object System.Collections.ArrayList
    if ($manifest.PSObject.Properties.Name -contains "files" -and $manifest.files) {
        foreach ($f in $manifest.files) {
            if ($f -ne "manifest.json") { [void]$fileList.Add([string]$f) }
        }
    } else {
        [void]$fileList.Add("console.log")
        [void]$fileList.Add("probes.jsonl")
        if ($manifest.PSObject.Properties.Name -contains "frames" -and $manifest.frames) {
            foreach ($fr in $manifest.frames) {
                [void]$fileList.Add([string]$fr.path)
            }
        }
    }

    $downloaded = New-Object System.Collections.ArrayList
    [void]$downloaded.Add("manifest.json")
    foreach ($rel in $fileList) {
        $q = "/run/file?run_id=" + [Uri]::EscapeDataString($TargetRunId) + "&path=" + [Uri]::EscapeDataString($rel)
        $r = Invoke-BridgeRaw -Method "GET" -PathAndQuery $q
        if ($r.StatusCode -eq 200) {
            $localPath = Assert-SafeRelativePath -RelPath $rel -DestDir $DestDir
            $lp = Split-Path -Parent $localPath
            if ($lp -and -not (Test-Path $lp)) { New-Item -ItemType Directory -Path $lp -Force | Out-Null }
            [System.IO.File]::WriteAllBytes($localPath, $r.Bytes)
            [void]$downloaded.Add($rel)
        }
    }
    return [pscustomobject]@{
        ok         = $true
        run_id     = $TargetRunId
        out_dir    = $DestDir
        downloaded = @($downloaded)
    }
}

$resp = $null

switch ($Action) {
    "health" {
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery "/health"
    }
    "status" {
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery "/status"
    }
    "lease_status" {
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery "/lease/status"
    }
    "lease_acquire" {
        $obj = @{
            agent_id = $AgentId
            purpose  = $Purpose
            ttl_sec  = $TtlSec
            wait_sec = $WaitSec
        }
        if ($TicketId) { $obj["ticket_id"] = $TicketId }
        $body = $obj | ConvertTo-Json -Compress
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/acquire" -JsonBody $body
    }
    "lease_heartbeat" {
        $body = @{
            lease_id   = $LeaseId
            extend_sec = $ExtendSec
        } | ConvertTo-Json -Compress
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/heartbeat" -JsonBody $body -ActiveLeaseId $LeaseId
    }
    "lease_release" {
        $body = @{ lease_id = $LeaseId } | ConvertTo-Json -Compress
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/release" -JsonBody $body -ActiveLeaseId $LeaseId
    }
    "launch" {
        $obj = @{
            addon  = $Addon
            map    = $Map
            width  = $Width
            height = $Height
            novid  = $true
            nojoy  = $true
        }
        if ($NetconPort -gt 0) { $obj["netcon_port"] = $NetconPort }
        if ($AutotestCase) { $obj["autotest_case"] = $AutotestCase }
        if ($SvCheats) { $obj["sv_cheats"] = $true }
        if ($HostTimescale -gt 0) { $obj["host_timescale"] = $HostTimescale }
        if ($ExtraFlags.Count -gt 0) { $obj["extra_flags"] = @($ExtraFlags) }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/dota/launch" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "restart" {
        $obj = @{
            addon  = $Addon
            map    = $Map
            width  = $Width
            height = $Height
            novid  = $true
            nojoy  = $true
        }
        if ($NetconPort -gt 0) { $obj["netcon_port"] = $NetconPort }
        if ($AutotestCase) { $obj["autotest_case"] = $AutotestCase }
        if ($SvCheats) { $obj["sv_cheats"] = $true }
        if ($HostTimescale -gt 0) { $obj["host_timescale"] = $HostTimescale }
        if ($ExtraFlags.Count -gt 0) { $obj["extra_flags"] = @($ExtraFlags) }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/dota/restart" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "stop" {
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/dota/stop" -JsonBody "{}" -ActiveLeaseId $LeaseId
    }
    "console" {
        $body = @{
            command    = $Command
            timeout_ms = $TimeoutMs
        } | ConvertTo-Json -Compress
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody $body -ActiveLeaseId $LeaseId
    }
    "logs" {
        $q = "/logs?since_offset=$SinceOffset&max_bytes=$MaxBytes"
        if ($Filter) { $q += "&filter=" + [Uri]::EscapeDataString($Filter) }
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery $q
    }
    "capture" {
        $q = "/capture?mode=" + [Uri]::EscapeDataString($CaptureMode) + "&format=" + [Uri]::EscapeDataString($CaptureFormat) + "&quality=$Quality"
        if ($RunId) {
            $q += "&run_id=" + [Uri]::EscapeDataString($RunId)
            if ($FrameName) { $q += "&name=" + [Uri]::EscapeDataString($FrameName) }
        }
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery $q -ActiveLeaseId $LeaseId
        if ($resp.StatusCode -eq 200) {
            $ext = if ($CaptureFormat -eq "png") { ".png" } else { ".jpg" }
            if (-not $OutDir) { $OutDir = (Get-Location).Path }
            if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
            $fname = if ($FrameName) {
                if ($FrameName -match '\.(jpg|jpeg|png)$') { $FrameName } else { $FrameName + $ext }
            } else {
                "capture_" + (Get-Date -Format "yyyyMMdd_HHmmss_fff") + $ext
            }
            $savePath = Assert-SafeRelativePath -RelPath $fname -DestDir $OutDir
            [System.IO.File]::WriteAllBytes($savePath, $resp.Bytes)
            $outObj = [ordered]@{
                ok              = $true
                http_status     = $resp.StatusCode
                saved_to        = $savePath
                bytes           = $resp.Bytes.Length
                tier            = $resp.Headers["X-WC-Capture-Tier"]
                width           = $resp.Headers["X-WC-Width"]
                height          = $resp.Headers["X-WC-Height"]
                non_black_ratio = $resp.Headers["X-WC-NonBlack-Ratio"]
                fallback_notes  = $resp.Headers["X-WC-Fallback-Notes"]
                server_path     = $resp.Headers["X-WC-Saved-Path"]
            }
            Write-Output ($outObj | ConvertTo-Json -Compress)
            exit 0
        }
    }
    "burst" {
        $sheetFlag = if ($NoSheet) { "0" } else { "1" }
        $q = "/capture/burst?count=$BurstCount&interval_ms=$BurstIntervalMs&mode=" + [Uri]::EscapeDataString($CaptureMode) + "&quality=$Quality&prefix=" + [Uri]::EscapeDataString($FramePrefix) + "&sheet=$sheetFlag"
        if ($RunId) {
            $q += "&run_id=" + [Uri]::EscapeDataString($RunId)
        }
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery $q -ActiveLeaseId $LeaseId
    }
    "move" {
        $obj = @{ focus = [bool]$Focus }
        if ($NX -ge 0 -and $NY -ge 0) { $obj["nx"] = $NX; $obj["ny"] = $NY }
        else { $obj["x"] = $X; $obj["y"] = $Y }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/input/move" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "click" {
        $obj = @{ button = $Button; count = $Count; focus = [bool]$Focus }
        if ($NX -ge 0 -and $NY -ge 0) { $obj["nx"] = $NX; $obj["ny"] = $NY }
        elseif ($X -ge 0 -and $Y -ge 0) { $obj["x"] = $X; $obj["y"] = $Y }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/input/click" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "key" {
        $obj = @{
            key         = $Key
            modifiers   = @($Modifiers)
            action      = $KeyAction
            duration_ms = $DurationMs
            focus       = [bool]$Focus
        }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/input/key" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "hold" {
        $obj = @{
            key       = $Key
            modifiers = @($Modifiers)
            hold_ms   = $HoldMs
            focus     = [bool]$Focus
        }
        if ($MovesJson) {
            $obj["moves"] = ($MovesJson | ConvertFrom-Json)
        }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/input/hold" -JsonBody ($obj | ConvertTo-Json -Depth 5 -Compress) -ActiveLeaseId $LeaseId
    }
    "run_start" {
        $obj = @{
            run_id    = $RunId
            test_case = $AutotestCase
            agent_id  = $AgentId
            note      = $Summary
        }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/start" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "run_finish" {
        $obj = @{
            run_id  = $RunId
            outcome = $Outcome
            summary = $Summary
        }
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/finish" -JsonBody ($obj | ConvertTo-Json -Compress) -ActiveLeaseId $LeaseId
    }
    "run_list" {
        $resp = Invoke-BridgeRaw -Method "GET" -PathAndQuery "/run/list"
    }
    "run_download" {
        $dl = Download-RunArtifacts -TargetRunId $RunId -DestDir $OutDir
        Write-Output ($dl | ConvertTo-Json -Compress)
        exit 0
    }
    "kill" {
        $body = @{ reason = $KillReason } | ConvertTo-Json -Compress
        $resp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/kill" -JsonBody $body
    }
    "pilot_drow_g2" {
        $healthResp = Invoke-BridgeRaw -Method "GET" -PathAndQuery "/health"
        if ($healthResp.StatusCode -ne 200) {
            Write-Output $healthResp.Text
            exit 1
        }
        $healthData = $healthResp.Text | ConvertFrom-Json
        $pilotPolicy = if ($healthData.PSObject.Properties.Name -contains "pilot_policy" -and $healthData.pilot_policy) { [string]$healthData.pilot_policy } else { "unknown" }
        $skipLaunchNow = [bool]$SkipLaunch -or ($pilotPolicy -eq "vconsole_pilot") -or ($pilotPolicy -eq "strict_capture")

        $leaseObj = @{ agent_id = $AgentId; purpose = "pilot_drow_g2"; ttl_sec = 300; wait_sec = 10 } | ConvertTo-Json -Compress
        $lr = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/acquire" -JsonBody $leaseObj
        if ($lr.StatusCode -ne 200) {
            Write-Output $lr.Text
            exit 1
        }
        $lData = $lr.Text | ConvertFrom-Json
        $activeLease = [string]$lData.lease_id
        $activeRun = ""
        $runFinished = $false
        $dotaLaunched = $false
        $sawDone = $false
        $caseDoneOk = $false
        $focusLost = $false
        try {
            $rsObj = @{ test_case = "drow_g2"; agent_id = $AgentId; note = "pilot_drow_g2 policy=$pilotPolicy skip_launch=$skipLaunchNow" } | ConvertTo-Json -Compress
            $rs = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/start" -JsonBody $rsObj -ActiveLeaseId $activeLease
            if ($rs.StatusCode -ne 200) { throw "run/start failed: $($rs.Text)" }
            $rsData = $rs.Text | ConvertFrom-Json
            $activeRun = [string]$rsData.run_id
            $logCursor = if ($rsData.PSObject.Properties.Name -contains "start_log_offset") { [long]$rsData.start_log_offset } else { 0 }

            if (-not $skipLaunchNow) {
                $launchObj = @{
                    addon         = $Addon
                    map           = $Map
                    width         = $Width
                    height        = $Height
                    autotest_case = "drow_g2_sync"
                    novid         = $true
                    nojoy         = $true
                }
                if ($NetconPort -gt 0) { $launchObj["netcon_port"] = $NetconPort }
                if ($SvCheats) { $launchObj["sv_cheats"] = $true }
                if ($HostTimescale -gt 0) { $launchObj["host_timescale"] = $HostTimescale }
                if ($ExtraFlags.Count -gt 0) { $launchObj["extra_flags"] = @($ExtraFlags) }
                $lRes = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/dota/launch" -JsonBody ($launchObj | ConvertTo-Json -Compress) -ActiveLeaseId $activeLease
                if ($lRes.StatusCode -ne 200) { throw "dota/launch failed ($($lRes.StatusCode)): $($lRes.Text)" }
                $dotaLaunched = $true
            } else {
                $startCmd = '{"command":"wc_autotest drow_g2_sync","timeout_ms":800}'
                $cStart = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody $startCmd -ActiveLeaseId $activeLease
                if ($cStart.StatusCode -ne 200) { throw "wc_autotest drow_g2 failed ($($cStart.StatusCode)): $($cStart.Text)" }
            }

            $pilotStartUtc = [DateTime]::UtcNow
            $deadline = (Get-Date).AddSeconds(90)
            $lastHb = Get-Date
            $luaErrTotal = 0
            $fileOpenErrTotal = 0
            $probeTotal = 0
            $stepEvents = New-Object System.Collections.ArrayList
            $capturedStepMap = @{}
            $stepCaptures = New-Object System.Collections.ArrayList

            while ((Get-Date) -lt $deadline) {
                if (((Get-Date) - $lastHb).TotalSeconds -ge 30) {
                    $hbBody = @{ lease_id = $activeLease; extend_sec = 180 } | ConvertTo-Json -Compress
                    $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/heartbeat" -JsonBody $hbBody -ActiveLeaseId $activeLease
                    $lastHb = Get-Date
                }

                $lg = Invoke-BridgeRaw -Method "GET" -PathAndQuery ("/logs?since_offset=$logCursor&max_bytes=65536")
                if ($lg.StatusCode -eq 200) {
                    $lgData = $lg.Text | ConvertFrom-Json
                    if ($lgData.PSObject.Properties.Name -contains "next_offset") { $logCursor = [long]$lgData.next_offset }
                    if ($lgData.PSObject.Properties.Name -contains "lua_errors") { $luaErrTotal += [int]$lgData.lua_errors }
                    if ($lgData.PSObject.Properties.Name -contains "fileopen_errors") { $fileOpenErrTotal += [int]$lgData.fileopen_errors }
                    if ($lgData.PSObject.Properties.Name -contains "probes" -and $lgData.probes) { $probeTotal += @($lgData.probes).Count }
                    if ($lgData.PSObject.Properties.Name -contains "autotest_events" -and $lgData.autotest_events) {
                        foreach ($evRaw in $lgData.autotest_events) {
                            $ev = [string]$evRaw
                            [void]$stepEvents.Add($ev)

                            if ($ev -match '\[WC\]\[AUTOTEST\]\s+SHOT\s+case=drow_g2\s+step=([A-Za-z0-9_.-]+)(?:\s+capture=([0-9]+-[0-9]+))?') {
                                $stepName = $Matches[1]
                                $captureToken = if ($Matches.ContainsKey(2)) { $Matches[2] }
                                if (-not $capturedStepMap.ContainsKey($stepName)) {
                                    $capturedStepMap[$stepName] = $true
                                    $tMs = [int][Math]::Round(([DateTime]::UtcNow - $pilotStartUtc).TotalMilliseconds)
                                    $suffix = "_${tMs}ms"
                                    $maxStepLen = [Math]::Max(1, 64 - $suffix.Length)
                                    $safeStep = if ($stepName.Length -gt $maxStepLen) { $stepName.Substring(0, $maxStepLen) } else { $stepName }
                                    $safeStep = $safeStep.TrimEnd('.')
                                    if (-not $safeStep) { $safeStep = "step" }
                                    $frameId = $safeStep + $suffix
                                    $capQ = "/capture?mode=" + [Uri]::EscapeDataString($CaptureMode) + "&quality=$Quality&run_id=" + [Uri]::EscapeDataString($activeRun) + "&name=" + [Uri]::EscapeDataString($frameId)
                                    $capRes = Invoke-BridgeRaw -Method "GET" -PathAndQuery $capQ -ActiveLeaseId $activeLease
                                    [void]$stepCaptures.Add([ordered]@{
                                        step       = $stepName
                                        t_ms       = $tMs
                                        status     = $capRes.StatusCode
                                        tier       = $capRes.Headers["X-WC-Capture-Tier"]
                                        non_black  = $capRes.Headers["X-WC-NonBlack-Ratio"]
                                        saved_path = $capRes.Headers["X-WC-Saved-Path"]
                                    })
                                    if ($captureToken -and $capRes.StatusCode -eq 200 -and $capRes.Headers["X-WC-Saved-Path"]) {
                                        $ack = @{ command = "wc_autotest capture_ack.$captureToken"; timeout_ms = 800 } | ConvertTo-Json -Compress
                                        $ackRes = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody $ack -ActiveLeaseId $activeLease
                                        if ($ackRes.StatusCode -ne 200) { throw "Capture acknowledgement failed for $stepName ($($ackRes.StatusCode))" }
                                    }
                                    if ($capRes.StatusCode -eq 423) {
                                        $focusLost = $true
                                        break
                                    }
                                }
                            }

                            if ($ev -match '\[WC\]\[AUTOTEST\]\s+CASE_DONE\s+case=drow_g2') {
                                $sawDone = $true
                                $caseDoneOk = ($ev -match '\bok=true\b')
                            }
                        }
                    }
                }

                if ($focusLost -or $sawDone) { break }
                Start-Sleep -Milliseconds 200
            }

            if (-not $focusLost) {
                if ($sawDone) {
                    try { $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody '{"command":"wc_probe","timeout_ms":800}' -ActiveLeaseId $activeLease } catch {}
                } elseif ($skipLaunchNow) {
                    try { $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody '{"command":"wc_autotest stop","timeout_ms":800}' -ActiveLeaseId $activeLease } catch {}
                }
            }

            $requiredSteps = @("01_baseline_move", "01_precast", "02_wall_active", "03_blocked_path", "04_cleanup", "05_post_cleanup_move")
            $allCapsOk = @($requiredSteps | Where-Object { !$capturedStepMap.ContainsKey($_) }).Count -eq 0
            foreach ($sc in $stepCaptures) {
                if ([int]$sc.status -ne 200) { $allCapsOk = $false }
            }

            $outcome = if ($sawDone -and $caseDoneOk -and $luaErrTotal -eq 0 -and -not $focusLost -and $allCapsOk) {
                "pass"
            } elseif (-not $sawDone -and -not $focusLost) {
                "timeout"
            } else {
                "fail"
            }
            $finSummary = "pilot_drow_g2 outcome=$outcome policy=$pilotPolicy case_done_ok=$caseDoneOk focus_lost=$focusLost steps=$($stepEvents.Count) captured=$($stepCaptures.Count) probes=$probeTotal lua_err=$luaErrTotal fileopen_err=$fileOpenErrTotal"
            $finObj = @{ run_id = $activeRun; outcome = $outcome; summary = $finSummary } | ConvertTo-Json -Compress
            $finResp = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/finish" -JsonBody $finObj -ActiveLeaseId $activeLease
            if ($finResp.StatusCode -eq 200) { $runFinished = $true }

            $dl = Download-RunArtifacts -TargetRunId $activeRun -DestDir $OutDir
            $stepsJsonPath = Join-Path $dl.out_dir "pilot_steps.json"
            Write-Utf8NoBom -Path $stepsJsonPath -Text (@{
                ok            = ($outcome -eq "pass")
                outcome       = $outcome
                pilot_policy  = $pilotPolicy
                case_done_ok  = $caseDoneOk
                focus_lost    = $focusLost
                lua_errors    = $luaErrTotal
                fileopen_err  = $fileOpenErrTotal
                step_captures = @($stepCaptures)
            } | ConvertTo-Json -Depth 5)

            $resultObj = [ordered]@{
                ok            = ($outcome -eq "pass")
                outcome       = $outcome
                run_id        = $activeRun
                out_dir       = $dl.out_dir
                pilot_policy  = $pilotPolicy
                case_done_ok  = $caseDoneOk
                focus_lost    = $focusLost
                step_captures = @($stepCaptures)
                downloaded    = $dl.downloaded
            }
            Write-Output ($resultObj | ConvertTo-Json -Depth 5 -Compress)
            if ($outcome -ne "pass") { exit 1 }
            exit 0
        } finally {
            if ($activeRun -and -not $runFinished) {
                $earlyOutcome = "fail"
                $earlySum = "pilot_drow_g2 early_exit outcome=$earlyOutcome policy=$pilotPolicy focus_lost=$focusLost"
                $earlyFinObj = @{ run_id = $activeRun; outcome = $earlyOutcome; summary = $earlySum } | ConvertTo-Json -Compress
                try {
                    $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/finish" -JsonBody $earlyFinObj -ActiveLeaseId $activeLease
                    $runFinished = $true
                } catch {}
            }
            if ($dotaLaunched) {
                try { $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/dota/stop" -JsonBody "{}" -ActiveLeaseId $activeLease } catch {}
            }
            $relBody = @{ lease_id = $activeLease } | ConvertTo-Json -Compress
            try { $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/release" -JsonBody $relBody -ActiveLeaseId $activeLease } catch {}
        }
    }
}

Write-Output $resp.Text
if ($resp.StatusCode -ge 400) {
    exit 1
}
exit 0
