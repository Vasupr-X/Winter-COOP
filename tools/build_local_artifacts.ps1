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
    Expected arena geometry profile: enlarged_9000 (default) or current_6000.
.PARAMETER DotaRoot
    Dota 2 installation root containing game\bin\win64\resourcecompiler.exe.
.PARAMETER RunMapGen
    Runs hardcoded node map-generator/{build,frost,overview}.cjs --profile=<GeometryProfile>.
.PARAMETER CompileTargets
    Subset of @("map", "panorama") to compile via resourcecompiler.exe.
.PARAMETER CompilerExe
    Optional compiler executable override (real runs require resourcecompiler.exe;
    non-resourcecompiler executables require -AllowSyntheticCompilerForTest).
.PARAMETER OutManifest
    Output build manifest path. Defaults to handoff/builds/<ReqId>.build.json.
.PARAMETER AllowSyntheticCompilerForTest
    Unit-test-only opt-in allowing a synthetic stub compiler via -CompilerExe.
    Recorded explicitly in tool_versions.resourcecompiler.synthetic = true.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$ReqId,
    [string]$ReviewFile = "",
    [string]$RepoRoot = "",
    [ValidateSet("enlarged_9000", "current_6000")]
    [string]$GeometryProfile = "enlarged_9000",
    [string]$DotaRoot = "",
    [switch]$RunMapGen,
    [string[]]$CompileTargets = @("map", "panorama"),
    [string]$CompilerExe = "",
    [string]$OutManifest = "",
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
    if ([string]::IsNullOrWhiteSpace($t)) { continue }
    $tl = $t.Trim().ToLowerInvariant()
    if ($tl -ne "map" -and $tl -ne "panorama") {
        Write-Output "[FAIL] Invalid compile target '$t' (allowed: map, panorama)."
        exit 1
    }
    if ($targetSet.Add($tl)) {
        $normalizedTargets.Add($tl)
    }
}
if (-not $RunMapGen -and $normalizedTargets.Count -eq 0) {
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

# Only delete any stale manifest AFTER validating -CompileTargets, -ReviewFile, and -OutManifest
Remove-StaleManifest $resolvedOutManifest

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
    if ($normalizedTargets.Count -gt 0) {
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
        } else {
            if ([string]::IsNullOrWhiteSpace($DotaRoot)) {
                throw "-DotaRoot (or -CompilerExe) is required when -CompileTargets is non-empty."
            }
            $candidateRc = Join-Path ([System.IO.Path]::GetFullPath($DotaRoot)) "game\bin\win64\resourcecompiler.exe"
            if (-not (Test-Path -LiteralPath $candidateRc -PathType Leaf)) {
                throw "resourcecompiler.exe not found at '$candidateRc'."
            }
            $compilerPath = $candidateRc
        }
        $toolVersions["resourcecompiler"] = Get-ToolMetadata $compilerPath $isSyntheticCompiler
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
            $res = Invoke-ToolProcess $nodeExePath $nodeArgs $mapGenAbsDir @("WC_ABYSS_MAT", "WC_MAP_PROFILE")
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

    # 5c. Controlled resourcecompiler.exe execution
    $compileInputsByTarget = @{
        "map" = @(
            "$script:WcContentDir/maps/winter_coliseum.vmap",
            "$script:WcContentDir/materials/wc_frost/court.vmat",
            "$script:WcContentDir/materials/overviews/winter_coliseum.vmat"
        )
        "panorama" = @(
            "$script:WcContentDir/panorama/layout/custom_game/custom_ui_manifest.xml",
            "$script:WcContentDir/panorama/layout/custom_game/winter.xml",
            "$script:WcContentDir/panorama/scripts/custom_game/winter.js",
            "$script:WcContentDir/panorama/styles/custom_game/winter.css"
        )
    }

    foreach ($tgt in $normalizedTargets) {
        foreach ($relInput in $compileInputsByTarget[$tgt]) {
            $absInput = ConvertTo-RepoAbsPath $resolvedRepoRoot $relInput
            if (-not (Test-Path -LiteralPath $absInput -PathType Leaf)) {
                throw "Compile input missing for target '$tgt': '$relInput'."
            }
            $rcArgs = New-Object System.Collections.Generic.List[string]
            # Always point -game to the repo addon directory, NEVER live <DotaRoot>\game\dota_addons\winter_coop.
            # -DotaRoot is used strictly to locate <DotaRoot>\game\bin\win64\resourcecompiler.exe.
            $repoGameAddonDir = ConvertTo-RepoAbsPath $resolvedRepoRoot $script:WcGameDir
            $rcArgs.Add("-game")
            $rcArgs.Add($repoGameAddonDir)
            $rcArgs.Add("-f")
            $rcArgs.Add("-nop4")
            if ($relInput.EndsWith(".vmap", [System.StringComparison]::OrdinalIgnoreCase)) {
                $rcArgs.Add("-world")
                $rcArgs.Add("-phys")
                $rcArgs.Add("-vis")
                $rcArgs.Add("-gridnav")
            }
            $rcArgs.Add("-i")
            $rcArgs.Add($absInput)

            $label = Split-Path -Path $relInput -Leaf
            $toolLabel = if ($isSyntheticCompiler) { (Split-Path -Path $compilerPath -Leaf) + "[SYNTHETIC]" } else { "resourcecompiler.exe" }
            $cmdStr = "$toolLabel $($rcArgs.ToArray() -join ' ')"
            Write-Output "[INFO] Running: $cmdStr"
            $rcRes = Invoke-ToolProcess $compilerPath $rcArgs.ToArray() $resolvedRepoRoot
            $commandsExecuted.Add($cmdStr)
            $compileExitCodes["${tgt}:${label}"] = $rcRes.exit_code
            if ($rcRes.stdout) { Write-Output $rcRes.stdout }
            if ($rcRes.exit_code -ne 0) {
                throw "Compilation failed for '$relInput' (exit=$($rcRes.exit_code)): $($rcRes.stderr)"
            }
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
        foreach ($grp in @("wc_frost_court_vtex", "overview_winter_coliseum_vtex")) {
            $grpFiles = @($postVtex | Where-Object { $_.group -ceq $grp })
            if ($grpFiles.Count -eq 0) {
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
    Remove-StaleManifest $resolvedOutManifest
    Write-Output "[FAIL] Build aborted (no valid manifest written): $($_.Exception.Message)"
    exit 1
}
