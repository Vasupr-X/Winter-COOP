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
$bridge3OutPath = Join-Path $tmpRoot "bridge3.out.log"
$bridge3ErrPath = Join-Path $tmpRoot "bridge3.err.log"
$bridge3TokenFile = Join-Path $testTokenDir "session3.token"
$bridge3DataDir = Join-Path $tmpRoot "data3"
$bridge4OutPath = Join-Path $tmpRoot "bridge4.out.log"
$bridge4ErrPath = Join-Path $tmpRoot "bridge4.err.log"
$bridge4TokenFile = Join-Path $testTokenDir "session4.token"
$bridge4DataDir = Join-Path $tmpRoot "data4"
$vc2ScriptPath = Join-Path $tmpRoot "mock_vconsole2.ps1"
$vc2ReadyPath = Join-Path $tmpRoot "mock_vconsole2.ready"
$vc2StopPath = Join-Path $tmpRoot "mock_vconsole2.stop"
$vc2RxPath = Join-Path $tmpRoot "mock_vconsole2.rx.log"
$vc2LogPath = Join-Path $testLogDir "vc2_console.log"
$vc2NoAckFlag = Join-Path $tmpRoot "mock_vconsole2.noack"
$vc2BadVerFlag = Join-Path $tmpRoot "mock_vconsole2.badver"
$burstDownloadDir = Join-Path $tmpRoot "burst downloaded"

$passCount = 0
$failCount = 0
$observedAutoTier = "NONE"
$observedAutoFallback = ""
$observedAutoNonBlack = 0.0

