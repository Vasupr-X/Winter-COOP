<#
.SYNOPSIS
    Safe hardened local installer for Winter Coop (Dota 2 custom game addon).
.DESCRIPTION
    Installs Winter Coop from this repository into a local Dota 2 installation
    with 4 hard safety guards:
      1. Branch / clean-tree / origin-sync validation.
      2. Verified review-file & immutability check (git diff reviewed_commit_sha..HEAD
         on files-mentioned-by-the-user-dota/ must be empty).
      3. Atomic same-volume staging copy, full SHA-256 parity check BEFORE touching
         live winter_coop, transaction journal (install_tx.json), Dota 2 process
         check, timestamped backup, rename swap, crash recovery, and automatic
         rollback on any failure (including dual game+content swap rollback).
      4. Concurrent-run lock (install.lock) and external idempotency ledger
         (applied_ledger.json) keyed by "<RequestId>|<ReviewedCommitSha>" with
         live SHA-256 fingerprint verification.

    Strictly operates only on hardcoded game\dota_addons\winter_coop and
    (optionally) content\dota_addons\winter_coop inside -DotaRoot.
    Never executes arbitrary commands from JSON and never launches Dota 2.
    Compatible with Windows PowerShell 5.1. Requires no Administrator privileges.
.PARAMETER DotaRoot
    Path to the Dota 2 installation root ("dota 2 beta"). Auto-detected if omitted.
.PARAMETER RepoRoot
    Path to the Winter Coop repository root. Defaults to parent of tools/.
.PARAMETER BackupDir
    Alias: -BackupRoot. Directory for timestamped backups, install.lock,
    install_tx.json, and applied_ledger.json.
.PARAMETER IncludeContent
    Also installs content\dota_addons\winter_coop alongside game\dota_addons\winter_coop.
.PARAMETER WhatIf
    Dry-run mode. Displays planned backup, guards, and SHA-256 diff without modifying files.
.PARAMETER Rollback
    Path to a previous backup folder created by this script. Restores backed-up files
    and verifies SHA-256 hashes against backup_manifest.json.
.PARAMETER AllowDirty
    Acknowledges uncommitted git changes when -RequireClean is not set.
.PARAMETER ExpectedBranch
    Guard 1: Require HEAD to be on this exact branch (rejects detached HEAD).
.PARAMETER RequireClean
    Guard 1: Reject any uncommitted changes (overrides -AllowDirty).
.PARAMETER RequireOriginSync
    Guard 1: Require HEAD to be an ancestor of origin/<branch> (skipped only if -SkipOriginCheck).
.PARAMETER SkipOriginCheck
    Skips the origin/<branch> ancestry check (intended for offline unit tests only).
.PARAMETER ReviewFile
    Guard 2: Path to handoff/reviews/<req_id>.json binding approval to an immutable commit.
.PARAMETER BuildManifest
    Guard 2: Optional path to handoff/builds/<req_id>.build.json proving unmodified
    reviewed sources and whitelisted derived-artifact provenance (requires -RequireVerified
    and -ReviewFile).
.PARAMETER ExpectedProfile
    Guard 2: Optional expected arena geometry profile (inner_3840, inner_5280, enlarged_9000, or current_6000).
    When non-empty with -BuildManifest, requires manifest.geometry_profile to match strictly.
.PARAMETER AllowSyntheticManifestForTest
    Unit-test-only opt-in allowing build manifests whose tool_versions entries have
    synthetic = true. Rejected by default in production runs.
.PARAMETER RequireVerified
    Guard 2: Require a valid -ReviewFile with verdict APPROVE_FOR_PLAYTEST and clean
    immutability diff on files-mentioned-by-the-user-dota/.
.PARAMETER RequestId
    Guard 4: Declarative handoff request ID used in applied_ledger.json key.
.PARAMETER ExpectedVpkSha256
    Optional 64-hex SHA-256 expected for maps\winter_coliseum.vpk (checked in staging and live).
.PARAMETER ForceReinstall
    Guard 4: Bypass applied_ledger.json idempotency skip and reinstall anyway.
.PARAMETER IgnoreDotaProcess
    Skips running dota2 process check (intended for unit tests only).
#>
param(
    [string]$DotaRoot = "",
    [string]$RepoRoot = "",
    [Alias("BackupRoot")][string]$BackupDir = "",
    [switch]$IncludeContent,
    [switch]$WhatIf,
    [string]$Rollback = "",
    [switch]$AllowDirty,
    [string]$ExpectedBranch = "",
    [switch]$RequireClean,
    [switch]$RequireOriginSync,
    [switch]$SkipOriginCheck,
    [string]$ReviewFile = "",
    [string]$BuildManifest = "",
    [ValidateSet("", "inner_3840", "inner_5280", "enlarged_9000", "current_6000")]
    [string]$ExpectedProfile = "",
    [switch]$AllowSyntheticManifestForTest,
    [switch]$RequireVerified,
    [string]$RequestId = "",
    [string]$ExpectedVpkSha256 = "",
    [switch]$ForceReinstall,
    [switch]$IgnoreDotaProcess
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "local_build_contract.ps1")

$AllowedTargetRelPaths = @(
    "game\dota_addons\winter_coop",
    "content\dota_addons\winter_coop"
)
$AllowedReviewFamilies = @(
    "CROSS_FAMILY_CLAUDE",
    "SAME_FAMILY_FALLBACK"
)
$AllowedReviewKeys = @(
    "schema_version",
    "req_id",
    "base_ref",
    "reviewed_commit_sha",
    "reviewed_tree_sha",
    "verdict",
    "reviewer_model",
    "review_family",
    "attempts",
    "validators_exit",
    "timestamp_utc",
    "summary_path"
)
$GameScopePath = "files-mentioned-by-the-user-dota/"
$ExpectedVpkRelPath = "maps\winter_coliseum.vpk"

function Write-Info([string]$Message) {
    Write-Output "[INFO] $Message"
}

function Write-Warn([string]$Message) {
    Write-Output "[WARN] $Message"
}

function Write-Fail([string]$Message) {
    Write-Output "[FAIL] $Message"
}

function Test-HasProperty($Obj, [string]$Name) {
    if ($null -eq $Obj) { return $false }
    return ($null -ne $Obj.PSObject.Properties[$Name])
}

