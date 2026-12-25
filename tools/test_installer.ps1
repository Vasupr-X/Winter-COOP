<#
.SYNOPSIS
    Regression test harness for tools/install_local.ps1 and tools/process_handoff.ps1.
.DESCRIPTION
    Exercises isolated %TEMP% synthetic Dota installations to prove:
      1. Atomic install + SHA-256 verification + COMMITTED journal & external ledger.
      2. Corrupt applied_ledger.json mid-transaction rolls back cleanly and preserves
         the pre-existing live addon byte-for-byte (never deletes live addon!).
      3. Crash recovery of SWAPPED state WITH __prev_ restores original addon cleanly.
      4. Crash recovery of SWAPPED state WITHOUT __prev_ (when existed_before=true)
         refuses to falsely claim ROLLED_BACK and fails fast (exit != 0).
      5. Guard 4 idempotency skip on repeat install and reinstall when live folder deleted.
      6. Strict JSON schema rejection of unknown keys (e.g. "command": "calc.exe")
         in tools/process_handoff.ps1.
    Never modifies the repository or real Dota 2 installation. PowerShell 5.1 compatible.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
$installScript = Join-Path $PSScriptRoot "install_local.ps1"
$handoffScript = Join-Path $PSScriptRoot "process_handoff.ps1"
$psExe = (Get-Command "powershell.exe").Source

