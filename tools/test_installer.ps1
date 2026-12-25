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

function Run-Git([string]$RepoDir, [string[]]$GitArgs) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = (Get-Command "git").Source
    $allArgs = @("-C", $RepoDir) + $GitArgs
    $psi.Arguments = ($allArgs | ForEach-Object {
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
    if ($p.ExitCode -ne 0) { throw "git $($GitArgs -join ' ') failed ($($p.ExitCode)): $err" }
    return $out.Trim()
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

    # Test 7: Guard 4 reinstalls cleanly when live folder was manually deleted (must NOT falsely skip!)
    Remove-Item -LiteralPath (Join-Path $backupRoot "install_tx.json") -Force
    Remove-Item -LiteralPath $liveAddon -Recurse -Force
    $r7 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    $r7Exists = Test-Path -LiteralPath (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r7.exit_code -eq 0 -and $r7Exists -and -not $r7.stdout.Contains("ALREADY_APPLIED")) `
        "reinstall_when_live_folder_deleted" `
        "exit=$($r7.exit_code), restoredLive=$r7Exists, skipped=$($r7.stdout.Contains('ALREADY_APPLIED'))"

    # Test 8: Real temporary git repo verifying Guard 1 (wrong branch) & Guard 2 (wrong verdict, post-review tools/ edit, gitignored junk in game folder)
    $gitRepo = Join-Path $tmpRoot "git_repo"
    $gitAddon = Join-Path $gitRepo "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"
    Write-Utf8 (Join-Path $gitRepo ".gitignore") "*.tmp`n"
    Write-Utf8 (Join-Path $gitAddon "scripts\vscripts\addon_game_mode.lua") "-- GIT V1`n"
    Write-Utf8 (Join-Path $gitRepo "tools\dummy.ps1") "# v1`n"
    $null = Run-Git $gitRepo @("init", "-b", "dev/r7-trunk")
    $null = Run-Git $gitRepo @("config", "core.autocrlf", "false")
    $null = Run-Git $gitRepo @("config", "user.email", "test@example.com")
    $null = Run-Git $gitRepo @("config", "user.name", "Test")
    $null = Run-Git $gitRepo @("add", "-A")
    $null = Run-Git $gitRepo @("commit", "-m", "init")
    $revSha = Run-Git $gitRepo @("rev-parse", "HEAD")
    $revTree = Run-Git $gitRepo @("rev-parse", "HEAD^{tree}")

    $revDir = Join-Path $gitRepo "handoff\reviews"
    $badVerdictPath = Join-Path $revDir "bad-verdict.json"
    Write-Utf8 $badVerdictPath (@{ schema_version=1; req_id="bad-verdict"; base_ref="dev/r7-trunk"; reviewed_commit_sha=$revSha; reviewed_tree_sha=$revTree; verdict="CHANGES_REQUESTED"; reviewer_model="claude-opus-5-5-high"; review_family="CROSS_FAMILY_CLAUDE"; attempts=1; validators_exit=0; timestamp_utc="2026-12-25T00:00:00Z"; summary_path="handoff/reviews/bad-verdict.md" } | ConvertTo-Json)
    $goodRevPath = Join-Path $revDir "good-rev.json"
    Write-Utf8 $goodRevPath (@{ schema_version=1; req_id="good-rev"; base_ref="dev/r7-trunk"; reviewed_commit_sha=$revSha; reviewed_tree_sha=$revTree; verdict="APPROVE_FOR_PLAYTEST"; reviewer_model="claude-opus-5-5-high"; review_family="CROSS_FAMILY_CLAUDE"; attempts=1; validators_exit=0; timestamp_utc="2026-12-25T00:00:00Z"; summary_path="handoff/reviews/good-rev.md" } | ConvertTo-Json)
    $null = Run-Git $gitRepo @("add", "handoff/reviews/")
    $null = Run-Git $gitRepo @("commit", "-m", "add reviews")

    # 8a: Wrong branch rejected
    $r8a = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "main", "-RequireClean", "-SkipOriginCheck")
    Assert-Test ($r8a.exit_code -ne 0 -and $r8a.stdout.Contains("Guard 1 FAILED")) `
        "guard1_rejects_wrong_branch" "exit=$($r8a.exit_code)"

    # 8b: CHANGES_REQUESTED verdict rejected
    $r8b = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $badVerdictPath, "-SkipOriginCheck")
    Assert-Test ($r8b.exit_code -ne 0 -and $r8b.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_changes_requested_verdict" "exit=$($r8b.exit_code)"

    # 8c: Gitignored junk inside game folder rejected by Guard 2
    $junkFile = Join-Path $gitAddon "unreviewed.tmp"
    Write-Utf8 $junkFile "junk"
    $r8c = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-SkipOriginCheck")
    Remove-Item -LiteralPath $junkFile -Force
    Assert-Test ($r8c.exit_code -ne 0 -and $r8c.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_gitignored_file_in_game_scope" "exit=$($r8c.exit_code)"

    # 8c-ok: Positive approved path — valid review on clean repo MUST succeed and commit!
    $r8ok = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-RequestId", "good-rev", "-SkipOriginCheck")
    $r8okLive = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r8ok.exit_code -eq 0 -and $r8ok.stdout.Contains("[STATUS] COMMITTED") -and $r8okLive.Contains("GIT V1")) `
        "guard2_approves_valid_review_and_commits" "exit=$($r8ok.exit_code), committed=$($r8ok.stdout.Contains('[STATUS] COMMITTED'))"

    # 8d: Post-review commit touching tools/ rejected by Guard 2
    Write-Utf8 (Join-Path $gitRepo "tools\dummy.ps1") "# tampered after review`n"
    $null = Run-Git $gitRepo @("add", "tools/dummy.ps1")
    $null = Run-Git $gitRepo @("commit", "-m", "tamper tools")
    $r8d = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-SkipOriginCheck")
    Assert-Test ($r8d.exit_code -ne 0 -and $r8d.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_post_review_tools_change" "exit=$($r8d.exit_code)"

    # Test 9: Stale install.lock from dead PID is reclaimed so crash recovery restores __prev_ cleanly
    $cTxId3 = "20261225_000003_cccccccc"
    $prevStaleDir = Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId3)
    Write-Utf8 (Join-Path $prevStaleDir "scripts\vscripts\addon_game_mode.lua") "-- RECOVERED AFTER STALE LOCK`n"
    Write-Utf8 (Join-Path $backupRoot "install.lock") (@{ pid = 999999; req_id = "dead-run"; created_utc = "2026-12-25T00:00:00Z"; user = $env:USERNAME } | ConvertTo-Json)
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") (@{
        schema_version = 1; tx_id = $cTxId3; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @(@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon
            staging_dir = (Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId3))
            prev_dir = $prevStaleDir
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    } | ConvertTo-Json -Depth 6)
    $r9 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-stale-lock", "-ForceReinstall")
    $r9Live = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r9.exit_code -ne 0 -and $r9.stdout.Contains("Reclaiming stale lock") -and $r9Live.Contains("RECOVERED AFTER STALE LOCK")) `
        "crash_recovery_reclaims_stale_lock_and_restores_prev" `
        "exit=$($r9.exit_code), reclaimed=$($r9.stdout.Contains('Reclaiming stale lock')), restored=$($r9Live.Contains('RECOVERED AFTER STALE LOCK'))"

    # Test 10: ROLLBACK_INCOMPLETE journal is NEVER relabelled ROLLED_BACK on next run
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") (@{
        schema_version = 1; tx_id = "20261225_000004_dddddddd"; state = "ROLLBACK_INCOMPLETE"; backup_dir = $backupRoot; targets = @()
    } | ConvertTo-Json -Depth 4)
    $r10 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-incomplete-state", "-ForceReinstall")
    $txAfter10 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r10.exit_code -ne 0 -and $r10.stdout.Contains("[STATUS] ROLLBACK_INCOMPLETE") -and $txAfter10.state -eq "ROLLBACK_INCOMPLETE") `
        "crash_recovery_refuses_rollback_incomplete_state" `
        "exit=$($r10.exit_code), statusIncomplete=$($r10.stdout.Contains('[STATUS] ROLLBACK_INCOMPLETE')), txStateUnchanged=$($txAfter10.state)"

    Write-Output "--- Installer Harness Summary: $script:failCount FAIL, $script:passCount PASS ---"
    if ($script:failCount -gt 0) { exit 1 }
    exit 0
} finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
