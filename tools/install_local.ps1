<#
.SYNOPSIS
    Safe local installer for Winter Coop (Dota 2 custom game addon).
.DESCRIPTION
    Safely installs Winter Coop from this repository into a local Dota 2 installation
    with automatic timestamped backup, deterministic copying scoped strictly to
    dota_addons\winter_coop, mandatory SHA-256 verification of every installed file,
    dry-run (-WhatIf) SHA-256 diff preview, and verified rollback (-Rollback).

    Compatible with Windows PowerShell 5.1. Requires no Administrator privileges.
    Never launches Dota 2 and never touches unrelated Steam/Valve files.
.PARAMETER DotaRoot
    Path to the Dota 2 installation root ("dota 2 beta"). Auto-detected from common
    Steam locations if omitted.
.PARAMETER RepoRoot
    Path to the Winter Coop repository root. Defaults to parent of tools/.
.PARAMETER BackupDir
    Directory where timestamped backups and manifests are stored.
    Defaults to <DotaRoot>\winter_coop_backups (or %LOCALAPPDATA%\WinterCoopBackups
    if <DotaRoot> is not writable).
.PARAMETER IncludeContent
    Also installs content\dota_addons\winter_coop alongside game\dota_addons\winter_coop.
.PARAMETER WhatIf
    Dry-run mode. Displays planned backup, file counts, and SHA-256 diff without
    creating or modifying any files in the destination.
.PARAMETER Rollback
    Path to a previous backup folder created by this script. Restores the backed-up
    files and verifies SHA-256 hashes against backup_manifest.json.
.PARAMETER AllowDirty
    Acknowledges uncommitted git changes without emitting a dirty-tree warning.
    Git branch, HEAD SHA, and dirty status are always recorded in manifests.
