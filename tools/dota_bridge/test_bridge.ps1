<#
.SYNOPSIS
    Comprehensive end-to-end automated verification suite for WcDotaBridge.exe (no Dota 2 launched!).
.DESCRIPTION
    1. Compiles WcDotaBridge.exe via build_bridge.ps1 (proving zero-dependency csc.exe + WinRT WGC compile).
    2. Verifies fail-closed bind IP refusals (0.0.0.0, 8.8.8.8, 192.168.1.5, unassigned 100.127.254.254).
    3. Launches a real WinForms colored window, a real mock TCP Netcon server, a real mock console.log,
       and WcDotaBridge.exe in --test-target-pid mode.
    4. Verifies Auth (401/200), Token ACL restriction, FIFO Lease Queue (409/202/ticket promotion/status redaction),
       real non-black window capture (auto + printwindow + JPEG magic bytes), Netcon TCP roundtrip,
       incremental console.log tailing & truncation reset, dangerous hotkey blocks (403), launch flag
       injection blocks (400), path traversal blocks (400/403), full run artifact lifecycle + download
       via remote_client.ps1, and kill-switch (503).
    5. Cleans up all temporary test processes and files cleanly.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$buildScript = Join-Path $scriptDir "build_bridge.ps1"
$remoteClient = Join-Path $scriptDir "remote_client.ps1"