function Normalize-FullPath([string]$PathValue) {
    if ([string]::IsNullOrWhiteSpace($PathValue)) {
        throw "Path value cannot be empty."
    }
    $full = [System.IO.Path]::GetFullPath($PathValue)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full.TrimEnd('\', '/') -eq $root.TrimEnd('\', '/')) {
        return $full
    }
    return $full.TrimEnd('\', '/')
}

function Test-IsDriveRoot([string]$PathValue) {
    $full = [System.IO.Path]::GetFullPath($PathValue)
    $root = [System.IO.Path]::GetPathRoot($full)
    return ($full.TrimEnd('\', '/') -eq $root.TrimEnd('\', '/'))
}

function Assert-InsideDirectory([string]$CandidatePath, [string]$AllowedRoot) {
    $fullCandidate = [System.IO.Path]::GetFullPath($CandidatePath)
    $fullRoot = (Normalize-FullPath $AllowedRoot) + "\"
    if (-not $fullCandidate.StartsWith($fullRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "SAFETY VIOLATION: Refusing to access path outside allowed directory. Path='$fullCandidate' AllowedRoot='$fullRoot'"
    }
}

function Assert-NoReparsePoint([string]$PathValue) {
    if (-not (Safe-TestPath $PathValue)) { return }
    $item = Get-Item -LiteralPath $PathValue -Force -ErrorAction Stop
    if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "SAFETY VIOLATION: Refusing to traverse or delete reparse point/symlink: '$PathValue'"
    }
}

function Assert-SafeAddonTarget([string]$TargetDir, [string]$ResolvedDotaRoot, [string]$ExpectedRelPath) {
    if ($AllowedTargetRelPaths -notcontains $ExpectedRelPath) {
        throw "SAFETY VIOLATION: Disallowed target relative path '$ExpectedRelPath'."
    }
    $expectedFull = Normalize-FullPath (Join-Path $ResolvedDotaRoot $ExpectedRelPath)
    $actualFull = Normalize-FullPath $TargetDir
    if (-not $actualFull.Equals($expectedFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "SAFETY VIOLATION: Target path '$actualFull' does not match expected '$expectedFull'."
    }
    Assert-InsideDirectory $actualFull $ResolvedDotaRoot
}

function Safe-TestPath([string]$PathValue) {
    if ([string]::IsNullOrWhiteSpace($PathValue)) { return $false }
    try {
        return (Test-Path -LiteralPath $PathValue -ErrorAction SilentlyContinue)
    } catch {
        return $false
    }
}

function Test-ValidRequestId([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    if ($Val.Contains("..")) { return $false }
    return ($Val -cmatch '^[a-zA-Z0-9._-]+$')
}

function Test-ValidBranchName([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    if ($Val.StartsWith("-") -or $Val.StartsWith("/") -or $Val.EndsWith("/") -or $Val.EndsWith(".lock")) { return $false }
    if ($Val.Contains("..") -or $Val.Contains("//") -or $Val.Contains("@{")) { return $false }
    return ($Val -cmatch '^[a-zA-Z0-9._/-]+$')
}

function Test-ValidSha256([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    return ($Val -cmatch '^[0-9a-fA-F]{64}$')
}

function Test-ValidCommitSha([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    return ($Val -cmatch '^[0-9a-fA-F]{40}$')
}

function Test-ValidTxId([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    return ($Val -cmatch '^[a-zA-Z0-9_]+$')
}

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Safe-TestPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

function Write-JsonAtomic([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Safe-TestPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $tmpPath = Join-Path $parent (".tmp_" + [Guid]::NewGuid().ToString("N") + ".json")
    try {
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($tmpPath, $Content, $utf8NoBom)
        if (Safe-TestPath $FilePath) {
            [System.IO.File]::Replace($tmpPath, $FilePath, [NullString]::Value, $true)
        } else {
            [System.IO.File]::Move($tmpPath, $FilePath)
        }
    } finally {
        if (Safe-TestPath $tmpPath) {
            Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Quote-ProcessArg([string]$Arg) {
    if ($null -eq $Arg) { return '""' }
    if ($Arg.Length -gt 0 -and $Arg -notmatch '[\s"]') {
        return $Arg
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $backslashes = 0
    for ($i = 0; $i -lt $Arg.Length; $i++) {
        $ch = $Arg[$i]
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

function Find-DotaRoot {
    $candidates = New-Object System.Collections.Generic.List[string]

    try {
        $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name "SteamPath" -ErrorAction SilentlyContinue
        if ($reg -and $reg.SteamPath) {
            $steamPath = $reg.SteamPath -replace '/', '\'
            $candidates.Add((Join-Path $steamPath "steamapps\common\dota 2 beta"))
            $vdfPath = Join-Path $steamPath "steamapps\libraryfolders.vdf"
            if (Safe-TestPath $vdfPath) {
                $vdfText = Get-Content -LiteralPath $vdfPath -Raw -ErrorAction SilentlyContinue
                if ($vdfText) {
                    $regexMatches = [regex]::Matches($vdfText, '"path"\s+"([^"]+)"')
                    foreach ($m in $regexMatches) {
                        $libPath = $m.Groups[1].Value -replace '\\\\', '\'
                        if ($libPath) {
                            $candidates.Add((Join-Path $libPath "steamapps\common\dota 2 beta"))
                        }
                    }
                }
            }
        }
    } catch {
        # Ignore registry/ACL read issues cleanly
    }

    $defaults = @(
        "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta",
        "C:\Program Files\Steam\steamapps\common\dota 2 beta",
        "C:\SteamLibrary\steamapps\common\dota 2 beta",
        "D:\SteamLibrary\steamapps\common\dota 2 beta",
        "D:\Games\Steam\steamapps\common\dota 2 beta",
        "E:\SteamLibrary\steamapps\common\dota 2 beta",
        "F:\SteamLibrary\steamapps\common\dota 2 beta"
    )
    foreach ($d in $defaults) {
        $candidates.Add($d)
    }

    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($cand in $candidates) {
        if ([string]::IsNullOrWhiteSpace($cand)) { continue }
        $norm = $cand.TrimEnd('\', '/')
        if (-not $seen.Add($norm)) { continue }
        if ((Safe-TestPath $norm) -and (Safe-TestPath (Join-Path $norm "game"))) {
            return (Normalize-FullPath $norm)
        }
    }

    return $null
}

function Resolve-BackupDir([string]$ExplicitBackupDir, [string]$ResolvedDotaRoot, [bool]$DryRun) {
    if (-not [string]::IsNullOrWhiteSpace($ExplicitBackupDir)) {
        return (Normalize-FullPath $ExplicitBackupDir)
    }

    $preferred = Normalize-FullPath (Join-Path $ResolvedDotaRoot "winter_coop_backups")
    if ($DryRun) {
        return $preferred
    }

    try {
        if (Safe-TestPath $preferred) {
            $probe = Join-Path $preferred (".wc_write_probe_" + [Guid]::NewGuid().ToString("N"))
            [System.IO.File]::WriteAllText($probe, "")
            Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
            return $preferred
        } elseif (Safe-TestPath $ResolvedDotaRoot) {
            $probe = Join-Path $ResolvedDotaRoot (".wc_write_probe_" + [Guid]::NewGuid().ToString("N"))
            [System.IO.File]::WriteAllText($probe, "")
            Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
            return $preferred
        }
    } catch {
        # Fallback to user-local AppData if DotaRoot is not writable
    }

    if ($env:LOCALAPPDATA) {
        return (Normalize-FullPath (Join-Path $env:LOCALAPPDATA "WinterCoopBackups"))
    }
    return $preferred
}

function Invoke-GitCapture([string]$RepoPath, [string[]]$GitArgs) {
    $gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        return [ordered]@{ ok = $false; exit_code = -1; output = ""; stderr = "git not found" }
    }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $gitCmd.Source
        $allArgs = @("-C", $RepoPath) + $GitArgs
        $quotedArgs = @()
        foreach ($a in $allArgs) {
            $quotedArgs += (Quote-ProcessArg ([string]$a))
        }
        $psi.Arguments = ($quotedArgs -join " ")
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        $proc.WaitForExit()
        $stdout = $stdoutTask.GetAwaiter().GetResult()
        $stderr = $stderrTask.GetAwaiter().GetResult()
        return [ordered]@{
            ok = ($proc.ExitCode -eq 0)
            exit_code = $proc.ExitCode
            output = $stdout.Trim()
            stderr = $stderr.Trim()
        }
    } catch {
        return [ordered]@{ ok = $false; exit_code = -1; output = ""; stderr = $_.Exception.Message }
    }
}

function Get-GitMetadata([string]$RepoPath, [bool]$AllowDirtyFlag) {
    $branchRes = Invoke-GitCapture $RepoPath @("rev-parse", "--abbrev-ref", "HEAD")
    $shaRes = Invoke-GitCapture $RepoPath @("rev-parse", "HEAD")
    $statusRes = Invoke-GitCapture $RepoPath @("status", "--porcelain", "--", ".", ":!handoff/results/")

    $branch = if ($branchRes.ok -and $branchRes.output) { $branchRes.output } else { "unknown" }
    $headSha = if ($shaRes.ok -and $shaRes.output) { $shaRes.output } else { "unknown" }
    $dirtyLines = @()
    if ($statusRes.ok -and -not [string]::IsNullOrWhiteSpace($statusRes.output)) {
        $dirtyLines = @($statusRes.output -split "`r?`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    }
    $isDirty = ($dirtyLines.Count -gt 0)

    return [ordered]@{
        branch = $branch
        head_sha = $headSha
        dirty = $isDirty
        dirty_file_count = $dirtyLines.Count
        dirty_ok = [bool]$statusRes.ok
        branch_ok = [bool]$branchRes.ok
        sha_ok = [bool]$shaRes.ok
        allow_dirty = $AllowDirtyFlag
    }
}

function Assert-DotaNotRunning([bool]$IgnoreFlag) {
    if ($IgnoreFlag) {
        Write-Warn "Skipping dota2 process check (-IgnoreDotaProcess specified)."
        return
    }
    $procs = @(Get-Process -Name "dota2" -ErrorAction SilentlyContinue)
    if ($procs.Count -gt 0) {
        $pids = (@($procs | ForEach-Object { $_.Id }) -join ", ")
        Write-Fail "Refusing to modify addon while dota2.exe is running (PID: $pids). Close Dota 2 first."
        exit 1
    }
}

function Acquire-InstallLock([string]$ResolvedBackupDir, [string]$EffectiveReqId) {
    if (-not (Safe-TestPath $ResolvedBackupDir)) {
        New-Item -ItemType Directory -Path $ResolvedBackupDir -Force | Out-Null
    }
    $lockPath = Join-Path $ResolvedBackupDir "install.lock"
    $payload = [ordered]@{
        pid = $PID
        req_id = $EffectiveReqId
        created_utc = (Get-Date).ToUniversalTime().ToString("o")
        user = $env:USERNAME
    } | ConvertTo-Json -Depth 4
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($payload)

    $fs = $null
    $staleWarnMsg = ""
    for ($lockTry = 1; $lockTry -le 2; $lockTry++) {
        try {
            $fs = [System.IO.File]::Open($lockPath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            $fs.Write($bytes, 0, $bytes.Length)
            $fs.Flush()
            $fs.Close()
            $fs = $null
            return [ordered]@{ acquired = $true; path = $lockPath; stale_warning = $staleWarnMsg }
        } catch [System.IO.IOException] {
            $existingInfo = ""
            $staleReclaimed = $false
            try {
                if (Safe-TestPath $lockPath) {
                    $existingInfo = (Get-Content -LiteralPath $lockPath -Raw -Encoding UTF8 -ErrorAction SilentlyContinue).Trim()
                    if ($lockTry -eq 1 -and -not [string]::IsNullOrWhiteSpace($existingInfo)) {
                        $lockDoc = $existingInfo | ConvertFrom-Json -ErrorAction SilentlyContinue
                        if ($null -ne $lockDoc -and (Test-HasProperty $lockDoc "pid")) {
                            $lockPid = 0
                            if ([int]::TryParse([string]$lockDoc.pid, [ref]$lockPid) -and $lockPid -gt 0 -and $lockPid -ne $PID) {
                                $aliveProc = Get-Process -Id $lockPid -ErrorAction SilentlyContinue
                                if ($null -eq $aliveProc) {
                                    $staleWarnMsg = "Stale install.lock detected from dead PID $lockPid ($lockPath). Reclaiming stale lock so crash recovery can proceed."
                                    Remove-Item -LiteralPath $lockPath -Force -ErrorAction Stop
                                    $staleReclaimed = $true
                                }
                            }
                        }
                    }
                }
            } catch {
                if (-not $existingInfo) { $existingInfo = "(unreadable)" }
            }
            if ($staleReclaimed) { continue }
            Write-Fail "Another install may be in progress or an unreadable lock exists: $lockPath (if confirmed dead, inspect install_tx.json and remove the lock manually)."
            if ($existingInfo) {
                Write-Fail "Lock contents: $existingInfo"
            }
            Write-Output "[STATUS] FAILED_PRECONDITION"
            exit 1
        } finally {
            if ($null -ne $fs) {
                $fs.Close()
                $fs = $null
            }
        }
    }
}

function Release-InstallLock($LockInfo) {
    if ($null -eq $LockInfo) { return }
    if (-not [bool]$LockInfo.acquired) { return }
    if (Safe-TestPath $LockInfo.path) {
        Remove-Item -LiteralPath $LockInfo.path -Force -ErrorAction SilentlyContinue
    }
}

function Get-DirectoryInventory([string]$DirPath) {
    $results = New-Object System.Collections.Generic.List[object]
    if (-not (Safe-TestPath $DirPath)) {
        return ,$results.ToArray()
    }

    $basePath = Normalize-FullPath $DirPath
    $prefixLen = $basePath.Length + 1
    $files = @(Get-ChildItem -LiteralPath $basePath -File -Recurse -ErrorAction Stop)
    if ($files.Count -eq 0) {
        return ,$results.ToArray()
    }

    $sorted = $files | Sort-Object { $_.FullName.Substring($prefixLen).ToLowerInvariant() }
    foreach ($f in $sorted) {
        $rel = $f.FullName.Substring($prefixLen)
        $hashObj = Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256
        $results.Add([ordered]@{
            relative_path = $rel
            sha256 = $hashObj.Hash.ToUpperInvariant()
            size_bytes = [int64]$f.Length
            full_path = $f.FullName
        })
    }
    return ,$results.ToArray()
}

function Get-InventoryFingerprint($Inventory) {
    $items = @($Inventory | Where-Object { $null -ne $_ })
    if ($items.Count -eq 0) { return "" }
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($item in $items) {
        $normRel = ([string]$item.relative_path).Replace('\', '/').ToLowerInvariant()
        $lines.Add("$normRel`:$(([string]$item.sha256).ToUpperInvariant())")
    }
    $sorted = $lines | Sort-Object
    $text = ($sorted -join "`n") + "`n"
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hashBytes = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hashBytes).Replace("-", "").ToUpperInvariant())
    } finally {
        $sha.Dispose()
    }
}

function ConvertTo-ManifestFileEntries($Inventory) {
    $entries = @()
    foreach ($item in @($Inventory)) {
        if ($null -eq $item) { continue }
        $entries += [ordered]@{
            relative_path = $item.relative_path
            sha256 = $item.sha256
            size_bytes = $item.size_bytes
        }
    }
    return ,$entries
}

function Remove-EmptySubdirectories([string]$RootDir, [switch]$IncludeForce) {
    if (-not (Safe-TestPath $RootDir)) { return }
    if ($IncludeForce) {
        $dirs = @(Get-ChildItem -LiteralPath $RootDir -Directory -Recurse -Force -ErrorAction SilentlyContinue)
    } else {
        $dirs = @(Get-ChildItem -LiteralPath $RootDir -Directory -Recurse -ErrorAction SilentlyContinue)
    }
    if (@($dirs).Count -eq 0) { return }
    $sorted = @($dirs) | Sort-Object { $_.FullName.Length } -Descending
    foreach ($d in $sorted) {
        Assert-InsideDirectory $d.FullName $RootDir
        Assert-NoReparsePoint $d.FullName
        $children = @(Get-ChildItem -LiteralPath $d.FullName -Force -ErrorAction SilentlyContinue)
        if (@($children).Count -eq 0) {
            Remove-Item -LiteralPath $d.FullName -Force
        }
    }
}

function Remove-DirectoryStrictlyInside([string]$DirPath, [string]$AllowedParent, [string]$ExpectedLeafPrefix) {
    if (-not (Safe-TestPath $DirPath)) { return }
    $normDir = Normalize-FullPath $DirPath
    $normParent = Normalize-FullPath $AllowedParent
    Assert-InsideDirectory $normDir $normParent
    $leaf = Split-Path -Path $normDir -Leaf
    if (-not $leaf.StartsWith($ExpectedLeafPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "SAFETY VIOLATION: Refusing to delete directory '$normDir' (leaf does not start with '$ExpectedLeafPrefix')."
    }
    Assert-NoReparsePoint $normDir
    $files = @(Get-ChildItem -LiteralPath $normDir -File -Recurse -Force -ErrorAction Stop)
    foreach ($f in $files) {
        Assert-InsideDirectory $f.FullName $normDir
        if (($f.Attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0) {
            $f.Attributes = [System.IO.FileAttributes]::Normal
        }
        Remove-Item -LiteralPath $f.FullName -Force
    }
    Remove-EmptySubdirectories $normDir -IncludeForce
    Remove-Item -LiteralPath $normDir -Force
}

function Copy-DirectoryToStaging(
    [string]$SourceDir,
    $SourceInventory,
    [string]$StagingDir,
    [string]$AllowedParent,
    [string]$ExpectedLeafPrefix
) {
    $normStaging = Normalize-FullPath $StagingDir
    $normParent = Normalize-FullPath $AllowedParent
    Assert-InsideDirectory $normStaging $normParent
    $leaf = Split-Path -Path $normStaging -Leaf
    if (-not $leaf.StartsWith($ExpectedLeafPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "SAFETY VIOLATION: Invalid staging directory name '$normStaging'."
    }
    if (Safe-TestPath $normStaging) {
        throw "SAFETY VIOLATION: Staging directory already exists: '$normStaging'."
    }
    Assert-NoReparsePoint $normParent
    New-Item -ItemType Directory -Path $normStaging -Force | Out-Null

    $copiedCount = 0
    foreach ($item in @($SourceInventory)) {
        if ($null -eq $item) { continue }
        $rel = [string]$item.relative_path
        $destFile = Join-Path $normStaging $rel
        Assert-InsideDirectory $destFile $normStaging
        $destParent = Split-Path -Path $destFile -Parent
        if (-not (Safe-TestPath $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        $srcFile = Join-Path $SourceDir $rel
        Copy-Item -LiteralPath $srcFile -Destination $destFile -Force
        $copiedCount++
    }
    return $copiedCount
}

function Copy-DirectoryDeterministic(
    [string]$SourceDir,
    $SourceInventory,
    [string]$TargetDir,
    [string]$ResolvedDotaRoot,
    [string]$ExpectedRelPath
) {
    Assert-SafeAddonTarget $TargetDir $ResolvedDotaRoot $ExpectedRelPath

    if (-not (Safe-TestPath $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }

    $expectedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $copiedCount = 0

    foreach ($item in @($SourceInventory)) {
        if ($null -eq $item) { continue }
        $rel = $item.relative_path
        [void]$expectedSet.Add($rel)
        $destFile = Join-Path $TargetDir $rel
        Assert-InsideDirectory $destFile $TargetDir
        $destParent = Split-Path -Path $destFile -Parent
        if (-not (Safe-TestPath $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        $srcFile = Join-Path $SourceDir $rel
        Copy-Item -LiteralPath $srcFile -Destination $destFile -Force
        $copiedCount++
    }

    $staleRemoved = 0
    $existingNow = Get-DirectoryInventory $TargetDir
    foreach ($cur in @($existingNow)) {
        if ($null -eq $cur) { continue }
        if (-not $expectedSet.Contains($cur.relative_path)) {
            Assert-InsideDirectory $cur.full_path $TargetDir
            Remove-Item -LiteralPath $cur.full_path -Force
            $staleRemoved++
        }
    }
    Remove-EmptySubdirectories $TargetDir

    return [ordered]@{
        copied_count = $copiedCount
        stale_removed_count = $staleRemoved
    }
}

function Verify-DirectoryAgainstExpected([string]$TargetDir, $ExpectedEntries) {
    $actualInventory = Get-DirectoryInventory $TargetDir
    $actualMap = @{}
    foreach ($a in @($actualInventory)) {
        if ($null -eq $a) { continue }
        $actualMap[$a.relative_path.ToLowerInvariant()] = $a
    }

    $expectedMap = @{}
    $mismatches = New-Object System.Collections.Generic.List[object]
    $verifiedCount = 0

    foreach ($exp in @($ExpectedEntries)) {
        if ($null -eq $exp) { continue }
        $key = $exp.relative_path.ToLowerInvariant()
        $expectedMap[$key] = $exp
        if (-not $actualMap.ContainsKey($key)) {
            $mismatches.Add([ordered]@{
                relative_path = $exp.relative_path
                reason = "MISSING"
                expected_sha256 = $exp.sha256
                actual_sha256 = ""
            })
        } else {
            $actHash = $actualMap[$key].sha256
            if (-not $actHash.Equals($exp.sha256, [System.StringComparison]::OrdinalIgnoreCase)) {
                $mismatches.Add([ordered]@{
                    relative_path = $exp.relative_path
                    reason = "HASH_MISMATCH"
                    expected_sha256 = $exp.sha256
                    actual_sha256 = $actHash
                })
            } else {
                $verifiedCount++
            }
        }
    }

    foreach ($a in @($actualInventory)) {
        if ($null -eq $a) { continue }
        $key = $a.relative_path.ToLowerInvariant()
        if (-not $expectedMap.ContainsKey($key)) {
            $mismatches.Add([ordered]@{
                relative_path = $a.relative_path
                reason = "UNEXPECTED_EXTRA_FILE"
                expected_sha256 = ""
                actual_sha256 = $a.sha256
            })
        }
    }

    return [ordered]@{
        passed = ($mismatches.Count -eq 0)
        verified_count = $verifiedCount
        mismatches = @($mismatches.ToArray())
    }
}

function Verify-VpkSha256([string]$GameDir, [string]$ExpectedHash) {
    if ([string]::IsNullOrWhiteSpace($ExpectedHash)) {
        return [ordered]@{ checked = $false; passed = $true; actual = "" }
    }
    $vpkPath = Join-Path $GameDir $ExpectedVpkRelPath
    Assert-InsideDirectory $vpkPath $GameDir
    if (-not (Safe-TestPath $vpkPath)) {
        return [ordered]@{ checked = $true; passed = $false; actual = "MISSING" }
    }
    $actual = (Get-FileHash -LiteralPath $vpkPath -Algorithm SHA256).Hash.ToUpperInvariant()
    $ok = $actual.Equals($ExpectedHash.ToUpperInvariant(), [System.StringComparison]::OrdinalIgnoreCase)
    return [ordered]@{ checked = $true; passed = $ok; actual = $actual }
}

function Compute-DiffSummary($SourceInventory, $TargetInventory) {
    $targetMap = @{}
    foreach ($t in @($TargetInventory)) {
        if ($null -eq $t) { continue }
        $targetMap[$t.relative_path.ToLowerInvariant()] = $t
    }

    $sourceSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $added = New-Object System.Collections.Generic.List[string]
    $modified = New-Object System.Collections.Generic.List[string]
    $unchanged = New-Object System.Collections.Generic.List[string]
    $stale = New-Object System.Collections.Generic.List[string]

    foreach ($s in @($SourceInventory)) {
        if ($null -eq $s) { continue }
        [void]$sourceSet.Add($s.relative_path)
        $key = $s.relative_path.ToLowerInvariant()
        if (-not $targetMap.ContainsKey($key)) {
            $added.Add($s.relative_path)
        } elseif (-not $targetMap[$key].sha256.Equals($s.sha256, [System.StringComparison]::OrdinalIgnoreCase)) {
            $modified.Add($s.relative_path)
        } else {
            $unchanged.Add($s.relative_path)
        }
    }

    foreach ($t in @($TargetInventory)) {
        if ($null -eq $t) { continue }
        if (-not $sourceSet.Contains($t.relative_path)) {
            $stale.Add($t.relative_path)
        }
    }

    return [ordered]@{
        added = @($added.ToArray())
        modified = @($modified.ToArray())
        unchanged = @($unchanged.ToArray())
        stale = @($stale.ToArray())
    }
}

function Load-AppliedLedger([string]$LedgerPath) {
    if (-not (Safe-TestPath $LedgerPath)) {
        return @{ schema_version = 1; entries = @{} }
    }
    $raw = Get-Content -LiteralPath $LedgerPath -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return @{ schema_version = 1; entries = @{} }
    }
    $parsed = $raw | ConvertFrom-Json
    $entriesMap = @{}
    if ((Test-HasProperty $parsed "entries") -and $null -ne $parsed.entries) {
        foreach ($prop in $parsed.entries.PSObject.Properties) {
            $entriesMap[$prop.Name] = $prop.Value
        }
    }
    return @{ schema_version = 1; entries = $entriesMap }
}

function Save-AppliedLedger([string]$LedgerPath, $LedgerObj) {
    $orderedEntries = [ordered]@{}
    foreach ($k in ($LedgerObj.entries.Keys | Sort-Object)) {
        $orderedEntries[$k] = $LedgerObj.entries[$k]
    }
    $out = [ordered]@{
        schema_version = 1
        entries = $orderedEntries
    }
    Write-JsonAtomic $LedgerPath ($out | ConvertTo-Json -Depth 10)
}

function Recover-UnfinishedTransaction([string]$ResolvedBackupDir, [string]$ResolvedDotaRoot) {
    $txPath = Join-Path $ResolvedBackupDir "install_tx.json"
    if (-not (Safe-TestPath $txPath)) { return }

    $tx = $null
    try {
        $tx = Get-Content -LiteralPath $txPath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        Write-Fail "Unreadable install_tx.json detected at '$txPath'. Refusing to proceed until manually inspected."
        exit 1
    }

    $state = if (Test-HasProperty $tx "state") { [string]$tx.state } else { "" }
    if ($state -eq "ROLLED_BACK") {
        return
    }
    if ($state -eq "COMMITTED") {
        # Best-effort cleanup of leftover post-commit __prev_ / __staging_ folders only; never touch live targetDir.
        $cTxId = if (Test-HasProperty $tx "tx_id") { [string]$tx.tx_id } else { "" }
        if ((Test-ValidTxId $cTxId) -and (Test-HasProperty $tx "targets")) {
            foreach ($ct in @($tx.targets)) {
                $cRel = [string]$ct.target_rel_path
                if ($AllowedTargetRelPaths -notcontains $cRel) { continue }
                $cTarget = Normalize-FullPath (Join-Path $ResolvedDotaRoot $cRel)
                $cParent = Split-Path -Path $cTarget -Parent
                $cPrev = Normalize-FullPath (Join-Path $cParent ("winter_coop.__prev_" + $cTxId))
                $cStaging = Normalize-FullPath (Join-Path $cParent ("winter_coop.__staging_" + $cTxId))
                if (Safe-TestPath $cPrev) {
                    try { Remove-DirectoryStrictlyInside $cPrev $cParent "winter_coop.__prev_" } catch {}
                }
                if (Safe-TestPath $cStaging) {
                    try { Remove-DirectoryStrictlyInside $cStaging $cParent "winter_coop.__staging_" } catch {}
                }
            }
        }
        return
    }

    if ($state -eq "ROLLBACK_INCOMPLETE" -or ($state -ne "PREPARED" -and $state -ne "SWAPPED")) {
        $bkInfo = if (Test-HasProperty $tx "backup_dir") { [string]$tx.backup_dir } else { "<unknown>" }
        Write-Fail "Refusing automatic recovery for install_tx.json in state '$state' (backup_dir='$bkInfo'). Manual inspection or restore from backup is required; journal left untouched."
        Write-Output "[STATUS] ROLLBACK_INCOMPLETE"
        exit 1
    }

    $txId = if (Test-HasProperty $tx "tx_id") { [string]$tx.tx_id } else { "" }
    if (-not (Test-ValidTxId $txId)) {
        Write-Fail "Unfinished install_tx.json (state='$state') has invalid tx_id '$txId'. Refusing auto-recovery."
        exit 1
    }

    Write-Warn "Unfinished transaction detected in '$txPath' (tx_id=$txId, state=$state). Attempting safe rollback recovery..."
    if (Test-HasProperty $tx "targets") {
        $targets = @($tx.targets)
    } else {
        $targets = @()
    }
    $expectedPrevLeaf = "winter_coop.__prev_" + $txId
    $expectedStagingLeaf = "winter_coop.__staging_" + $txId
    $expectedFailedLeaf = "winter_coop.__failed_" + $txId

    try {
        # Validate every target path strictly BEFORE mutating anything
        foreach ($t in $targets) {
            $relPath = [string]$t.target_rel_path
            if ($AllowedTargetRelPaths -notcontains $relPath) {
                throw "Disallowed target_rel_path '$relPath' in install_tx.json."
            }
            $expectedTarget = Normalize-FullPath (Join-Path $ResolvedDotaRoot $relPath)
            $parentDir = Split-Path -Path $expectedTarget -Parent
            $expectedPrev = Normalize-FullPath (Join-Path $parentDir $expectedPrevLeaf)
            $expectedStaging = Normalize-FullPath (Join-Path $parentDir $expectedStagingLeaf)
            if (-not (Normalize-FullPath ([string]$t.target_dir)).Equals($expectedTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "target_dir mismatch in install_tx.json for '$relPath'."
            }
            if (-not (Normalize-FullPath ([string]$t.prev_dir)).Equals($expectedPrev, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "prev_dir mismatch in install_tx.json for '$relPath'."
            }
            if (-not (Normalize-FullPath ([string]$t.staging_dir)).Equals($expectedStaging, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "staging_dir mismatch in install_tx.json for '$relPath'."
            }
        }

        [array]::Reverse($targets)
        foreach ($t in $targets) {
            $relPath = [string]$t.target_rel_path
            $targetDir = Normalize-FullPath (Join-Path $ResolvedDotaRoot $relPath)
            $parentDir = Split-Path -Path $targetDir -Parent
            $prevDir = Join-Path $parentDir $expectedPrevLeaf
            $stagingDir = Join-Path $parentDir $expectedStagingLeaf
            $failedDir = Join-Path $parentDir $expectedFailedLeaf

            if (Safe-TestPath $prevDir) {
                if (Safe-TestPath $targetDir) {
                    Assert-NoReparsePoint $targetDir
                    if (Safe-TestPath $failedDir) {
                        Remove-DirectoryStrictlyInside $failedDir $parentDir "winter_coop.__failed_"
                    }
                    [System.IO.Directory]::Move($targetDir, $failedDir)
                }
                [System.IO.Directory]::Move($prevDir, $targetDir)
                Write-Warn "Recovered target [$relPath]: restored previous directory."
            } elseif ($state -eq "SWAPPED" -and [bool]$t.existed_before) {
                $bkInfo = if (Test-HasProperty $tx "backup_dir") { [string]$tx.backup_dir } else { "<unknown>" }
                throw "Unrecoverable SWAPPED transaction for [$relPath]: existed_before=true but '$prevDir' is missing. Refuse to claim ROLLED_BACK; inspect live addon or restore manually from backup '$bkInfo'."
            } elseif (($state -eq "SWAPPED" -or $state -eq "PREPARED") -and -not [bool]$t.existed_before -and (Safe-TestPath $targetDir)) {
                Assert-NoReparsePoint $targetDir
                if (Safe-TestPath $failedDir) {
                    Remove-DirectoryStrictlyInside $failedDir $parentDir "winter_coop.__failed_"
                }
                [System.IO.Directory]::Move($targetDir, $failedDir)
                Write-Warn "Recovered target [$relPath]: removed newly created directory (did not exist before crash)."
            }

            if (Safe-TestPath $stagingDir) {
                Remove-DirectoryStrictlyInside $stagingDir $parentDir "winter_coop.__staging_"
            }
            if (Safe-TestPath $failedDir) {
                Remove-DirectoryStrictlyInside $failedDir $parentDir "winter_coop.__failed_"
            }
        }

        $recoveredObj = [ordered]@{
            schema_version = 1
            tx_id = $txId
            state = "ROLLED_BACK"
            recovered_from_state = $state
            recovered_utc = (Get-Date).ToUniversalTime().ToString("o")
            note = "Auto-recovered from unfinished transaction."
        }
        Write-JsonAtomic $txPath ($recoveredObj | ConvertTo-Json -Depth 6)
        Write-Fail "Unfinished transaction $txId was rolled back safely. Inspect state and re-run installer."
        exit 1
    } catch {
        Write-Fail "Auto-recovery of unfinished transaction $txId FAILED: $($_.Exception.Message)"
        exit 1
    }
}

function Invoke-VerifyReviewFile(
    [string]$ReviewPath,
    [string]$RepoPath,
    [string]$ExpectedReqId,
    $GitMeta,
    [string]$BuildManifestPath = "",
    [string]$ExpectedProfile = "",
    [switch]$AllowSyntheticManifestForTest
) {
    if (-not (Safe-TestPath $ReviewPath)) {
        throw "Guard 2 FAILED: Review file does not exist: $ReviewPath"
    }
    $reviewObj = Get-Content -LiteralPath $ReviewPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $reviewObj) {
        throw "Guard 2 FAILED: Empty or invalid review JSON: $ReviewPath"
    }

    foreach ($prop in $reviewObj.PSObject.Properties) {
        if ($AllowedReviewKeys -notcontains $prop.Name) {
            throw "Guard 2 FAILED: Disallowed/unknown key '$($prop.Name)' in review JSON."
        }
    }

    if (-not (Test-HasProperty $reviewObj "schema_version") -or -not (Test-ContractIsInteger $reviewObj.schema_version) -or ([int64]$reviewObj.schema_version -ne 1L)) {
        throw "Guard 2 FAILED: Unsupported review schema_version (expected integer 1)."
    }

    $revReqId = if (Test-HasProperty $reviewObj "req_id") { [string]$reviewObj.req_id } else { "" }
    if (-not (Test-ValidRequestId $revReqId)) {
        throw "Guard 2 FAILED: Invalid req_id in review JSON: '$revReqId'."
    }
    if (-not [string]::IsNullOrWhiteSpace($ExpectedReqId) -and $revReqId -cne $ExpectedReqId) {
        throw "Guard 2 FAILED: Review req_id '$revReqId' does not match requested '$ExpectedReqId'."
    }

    $verdict = if (Test-HasProperty $reviewObj "verdict") { [string]$reviewObj.verdict } else { "" }
    if ($verdict -cne "APPROVE_FOR_PLAYTEST") {
        throw "Guard 2 FAILED: Review verdict is '$verdict' (must be exact 'APPROVE_FOR_PLAYTEST')."
    }

    $reviewFamily = if (Test-HasProperty $reviewObj "review_family") { [string]$reviewObj.review_family } else { "" }
    if ($AllowedReviewFamilies -notcontains $reviewFamily) {
        throw "Guard 2 FAILED: Invalid review_family '$reviewFamily'."
    }

    $reviewedCommitSha = if (Test-HasProperty $reviewObj "reviewed_commit_sha") { [string]$reviewObj.reviewed_commit_sha } else { "" }
    if (-not (Test-ValidCommitSha $reviewedCommitSha)) {
        throw "Guard 2 FAILED: Invalid reviewed_commit_sha '$reviewedCommitSha' (expected 40 hex chars)."
    }

    $reviewedTreeSha = if (Test-HasProperty $reviewObj "reviewed_tree_sha") { [string]$reviewObj.reviewed_tree_sha } else { "" }
    if (-not (Test-ValidCommitSha $reviewedTreeSha)) {
        throw "Guard 2 FAILED: Invalid reviewed_tree_sha '$reviewedTreeSha' (expected 40 hex chars)."
    }

    $commitType = Invoke-GitCapture $RepoPath @("cat-file", "-t", $reviewedCommitSha)
    if (-not $commitType.ok -or $commitType.output -ne "commit") {
        throw "Guard 2 FAILED: reviewed_commit_sha '$reviewedCommitSha' does not exist as a commit in this repository."
    }

    $actualTree = Invoke-GitCapture $RepoPath @("rev-parse", "${reviewedCommitSha}^{tree}")
    if (-not $actualTree.ok -or -not $actualTree.output.Equals($reviewedTreeSha, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Guard 2 FAILED: reviewed_tree_sha mismatch for '$reviewedCommitSha' (expected=$reviewedTreeSha, actual=$($actualTree.output))."
    }

    $ancRes = Invoke-GitCapture $RepoPath @("merge-base", "--is-ancestor", $reviewedCommitSha, "HEAD")
    if (-not $ancRes.ok) {
        throw "Guard 2 FAILED: reviewed_commit_sha '$reviewedCommitSha' is not an ancestor of HEAD ($($GitMeta.head_sha))."
    }

    # Immutability proof: Case A strict empty diff; Case B hardened derived-artifact provenance manifest.
    $guard2Res = Assert-Guard2WithProvenance `
        -RepoPath $RepoPath `
        -ReviewedCommitSha ($reviewedCommitSha.ToLowerInvariant()) `
        -ReviewedTreeSha ($reviewedTreeSha.ToLowerInvariant()) `
        -ExpectedReqId $revReqId `
        -BuildManifestPath $BuildManifestPath `
        -ExpectedProfile $ExpectedProfile `
        -AllowSyntheticManifestForTest:$AllowSyntheticManifestForTest

    $reviewerModel = if (Test-HasProperty $reviewObj "reviewer_model") { [string]$reviewObj.reviewer_model } else { "unknown" }
    return [ordered]@{
        req_id = $revReqId
        verdict = $verdict
        review_family = $reviewFamily
        reviewer_model = $reviewerModel
        reviewed_commit_sha = $reviewedCommitSha.ToLowerInvariant()
        reviewed_tree_sha = $reviewedTreeSha.ToLowerInvariant()
        provenance_used = [bool]$guard2Res.provenance_used
        geometry_profile = [string]$guard2Res.geometry_profile
        build_manifest_sha256 = [string]$guard2Res.build_manifest_sha256
        synthetic_used = [bool]$guard2Res.synthetic_used
        allowed_dirty_paths = @($guard2Res.allowed_dirty_paths)
    }
}

function Invoke-RollbackMode([string]$BackupFolderArg, [string]$ExplicitDotaRoot, [bool]$DryRun, [bool]$IgnoreDotaFlag) {
    Assert-DotaNotRunning $IgnoreDotaFlag

    if (-not (Safe-TestPath $BackupFolderArg)) {
        Write-Fail "Rollback backup folder does not exist: $BackupFolderArg"
        exit 1
    }
    $resolvedBackup = Normalize-FullPath $BackupFolderArg
    $manifestPath = Join-Path $resolvedBackup "backup_manifest.json"
    if (-not (Safe-TestPath $manifestPath)) {
        Write-Fail "backup_manifest.json not found in rollback folder: $resolvedBackup"
        exit 1
    }

    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $manifest -or -not $manifest.targets) {
        Write-Fail "Invalid or empty backup_manifest.json: $manifestPath"
        exit 1
    }

    $targetDotaRoot = ""
    if (-not [string]::IsNullOrWhiteSpace($ExplicitDotaRoot)) {
        $targetDotaRoot = Normalize-FullPath $ExplicitDotaRoot
    } elseif ((Test-HasProperty $manifest "dota_root") -and $manifest.dota_root) {
        $targetDotaRoot = Normalize-FullPath ([string]$manifest.dota_root)
    } else {
        $detected = Find-DotaRoot
        if (-not $detected) {
            Write-Fail "Could not determine DotaRoot for rollback. Pass -DotaRoot explicitly."
            exit 1
        }
        $targetDotaRoot = $detected
    }

    if ((Test-IsDriveRoot $targetDotaRoot) -or -not (Safe-TestPath $targetDotaRoot)) {
        Write-Fail "Invalid or non-existent DotaRoot for rollback: $targetDotaRoot"
        exit 1
    }

    Write-Output "=== Winter Coop Safe Rollback ==="
    Write-Info "Backup folder : $resolvedBackup"
    Write-Info "DotaRoot      : $targetDotaRoot"
    Write-Info "Backup created: $($manifest.created_utc)"

    $targets = @($manifest.targets)

    foreach ($t in $targets) {
        $relPath = [string]$t.target_rel_path
        if ($AllowedTargetRelPaths -notcontains $relPath) {
            Write-Fail "SAFETY VIOLATION: backup_manifest.json contains disallowed target_rel_path '$relPath'."
            exit 1
        }
        if ([bool]$t.existed_before) {
            $backupTargetDir = Join-Path $resolvedBackup $relPath
            $expectedEntries = @($t.files | Where-Object { $null -ne $_ })
            if ($expectedEntries.Count -eq 0 -and ([int]$t.file_count -eq 0)) {
                if (Safe-TestPath $backupTargetDir) {
                    $backupVerify = Verify-DirectoryAgainstExpected $backupTargetDir @()
                    if (-not $backupVerify.passed) {
                        Write-Fail "Backup integrity verification FAILED for empty target '$($t.name)'! Aborting rollback without modifying destination."
                        exit 1
                    }
                }
                Write-Info "Backup integrity verified [$($t.name)]: empty directory (0 files) matches backup_manifest.json."
            } else {
                if (-not (Safe-TestPath $backupTargetDir)) {
                    Write-Fail "Backup data directory missing for '$($t.name)': $backupTargetDir"
                    exit 1
                }
                $backupVerify = Verify-DirectoryAgainstExpected $backupTargetDir $expectedEntries
                if (-not $backupVerify.passed) {
                    Write-Fail "Backup integrity verification FAILED for '$($t.name)'! Aborting rollback without modifying destination."
                    foreach ($m in $backupVerify.mismatches) {
                        Write-Fail "  [$($m.reason)] $($m.relative_path) expected=$($m.expected_sha256) actual=$($m.actual_sha256)"
                    }
                    exit 1
                }
                Write-Info "Backup integrity verified [$($t.name)]: $($backupVerify.verified_count) files match backup_manifest.json."
            }
        } else {
            Write-Info "Backup target [$($t.name)]: did not exist before install (rollback will remove addon folder)."
        }
    }

    if ($DryRun) {
        Write-Output "[WHATIF] Dry-run rollback complete. No files were modified."
        exit 0
    }

    $totalVerified = 0
    foreach ($t in $targets) {
        $relPath = [string]$t.target_rel_path
        $destDir = Normalize-FullPath (Join-Path $targetDotaRoot $relPath)
        Assert-SafeAddonTarget $destDir $targetDotaRoot $relPath

        if (-not [bool]$t.existed_before) {
            if (Safe-TestPath $destDir) {
                $curFiles = Get-DirectoryInventory $destDir
                foreach ($cf in @($curFiles)) {
                    if ($null -eq $cf) { continue }
                    Assert-InsideDirectory $cf.full_path $destDir
                    Remove-Item -LiteralPath $cf.full_path -Force
                }
                Remove-EmptySubdirectories $destDir
                Remove-Item -LiteralPath $destDir -Force
            }
            if (Safe-TestPath $destDir) {
                Write-Fail "Rollback failed to remove newly-installed folder: $destDir"
                exit 1
            }
            Write-Info "Restored [$($t.name)]: removed folder (did not exist before install)."
            continue
        }

        $backupTargetDir = Join-Path $resolvedBackup $relPath
        $expectedEntries = @($t.files | Where-Object { $null -ne $_ })
        if ($expectedEntries.Count -eq 0 -and ([int]$t.file_count -eq 0)) {
            if (-not (Safe-TestPath $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            $removedCount = 0
            $curFiles = Get-DirectoryInventory $destDir
            foreach ($cf in @($curFiles)) {
                if ($null -eq $cf) { continue }
                Assert-InsideDirectory $cf.full_path $destDir
                Remove-Item -LiteralPath $cf.full_path -Force
                $removedCount++
            }
            Remove-EmptySubdirectories $destDir
            $verifyRes = Verify-DirectoryAgainstExpected $destDir @()
            if (-not (Safe-TestPath $destDir) -or -not $verifyRes.passed) {
                Write-Fail "Post-rollback verification FAILED for empty pre-existing folder '$($t.name)'!"
                exit 1
            }
            Write-Info "Restored [$($t.name)]: emptied existing folder (stale_removed=$removedCount, sha256_verified=0)."
            continue
        }

        $copyRes = Copy-DirectoryDeterministic $backupTargetDir $expectedEntries $destDir $targetDotaRoot $relPath
        $verifyRes = Verify-DirectoryAgainstExpected $destDir $expectedEntries
        if (-not $verifyRes.passed) {
            Write-Fail "Post-rollback SHA-256 verification FAILED for '$($t.name)'!"
            foreach ($m in $verifyRes.mismatches) {
                Write-Fail "  [$($m.reason)] $($m.relative_path) expected=$($m.expected_sha256) actual=$($m.actual_sha256)"
            }
            exit 1
        }
        $totalVerified += $verifyRes.verified_count
        Write-Info "Restored [$($t.name)]: copied=$($copyRes.copied_count), stale_removed=$($copyRes.stale_removed_count), sha256_verified=$($verifyRes.verified_count)."
    }

    Write-Output "[PASS] Rollback succeeded and verified $totalVerified file(s) against backup_manifest.json."
    Write-Output "[STATUS] ROLLED_BACK"
    exit 0
}

# ============================================================================
# Main Entry Point
# ============================================================================

if (-not [string]::IsNullOrWhiteSpace($Rollback)) {
    Invoke-RollbackMode -BackupFolderArg $Rollback -ExplicitDotaRoot $DotaRoot -DryRun ([bool]$WhatIf) -IgnoreDotaFlag ([bool]$IgnoreDotaProcess)
}

# Validate declarative parameters strictly before touching anything
if (-not [string]::IsNullOrWhiteSpace($RequestId) -and -not (Test-ValidRequestId $RequestId)) {
    Write-Fail "Invalid -RequestId '$RequestId' (allowed: ^[a-zA-Z0-9._-]+$, no '..')."
    exit 1
}
if (-not [string]::IsNullOrWhiteSpace($ExpectedBranch) -and -not (Test-ValidBranchName $ExpectedBranch)) {
    Write-Fail "Invalid -ExpectedBranch '$ExpectedBranch'."
    exit 1
}
if (-not [string]::IsNullOrWhiteSpace($ExpectedVpkSha256) -and -not (Test-ValidSha256 $ExpectedVpkSha256)) {
    Write-Fail "Invalid -ExpectedVpkSha256 '$ExpectedVpkSha256' (expected 64 hex chars)."
    exit 1
}
if ($RequireVerified -and [string]::IsNullOrWhiteSpace($ReviewFile)) {
    Write-Fail "Guard 2 FAILED: -RequireVerified requires -ReviewFile."
    exit 1
}
if (-not [string]::IsNullOrWhiteSpace($BuildManifest) -and (-not $RequireVerified -or [string]::IsNullOrWhiteSpace($ReviewFile))) {
    Write-Fail "Guard 2 FAILED: -BuildManifest requires -RequireVerified and -ReviewFile."
    exit 1
}
$resolvedBuildManifest = if (-not [string]::IsNullOrWhiteSpace($BuildManifest)) {
    [System.IO.Path]::GetFullPath($BuildManifest)
} else {
    ""
}

# 1. Resolve RepoRoot and validate source directories
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $resolvedRepoRoot = Normalize-FullPath (Join-Path $PSScriptRoot "..")
} else {
    if (-not (Safe-TestPath $RepoRoot)) {
        Write-Fail "Specified -RepoRoot does not exist: $RepoRoot"
        exit 1
    }
    $resolvedRepoRoot = Normalize-FullPath $RepoRoot
}

$addonSourceBase = Join-Path $resolvedRepoRoot "files-mentioned-by-the-user-dota\winter_coop"
$gameSourceDir = Join-Path $addonSourceBase "game\dota_addons\winter_coop"
if (-not (Safe-TestPath $gameSourceDir)) {
    Write-Fail "Required source addon folder not found: $gameSourceDir"
    exit 1
}

$targetSpecs = New-Object System.Collections.Generic.List[object]
$targetSpecs.Add([ordered]@{
    name = "game"
    rel_path = "game\dota_addons\winter_coop"
    source_dir = (Normalize-FullPath $gameSourceDir)
})

if ($IncludeContent) {
    $contentSourceDir = Join-Path $addonSourceBase "content\dota_addons\winter_coop"
    if (-not (Safe-TestPath $contentSourceDir)) {
        Write-Fail "-IncludeContent was specified, but source content folder not found: $contentSourceDir"
        exit 1
    }
    $targetSpecs.Add([ordered]@{
        name = "content"
        rel_path = "content\dota_addons\winter_coop"
        source_dir = (Normalize-FullPath $contentSourceDir)
    })
}

# 2. Resolve and validate DotaRoot
$resolvedDotaRoot = ""
if ([string]::IsNullOrWhiteSpace($DotaRoot)) {
    $detected = Find-DotaRoot
    if (-not $detected) {
        Write-Fail "Could not auto-detect Dota 2 installation ('dota 2 beta'). Pass -DotaRoot explicitly."
        exit 1
    }
    $resolvedDotaRoot = $detected
} else {
    if (-not (Safe-TestPath $DotaRoot)) {
        Write-Fail "Specified -DotaRoot does not exist: $DotaRoot"
        exit 1
    }
    $resolvedDotaRoot = Normalize-FullPath $DotaRoot
}

if (Test-IsDriveRoot $resolvedDotaRoot) {
    Write-Fail "SAFETY VIOLATION: -DotaRoot cannot be a drive root ($resolvedDotaRoot)."
    exit 1
}

if (-not (Safe-TestPath (Join-Path $resolvedDotaRoot "game"))) {
    $leafName = Split-Path -Path $resolvedDotaRoot -Leaf
    if ($leafName -ieq "game" -or (Safe-TestPath (Join-Path $resolvedDotaRoot "dota_addons"))) {
        $suggestedParent = Split-Path -Path $resolvedDotaRoot -Parent
        Write-Fail "Specified -DotaRoot appears to point to 'game' instead of 'dota 2 beta'. Pass: -DotaRoot `"$suggestedParent`""
    } else {
        Write-Fail "Specified -DotaRoot does not contain a 'game' subdirectory: $resolvedDotaRoot"
    }
    exit 1
}

# 3. Guard 1: Wrong branch / detached HEAD / dirty tree / origin sync
$gitMeta = Get-GitMetadata $resolvedRepoRoot ([bool]$AllowDirty)
$resolvedBackupDir = Resolve-BackupDir $BackupDir $resolvedDotaRoot ([bool]$WhatIf)

Write-Output "=== Winter Coop Hardened Local Installer ==="
Write-Info "RepoRoot      : $resolvedRepoRoot"
Write-Info "DotaRoot      : $resolvedDotaRoot"
Write-Info "BackupRoot    : $resolvedBackupDir"
Write-Info "IncludeContent: $([bool]$IncludeContent)"
Write-Info "Git           : branch=$($gitMeta.branch), head=$($gitMeta.head_sha), dirty=$($gitMeta.dirty) ($($gitMeta.dirty_file_count) path(s))"

if (-not [string]::IsNullOrWhiteSpace($ExpectedBranch)) {
    if (-not $gitMeta.branch_ok -or $gitMeta.branch -eq "unknown" -or $gitMeta.branch -eq "HEAD") {
        Write-Fail "Guard 1 FAILED: Repository HEAD is detached or unreadable (expected branch '$ExpectedBranch')."
        exit 1
    }
    if ($gitMeta.branch -cne $ExpectedBranch) {
        Write-Fail "Guard 1 FAILED: Current branch '$($gitMeta.branch)' does not match expected branch '$ExpectedBranch'."
        exit 1
    }
}

if ($RequireClean -and [string]::IsNullOrWhiteSpace($resolvedBuildManifest)) {
    if (-not $gitMeta.dirty_ok) {
        Write-Fail "Guard 1 FAILED: Could not verify clean git status."
        exit 1
    }
    if ($gitMeta.dirty) {
        Write-Fail "Guard 1 FAILED: Working tree has $($gitMeta.dirty_file_count) uncommitted change(s) (-RequireClean enforced)."
        exit 1
    }
} elseif ($gitMeta.dirty -and -not $AllowDirty -and [string]::IsNullOrWhiteSpace($resolvedBuildManifest)) {
    Write-Warn "Repository has $($gitMeta.dirty_file_count) uncommitted change(s). Dirty state will be recorded in manifests."
}

if ($RequireOriginSync -and -not $SkipOriginCheck) {
    $syncBranch = if (-not [string]::IsNullOrWhiteSpace($ExpectedBranch)) { $ExpectedBranch } else { $gitMeta.branch }
    if (-not (Test-ValidBranchName $syncBranch) -or $syncBranch -eq "HEAD" -or $syncBranch -eq "unknown") {
        Write-Fail "Guard 1 FAILED: Cannot verify origin sync for branch '$syncBranch'."
        exit 1
    }
    $remoteRef = "refs/remotes/origin/$syncBranch"
    $refCheck = Invoke-GitCapture $resolvedRepoRoot @("rev-parse", "--verify", $remoteRef)
    if (-not $refCheck.ok) {
        Write-Fail "Guard 1 FAILED: Remote tracking ref '$remoteRef' not found locally. Run 'git fetch origin' first."
        exit 1
    }
    $ancCheck = Invoke-GitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", "HEAD", $remoteRef)
    if (-not $ancCheck.ok) {
        Write-Fail "Guard 1 FAILED: HEAD ($($gitMeta.head_sha)) is not pushed/ancestor of '$remoteRef'."
        exit 1
    }
    Write-Info "Guard 1 passed: HEAD is synced with origin/$syncBranch."
} elseif ($RequireOriginSync -and $SkipOriginCheck) {
    Write-Warn "Guard 1 origin sync check skipped (-SkipOriginCheck specified)."
}

# 4. Guard 2: Verify review file & immutability (or hardened derived-artifact provenance)
$reviewMeta = $null
if (-not [string]::IsNullOrWhiteSpace($ReviewFile)) {
    try {
        $reviewMeta = Invoke-VerifyReviewFile -ReviewPath $ReviewFile -RepoPath $resolvedRepoRoot -ExpectedReqId $RequestId -GitMeta $gitMeta -BuildManifestPath $resolvedBuildManifest -ExpectedProfile $ExpectedProfile -AllowSyntheticManifestForTest:$AllowSyntheticManifestForTest
        if (-not [string]::IsNullOrWhiteSpace($resolvedBuildManifest)) {
            if ($RequireClean) {
                Assert-CleanTreeWithProvenance -RepoPath $resolvedRepoRoot -AllowedDirtyPaths $reviewMeta.allowed_dirty_paths
            }
            if ([bool]$reviewMeta.synthetic_used) {
                Write-Warn "Build manifest uses synthetic=true tool entry (-AllowSyntheticManifestForTest override)."
            }
            Write-Info "Guard 2 provenance passed: profile=$($reviewMeta.geometry_profile), allowed_outputs=$($reviewMeta.allowed_dirty_paths.Count)"
        }
        Write-Info "Guard 2 passed: verdict=$($reviewMeta.verdict), reviewed_commit=$($reviewMeta.reviewed_commit_sha), family=$($reviewMeta.review_family), model=$($reviewMeta.reviewer_model)"
        if ($reviewMeta.review_family -eq "SAME_FAMILY_FALLBACK") {
            Write-Warn "=================================================================="
            Write-Warn "REVIEW USED SAME_FAMILY_FALLBACK ($($reviewMeta.reviewer_model))!"
            Write-Warn "Cross-family Claude review was unavailable for this approval."
            Write-Warn "=================================================================="
        }
    } catch {
        Write-Fail $_.Exception.Message
        exit 1
    }
}

$effectiveReqId = if (-not [string]::IsNullOrWhiteSpace($RequestId)) {
    $RequestId
} elseif ($null -ne $reviewMeta) {
    [string]$reviewMeta.req_id
} else {
    ""
}
$effectiveReviewedSha = if ($null -ne $reviewMeta) {
    [string]$reviewMeta.reviewed_commit_sha
} else {
    [string]$gitMeta.head_sha
}
$ledgerKey = if (-not [string]::IsNullOrWhiteSpace($effectiveReqId)) {
    "$effectiveReqId|$effectiveReviewedSha"
} else {
    "manual|$effectiveReviewedSha"
}
$ledgerPath = Join-Path $resolvedBackupDir "applied_ledger.json"

# Check Dota 2 process early before mutating anything (also guard -WhatIf? No, skip process stop in -WhatIf unless not dry-run)
if (-not $WhatIf) {
    Assert-DotaNotRunning ([bool]$IgnoreDotaProcess)
}

# 5. Acquire lock (outside -WhatIf) and check crash recovery + idempotency
$lockInfo = $null
try {
    if (-not $WhatIf) {
        $lockInfo = Acquire-InstallLock $resolvedBackupDir $effectiveReqId
        if ($lockInfo -and $lockInfo.stale_warning) { Write-Warn $lockInfo.stale_warning }
        Recover-UnfinishedTransaction $resolvedBackupDir $resolvedDotaRoot
    }

    # Build source & live inventories
    $preparedTargets = New-Object System.Collections.Generic.List[object]
    foreach ($spec in $targetSpecs) {
        $srcInv = Get-DirectoryInventory $spec.source_dir
        if (@($srcInv).Count -eq 0) {
            Write-Fail "Source directory contains no files: $($spec.source_dir)"
            exit 1
        }
        $targetDir = Normalize-FullPath (Join-Path $resolvedDotaRoot $spec.rel_path)
        Assert-SafeAddonTarget $targetDir $resolvedDotaRoot $spec.rel_path
        $existedBefore = Safe-TestPath $targetDir
        $existingInv = Get-DirectoryInventory $targetDir
        $diff = Compute-DiffSummary $srcInv $existingInv

        $preparedTargets.Add([ordered]@{
            name = $spec.name
            rel_path = $spec.rel_path
            source_dir = $spec.source_dir
            target_dir = $targetDir
            parent_dir = (Split-Path -Path $targetDir -Parent)
            existed_before = $existedBefore
            source_inventory = $srcInv
            source_fingerprint = (Get-InventoryFingerprint $srcInv)
            existing_inventory = $existingInv
            existing_fingerprint = (Get-InventoryFingerprint $existingInv)
            diff = $diff
        })
    }

    $gameTarget = $preparedTargets | Where-Object { $_.name -eq "game" } | Select-Object -First 1
    $contentTarget = $preparedTargets | Where-Object { $_.name -eq "content" } | Select-Object -First 1

    # Guard 4: Idempotency check against applied_ledger.json + live SHA-256 fingerprint
    $canSkipViaLedger = (-not $ForceReinstall) -and ((-not [string]::IsNullOrWhiteSpace($effectiveReqId)) -or (-not $gitMeta.dirty))
    if ($canSkipViaLedger -and (Safe-TestPath $ledgerPath)) {
        $ledgerObj = Load-AppliedLedger $ledgerPath
        if ($ledgerObj.entries.ContainsKey($ledgerKey)) {
            $entry = $ledgerObj.entries[$ledgerKey]
            $entryStatus = if (Test-HasProperty $entry "status") { [string]$entry.status } else { "" }
            $entryGameFp = if (Test-HasProperty $entry "tree_sha256") { [string]$entry.tree_sha256 } else { "" }
            $entryIncludeContent = if (Test-HasProperty $entry "include_content") { [bool]$entry.include_content } else { $false }
            $entryContentFp = if (Test-HasProperty $entry "content_tree_sha256") { [string]$entry.content_tree_sha256 } else { "" }
            $entryBackupDir = if (Test-HasProperty $entry "backup_dir") { [string]$entry.backup_dir } else { "" }

            $gameMatchesLive = ($entryStatus -eq "COMMITTED") -and $gameTarget.existed_before -and
                (-not [string]::IsNullOrWhiteSpace($entryGameFp)) -and
                $gameTarget.existing_fingerprint.Equals($entryGameFp, [System.StringComparison]::OrdinalIgnoreCase) -and
                $gameTarget.source_fingerprint.Equals($entryGameFp, [System.StringComparison]::OrdinalIgnoreCase)

            $contentMatchesLive = $true
            if ($IncludeContent) {
                $contentMatchesLive = $entryIncludeContent -and $contentTarget.existed_before -and
                    (-not [string]::IsNullOrWhiteSpace($entryContentFp)) -and
                    $contentTarget.existing_fingerprint.Equals($entryContentFp, [System.StringComparison]::OrdinalIgnoreCase) -and
                    $contentTarget.source_fingerprint.Equals($entryContentFp, [System.StringComparison]::OrdinalIgnoreCase)
            }

            $vpkMatchesLive = $true
            if (-not [string]::IsNullOrWhiteSpace($ExpectedVpkSha256)) {
                $vpkCheckLive = Verify-VpkSha256 $gameTarget.target_dir $ExpectedVpkSha256
                $vpkMatchesLive = [bool]$vpkCheckLive.passed
            }

            if ($gameMatchesLive -and $contentMatchesLive -and $vpkMatchesLive) {
                Write-Output "[SKIPPED_ALREADY_APPLIED] Ledger key '$ledgerKey' is COMMITTED and live SHA-256 fingerprint matches ($entryGameFp)."
                Write-Output "[STATUS] SKIPPED_ALREADY_APPLIED"
                if ($entryBackupDir) { Write-Output "[BACKUP_DIR] $entryBackupDir" }
                exit 0
            } else {
                Write-Info "Ledger key '$ledgerKey' exists, but live addon fingerprint/options differ (will reinstall)."
            }
        }
    }

    # Prepare backup folder path
    $timestampTag = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmss_fff")
    $backupFolder = Join-Path $resolvedBackupDir ("backup_" + $timestampTag)
    $suffix = 1
    while (Safe-TestPath $backupFolder) {
        $backupFolder = Join-Path $resolvedBackupDir ("backup_" + $timestampTag + "_" + $suffix)
        $suffix++
    }

    if ($WhatIf) {
        Write-Output ""
        Write-Output "[WHATIF] Planned atomic install (no files will be created or modified):"
        Write-Output "  Ledger key            : $ledgerKey"
        Write-Output "  Planned backup folder : $backupFolder"
        foreach ($pt in $preparedTargets) {
            $d = $pt.diff
            Write-Output "  Target [$($pt.name)] -> $($pt.target_dir)"
            Write-Output "    Existing files to back up : $(@($pt.existing_inventory).Count) (folder exists=$($pt.existed_before))"
            Write-Output "    Source files to stage     : $(@($pt.source_inventory).Count)"
            Write-Output "    SHA-256 diff              : added=$($d.added.Count), modified=$($d.modified.Count), unchanged=$($d.unchanged.Count), stale_to_remove=$($d.stale.Count)"
        }
        Write-Output "[WHATIF] Dry-run finished cleanly. Destination was not modified."
        Write-Output "[STATUS] WHATIF"
        exit 0
    }

    # Guard 3 Step A: Stage FULL copy into same-volume __staging_<txId> & verify SHA-256 BEFORE touching live!
    $txId = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmss_fff") + "_" + ([Guid]::NewGuid().ToString("N").Substring(0, 8))
    $txPath = Join-Path $resolvedBackupDir "install_tx.json"
    $txTargets = New-Object System.Collections.Generic.List[object]

    try {
        foreach ($pt in $preparedTargets) {
            Assert-InsideDirectory $pt.parent_dir $resolvedDotaRoot
            if (-not (Safe-TestPath $pt.parent_dir)) {
                New-Item -ItemType Directory -Path $pt.parent_dir -Force | Out-Null
            }
            $stagingDir = Normalize-FullPath (Join-Path $pt.parent_dir ("winter_coop.__staging_" + $txId))
            $prevDir = Normalize-FullPath (Join-Path $pt.parent_dir ("winter_coop.__prev_" + $txId))
            $failedDir = Normalize-FullPath (Join-Path $pt.parent_dir ("winter_coop.__failed_" + $txId))

            $txEntry = [ordered]@{
                name = $pt.name
                target_rel_path = $pt.rel_path
                target_dir = $pt.target_dir
                parent_dir = $pt.parent_dir
                staging_dir = $stagingDir
                prev_dir = $prevDir
                failed_dir = $failedDir
                existed_before = [bool]$pt.existed_before
                swapped_prev = $false
                swapped_new = $false
                source_entries = (ConvertTo-ManifestFileEntries $pt.source_inventory)
                existing_entries = (ConvertTo-ManifestFileEntries $pt.existing_inventory)
                source_fingerprint = $pt.source_fingerprint
            }
            $txTargets.Add($txEntry)

            $copiedCount = Copy-DirectoryToStaging -SourceDir $pt.source_dir -SourceInventory $pt.source_inventory -StagingDir $stagingDir -AllowedParent $pt.parent_dir -ExpectedLeafPrefix "winter_coop.__staging_"
            $stageVerify = Verify-DirectoryAgainstExpected $stagingDir $txEntry.source_entries
            if (-not $stageVerify.passed) {
                throw "Staging SHA-256 parity FAILED for [$($pt.name)] ($($stageVerify.mismatches.Count) mismatch(es)). Live addon was NOT touched."
            }
            if ($pt.name -eq "game" -and -not [string]::IsNullOrWhiteSpace($ExpectedVpkSha256)) {
                $vpkStage = Verify-VpkSha256 $stagingDir $ExpectedVpkSha256
                if (-not $vpkStage.passed) {
                    throw "Staging VPK SHA-256 check FAILED for '$ExpectedVpkRelPath' (expected=$ExpectedVpkSha256, actual=$($vpkStage.actual)). Live addon was NOT touched."
                }
            }
            Write-Info "Staged [$($pt.name)]: copied=$copiedCount, sha256_verified=$($stageVerify.verified_count)/$($txEntry.source_entries.Count) -> $stagingDir"
        }

        # Guard 3 Step B: Create timestamped backup copy & verify backup integrity BEFORE swap
        New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null
        $backupTargetManifests = @()
        $totalBackedUp = 0

        foreach ($pt in $preparedTargets) {
            $existingFiles = @($pt.existing_inventory)
            if ($pt.existed_before) {
                $backupDestDir = Join-Path $backupFolder $pt.rel_path
                New-Item -ItemType Directory -Path $backupDestDir -Force | Out-Null
                foreach ($ef in $existingFiles) {
                    if ($null -eq $ef) { continue }
                    $bFile = Join-Path $backupDestDir $ef.relative_path
                    Assert-InsideDirectory $bFile $backupDestDir
                    $bParent = Split-Path -Path $bFile -Parent
                    if (-not (Safe-TestPath $bParent)) {
                        New-Item -ItemType Directory -Path $bParent -Force | Out-Null
                    }
                    Copy-Item -LiteralPath $ef.full_path -Destination $bFile -Force
                }
                $expectedBackupEntries = ConvertTo-ManifestFileEntries $existingFiles
                $backupCheck = Verify-DirectoryAgainstExpected $backupDestDir $expectedBackupEntries
                if (-not $backupCheck.passed) {
                    throw "Backup integrity verification FAILED for [$($pt.name)]. Live addon was NOT touched."
                }
                $totalBackedUp += $backupCheck.verified_count
            }
            $backupTargetManifests += [ordered]@{
                name = $pt.name
                target_rel_path = $pt.rel_path
                existed_before = [bool]$pt.existed_before
                file_count = $existingFiles.Count
                files = (ConvertTo-ManifestFileEntries $existingFiles)
            }
        }

        $backupManifestObj = [ordered]@{
            schema_version = 1
            created_utc = (Get-Date).ToUniversalTime().ToString("o")
            dota_root = $resolvedDotaRoot
            repo_root = $resolvedRepoRoot
            include_content = [bool]$IncludeContent
            req_id = $effectiveReqId
            reviewed_commit_sha = $effectiveReviewedSha
            git = $gitMeta
            total_backed_up_files = $totalBackedUp
            targets = $backupTargetManifests
        }
        $backupManifestPath = Join-Path $backupFolder "backup_manifest.json"
        Write-Utf8NoBom $backupManifestPath ($backupManifestObj | ConvertTo-Json -Depth 10)
        Write-Info "Backup completed and verified ($totalBackedUp file(s)) -> $backupManifestPath"

        # Guard 3 Step C: Write transaction journal state = PREPARED
        $writeTx = {
            param([string]$TxState, [string]$ErrorText)
            $txTargetRecords = @()
            foreach ($te in $txTargets) {
                $txTargetRecords += [ordered]@{
                    name = $te.name
                    target_rel_path = $te.target_rel_path
                    target_dir = $te.target_dir
                    staging_dir = $te.staging_dir
                    prev_dir = $te.prev_dir
                    existed_before = [bool]$te.existed_before
                    swapped_prev = [bool]$te.swapped_prev
                    swapped_new = [bool]$te.swapped_new
                }
            }
            $txDoc = [ordered]@{
                schema_version = 1
                tx_id = $txId
                req_id = $effectiveReqId
                reviewed_commit_sha = $effectiveReviewedSha
                installed_commit_sha = $gitMeta.head_sha
                backup_dir = $backupFolder
                state = $TxState
                updated_utc = (Get-Date).ToUniversalTime().ToString("o")
                error = $ErrorText
                targets = $txTargetRecords
            }
            Write-JsonAtomic $txPath ($txDoc | ConvertTo-Json -Depth 8)
        }
        & $writeTx "PREPARED" ""

        # Guard 3 Step D: Atomic same-volume rename swap (all targets!)
        foreach ($te in $txTargets) {
            Assert-SafeAddonTarget $te.target_dir $resolvedDotaRoot $te.target_rel_path
            if ($te.existed_before -and (Safe-TestPath $te.target_dir)) {
                [System.IO.Directory]::Move($te.target_dir, $te.prev_dir)
                $te.swapped_prev = $true
            }
            [System.IO.Directory]::Move($te.staging_dir, $te.target_dir)
            $te.swapped_new = $true
            Write-Info "Swapped [$($te.name)]: staging -> live ($($te.target_dir))."
        }
        & $writeTx "SWAPPED" ""

        # Guard 3 Step E: Final SHA-256 verification on live destination (+ optional VPK SHA-256)
        $totalVerifiedFiles = 0
        $installTargetManifests = @()
        $vpkVerified = $false
        foreach ($te in $txTargets) {
            $liveVerify = Verify-DirectoryAgainstExpected $te.target_dir $te.source_entries
            if (-not $liveVerify.passed) {
                $firstMis = $liveVerify.mismatches[0]
                throw "Post-swap SHA-256 verification FAILED for [$($te.name)]: [$($firstMis.reason)] $($firstMis.relative_path)"
            }
            if ($te.name -eq "game" -and -not [string]::IsNullOrWhiteSpace($ExpectedVpkSha256)) {
                $vpkLive = Verify-VpkSha256 $te.target_dir $ExpectedVpkSha256
                if (-not $vpkLive.passed) {
                    throw "Post-swap VPK SHA-256 verification FAILED for '$ExpectedVpkRelPath' (expected=$ExpectedVpkSha256, actual=$($vpkLive.actual))."
                }
                $vpkVerified = $true
                Write-Info "Verified live VPK SHA-256: $ExpectedVpkRelPath = $($vpkLive.actual)"
            }
            $totalVerifiedFiles += $liveVerify.verified_count
            $installTargetManifests += [ordered]@{
                name = $te.name
                source_dir = ($preparedTargets | Where-Object { $_.name -eq $te.name } | Select-Object -First 1).source_dir
                target_dir = $te.target_dir
                file_count = $te.source_entries.Count
                verified_file_count = $liveVerify.verified_count
                tree_sha256 = $te.source_fingerprint
                verification_passed = $true
                files = $te.source_entries
            }
        }

        $gameFp = ($txTargets | Where-Object { $_.name -eq "game" } | Select-Object -First 1).source_fingerprint
        $contentTe = $txTargets | Where-Object { $_.name -eq "content" } | Select-Object -First 1
        $contentFp = if ($null -ne $contentTe) { [string]$contentTe.source_fingerprint } else { "" }

        $installManifestObj = [ordered]@{
            schema_version = 1
            installed_utc = (Get-Date).ToUniversalTime().ToString("o")
            tx_id = $txId
            req_id = $effectiveReqId
            reviewed_commit_sha = $effectiveReviewedSha
            review_family = if ($null -ne $reviewMeta) { [string]$reviewMeta.review_family } else { "" }
            build_manifest_used = (-not [string]::IsNullOrWhiteSpace($resolvedBuildManifest))
            geometry_profile = if ($null -ne $reviewMeta) { [string]$reviewMeta.geometry_profile } else { "" }
            dota_root = $resolvedDotaRoot
            repo_root = $resolvedRepoRoot
            backup_folder = $backupFolder
            include_content = [bool]$IncludeContent
            git = $gitMeta
            tree_sha256 = $gameFp
            content_tree_sha256 = $contentFp
            vpk_sha256_verified = $vpkVerified
            verification_passed = $true
            verified_file_count = $totalVerifiedFiles
            targets = $installTargetManifests
        }
        $installManifestPath = Join-Path $backupFolder "install_manifest.json"
        Write-Utf8NoBom $installManifestPath ($installManifestObj | ConvertTo-Json -Depth 10)

        # Guard 4: Record COMMITTED entry in external applied_ledger.json BEFORE removing __prev_<txId>
        $ledgerObj = Load-AppliedLedger $ledgerPath
        $ledgerObj.entries[$ledgerKey] = [ordered]@{
            req_id = $effectiveReqId
            reviewed_commit_sha = $effectiveReviewedSha
            installed_commit_sha = $gitMeta.head_sha
            status = "COMMITTED"
            include_content = [bool]$IncludeContent
            tree_sha256 = $gameFp
            content_tree_sha256 = $contentFp
            build_manifest_sha256 = if ($null -ne $reviewMeta) { [string]$reviewMeta.build_manifest_sha256 } else { "" }
            geometry_profile = if ($null -ne $reviewMeta) { [string]$reviewMeta.geometry_profile } else { "" }
            backup_dir = $backupFolder
            timestamp_utc = (Get-Date).ToUniversalTime().ToString("o")
        }
        Save-AppliedLedger $ledgerPath $ledgerObj

        # Persist COMMITTED journal BEFORE deleting __prev_<txId> so rollback never loses the previous install
        & $writeTx "COMMITTED" ""

        # Guard 3 Step F (strictly post-COMMITTED best-effort cleanup): Remove __prev_<txId>
        foreach ($te in $txTargets) {
            if (Safe-TestPath $te.prev_dir) {
                try {
                    Remove-DirectoryStrictlyInside $te.prev_dir $te.parent_dir "winter_coop.__prev_"
                } catch {
                    Write-Warn "Post-commit cleanup warning: could not remove old swapped folder '$($te.prev_dir)': $($_.Exception.Message)"
                }
            }
        }

        Write-Output "[PASS] Install committed atomically. Verified $totalVerifiedFiles file(s) with SHA-256 parity."
        Write-Output "[STATUS] COMMITTED"
        Write-Output "[BACKUP_DIR] $backupFolder"
        Write-Info "Install manifest: $installManifestPath"
        exit 0
    } catch {
        $errMsg = $_.Exception.Message
        Write-Fail "Install failed: $errMsg"
        Write-Warn "Initiating automatic rollback of transaction $txId..."

        # Roll back in reverse order so dual game+content swap always restores cleanly
        $revTargets = @($txTargets.ToArray())
        [array]::Reverse($revTargets)
        $rollbackErrors = New-Object System.Collections.Generic.List[string]

        foreach ($te in $revTargets) {
            try {
                if ([bool]$te.swapped_new) {
                    if ([bool]$te.existed_before) {
                        if (-not ([bool]$te.swapped_prev -and (Safe-TestPath $te.prev_dir))) {
                            throw "Cannot safely roll back [$($te.name)]: existed_before=true but prev_dir '$($te.prev_dir)' is missing. Preserving live directory; inspect backup '$backupFolder'."
                        }
                        if (Safe-TestPath $te.target_dir) {
                            Assert-NoReparsePoint $te.target_dir
                            if (Safe-TestPath $te.failed_dir) {
                                Remove-DirectoryStrictlyInside $te.failed_dir $te.parent_dir "winter_coop.__failed_"
                            }
                            [System.IO.Directory]::Move($te.target_dir, $te.failed_dir)
                        }
                        [System.IO.Directory]::Move($te.prev_dir, $te.target_dir)
                        $restoreCheck = Verify-DirectoryAgainstExpected $te.target_dir $te.existing_entries
                        if (-not $restoreCheck.passed) {
                            throw "Restored directory SHA-256 check failed for [$($te.name)]."
                        }
                        Write-Warn "Auto-rolled back [$($te.name)] -> original files verified byte-for-byte ($($restoreCheck.verified_count) file(s))."
                    } else {
                        if (Safe-TestPath $te.target_dir) {
                            Assert-NoReparsePoint $te.target_dir
                            if (Safe-TestPath $te.failed_dir) {
                                Remove-DirectoryStrictlyInside $te.failed_dir $te.parent_dir "winter_coop.__failed_"
                            }
                            [System.IO.Directory]::Move($te.target_dir, $te.failed_dir)
                        }
                        Write-Warn "Auto-rolled back [$($te.name)] -> removed newly created folder."
                    }
                } elseif ([bool]$te.swapped_prev) {
                    if ((Safe-TestPath $te.prev_dir) -and -not (Safe-TestPath $te.target_dir)) {
                        [System.IO.Directory]::Move($te.prev_dir, $te.target_dir)
                        Write-Warn "Auto-rolled back [$($te.name)] -> restored previous directory."
                    }
                }
            } catch {
                $rollbackErrors.Add("[$($te.name)] $($_.Exception.Message)")
            }

            try {
                if (Safe-TestPath $te.staging_dir) {
                    Remove-DirectoryStrictlyInside $te.staging_dir $te.parent_dir "winter_coop.__staging_"
                }
            } catch {
                $rollbackErrors.Add("[$($te.name) staging cleanup] $($_.Exception.Message)")
            }
            try {
                if (Safe-TestPath $te.failed_dir) {
                    Remove-DirectoryStrictlyInside $te.failed_dir $te.parent_dir "winter_coop.__failed_"
                }
            } catch {
                $rollbackErrors.Add("[$($te.name) failed cleanup] $($_.Exception.Message)")
            }
        }

        if (Safe-TestPath $backupFolder) {
            try {
                $failManifest = [ordered]@{
                    schema_version = 1
                    installed_utc = (Get-Date).ToUniversalTime().ToString("o")
                    tx_id = $txId
                    req_id = $effectiveReqId
                    reviewed_commit_sha = $effectiveReviewedSha
                    status = if ($rollbackErrors.Count -eq 0) { "FAILED_ROLLED_BACK" } else { "ROLLBACK_INCOMPLETE" }
                    error = $errMsg
                    rollback_errors = @($rollbackErrors.ToArray())
                    verification_passed = $false
                }
                Write-Utf8NoBom (Join-Path $backupFolder "install_manifest.json") ($failManifest | ConvertTo-Json -Depth 6)
            } catch {}
        }

        try {
            $txTargetRecords = @()
            foreach ($te in $txTargets) {
                $txTargetRecords += [ordered]@{
                    name = $te.name
                    target_rel_path = $te.target_rel_path
                    target_dir = $te.target_dir
                    staging_dir = $te.staging_dir
                    prev_dir = $te.prev_dir
                    existed_before = [bool]$te.existed_before
                    swapped_prev = [bool]$te.swapped_prev
                    swapped_new = [bool]$te.swapped_new
                }
            }
            $txDoc = [ordered]@{
                schema_version = 1
                tx_id = $txId
                req_id = $effectiveReqId
                reviewed_commit_sha = $effectiveReviewedSha
                installed_commit_sha = $gitMeta.head_sha
                backup_dir = $backupFolder
                state = if ($rollbackErrors.Count -eq 0) { "ROLLED_BACK" } else { "ROLLBACK_INCOMPLETE" }
                updated_utc = (Get-Date).ToUniversalTime().ToString("o")
                error = $errMsg
                rollback_errors = @($rollbackErrors.ToArray())
                targets = $txTargetRecords
            }
            Write-JsonAtomic $txPath ($txDoc | ConvertTo-Json -Depth 8)
        } catch {}

        if ($rollbackErrors.Count -gt 0) {
            foreach ($re in $rollbackErrors) {
                Write-Fail "Rollback error: $re"
            }
            Write-Output "[STATUS] ROLLBACK_INCOMPLETE"
        } else {
            Write-Output "[STATUS] FAILED_ROLLED_BACK"
        }
        if (Safe-TestPath $backupFolder) { Write-Output "[BACKUP_DIR] $backupFolder" }
        exit 1
    }
} finally {
    Release-InstallLock $lockInfo
}
