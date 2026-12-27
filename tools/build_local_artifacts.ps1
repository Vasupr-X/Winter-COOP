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
    if (Test-Path -LiteralPath $PathToCheck) {
        $item = Get-Item -LiteralPath $PathToCheck -Force
        if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw "Preflight FAILED: $Label '$PathToCheck' must not be a symlink/junction (reparse point)."
        }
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

# 1. Validate inputs strictly
if ($ReqId -cnotmatch '^[a-zA-Z0-9._-]+$' -or $ReqId.Contains("..")) {
    Write-Output "[FAIL] Invalid -ReqId '$ReqId'."
    exit 1
}

$isReuseMode = -not [string]::IsNullOrWhiteSpace($ReuseManifest)
if ($ProbeOnly -and $RunMapGen) {
    Write-Output "[FAIL] -ProbeOnly cannot be combined with -RunMapGen (probe must be strictly non-destructive)."
    exit 1
}
if ($isReuseMode -and ($RunMapGen -or $ProbeOnly)) {
    Write-Output "[FAIL] -ReuseManifest cannot be combined with -RunMapGen or -ProbeOnly."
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
if (-not $ProbeOnly -and -not $RunMapGen -and $normalizedTargets.Count -eq 0) {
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
                if ($targetSet.Contains("map")) {
                    if (-not [string]::IsNullOrWhiteSpace($resourceInfoPath)) {
                        $stagedRepoRelSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
                        foreach ($entry in $stagedCopyPlan) {
                            [void]$stagedRepoRelSet.Add([string]$entry.repo_rel)
                        }
                        $riLabel = if ($isSyntheticResourceInfo) { (Split-Path -Path $resourceInfoPath -Leaf) + "[SYNTHETIC]" } else { "resourceinfo.exe" }
                        foreach ($vmatRel in @(
                            "materials/wc_frost/court.vmat_c",
                            "materials/overviews/winter_coliseum.vmat_c"
                        )) {
                            $vmatAbs = Join-Path $scratchGameDir ($vmatRel.Replace('/', '\'))
                            $vmatLeaf = Split-Path -Path $vmatRel -Leaf
                            $riArgs = @("-game", $dotaGameDir, "-i", $vmatAbs, "-all")
                            $riCmdStr = "$riLabel $($riArgs -join ' ')"
                            Write-Output "[INFO] Running RERL check: $riCmdStr"
                            $riRes = Invoke-ToolProcess $resourceInfoPath $riArgs $resolvedDotaRoot
                            $commandsExecuted.Add($riCmdStr)
                            $compileExitCodes["rerl:$vmatLeaf"] = $riRes.exit_code
                            if ($riRes.exit_code -ne 0) {
                                throw "RERL dependency check FAILED: resourceinfo exited $($riRes.exit_code) for '$vmatRel': $($riRes.stderr)"
                            }
                            $rerlDeps = Get-ResourceInfoRerlVtexDeps $riRes.stdout $vmatRel
                            if ($rerlDeps.Count -eq 0) {
                                throw "RERL dependency check FAILED: zero addon .vtex dependencies found in RERL block for '$vmatRel' (possible unexpected resourceinfo format)."
                            }
                            foreach ($depRel in $rerlDeps) {
                                $expectedRepoRel = "$script:WcGameDir/$depRel"
                                if (-not $stagedRepoRelSet.Contains($expectedRepoRel)) {
                                    throw "RERL dependency check FAILED: compiled '$vmatRel' references '$depRel', which is missing from staged copy plan ('$expectedRepoRel')."
                                }
                            }
                            Write-Output "[INFO] RERL check PASS for '$vmatRel': $($rerlDeps -join ', ')"
                        }
                    } elseif (-not $AllowSyntheticCompilerForTest) {
                        throw "RERL dependency check FAILED: resourceinfo.exe not found under '$resolvedDotaRoot\game\bin\win64' (pass -ResourceInfoExe or repair Dota 2 Workshop Tools; real map builds fail closed without RERL verification)."
                    } else {
                        Write-Output "[WARN] [TEST-ONLY] resourceinfo.exe not provided under -AllowSyntheticCompilerForTest; skipping RERL check."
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
    Write-Output "[PASS] Build provenance manifest written: $resolvedOutManifest ($($sortedAllowedOutputs.Count) output(s), $($preSourceHashes.Count) source(s))."
    exit 0
} catch {
    if (-not $preserveOutOnError) {
        Remove-StaleManifest $resolvedOutManifest
    }
    Write-Output "[FAIL] Build aborted (no valid manifest written): $($_.Exception.Message)"
    exit 1
}