$tmpRoot = Join-Path $env:TEMP ("wc_bridge_test_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmpRoot -Force | Out-Null

$testExe = Join-Path $tmpRoot "WcDotaBridge.exe"
$testDataDir = Join-Path $tmpRoot "data dir with spaces"
$testTokenDir = Join-Path $tmpRoot "token dir with spaces"
$testTokenFile = Join-Path $testTokenDir "session.token"
$testLogDir = Join-Path $tmpRoot "log dir with spaces"
$testLogPath = Join-Path $testLogDir "console.log"
$mockDotaRoot = Join-Path $tmpRoot "mock dota beta"
$mockShotsDir = Join-Path $mockDotaRoot "game\dota\screenshots"
$downloadDir = Join-Path $tmpRoot "downloaded artifacts"
$runsEvilDir = Join-Path $testDataDir "runs_evil"
$winScriptPath = Join-Path $tmpRoot "test_window.ps1"
$winReadyPath = Join-Path $tmpRoot "test_window.pid"
$winStopPath = Join-Path $tmpRoot "test_window.stop"
$netconScriptPath = Join-Path $tmpRoot "mock_netcon.ps1"
$netconReadyPath = Join-Path $tmpRoot "mock_netcon.ready"
$netconStopPath = Join-Path $tmpRoot "mock_netcon.stop"
$netconRxPath = Join-Path $tmpRoot "mock_netcon.rx.log"
$bridgeOutPath = Join-Path $tmpRoot "bridge.out.log"
$bridgeErrPath = Join-Path $tmpRoot "bridge.err.log"
$bridge2OutPath = Join-Path $tmpRoot "bridge2.out.log"
$bridge2ErrPath = Join-Path $tmpRoot "bridge2.err.log"
$bridge2TokenFile = Join-Path $testTokenDir "session2.token"
$bridge2DataDir = Join-Path $tmpRoot "data2"

$passCount = 0
$failCount = 0
$observedAutoTier = "NONE"
$observedAutoFallback = ""
$observedAutoNonBlack = 0.0

$winProc = $null
$netconProc = $null
$bridgeProc = $null
$bridge2Proc = $null

function Format-Win32Arg {
    param([string]$Value)
    if ($null -eq $Value -or $Value.Length -eq 0) { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $backslashes = 0
    for ($i = 0; $i -lt $Value.Length; $i++) {
        $ch = $Value[$i]
        if ($ch -eq '\') {
            $backslashes++
        } elseif ($ch -eq '"') {
            [void]$sb.Append('\', ($backslashes * 2) + 1)
            [void]$sb.Append('"')
            $backslashes = 0
        } else {
            if ($backslashes -gt 0) {
                [void]$sb.Append('\', $backslashes)
                $backslashes = 0
            }
            [void]$sb.Append($ch)
        }
    }
    if ($backslashes -gt 0) {
        [void]$sb.Append('\', $backslashes * 2)
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Start-NativeProcess {
    param(
        [string]$FilePath,
        [string[]]$ArgList,
        [string]$StdOutPath = "",
        [string]$StdErrPath = ""
    )
    $quoted = ($ArgList | ForEach-Object { Format-Win32Arg ([string]$_) }) -join ' '
    $spArgs = @{
        FilePath    = $FilePath
        ArgumentList = $quoted
        NoNewWindow = $true
        PassThru    = $true
    }
    if ($StdOutPath) { $spArgs["RedirectStandardOutput"] = $StdOutPath }
    if ($StdErrPath) { $spArgs["RedirectStandardError"] = $StdErrPath }
    return Start-Process @spArgs
}

function Assert-Test {
    param([bool]$Condition, [string]$Name, [string]$Detail = "")
    if ($Condition) {
        $script:passCount++
        Write-Host "[PASS] $Name$(if ($Detail) { ' | ' + $Detail } else { '' })" -ForegroundColor Green
    } else {
        $script:failCount++
        Write-Host "[FAIL] $Name$(if ($Detail) { ' | ' + $Detail } else { '' })" -ForegroundColor Red
    }
}

function Get-FreeTcpPort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

function Invoke-HttpRaw {
    param(
        [string]$Url,
        [string]$Method = "GET",
        [string]$Token = "",
        [string]$LeaseId = "",
        [string]$Body = ""
    )
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = $Method
    $req.Timeout = 15000
    $req.ReadWriteTimeout = 15000
    if ($Token) {
        $req.Headers.Add("Authorization", "Bearer " + $Token)
    }
    if ($LeaseId) {
        $req.Headers.Add("X-WC-Lease-Id", $LeaseId)
    }
    if ($Method -eq "POST") {
        $req.ContentType = "application/json; charset=utf-8"
        $payload = if ($Body) { $Body } else { "{}" }
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($payload)
        $req.ContentLength = $bytes.Length
        $rs = $req.GetRequestStream()
        $rs.Write($bytes, 0, $bytes.Length)
        $rs.Dispose()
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
        $ms = New-Object System.IO.MemoryStream
        $st = $resp.GetResponseStream()
        if ($st) { $st.CopyTo($ms); $st.Dispose() }
        $raw = $ms.ToArray()
        $ms.Dispose()
        $hdrs = @{}
        foreach ($k in $resp.Headers.AllKeys) {
            $hdrs[$k] = [string]$resp.Headers[$k]
        }
        return [pscustomobject]@{
            StatusCode = [int]$resp.StatusCode
            Headers    = $hdrs
            Bytes      = $raw
            Text       = [System.Text.Encoding]::UTF8.GetString($raw)
        }
    } finally {
        $resp.Dispose()
    }
}

try {
    Write-Host "=== 1. Build Verification (Zero-Dependency csc.exe + WinRT WGC) ==="
    & powershell -ExecutionPolicy Bypass -File $buildScript -OutExe $testExe
    Assert-Test ($LASTEXITCODE -eq 0 -and (Test-Path $testExe)) "Build WcDotaBridge.exe" "path=$testExe"
    if (-not (Test-Path $testExe)) { throw "Build failed; aborting tests." }

    Write-Host ""
    Write-Host "=== 2. Fail-Closed Bind IP Rejections ==="
    foreach ($badIp in @("0.0.0.0", "8.8.8.8", "192.168.1.5", "100.127.254.254")) {
        $badArgs = @("--bind", $badIp, "--port", "18899", "--no-hooks", "--token-file", $testTokenFile, "--data-dir", $testDataDir)
        $badQuoted = ($badArgs | ForEach-Object { Format-Win32Arg ([string]$_) }) -join ' '
        $p = Start-Process -FilePath $testExe -ArgumentList $badQuoted -NoNewWindow -Wait -PassThru -RedirectStandardError (Join-Path $tmpRoot ("bad_" + ($badIp -replace '\.', '_') + ".err"))
        Assert-Test ($p.ExitCode -eq 3) "Reject unsafe bind IP $badIp" "exit=$($p.ExitCode)"
    }

    Write-Host ""
    Write-Host "=== 3. Start Real Test Window, Mock Netcon TCP & Mock console.log ==="
    New-Item -ItemType Directory -Path $mockShotsDir -Force | Out-Null
    New-Item -ItemType Directory -Path $testTokenDir -Force | Out-Null
    New-Item -ItemType Directory -Path $testLogDir -Force | Out-Null
    New-Item -ItemType Directory -Path $runsEvilDir -Force | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $runsEvilDir "secret.txt"), "TOP_SECRET_EVIL_SIBLING", (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::WriteAllText($testLogPath, "Boot line 0`r`n", (New-Object System.Text.UTF8Encoding($false)))

    $winScript = @'
param([string]$ReadyPath, [string]$StopPath)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$form = New-Object System.Windows.Forms.Form
$form.Text = "WcDotaBridgeTestWindow"
$form.Size = New-Object System.Drawing.Size(480, 320)
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$form.Location = New-Object System.Drawing.Point(80, 80)
$form.BackColor = [System.Drawing.Color]::FromArgb(32, 96, 180)
$form.Add_Paint({
    param($s, $e)
    $g = $e.Graphics
    $g.FillRectangle([System.Drawing.Brushes]::Crimson, 16, 16, 180, 110)
    $g.FillRectangle([System.Drawing.Brushes]::LimeGreen, 210, 16, 220, 110)
    $g.FillRectangle([System.Drawing.Brushes]::Gold, 16, 140, 180, 120)
    $g.FillRectangle([System.Drawing.Brushes]::DeepSkyBlue, 210, 140, 220, 120)
    $font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("WC BRIDGE TEST", $font, [System.Drawing.Brushes]::White, 120, 115)
    $font.Dispose()
})
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 150
$timer.Add_Tick({
    if (Test-Path $StopPath) {
        $timer.Stop()
        $form.Close()
    }
})
$form.Add_Shown({
    $form.Refresh()
    [System.IO.File]::WriteAllText($ReadyPath, "$PID", (New-Object System.Text.UTF8Encoding($false)))
    $timer.Start()
})
[System.Windows.Forms.Application]::Run($form)
'@
    [System.IO.File]::WriteAllText($winScriptPath, $winScript, (New-Object System.Text.UTF8Encoding($false)))
    $winQuoted = (@("-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", $winScriptPath, "-ReadyPath", $winReadyPath, "-StopPath", $winStopPath) | ForEach-Object { Format-Win32Arg ([string]$_) }) -join ' '
    $winProc = Start-Process -FilePath "powershell.exe" -ArgumentList $winQuoted -PassThru -WindowStyle Normal

    $deadline = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $deadline -and -not (Test-Path $winReadyPath)) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path $winReadyPath)) { throw "WinForms test window did not start in time." }
    $winPid = [int](Get-Content -Path $winReadyPath -Raw).Trim()
    Start-Sleep -Milliseconds 400
    Assert-Test ($winPid -gt 0 -and -not $winProc.HasExited) "Real WinForms test window running" "pid=$winPid"

    $netconPort = Get-FreeTcpPort
    $netconScript = @'
param([int]$Port, [string]$ReadyPath, [string]$StopPath, [string]$RxPath, [string]$ShotsDir)
Add-Type -AssemblyName System.Drawing
function Write-MockScreenshot([string]$Dir) {
    $bmp = New-Object System.Drawing.Bitmap(480, 320, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.FillRectangle([System.Drawing.Brushes]::Crimson, 0, 0, 240, 160)
        $g.FillRectangle([System.Drawing.Brushes]::LimeGreen, 240, 0, 240, 160)
        $g.FillRectangle([System.Drawing.Brushes]::Gold, 0, 160, 240, 160)
        $g.FillRectangle([System.Drawing.Brushes]::DeepSkyBlue, 240, 160, 240, 160)
        $font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
        $g.DrawString("WC MOCK DOTA_JPEG", $font, [System.Drawing.Brushes]::White, 105, 145)
        $font.Dispose()
        $outFile = Join-Path $Dir ("shot_" + [DateTime]::UtcNow.ToString("yyyyMMdd_HHmmss_fff") + ".jpg")
        $bmp.Save($outFile, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        return $outFile
    } finally {
        $g.Dispose()
        $bmp.Dispose()
    }
}
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
$listener.Start(16)
[System.IO.File]::WriteAllText($ReadyPath, "READY", (New-Object System.Text.UTF8Encoding($false)))
try {
    while (-not (Test-Path $StopPath)) {
        if (-not $listener.Pending()) {
            Start-Sleep -Milliseconds 25
            continue
        }
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 500
            $stream = $client.GetStream()
            $buf = New-Object byte[] 4096
            $read = 0
            try { $read = $stream.Read($buf, 0, $buf.Length) } catch {}
            if ($read -gt 0) {
                $cmd = [System.Text.Encoding]::UTF8.GetString($buf, 0, $read).Trim()
                [System.IO.File]::AppendAllText($RxPath, ($cmd + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
                if ($cmd -eq "wc_probe") {
                    $reply = "[WC][PROBE] {`"ok`":true,`"case`":`"drow_g2`"}`r`n"
                } elseif ($cmd -eq "jpeg") {
                    $shotPath = Write-MockScreenshot -Dir $ShotsDir
                    $reply = "Wrote screenshot $shotPath`r`n"
                } else {
                    $reply = "[MOCK_NETCON] ACK: $cmd`r`n"
                }
                $rb = [System.Text.Encoding]::UTF8.GetBytes($reply)
                $stream.Write($rb, 0, $rb.Length)
                $stream.Flush()
            }
        } catch {
            # Ignore client errors so mock listener stays alive
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
'@
    [System.IO.File]::WriteAllText($netconScriptPath, $netconScript, (New-Object System.Text.UTF8Encoding($false)))
    $netconProc = Start-NativeProcess -FilePath "powershell.exe" -ArgList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $netconScriptPath, "-Port", "$netconPort", "-ReadyPath", $netconReadyPath, "-StopPath", $netconStopPath, "-RxPath", $netconRxPath, "-ShotsDir", $mockShotsDir)

    $deadline = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $deadline -and -not (Test-Path $netconReadyPath)) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path $netconReadyPath)) { throw "Mock Netcon server did not start." }
    Assert-Test ($true) "Mock TCP Netcon server listening" "127.0.0.1:$netconPort"

    $bridgePort = Get-FreeTcpPort
    $baseUrl = "http://127.0.0.1:$bridgePort"
    $bridgeArgs = @(
        "--bind", "127.0.0.1",
        "--port", "$bridgePort",
        "--netcon-port", "$netconPort",
        "--dota-root", $mockDotaRoot,
        "--console-log", $testLogPath,
        "--data-dir", $testDataDir,
        "--token-file", $testTokenFile,
        "--test-target-pid", "$winPid",
        "--test-netcon-pid", "$($netconProc.Id)",
        "--ttl-minutes", "10"
    )
    $bridgeProc = Start-NativeProcess -FilePath $testExe -ArgList $bridgeArgs -StdOutPath $bridgeOutPath -StdErrPath $bridgeErrPath

    $deadline = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $deadline -and -not $bridgeProc.HasExited -and -not (Test-Path $testTokenFile)) {
        Start-Sleep -Milliseconds 100
    }
    if ($bridgeProc.HasExited) {
        Start-Sleep -Milliseconds 100
        $errTxt = if (Test-Path $bridgeErrPath) { Get-Content -Path $bridgeErrPath -Raw } else { "" }
        throw "WcDotaBridge exited unexpectedly (code=$($bridgeProc.ExitCode)): $errTxt"
    }
    $token = (Get-Content -Path $testTokenFile -Raw).Trim()
    Assert-Test ($token.Length -eq 64) "256-bit ephemeral bearer token generated (64 hex)" "len=$($token.Length)"

    # Verify restricted NTFS ACL on token file (and parent non-WinterCoopBridge dir was NOT stripped!)
    $acl = Get-Acl -Path $testTokenFile
    $currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    $nonOwnerRules = @($acl.Access | Where-Object { $_.IdentityReference.Value -ne $currentUser })
    Assert-Test ($acl.AreAccessRulesProtected -and $nonOwnerRules.Count -eq 0) "Token file NTFS ACL restricted solely to current user" "owner=$currentUser extraRules=$($nonOwnerRules.Count)"
    $parentAcl = Get-Acl -Path $testTokenDir
    Assert-Test (-not $parentAcl.AreAccessRulesProtected) "Shared/custom parent token directory ACL preserved (not stripped)" "dir=$testTokenDir"

    Write-Host ""
    Write-Host "=== 4. Auth & Health ==="
    $rNoTok = Invoke-HttpRaw -Url "$baseUrl/health"
    Assert-Test ($rNoTok.StatusCode -eq 401) "Missing Bearer Token -> 401" "status=$($rNoTok.StatusCode)"

    $rBadTok = Invoke-HttpRaw -Url "$baseUrl/health" -Token ("0" * 64)
    Assert-Test ($rBadTok.StatusCode -eq 401) "Wrong Bearer Token -> 401" "status=$($rBadTok.StatusCode)"

    $healthRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -Action health
    $hExit = $LASTEXITCODE
    $healthObj = $healthRaw | ConvertFrom-Json
    Assert-Test ($hExit -eq 0 -and $healthObj.ok -eq $true -and $healthObj.netcon_connected -eq $true) "GET /health via remote_client.ps1 (netcon_connected=true)" "hooks=$($healthObj.hooks_active)"

    $rStatus = Invoke-HttpRaw -Url "$baseUrl/status" -Token $token
    $statusObj = $rStatus.Text | ConvertFrom-Json
    Assert-Test ($rStatus.StatusCode -eq 200 -and $statusObj.dota.dota_root -eq $mockDotaRoot -and $statusObj.dota.console_log_path -eq $testLogPath) "GET /status -> 200 with exact paths containing spaces" "dota_root=$($statusObj.dota.dota_root)"

    # Pre-auth Expect: 100-continue must return 401 immediately WITHOUT 100 Continue!
    $tcpPreAuth = New-Object System.Net.Sockets.TcpClient
    try {
        $tcpPreAuth.ReceiveTimeout = 3000
        $tcpPreAuth.Connect("127.0.0.1", $bridgePort)
        $ns = $tcpPreAuth.GetStream()
        $rawReq = "POST /console HTTP/1.1`r`nHost: 127.0.0.1`r`nExpect: 100-continue`r`nContent-Length: 2048`r`n`r`n"
        $rb = [System.Text.Encoding]::ASCII.GetBytes($rawReq)
        $ns.Write($rb, 0, $rb.Length)
        $ns.Flush()
        $respBuf = New-Object byte[] 4096
        $rn = $ns.Read($respBuf, 0, $respBuf.Length)
        $rawResp = [System.Text.Encoding]::ASCII.GetString($respBuf, 0, $rn)
        $no100 = ($rawResp -notmatch '100 Continue')
        $is401 = $rawResp.StartsWith("HTTP/1.1 401")
        $firstLine = ($rawResp -split "\r\n")[0]
        Assert-Test ($is401 -and $no100) "Pre-auth Expect: 100-continue rejected with 401 without 100 Continue" "firstLine=$firstLine"
    } finally {
        $tcpPreAuth.Close()
    }

    # Verify remote_client.ps1 rejects external BaseUrl before sending token
    $extOut = ""
    try {
        $extOut = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl "http://8.8.8.8:17890" -Token $token -Action health 2>&1
        $extExit = $LASTEXITCODE
    } catch {
        $extExit = 1
    }
    Assert-Test ($extExit -ne 0) "remote_client.ps1 refuses non-local/non-Tailscale BaseUrl" "exit=$extExit"

    Write-Host ""
    Write-Host "=== 5. FIFO Lease Queue & Ticket Promotion ==="
    $laRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -AgentId "agent_a" -Purpose "test_a" -TtlSec 120 -Action lease_acquire
    $laObj = $laRaw | ConvertFrom-Json
    $leaseA = [string]$laObj.lease_id
    Assert-Test ($laObj.state -eq "granted" -and $leaseA.StartsWith("wc_")) "Agent A acquires lease -> 200 granted" "prefix=$($leaseA.Substring(0,8))"

    # Agent B tries /console without valid lease -> 409 Conflict
    $rConflict = Invoke-HttpRaw -Url "$baseUrl/console" -Method "POST" -Token $token -LeaseId "wc_wrong" -Body '{"command":"wc_probe"}'
    $conflictObj = $rConflict.Text | ConvertFrom-Json
    Assert-Test ($rConflict.StatusCode -eq 409 -and $conflictObj.holder -eq "agent_a") "Agent B blocked on /console -> 409 Conflict" "holder=$($conflictObj.holder)"

    # Agent B queues (wait_sec=0) -> 202 Accepted position=1 with secret ticket_id
    $rQueue = Invoke-HttpRaw -Url "$baseUrl/lease/acquire" -Method "POST" -Token $token -Body '{"agent_id":"agent_b","purpose":"test_b","ttl_sec":120,"wait_sec":0}'
    $qObj = $rQueue.Text | ConvertFrom-Json
    $ticketB = [string]$qObj.ticket_id
    Assert-Test ($rQueue.StatusCode -eq 202 -and $qObj.state -eq "queued" -and $qObj.position -eq 1 -and $ticketB.StartsWith("tkt_")) "Agent B queued FIFO -> 202 position=1" "ticketPrefix=$($ticketB.Substring(0,8))"

    # Duplicate agent_b without ticket_id -> 409 agent_already_queued (no queue duplication, no ticket leak!)
    $rDup = Invoke-HttpRaw -Url "$baseUrl/lease/acquire" -Method "POST" -Token $token -Body '{"agent_id":"agent_b","purpose":"dup","ttl_sec":120,"wait_sec":0}'
    $dupObj = $rDup.Text | ConvertFrom-Json
    Assert-Test ($rDup.StatusCode -eq 409 -and $dupObj.error -eq "agent_already_queued" -and $dupObj.queue_length -eq 1 -and ($rDup.Text -notmatch 'tkt_')) "Duplicate queued agent_id rejected without leaking ticket_id" "status=$($rDup.StatusCode) qlen=$($dupObj.queue_length)"

    # Heartbeat by Agent A
    $hbRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseA -ExtendSec 180 -Action lease_heartbeat
    $hbObj = $hbRaw | ConvertFrom-Json
    Assert-Test ($hbObj.ok -eq $true -and $hbObj.state -eq "active") "Agent A lease heartbeat -> 200"

    # Release Agent A -> Agent B automatically promoted!
    $relRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseA -Action lease_release
    $relObj = $relRaw | ConvertFrom-Json
    Assert-Test ($relObj.ok -eq $true -and $relObj.promoted_agent_id -eq "agent_b") "Agent A release promotes Agent B" "promoted=$($relObj.promoted_agent_id)"

    # Verify /lease/status shows agent_b and does NOT leak secret lease_id or ticket_id
    $lsRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -Action lease_status
    $lsObj = $lsRaw | ConvertFrom-Json
    $leaked = ($lsRaw -match 'wc_[0-9a-f]{32}') -or ($lsRaw -match 'tkt_[0-9a-f]{32}')
    Assert-Test ($lsObj.holder.agent_id -eq "agent_b" -and -not $leaked) "lease/status shows agent_b without leaking secrets"

    # Agent B claims its promoted lease using secret ticket_id!
    $lbRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -AgentId "agent_b" -TicketId $ticketB -Action lease_acquire
    $lbObj = $lbRaw | ConvertFrom-Json
    $leaseB = [string]$lbObj.lease_id
    Assert-Test ($lbObj.state -eq "granted" -and $leaseB.StartsWith("wc_")) "Agent B claims promoted lease via ticket_id"

    Write-Host ""
    Write-Host "=== 6. Real Window Capture Cascade (wgc -> printwindow -> dota_jpeg) ==="
    # Unleased mode=dota_jpeg MUST be rejected (409) because it triggers Netcon!
    $rUnleasedJpeg = Invoke-HttpRaw -Url "$baseUrl/capture?mode=dota_jpeg&format=jpeg" -Token $token
    Assert-Test ($rUnleasedJpeg.StatusCode -eq 409) "Unleased GET /capture?mode=dota_jpeg -> 409" "status=$($rUnleasedJpeg.StatusCode)"

    $sessionId = (Get-Process -Id $PID).SessionId
    $capOutDir = Join-Path $tmpRoot "captures"
    $capRaw = (& powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -CaptureMode "auto" -CaptureFormat "jpeg" -Quality 85 -OutDir $capOutDir -FrameName "auto_frame" -Action capture) -join "`n"
    $capExit = $LASTEXITCODE
    $capObj = $null
    try { $capObj = $capRaw | ConvertFrom-Json } catch {}
    $savedTo = if ($capObj -and ($capObj.PSObject.Properties.Name -contains "saved_to") -and $capObj.saved_to) { [string]$capObj.saved_to } else { "" }
    [byte[]]$jpegBytes = New-Object byte[] 0
    if ($savedTo -and (Test-Path $savedTo)) {
        $jpegBytes = [System.IO.File]::ReadAllBytes($savedTo)
    }
    $isJpegMagic = ($jpegBytes.Length -gt 3 -and $jpegBytes[0] -eq 0xFF -and $jpegBytes[1] -eq 0xD8 -and $jpegBytes[2] -eq 0xFF)
    $nbStr = if ($capObj -and ($capObj.PSObject.Properties.Name -contains "non_black_ratio") -and $capObj.non_black_ratio) { [string]$capObj.non_black_ratio } else { "0" }
    $nbRatio = [double]::Parse($nbStr, [System.Globalization.CultureInfo]::InvariantCulture)
    $observedAutoTier = if ($capObj -and ($capObj.PSObject.Properties.Name -contains "tier") -and $capObj.tier) { [string]$capObj.tier } else { "ERROR" }
    $observedAutoFallback = if ($capObj -and ($capObj.PSObject.Properties.Name -contains "fallback_notes") -and $capObj.fallback_notes) { [string]$capObj.fallback_notes } else { "" }
    $observedAutoNonBlack = $nbRatio
    $capDetail = if ($capExit -eq 0 -and $capObj) { "session=$sessionId tier=$observedAutoTier size=$($capObj.width)x$($capObj.height) nb=$nbRatio bytes=$($jpegBytes.Length) fallback=$observedAutoFallback" } else { "raw=$capRaw" }
    Assert-Test ($capExit -eq 0 -and $isJpegMagic -and $nbRatio -gt 0.1) "Capture mode=auto produces real non-black JPEG via 3-tier cascade" $capDetail

    # Explicitly exercise Tier 2 (printwindow) and report honest Session 0 limitation if non-interactive
    $pwRaw = Invoke-HttpRaw -Url "$baseUrl/capture?mode=printwindow&format=jpeg&quality=80" -Token $token
    $pwMagic = ($pwRaw.StatusCode -eq 200 -and $pwRaw.Bytes.Length -gt 3 -and $pwRaw.Bytes[0] -eq 0xFF -and $pwRaw.Bytes[1] -eq 0xD8 -and $pwRaw.Bytes[2] -eq 0xFF)
    $pwNb = if ($pwRaw.Headers.ContainsKey("X-WC-NonBlack-Ratio")) { [double]::Parse([string]$pwRaw.Headers["X-WC-NonBlack-Ratio"], [System.Globalization.CultureInfo]::InvariantCulture) } else { 0.0 }
    $pwTier = if ($pwRaw.Headers.ContainsKey("X-WC-Capture-Tier")) { [string]$pwRaw.Headers["X-WC-Capture-Tier"] } else { "" }
    if ($sessionId -eq 0) {
        Assert-Test ($pwRaw.StatusCode -eq 200 -and $pwMagic -and $pwTier -eq "printwindow") "Capture mode=printwindow returns valid HWND JPEG (Session 0 non-interactive: all-black expected; NOT proof of interactive pixels)" "session=0 nb=$pwNb bytes=$($pwRaw.Bytes.Length)"
    } else {
        Assert-Test ($pwRaw.StatusCode -eq 200 -and $pwMagic -and $pwNb -gt 0.1 -and $pwTier -eq "printwindow") "Capture mode=printwindow produces real non-black JPEG" "session=$sessionId nb=$pwNb bytes=$($pwRaw.Bytes.Length)"
    }

    Write-Host ""
    Write-Host "=== 7. Real Netcon TCP Roundtrip ==="
    $conRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -Command "wc_probe" -TimeoutMs 500 -Action console
    $conObj = $conRaw | ConvertFrom-Json
    $conRespText = [string]$conObj.response
    Assert-Test ($conObj.ok -eq $true -and $conRespText.Contains("[WC][PROBE]") -and $conRespText.Contains("drow_g2")) "Netcon TCP wc_probe roundtrip" "resp=$($conRespText.Trim())"

    Write-Host ""
    Write-Host "=== 8. Incremental console.log Tailer & Truncation Reset ==="
    $logSample = @(
        "Info: start match",
        "Script Runtime Error: attempt to index nil value",
        "ERROR_FILEOPEN: missing particle foo.vpcf",
        "[WC][PROBE] {`"unit`":`"drow`",`"hits`":3}",
        "[WC][AUTOTEST] case=drow_g2 step=ready"
    ) -join "`r`n"
    [System.IO.File]::WriteAllText($testLogPath, ($logSample + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))

    $lg1Raw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -SinceOffset 0 -Action logs
    $lg1 = $lg1Raw | ConvertFrom-Json
    Assert-Test ($lg1.lua_errors -eq 1 -and $lg1.fileopen_errors -eq 1 -and $lg1.probes.Count -eq 1 -and $lg1.autotest_events.Count -eq 1) "console.log structured parsing (lua/fileopen/probes/autotest)" "next=$($lg1.next_offset)"

    [System.IO.File]::AppendAllText($testLogPath, "[WC][AUTOTEST] step=done`r`n", (New-Object System.Text.UTF8Encoding($false)))
    $lg2Raw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -SinceOffset ([long]$lg1.next_offset) -Action logs
    $lg2 = $lg2Raw | ConvertFrom-Json
    Assert-Test ($lg2.truncated -eq $false -and $lg2.lines.Count -eq 1 -and $lg2.lines[0] -like '*step=done*') "console.log incremental offset read"

    # Truncate log -> must detect truncation and reset to 0!
    [System.IO.File]::WriteAllText($testLogPath, "Fresh launch line`r`n", (New-Object System.Text.UTF8Encoding($false)))
    $lg3Raw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -SinceOffset ([long]$lg2.next_offset) -Action logs
    $lg3 = $lg3Raw | ConvertFrom-Json
    Assert-Test ($lg3.truncated -eq $true -and $lg3.lines.Count -eq 1 -and $lg3.lines[0] -eq "Fresh launch line") "console.log truncation reset to offset 0"

    Write-Host ""
    Write-Host "=== 9. Security Hard-Blocks (Hotkeys 403, Launch Flags 400, Console 403, Port Owner 403, Traversal 403) ==="
    $hkCases = @(
        @{ label = "LWin"; body = '{"key":"lwin","action":"tap"}' },
        @{ label = "Alt+Tab"; body = '{"key":"tab","modifiers":["alt"],"action":"tap"}' },
        @{ label = "Alt+F4"; body = '{"key":"f4","modifiers":["alt"],"action":"tap"}' },
        @{ label = "Alt+Space"; body = '{"key":"space","modifiers":["alt"],"action":"tap"}' },
        @{ label = "Shift+F10"; body = '{"key":"f10","modifiers":["shift"],"action":"tap"}' },
        @{ label = "Ctrl+Alt+Del"; body = '{"key":"delete","modifiers":["ctrl","alt"],"action":"tap"}' },
        @{ label = "Ctrl+Alt+F12"; body = '{"key":"f12","modifiers":["ctrl","alt"],"action":"tap"}' }
    )
    foreach ($hk in $hkCases) {
        $rHk = Invoke-HttpRaw -Url "$baseUrl/input/key" -Method "POST" -Token $token -LeaseId $leaseB -Body $hk.body
        Assert-Test ($rHk.StatusCode -eq 403) "Blocked dangerous hotkey $($hk.label) -> 403" "resp=$($rHk.Text)"
    }

    $flagCases = @(
        @{ label = "-vac"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["-vac"]}' },
        @{ label = "; calc.exe"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["; calc.exe"]}' },
        @{ label = "addon metachar"; body = '{"addon":"winter_coop;whoami","map":"winter_coop"}' },
        @{ label = "+exec"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["+exec","evil.cfg"]}' },
        @{ label = "netcon_port JSON override"; body = '{"addon":"winter_coop","map":"winter_coop","netcon_port":6379}' },
        @{ label = "netcon_port extra_flags override"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["-netconport","6379"]}' },
        @{ label = "+host_timescale NaN"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["+host_timescale","NaN"]}' },
        @{ label = "+host_timescale Infinity"; body = '{"addon":"winter_coop","map":"winter_coop","extra_flags":["+host_timescale","Infinity"]}' }
    )
    foreach ($fc in $flagCases) {
        $rFl = Invoke-HttpRaw -Url "$baseUrl/dota/launch" -Method "POST" -Token $token -LeaseId $leaseB -Body $fc.body
        Assert-Test ($rFl.StatusCode -eq 400) "Rejected unsafe launch flag $($fc.label) -> 400" "resp=$($rFl.Text)"
    }

    $consoleBadCases = @(
        @{ label = "semicolon chaining"; cmd = "wc_probe; calc.exe" },
        @{ label = "pipe chaining"; cmd = "wc_probe | whoami" },
        @{ label = "ampersand chaining"; cmd = "wc_probe & echo hi" },
        @{ label = "bind"; cmd = "bind f1 quit" },
        @{ label = "host_writeconfig"; cmd = "host_writeconfig evil" },
        @{ label = "connect"; cmd = "connect 127.0.0.1:6379" },
        @{ label = "exec"; cmd = "exec evil.cfg" },
        @{ label = "alias"; cmd = "alias x y" },
        @{ label = "con_logfile"; cmd = "con_logfile c:\evil.log" },
        @{ label = "script_execute"; cmd = "script_execute evil" },
        @{ label = "sv_cheats 2"; cmd = "sv_cheats 2" },
        @{ label = "host_timescale 99"; cmd = "host_timescale 99" },
        @{ label = "host_timescale NaN"; cmd = "host_timescale NaN" }
    )
    foreach ($cc in $consoleBadCases) {
        $cBody = (@{ command = $cc.cmd } | ConvertTo-Json -Compress)
        $rCc = Invoke-HttpRaw -Url "$baseUrl/console" -Method "POST" -Token $token -LeaseId $leaseB -Body $cBody
        Assert-Test ($rCc.StatusCode -eq 403) "Blocked /console $($cc.label) -> 403" "resp=$($rCc.Text)"
    }

    # Verify HTTP POST /input/resume blocked when --allow-remote-resume is not passed
    $rRes = Invoke-HttpRaw -Url "$baseUrl/input/resume" -Method "POST" -Token $token -LeaseId $leaseB -Body "{}"
    Assert-Test ($rRes.StatusCode -eq 403) "POST /input/resume disabled by default -> 403" "resp=$($rRes.Text)"

    # Non-dota port owner block: secondary bridge pointing at mock netcon WITHOUT --test-netcon-pid!
    $bridge2Port = Get-FreeTcpPort
    $baseUrl2 = "http://127.0.0.1:$bridge2Port"
    $bridge2Args = @(
        "--bind", "127.0.0.1",
        "--port", "$bridge2Port",
        "--netcon-port", "$netconPort",
        "--data-dir", $bridge2DataDir,
        "--token-file", $bridge2TokenFile,
        "--no-hooks",
        "--ttl-minutes", "5"
    )
    $bridge2Proc = Start-NativeProcess -FilePath $testExe -ArgList $bridge2Args -StdOutPath $bridge2OutPath -StdErrPath $bridge2ErrPath
    $d2 = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $d2 -and -not $bridge2Proc.HasExited -and -not (Test-Path $bridge2TokenFile)) { Start-Sleep -Milliseconds 100 }
    if ($bridge2Proc.HasExited -or -not (Test-Path $bridge2TokenFile)) {
        Assert-Test $false "Secondary bridge started for non-dota port owner test"
    } else {
        $tok2 = (Get-Content -Path $bridge2TokenFile -Raw).Trim()
        $h2 = Invoke-HttpRaw -Url "$baseUrl2/health" -Token $tok2
        $h2Obj = $h2.Text | ConvertFrom-Json
        Assert-Test ($h2.StatusCode -eq 200 -and $h2Obj.netcon_connected -eq $false) "Secondary bridge /health refuses to probe non-dota port owner" "netcon_connected=$($h2Obj.netcon_connected)"
        $l2 = Invoke-HttpRaw -Url "$baseUrl2/lease/acquire" -Method "POST" -Token $tok2 -Body '{"agent_id":"sec_agent","ttl_sec":60,"wait_sec":0}'
        $l2Id = [string](($l2.Text | ConvertFrom-Json).lease_id)
        $c2 = Invoke-HttpRaw -Url "$baseUrl2/console" -Method "POST" -Token $tok2 -LeaseId $l2Id -Body '{"command":"wc_probe"}'
        $c2Obj = $c2.Text | ConvertFrom-Json
        Assert-Test ($c2.StatusCode -eq 403 -and $c2Obj.error -eq "netcon_port_not_owned_by_dota") "Non-dota Netcon port owner refused -> 403 netcon_port_not_owned_by_dota" "resp=$($c2.Text)"
        try { $bridge2Proc.Kill(); $bridge2Proc.WaitForExit(2000) | Out-Null } catch {}
        $bridge2Proc = $null
    }

    Write-Host ""
    Write-Host "=== 9b. In-Process Regressions (M3 remote-resume lock + C1 deadlock stress) ==="
    [void][System.Reflection.Assembly]::LoadFrom($testExe)

    # M3: allowRemoteResume=false MUST NOT clear pause on release+acquire!
    $lqNoResume = New-Object WinterCoop.DotaBridge.LeaseQueue
    $ksNoResume = New-Object WinterCoop.DotaBridge.KillSwitch($false, $false)
    $ksNoResume.ActiveLeaseCheck = [System.Delegate]::CreateDelegate([Func[bool]], $lqNoResume, "get_HasActiveLeaseFast")
    $ksNoResume.ActiveLeaseIdGetter = [System.Delegate]::CreateDelegate([Func[string]], $lqNoResume, "get_ActiveLeaseIdFast")
    $lqNoResume.OnNewLeaseGranted = [System.Delegate]::CreateDelegate([Action[string, string]], $ksNoResume, "NotifyNewLeaseGranted")
    $la1 = $lqNoResume.Acquire("ag_one", "p1", 60, 0)
    $ksNoResume.PauseInputByHuman("mouse_gt_80px")
    $pausedAfterMouse = $ksNoResume.InputPausedByHuman
    $null = $lqNoResume.Release($la1.GrantedLeaseId)
    $la2 = $lqNoResume.Acquire("ag_two", "p2", 60, 0)
    $stillPausedAfterNewLease = $ksNoResume.InputPausedByHuman
    $null = $ksNoResume.ResumeInput("local_console")
    $clearedByLocal = -not $ksNoResume.InputPausedByHuman
    $null = $lqNoResume.Release($la2.GrantedLeaseId)
    $ksNoResume.Dispose()
    Assert-Test ($pausedAfterMouse -and $stillPausedAfterNewLease -and $clearedByLocal) "M3: --allow-remote-resume=false keeps human pause locked across release+acquire" "paused=$pausedAfterMouse afterNewLease=$stillPausedAfterNewLease clearedLocal=$clearedByLocal"

    # M3 positive polarity: allowRemoteResume=true DOES clear pause on new lease
    $lqAllow = New-Object WinterCoop.DotaBridge.LeaseQueue
    $ksAllow = New-Object WinterCoop.DotaBridge.KillSwitch($false, $true)
    $ksAllow.ActiveLeaseIdGetter = [System.Delegate]::CreateDelegate([Func[string]], $lqAllow, "get_ActiveLeaseIdFast")
    $lqAllow.OnNewLeaseGranted = [System.Delegate]::CreateDelegate([Action[string, string]], $ksAllow, "NotifyNewLeaseGranted")
    $lb1 = $lqAllow.Acquire("ag_one", "p1", 60, 0)
    $ksAllow.PauseInputByHuman("mouse_gt_80px")
    $null = $lqAllow.Release($lb1.GrantedLeaseId)
    $lb2 = $lqAllow.Acquire("ag_two", "p2", 60, 0)
    $clearedByNewLease = -not $ksAllow.InputPausedByHuman
    $null = $lqAllow.Release($lb2.GrantedLeaseId)
    $ksAllow.Dispose()
    Assert-Test $clearedByNewLease "M3 polarity: allowRemoteResume=true clears pause on new lease"

    # C1: Concurrent lock-order stress (LeaseQueue <-> KillSwitch) via real PS Runspaces + CLR delegates MUST finish cleanly with zero deadlock!
    $lqStress = New-Object WinterCoop.DotaBridge.LeaseQueue
    $ksStress = New-Object WinterCoop.DotaBridge.KillSwitch($false, $true)
    $ksStress.ActiveLeaseCheck = [System.Delegate]::CreateDelegate([Func[bool]], $lqStress, "get_HasActiveLeaseFast")
    $ksStress.ActiveLeaseIdGetter = [System.Delegate]::CreateDelegate([Func[string]], $lqStress, "get_ActiveLeaseIdFast")
    $lqStress.OnNewLeaseGranted = [System.Delegate]::CreateDelegate([Action[string, string]], $ksStress, "NotifyNewLeaseGranted")

    $psLease = [powershell]::Create()
    $psPause = [powershell]::Create()
    try {
        [void]$psLease.AddScript({
            param($lq)
            for ($i = 0; $i -lt 250; $i++) {
                $r = $lq.Acquire(("st_" + ($i % 5)), "stress", 60, 0)
                if ($r.HttpStatus -eq 200 -and $r.GrantedLeaseId) {
                    $null = $lq.Heartbeat($r.GrantedLeaseId, 60)
                    $null = $lq.Release($r.GrantedLeaseId)
                }
            }
        }).AddArgument($lqStress)

        [void]$psPause.AddScript({
            param($ks, $lq)
            for ($i = 0; $i -lt 250; $i++) {
                $null = $lq.HasActiveLeaseFast
                $null = $lq.ActiveLeaseIdFast
                $ks.PauseInputByHuman("stress_$i")
                $null = $ks.ResumeInput("stress_$i")
            }
        }).AddArgument($ksStress).AddArgument($lqStress)

        $arLease = $psLease.BeginInvoke()
        $arPause = $psPause.BeginInvoke()
        $waitLease = $arLease.AsyncWaitHandle.WaitOne(10000)
        $waitPause = $arPause.AsyncWaitHandle.WaitOne(10000)
        $stressDone = ($waitLease -and $waitPause)
        $errCount = 0
        if ($stressDone) {
            try { $null = $psLease.EndInvoke($arLease) } catch { $errCount++ }
            try { $null = $psPause.EndInvoke($arPause) } catch { $errCount++ }
            $errCount += $psLease.Streams.Error.Count + $psPause.Streams.Error.Count
        }
        Assert-Test ($stressDone -and $errCount -eq 0) "C1: Concurrent LeaseQueue + KillSwitch stress completes without deadlock" "completed=$stressDone errs=$errCount"
    } finally {
        $ksStress.Dispose()
        $psLease.Dispose()
        $psPause.Dispose()
    }

    Write-Host ""
    Write-Host "=== 10. Run Artifact Lifecycle, Path Traversal Block & Download ==="
    $rsRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -RunId "run_selftest_01" -AutotestCase "drow_g2" -Summary "bridge e2e" -Action run_start
    $rsObj = $rsRaw | ConvertFrom-Json
    Assert-Test ($rsObj.ok -eq $true -and $rsObj.run_id -eq "run_selftest_01") "POST /run/start"

    [System.IO.File]::AppendAllText($testLogPath, "[WC][PROBE] {`"case`":`"drow_g2`",`"status`":`"ok`"}`r`n", (New-Object System.Text.UTF8Encoding($false)))

    # Save captured frame into run folder
    $saveCap = Invoke-HttpRaw -Url "$baseUrl/capture?mode=auto&run_id=run_selftest_01&name=frame01" -Token $token -LeaseId $leaseB
    Assert-Test ($saveCap.StatusCode -eq 200 -and $saveCap.Headers["X-WC-Saved-Path"] -eq "frames/frame01.jpg") "Capture saved to active run folder" "saved=$($saveCap.Headers['X-WC-Saved-Path'])"

    $rfRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -RunId "run_selftest_01" -Outcome "pass" -Summary "all ok" -Action run_finish
    $rfObj = $rfRaw | ConvertFrom-Json
    Assert-Test ($rfObj.ok -eq $true -and $rfObj.manifest.status -eq "finished" -and $rfObj.manifest.probe_count -ge 1) "POST /run/finish extracts console.log + probes.jsonl" "probes=$($rfObj.manifest.probe_count)"

    # Path traversal, sibling prefix (runs_evil), percent smuggling & Windows reserved device names
    foreach ($badPath in @("../../secret", "..%2f..%2fsecret", "C:\Windows\win.ini", "frames/../../session.token", "../runs_evil/secret.txt", "..%252fruns_evil%252fsecret.txt", "CON", "NUL.txt", "frames/COM1.jpg", "frames/foo%25bar.jpg")) {
        $rTr = Invoke-HttpRaw -Url ("$baseUrl/run/file?run_id=run_selftest_01&path=" + $badPath) -Token $token
        Assert-Test ($rTr.StatusCode -eq 400 -or $rTr.StatusCode -eq 403) "Path traversal/reserved blocked ($badPath) -> $($rTr.StatusCode)"
    }
    foreach ($badRunId in @("CON", "NUL", "runs_evil")) {
        $rRid = Invoke-HttpRaw -Url ("$baseUrl/run/file?run_id=$badRunId&path=secret.txt") -Token $token
        $noLeak = ($rRid.Text -notmatch 'TOP_SECRET_EVIL_SIBLING')
        Assert-Test (($rRid.StatusCode -eq 400 -or $rRid.StatusCode -eq 404 -or $rRid.StatusCode -eq 403) -and $noLeak) "Reserved/sibling run_id blocked ($badRunId) -> $($rRid.StatusCode)"
    }

    # Download artifacts via remote_client.ps1
    $dlRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -RunId "run_selftest_01" -OutDir $downloadDir -Action run_download
    $dlObj = $dlRaw | ConvertFrom-Json
    $dlFrame = Join-Path $downloadDir "frames\frame01.jpg"
    $dlFrameOk = (Test-Path $dlFrame) -and ([System.IO.File]::ReadAllBytes($dlFrame)[0] -eq 0xFF)
    Assert-Test ($dlObj.ok -eq $true -and (Test-Path (Join-Path $downloadDir "manifest.json")) -and (Test-Path (Join-Path $downloadDir "console.log")) -and (Test-Path (Join-Path $downloadDir "probes.jsonl")) -and $dlFrameOk) "remote_client.ps1 run_download retrieves all artifacts" "files=$($dlObj.downloaded -join ',')"

    Write-Host ""
    Write-Host "=== 11. Kill-Switch Enforcement (POST /kill -> 503) ==="
    $killRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -KillReason "selftest_kill" -Action kill
    $killObj = $killRaw | ConvertFrom-Json
    Assert-Test ($killObj.ok -eq $true -and $killObj.kill_switch_tripped -eq $true) "POST /kill trips kill switch"

    foreach ($ep in @(
        @{ m = "GET"; p = "/capture?mode=auto"; b = "" },
        @{ m = "POST"; p = "/input/click"; b = '{"button":"left","nx":0.5,"ny":0.5}' },
        @{ m = "POST"; p = "/console"; b = '{"command":"wc_probe"}' },
        @{ m = "POST"; p = "/dota/launch"; b = '{"addon":"winter_coop","map":"winter_coop"}' }
    )) {
        $rK = Invoke-HttpRaw -Url ($baseUrl + $ep.p) -Method $ep.m -Token $token -LeaseId $leaseB -Body $ep.b
        Assert-Test ($rK.StatusCode -eq 503) "Post-kill $($ep.m) $($ep.p) -> 503" "status=$($rK.StatusCode)"
    }

    $hAfter = Invoke-HttpRaw -Url "$baseUrl/health" -Token $token
    $hAfterObj = $hAfter.Text | ConvertFrom-Json
    Assert-Test ($hAfter.StatusCode -eq 200 -and $hAfterObj.kill_switch_tripped -eq $true) "GET /health still 200 reporting kill_switch_tripped=true"
}
finally {
    Write-Host ""
    Write-Host "=== Cleanup ==="
    if ($bridge2Proc -and -not $bridge2Proc.HasExited) {
        try { $bridge2Proc.Kill(); $bridge2Proc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($bridgeProc -and -not $bridgeProc.HasExited) {
        try { $bridgeProc.Kill(); $bridgeProc.WaitForExit(3000) | Out-Null } catch {}
    }
    try { [System.IO.File]::WriteAllText($winStopPath, "stop") } catch {}
    try { [System.IO.File]::WriteAllText($netconStopPath, "stop") } catch {}
    Start-Sleep -Milliseconds 300
    if ($winProc -and -not $winProc.HasExited) {
        try { $winProc.Kill(); $winProc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($netconProc -and -not $netconProc.HasExited) {
        try { $netconProc.Kill(); $netconProc.WaitForExit(2000) | Out-Null } catch {}
    }
    if (Test-Path $tmpRoot) {
        Remove-Item -Path $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "============================================================"
Write-Host "  TEST SUMMARY: PASS=$passCount FAIL=$failCount"
Write-Host "  OBSERVED CAPTURE TIER (mode=auto): $observedAutoTier (non_black=$observedAutoNonBlack)"
if ($observedAutoFallback) {
    Write-Host "  CAPTURE FALLBACK NOTES: $observedAutoFallback"
}
Write-Host "============================================================"

if ($failCount -gt 0) { exit 1 }
exit 0