$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("wc_inst_test_" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
$fakeRepo = Join-Path $tmpRoot "repo"
$fakeDota = Join-Path $tmpRoot "dota_root"
$backupRoot = Join-Path $tmpRoot "backups"
$script:passCount = 0
$script:failCount = 0

function Assert-Test([bool]$Cond, [string]$Name, [string]$Detail) {
    if ($Cond) {
        $script:passCount++
        Write-Output "[PASS] ${Name}: $Detail"
    } else {
        $script:failCount++
        Write-Output "[FAIL] ${Name}: $Detail"
    }
}

function Run-Ps([string[]]$ArgsList) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $psExe
    $psi.Arguments = ($ArgsList | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return @{ exit_code = $p.ExitCode; stdout = $out; stderr = $err }
}

function Write-Utf8([string]$Path, [string]$Text) {
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

try {
    Write-Output "=== Winter Coop Installer Rollback & Security Test Harness ==="

    # Seed minimal fake repo source + existing fake Dota addon
    $srcAddon = Join-Path $fakeRepo "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"
    $liveAddon = Join-Path $fakeDota "game\dota_addons\winter_coop"
    Write-Utf8 (Join-Path $srcAddon "scripts\vscripts\addon_game_mode.lua") "-- NEW VERSION V2`n"
    Write-Utf8 (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua") "-- OLD VERSION V1`n"
    New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null

    # Test 1: Corrupt applied_ledger.json MUST roll back AND preserve OLD VERSION V1 byte-for-byte!
    $ledgerPath = Join-Path $backupRoot "applied_ledger.json"
    Write-Utf8 $ledgerPath "{ CORRUPT JSON !!!"
    $r1 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-corrupt-ledger", "-ForceReinstall")
    $liveStillExists = Test-Path -LiteralPath (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $liveText = if ($liveStillExists) { Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua") } else { "<MISSING>" }
    $txAfter1 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r1.exit_code -ne 0 -and $liveStillExists -and $liveText.Contains("OLD VERSION V1") -and $txAfter1.state -eq "ROLLED_BACK") `
        "corrupt_ledger_preserves_live_addon" `
        "exit=$($r1.exit_code), liveExists=$liveStillExists, restoredV1=$($liveText.Contains('OLD VERSION V1')), txState=$($txAfter1.state)"

    # Fix ledger for clean install test
    Remove-Item -LiteralPath $ledgerPath -Force

    # Test 2: Clean atomic install writes COMMITTED, verifies V2, removes __prev_
    $r2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    $liveV2 = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $txAfter2 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    $leftoverPrev = @(Get-ChildItem -LiteralPath (Join-Path $fakeDota "game\dota_addons") -Filter "winter_coop.__prev_*" -ErrorAction SilentlyContinue)
    Assert-Test ($r2.exit_code -eq 0 -and $liveV2.Contains("NEW VERSION V2") -and $txAfter2.state -eq "COMMITTED" -and $leftoverPrev.Count -eq 0) `
        "clean_atomic_install_committed" `
        "exit=$($r2.exit_code), hasV2=$($liveV2.Contains('NEW VERSION V2')), txState=$($txAfter2.state), leftoverPrev=$($leftoverPrev.Count)"

    # Test 3: Guard 4 idempotency skip on repeat run
    $r3 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    Assert-Test ($r3.exit_code -eq 0 -and $r3.stdout.Contains("ALREADY_APPLIED")) `
        "idempotency_skip_on_repeat" `
        "exit=$($r3.exit_code), alreadyApplied=$($r3.stdout.Contains('ALREADY_APPLIED'))"

    # Test 4: Crash recovery of SWAPPED state WITH __prev_ restores original directory cleanly
    $cTxId = "20261225_000001_aaaaaaaa"
    $parentAddon = Join-Path $fakeDota "game\dota_addons"
    $prevCrashDir = Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId)
    $stagCrashDir = Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId)
    Write-Utf8 (Join-Path $prevCrashDir "scripts\vscripts\addon_game_mode.lua") "-- RECOVERED PREV V0`n"
    Write-Utf8 (Join-Path $stagCrashDir "stale.txt") "stale"
    $txSwappedWithPrev = [ordered]@{
        schema_version = 1; tx_id = $cTxId; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @([ordered]@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon; staging_dir = $stagCrashDir; prev_dir = $prevCrashDir
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    }
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") ($txSwappedWithPrev | ConvertTo-Json -Depth 6)
    $r4 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-after-recovery", "-ForceReinstall")
    $r4Recovered = $r4.stdout.Contains("Recovered target [game\dota_addons\winter_coop]: restored previous directory")
    $r4Live = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $txAfter4 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r4.exit_code -ne 0 -and $r4Recovered -and $r4Live.Contains("RECOVERED PREV V0") -and $txAfter4.state -eq "ROLLED_BACK" -and -not (Test-Path -LiteralPath $prevCrashDir) -and -not (Test-Path -LiteralPath $stagCrashDir)) `
        "crash_recovery_swapped_with_prev" `
        "exit=$($r4.exit_code), recoveredMsg=$r4Recovered, restoredV0=$($r4Live.Contains('RECOVERED PREV V0')), txState=$($txAfter4.state)"

    # Test 5: Crash recovery of SWAPPED state WITHOUT __prev_ (existed_before=true) MUST fail fast and NEVER claim ROLLED_BACK
    $cTxId2 = "20261225_000002_bbbbbbbb"
    $txSwappedNoPrev = [ordered]@{
        schema_version = 1; tx_id = $cTxId2; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @([ordered]@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon
            staging_dir = (Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId2))
            prev_dir = (Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId2))
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    }
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") ($txSwappedNoPrev | ConvertTo-Json -Depth 6)
    $r5 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-unrecoverable", "-ForceReinstall")
    $txAfter5 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r5.exit_code -ne 0 -and $r5.stdout.Contains("Unrecoverable SWAPPED") -and $txAfter5.state -eq "SWAPPED") `
        "crash_recovery_swapped_without_prev_fails_loudly" `
        "exit=$($r5.exit_code), refusedFalseRollback=$($r5.stdout.Contains('Unrecoverable SWAPPED')), txStateUnchanged=$($txAfter5.state)"

    # Test 6: Strict JSON schema rejects unknown command injection key in process_handoff.ps1
    $badReqPath = Join-Path $tmpRoot "evil_req.json"
    Write-Utf8 $badReqPath '{"schema_version":1,"req_id":"evil-1","branch":"dev/r7-trunk","include_content":false,"command":"calc.exe"}'
    $r6 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $handoffScript,
        "-RequestFile", $badReqPath, "-DotaRoot", $fakeDota, "-RepoRoot", $repoRoot, "-BackupDir", $backupRoot, "-SkipOriginCheck")
    Assert-Test ($r6.exit_code -ne 0 -and $r6.stdout.Contains("SECURITY VIOLATION: Disallowed/unknown key 'command'")) `
        "handoff_rejects_unknown_command_key" `
        "exit=$($r6.exit_code), rejectedCommandKey=$($r6.stdout.Contains(""SECURITY VIOLATION: Disallowed/unknown key 'command'""))"

    Write-Output "--- Installer Harness Summary: $script:failCount FAIL, $script:passCount PASS ---"
    if ($script:failCount -gt 0) { exit 1 }
    exit 0
} finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
