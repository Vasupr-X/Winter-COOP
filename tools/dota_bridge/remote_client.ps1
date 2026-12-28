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
        "console", "logs", "capture",
        "move", "click", "key", "hold",
        "run_start", "run_finish", "run_list", "run_download",
        "pilot_drow_g2", "kill"
    )]
    [string]$Action,

    # Launch / Console / Logs
    [string]$Addon = "winter_coop",
    [string]$Map = "winter_coop",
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

    # Capture / Run Artifacts
    [string]$CaptureMode = "auto",
    [string]$CaptureFormat = "jpeg",
    [int]$Quality = 82,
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
            $localPath = Join-Path $DestDir ($rel -replace '/', '\')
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
            $savePath = Join-Path $OutDir $fname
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
        $leaseObj = @{ agent_id = $AgentId; purpose = "pilot_drow_g2"; ttl_sec = 300; wait_sec = 10 } | ConvertTo-Json -Compress
        $lr = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/acquire" -JsonBody $leaseObj
        if ($lr.StatusCode -ne 200) {
            Write-Output $lr.Text
            exit 1
        }
        $lData = $lr.Text | ConvertFrom-Json
        $activeLease = [string]$lData.lease_id
        $activeRun = ""
        try {
            $rsObj = @{ test_case = "drow_g2"; agent_id = $AgentId; note = "pilot_drow_g2" } | ConvertTo-Json -Compress
            $rs = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/start" -JsonBody $rsObj -ActiveLeaseId $activeLease
            if ($rs.StatusCode -ne 200) { throw "run/start failed: $($rs.Text)" }
            $activeRun = [string](($rs.Text | ConvertFrom-Json).run_id)

            $probe = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/console" -JsonBody '{"command":"wc_probe","timeout_ms":500}' -ActiveLeaseId $activeLease
            $capQ = "/capture?mode=" + [Uri]::EscapeDataString($CaptureMode) + "&run_id=" + [Uri]::EscapeDataString($activeRun) + "&name=drow_g2_pilot"
            $cap = Invoke-BridgeRaw -Method "GET" -PathAndQuery $capQ -ActiveLeaseId $activeLease

            $finObj = @{ run_id = $activeRun; outcome = $(if ($cap.StatusCode -eq 200) { "captured" } else { "capture_failed" }); summary = "pilot_drow_g2 console=$($probe.StatusCode) capture=$($cap.StatusCode)" } | ConvertTo-Json -Compress
            $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/run/finish" -JsonBody $finObj -ActiveLeaseId $activeLease

            $dl = Download-RunArtifacts -TargetRunId $activeRun -DestDir $OutDir
            Write-Output ($dl | ConvertTo-Json -Compress)
            if ($cap.StatusCode -ne 200) { exit 1 }
            exit 0
        } finally {
            $relBody = @{ lease_id = $activeLease } | ConvertTo-Json -Compress
            $null = Invoke-BridgeRaw -Method "POST" -PathAndQuery "/lease/release" -JsonBody $relBody -ActiveLeaseId $activeLease
        }
    }
}

Write-Output $resp.Text
if ($resp.StatusCode -ge 400) {
    exit 1
}
exit 0