$winProc = $null
$netconProc = $null
$vc2Proc = $null
$bridgeProc = $null
$bridge2Proc = $null
$bridge3Proc = $null
$bridge4Proc = $null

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
        "--pilot-policy", "full",
        "--vconsole-protocol", "plaintext",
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
    Assert-Test ($hExit -eq 0 -and $healthObj.ok -eq $true -and $healthObj.netcon_connected -eq $true -and ($healthObj.PSObject.Properties.Name -contains "armed_for_dota_focus")) "GET /health via remote_client.ps1 (netcon_connected=true, armed_for_dota_focus exposed)" "hooks=$($healthObj.hooks_active) armed=$($healthObj.armed_for_dota_focus)"

    $rStatus = Invoke-HttpRaw -Url "$baseUrl/status" -Token $token
    $statusObj = $rStatus.Text | ConvertFrom-Json
    Assert-Test ($rStatus.StatusCode -eq 200 -and $statusObj.dota.dota_root -eq $mockDotaRoot -and $statusObj.dota.console_log_path -eq $testLogPath -and ($statusObj.PSObject.Properties.Name -contains "armed_for_dota_focus")) "GET /status -> 200 with exact paths containing spaces & armed_for_dota_focus" "dota_root=$($statusObj.dota.dota_root) armed=$($statusObj.armed_for_dota_focus)"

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
        "--pilot-policy", "full",
        "--vconsole-protocol", "plaintext",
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

    # M2: Deterministic in-process KillSwitch arming, foreground, key, hotkey, and mouse tests
    $dotaHwnd = [IntPtr]0x12345
    $otherHwnd = [IntPtr]0x67890
    $ksDet = New-Object WinterCoop.DotaBridge.KillSwitch($false, $false)
    $ksDetMouse = New-Object WinterCoop.DotaBridge.KillSwitch($false, $false)
    try {
        $fgChecker = [Func[IntPtr, bool]]{
            param($h)
            return ($h.ToInt64() -eq 0x12345)
        }
        $ksDet.TargetForegroundChecker = $fgChecker

        # 1. ArmForTargetFocus(15) -> armed=true, paused=true
        $ksDet.ArmForTargetFocus(15)
        Assert-Test ($ksDet.IsArmedForTargetFocus -and $ksDet.InputPausedByHuman) "M2-1: ArmForTargetFocus(15) sets armed=true and keeps input paused" "armed=$($ksDet.IsArmedForTargetFocus) paused=$($ksDet.InputPausedByHuman) reason=$($ksDet.InputPausedReason)"

        # 2. HandleForegroundEvent(otherHwnd) while armed -> stays paused (foreground_changed), disarmed
        $ksDet.HandleForegroundEvent($otherHwnd)
        Assert-Test ((-not $ksDet.IsArmedForTargetFocus) -and $ksDet.InputPausedByHuman -and $ksDet.InputPausedReason -eq "foreground_changed") "M2-2: Non-target foreground event disarms and pauses with foreground_changed" "armed=$($ksDet.IsArmedForTargetFocus) reason=$($ksDet.InputPausedReason)"

        # 3. Re-arm -> HandleForegroundEvent(dotaHwnd) -> unpaused and disarmed
        $ksDet.ArmForTargetFocus(15)
        $ksDet.HandleForegroundEvent($dotaHwnd)
        Assert-Test ((-not $ksDet.IsArmedForTargetFocus) -and (-not $ksDet.InputPausedByHuman)) "M2-3: Target Dota 2 focus activates session (unpaused + disarmed)" "armed=$($ksDet.IsArmedForTargetFocus) paused=$($ksDet.InputPausedByHuman)"

        # 4. Subsequent HandleForegroundEvent(otherHwnd) -> immediately re-paused (foreground_changed)
        $ksDet.HandleForegroundEvent($otherHwnd)
        Assert-Test ($ksDet.InputPausedByHuman -and $ksDet.InputPausedReason -eq "foreground_changed") "M2-4: Subsequent focus switch immediately re-pauses (foreground_changed)" "reason=$($ksDet.InputPausedReason)"

        # 5. Re-arm -> focus Dota -> physical VK_A pauses (owner_key); injected VK_A stays unpaused
        $ksDet.ArmForTargetFocus(15)
        $ksDet.HandleForegroundEvent($dotaHwnd)
        $null = $ksDet.HandleKeyEvent(0x41, $true, $false, $true)
        $injKeyOk = (-not $ksDet.InputPausedByHuman)
        $null = $ksDet.HandleKeyEvent(0x41, $true, $false, $false)
        $physKeyPaused = ($ksDet.InputPausedByHuman -and $ksDet.InputPausedReason -eq "owner_key")
        Assert-Test ($injKeyOk -and $physKeyPaused) "M2-5: Injected key stays active; physical key pauses (owner_key)" "injOk=$injKeyOk physPaused=$physKeyPaused reason=$($ksDet.InputPausedReason)"

        # 6. Ctrl+Alt+F12 trips irreversible KillSwitchTripped=true
        $null = $ksDet.HandleKeyEvent(0xA2, $true, $false, $false) # VK_LCONTROL
        $null = $ksDet.HandleKeyEvent(0xA4, $true, $false, $false) # VK_LMENU
        $trippedRet = $ksDet.HandleKeyEvent(0x7B, $true, $false, $false) # VK_F12
        $resumeDenied = (-not $ksDet.ResumeInput("try_after_kill"))
        Assert-Test ($trippedRet -and $ksDet.KillSwitchTripped -and $resumeDenied) "M2-6: Ctrl+Alt+F12 trips irreversible kill switch" "tripped=$($ksDet.KillSwitchTripped) resumeDenied=$resumeDenied reason=$($ksDet.KillReason)"

        # 7. Mouse & Alt-Tab arming sequence: Alt-Tab or click-to-focus Dota activates cleanly (trailing WM_LBUTTONUP does not false-pause); subsequent physical click pauses!
        $ksDetMouse.TargetForegroundChecker = $fgChecker
        $ksDetMouse.ArmForTargetFocus(15)
        $null = $ksDetMouse.HandleKeyEvent(0xA4, $true, $false, $false) # Alt down while armed -> stays armed
        $stillArmedAlt = ($ksDetMouse.IsArmedForTargetFocus -and $ksDetMouse.InputPausedByHuman)
        $ksDetMouse.HandleMouseEvent(0x0201, 100, 100, $false) # WM_LBUTTONDOWN on Dota while armed -> stays armed
        $stillArmedClick = ($ksDetMouse.IsArmedForTargetFocus -and $ksDetMouse.InputPausedByHuman)
        $ksDetMouse.HandleForegroundEvent($dotaHwnd) # Dota becomes foreground -> ACTIVE!
        $ksDetMouse.HandleMouseEvent(0x0202, 100, 100, $false) # trailing WM_LBUTTONUP -> stays active
        $activeAfterClickFocus = (-not $ksDetMouse.InputPausedByHuman -and -not $ksDetMouse.IsArmedForTargetFocus)
        $ksDetMouse.HandleMouseEvent(0x0201, 100, 100, $true) # WM_LBUTTONDOWN injected -> stays active
        $injMouseOk = (-not $ksDetMouse.InputPausedByHuman)
        $ksDetMouse.HandleMouseEvent(0x0201, 100, 100, $false) # subsequent WM_LBUTTONDOWN physical -> pauses!
        $physMousePaused = ($ksDetMouse.InputPausedByHuman -and $ksDetMouse.InputPausedReason -eq "owner_mouse")
        Assert-Test ($stillArmedAlt -and $stillArmedClick -and $activeAfterClickFocus -and $injMouseOk -and $physMousePaused) "M2-7: Alt-Tab/click-to-focus activates cleanly; injected stays active; subsequent physical click pauses (owner_mouse)" "alt=$stillArmedAlt clk=$stillArmedClick act=$activeAfterClickFocus injOk=$injMouseOk physPaused=$physMousePaused reason=$($ksDetMouse.InputPausedReason)"
    } finally {
        $ksDet.Dispose()
        $ksDetMouse.Dispose()
    }

    # Minor #5: ComposeContactSheet returns false + error instead of throwing on corrupt frame(s)
    Add-Type -AssemblyName System.Drawing
    $badFirstFrames = New-Object 'System.Collections.Generic.List[WinterCoop.DotaBridge.BurstFrameData]'
    $badFd1 = New-Object WinterCoop.DotaBridge.BurstFrameData
    $badFd1.Index = 1; $badFd1.TMs = 0; $badFd1.Bytes = [byte[]]@(1, 2, 3, 4)
    $badFirstFrames.Add($badFd1)
    [byte[]]$csOut = $null; [int]$csW = 0; [int]$csH = 0; [string]$csErr = $null
    $csOk1 = [WinterCoop.DotaBridge.CaptureManager]::ComposeContactSheet($badFirstFrames, 78, [ref]$csOut, [ref]$csW, [ref]$csH, [ref]$csErr)
    Assert-Test ((-not $csOk1) -and (-not [string]::IsNullOrEmpty($csErr))) "Minor #5: ComposeContactSheet returns false + error on corrupt first frame" "err=$csErr"

    $tinyMs = New-Object System.IO.MemoryStream
    $tinyBmp = New-Object System.Drawing.Bitmap(16, 16)
    try { $tinyBmp.Save($tinyMs, [System.Drawing.Imaging.ImageFormat]::Jpeg); $tinyJpg = $tinyMs.ToArray() } finally { $tinyBmp.Dispose(); $tinyMs.Dispose() }
    $badSecondFrames = New-Object 'System.Collections.Generic.List[WinterCoop.DotaBridge.BurstFrameData]'
    $goodFd = New-Object WinterCoop.DotaBridge.BurstFrameData
    $goodFd.Index = 1; $goodFd.TMs = 0; $goodFd.Bytes = $tinyJpg
    $badFd2 = New-Object WinterCoop.DotaBridge.BurstFrameData
    $badFd2.Index = 2; $badFd2.TMs = 200; $badFd2.Bytes = [byte[]]@(9, 8, 7, 6)
    $badSecondFrames.Add($goodFd); $badSecondFrames.Add($badFd2)
    $csOut = $null; $csW = 0; $csH = 0; $csErr = $null
    $csOk2 = [WinterCoop.DotaBridge.CaptureManager]::ComposeContactSheet($badSecondFrames, 78, [ref]$csOut, [ref]$csW, [ref]$csH, [ref]$csErr)
    Assert-Test ((-not $csOk2) -and ($csErr -like 'contact_sheet_exception:*')) "Minor #5: ComposeContactSheet catches corrupt second frame cleanly" "err=$csErr"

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
    Write-Host "=== 10b. Burst Capture + Compact Contact Sheet (GET /capture/burst) ==="
    # M1: Unleased GET /capture/burst MUST return 409 Conflict unconditionally (even without run_id!)
    $rBurstNoLease = Invoke-HttpRaw -Url "$baseUrl/capture/burst?count=2&interval_ms=200&mode=auto" -Token $token
    Assert-Test ($rBurstNoLease.StatusCode -eq 409) "M1: Unleased GET /capture/burst -> 409 Conflict" "status=$($rBurstNoLease.StatusCode) resp=$($rBurstNoLease.Text)"

    $brsStartRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -RunId "run_burst_01" -AutotestCase "burst_test" -Summary "burst e2e" -Action run_start
    $brsStartObj = $brsStartRaw | ConvertFrom-Json
    Assert-Test ($brsStartObj.ok -eq $true) "POST /run/start for burst capture"

    # Minor #6: Non-numeric query params rejected with 400 invalid_burst_param
    foreach ($badBp in @("count=abc&interval_ms=200", "count=2&interval_ms=xyz", "count=2&interval_ms=200&quality=bad")) {
        $rBadBp = Invoke-HttpRaw -Url "$baseUrl/capture/burst?$badBp" -Token $token -LeaseId $leaseB
        Assert-Test ($rBadBp.StatusCode -eq 400 -and $rBadBp.Text -match 'invalid_burst_param') "Minor #6: Burst invalid param ($badBp) -> 400 invalid_burst_param" "resp=$($rBadBp.Text)"
    }

    $rBurstBudget = Invoke-HttpRaw -Url "$baseUrl/capture/burst?count=12&interval_ms=2000&mode=auto" -Token $token -LeaseId $leaseB
    Assert-Test ($rBurstBudget.StatusCode -eq 400 -and $rBurstBudget.Text -match 'burst_budget_exceeded') "Burst budget > 10000ms rejected -> 400 burst_budget_exceeded" "resp=$($rBurstBudget.Text)"

    $rBurstJpeg = Invoke-HttpRaw -Url "$baseUrl/capture/burst?count=2&interval_ms=200&mode=dota_jpeg" -Token $token -LeaseId $leaseB
    Assert-Test ($rBurstJpeg.StatusCode -eq 403 -and $rBurstJpeg.Text -match 'pilot_policy_denied') "Burst mode=dota_jpeg rejected -> 403 pilot_policy_denied" "resp=$($rBurstJpeg.Text)"

    $burstMode = if ($sessionId -eq 0) { "printwindow" } else { "auto" }
    $burstRaw = (& powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -RunId "run_burst_01" -BurstCount 4 -BurstIntervalMs 200 -FramePrefix "seq" -CaptureMode $burstMode -Quality 78 -Action burst) -join "`n"
    $burstExit = $LASTEXITCODE
    $burstObj = $null
    try { $burstObj = $burstRaw | ConvertFrom-Json } catch {}
    $hasBurstFrames = ($null -ne $burstObj) -and ($burstObj.PSObject.Properties.Name -contains "frames") -and ($null -ne $burstObj.frames)
    $monoOk = $hasBurstFrames -and (@($burstObj.frames).Count -eq 4)
    if ($monoOk) {
        $bfArr = @($burstObj.frames)
        for ($bi = 1; $bi -lt $bfArr.Count; $bi++) {
            if ([int]$bfArr[$bi].t_ms -le [int]$bfArr[$bi - 1].t_ms) { $monoOk = $false }
        }
    }
    $spanMs = if ($monoOk) { [int]@($burstObj.frames)[3].t_ms - [int]@($burstObj.frames)[0].t_ms } else { 0 }
    $burstSheetPath = if ($burstObj -and ($burstObj.PSObject.Properties.Name -contains "sheet_path")) { [string]$burstObj.sheet_path } else { "" }
    $burstDetail = if ($burstExit -eq 0 -and $hasBurstFrames) { "session=$sessionId mode=$burstMode span=${spanMs}ms tier=$($burstObj.tier) sheet=$burstSheetPath" } else { "raw=$burstRaw" }
    Assert-Test ($burstExit -eq 0 -and $burstObj -and $burstObj.ok -eq $true -and $burstObj.count -eq 4 -and $monoOk -and $spanMs -ge 400 -and $burstSheetPath -eq "frames/seq_sheet.jpg") "GET /capture/burst returns 4 monotonic frames + sheet_path" $burstDetail

    $null = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -LeaseId $leaseB -RunId "run_burst_01" -Outcome "pass" -Summary "burst ok" -Action run_finish
    $bdlRaw = & powershell -NoProfile -ExecutionPolicy Bypass -File $remoteClient -BaseUrl $baseUrl -Token $token -RunId "run_burst_01" -OutDir $burstDownloadDir -Action run_download
    $bdlObj = $bdlRaw | ConvertFrom-Json
    $allFramesMagicOk = $hasBurstFrames
    if ($hasBurstFrames) {
        foreach ($bf in @($burstObj.frames)) {
            $bfLocal = Join-Path $burstDownloadDir (([string]$bf.path) -replace '/', '\')
            if (-not (Test-Path $bfLocal)) { $allFramesMagicOk = $false; continue }
            $bb = [System.IO.File]::ReadAllBytes($bfLocal)
            if ($bb.Length -lt 4 -or $bb[0] -ne 0xFF -or $bb[1] -ne 0xD8 -or $bb[2] -ne 0xFF) { $allFramesMagicOk = $false }
        }
    }
    Assert-Test ($bdlObj.ok -eq $true -and $allFramesMagicOk) "All 4 individual burst frames saved & downloaded with valid JPEG magic"

    Add-Type -AssemblyName System.Drawing
    $sheetLocal = Join-Path $burstDownloadDir "frames\seq_sheet.jpg"
    $sheetValid = $false
    $sheetInfo = ""
    if (Test-Path $sheetLocal) {
        $sb = [System.IO.File]::ReadAllBytes($sheetLocal)
        if ($sb.Length -gt 100 -and $sb[0] -eq 0xFF -and $sb[1] -eq 0xD8 -and $sb[2] -eq 0xFF) {
            $sBmp = New-Object System.Drawing.Bitmap($sheetLocal)
            try {
                $sheetValid = ($sBmp.Width -ge 1200 -and $sBmp.Width -le 1300 -and $sBmp.Height -ge 200)
                $sheetInfo = "$($sBmp.Width)x$($sBmp.Height) bytes=$($sb.Length)"
            } finally {
                $sBmp.Dispose()
            }
        }
    }
    Assert-Test $sheetValid "Burst compact contact sheet seq_sheet.jpg valid JPEG (~1280px wide)" $sheetInfo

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

    Write-Host ""
    Write-Host "=== 12. Default vconsole_pilot Policy + Binary Mock VConsole2 (AINF 00 D4 / CMND) ==="
    # Reject invalid --pilot-policy fail-closed
    $badPolArgs = @("--bind", "127.0.0.1", "--port", "18898", "--pilot-policy", "bogus", "--no-hooks", "--token-file", $testTokenFile, "--data-dir", $testDataDir)
    $badPolQuoted = ($badPolArgs | ForEach-Object { Format-Win32Arg ([string]$_) }) -join ' '
    $pBadPol = Start-Process -FilePath $testExe -ArgumentList $badPolQuoted -NoNewWindow -Wait -PassThru -RedirectStandardError (Join-Path $tmpRoot "bad_pol.err")
    Assert-Test ($pBadPol.ExitCode -eq 3) "Reject invalid --pilot-policy -> exit 3" "exit=$($pBadPol.ExitCode)"

    # Static check: Input.cs must never invoke SetForegroundWindow
    $inputCsText = [System.IO.File]::ReadAllText((Join-Path $scriptDir "src\Input.cs"))
    Assert-Test ($inputCsText -notmatch 'SetForegroundWindow') "Input.cs contains zero SetForegroundWindow calls"

    # Unit check: BuildVConsole2CommandPacket 16-bit big-endian length for 300-byte command (totalLen=313 => 0x01, 0x39)
    $bigCmd = "echo " + ("A" * 295)
    $bigPkt = [WinterCoop.DotaBridge.DotaControl]::BuildVConsole2CommandPacket($bigCmd, [byte]0xD4)
    $bigMagic = [System.Text.Encoding]::ASCII.GetString($bigPkt, 0, 4)
    $bigLenOk = ($bigPkt.Length -eq 313 -and $bigPkt[4] -eq 0x00 -and $bigPkt[5] -eq 0xD4 -and $bigPkt[8] -eq 0x01 -and $bigPkt[9] -eq 0x39 -and $bigPkt[312] -eq 0x00)
    Assert-Test ($bigMagic -eq "CMND" -and $bigLenOk) "VConsole2 CMND 16-bit big-endian length encoding for 300-char cmd" "len=$($bigPkt.Length) b8=$($bigPkt[8]) b9=$($bigPkt[9])"

    # Seed mock VConsole2 console.log
    [System.IO.File]::WriteAllText($vc2LogPath, "Boot secret line`r`n", (New-Object System.Text.UTF8Encoding($false)))

    $vc2Port = Get-FreeTcpPort
    $vc2Script = @'
param([int]$Port, [string]$ReadyPath, [string]$StopPath, [string]$RxPath, [string]$LogPath, [string]$NoAckFlag, [string]$BadVerFlag)
function Read-ExactBytes($Stream, [byte[]]$Buf, [int]$Offset, [int]$Count) {
    $got = 0
    while ($got -lt $Count) {
        $n = $Stream.Read($Buf, $Offset + $got, $Count - $got)
        if ($n -le 0) { return $false }
        $got += $n
    }
    return $true
}
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
$listener.Start(16)
[System.IO.File]::WriteAllText($ReadyPath, "READY", (New-Object System.Text.UTF8Encoding($false)))
try {
    while (-not (Test-Path $StopPath)) {
        if (-not $listener.Pending()) {
            Start-Sleep -Milliseconds 20
            continue
        }
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 1000
            $stream = $client.GetStream()
            if (Test-Path $BadVerFlag) {
                [byte[]]$bad = @(0x41, 0x49, 0x4E, 0x46, 0x00, 0xD5, 0x00, 0x00, 0x00, 0x0A)
                $stream.Write($bad, 0, $bad.Length)
                $stream.Flush()
                Start-Sleep -Milliseconds 50
                continue
            }
            # 10-byte AINF 00 D4 header with totalLen=14 + 4 payload bytes (proves bridge drains AINF payload!)
            [byte[]]$ainf = @(0x41, 0x49, 0x4E, 0x46, 0x00, 0xD4, 0x00, 0x00, 0x00, 0x0E, 0xDE, 0xAD, 0xBE, 0xEF)
            $stream.Write($ainf, 0, $ainf.Length)
            $stream.Flush()

            [byte[]]$hdr = New-Object byte[] 12
            if (-not (Read-ExactBytes $stream $hdr 0 12)) { continue }
            $magic = [System.Text.Encoding]::ASCII.GetString($hdr, 0, 4)
            $pktLen = (([int]$hdr[8]) -shl 8) -bor ([int]$hdr[9])
            if ($magic -ne "CMND" -or $hdr[4] -ne 0x00 -or $hdr[5] -ne 0xD4 -or $hdr[6] -ne 0x00 -or $hdr[7] -ne 0x00 -or $hdr[10] -ne 0x00 -or $hdr[11] -ne 0x00 -or $pktLen -lt 13) {
                [System.IO.File]::AppendAllText($RxPath, ("BAD_HDR|" + $magic + "|" + $pktLen + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
                continue
            }
            $bodyLen = $pktLen - 12
            [byte[]]$body = New-Object byte[] $bodyLen
            if (-not (Read-ExactBytes $stream $body 0 $bodyLen)) { continue }
            $nullOk = ($body[$bodyLen - 1] -eq 0x00)
            $cmd = [System.Text.Encoding]::ASCII.GetString($body, 0, $bodyLen - 1)
            [System.IO.File]::AppendAllText($RxPath, ("OK|" + $pktLen + "|" + $nullOk + "|" + $cmd + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))

            # Always send sensitive raw console noise back over TCP to prove bridge NEVER exposes it!
            [byte[]]$junk = [System.Text.Encoding]::ASCII.GetBytes("PRNT_RAW_SECRET_VCONSOLE_DO_NOT_LEAK`r`n")
            $stream.Write($junk, 0, $junk.Length)
            $stream.Flush()

            if (-not (Test-Path $NoAckFlag)) {
                if ($cmd -eq "wc_probe") {
                    # Write >68 KB noise burst BEFORE marker to verify chunk-advancing pollOffset + 256-byte overlap!
                    $burstNoise = ("NOISE_PADDING_LINE_0123456789ABCDEF0123456789ABCDEF`r`n") * 1400
                    [System.IO.File]::AppendAllText($LogPath, ($burstNoise + "[WC][PROBE] {`"ok`":true,`"src`":`"vc2`"}`r`n"), (New-Object System.Text.UTF8Encoding($false)))
                } elseif ($cmd -eq "wc_autotest drow_g2") {
                    [System.IO.File]::AppendAllText($LogPath, "[WC][AUTOTEST] CASE_START case=drow_g2`r`n", (New-Object System.Text.UTF8Encoding($false)))
                } elseif ($cmd -eq "wc_autotest stop") {
                    [System.IO.File]::AppendAllText($LogPath, "[WC][AUTOTEST] STOPPED`r`n", (New-Object System.Text.UTF8Encoding($false)))
                }
            }
            Start-Sleep -Milliseconds 100
        } catch {
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
'@
    [System.IO.File]::WriteAllText($vc2ScriptPath, $vc2Script, (New-Object System.Text.UTF8Encoding($false)))
    $vc2Proc = Start-NativeProcess -FilePath "powershell.exe" -ArgList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $vc2ScriptPath, "-Port", "$vc2Port", "-ReadyPath", $vc2ReadyPath, "-StopPath", $vc2StopPath, "-RxPath", $vc2RxPath, "-LogPath", $vc2LogPath, "-NoAckFlag", $vc2NoAckFlag, "-BadVerFlag", $vc2BadVerFlag)
    $dVc2 = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $dVc2 -and -not (Test-Path $vc2ReadyPath)) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path $vc2ReadyPath)) { throw "Mock VConsole2 server did not start." }
    Assert-Test $true "Binary Mock VConsole2 server listening" "127.0.0.1:$vc2Port"

    # Launch Bridge 3 WITHOUT --pilot-policy to prove vconsole_pilot is the REAL DEFAULT!
    $bridge3Port = Get-FreeTcpPort
    $baseUrl3 = "http://127.0.0.1:$bridge3Port"
    $bridge3Args = @(
        "--bind", "127.0.0.1",
        "--port", "$bridge3Port",
        "--netcon-port", "$vc2Port",
        "--console-log", $vc2LogPath,
        "--data-dir", $bridge3DataDir,
        "--token-file", $bridge3TokenFile,
        "--test-target-pid", "$winPid",
        "--test-netcon-pid", "$($vc2Proc.Id)",
        "--vconsole-protocol", "vconsole2",
        "--no-hooks",
        "--ttl-minutes", "5"
    )
    $bridge3Proc = Start-NativeProcess -FilePath $testExe -ArgList $bridge3Args -StdOutPath $bridge3OutPath -StdErrPath $bridge3ErrPath
    $d3 = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $d3 -and -not $bridge3Proc.HasExited -and -not (Test-Path $bridge3TokenFile)) { Start-Sleep -Milliseconds 100 }
    if ($bridge3Proc.HasExited -or -not (Test-Path $bridge3TokenFile)) { throw "Bridge 3 (default vconsole_pilot) failed to start." }
    $tok3 = (Get-Content -Path $bridge3TokenFile -Raw).Trim()

    $h3 = Invoke-HttpRaw -Url "$baseUrl3/health" -Token $tok3
    $h3Obj = $h3.Text | ConvertFrom-Json
    Assert-Test ($h3.StatusCode -eq 200 -and $h3Obj.pilot_policy -eq "vconsole_pilot" -and $h3Obj.vconsole_protocol -eq "vconsole2") "Default policy is vconsole_pilot with vconsole2 protocol" "policy=$($h3Obj.pilot_policy) proto=$($h3Obj.vconsole_protocol)"

    $l3 = Invoke-HttpRaw -Url "$baseUrl3/lease/acquire" -Method "POST" -Token $tok3 -Body '{"agent_id":"pilot_agent","ttl_sec":120,"wait_sec":0}'
    $lease3 = [string](($l3.Text | ConvertFrom-Json).lease_id)

    # Hard-blocked endpoints in vconsole_pilot -> 403 pilot_policy_denied
    foreach ($blk in @(
        @{ m = "POST"; p = "/input/click"; b = '{"button":"left","nx":0.5,"ny":0.5}' },
        @{ m = "POST"; p = "/input/key"; b = '{"key":"q","action":"tap"}' },
        @{ m = "POST"; p = "/input/move"; b = '{"nx":0.5,"ny":0.5}' },
        @{ m = "POST"; p = "/input/hold"; b = '{"key":"q","hold_ms":100}' },
        @{ m = "POST"; p = "/input/resume"; b = '{}' },
        @{ m = "POST"; p = "/dota/launch"; b = '{"addon":"winter_coop","map":"winter_coop"}' },
        @{ m = "POST"; p = "/dota/stop"; b = '{}' },
        @{ m = "POST"; p = "/dota/restart"; b = '{"addon":"winter_coop","map":"winter_coop"}' },
        @{ m = "GET";  p = "/capture?mode=dota_jpeg"; b = "" },
        @{ m = "GET";  p = "/capture/burst?count=2&interval_ms=200&mode=dota_jpeg"; b = "" }
    )) {
        $rB = Invoke-HttpRaw -Url ($baseUrl3 + $blk.p) -Method $blk.m -Token $tok3 -LeaseId $lease3 -Body $blk.b
        Assert-Test ($rB.StatusCode -eq 403 -and $rB.Text -match 'pilot_policy_denied') "vconsole_pilot blocks $($blk.m) $($blk.p) -> 403 pilot_policy_denied" "status=$($rB.StatusCode)"
    }

    # Disallowed /console commands in vconsole_pilot -> 403 pilot_policy_denied
    foreach ($badCon in @("echo secret", "status", "wc_tt spawn", "wc_cmd reset", "wc_probe extra", "wc_autotest", "wc_autotest drow_g2 extra", "wc_autotest ../evil")) {
        $bcBody = (@{ command = $badCon } | ConvertTo-Json -Compress)
        $rBc = Invoke-HttpRaw -Url "$baseUrl3/console" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body $bcBody
        Assert-Test ($rBc.StatusCode -eq 403 -and $rBc.Text -match 'pilot_policy_denied') "vconsole_pilot blocks /console '$badCon' -> 403 pilot_policy_denied" "status=$($rBc.StatusCode)"
    }

    # Without live foreground / hooks in vconsole_pilot, /capture MUST return 423 owner_or_focus
    $rCapNoFg = Invoke-HttpRaw -Url "$baseUrl3/capture?mode=auto" -Token $tok3
    Assert-Test ($rCapNoFg.StatusCode -eq 423) "vconsole_pilot /capture fails closed without live foreground/hooks -> 423" "status=$($rCapNoFg.StatusCode)"

    # /logs in vconsole_pilot MUST filter strictly to [WC] lines (including error samples!)
    $rs3 = Invoke-HttpRaw -Url "$baseUrl3/run/start" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body '{"run_id":"pilot_log_test","test_case":"drow_g2"}'
    $mixedLog = @(
        "NON_WC_SECRET_LINE_1",
        "Script Runtime Error: NON_WC_SECRET_ERR",
        "ERROR_FILEOPEN: NON_WC_SECRET_FILE",
        "12/28 23:52:02 [Server] Player1: hello [WC] CHAT_LEAK_SECRET",
        "Player2: [WC][PROBE] FAKE_CHAT_PROBE",
        "[WC] allowed info line",
        "12/28 23:52:02 [VScript] [WC] valid timestamped line",
        "[WC][PROBE] {`"ok`":true}",
        "[WC][AUTOTEST] CASE_START case=drow_g2"
    ) -join "`r`n"
    [System.IO.File]::AppendAllText($vc2LogPath, ($mixedLog + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))

    $plg = Invoke-HttpRaw -Url "$baseUrl3/logs?since_offset=0&max_bytes=65536" -Token $tok3
    $plgObj = $plg.Text | ConvertFrom-Json
    $noNonWcLeak = ($plg.Text -notmatch 'NON_WC_SECRET') -and ($plg.Text -notmatch 'Boot secret line') -and ($plg.Text -notmatch 'CHAT_LEAK_SECRET') -and ($plg.Text -notmatch 'FAKE_CHAT_PROBE')
    Assert-Test ($plg.StatusCode -eq 200 -and $noNonWcLeak -and $plgObj.lines.Count -eq 4 -and $plgObj.probes.Count -eq 1 -and $plgObj.lua_errors -eq 1 -and $plgObj.fileopen_errors -eq 1 -and $plgObj.lua_error_samples.Count -eq 0 -and $plgObj.fileopen_error_samples.Count -eq 0) "vconsole_pilot /logs strictly filters to start-anchored [WC] lines (zero chat/mid-line leak)" "lines=$($plgObj.lines.Count) probes=$($plgObj.probes.Count) luaCnt=$($plgObj.lua_errors) foCnt=$($plgObj.fileopen_errors)"

    # /run/finish console.log artifact MUST also filter non-[WC] lines in vconsole_pilot
    $null = Invoke-HttpRaw -Url "$baseUrl3/run/finish" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body '{"run_id":"pilot_log_test","outcome":"pass"}'
    $rfLog = Invoke-HttpRaw -Url "$baseUrl3/run/file?run_id=pilot_log_test&path=console.log" -Token $tok3
    Assert-Test ($rfLog.StatusCode -eq 200 -and ($rfLog.Text -notmatch 'NON_WC_SECRET') -and ($rfLog.Text -notmatch 'CHAT_LEAK_SECRET') -and ($rfLog.Text -match 'valid timestamped line') -and ($rfLog.Text -match '\[WC\]\[PROBE\]')) "vconsole_pilot /run/finish console.log filters non-[WC] & mid-line chat [WC]"

    # Valid VConsole2 binary roundtrips: wc_probe, wc_autotest drow_g2, wc_autotest stop
    foreach ($vcCmd in @("wc_probe", "wc_autotest drow_g2", "wc_autotest stop")) {
        $vBody = (@{ command = $vcCmd; timeout_ms = 500 } | ConvertTo-Json -Compress)
        $rVc = Invoke-HttpRaw -Url "$baseUrl3/console" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body $vBody
        $vcObj = $rVc.Text | ConvertFrom-Json
        $emptyResp = ([string]$vcObj.response -eq "")
        $noLeak = ($rVc.Text -notmatch 'RAW_SECRET_VCONSOLE')
        Assert-Test ($rVc.StatusCode -eq 200 -and $vcObj.ok -eq $true -and $emptyResp -and $noLeak) "VConsole2 '$vcCmd' -> 200 with empty response (zero raw leak)" "elapsed=$($vcObj.elapsed_ms)ms"
    }
    $vcRxLines = @(Get-Content -Path $vc2RxPath | Where-Object { $_ -ne "" })
    $allHdrOk = ($vcRxLines.Count -eq 3) -and (@($vcRxLines | Where-Object { $_ -notmatch '^OK\|\d+\|True\|' }).Count -eq 0)
    Assert-Test $allHdrOk "Mock VConsole2 validated all 3 binary CMND headers + BE length + null terminator" "rx=$($vcRxLines -join '; ')"

    # Missing VScript marker -> 504 missing_vscript_ack
    [System.IO.File]::WriteAllText($vc2NoAckFlag, "1", (New-Object System.Text.UTF8Encoding($false)))
    $rNoAck = Invoke-HttpRaw -Url "$baseUrl3/console" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body '{"command":"wc_probe","timeout_ms":500}'
    $noAckObj = $rNoAck.Text | ConvertFrom-Json
    Assert-Test ($rNoAck.StatusCode -eq 504 -and $noAckObj.ok -eq $false -and $noAckObj.error -eq "missing_vscript_ack" -and [string]$noAckObj.response -eq "") "VConsole2 missing VScript marker -> 504 missing_vscript_ack" "resp=$($rNoAck.Text)"
    Remove-Item -Force $vc2NoAckFlag -ErrorAction SilentlyContinue

    # Bad AINF version header (00 D5) -> fail closed 502 unexpected_vconsole_version
    [System.IO.File]::WriteAllText($vc2BadVerFlag, "1", (New-Object System.Text.UTF8Encoding($false)))
    $rBadVer = Invoke-HttpRaw -Url "$baseUrl3/console" -Method "POST" -Token $tok3 -LeaseId $lease3 -Body '{"command":"wc_probe","timeout_ms":500}'
    $badVerObj = $rBadVer.Text | ConvertFrom-Json
    Assert-Test ($rBadVer.StatusCode -eq 502 -and $badVerObj.ok -eq $false -and $badVerObj.error -eq "unexpected_vconsole_version") "VConsole2 bad AINF header (00 D5) fails closed -> 502 unexpected_vconsole_version" "resp=$($rBadVer.Text)"
    Remove-Item -Force $vc2BadVerFlag -ErrorAction SilentlyContinue

    try { $bridge3Proc.Kill(); $bridge3Proc.WaitForExit(2000) | Out-Null } catch {}
    $bridge3Proc = $null

    Write-Host ""
    Write-Host "=== 13. strict_capture Policy Spot Check (bb816b5 parity) ==="
    $bridge4Port = Get-FreeTcpPort
    $baseUrl4 = "http://127.0.0.1:$bridge4Port"
    $bridge4Args = @(
        "--bind", "127.0.0.1",
        "--port", "$bridge4Port",
        "--pilot-policy", "strict_capture",
        "--data-dir", $bridge4DataDir,
        "--token-file", $bridge4TokenFile,
        "--test-target-pid", "$winPid",
        "--no-hooks",
        "--ttl-minutes", "5"
    )
    $bridge4Proc = Start-NativeProcess -FilePath $testExe -ArgList $bridge4Args -StdOutPath $bridge4OutPath -StdErrPath $bridge4ErrPath
    $d4 = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $d4 -and -not $bridge4Proc.HasExited -and -not (Test-Path $bridge4TokenFile)) { Start-Sleep -Milliseconds 100 }
    if ($bridge4Proc.HasExited -or -not (Test-Path $bridge4TokenFile)) { throw "Bridge 4 (strict_capture) failed to start." }
    $tok4 = (Get-Content -Path $bridge4TokenFile -Raw).Trim()

    $h4 = Invoke-HttpRaw -Url "$baseUrl4/health" -Token $tok4
    $h4Obj = $h4.Text | ConvertFrom-Json
    Assert-Test ($h4.StatusCode -eq 200 -and $h4Obj.pilot_policy -eq "strict_capture") "strict_capture /health -> 200"
    foreach ($scEp in @(
        @{ m = "GET"; p = "/logs"; b = "" },
        @{ m = "GET"; p = "/status"; b = "" },
        @{ m = "POST"; p = "/console"; b = '{"command":"wc_probe"}' },
        @{ m = "POST"; p = "/input/click"; b = '{"button":"left"}' },
        @{ m = "POST"; p = "/dota/launch"; b = '{"addon":"winter_coop","map":"winter_coop"}' },
        @{ m = "GET"; p = "/capture?mode=auto"; b = "" },
        @{ m = "GET"; p = "/capture/burst?count=2&interval_ms=200"; b = "" }
    )) {
        $rSc = Invoke-HttpRaw -Url ($baseUrl4 + $scEp.p) -Method $scEp.m -Token $tok4 -Body $scEp.b
        Assert-Test ($rSc.StatusCode -eq 423 -or $rSc.StatusCode -eq 403) "strict_capture blocks $($scEp.m) $($scEp.p) -> $($rSc.StatusCode)"
    }
    try { $bridge4Proc.Kill(); $bridge4Proc.WaitForExit(2000) | Out-Null } catch {}
    $bridge4Proc = $null
}
finally {
    Write-Host ""
    Write-Host "=== Cleanup ==="
    if ($bridge4Proc -and -not $bridge4Proc.HasExited) {
        try { $bridge4Proc.Kill(); $bridge4Proc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($bridge3Proc -and -not $bridge3Proc.HasExited) {
        try { $bridge3Proc.Kill(); $bridge3Proc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($bridge2Proc -and -not $bridge2Proc.HasExited) {
        try { $bridge2Proc.Kill(); $bridge2Proc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($bridgeProc -and -not $bridgeProc.HasExited) {
        try { $bridgeProc.Kill(); $bridgeProc.WaitForExit(3000) | Out-Null } catch {}
    }
    try { [System.IO.File]::WriteAllText($winStopPath, "stop") } catch {}
    try { [System.IO.File]::WriteAllText($netconStopPath, "stop") } catch {}
    try { [System.IO.File]::WriteAllText($vc2StopPath, "stop") } catch {}
    Start-Sleep -Milliseconds 300
    if ($winProc -and -not $winProc.HasExited) {
        try { $winProc.Kill(); $winProc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($netconProc -and -not $netconProc.HasExited) {
        try { $netconProc.Kill(); $netconProc.WaitForExit(2000) | Out-Null } catch {}
    }
    if ($vc2Proc -and -not $vc2Proc.HasExited) {
        try { $vc2Proc.Kill(); $vc2Proc.WaitForExit(2000) | Out-Null } catch {}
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
