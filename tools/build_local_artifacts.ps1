<#
.SYNOPSIS
    Controlled local build runner and provenance manifest generator for Winter Coop.
.DESCRIPTION
    Executes ONLY hardcoded whitelisted map-generation (node + map-generator/*.cjs)
    and Workshop Tools resource compilation (resourcecompiler.exe) steps against a
    clean, review-approved commit, verifies reviewed sources are byte-for-byte
    unchanged before and after build, validates live VMAP geometry via
    tools/verify_vmap_geometry.ps1, and writes a strict UTF-8 no-BOM provenance
    manifest to handoff/builds/<req_id>.build.json.

    If ANY step fails, aborts immediately with exit 1 and deletes any stale
    output manifest so a partial build can never be installed.
    Compatible with Windows PowerShell 5.1. Never launches Dota 2 or Steam.
.PARAMETER ReqId
    Handoff request identifier (regex: ^[a-zA-Z0-9._-]+$).
.PARAMETER ReviewFile
    Optional override for review JSON path. Defaults to handoff/reviews/<ReqId>.json.
.PARAMETER RepoRoot
    Repository root path. Defaults to parent of tools/.
.PARAMETER GeometryProfile
    Expected arena geometry profile: inner_3840 (default), inner_5280, enlarged_9000, or current_6000.
.PARAMETER DotaRoot
    Dota 2 installation root containing game\bin\win64\resourcecompiler.exe and
    game\dota\gameinfo.gi. Required whenever compilation or -ProbeOnly runs.
.PARAMETER RunMapGen
    Runs hardcoded node map-generator/{build,frost,overview}.cjs --profile=<GeometryProfile>.
.PARAMETER CompileTargets
    Subset of @("map", "panorama") to compile via resourcecompiler.exe.
    Accepts PowerShell arrays or comma-separated strings (e.g., "map,panorama").
    Defaults to @("map", "panorama").
.PARAMETER CompilerExe
    Optional compiler executable override (real runs require resourcecompiler.exe;
    non-resourcecompiler executables require -AllowSyntheticCompilerForTest).
.PARAMETER ResourceInfoExe
    Optional resourceinfo executable override used for post-compile RERL dependency
    verification on compiled .vmat_c files (defaults to <DotaRoot>\game\bin\win64\resourceinfo.exe;
    non-resourceinfo executables require -AllowSyntheticCompilerForTest).
.PARAMETER OutManifest
    Output build manifest path. Defaults to handoff/builds/<ReqId>.build.json.
.PARAMETER QuarantineDir
    Optional directory where compiled scratch artifacts are safely quarantined (UNVERIFIED,
    NOT installable) if compilation succeeds but a post-compile validation step (such as RERL
    verification) fails. Defaults to <OutManifestDir>\quarantine\<ReqId>.
.PARAMETER ResumeFromQuarantine
    Path to a quarantine.json written by a prior aborted build whose compilation succeeded.
    Re-verifies source immutability (across prior reviewed commit, current reviewed commit,
    and disk), tool versions, quarantined file SHA-256 hashes, VMAP geometry, and full RERL
    dependencies before copying verified artifacts into the repo and emitting -OutManifest.
.PARAMETER ReuseManifest
    Path to a prior valid provenance manifest (e.g. compiled on an earlier ancestor reviewed
    commit). Verifies that EVERY compile input/dependency is byte-for-byte unchanged between
    the prior reviewed commit, current reviewed commit, and live disk, that EVERY compiled
    artifact on disk matches prior output_hashes, and that VMAP geometry passes, then emits a
    new manifest bound to the current reviewed commit with an honest reused_from record
    without re-running resourcecompiler.exe.
.PARAMETER ProbeOnly
    Non-destructive diagnostic mode: runs preflight checks (gameinfo.gi, pak01_dir.vpk,
    resourcecompiler.exe, VMAP geometry, clean reviewed sources) and compiles a single
    fast file (winter.css) inside an ephemeral scratch addon (wc_build_<12hex>), then
    deletes the scratch addon. Writes ZERO files to the repo or live winter_coop addon
    and does not write or delete -OutManifest.
.PARAMETER AllowSyntheticCompilerForTest
    Unit-test-only opt-in allowing a synthetic stub compiler via -CompilerExe (or reusing
    a synthetic test manifest in -ReuseManifest unit tests).
    Recorded explicitly in tool_versions.resourcecompiler.synthetic = true.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$ReqId,
    [string]$ReviewFile = "",
    [string]$RepoRoot = "",
    [ValidateSet("inner_3840", "inner_5280", "enlarged_9000", "current_6000")]
    [string]$GeometryProfile = "inner_3840",
    [string]$DotaRoot = "",
    [switch]$RunMapGen,
    [string[]]$CompileTargets = @("map", "panorama"),
    [string]$CompilerExe = "",
    [string]$ResourceInfoExe = "",
    [string]$OutManifest = "",
    [string]$QuarantineDir = "",
    [string]$ResumeFromQuarantine = "",
    [string]$ReuseManifest = "",
    [switch]$ProbeOnly,
    [switch]$AllowSyntheticCompilerForTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "local_build_contract.ps1")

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
$AllowedReviewFamilies = @("CROSS_FAMILY_CLAUDE", "SAME_FAMILY_FALLBACK")

function Write-JsonAtomicNoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $tmpPath = Join-Path $parent (".tmp_" + [Guid]::NewGuid().ToString("N") + ".json")
    try {
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($tmpPath, $Content, $utf8NoBom)
        if (Test-Path -LiteralPath $FilePath) {
            [System.IO.File]::Replace($tmpPath, $FilePath, [NullString]::Value, $true)
        } else {
            [System.IO.File]::Move($tmpPath, $FilePath)
        }
    } finally {
        if (Test-Path -LiteralPath $tmpPath) {
            Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-ToolProcess([string]$ExePath, [string[]]$ArgList, [string]$WorkingDir, [string[]]$RemoveEnvVars = @()) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ExePath
    $psi.Arguments = ($ArgList | ForEach-Object { Quote-ContractArg ([string]$_) }) -join " "
    $psi.WorkingDirectory = $WorkingDir
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    foreach ($envName in @($RemoveEnvVars)) {
        if (-not [string]::IsNullOrWhiteSpace($envName) -and $psi.EnvironmentVariables.ContainsKey($envName)) {
            $psi.EnvironmentVariables.Remove($envName)
        }
    }
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    $proc.WaitForExit()
    return [ordered]@{
        exit_code = $proc.ExitCode
        stdout = $stdoutTask.GetAwaiter().GetResult().Trim()
        stderr = $stderrTask.GetAwaiter().GetResult().Trim()
    }
}

function Get-ToolMetadata([string]$ExePath, [bool]$SyntheticFlag) {
    $resolvedExe = [System.IO.Path]::GetFullPath($ExePath)
    $fileVer = ""
    try {
        $vi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($resolvedExe)
        if ($vi -and $vi.FileVersion) { $fileVer = [string]$vi.FileVersion }
    } catch {
        $fileVer = ""
    }
    $meta = [ordered]@{
        path = $resolvedExe
        version = $fileVer
        sha256 = (Get-FileSha256Hex $resolvedExe)
        synthetic = $SyntheticFlag
    }
    return $meta
}

function Get-CurrentVtexMap([string]$RepoPath) {
    $results = New-Object System.Collections.Generic.List[object]
    $specs = @(
        @{ dir = "$script:WcGameDir/materials/wc_frost"; regex = '^court_tga_[0-9a-f]{8}\.vtex_c$'; group = "wc_frost_court_vtex" },
        @{ dir = "$script:WcGameDir/materials/wc_frost"; regex = '^court_vmat_g_tspecular_[0-9a-f]{8}\.vtex_c$'; group = "wc_frost_court_specular_vtex" },
        @{ dir = "$script:WcGameDir/materials/overviews"; regex = '^winter_coliseum_tga_[0-9a-f]{8}\.vtex_c$'; group = "overview_winter_coliseum_vtex" }
    )
    foreach ($sp in $specs) {
        $absDir = ConvertTo-RepoAbsPath $RepoPath $sp.dir
        if (-not (Test-Path -LiteralPath $absDir -PathType Container)) { continue }
        $files = @(Get-ChildItem -LiteralPath $absDir -File -ErrorAction SilentlyContinue)
        foreach ($f in $files) {
            if ($f.Name -cmatch $sp.regex) {
                $rel = "$($sp.dir)/$($f.Name)"
                $results.Add(@{ rel = $rel; group = $sp.group; abs = $f.FullName })
            }
        }
    }
    return ,$results.ToArray()
}

function Assert-NotReparsePoint([string]$PathToCheck, [string]$Label) {
    if ([string]::IsNullOrWhiteSpace($PathToCheck)) { return }
    $cur = [System.IO.Path]::GetFullPath($PathToCheck).TrimEnd('\', '/')
    $root = [System.IO.Path]::GetPathRoot($cur).TrimEnd('\', '/')
    while (-not [string]::IsNullOrWhiteSpace($cur) -and -not $cur.Equals($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        if (Test-Path -LiteralPath $cur) {
            $item = Get-Item -LiteralPath $cur -Force
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Preflight FAILED: $Label '$PathToCheck' contains a symlink/junction (reparse point) at '$cur'."
            }
        }
        $parent = Split-Path -Path $cur -Parent
        if ([string]::IsNullOrWhiteSpace($parent) -or $parent.Equals($cur, [System.StringComparison]::OrdinalIgnoreCase)) { break }
        $cur = $parent.TrimEnd('\', '/')
    }
}

function Remove-ScratchDirSafely([string]$DirPath, [string]$ExpectedParent, [string]$ExpectedAddonName) {
    if ([string]::IsNullOrWhiteSpace($DirPath) -or -not (Test-Path -LiteralPath $DirPath)) { return }
    $fullDir = [System.IO.Path]::GetFullPath($DirPath).TrimEnd('\', '/')
    $fullParent = [System.IO.Path]::GetFullPath($ExpectedParent).TrimEnd('\', '/')
    $leaf = Split-Path -Path $fullDir -Leaf
    $parent = Split-Path -Path $fullDir -Parent
    if ($leaf -cne $ExpectedAddonName -or $leaf -cnotmatch '^wc_build_[0-9a-f]{12}$' -or $leaf -ieq "winter_coop") {
        throw "Refusing to delete unexpected scratch directory '$fullDir'."
    }
    if (-not $parent.Equals($fullParent, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to delete scratch directory '$fullDir' outside '$fullParent'."
    }
    $item = Get-Item -LiteralPath $fullDir -Force
    if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Refusing to recursively delete reparse point '$fullDir'."
    }
    Remove-Item -LiteralPath $fullDir -Recurse -Force
}

function Copy-FileIntoDir([string]$SourceFile, [string]$DestFile) {
    $destParent = Split-Path -Path $DestFile -Parent
    if ($destParent -and -not (Test-Path -LiteralPath $destParent -PathType Container)) {
        New-Item -ItemType Directory -Path $destParent -Force | Out-Null
    }
    Copy-Item -LiteralPath $SourceFile -Destination $DestFile -Force
}

function Remove-StaleManifest([string]$PathToDelete) {
    if (-not [string]::IsNullOrWhiteSpace($PathToDelete) -and (Test-Path -LiteralPath $PathToDelete -PathType Leaf)) {
        Remove-Item -LiteralPath $PathToDelete -Force -ErrorAction SilentlyContinue
    }
}

function Assert-SafeQuarantineDir([string]$CandidateDir, [string]$RepoRootPath, [string]$DotaRootPath, [string]$ReviewFilePath, [string]$OutManifestPath) {
    $fullCand = [System.IO.Path]::GetFullPath($CandidateDir).TrimEnd('\', '/')
    $rootPart = [System.IO.Path]::GetPathRoot($fullCand).TrimEnd('\', '/')
    if ($fullCand.Equals($rootPart, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Invalid -QuarantineDir '$fullCand': cannot be a drive root."
    }
    $candPrefix = $fullCand + "\"
    $normRepo = [System.IO.Path]::GetFullPath($RepoRootPath).TrimEnd('\', '/')
    $normReview = [System.IO.Path]::GetFullPath($ReviewFilePath).TrimEnd('\', '/')
    $normOut = [System.IO.Path]::GetFullPath($OutManifestPath).TrimEnd('\', '/')

    # Reject if QuarantineDir equals or is an ancestor of RepoRoot, ReviewFile, OutManifest, or DotaRoot
    foreach ($protected in @($normRepo, $normReview, $normOut)) {
        if ($fullCand.Equals($protected, [System.StringComparison]::OrdinalIgnoreCase) -or
            $protected.StartsWith($candPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Invalid -QuarantineDir '$fullCand': must not equal or contain '$protected'."
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($DotaRootPath)) {
        $normDota = [System.IO.Path]::GetFullPath($DotaRootPath).TrimEnd('\', '/')
        if ($fullCand.Equals($normDota, [System.StringComparison]::OrdinalIgnoreCase) -or
            $fullCand.StartsWith($normDota + "\", [System.StringComparison]::OrdinalIgnoreCase) -or
            $normDota.StartsWith($candPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Invalid -QuarantineDir '$fullCand': must not equal, contain, or point inside -DotaRoot '$normDota'."
        }
    }
    # Any QuarantineDir inside RepoRoot is strictly restricted to <RepoRoot>\handoff\builds\quarantine\<child>
    if ($fullCand.StartsWith($normRepo + "\", [System.StringComparison]::OrdinalIgnoreCase)) {
        $allowedInsideRepoBase = [System.IO.Path]::GetFullPath((Join-Path $normRepo "handoff\builds\quarantine")).TrimEnd('\', '/') + "\"
        if (-not $fullCand.StartsWith($allowedInsideRepoBase, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Invalid -QuarantineDir '$fullCand': paths inside RepoRoot are strictly limited to '$allowedInsideRepoBase<child>'."
        }
    }
    Assert-NotReparsePoint $fullCand "QuarantineDir"
    return $fullCand
}

function Remove-QuarantineDirIfInsideBuilds([string]$QDir, [string]$OutManifestPath) {
    if ([string]::IsNullOrWhiteSpace($QDir) -or -not (Test-Path -LiteralPath $QDir -PathType Container)) { return }
    $fullQ = [System.IO.Path]::GetFullPath($QDir).TrimEnd('\', '/')
    $qBase = [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Path $OutManifestPath -Parent) "quarantine")).TrimEnd('\', '/')
    if (-not $fullQ.StartsWith($qBase + "\", [System.StringComparison]::OrdinalIgnoreCase)) { return }
    try {
        Assert-NotReparsePoint $qBase "Quarantine base"
        Assert-NotReparsePoint $fullQ "Quarantine dir"
    } catch {
        return
    }
    Remove-Item -LiteralPath $fullQ -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $qBase -PathType Container) {
        $rem = @(Get-ChildItem -LiteralPath $qBase -Force -ErrorAction SilentlyContinue)
        if ($rem.Count -eq 0) {
            Remove-Item -LiteralPath $qBase -Force -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-MapRerlVerification(
    [hashtable]$VmatPathsByRel,
    [System.Collections.Generic.HashSet[string]]$StagedRepoRelSet,
    [string]$ResourceInfoPath,
    [bool]$IsSyntheticResourceInfo,
    [string]$DotaGameDir,
    [string]$WorkingDir,
    [bool]$AllowSynthetic,
    [System.Collections.Generic.List[string]]$CommandsExecuted,
    [System.Collections.Specialized.OrderedDictionary]$CompileExitCodes
) {
    if ([string]::IsNullOrWhiteSpace($ResourceInfoPath)) {
        if (-not $AllowSynthetic) {
            throw "RERL dependency check FAILED: resourceinfo.exe not found under DotaRoot\game\bin\win64 (pass -ResourceInfoExe or repair Dota 2 Workshop Tools; real map builds fail closed without RERL verification)."
        }
        Write-Output "[WARN] [TEST-ONLY] resourceinfo.exe not provided under -AllowSyntheticCompilerForTest; skipping RERL check."
        return
    }

    $riLabel = if ($IsSyntheticResourceInfo) { (Split-Path -Path $ResourceInfoPath -Leaf) + "[SYNTHETIC]" } else { "resourceinfo.exe" }
    foreach ($vmatRel in @("materials/wc_frost/court.vmat_c", "materials/overviews/winter_coliseum.vmat_c")) {
        if (-not $VmatPathsByRel.ContainsKey($vmatRel)) {
            throw "RERL dependency check FAILED: compiled material path missing for '$vmatRel'."
        }
        $vmatAbs = [string]$VmatPathsByRel[$vmatRel]
        $vmatLeaf = Split-Path -Path $vmatRel -Leaf
        $riArgs = @("-game", $DotaGameDir, "-i", $vmatAbs, "-all")
        $riCmdStr = "$riLabel $($riArgs -join ' ')"
        Write-Output "[INFO] Running RERL check: $riCmdStr"
        $riRes = Invoke-ToolProcess $ResourceInfoPath $riArgs $WorkingDir
        $CommandsExecuted.Add($riCmdStr)
        $CompileExitCodes["rerl:$vmatLeaf"] = $riRes.exit_code
        if ($riRes.exit_code -ne 0) {
            throw "RERL dependency check FAILED: resourceinfo exited $($riRes.exit_code) for '$vmatRel': $($riRes.stderr)"
        }
        try {
            $rerlDeps = Get-ResourceInfoRerlVtexDeps $riRes.stdout $vmatRel
        } catch {
            $previewLines = @(([string]$riRes.stdout -split "`r?`n") | Select-Object -First 20)
            if ($previewLines.Count -gt 0) {
                Write-Output "[DIAG] resourceinfo stdout preview for '$vmatRel' (first $($previewLines.Count) lines):"
                foreach ($pl in $previewLines) { Write-Output "  | $pl" }
            }
            throw
        }
        if ($rerlDeps.Count -eq 0) {
            throw "RERL dependency check FAILED: zero addon .vtex dependencies found in RERL block for '$vmatRel' (possible unexpected resourceinfo format)."
        }
        # Cross-verify against authoritative Source 2 binary RERL block for real compiled .vmat_c resources
        if (-not $IsSyntheticResourceInfo -and -not $AllowSynthetic) {
            $binDeps = Get-CompiledResourceBinaryRerlVtexDeps $vmatAbs $vmatRel
            if ($binDeps.Count -ne $rerlDeps.Count) {
                throw "RERL dependency check FAILED: binary RERL ($($binDeps -join ', ')) disagrees with resourceinfo RERL ($($rerlDeps -join ', ')) for '$vmatRel'."
            }
            for ($bi = 0; $bi -lt $binDeps.Count; $bi++) {
                if (-not $binDeps[$bi].Equals($rerlDeps[$bi], [System.StringComparison]::OrdinalIgnoreCase)) {
                    throw "RERL dependency check FAILED: binary RERL entry '$($binDeps[$bi])' disagrees with resourceinfo entry '$($rerlDeps[$bi])' for '$vmatRel'."
                }
            }
        }
        foreach ($depRel in $rerlDeps) {
            $expectedRepoRel = "$script:WcGameDir/$depRel"
            if (-not $StagedRepoRelSet.Contains($expectedRepoRel)) {
                throw "RERL dependency check FAILED: compiled '$vmatRel' references '$depRel', which is missing from staged copy plan ('$expectedRepoRel')."
            }
        }
        Write-Output "[INFO] RERL check PASS for '$vmatRel': $($rerlDeps -join ', ')"
    }
}

function Save-QuarantinedArtifacts(
    [string]$TargetQuarantineDir,
    [System.Collections.Generic.List[hashtable]]$StagedCopyPlan,
    [string]$ReqIdVal,
    [string]$ReviewedCommitSha,
    [string]$ReviewedTreeSha,
    [string]$GeometryProfileVal,
    [string[]]$CompileTargetsList,
    [System.Collections.Specialized.OrderedDictionary]$SourceHashes,
    [System.Collections.Specialized.OrderedDictionary]$ToolVersions,
    [string[]]$CommandsList,
    [System.Collections.Specialized.OrderedDictionary]$CompileCodesSnapshot,
    [string]$FailureReason
) {
    $qFilesRoot = Join-Path $TargetQuarantineDir "files"
    if (Test-Path -LiteralPath $TargetQuarantineDir) {
        Assert-NotReparsePoint $TargetQuarantineDir "QuarantineDir"
        $existingChildren = @(Get-ChildItem -LiteralPath $TargetQuarantineDir -Force -ErrorAction SilentlyContinue)
        if ($existingChildren.Count -gt 0) {
            $existingQJson = Join-Path $TargetQuarantineDir "quarantine.json"
            $canOverwrite = $false
            if (Test-Path -LiteralPath $existingQJson -PathType Leaf) {
                try {
                    $exObj = Get-Content -LiteralPath $existingQJson -Raw -Encoding UTF8 | ConvertFrom-Json
                    if ($null -ne $exObj -and (Test-ContractHasProperty $exObj "status") -and ([string]$exObj.status -ceq "QUARANTINED_UNVERIFIED")) {
                        $canOverwrite = $true
                    }
                } catch { $canOverwrite = $false }
            }
            if (-not $canOverwrite) {
                throw "Refusing to wipe non-empty -QuarantineDir '$TargetQuarantineDir' without an existing QUARANTINED_UNVERIFIED quarantine.json."
            }
            Remove-Item -LiteralPath $TargetQuarantineDir -Recurse -Force
        }
    }
    New-Item -ItemType Directory -Path $qFilesRoot -Force | Out-Null

    $allowedTargetSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($ct in @($CompileTargetsList)) { [void]$allowedTargetSet.Add(([string]$ct).Trim().ToLowerInvariant()) }

    $qFilesMeta = [ordered]@{}
    foreach ($entry in $StagedCopyPlan) {
        $srcFile = [string]$entry.src
        $repoRel = [string]$entry.repo_rel
        $canonRel = ConvertTo-CanonicalRepoRelPath $repoRel
        $qRule = if ($null -ne $canonRel) { Get-DerivedArtifactRule $canonRel } else { $null }
        if ($null -eq $canonRel -or $null -eq $qRule -or $qRule.kind -cne "compiled" -or (-not $allowedTargetSet.Contains([string]$qRule.target))) {
            throw "Quarantine refused non-compiled or out-of-target path '$repoRel'."
        }
        $dstQAbs = [System.IO.Path]::GetFullPath((Join-Path $qFilesRoot ($canonRel.Replace('/', '\'))))
        $qPrefix = [System.IO.Path]::GetFullPath($qFilesRoot).TrimEnd('\', '/') + "\"
        if (-not $dstQAbs.StartsWith($qPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Quarantine path escape blocked for '$canonRel'."
        }
        Copy-FileIntoDir $srcFile $dstQAbs
        $fi = Get-Item -LiteralPath $dstQAbs
        $qFilesMeta[$canonRel] = [ordered]@{
            rel_path = "files/$canonRel"
            sha256 = (Get-FileSha256Hex $dstQAbs)
            size = [int64]$fi.Length
        }
    }

    $qDoc = [ordered]@{
        schema_version = 1
        status = "QUARANTINED_UNVERIFIED"
        req_id = $ReqIdVal
        reviewed_commit_sha = $ReviewedCommitSha
        reviewed_tree_sha = $ReviewedTreeSha
        geometry_profile = $GeometryProfileVal
        compile_targets = @($CompileTargetsList)
        source_hashes = $SourceHashes
        tool_versions = $ToolVersions
        commands = @($CommandsList)
        compile_exit_codes = $CompileCodesSnapshot
        quarantined_files = $qFilesMeta
        failure_reason = $FailureReason
        created_utc = (Get-Date).ToUniversalTime().ToString("o")
    }
    $qManifestPath = Join-Path $TargetQuarantineDir "quarantine.json"
    Write-JsonAtomicNoBom $qManifestPath (($qDoc | ConvertTo-Json -Depth 10) + "`n")
    return $qManifestPath
}

# 1. Validate inputs strictly
if ($ReqId -cnotmatch '^[a-zA-Z0-9._-]+$' -or $ReqId.Contains("..")) {
    Write-Output "[FAIL] Invalid -ReqId '$ReqId'."
    exit 1
}

$isReuseMode = -not [string]::IsNullOrWhiteSpace($ReuseManifest)
$isResumeQuarantineMode = -not [string]::IsNullOrWhiteSpace($ResumeFromQuarantine)
if ($ProbeOnly -and $RunMapGen) {
    Write-Output "[FAIL] -ProbeOnly cannot be combined with -RunMapGen (probe must be strictly non-destructive)."
    exit 1
}
if ($isReuseMode -and ($RunMapGen -or $ProbeOnly -or $isResumeQuarantineMode)) {
    Write-Output "[FAIL] -ReuseManifest cannot be combined with -RunMapGen, -ProbeOnly, or -ResumeFromQuarantine."
    exit 1
}
if ($isResumeQuarantineMode -and ($RunMapGen -or $ProbeOnly)) {
    Write-Output "[FAIL] -ResumeFromQuarantine cannot be combined with -RunMapGen or -ProbeOnly."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
} else {
    if (-not (Test-Path -LiteralPath $RepoRoot -PathType Container)) {
        Write-Output "[FAIL] -RepoRoot does not exist: $RepoRoot"
        exit 1
    }
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\', '/')
}

$resolvedReviewFile = if ([string]::IsNullOrWhiteSpace($ReviewFile)) {
    [System.IO.Path]::GetFullPath((Join-Path $resolvedRepoRoot "handoff\reviews\${ReqId}.json"))
} else {
    [System.IO.Path]::GetFullPath($ReviewFile)
}

$resolvedOutManifest = if ([string]::IsNullOrWhiteSpace($OutManifest)) {
    [System.IO.Path]::GetFullPath((Join-Path $resolvedRepoRoot "handoff\builds\${ReqId}.build.json"))
} else {
    [System.IO.Path]::GetFullPath($OutManifest)
}

$normalizedTargets = New-Object System.Collections.Generic.List[string]
$targetSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
foreach ($t in @($CompileTargets)) {
    if ($null -eq $t) { continue }
    $rawItem = [string]$t
    if ([string]::IsNullOrWhiteSpace($rawItem)) { continue }
    foreach ($part in ($rawItem -split ',')) {
        if ([string]::IsNullOrWhiteSpace($part)) {
            Write-Output "[FAIL] Invalid empty token in -CompileTargets '$rawItem' (allowed: map, panorama)."
            exit 1
        }
        $tl = $part.Trim().ToLowerInvariant()
        if ($tl -ne "map" -and $tl -ne "panorama") {
            Write-Output "[FAIL] Invalid compile target '$part' (allowed: map, panorama)."
            exit 1
        }
        if ($targetSet.Add($tl)) {
            $normalizedTargets.Add($tl)
        }
    }
}
if (-not $ProbeOnly -and -not $RunMapGen -and -not $isResumeQuarantineMode -and $normalizedTargets.Count -eq 0) {
    Write-Output "[FAIL] Nothing to build: pass -RunMapGen and/or non-empty -CompileTargets."
    exit 1
}

if (-not $resolvedReviewFile.EndsWith(".json", [System.StringComparison]::OrdinalIgnoreCase) -or
    -not (Test-Path -LiteralPath $resolvedReviewFile -PathType Leaf)) {
    Write-Output "[FAIL] Invalid or missing -ReviewFile '$resolvedReviewFile' (must be an existing .json file)."
    exit 1
}

if (-not $resolvedOutManifest.EndsWith(".build.json", [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Output "[FAIL] Invalid -OutManifest '$resolvedOutManifest': must end with '.build.json'."
    exit 1
}
if (Test-Path -LiteralPath $resolvedOutManifest -PathType Container) {
    Write-Output "[FAIL] Invalid -OutManifest '$resolvedOutManifest': path is a directory."
    exit 1
}
$normRepoPrefix = $resolvedRepoRoot + "\"
$forbiddenOutDirs = @(
    ($normRepoPrefix + "files-mentioned-by-the-user-dota\"),
    ($normRepoPrefix + "tools\")
)
foreach ($forbDir in $forbiddenOutDirs) {
    $forbTrim = $forbDir.TrimEnd('\')
    if ($resolvedOutManifest.StartsWith($forbDir, [System.StringComparison]::OrdinalIgnoreCase) -or
        $resolvedOutManifest.Equals($forbTrim, [System.StringComparison]::OrdinalIgnoreCase)) {
        Write-Output "[FAIL] Invalid -OutManifest '$resolvedOutManifest': must not point inside '$forbTrim'."
        exit 1
    }
}
if ($resolvedOutManifest.Equals($resolvedReviewFile, [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Output "[FAIL] Invalid -OutManifest '$resolvedOutManifest': must not overwrite -ReviewFile."
    exit 1
}

$resolvedReuseManifest = ""
if ($isReuseMode) {
    $resolvedReuseManifest = [System.IO.Path]::GetFullPath($ReuseManifest)
    if (-not $resolvedReuseManifest.EndsWith(".build.json", [System.StringComparison]::OrdinalIgnoreCase) -or
        -not (Test-Path -LiteralPath $resolvedReuseManifest -PathType Leaf)) {
        Write-Output "[FAIL] Invalid or missing -ReuseManifest '$resolvedReuseManifest' (must be an existing .build.json file)."
        exit 1
    }
}
$resolvedResumeQuarantine = ""
if ($isResumeQuarantineMode) {
    $resolvedResumeQuarantine = [System.IO.Path]::GetFullPath($ResumeFromQuarantine)
    if (-not (Split-Path -Path $resolvedResumeQuarantine -Leaf).Equals("quarantine.json", [System.StringComparison]::OrdinalIgnoreCase) -or
        -not (Test-Path -LiteralPath $resolvedResumeQuarantine -PathType Leaf)) {
        Write-Output "[FAIL] Invalid or missing -ResumeFromQuarantine '$resolvedResumeQuarantine' (must be an existing quarantine.json file)."
        exit 1
    }
    try {
        Assert-NotReparsePoint $resolvedResumeQuarantine "ResumeFromQuarantine"
    } catch {
        Write-Output "[FAIL] $($_.Exception.Message)"
        exit 1
    }
}
$resolvedQuarantineDir = if ([string]::IsNullOrWhiteSpace($QuarantineDir)) {
    [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Path $resolvedOutManifest -Parent) ("quarantine\" + $ReqId)))
} else {
    [System.IO.Path]::GetFullPath($QuarantineDir)
}
try {
    $resolvedQuarantineDir = Assert-SafeQuarantineDir $resolvedQuarantineDir $resolvedRepoRoot $DotaRoot $resolvedReviewFile $resolvedOutManifest
} catch {
    Write-Output "[FAIL] $($_.Exception.Message)"
    exit 1
}
$preserveOutOnError = ($ProbeOnly -or ($isReuseMode -and $resolvedOutManifest.Equals($resolvedReuseManifest, [System.StringComparison]::OrdinalIgnoreCase)))

# Only delete any stale manifest AFTER validating params (and NEVER in -ProbeOnly or in-place -ReuseManifest mode)
if (-not $preserveOutOnError) {
    Remove-StaleManifest $resolvedOutManifest
}

try {
    Write-Output "=== Winter Coop Controlled Local Artifact Builder ==="
    Write-Output "[INFO] req_id          : $ReqId"
    Write-Output "[INFO] repo_root       : $resolvedRepoRoot"
    Write-Output "[INFO] geometry_profile: $GeometryProfile"
    Write-Output "[INFO] run_mapgen      : $([bool]$RunMapGen)"
    Write-Output "[INFO] compile_targets : $($normalizedTargets -join ', ')"
    Write-Output "[INFO] out_manifest    : $resolvedOutManifest"

    # 2. Validate review JSON strictly
    if (-not (Test-Path -LiteralPath $resolvedReviewFile -PathType Leaf)) {
        throw "Review file not found: $resolvedReviewFile"
    }
    $review = Get-Content -LiteralPath $resolvedReviewFile -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $review) {
        throw "Review JSON empty or invalid: $resolvedReviewFile"
    }
    foreach ($prop in $review.PSObject.Properties) {
        if ($AllowedReviewKeys -notcontains $prop.Name) {
            throw "Disallowed/unknown key '$($prop.Name)' in review JSON."
        }
    }
    if (-not (Test-ContractHasProperty $review "schema_version") -or -not (Test-ContractIsInteger $review.schema_version) -or ([int64]$review.schema_version -ne 1L)) {
        throw "Review schema_version must be integer 1."
    }
    $revReqId = if (Test-ContractHasProperty $review "req_id") { [string]$review.req_id } else { "" }
    if ($revReqId -cne $ReqId) {
        throw "Review req_id '$revReqId' does not match -ReqId '$ReqId'."
    }
    $verdict = if (Test-ContractHasProperty $review "verdict") { [string]$review.verdict } else { "" }
    if ($verdict -cne "APPROVE_FOR_PLAYTEST") {
        throw "Review verdict is '$verdict' (must be 'APPROVE_FOR_PLAYTEST')."
    }
    $reviewFamily = if (Test-ContractHasProperty $review "review_family") { [string]$review.review_family } else { "" }
    if ($AllowedReviewFamilies -notcontains $reviewFamily) {
        throw "Invalid review_family '$reviewFamily'."
    }
    $reviewedCommitSha = if (Test-ContractHasProperty $review "reviewed_commit_sha") { ([string]$review.reviewed_commit_sha).ToLowerInvariant() } else { "" }
    $reviewedTreeSha = if (Test-ContractHasProperty $review "reviewed_tree_sha") { ([string]$review.reviewed_tree_sha).ToLowerInvariant() } else { "" }
    if ($reviewedCommitSha -cnotmatch '^[0-9a-f]{40}$' -or $reviewedTreeSha -cnotmatch '^[0-9a-f]{40}$') {
        throw "Review commit/tree SHA format invalid."
    }

    $treeRes = Invoke-ContractGitCapture $resolvedRepoRoot @("rev-parse", "${reviewedCommitSha}^{tree}")
    if (-not $treeRes.ok -or -not $treeRes.output.Equals($reviewedTreeSha, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "reviewed_tree_sha mismatch for '$reviewedCommitSha'."
    }
    $ancRes = Invoke-ContractGitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", $reviewedCommitSha, "HEAD")
    if (-not $ancRes.ok) {
        throw "reviewed_commit_sha '$reviewedCommitSha' is not an ancestor of HEAD."
    }

    if ($isReuseMode) {
        Write-Output "[INFO] mode            : REUSE_VERIFIED_ARTIFACTS (from $resolvedReuseManifest)"

        # Validate prior manifest strictly (no weakening: schema, non-synthetic, compile_exit_codes=0, profile match)
        $priorRawObj = Get-Content -LiteralPath $resolvedReuseManifest -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $priorRawObj -or -not ($priorRawObj -is [System.Management.Automation.PSCustomObject])) {
            throw "Reuse FAILED: Prior manifest is not a valid JSON object: '$resolvedReuseManifest'."
        }
        $priorCommitHint = if (Test-ContractHasProperty $priorRawObj "reviewed_commit_sha") { ([string]$priorRawObj.reviewed_commit_sha).ToLowerInvariant() } else { "" }
        $priorTreeHint = if (Test-ContractHasProperty $priorRawObj "reviewed_tree_sha") { ([string]$priorRawObj.reviewed_tree_sha).ToLowerInvariant() } else { "" }
        $priorReqHint = if (Test-ContractHasProperty $priorRawObj "req_id") { [string]$priorRawObj.req_id } else { "" }

        $prior = Read-AndValidateBuildManifest -ManifestPath $resolvedReuseManifest `
            -ExpectedReqId $priorReqHint `
            -ExpectedReviewedCommitSha $priorCommitHint `
            -ExpectedReviewedTreeSha $priorTreeHint `
            -ExpectedProfile $GeometryProfile `
            -AllowSyntheticManifestForTest:$AllowSyntheticCompilerForTest

        if ($null -ne $prior.reused_from) {
            throw "Reuse FAILED: Chained reuse is disallowed; supply the original compiled manifest."
        }

        # Prior commit MUST be an ancestor of current reviewed commit with matching tree
        $priorTreeRes = Invoke-ContractGitCapture $resolvedRepoRoot @("rev-parse", "$($prior.reviewed_commit_sha)^{tree}")
        if (-not $priorTreeRes.ok -or -not $priorTreeRes.output.Equals($prior.reviewed_tree_sha, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Reuse FAILED: Prior reviewed_tree_sha mismatch for '$($prior.reviewed_commit_sha)'."
        }
        $priorAncRes = Invoke-ContractGitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", $prior.reviewed_commit_sha, $reviewedCommitSha)
        if (-not $priorAncRes.ok) {
            throw "Reuse FAILED: Prior reviewed_commit_sha '$($prior.reviewed_commit_sha)' is not an ancestor of '$reviewedCommitSha'."
        }

        # tools/ and .gitattributes must have ZERO diffs/uncommitted changes after current reviewed commit
        $toolsDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @("tools/", ".gitattributes")
        if ($toolsDiff.Count -gt 0) {
            throw "Reuse FAILED: 'tools/' or '.gitattributes' modified after $reviewedCommitSha."
        }
        $toolsDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
        if ($toolsDirty.Count -gt 0) {
            throw "Reuse FAILED: Uncommitted/ignored modifications in 'tools/' or '.gitattributes'."
        }

        # Verify ALL mandatory sources for prior.allowed_outputs are present in prior.source_hashes AND unchanged from prior commit -> current reviewed commit -> live disk
        $mandatoryReuseSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($ao in $prior.allowed_outputs) {
            $rule = Get-DerivedArtifactRule $ao
            if ($null -eq $rule) { throw "Reuse FAILED: Disallowed output in prior manifest: '$ao'." }
            foreach ($imm in @($rule.immutable_source_inputs)) { [void]$mandatoryReuseSources.Add([string]$imm) }
            foreach ($cin in @($rule.compile_inputs)) {
                $cinStr = [string]$cin
                if (-not $prior.allowed_output_set.Contains($cinStr)) { [void]$mandatoryReuseSources.Add($cinStr) }
            }
        }
        foreach ($ms in $mandatoryReuseSources) {
            if (-not $prior.source_hashes.ContainsKey($ms)) {
                throw "Reuse FAILED: Mandatory compile input '$ms' missing from prior manifest source_hashes."
            }
        }

        $allPriorSources = @($prior.source_hashes.Keys | Sort-Object)
        $srcDiffBetweenCommits = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $prior.reviewed_commit_sha -ToRef $reviewedCommitSha -ScopePaths $allPriorSources
        if ($srcDiffBetweenCommits.Count -gt 0) {
            $dLines = @($srcDiffBetweenCommits | ForEach-Object { $_.raw }) -join "; "
            throw "Reuse FAILED: Compile input(s) changed between $($prior.reviewed_commit_sha) and $reviewedCommitSha (must recompile affected target): $dLines"
        }

        $verifiedSourceHashes = [ordered]@{}
        foreach ($srcRel in $allPriorSources) {
            Assert-LiveFileMatchesReviewedCommit -RepoPath $resolvedRepoRoot -ReviewedCommitSha $reviewedCommitSha -CanonRelPath $srcRel
            $liveSha = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $srcRel)
            $expSha = [string]$prior.source_hashes[$srcRel]
            if (-not $liveSha.Equals($expSha, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Reuse FAILED: Live SHA-256 mismatch for source '$srcRel' (prior=$expSha, live=$liveSha)."
            }
            $verifiedSourceHashes[$srcRel] = $liveSha
        }
        Write-Output "[INFO] Reuse source check PASS ($($verifiedSourceHashes.Count) compile input(s) identical across $($prior.reviewed_commit_sha), $reviewedCommitSha, and disk)."

        # Verify every compiled artifact in prior.allowed_outputs exists on disk with exact SHA-256, and every deleted_obsolete_outputs is absent
        $verifiedOutputHashes = [ordered]@{}
        foreach ($ao in ($prior.allowed_outputs | Sort-Object)) {
            $absAo = ConvertTo-RepoAbsPath $resolvedRepoRoot $ao
            if (-not (Test-Path -LiteralPath $absAo -PathType Leaf)) {
                throw "Reuse FAILED: Previously compiled artifact missing on disk: '$ao'."
            }
            $liveAoSha = Get-FileSha256Hex $absAo
            $expAoSha = [string]$prior.output_hashes[$ao]
            if (-not $liveAoSha.Equals($expAoSha, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Reuse FAILED: Artifact SHA-256 mismatch for '$ao' (prior=$expAoSha, live=$liveAoSha)."
            }
            $verifiedOutputHashes[$ao] = $liveAoSha
        }
        foreach ($delPath in $prior.deleted_obsolete_outputs) {
            $absDel = ConvertTo-RepoAbsPath $resolvedRepoRoot $delPath
            if (Test-Path -LiteralPath $absDel) {
                throw "Reuse FAILED: Obsolete artifact '$delPath' still exists on disk."
            }
        }

        # Verify NO unauthorized diffs or dirty files exist under files-mentioned-by-the-user-dota/
        $gameScope = "$script:WcAddonBase/"
        $reuseChangedMap = @{}
        foreach ($de in (Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope))) {
            $reuseChangedMap[$de.path] = $de.status
        }
        foreach ($se in (Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @($gameScope) -IncludeIgnored)) {
            $reuseChangedMap[$se.path] = $se.status
        }
        $reuseDiffList = New-Object System.Collections.Generic.List[string]
        foreach ($chgPath in ($reuseChangedMap.Keys | Sort-Object)) {
            $chgStatus = $reuseChangedMap[$chgPath]
            if ($chgStatus -ceq "D") {
                if (-not $prior.deleted_obsolete_set.Contains($chgPath)) {
                    throw "Reuse FAILED: Undeclared deleted file in '$gameScope': '$chgPath'."
                }
            } else {
                if (-not $prior.allowed_output_set.Contains($chgPath)) {
                    throw "Reuse FAILED: Undeclared modified/untracked file in '$gameScope' (status=$chgStatus): '$chgPath'."
                }
            }
            $reuseDiffList.Add($chgPath)
        }

        # Re-run deterministic VMAP geometry verifier on live winter_coliseum.vmap
        $verifierScript = Join-Path $PSScriptRoot "verify_vmap_geometry.ps1"
        if (-not (Test-Path -LiteralPath $verifierScript -PathType Leaf)) {
            throw "Geometry verifier missing: $verifierScript"
        }
        $psExe = (Get-Command "powershell.exe").Source
        $verArgs = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", $verifierScript, "-RepoRoot", $resolvedRepoRoot, "-ExpectedProfile", $GeometryProfile)
        Write-Output "[INFO] Running live VMAP geometry check for reused artifacts..."
        $verRes = Invoke-ToolProcess $psExe $verArgs $resolvedRepoRoot
        if ($verRes.stdout) { Write-Output $verRes.stdout }
        if ($verRes.exit_code -ne 0) {
            throw "Reuse FAILED: VMAP geometry verification failed for profile '$GeometryProfile' (exit=$($verRes.exit_code)): $($verRes.stderr)"
        }

        $reusedDoc = [ordered]@{
            schema_version = 1
            req_id = $ReqId
            reviewed_commit_sha = $reviewedCommitSha
            reviewed_tree_sha = $reviewedTreeSha
            geometry_profile = $GeometryProfile
            source_hashes = $verifiedSourceHashes
            commands = @($prior.commands)
            tool_versions = $prior.tool_versions_obj
            allowed_outputs = @($prior.allowed_outputs | Sort-Object)
            output_hashes = $verifiedOutputHashes
            deleted_obsolete_outputs = @($prior.deleted_obsolete_outputs | Sort-Object)
            verification_results = [ordered]@{
                pre_source_check = "PASS"
                post_source_check = "PASS"
                vmap_geometry = "PASS"
                compile_exit_codes = $prior.compile_exit_codes_obj
            }
            diff_from_reviewed_tree = @($reuseDiffList.ToArray())
            reused_from = [ordered]@{
                prior_req_id = $prior.req_id
                prior_reviewed_commit_sha = $prior.reviewed_commit_sha
                prior_reviewed_tree_sha = $prior.reviewed_tree_sha
                prior_manifest_sha256 = $prior.build_manifest_sha256
                prior_created_utc = $prior.created_utc
            }
            created_utc = (Get-Date).ToUniversalTime().ToString("o")
        }
        Write-JsonAtomicNoBom $resolvedOutManifest (($reusedDoc | ConvertTo-Json -Depth 10) + "`n")
        Write-Output "[PASS] Reused provenance manifest written: $resolvedOutManifest ($($verifiedOutputHashes.Count) verified artifact(s) reused from $($prior.reviewed_commit_sha), 0 recompilations)."
        exit 0
    }

    if ($isResumeQuarantineMode) {
        Write-Output "[INFO] mode            : RESUME_FROM_QUARANTINE ($resolvedResumeQuarantine)"

        $qRawBytes = [System.IO.File]::ReadAllBytes($resolvedResumeQuarantine)
        if ($qRawBytes.Length -eq 0) {
            throw "Resume FAILED: Quarantine manifest is empty: '$resolvedResumeQuarantine'."
        }
        $qShaObj = [System.Security.Cryptography.SHA256]::Create()
        try {
            $qManifestSha256 = ([System.BitConverter]::ToString($qShaObj.ComputeHash($qRawBytes)).Replace("-", "")).ToUpperInvariant()
        } finally {
            $qShaObj.Dispose()
        }
        $qUtf8 = New-Object System.Text.UTF8Encoding($false)
        $qBom = if ($qRawBytes.Length -ge 3 -and $qRawBytes[0] -eq 0xEF -and $qRawBytes[1] -eq 0xBB -and $qRawBytes[2] -eq 0xBF) { 3 } else { 0 }
        $qObj = ($qUtf8.GetString($qRawBytes, $qBom, $qRawBytes.Length - $qBom)) | ConvertFrom-Json
        if ($null -eq $qObj -or -not ($qObj -is [System.Management.Automation.PSCustomObject])) {
            throw "Resume FAILED: Quarantine manifest is not a valid JSON object: '$resolvedResumeQuarantine'."
        }

        $allowedQKeys = @(
            "schema_version", "status", "req_id", "reviewed_commit_sha", "reviewed_tree_sha",
            "geometry_profile", "compile_targets", "source_hashes", "tool_versions", "commands",
            "compile_exit_codes", "quarantined_files", "failure_reason", "created_utc"
        )
        foreach ($qp in $qObj.PSObject.Properties) {
            if ($allowedQKeys -notcontains $qp.Name) {
                throw "Resume FAILED: Disallowed/unknown key '$($qp.Name)' in quarantine manifest."
            }
        }
        if (-not (Test-ContractHasProperty $qObj "schema_version") -or -not (Test-ContractIsInteger $qObj.schema_version) -or ([int64]$qObj.schema_version -ne 1L)) {
            throw "Resume FAILED: Quarantine schema_version must be integer 1."
        }
        $qStatus = if (Test-ContractHasProperty $qObj "status") { [string]$qObj.status } else { "" }
        if ($qStatus -cne "QUARANTINED_UNVERIFIED") {
            throw "Resume FAILED: Quarantine status is '$qStatus' (expected 'QUARANTINED_UNVERIFIED')."
        }
        $qReqId = if (Test-ContractHasProperty $qObj "req_id") { [string]$qObj.req_id } else { "" }
        if ([string]::IsNullOrWhiteSpace($qReqId) -or $qReqId.Contains("..") -or ($qReqId -cnotmatch '^[a-zA-Z0-9._-]+$')) {
            throw "Resume FAILED: Quarantine req_id '$qReqId' is invalid."
        }
        $qProfile = if ((Test-ContractHasProperty $qObj "geometry_profile") -and ($qObj.geometry_profile -is [string])) { [string]$qObj.geometry_profile } else { "" }
        if ($qProfile -cne $GeometryProfile) {
            throw "Resume FAILED: Quarantine geometry_profile '$qProfile' does not match -GeometryProfile '$GeometryProfile'."
        }
        $qCommit = if (Test-ContractHasProperty $qObj "reviewed_commit_sha") { ([string]$qObj.reviewed_commit_sha).ToLowerInvariant() } else { "" }
        $qTree = if (Test-ContractHasProperty $qObj "reviewed_tree_sha") { ([string]$qObj.reviewed_tree_sha).ToLowerInvariant() } else { "" }
        if ($qCommit -cnotmatch '^[0-9a-f]{40}$' -or $qTree -cnotmatch '^[0-9a-f]{40}$') {
            throw "Resume FAILED: Quarantine commit/tree SHA format invalid."
        }
        $qTreeRes = Invoke-ContractGitCapture $resolvedRepoRoot @("rev-parse", "${qCommit}^{tree}")
        if (-not $qTreeRes.ok -or -not $qTreeRes.output.Equals($qTree, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Resume FAILED: Quarantine reviewed_tree_sha mismatch for '$qCommit'."
        }
        $qAncRes = Invoke-ContractGitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", $qCommit, $reviewedCommitSha)
        if (-not $qAncRes.ok) {
            throw "Resume FAILED: Quarantine reviewed_commit_sha '$qCommit' is not an ancestor of '$reviewedCommitSha'."
        }
        $qCreatedUtc = if ((Test-ContractHasProperty $qObj "created_utc") -and ($qObj.created_utc -is [string])) { [string]$qObj.created_utc } else { "" }
        if ([string]::IsNullOrWhiteSpace($qCreatedUtc)) {
            throw "Resume FAILED: Quarantine manifest missing created_utc."
        }

        # Pre-resume cleanliness checks for tools/, .gitattributes, and game scope
        $toolsDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @("tools/", ".gitattributes")
        if ($toolsDiff.Count -gt 0) {
            throw "Resume FAILED: 'tools/' or '.gitattributes' modified after $reviewedCommitSha."
        }
        $toolsDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
        if ($toolsDirty.Count -gt 0) {
            throw "Resume FAILED: Uncommitted/ignored modifications in 'tools/' or '.gitattributes'."
        }
        $gameScope = "$script:WcAddonBase/"
        $preGameDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope)
        if ($preGameDiff.Count -gt 0) {
            $lines = @($preGameDiff | ForEach-Object { $_.raw }) -join "; "
            throw "Resume FAILED: '$gameScope' already differs from $reviewedCommitSha ($lines)."
        }
        $preGameDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @($gameScope) -IncludeIgnored
        if ($preGameDirty.Count -gt 0) {
            $lines = @($preGameDirty | ForEach-Object { $_.raw }) -join "; "
            throw "Resume FAILED: Uncommitted/ignored files exist in '$gameScope' before resume ($lines)."
        }

        # Validate compile_targets, tool_versions, commands, and compile_exit_codes
        $qTargetSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        if (-not (Test-ContractHasProperty $qObj "compile_targets") -or $null -eq $qObj.compile_targets -or -not ($qObj.compile_targets -is [System.Array])) {
            throw "Resume FAILED: Quarantine manifest compile_targets must be a JSON array."
        }
        foreach ($qt in @($qObj.compile_targets)) {
            if (-not ($qt -is [string])) {
                throw "Resume FAILED: Quarantine compile_targets entries must be strings."
            }
            $qtl = ([string]$qt).Trim().ToLowerInvariant()
            if ($qtl -ne "map" -and $qtl -ne "panorama") {
                throw "Resume FAILED: Invalid target '$qt' in quarantine compile_targets."
            }
            [void]$qTargetSet.Add($qtl)
        }
        if ($qTargetSet.Count -eq 0) {
            throw "Resume FAILED: Quarantine compile_targets cannot be empty."
        }

        if (-not (Test-ContractHasProperty $qObj "tool_versions") -or $null -eq $qObj.tool_versions -or -not ($qObj.tool_versions -is [System.Management.Automation.PSCustomObject])) {
            throw "Resume FAILED: Quarantine manifest missing tool_versions."
        }
        $resumeToolVersions = [ordered]@{}
        $hasRcTool = $false
        foreach ($tvProp in $qObj.tool_versions.PSObject.Properties) {
            $tvVal = $tvProp.Value
            if ($null -eq $tvVal -or -not ($tvVal -is [System.Management.Automation.PSCustomObject])) {
                throw "Resume FAILED: Quarantine tool_versions.$($tvProp.Name) must be an object."
            }
            if (-not (Test-ContractHasProperty $tvVal "synthetic") -or -not ($tvVal.synthetic -is [bool])) {
                throw "Resume FAILED: Quarantine tool_versions.$($tvProp.Name).synthetic must be boolean."
            }
            if ([bool]$tvVal.synthetic -and -not $AllowSyntheticCompilerForTest) {
                throw "Resume FAILED: Quarantine tool_versions.$($tvProp.Name) has synthetic=true (rejected without -AllowSyntheticCompilerForTest)."
            }
            $tvSha = if (Test-ContractHasProperty $tvVal "sha256") { [string]$tvVal.sha256 } else { "" }
            if ($tvSha -cnotmatch '^[0-9a-fA-F]{64}$') {
                throw "Resume FAILED: Quarantine tool_versions.$($tvProp.Name).sha256 is invalid."
            }
            if ($tvProp.Name -ceq "resourcecompiler") { $hasRcTool = $true }
            if ($tvProp.Name -cne "resourceinfo" -and $tvProp.Name -cne "verify_vmap_geometry") {
                $resumeToolVersions[$tvProp.Name] = $tvVal
            }
        }
        if (-not $hasRcTool) {
            throw "Resume FAILED: Quarantine tool_versions missing required 'resourcecompiler' provenance."
        }

        if (-not (Test-ContractHasProperty $qObj "compile_exit_codes") -or $null -eq $qObj.compile_exit_codes -or -not ($qObj.compile_exit_codes -is [System.Management.Automation.PSCustomObject])) {
            throw "Resume FAILED: Quarantine manifest missing compile_exit_codes."
        }
        $resumeExitCodes = [ordered]@{}
        foreach ($ceProp in $qObj.compile_exit_codes.PSObject.Properties) {
            if ($ceProp.Name.StartsWith("rerl:", [System.StringComparison]::Ordinal)) { continue }
            if (-not (Test-ContractIsInteger $ceProp.Value) -or ([int64]$ceProp.Value -ne 0L)) {
                throw "Resume FAILED: Quarantine compile_exit_codes.'$($ceProp.Name)' is not 0 (got '$($ceProp.Value)')."
            }
            $resumeExitCodes[$ceProp.Name] = 0
        }
        $requiredCompileKeys = New-Object System.Collections.Generic.List[string]
        if ($qTargetSet.Contains("map")) {
            foreach ($k in @("map:court.vmat", "map:winter_coliseum.vmat", "map:winter_coliseum.vmap")) { $requiredCompileKeys.Add($k) }
        }
        if ($qTargetSet.Contains("panorama")) {
            foreach ($k in @("panorama:winter.css", "panorama:winter.js", "panorama:winter.xml", "panorama:custom_ui_manifest.xml")) { $requiredCompileKeys.Add($k) }
        }
        foreach ($reqKey in $requiredCompileKeys) {
            if (-not $resumeExitCodes.Contains($reqKey)) {
                throw "Resume FAILED: Quarantine compile_exit_codes missing required step '$reqKey=0'."
            }
        }

        $resumeCommands = New-Object System.Collections.Generic.List[string]
        if (-not (Test-ContractHasProperty $qObj "commands") -or $null -eq $qObj.commands -or -not ($qObj.commands -is [System.Array])) {
            throw "Resume FAILED: Quarantine manifest commands must be a non-empty JSON array."
        }
        foreach ($qc in @($qObj.commands)) {
            if (-not ($qc -is [string]) -or [string]::IsNullOrWhiteSpace([string]$qc)) {
                throw "Resume FAILED: Quarantine manifest commands entries must be non-empty strings."
            }
            $resumeCommands.Add([string]$qc)
        }
        if ($resumeCommands.Count -lt $requiredCompileKeys.Count) {
            throw "Resume FAILED: Quarantine manifest commands count ($($resumeCommands.Count)) is smaller than required compile steps ($($requiredCompileKeys.Count))."
        }

        # Validate quarantined files strictly (whitelisted paths, no path escape, no reparse point, SHA-256 + size match)
        if (-not (Test-ContractHasProperty $qObj "quarantined_files") -or $null -eq $qObj.quarantined_files -or -not ($qObj.quarantined_files -is [System.Management.Automation.PSCustomObject])) {
            throw "Resume FAILED: Quarantine manifest missing quarantined_files."
        }
        $qParentDir = [System.IO.Path]::GetFullPath((Split-Path -Path $resolvedResumeQuarantine -Parent)).TrimEnd('\', '/')
        $qFilesPrefix = [System.IO.Path]::GetFullPath((Join-Path $qParentDir "files")).TrimEnd('\', '/') + "\"
        Assert-NotReparsePoint $qParentDir "Quarantine parent dir"

        $resumeCopyPlan = New-Object System.Collections.Generic.List[hashtable]
        $resumeRepoRelSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        $resumeVmatPaths = @{}
        $resumeNewVtexByGroup = @{
            "wc_frost_court_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
            "wc_frost_court_specular_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
            "overview_winter_coliseum_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
        }
        foreach ($qfProp in $qObj.quarantined_files.PSObject.Properties) {
            $canonOut = ConvertTo-CanonicalRepoRelPath $qfProp.Name
            $rule = if ($null -ne $canonOut) { Get-DerivedArtifactRule $canonOut } else { $null }
            if ($null -eq $canonOut -or $null -eq $rule -or $rule.kind -cne "compiled" -or (-not $qTargetSet.Contains([string]$rule.target))) {
                throw "Resume FAILED: Disallowed, non-compiled, or out-of-target quarantined output path '$($qfProp.Name)'."
            }
            if (-not $resumeRepoRelSet.Add($canonOut)) {
                throw "Resume FAILED: Duplicate canonical quarantined output path '$canonOut'."
            }
            $meta = $qfProp.Value
            if ($null -eq $meta -or -not ($meta -is [System.Management.Automation.PSCustomObject])) {
                throw "Resume FAILED: Invalid metadata entry for quarantined file '$canonOut'."
            }
            $relQ = if (Test-ContractHasProperty $meta "rel_path") { ConvertTo-CanonicalRepoRelPath ([string]$meta.rel_path) } else { $null }
            $expQSha = if (Test-ContractHasProperty $meta "sha256") { [string]$meta.sha256 } else { "" }
            if ($null -eq $relQ -or $relQ -cne "files/$canonOut" -or $expQSha -cnotmatch '^[0-9a-fA-F]{64}$') {
                throw "Resume FAILED: Corrupt quarantined_files entry for '$canonOut'."
            }
            if (-not (Test-ContractHasProperty $meta "size") -or -not (Test-ContractIsInteger $meta.size) -or ([int64]$meta.size -le 0L)) {
                throw "Resume FAILED: Invalid quarantined file size for '$canonOut'."
            }
            $absQFile = [System.IO.Path]::GetFullPath((Join-Path $qParentDir ($relQ.Replace('/', '\'))))
            if (-not $absQFile.StartsWith($qFilesPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Resume FAILED: Quarantined file escapes quarantine files directory: '$relQ'."
            }
            Assert-NotReparsePoint $absQFile "Quarantined artifact"
            if (-not (Test-Path -LiteralPath $absQFile -PathType Leaf)) {
                throw "Resume FAILED: Quarantined artifact missing on disk: '$absQFile'."
            }
            $actualLen = [int64](Get-Item -LiteralPath $absQFile).Length
            if ($actualLen -ne [int64]$meta.size) {
                throw "Resume FAILED: Quarantined artifact size mismatch for '$canonOut' (expected=$($meta.size), live=$actualLen)."
            }
            $actualSha = Get-FileSha256Hex $absQFile
            if (-not $actualSha.Equals($expQSha, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Resume FAILED: Quarantined artifact SHA-256 mismatch for '$canonOut' (manifest=$expQSha, live=$actualSha)."
            }
            $resumeCopyPlan.Add(@{ src = $absQFile; repo_rel = $canonOut })
            if (-not [string]::IsNullOrWhiteSpace([string]$rule.obsolete_group) -and $resumeNewVtexByGroup.ContainsKey([string]$rule.obsolete_group)) {
                [void]$resumeNewVtexByGroup[[string]$rule.obsolete_group].Add($canonOut)
            }
            if ($canonOut -ceq "$script:WcGameDir/materials/wc_frost/court.vmat_c") {
                $resumeVmatPaths["materials/wc_frost/court.vmat_c"] = $absQFile
            } elseif ($canonOut -ceq "$script:WcGameDir/materials/overviews/winter_coliseum.vmat_c") {
                $resumeVmatPaths["materials/overviews/winter_coliseum.vmat_c"] = $absQFile
            }
        }
        if ($resumeCopyPlan.Count -eq 0) {
            throw "Resume FAILED: Quarantine manifest contains zero quarantined files."
        }

        # Verify all mandatory outputs for compiled targets are present in quarantine
        if ($qTargetSet.Contains("map")) {
            foreach ($reqMapOut in @(
                "$script:WcGameDir/maps/winter_coliseum.vpk",
                "$script:WcGameDir/materials/wc_frost/court.vmat_c",
                "$script:WcGameDir/materials/overviews/winter_coliseum.vmat_c"
            )) {
                if (-not $resumeRepoRelSet.Contains($reqMapOut)) {
                    throw "Resume FAILED: Required map artifact missing from quarantine: '$reqMapOut'."
                }
            }
            $courtVmatResumeAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/materials/wc_frost/court.vmat"
            $reqSpecResume = (Test-VmatHasSpecularEnabled $courtVmatResumeAbs)
            if ($resumeNewVtexByGroup["wc_frost_court_vtex"].Count -eq 0) {
                throw "Resume FAILED: Quarantined map outputs missing court_tga_<8hex>.vtex_c."
            }
            if ($reqSpecResume -and $resumeNewVtexByGroup["wc_frost_court_specular_vtex"].Count -eq 0) {
                throw "Resume FAILED: Quarantined map outputs missing required court_vmat_g_tspecular_<8hex>.vtex_c."
            }
            if ($resumeNewVtexByGroup["overview_winter_coliseum_vtex"].Count -eq 0) {
                throw "Resume FAILED: Quarantined map outputs missing winter_coliseum_tga_<8hex>.vtex_c."
            }
        }
        if ($qTargetSet.Contains("panorama")) {
            foreach ($reqPanOut in @(
                "$script:WcGameDir/panorama/layout/custom_game/custom_ui_manifest.vxml_c",
                "$script:WcGameDir/panorama/layout/custom_game/winter.vxml_c",
                "$script:WcGameDir/panorama/scripts/custom_game/winter.vjs_c",
                "$script:WcGameDir/panorama/styles/custom_game/winter.vcss_c"
            )) {
                if (-not $resumeRepoRelSet.Contains($reqPanOut)) {
                    throw "Resume FAILED: Required panorama artifact missing from quarantine: '$reqPanOut'."
                }
            }
        }

        # Verify ALL mandatory sources for quarantined outputs are in source_hashes AND unchanged across qCommit -> reviewedCommitSha -> live disk
        if (-not (Test-ContractHasProperty $qObj "source_hashes") -or $null -eq $qObj.source_hashes -or -not ($qObj.source_hashes -is [System.Management.Automation.PSCustomObject])) {
            throw "Resume FAILED: Quarantine manifest missing source_hashes."
        }
        $qSourceMap = @{}
        foreach ($sp in $qObj.source_hashes.PSObject.Properties) {
            $cs = ConvertTo-CanonicalRepoRelPath $sp.Name
            $sv = [string]$sp.Value
            if ($null -eq $cs -or $sv -cnotmatch '^[0-9a-fA-F]{64}$') {
                throw "Resume FAILED: Invalid quarantine source_hashes entry '$($sp.Name)'."
            }
            $qSourceMap[$cs] = $sv.ToUpperInvariant()
        }
        $mandatoryQSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($entry in $resumeCopyPlan) {
            $rule = Get-DerivedArtifactRule ([string]$entry.repo_rel)
            foreach ($imm in @($rule.immutable_source_inputs)) { [void]$mandatoryQSources.Add([string]$imm) }
            foreach ($cin in @($rule.compile_inputs)) {
                if (-not $resumeRepoRelSet.Contains([string]$cin)) { [void]$mandatoryQSources.Add([string]$cin) }
            }
        }
        foreach ($ms in $mandatoryQSources) {
            if (-not $qSourceMap.ContainsKey($ms)) {
                throw "Resume FAILED: Mandatory compile input '$ms' missing from quarantine source_hashes."
            }
        }
        $allQSources = @($qSourceMap.Keys | Sort-Object)
        $qSrcDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $qCommit -ToRef $reviewedCommitSha -ScopePaths $allQSources
        if ($qSrcDiff.Count -gt 0) {
            $dLines = @($qSrcDiff | ForEach-Object { $_.raw }) -join "; "
            throw "Resume FAILED: Compile input(s) changed between $qCommit and $reviewedCommitSha (must recompile): $dLines"
        }
        $verifiedQSourceHashes = [ordered]@{}
        foreach ($srcRel in $allQSources) {
            Assert-LiveFileMatchesReviewedCommit -RepoPath $resolvedRepoRoot -ReviewedCommitSha $reviewedCommitSha -CanonRelPath $srcRel
            $liveSha = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $srcRel)
            if (-not $liveSha.Equals([string]$qSourceMap[$srcRel], [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Resume FAILED: Live SHA-256 mismatch for source '$srcRel' (quarantine=$($qSourceMap[$srcRel]), live=$liveSha)."
            }
            $verifiedQSourceHashes[$srcRel] = $liveSha
        }
        Write-Output "[INFO] Quarantine source check PASS ($($verifiedQSourceHashes.Count) compile input(s) identical across $qCommit, $reviewedCommitSha, and disk)."

        # Re-run deterministic VMAP geometry verifier on live winter_coliseum.vmap
        $verifierScript = Join-Path $PSScriptRoot "verify_vmap_geometry.ps1"
        if (-not (Test-Path -LiteralPath $verifierScript -PathType Leaf)) {
            throw "Resume FAILED: Geometry verifier missing: $verifierScript"
        }
        $resumeToolVersions["verify_vmap_geometry"] = Get-ToolMetadata $verifierScript $false
        $psExe = (Get-Command "powershell.exe").Source
        $verArgs = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", $verifierScript, "-RepoRoot", $resolvedRepoRoot, "-ExpectedProfile", $GeometryProfile)
        $verCmdStr = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/verify_vmap_geometry.ps1 -ExpectedProfile $GeometryProfile"
        Write-Output "[INFO] Running live VMAP geometry check for quarantined artifacts..."
        $verRes = Invoke-ToolProcess $psExe $verArgs $resolvedRepoRoot
        $resumeCommands.Add($verCmdStr)
        $resumeExitCodes["verify_vmap_geometry"] = $verRes.exit_code
        if ($verRes.stdout) { Write-Output $verRes.stdout }
        if ($verRes.exit_code -ne 0) {
            throw "Resume FAILED: VMAP geometry verification failed for profile '$GeometryProfile' (exit=$($verRes.exit_code)): $($verRes.stderr)"
        }

        # Re-run full RERL verification on quarantined .vmat_c files BEFORE copying anything into <RepoRoot>
        if ($qTargetSet.Contains("map")) {
            $resumeRiPath = ""
            $resumeRiSynth = $false
            $resumeDotaRoot = ""
            $resumeDotaGameDir = ""
            if (-not [string]::IsNullOrWhiteSpace($DotaRoot)) {
                if (-not (Test-Path -LiteralPath $DotaRoot -PathType Container)) {
                    throw "Resume FAILED: -DotaRoot does not exist: '$DotaRoot'."
                }
                $resumeDotaRoot = [System.IO.Path]::GetFullPath($DotaRoot).TrimEnd('\', '/')
                $resumeDotaGameDir = Join-Path $resumeDotaRoot "game\dota"
                $giPath = Join-Path $resumeDotaGameDir "gameinfo.gi"
                if (-not (Test-Path -LiteralPath $giPath -PathType Leaf)) {
                    throw "Resume FAILED: gameinfo.gi not found at '$giPath'."
                }
            }
            if (-not [string]::IsNullOrWhiteSpace($ResourceInfoExe)) {
                if (-not (Test-Path -LiteralPath $ResourceInfoExe -PathType Leaf)) {
                    throw "Resume FAILED: -ResourceInfoExe does not exist: '$ResourceInfoExe'."
                }
                $resumeRiPath = [System.IO.Path]::GetFullPath($ResourceInfoExe)
                $riLeaf = Split-Path -Path $resumeRiPath -Leaf
                if (-not $riLeaf.Equals("resourceinfo.exe", [System.StringComparison]::OrdinalIgnoreCase)) {
                    if (-not $AllowSyntheticCompilerForTest) {
                        throw "Resume FAILED: Non-resourceinfo executable '$riLeaf' refused without -AllowSyntheticCompilerForTest."
                    }
                    $resumeRiSynth = $true
                }
            } elseif (-not [string]::IsNullOrWhiteSpace($resumeDotaRoot)) {
                $candRi = Join-Path $resumeDotaRoot "game\bin\win64\resourceinfo.exe"
                if (Test-Path -LiteralPath $candRi -PathType Leaf) { $resumeRiPath = $candRi }
            }
            if (-not [string]::IsNullOrWhiteSpace($resumeRiPath)) {
                if ([string]::IsNullOrWhiteSpace($resumeDotaGameDir)) {
                    throw "Resume FAILED: -DotaRoot (with game\dota\gameinfo.gi) is required for RERL verification."
                }
                $resumeToolVersions["resourceinfo"] = Get-ToolMetadata $resumeRiPath $resumeRiSynth
            }
            Invoke-MapRerlVerification `
                -VmatPathsByRel $resumeVmatPaths `
                -StagedRepoRelSet $resumeRepoRelSet `
                -ResourceInfoPath $resumeRiPath `
                -IsSyntheticResourceInfo $resumeRiSynth `
                -DotaGameDir $resumeDotaGameDir `
                -WorkingDir $(if ($resumeDotaRoot) { $resumeDotaRoot } else { $resolvedRepoRoot }) `
                -AllowSynthetic ([bool]$AllowSyntheticCompilerForTest) `
                -CommandsExecuted $resumeCommands `
                -CompileExitCodes $resumeExitCodes
        }

        # ALL checks passed: copy verified quarantined files into <RepoRoot> and rotate obsolete .vtex_c hashes
        $preVtexResume = Get-CurrentVtexMap $resolvedRepoRoot
        foreach ($entry in $resumeCopyPlan) {
            $dstRepoAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot ([string]$entry.repo_rel)
            Copy-FileIntoDir ([string]$entry.src) $dstRepoAbs
        }
        if ($qTargetSet.Contains("map")) {
            foreach ($pv in $preVtexResume) {
                $grp = [string]$pv.group
                $oldRel = [string]$pv.rel
                $oldAbs = [string]$pv.abs
                if ($resumeNewVtexByGroup.ContainsKey($grp) -and $resumeNewVtexByGroup[$grp].Count -gt 0 -and (-not $resumeNewVtexByGroup[$grp].Contains($oldRel))) {
                    if (Test-Path -LiteralPath $oldAbs -PathType Leaf) {
                        Remove-Item -LiteralPath $oldAbs -Force
                    }
                }
            }
        }

        # Post-copy verification & build manifest emission
        foreach ($srcRel in $verifiedQSourceHashes.Keys) {
            Assert-LiveFileMatchesReviewedCommit -RepoPath $resolvedRepoRoot -ReviewedCommitSha $reviewedCommitSha -CanonRelPath $srcRel
            $postSha = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $srcRel)
            if (-not $postSha.Equals([string]$verifiedQSourceHashes[$srcRel], [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Resume post-check FAILED: Reviewed source '$srcRel' changed during resume."
            }
        }
        $resumeChangedMap = @{}
        foreach ($de in (Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope))) { $resumeChangedMap[$de.path] = $de.status }
        foreach ($se in (Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @($gameScope) -IncludeIgnored)) { $resumeChangedMap[$se.path] = $se.status }
        $resumeDiffList = New-Object System.Collections.Generic.List[string]
        $resumeAllowedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $resumeDeletedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($entry in $resumeCopyPlan) { [void]$resumeAllowedSet.Add([string]$entry.repo_rel) }
        foreach ($pv in $preVtexResume) {
            if (-not (Test-Path -LiteralPath ([string]$pv.abs) -PathType Leaf)) { [void]$resumeDeletedSet.Add([string]$pv.rel) }
        }
        foreach ($chgPath in ($resumeChangedMap.Keys | Sort-Object)) {
            $chgStatus = $resumeChangedMap[$chgPath]
            $resumeDiffList.Add($chgPath)
            if ($chgStatus -ceq "D") {
                if (-not $resumeDeletedSet.Contains($chgPath)) {
                    throw "Resume post-check FAILED: Unexpected deleted file '$chgPath'."
                }
            } elseif (-not $resumeAllowedSet.Contains($chgPath)) {
                throw "Resume post-check FAILED: Undeclared file modified/created during resume: '$chgPath'."
            }
        }
        $sortedResumeAllowed = @($resumeAllowedSet | Sort-Object)
        $resumeOutputHashes = [ordered]@{}
        foreach ($ao in $sortedResumeAllowed) {
            if ($verifiedQSourceHashes.Contains($ao)) {
                throw "Resume post-check FAILED: Path '$ao' overlaps between source_hashes and allowed_outputs."
            }
            $resumeOutputHashes[$ao] = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $ao)
        }
        $resumedDoc = [ordered]@{
            schema_version = 1
            req_id = $ReqId
            reviewed_commit_sha = $reviewedCommitSha
            reviewed_tree_sha = $reviewedTreeSha
            geometry_profile = $GeometryProfile
            source_hashes = $verifiedQSourceHashes
            commands = @($resumeCommands.ToArray())
            tool_versions = $resumeToolVersions
            allowed_outputs = $sortedResumeAllowed
            output_hashes = $resumeOutputHashes
            deleted_obsolete_outputs = @($resumeDeletedSet | Sort-Object)
            verification_results = [ordered]@{
                pre_source_check = "PASS"
                post_source_check = "PASS"
                vmap_geometry = "PASS"
                compile_exit_codes = $resumeExitCodes
            }
            diff_from_reviewed_tree = @($resumeDiffList.ToArray())
            reused_from = [ordered]@{
                prior_req_id = $qReqId
                prior_reviewed_commit_sha = $qCommit
                prior_reviewed_tree_sha = $qTree
                prior_manifest_sha256 = $qManifestSha256
                prior_created_utc = $qCreatedUtc
            }
            created_utc = (Get-Date).ToUniversalTime().ToString("o")
        }
        Write-JsonAtomicNoBom $resolvedOutManifest (($resumedDoc | ConvertTo-Json -Depth 10) + "`n")
        Remove-QuarantineDirIfInsideBuilds $qParentDir $resolvedOutManifest
        Write-Output "[PASS] Resumed and verified quarantined build: $resolvedOutManifest ($($sortedResumeAllowed.Count) output(s), 0 recompilations)."
        exit 0
    }

    # 3. Pre-build verification: clean tools/, clean game scope, exact reviewed source blobs & SHA-256 snapshot
    $toolsDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @("tools/", ".gitattributes")
    if ($toolsDiff.Count -gt 0) {
        throw "Pre-build check FAILED: 'tools/' or '.gitattributes' modified after $reviewedCommitSha."
    }
    $toolsDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
    if ($toolsDirty.Count -gt 0) {
        throw "Pre-build check FAILED: Uncommitted/ignored modifications in 'tools/' or '.gitattributes'."
    }

    $gameScope = "$script:WcAddonBase/"
    $preGameDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope)
    if ($preGameDiff.Count -gt 0) {
        $lines = @($preGameDiff | ForEach-Object { $_.raw }) -join "; "
        throw "Pre-build check FAILED: '$gameScope' already differs from $reviewedCommitSha ($lines). Start from clean reviewed sources."
    }
    $preGameDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @($gameScope) -IncludeIgnored
    if ($preGameDirty.Count -gt 0) {
        $lines = @($preGameDirty | ForEach-Object { $_.raw }) -join "; "
        throw "Pre-build check FAILED: Uncommitted or gitignored files exist in '$gameScope' before build ($lines)."
    }

    # Collect required immutable source anchors
    $sourcePathsSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($s in (Get-AllImmutableReviewedSourcePaths)) {
        $absCandidate = ConvertTo-RepoAbsPath $resolvedRepoRoot $s
        if (Test-Path -LiteralPath $absCandidate -PathType Leaf) {
            [void]$sourcePathsSet.Add($s)
        }
    }
    # Always require all mandatory inputs for the requested build operations
    if ($RunMapGen) {
        foreach ($bi in $script:WcBuildJsInputs) { [void]$sourcePathsSet.Add($bi) }
        [void]$sourcePathsSet.Add("$script:WcMapGenDir/frost.cjs")
        [void]$sourcePathsSet.Add("$script:WcMapGenDir/overview.cjs")
    } else {
        # Without -RunMapGen, existing map-gen content outputs serve as immutable compile inputs
        foreach ($mg in (Get-MapGenOutputPaths)) {
            $absMg = ConvertTo-RepoAbsPath $resolvedRepoRoot $mg
            if (Test-Path -LiteralPath $absMg -PathType Leaf) {
                [void]$sourcePathsSet.Add($mg)
            }
        }
    }
    if ($targetSet.Contains("map")) {
        foreach ($bi in $script:WcBuildJsInputs) { [void]$sourcePathsSet.Add($bi) }
        [void]$sourcePathsSet.Add("$script:WcMapGenDir/frost.cjs")
        [void]$sourcePathsSet.Add("$script:WcMapGenDir/overview.cjs")
        if (-not $RunMapGen) {
            [void]$sourcePathsSet.Add("$script:WcContentDir/maps/winter_coliseum.vmap")
            [void]$sourcePathsSet.Add("$script:WcContentDir/materials/wc_frost/court.vmat")
            [void]$sourcePathsSet.Add("$script:WcContentDir/materials/wc_frost/court.tga")
            [void]$sourcePathsSet.Add("$script:WcContentDir/materials/overviews/winter_coliseum.vmat")
            [void]$sourcePathsSet.Add("$script:WcContentDir/materials/overviews/winter_coliseum.tga")
        }
    }
    if ($targetSet.Contains("panorama")) {
        [void]$sourcePathsSet.Add("$script:WcContentDir/panorama/layout/custom_game/custom_ui_manifest.xml")
        [void]$sourcePathsSet.Add("$script:WcContentDir/panorama/layout/custom_game/winter.xml")
        [void]$sourcePathsSet.Add("$script:WcContentDir/panorama/scripts/custom_game/winter.js")
        [void]$sourcePathsSet.Add("$script:WcContentDir/panorama/styles/custom_game/winter.css")
    }

    $preSourceHashes = [ordered]@{}
    foreach ($srcRel in ($sourcePathsSet | Sort-Object)) {
        Assert-LiveFileMatchesReviewedCommit -RepoPath $resolvedRepoRoot -ReviewedCommitSha $reviewedCommitSha -CanonRelPath $srcRel
        $preSourceHashes[$srcRel] = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $srcRel)
    }
    Write-Output "[INFO] Pre-build source check PASS ($($preSourceHashes.Count) reviewed source file(s) matched $reviewedCommitSha)."

    # 4. Resolve required tools and capture versions/hashes
    $toolVersions = [ordered]@{}
    $verifierScript = Join-Path $PSScriptRoot "verify_vmap_geometry.ps1"
    if (-not (Test-Path -LiteralPath $verifierScript -PathType Leaf)) {
        throw "Geometry verifier missing: $verifierScript"
    }
    $toolVersions["verify_vmap_geometry"] = Get-ToolMetadata $verifierScript $false

    $nodeExePath = ""
    if ($RunMapGen) {
        $nodeCmd = Get-Command "node" -ErrorAction SilentlyContinue
        if (-not $nodeCmd) {
            throw "node executable not found on PATH (required for -RunMapGen)."
        }
        $nodeExePath = $nodeCmd.Source
        $nodeVerRes = Invoke-ToolProcess $nodeExePath @("--version") $resolvedRepoRoot
        $nodeMeta = Get-ToolMetadata $nodeExePath $false
        if ($nodeVerRes.exit_code -eq 0 -and $nodeVerRes.stdout) {
            $nodeMeta["version"] = $nodeVerRes.stdout
        }
        $toolVersions["node"] = $nodeMeta
    }

    $compilerPath = ""
    $isSyntheticCompiler = $false
    $resourceInfoPath = ""
    $isSyntheticResourceInfo = $false
    $resolvedDotaRoot = ""
    $dotaGameDir = ""
    $dotaContentAddonsDir = ""
    $dotaGameAddonsDir = ""
    $needsCompiler = ($ProbeOnly -or $normalizedTargets.Count -gt 0)
    if ($needsCompiler) {
        if (-not [string]::IsNullOrWhiteSpace($CompilerExe)) {
            if (-not (Test-Path -LiteralPath $CompilerExe -PathType Leaf)) {
                throw "Specified -CompilerExe does not exist: $CompilerExe"
            }
            $compilerPath = [System.IO.Path]::GetFullPath($CompilerExe)
            $compilerLeaf = Split-Path -Path $compilerPath -Leaf
            if (-not $compilerLeaf.Equals("resourcecompiler.exe", [System.StringComparison]::OrdinalIgnoreCase)) {
                if (-not $AllowSyntheticCompilerForTest) {
                    throw "Non-resourcecompiler executable '$compilerLeaf' refused without -AllowSyntheticCompilerForTest."
                }
                $isSyntheticCompiler = $true
            }
        }

        if ([string]::IsNullOrWhiteSpace($DotaRoot)) {
            throw "Preflight FAILED: -DotaRoot is required whenever compilation or -ProbeOnly runs (needed for game\dota\gameinfo.gi and isolated scratch addon staging)."
        }
        if (-not (Test-Path -LiteralPath $DotaRoot -PathType Container)) {
            throw "Preflight FAILED: -DotaRoot directory does not exist: '$DotaRoot'."
        }
        $resolvedDotaRoot = [System.IO.Path]::GetFullPath($DotaRoot).TrimEnd('\', '/')
        if ($resolvedDotaRoot.Equals($resolvedRepoRoot, [System.StringComparison]::OrdinalIgnoreCase) -or
            $resolvedDotaRoot.StartsWith($resolvedRepoRoot + "\", [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Preflight FAILED: -DotaRoot '$resolvedDotaRoot' must not point inside -RepoRoot '$resolvedRepoRoot'."
        }

        if ([string]::IsNullOrWhiteSpace($compilerPath)) {
            $candidateRc = Join-Path $resolvedDotaRoot "game\bin\win64\resourcecompiler.exe"
            if (-not (Test-Path -LiteralPath $candidateRc -PathType Leaf)) {
                throw "Preflight FAILED: resourcecompiler.exe not found at '$candidateRc'."
            }
            $compilerPath = $candidateRc
        }

        # Mandatory game context preflight (gameinfo.gi + base Dota 2 resources + symlink checks)
        $dotaGameDir = Join-Path $resolvedDotaRoot "game\dota"
        $gameInfoPath = Join-Path $dotaGameDir "gameinfo.gi"
        if (-not (Test-Path -LiteralPath $gameInfoPath -PathType Leaf)) {
            throw "Preflight FAILED: gameinfo.gi not found at '$gameInfoPath'. ResourceCompiler requires -game '<DotaRoot>\game\dota' with a valid gameinfo.gi."
        }
        if ((Get-Item -LiteralPath $gameInfoPath).Length -le 0) {
            throw "Preflight FAILED: gameinfo.gi at '$gameInfoPath' is empty."
        }
        if (-not $isSyntheticCompiler) {
            $pak01Path = Join-Path $dotaGameDir "pak01_dir.vpk"
            if (-not (Test-Path -LiteralPath $pak01Path -PathType Leaf)) {
                throw "Preflight FAILED: Base Dota 2 archive pak01_dir.vpk not found at '$pak01Path'."
            }
        }
        $dotaContentAddonsDir = Join-Path $resolvedDotaRoot "content\dota_addons"
        $dotaGameAddonsDir = Join-Path $resolvedDotaRoot "game\dota_addons"
        Assert-NotReparsePoint $dotaGameDir "game\dota directory"
        Assert-NotReparsePoint $dotaContentAddonsDir "content\dota_addons directory"
        Assert-NotReparsePoint $dotaGameAddonsDir "game\dota_addons directory"

        $toolVersions["resourcecompiler"] = Get-ToolMetadata $compilerPath $isSyntheticCompiler
        if (-not [string]::IsNullOrWhiteSpace($ResourceInfoExe)) {
            if (-not (Test-Path -LiteralPath $ResourceInfoExe -PathType Leaf)) {
                throw "Specified -ResourceInfoExe does not exist: $ResourceInfoExe"
            }
            $resourceInfoPath = [System.IO.Path]::GetFullPath($ResourceInfoExe)
            $riLeaf = Split-Path -Path $resourceInfoPath -Leaf
            if (-not $riLeaf.Equals("resourceinfo.exe", [System.StringComparison]::OrdinalIgnoreCase)) {
                if (-not $AllowSyntheticCompilerForTest) {
                    throw "Non-resourceinfo executable '$riLeaf' refused without -AllowSyntheticCompilerForTest."
                }
                $isSyntheticResourceInfo = $true
            }
        } else {
            $candidateRi = Join-Path $resolvedDotaRoot "game\bin\win64\resourceinfo.exe"
            if (Test-Path -LiteralPath $candidateRi -PathType Leaf) {
                $resourceInfoPath = $candidateRi
            }
        }
        if (-not [string]::IsNullOrWhiteSpace($resourceInfoPath)) {
            $toolVersions["resourceinfo"] = Get-ToolMetadata $resourceInfoPath $isSyntheticResourceInfo
        }
        Write-Output "[INFO] Preflight PASS: gameinfo.gi='$gameInfoPath', compiler='$compilerPath', dota_root='$resolvedDotaRoot'."
    }

    $commandsExecuted = New-Object System.Collections.Generic.List[string]
    $compileExitCodes = [ordered]@{}

    # Snapshot content-hashed .vtex_c before build
    $preVtex = Get-CurrentVtexMap $resolvedRepoRoot

    # 5a. Controlled map-generator execution (hardcoded scripts only)
    if ($RunMapGen) {
        $mapGenAbsDir = ConvertTo-RepoAbsPath $resolvedRepoRoot $script:WcMapGenDir
        foreach ($scriptName in @("build.cjs", "frost.cjs", "overview.cjs")) {
            $scriptAbs = Join-Path $mapGenAbsDir $scriptName
            if (-not (Test-Path -LiteralPath $scriptAbs -PathType Leaf)) {
                throw "Map generator script missing: $scriptAbs"
            }
            $nodeArgs = @($scriptAbs, "--profile=$GeometryProfile")
            $cmdStr = "node $script:WcMapGenDir/$scriptName --profile=$GeometryProfile"
            Write-Output "[INFO] Running: $cmdStr"
            $res = Invoke-ToolProcess $nodeExePath $nodeArgs $mapGenAbsDir @("WC_ABYSS_MAT", "WC_MAP_PROFILE", "WC_LIGHTING_PRESET")
            $commandsExecuted.Add($cmdStr)
            $compileExitCodes["node:$scriptName"] = $res.exit_code
            if ($res.stdout) { Write-Output $res.stdout }
            if ($res.exit_code -ne 0) {
                throw "Map generator '$scriptName' failed with exit code $($res.exit_code): $($res.stderr)"
            }
        }
    }

    # 5b. Deterministic VMAP geometry verification (MUST pass for GeometryProfile!)
    $psExe = (Get-Command "powershell.exe").Source
    $verArgs = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", $verifierScript, "-RepoRoot", $resolvedRepoRoot, "-ExpectedProfile", $GeometryProfile)
    $verCmdStr = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/verify_vmap_geometry.ps1 -ExpectedProfile $GeometryProfile"
    Write-Output "[INFO] Running: $verCmdStr"
    $verRes = Invoke-ToolProcess $psExe $verArgs $resolvedRepoRoot
    $commandsExecuted.Add($verCmdStr)
    $compileExitCodes["verify_vmap_geometry"] = $verRes.exit_code
    if ($verRes.stdout) { Write-Output $verRes.stdout }
    if ($verRes.exit_code -ne 0) {
        throw "VMAP geometry verification failed for profile '$GeometryProfile' (exit=$($verRes.exit_code)): $($verRes.stderr)"
    }
    $vmapGeometryResult = "PASS"

    # 5c. Controlled resourcecompiler.exe execution inside an isolated ephemeral scratch addon
    # Uses the proven COLISEUM.md:49-50 / ELDER_TITAN_FLOOR_R7.md:25 CLI:
    #   -game "<DotaRoot>\game\dota" -addon <wc_build_12hex> -i "<scratchContent>\<rel>" -f [-noassetbuild]
    # Live <DotaRoot>\content\dota_addons\winter_coop and <DotaRoot>\game\dota_addons\winter_coop are NEVER touched.
    if ($needsCompiler) {
        # Stage order & compile order: materials FIRST (with -f), then winter_coliseum.vmap (with -f -noassetbuild).
        $stageContentByTarget = @{
            "map" = @(
                "materials/wc_frost/court.tga",
                "materials/wc_frost/court.vmat",
                "materials/overviews/winter_coliseum.tga",
                "materials/overviews/winter_coliseum.vmat",
                "maps/winter_coliseum.vmap"
            )
            "panorama" = @(
                "panorama/styles/custom_game/winter.css",
                "panorama/scripts/custom_game/winter.js",
                "panorama/layout/custom_game/winter.xml",
                "panorama/layout/custom_game/custom_ui_manifest.xml"
            )
        }
        $compileSpecsByTarget = @{
            "map" = @(
                @{ rel = "materials/wc_frost/court.vmat"; noassetbuild = $false },
                @{ rel = "materials/overviews/winter_coliseum.vmat"; noassetbuild = $false },
                @{ rel = "maps/winter_coliseum.vmap"; noassetbuild = $true }
            )
            "panorama" = @(
                @{ rel = "panorama/styles/custom_game/winter.css"; noassetbuild = $false },
                @{ rel = "panorama/scripts/custom_game/winter.js"; noassetbuild = $false },
                @{ rel = "panorama/layout/custom_game/winter.xml"; noassetbuild = $false },
                @{ rel = "panorama/layout/custom_game/custom_ui_manifest.xml"; noassetbuild = $false }
            )
        }

        # Verify all required inputs exist in <RepoRoot> BEFORE creating scratch dirs
        $stageList = New-Object System.Collections.Generic.List[string]
        $stageSeen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        if ($ProbeOnly) {
            $probeRel = "panorama/styles/custom_game/winter.css"
            $absProbe = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/$probeRel"
            if (-not (Test-Path -LiteralPath $absProbe -PathType Leaf)) {
                throw "Preflight FAILED: Probe input missing in repo: '$script:WcContentDir/$probeRel'."
            }
            [void]$stageSeen.Add($probeRel)
            $stageList.Add($probeRel)
        } else {
            foreach ($tgt in $normalizedTargets) {
                foreach ($relContent in $stageContentByTarget[$tgt]) {
                    $absIn = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/$relContent"
                    if (-not (Test-Path -LiteralPath $absIn -PathType Leaf)) {
                        throw "Preflight FAILED: Compile input missing for target '$tgt': '$script:WcContentDir/$relContent'."
                    }
                    if ($stageSeen.Add($relContent)) {
                        $stageList.Add($relContent)
                    }
                }
            }
        }

        $scratchAddon = "wc_build_" + ([Guid]::NewGuid().ToString("N").Substring(0, 12).ToLowerInvariant())
        if ($scratchAddon -cnotmatch '^wc_build_[0-9a-f]{12}$' -or $scratchAddon -ieq "winter_coop") {
            throw "Internal guard FAILED: invalid scratch addon name '$scratchAddon'."
        }
        $scratchContentDir = Join-Path $dotaContentAddonsDir $scratchAddon
        $scratchGameDir = Join-Path $dotaGameAddonsDir $scratchAddon
        if ((Test-Path -LiteralPath $scratchContentDir) -or (Test-Path -LiteralPath $scratchGameDir)) {
            throw "Scratch addon collision: '$scratchAddon' already exists under '$resolvedDotaRoot'."
        }

        try {
            New-Item -ItemType Directory -Path $scratchContentDir -Force | Out-Null
            New-Item -ItemType Directory -Path $scratchGameDir -Force | Out-Null

            # Stage ONLY reviewed content inputs from <RepoRoot> into scratch content dir
            foreach ($relContent in $stageList) {
                $srcAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/$relContent"
                $dstAbs = Join-Path $scratchContentDir ($relContent.Replace('/', '\'))
                Copy-FileIntoDir $srcAbs $dstAbs
            }
            # Stage read-only addoninfo.txt helper into scratch game dir (never copied back)
            $addonInfoRepoAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcGameDir/addoninfo.txt"
            if (Test-Path -LiteralPath $addonInfoRepoAbs -PathType Leaf) {
                Copy-FileIntoDir $addonInfoRepoAbs (Join-Path $scratchGameDir "addoninfo.txt")
            }

            $toolLabel = if ($isSyntheticCompiler) { (Split-Path -Path $compilerPath -Leaf) + "[SYNTHETIC]" } else { "resourcecompiler.exe" }

            if ($ProbeOnly) {
                $probeRel = "panorama/styles/custom_game/winter.css"
                $scratchInput = Join-Path $scratchContentDir ($probeRel.Replace('/', '\'))
                $rcArgs = @("-game", $dotaGameDir, "-addon", $scratchAddon, "-i", $scratchInput, "-f")
                $cmdStr = "$toolLabel $($rcArgs -join ' ')"
                Write-Output "[INFO] Probe running: $cmdStr"
                $rcRes = Invoke-ToolProcess $compilerPath $rcArgs $resolvedDotaRoot
                if ($rcRes.stdout) { Write-Output $rcRes.stdout }
                if ($rcRes.stderr) { Write-Output $rcRes.stderr }
                if ($rcRes.exit_code -ne 0) {
                    throw "Probe compilation failed for '$probeRel' (exit=$($rcRes.exit_code))."
                }
                $probeOut = Join-Path $scratchGameDir "panorama\styles\custom_game\winter.vcss_c"
                if (-not (Test-Path -LiteralPath $probeOut -PathType Leaf) -or (Get-Item -LiteralPath $probeOut).Length -le 0) {
                    throw "Probe compilation exited 0 but expected output missing or empty: '$probeOut'."
                }
                Write-Output "[PASS] Probe completed (non-destructive; scratch_addon='$scratchAddon' verified; 0 repo files modified, 0 live winter_coop files modified)."
            } else {
                foreach ($tgt in $normalizedTargets) {
                    foreach ($spec in $compileSpecsByTarget[$tgt]) {
                        $relContent = [string]$spec.rel
                        $scratchInput = Join-Path $scratchContentDir ($relContent.Replace('/', '\'))
                        $rcArgs = New-Object System.Collections.Generic.List[string]
                        $rcArgs.Add("-game")
                        $rcArgs.Add($dotaGameDir)
                        $rcArgs.Add("-addon")
                        $rcArgs.Add($scratchAddon)
                        $rcArgs.Add("-i")
                        $rcArgs.Add($scratchInput)
                        $rcArgs.Add("-f")
                        if ([bool]$spec.noassetbuild) {
                            $rcArgs.Add("-noassetbuild")
                        }

                        $label = Split-Path -Path $relContent -Leaf
                        $cmdStr = "$toolLabel $($rcArgs.ToArray() -join ' ')"
                        Write-Output "[INFO] Running: $cmdStr"
                        $rcRes = Invoke-ToolProcess $compilerPath $rcArgs.ToArray() $resolvedDotaRoot
                        $commandsExecuted.Add($cmdStr)
                        $compileExitCodes["${tgt}:${label}"] = $rcRes.exit_code
                        if ($rcRes.stdout) { Write-Output $rcRes.stdout }
                        if ($rcRes.stderr) { Write-Output $rcRes.stderr }
                        if ($rcRes.exit_code -ne 0) {
                            throw "Compilation failed for '$relContent' (exit=$($rcRes.exit_code))."
                        }
                    }
                }

                # All compile steps exited 0: collect & validate whitelisted outputs from $scratchGameDir BEFORE copying any file to <RepoRoot>
                $stagedCopyPlan = New-Object System.Collections.Generic.List[hashtable]
                $newVtexByGroup = @{
                    "wc_frost_court_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
                    "wc_frost_court_specular_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
                    "overview_winter_coliseum_vtex" = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal))
                }

                if ($targetSet.Contains("map")) {
                    foreach ($relOut in @(
                        "maps/winter_coliseum.vpk",
                        "materials/wc_frost/court.vmat_c",
                        "materials/overviews/winter_coliseum.vmat_c"
                    )) {
                        $srcOut = Join-Path $scratchGameDir ($relOut.Replace('/', '\'))
                        $repoRel = "$script:WcGameDir/$relOut"
                        $stagedCopyPlan.Add(@{ src = $srcOut; repo_rel = $repoRel })
                    }
                    $courtVmatRepoAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/materials/wc_frost/court.vmat"
                    $requireCourtSpecular = (Test-VmatHasSpecularEnabled $courtVmatRepoAbs)
                    $vtexGroups = @(
                        @{ sub = "materials/wc_frost"; regex = '^court_tga_[0-9a-f]{8}\.vtex_c$'; group = "wc_frost_court_vtex"; required = $true },
                        @{ sub = "materials/wc_frost"; regex = '^court_vmat_g_tspecular_[0-9a-f]{8}\.vtex_c$'; group = "wc_frost_court_specular_vtex"; required = $requireCourtSpecular },
                        @{ sub = "materials/overviews"; regex = '^winter_coliseum_tga_[0-9a-f]{8}\.vtex_c$'; group = "overview_winter_coliseum_vtex"; required = $true }
                    )
                    foreach ($vg in $vtexGroups) {
                        $vDir = Join-Path $scratchGameDir ($vg.sub.Replace('/', '\'))
                        $matched = @()
                        if (Test-Path -LiteralPath $vDir -PathType Container) {
                            $matched = @(Get-ChildItem -LiteralPath $vDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -cmatch $vg.regex })
                        }
                        if ($matched.Count -eq 0 -and [bool]$vg.required) {
                            throw "Compile verification FAILED: no compiled 8-hex .vtex_c produced in scratch dir for group '$($vg.group)'."
                        }
                        foreach ($mf in $matched) {
                            $repoRel = "$script:WcGameDir/$($vg.sub)/$($mf.Name)"
                            $stagedCopyPlan.Add(@{ src = $mf.FullName; repo_rel = $repoRel })
                            [void]$newVtexByGroup[$vg.group].Add($repoRel)
                        }
                    }
                }
                if ($targetSet.Contains("panorama")) {
                    foreach ($relOut in @(
                        "panorama/layout/custom_game/custom_ui_manifest.vxml_c",
                        "panorama/layout/custom_game/winter.vxml_c",
                        "panorama/scripts/custom_game/winter.vjs_c",
                        "panorama/styles/custom_game/winter.vcss_c"
                    )) {
                        $srcOut = Join-Path $scratchGameDir ($relOut.Replace('/', '\'))
                        $repoRel = "$script:WcGameDir/$relOut"
                        $stagedCopyPlan.Add(@{ src = $srcOut; repo_rel = $repoRel })
                    }
                }

                foreach ($entry in $stagedCopyPlan) {
                    $sPath = [string]$entry.src
                    $rRel = [string]$entry.repo_rel
                    if (-not (Test-AllowedDerivedArtifactPath $rRel)) {
                        throw "Copy-back guard FAILED: path '$rRel' is not a whitelisted derived artifact."
                    }
                    if (-not (Test-Path -LiteralPath $sPath -PathType Leaf)) {
                        throw "Compile verification FAILED: expected scratch output missing: '$sPath' (for '$rRel')."
                    }
                    if ((Get-Item -LiteralPath $sPath).Length -le 0) {
                        throw "Compile verification FAILED: scratch output is empty (0 bytes): '$sPath'."
                    }
                }

                # Structural RERL dependency verification: fail fast BEFORE copying any file to <RepoRoot>
                # if any compiled .vmat_c references an addon .vtex_c missing from $stagedCopyPlan.
                # If compilation succeeded but post-compile RERL verification fails, quarantine the compiled
                # outputs outside game scope (UNVERIFIED, NOT installable) so verification can safely resume
                # after fixing the validator without recompiling the map/materials from scratch.
                if ($targetSet.Contains("map")) {
                    $preRerlExitCodes = [ordered]@{}
                    foreach ($ck in $compileExitCodes.Keys) { $preRerlExitCodes[$ck] = $compileExitCodes[$ck] }
                    $preRerlCommands = @($commandsExecuted.ToArray())
                    $stagedRepoRelSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
                    foreach ($entry in $stagedCopyPlan) {
                        [void]$stagedRepoRelSet.Add([string]$entry.repo_rel)
                    }
                    $vmatPathsByRel = @{
                        "materials/wc_frost/court.vmat_c" = (Join-Path $scratchGameDir "materials\wc_frost\court.vmat_c")
                        "materials/overviews/winter_coliseum.vmat_c" = (Join-Path $scratchGameDir "materials\overviews\winter_coliseum.vmat_c")
                    }
                    try {
                        Invoke-MapRerlVerification `
                            -VmatPathsByRel $vmatPathsByRel `
                            -StagedRepoRelSet $stagedRepoRelSet `
                            -ResourceInfoPath $resourceInfoPath `
                            -IsSyntheticResourceInfo $isSyntheticResourceInfo `
                            -DotaGameDir $dotaGameDir `
                            -WorkingDir $resolvedDotaRoot `
                            -AllowSynthetic ([bool]$AllowSyntheticCompilerForTest) `
                            -CommandsExecuted $commandsExecuted `
                            -CompileExitCodes $compileExitCodes
                    } catch {
                        $rerlErrMsg = $_.Exception.Message
                        try {
                            $savedQManifest = Save-QuarantinedArtifacts `
                                -TargetQuarantineDir $resolvedQuarantineDir `
                                -StagedCopyPlan $stagedCopyPlan `
                                -ReqIdVal $ReqId `
                                -ReviewedCommitSha $reviewedCommitSha `
                                -ReviewedTreeSha $reviewedTreeSha `
                                -GeometryProfileVal $GeometryProfile `
                                -CompileTargetsList @($normalizedTargets.ToArray()) `
                                -SourceHashes $preSourceHashes `
                                -ToolVersions $toolVersions `
                                -CommandsList $preRerlCommands `
                                -CompileCodesSnapshot $preRerlExitCodes `
                                -FailureReason $rerlErrMsg
                            Write-Output "[WARN] Compiled artifacts safely quarantined (UNVERIFIED, NOT installable): $savedQManifest"
                            Write-Output "[INFO] Resume after fixing validator: powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId $ReqId -GeometryProfile $GeometryProfile -DotaRoot `"$resolvedDotaRoot`" -ResumeFromQuarantine `"$savedQManifest`""
                        } catch {
                            Write-Output "[WARN] Could not save quarantine copy: $($_.Exception.Message)"
                        }
                        throw
                    }
                }

                # Copy verified whitelisted outputs into <RepoRoot>
                foreach ($entry in $stagedCopyPlan) {
                    $dstRepoAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot ([string]$entry.repo_rel)
                    Copy-FileIntoDir ([string]$entry.src) $dstRepoAbs
                }

                # Only AFTER new .vtex_c outputs are copied into <RepoRoot>, remove superseded old .vtex_c hashes
                if ($targetSet.Contains("map")) {
                    foreach ($pv in $preVtex) {
                        $grp = [string]$pv.group
                        $oldRel = [string]$pv.rel
                        $oldAbs = [string]$pv.abs
                        if ($newVtexByGroup.ContainsKey($grp) -and $newVtexByGroup[$grp].Count -gt 0 -and (-not $newVtexByGroup[$grp].Contains($oldRel))) {
                            if (Test-Path -LiteralPath $oldAbs -PathType Leaf) {
                                Remove-Item -LiteralPath $oldAbs -Force
                            }
                        }
                    }
                }
            }
        } finally {
            Remove-ScratchDirSafely $scratchContentDir $dotaContentAddonsDir $scratchAddon
            Remove-ScratchDirSafely $scratchGameDir $dotaGameAddonsDir $scratchAddon
        }

        if ($ProbeOnly) {
            exit 0
        }
    }

    # 6. Post-build verification: sources byte-for-byte identical, ZERO non-whitelisted changes!
    $toolsDiffPost = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @("tools/", ".gitattributes")
    if ($toolsDiffPost.Count -gt 0) {
        throw "Post-build check FAILED: 'tools/' or '.gitattributes' modified during build."
    }
    $toolsDirtyPost = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
    if ($toolsDirtyPost.Count -gt 0) {
        throw "Post-build check FAILED: Uncommitted/ignored modifications in 'tools/' or '.gitattributes' after build."
    }

    foreach ($srcRel in $preSourceHashes.Keys) {
        Assert-LiveFileMatchesReviewedCommit -RepoPath $resolvedRepoRoot -ReviewedCommitSha $reviewedCommitSha -CanonRelPath $srcRel
        $postSha = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $srcRel)
        if (-not $postSha.Equals([string]$preSourceHashes[$srcRel], [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Post-build check FAILED: Reviewed source '$srcRel' changed during build (pre=$($preSourceHashes[$srcRel]), post=$postSha)."
        }
    }
    Write-Output "[INFO] Post-build source check PASS ($($preSourceHashes.Count) reviewed source file(s) unchanged)."

    # Scan actual changes relative to reviewed_commit_sha
    $changedMap = @{}
    $postDiff = Get-GitDiffNameStatusEntries -RepoPath $resolvedRepoRoot -FromSha $reviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope)
    foreach ($de in $postDiff) { $changedMap[$de.path] = $de.status }
    $postDirty = Get-GitStatusEntries -RepoPath $resolvedRepoRoot -ScopePaths @($gameScope) -IncludeIgnored
    foreach ($se in $postDirty) { $changedMap[$se.path] = $se.status }

    $diffFromReviewed = New-Object System.Collections.Generic.List[string]
    $allowedOutputsSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $deletedObsoleteSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)

    foreach ($chgPath in ($changedMap.Keys | Sort-Object)) {
        $chgStatus = $changedMap[$chgPath]
        $diffFromReviewed.Add($chgPath)
        if ($chgStatus -ceq "D") {
            $delRule = Get-DerivedArtifactRule $chgPath
            if ($null -eq $delRule -or [string]::IsNullOrWhiteSpace([string]$delRule.obsolete_group)) {
                throw "Post-build check FAILED: Non-obsolete file deleted during build: '$chgPath'."
            }
            [void]$deletedObsoleteSet.Add($chgPath)
            continue
        }
        if (-not (Test-AllowedDerivedArtifactPath $chgPath)) {
            throw "Post-build check FAILED: Non-whitelisted file created/modified during build: '$chgPath'."
        }
        [void]$allowedOutputsSet.Add($chgPath)
    }

    # Include all expected outputs for the executed build targets (so missing required artifacts fail fast!)
    $postVtex = Get-CurrentVtexMap $resolvedRepoRoot
    $requiredExactOutputs = New-Object System.Collections.Generic.List[string]
    if ($RunMapGen) {
        foreach ($mg in (Get-MapGenOutputPaths)) { $requiredExactOutputs.Add($mg) }
    }
    if ($targetSet.Contains("map")) {
        $requiredExactOutputs.Add("$script:WcGameDir/maps/winter_coliseum.vpk")
        $requiredExactOutputs.Add("$script:WcGameDir/materials/wc_frost/court.vmat_c")
        $requiredExactOutputs.Add("$script:WcGameDir/materials/overviews/winter_coliseum.vmat_c")
        $courtVmatPostAbs = ConvertTo-RepoAbsPath $resolvedRepoRoot "$script:WcContentDir/materials/wc_frost/court.vmat"
        $requireCourtSpecularPost = (Test-VmatHasSpecularEnabled $courtVmatPostAbs)
        $postVtexSpecs = @(
            @{ group = "wc_frost_court_vtex"; required = $true },
            @{ group = "wc_frost_court_specular_vtex"; required = $requireCourtSpecularPost },
            @{ group = "overview_winter_coliseum_vtex"; required = $true }
        )
        foreach ($pvs in $postVtexSpecs) {
            $grp = [string]$pvs.group
            $grpFiles = @($postVtex | Where-Object { $_.group -ceq $grp })
            if ($grpFiles.Count -eq 0 -and [bool]$pvs.required) {
                throw "Post-build check FAILED: No compiled 8-hex .vtex_c found for group '$grp'."
            }
            foreach ($gf in $grpFiles) {
                [void]$allowedOutputsSet.Add([string]$gf.rel)
            }
        }
    }
    if ($targetSet.Contains("panorama")) {
        $requiredExactOutputs.Add("$script:WcGameDir/panorama/layout/custom_game/custom_ui_manifest.vxml_c")
        $requiredExactOutputs.Add("$script:WcGameDir/panorama/layout/custom_game/winter.vxml_c")
        $requiredExactOutputs.Add("$script:WcGameDir/panorama/scripts/custom_game/winter.vjs_c")
        $requiredExactOutputs.Add("$script:WcGameDir/panorama/styles/custom_game/winter.vcss_c")
    }

    foreach ($reqOut in $requiredExactOutputs) {
        $absReqOut = ConvertTo-RepoAbsPath $resolvedRepoRoot $reqOut
        if (-not (Test-Path -LiteralPath $absReqOut -PathType Leaf)) {
            throw "Post-build check FAILED: Expected derived output missing on disk: '$reqOut'."
        }
        [void]$allowedOutputsSet.Add($reqOut)
    }

    # Verify any pre-existing obsolete .vtex_c that disappeared has a replacement
    foreach ($pv in $preVtex) {
        $absPv = [string]$pv.abs
        if (-not (Test-Path -LiteralPath $absPv -PathType Leaf)) {
            [void]$deletedObsoleteSet.Add([string]$pv.rel)
        }
    }
    foreach ($delRel in $deletedObsoleteSet) {
        $delRule = Get-DerivedArtifactRule $delRel
        $hasRepl = $false
        foreach ($ao in $allowedOutputsSet) {
            $aoRule = Get-DerivedArtifactRule $ao
            if ($null -ne $aoRule -and ([string]$aoRule.obsolete_group -ceq [string]$delRule.obsolete_group) -and ($ao -cne $delRel)) {
                $hasRepl = $true
                break
            }
        }
        if (-not $hasRepl) {
            throw "Post-build check FAILED: Obsolete .vtex_c '$delRel' was deleted without a replacement in group '$($delRule.obsolete_group)'."
        }
    }

    if ($allowedOutputsSet.Count -eq 0) {
        throw "Post-build check FAILED: Build produced zero allowed outputs."
    }

    # Ensure zero overlap between source_hashes and allowed_outputs
    $sortedAllowedOutputs = @($allowedOutputsSet | Sort-Object)
    $outputHashes = [ordered]@{}
    foreach ($ao in $sortedAllowedOutputs) {
        if ($preSourceHashes.Contains($ao)) {
            throw "Post-build check FAILED: Path '$ao' overlaps between source_hashes and allowed_outputs."
        }
        $outputHashes[$ao] = Get-FileSha256Hex (ConvertTo-RepoAbsPath $resolvedRepoRoot $ao)
    }

    # 7. Write UTF-8 no-BOM provenance manifest atomically
    $manifestDoc = [ordered]@{
        schema_version = 1
        req_id = $ReqId
        reviewed_commit_sha = $reviewedCommitSha
        reviewed_tree_sha = $reviewedTreeSha
        geometry_profile = $GeometryProfile
        source_hashes = $preSourceHashes
        commands = @($commandsExecuted.ToArray())
        tool_versions = $toolVersions
        allowed_outputs = $sortedAllowedOutputs
        output_hashes = $outputHashes
        deleted_obsolete_outputs = @($deletedObsoleteSet | Sort-Object)
        verification_results = [ordered]@{
            pre_source_check = "PASS"
            post_source_check = "PASS"
            vmap_geometry = $vmapGeometryResult
            compile_exit_codes = $compileExitCodes
        }
        diff_from_reviewed_tree = @($diffFromReviewed.ToArray())
        created_utc = (Get-Date).ToUniversalTime().ToString("o")
    }
    Write-JsonAtomicNoBom $resolvedOutManifest (($manifestDoc | ConvertTo-Json -Depth 10) + "`n")
    Remove-QuarantineDirIfInsideBuilds $resolvedQuarantineDir $resolvedOutManifest
    Write-Output "[PASS] Build provenance manifest written: $resolvedOutManifest ($($sortedAllowedOutputs.Count) output(s), $($preSourceHashes.Count) source(s))."
    exit 0
} catch {
    if (-not $preserveOutOnError) {
        Remove-StaleManifest $resolvedOutManifest
    }
    Write-Output "[FAIL] Build aborted (no valid manifest written): $($_.Exception.Message)"
    exit 1
}