#>
param(
    [string]$DotaRoot = "",
    [string]$RepoRoot = "",
    [string]$BackupDir = "",
    [switch]$IncludeContent,
    [switch]$WhatIf,
    [string]$Rollback = "",
    [switch]$AllowDirty
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$AllowedTargetRelPaths = @(
    "game\dota_addons\winter_coop",
    "content\dota_addons\winter_coop"
)

function Write-Info([string]$Message) {
    Write-Output "[INFO] $Message"
}

function Write-Warn([string]$Message) {
    Write-Output "[WARN] $Message"
}

function Write-Fail([string]$Message) {
    Write-Output "[FAIL] $Message"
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

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Safe-TestPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

function Find-DotaRoot {
    $candidates = New-Object System.Collections.Generic.List[string]

    # 1. Inspect Steam registry & libraryfolders.vdf (user-level HKCU, no admin required)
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

    # 2. Common Steam installation locations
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

    # Check writability without leaving artifacts (only if parent exists)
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
        return [ordered]@{ ok = $false; output = "" }
    }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $gitCmd.Source
        $argList = @("-C", "`"$RepoPath`"") + $GitArgs
        $psi.Arguments = ($argList -join " ")
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        $stdout = $proc.StandardOutput.ReadToEnd()
        $null = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()
        return [ordered]@{
            ok = ($proc.ExitCode -eq 0)
            output = $stdout.Trim()
        }
    } catch {
        return [ordered]@{ ok = $false; output = "" }
    }
}

function Get-GitMetadata([string]$RepoPath, [bool]$AllowDirtyFlag) {
    $branchRes = Invoke-GitCapture $RepoPath @("rev-parse", "--abbrev-ref", "HEAD")
    $shaRes = Invoke-GitCapture $RepoPath @("rev-parse", "HEAD")
    $statusRes = Invoke-GitCapture $RepoPath @("status", "--porcelain")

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
        allow_dirty = $AllowDirtyFlag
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

function Remove-EmptySubdirectories([string]$RootDir) {
    if (-not (Safe-TestPath $RootDir)) { return }
    $dirs = @(Get-ChildItem -LiteralPath $RootDir -Directory -Recurse -ErrorAction SilentlyContinue)
    if ($dirs.Count -eq 0) { return }
    $sorted = $dirs | Sort-Object { $_.FullName.Length } -Descending
    foreach ($d in $sorted) {
        Assert-InsideDirectory $d.FullName $RootDir
        $children = @(Get-ChildItem -LiteralPath $d.FullName -Force -ErrorAction SilentlyContinue)
        if ($children.Count -eq 0) {
            Remove-Item -LiteralPath $d.FullName -Force
        }
    }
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

    # Remove stale files strictly inside TargetDir (never outside winter_coop)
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

function Invoke-RollbackMode([string]$BackupFolderArg, [string]$ExplicitDotaRoot, [bool]$DryRun) {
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
    } elseif ($manifest.dota_root) {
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

    # Step 1: Verify backup integrity BEFORE modifying destination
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
                        foreach ($m in $backupVerify.mismatches) {
                            Write-Fail "  [$($m.reason)] $($m.relative_path) expected=$($m.expected_sha256) actual=$($m.actual_sha256)"
                        }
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

    # Step 2: Restore each target and verify SHA-256 against backup_manifest.json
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
    exit 0
}

# ============================================================================
# Main Entry Point
# ============================================================================

if (-not [string]::IsNullOrWhiteSpace($Rollback)) {
    Invoke-RollbackMode -BackupFolderArg $Rollback -ExplicitDotaRoot $DotaRoot -DryRun ([bool]$WhatIf)
}

# 1. Resolve RepoRoot and validate source directories BEFORE touching anything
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
    Write-Fail "Verify -RepoRoot points to the Winter Coop repository root."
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
        Write-Fail "Could not auto-detect Dota 2 installation ('dota 2 beta')."
        Write-Output "Pass -DotaRoot explicitly, for example:"
        Write-Output '  powershell -ExecutionPolicy Bypass -File tools/install_local.ps1 -DotaRoot "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta"'
        exit 1
    }
    $resolvedDotaRoot = $detected
} else {
    if (-not (Safe-TestPath $DotaRoot)) {
        Write-Fail "Specified -DotaRoot does not exist: $DotaRoot"
        Write-Output "Provide an existing Dota 2 'dota 2 beta' root folder."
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
        Write-Fail "Specified -DotaRoot appears to point to the 'game' subfolder instead of the Dota 2 root ('dota 2 beta'): $resolvedDotaRoot"
        Write-Output "Pass the parent 'dota 2 beta' folder instead, for example:"
        Write-Output "  -DotaRoot `"$suggestedParent`""
    } else {
        Write-Fail "Specified -DotaRoot does not contain a 'game' subdirectory: $resolvedDotaRoot"
        Write-Output "Pass the Dota 2 installation root folder ('dota 2 beta') that contains 'game\dota_addons'."
    }
    exit 1
}

# 3. Collect git metadata and inspect source/existing target inventories
$gitMeta = Get-GitMetadata $resolvedRepoRoot ([bool]$AllowDirty)
$resolvedBackupDir = Resolve-BackupDir $BackupDir $resolvedDotaRoot ([bool]$WhatIf)
$timestampTag = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmss_fff")
$backupFolder = Join-Path $resolvedBackupDir ("backup_" + $timestampTag)
$suffix = 1
while (Safe-TestPath $backupFolder) {
    $backupFolder = Join-Path $resolvedBackupDir ("backup_" + $timestampTag + "_" + $suffix)
    $suffix++
}

Write-Output "=== Winter Coop Safe Local Installer ==="
Write-Info "RepoRoot      : $resolvedRepoRoot"
Write-Info "DotaRoot      : $resolvedDotaRoot"
Write-Info "BackupFolder  : $backupFolder"
Write-Info "IncludeContent: $([bool]$IncludeContent)"
Write-Info "Git           : branch=$($gitMeta.branch), head=$($gitMeta.head_sha), dirty=$($gitMeta.dirty) ($($gitMeta.dirty_file_count) path(s))"

if ($gitMeta.dirty -and -not $AllowDirty) {
    Write-Warn "Repository has $($gitMeta.dirty_file_count) uncommitted change(s). Dirty state will be recorded in manifests (pass -AllowDirty to acknowledge)."
}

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
        existed_before = $existedBefore
        source_inventory = $srcInv
        existing_inventory = $existingInv
        diff = $diff
    })
}

# 4. Dry-run (-WhatIf) reporting
if ($WhatIf) {
    Write-Output ""
    Write-Output "[WHATIF] Planned operations (no files will be created or modified):"
    Write-Output "  Planned backup folder : $backupFolder"
    foreach ($pt in $preparedTargets) {
        $d = $pt.diff
        Write-Output "  Target [$($pt.name)] -> $($pt.target_dir)"
        Write-Output "    Existing files to back up : $(@($pt.existing_inventory).Count) (folder exists=$($pt.existed_before))"
        Write-Output "    Source files to install   : $(@($pt.source_inventory).Count)"
        Write-Output "    SHA-256 diff              : added=$($d.added.Count), modified=$($d.modified.Count), unchanged=$($d.unchanged.Count), stale_to_remove=$($d.stale.Count)"
        foreach ($p in ($d.added | Select-Object -First 10)) { Write-Output "      + ADD  $p" }
        if ($d.added.Count -gt 10) { Write-Output "      ... (+$($d.added.Count - 10) more added)" }
        foreach ($p in ($d.modified | Select-Object -First 10)) { Write-Output "      ~ MOD  $p" }
        if ($d.modified.Count -gt 10) { Write-Output "      ... (+$($d.modified.Count - 10) more modified)" }
        foreach ($p in ($d.stale | Select-Object -First 10)) { Write-Output "      - DEL  $p" }
        if ($d.stale.Count -gt 10) { Write-Output "      ... (+$($d.stale.Count - 10) more stale)" }
    }
    Write-Output "[WHATIF] Dry-run finished cleanly. Destination was not modified."
    exit 0
}

# 5. Create timestamped full backup BEFORE copying a single file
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
        # Verify backup integrity before modifying destination
        $expectedBackupEntries = ConvertTo-ManifestFileEntries $existingFiles
        $backupCheck = Verify-DirectoryAgainstExpected $backupDestDir $expectedBackupEntries
        if (-not $backupCheck.passed) {
            Write-Fail "Backup integrity verification FAILED for [$($pt.name)]! Aborting BEFORE touching destination."
            exit 1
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
    git = $gitMeta
    total_backed_up_files = $totalBackedUp
    targets = $backupTargetManifests
}

$backupManifestPath = Join-Path $backupFolder "backup_manifest.json"
Write-Utf8NoBom $backupManifestPath ($backupManifestObj | ConvertTo-Json -Depth 10)
Write-Info "Backup completed and verified ($totalBackedUp file(s)) -> $backupManifestPath"

# 6. Copy files deterministically and perform mandatory SHA-256 verification
$allVerified = $true
$totalVerifiedFiles = 0
$allMismatches = @()
$installTargetManifests = @()

foreach ($pt in $preparedTargets) {
    $srcEntries = ConvertTo-ManifestFileEntries $pt.source_inventory
    $copyRes = Copy-DirectoryDeterministic $pt.source_dir $pt.source_inventory $pt.target_dir $resolvedDotaRoot $pt.rel_path
    $verifyRes = Verify-DirectoryAgainstExpected $pt.target_dir $srcEntries

    if (-not $verifyRes.passed) {
        $allVerified = $false
        foreach ($m in $verifyRes.mismatches) {
            $allMismatches += [ordered]@{
                target = $pt.name
                relative_path = $m.relative_path
                reason = $m.reason
                expected_sha256 = $m.expected_sha256
                actual_sha256 = $m.actual_sha256
            }
        }
    }

    $totalVerifiedFiles += $verifyRes.verified_count
    $installTargetManifests += [ordered]@{
        name = $pt.name
        source_dir = $pt.source_dir
        target_dir = $pt.target_dir
        file_count = $srcEntries.Count
        verified_file_count = $verifyRes.verified_count
        stale_removed_count = $copyRes.stale_removed_count
        verification_passed = [bool]$verifyRes.passed
        files = $srcEntries
    }

    Write-Info "Installed [$($pt.name)]: copied=$($copyRes.copied_count), stale_removed=$($copyRes.stale_removed_count), sha256_verified=$($verifyRes.verified_count)/$($srcEntries.Count)."
}

$installManifestObj = [ordered]@{
    schema_version = 1
    installed_utc = (Get-Date).ToUniversalTime().ToString("o")
    dota_root = $resolvedDotaRoot
    repo_root = $resolvedRepoRoot
    backup_folder = $backupFolder
    include_content = [bool]$IncludeContent
    git = $gitMeta
    verification_passed = $allVerified
    verified_file_count = $totalVerifiedFiles
    mismatches = $allMismatches
    targets = $installTargetManifests
}

$installManifestPath = Join-Path $backupFolder "install_manifest.json"
Write-Utf8NoBom $installManifestPath ($installManifestObj | ConvertTo-Json -Depth 10)

if (-not $allVerified) {
    Write-Fail "Mandatory SHA-256 verification FAILED! ($($allMismatches.Count) mismatch(es))"
    foreach ($m in $allMismatches) {
        Write-Fail "  [$($m.target)][$($m.reason)] $($m.relative_path) expected=$($m.expected_sha256) actual=$($m.actual_sha256)"
    }
    Write-Output ""
    Write-Output "To roll back to the previous verified state, run:"
    Write-Output "  powershell -ExecutionPolicy Bypass -File `"$PSCommandPath`" -DotaRoot `"$resolvedDotaRoot`" -Rollback `"$backupFolder`""
    exit 1
}

Write-Output "[PASS] Install completed. Verified $totalVerifiedFiles file(s) with SHA-256 match."
Write-Info "Install manifest: $installManifestPath"
exit 0
