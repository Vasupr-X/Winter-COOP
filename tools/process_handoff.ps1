<#
.SYNOPSIS
    Strict declarative handoff processor for Winter Coop.
.DESCRIPTION
    Processes handoff/requests/<req_id>.json together with its immutable review
    handoff/reviews/<req_id>.json.

    SECURITY GUARANTEE:
      NEVER executes shell commands, script blocks, or arbitrary paths read from JSON.
      Enforces a strict whitelisted schema, rejects unknown keys, validates branch/clean/
      origin-sync, proves immutability via:
        git diff <reviewed_commit_sha>..HEAD -- files-mentioned-by-the-user-dota/
      re-runs hardcoded tools/run_validators.ps1 (EXIT 0 required), and invokes
      hardcoded tools/install_local.ps1 with explicit named parameters.

    Writes UTF-8 no-BOM handoff/results/<req_id>.result.json after execution.
    Compatible with Windows PowerShell 5.1. Never launches Dota 2.
.PARAMETER RequestFile
    Path to handoff/requests/<req_id>.json.
.PARAMETER ReqId
    Alternative to -RequestFile: resolves <RepoRoot>\handoff\requests\<ReqId>.json.
.PARAMETER ReviewFile
    Optional override for review JSON path. Defaults to <RepoRoot>\handoff\reviews\<req_id>.json.
.PARAMETER BuildManifest
    Optional path to handoff/builds/<req_id>.build.json proving unmodified reviewed
    sources and whitelisted derived-artifact provenance for Guard 2.
.PARAMETER DotaRoot
    Passed to tools/install_local.ps1.
.PARAMETER BackupDir
    Alias: -BackupRoot. Passed to tools/install_local.ps1.
.PARAMETER RepoRoot
    Repository root path. Defaults to parent of tools/.
.PARAMETER ResultFile
    Output result JSON path. Defaults to <RepoRoot>\handoff\results\<req_id>.result.json.
.PARAMETER WhatIf
    Dry-run mode. Runs checks and forwards -WhatIf to install_local.ps1; does not write result JSON.
.PARAMETER SkipOriginCheck
    Skips origin/<branch> ancestry check (offline unit tests only).
.PARAMETER IgnoreDotaProcess
    Skips running dota2 process check (unit tests only).
.PARAMETER ForceReinstall
    Bypasses applied_ledger.json idempotency skip.
.PARAMETER AllowSyntheticManifestForTest
    Unit-test-only opt-in allowing build manifests whose tool_versions entries have
    synthetic = true. Rejected by default in production runs.
#>
param(
    [string]$RequestFile = "",
    [string]$ReqId = "",
    [string]$ReviewFile = "",
    [string]$BuildManifest = "",
    [string]$DotaRoot = "",
    [Alias("BackupRoot")][string]$BackupDir = "",
    [string]$RepoRoot = "",
    [string]$ResultFile = "",
    [switch]$WhatIf,
    [switch]$SkipOriginCheck,
    [switch]$IgnoreDotaProcess,
    [switch]$ForceReinstall,
    [switch]$AllowSyntheticManifestForTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "local_build_contract.ps1")

$AllowedRequestKeys = @(
    "schema_version",
    "req_id",
    "branch",
    "slice",
    "include_content",
    "vmap_changed",
    "geometry_profile",
    "expected_vpk_sha256",
    "playtest_card",
    "l3_tasks",
    "created_utc"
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
$AllowedReviewFamilies = @(
    "CROSS_FAMILY_CLAUDE",
    "SAME_FAMILY_FALLBACK"
)
$GameScopePath = "files-mentioned-by-the-user-dota/"

function Test-HasProperty($Obj, [string]$Name) {
    if ($null -eq $Obj) { return $false }
    return ($null -ne $Obj.PSObject.Properties[$Name])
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
    return ($Val -cmatch '^[0-9a-fA-F]{64}$')
}

function Test-ValidCommitSha([string]$Val) {
    return ($Val -cmatch '^[0-9a-fA-F]{40}$')
}

function Quote-ProcessArg([string]$Arg) {
    if ($null -eq $Arg) { return '""' }
    if ($Arg.Length -gt 0 -and $Arg -notmatch '[\s"]') { return $Arg }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $bs = 0
    for ($i = 0; $i -lt $Arg.Length; $i++) {
        $ch = $Arg[$i]
        if ($ch -eq '\') {
            $bs++
        } elseif ($ch -eq '"') {
            [void]$sb.Append('\', ($bs * 2) + 1)
            [void]$sb.Append('"')
            $bs = 0
        } else {
            if ($bs -gt 0) { [void]$sb.Append('\', $bs); $bs = 0 }
            [void]$sb.Append($ch)
        }
    }
    if ($bs -gt 0) { [void]$sb.Append('\', $bs * 2) }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Invoke-GitCapture([string]$RepoPath, [string[]]$GitArgs) {
    $gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        return [ordered]@{ ok = $false; exit_code = -1; output = ""; stderr = "git not found" }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $gitCmd.Source
    $allArgs = @("-C", $RepoPath) + $GitArgs
    $psi.Arguments = ($allArgs | ForEach-Object { Quote-ProcessArg ([string]$_) }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    $proc.WaitForExit()
    return [ordered]@{
        ok = ($proc.ExitCode -eq 0)
        exit_code = $proc.ExitCode
        output = $stdoutTask.GetAwaiter().GetResult().Trim()
        stderr = $stderrTask.GetAwaiter().GetResult().Trim()
    }
}

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

function Write-ResultJson(
    [string]$PathOut,
    [string]$ResReqId,
    [string]$ResBranch,
    [string]$InstalledSha,
    [string]$ReviewedSha,
    [int]$ValidatorsExit,
    [string]$InstallStatus,
    [string]$BackupPath,
    [string]$ReviewFamily,
    [bool]$VmapChanged,
    [string[]]$L3Tasks,
    [bool]$DryRun
) {
    if ($DryRun -or [string]::IsNullOrWhiteSpace($PathOut)) { return }
    $doc = [ordered]@{
        schema_version = 1
        req_id = $ResReqId
        branch = $ResBranch
        installed_commit_sha = $InstalledSha
        reviewed_commit_sha = $ReviewedSha
        validators_exit = $ValidatorsExit
        install_status = $InstallStatus
        backup_dir = $BackupPath
        review_family = $ReviewFamily
        vmap_changed = $VmapChanged
        l3_tasks_pending = @($L3Tasks)
        timestamp_utc = (Get-Date).ToUniversalTime().ToString("o")
    }
    Write-Utf8NoBom $PathOut (($doc | ConvertTo-Json -Depth 6) + "`n")
    Write-Output "[INFO] Result written: $PathOut"
}

# 1. Resolve RepoRoot & RequestFile (script checkout must match RepoRoot so checked tools/ == executed tools/)
$scriptRepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $resolvedRepoRoot = $scriptRepoRoot
} else {
    if (-not (Test-Path -LiteralPath $RepoRoot)) {
        Write-Output "[FAIL] Specified -RepoRoot does not exist: $RepoRoot"
        exit 1
    }
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\', '/')
    if (-not $resolvedRepoRoot.Equals($scriptRepoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        Write-Output "[FAIL] SECURITY VIOLATION: -RepoRoot '$resolvedRepoRoot' does not match script checkout '$scriptRepoRoot'. Run tools/process_handoff.ps1 from the target checkout itself."
        exit 1
    }
}

$hasReqFile = -not [string]::IsNullOrWhiteSpace($RequestFile)
$hasReqId = -not [string]::IsNullOrWhiteSpace($ReqId)
if ($hasReqFile -eq $hasReqId) {
    Write-Output "[FAIL] Specify exactly one of -RequestFile or -ReqId."
    exit 1
}

if ($hasReqId) {
    if (-not (Test-ValidRequestId $ReqId)) {
        Write-Output "[FAIL] Invalid -ReqId '$ReqId'."
        exit 1
    }
    $resolvedRequestFile = [System.IO.Path]::GetFullPath((Join-Path $resolvedRepoRoot ("handoff\requests\" + $ReqId + ".json")))
} else {
    $resolvedRequestFile = [System.IO.Path]::GetFullPath($RequestFile)
}

if (-not (Test-Path -LiteralPath $resolvedRequestFile)) {
    Write-Output "[FAIL] Request file not found: $resolvedRequestFile"
    exit 1
}

# 2. Strict whitelisted parsing of request JSON (ZERO arbitrary command execution)
$req = Get-Content -LiteralPath $resolvedRequestFile -Raw -Encoding UTF8 | ConvertFrom-Json
if ($null -eq $req) {
    Write-Output "[FAIL] Empty or unreadable request JSON: $resolvedRequestFile"
    exit 1
}

foreach ($prop in $req.PSObject.Properties) {
    if ($AllowedRequestKeys -notcontains $prop.Name) {
        Write-Output "[FAIL] SECURITY VIOLATION: Disallowed/unknown key '$($prop.Name)' in request JSON."
        exit 1
    }
}

if (-not (Test-HasProperty $req "schema_version") -or -not (Test-ContractIsInteger $req.schema_version) -or ([int64]$req.schema_version -ne 1L)) {
    Write-Output "[FAIL] Request schema_version must be integer 1."
    exit 1
}

$reqIdVal = if (Test-HasProperty $req "req_id") { [string]$req.req_id } else { "" }
if (-not (Test-ValidRequestId $reqIdVal)) {
    Write-Output "[FAIL] Request req_id '$reqIdVal' failed validation (regex: ^[a-zA-Z0-9._-]+$)."
    exit 1
}

$branchVal = if (Test-HasProperty $req "branch") { [string]$req.branch } else { "" }
if (-not (Test-ValidBranchName $branchVal)) {
    Write-Output "[FAIL] Request branch '$branchVal' failed validation."
    exit 1
}

if (-not (Test-HasProperty $req "include_content") -or -not ($req.include_content -is [bool])) {
    Write-Output "[FAIL] Request include_content must be a boolean."
    exit 1
}
$includeContentBool = [bool]$req.include_content

$vmapChangedBool = $false
if (Test-HasProperty $req "vmap_changed") {
    if (-not ($req.vmap_changed -is [bool])) {
        Write-Output "[FAIL] Request vmap_changed must be a boolean."
        exit 1
    }
    $vmapChangedBool = [bool]$req.vmap_changed
}

$reqGeometryProfile = ""
if ((Test-HasProperty $req "geometry_profile") -and $null -ne $req.geometry_profile) {
    if (-not ($req.geometry_profile -is [string])) {
        Write-Output "[FAIL] Request geometry_profile must be a string."
        exit 1
    }
    $reqGeometryProfile = ([string]$req.geometry_profile).Trim()
    if (-not [string]::IsNullOrWhiteSpace($reqGeometryProfile) -and ($script:WcAllowedGeometryProfiles -notcontains $reqGeometryProfile)) {
        Write-Output "[FAIL] Request geometry_profile '$reqGeometryProfile' is invalid (allowed: $($script:WcAllowedGeometryProfiles -join ', '))."
        exit 1
    }
}

$expectedProfile = if (-not [string]::IsNullOrWhiteSpace($reqGeometryProfile)) {
    $reqGeometryProfile
} elseif ($vmapChangedBool) {
    "enlarged_9000"
} else {
    ""
}

$expectedVpkSha = ""
if ((Test-HasProperty $req "expected_vpk_sha256") -and $null -ne $req.expected_vpk_sha256) {
    $expectedVpkSha = [string]$req.expected_vpk_sha256
    if (-not [string]::IsNullOrWhiteSpace($expectedVpkSha) -and -not (Test-ValidSha256 $expectedVpkSha)) {
        Write-Output "[FAIL] Request expected_vpk_sha256 '$expectedVpkSha' must be empty or 64 hex chars."
        exit 1
    }
    $expectedVpkSha = $expectedVpkSha.ToUpperInvariant()
}

$l3TaskList = @()
if ((Test-HasProperty $req "l3_tasks") -and $null -ne $req.l3_tasks) {
    foreach ($t in @($req.l3_tasks)) {
        if ($null -eq $t) { continue }
        if (-not ($t -is [string])) {
            Write-Output "[FAIL] Request l3_tasks entries must be declarative strings."
            exit 1
        }
        $l3TaskList += [string]$t
    }
}

$sliceVal = if (Test-HasProperty $req "slice") { [string]$req.slice } else { "" }

if ([string]::IsNullOrWhiteSpace($ReviewFile)) {
    $resolvedReviewFile = [System.IO.Path]::GetFullPath((Join-Path $resolvedRepoRoot ("handoff\reviews\" + $reqIdVal + ".json")))
} else {
    $resolvedReviewFile = [System.IO.Path]::GetFullPath($ReviewFile)
}

if ([string]::IsNullOrWhiteSpace($ResultFile)) {
    $resolvedResultFile = [System.IO.Path]::GetFullPath((Join-Path $resolvedRepoRoot ("handoff\results\" + $reqIdVal + ".result.json")))
} else {
    $resolvedResultFile = [System.IO.Path]::GetFullPath($ResultFile)
}

$resolvedBuildManifest = ""
if (-not [string]::IsNullOrWhiteSpace($BuildManifest)) {
    $resolvedBuildManifest = [System.IO.Path]::GetFullPath($BuildManifest)
}

Write-Output "=== Winter Coop Declarative Handoff Processor ==="
Write-Output "[INFO] req_id          : $reqIdVal"
Write-Output "[INFO] branch          : $branchVal"
Write-Output "[INFO] slice           : $sliceVal"
Write-Output "[INFO] include_content : $includeContentBool"
Write-Output "[INFO] vmap_changed    : $vmapChangedBool"
if ($expectedProfile) {
    Write-Output "[INFO] expected_profile: $expectedProfile"
}
Write-Output "[INFO] RequestFile     : $resolvedRequestFile"
Write-Output "[INFO] ReviewFile      : $resolvedReviewFile"
if ($resolvedBuildManifest) {
    Write-Output "[INFO] BuildManifest   : $resolvedBuildManifest"
}
if ($AllowSyntheticManifestForTest) {
    Write-Output "[WARN] -AllowSyntheticManifestForTest enabled (unit-test-only override)."
}
if ($l3TaskList.Count -gt 0) {
    Write-Output "[INFO] Declarative l3_tasks (NOT executed): $($l3TaskList -join ', ')"
}

# 3. Strict validation of review JSON & immutability proof
if (-not (Test-Path -LiteralPath $resolvedReviewFile)) {
    Write-Output "[FAIL] Review file not found: $resolvedReviewFile"
    exit 1
}
$review = Get-Content -LiteralPath $resolvedReviewFile -Raw -Encoding UTF8 | ConvertFrom-Json
if ($null -eq $review) {
    Write-Output "[FAIL] Empty or unreadable review JSON: $resolvedReviewFile"
    exit 1
}
foreach ($prop in $review.PSObject.Properties) {
    if ($AllowedReviewKeys -notcontains $prop.Name) {
        Write-Output "[FAIL] SECURITY VIOLATION: Disallowed/unknown key '$($prop.Name)' in review JSON."
        exit 1
    }
}
if (-not (Test-HasProperty $review "schema_version") -or -not (Test-ContractIsInteger $review.schema_version) -or ([int64]$review.schema_version -ne 1L)) {
    Write-Output "[FAIL] Review schema_version must be integer 1."
    exit 1
}
$revReqId = if (Test-HasProperty $review "req_id") { [string]$review.req_id } else { "" }
if ($revReqId -cne $reqIdVal) {
    Write-Output "[FAIL] Review req_id '$revReqId' does not match request req_id '$reqIdVal'."
    exit 1
}
$verdict = if (Test-HasProperty $review "verdict") { [string]$review.verdict } else { "" }
if ($verdict -cne "APPROVE_FOR_PLAYTEST") {
    Write-Output "[FAIL] Review verdict is '$verdict' (must be 'APPROVE_FOR_PLAYTEST')."
    exit 1
}
$reviewFamily = if (Test-HasProperty $review "review_family") { [string]$review.review_family } else { "" }
if ($AllowedReviewFamilies -notcontains $reviewFamily) {
    Write-Output "[FAIL] Invalid review_family '$reviewFamily'."
    exit 1
}
$reviewedCommitSha = if (Test-HasProperty $review "reviewed_commit_sha") { [string]$review.reviewed_commit_sha } else { "" }
$reviewedTreeSha = if (Test-HasProperty $review "reviewed_tree_sha") { [string]$review.reviewed_tree_sha } else { "" }
if (-not (Test-ValidCommitSha $reviewedCommitSha) -or -not (Test-ValidCommitSha $reviewedTreeSha)) {
    Write-Output "[FAIL] Review commit/tree SHA format invalid."
    exit 1
}

$headRes = Invoke-GitCapture $resolvedRepoRoot @("rev-parse", "HEAD")
if (-not $headRes.ok -or -not (Test-ValidCommitSha $headRes.output)) {
    Write-Output "[FAIL] Could not read HEAD commit SHA."
    exit 1
}
$installedCommitSha = $headRes.output.ToLowerInvariant()

$curBranchRes = Invoke-GitCapture $resolvedRepoRoot @("rev-parse", "--abbrev-ref", "HEAD")
if (-not $curBranchRes.ok -or $curBranchRes.output -eq "HEAD" -or $curBranchRes.output -cne $branchVal) {
    Write-Output "[FAIL] Guard 1 FAILED: HEAD branch '$($curBranchRes.output)' does not match request branch '$branchVal'."
    exit 1
}

if (-not $SkipOriginCheck) {
    $remoteRef = "refs/remotes/origin/$branchVal"
    $refRes = Invoke-GitCapture $resolvedRepoRoot @("rev-parse", "--verify", $remoteRef)
    if (-not $refRes.ok) {
        Write-Output "[FAIL] Guard 1 FAILED: Remote ref '$remoteRef' not found locally. Run 'git fetch origin'."
        exit 1
    }
    $syncRes = Invoke-GitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", "HEAD", $remoteRef)
    if (-not $syncRes.ok) {
        Write-Output "[FAIL] Guard 1 FAILED: HEAD is not synced with '$remoteRef'."
        exit 1
    }
} else {
    Write-Output "[WARN] Skipping origin sync check (-SkipOriginCheck)."
}

$treeCheck = Invoke-GitCapture $resolvedRepoRoot @("rev-parse", "${reviewedCommitSha}^{tree}")
if (-not $treeCheck.ok -or -not $treeCheck.output.Equals($reviewedTreeSha, [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Output "[FAIL] Guard 2 FAILED: reviewed_tree_sha mismatch for $reviewedCommitSha."
    exit 1
}

$ancCheck = Invoke-GitCapture $resolvedRepoRoot @("merge-base", "--is-ancestor", $reviewedCommitSha, "HEAD")
if (-not $ancCheck.ok) {
    Write-Output "[FAIL] Guard 2 FAILED: reviewed_commit_sha '$reviewedCommitSha' is not an ancestor of HEAD."
    exit 1
}

# Immutability proof: Case A strict empty diff; Case B hardened derived-artifact provenance manifest.
$guard2Res = $null
try {
    $guard2Res = Assert-Guard2WithProvenance `
        -RepoPath $resolvedRepoRoot `
        -ReviewedCommitSha ($reviewedCommitSha.ToLowerInvariant()) `
        -ReviewedTreeSha ($reviewedTreeSha.ToLowerInvariant()) `
        -ExpectedReqId $reqIdVal `
        -BuildManifestPath $resolvedBuildManifest `
        -ExpectedProfile $expectedProfile `
        -AllowSyntheticManifestForTest:$AllowSyntheticManifestForTest
} catch {
    Write-Output "[FAIL] $($_.Exception.Message)"
    exit 1
}

$vpkRelCanon = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/maps/winter_coliseum.vpk"
if ([string]::IsNullOrWhiteSpace($expectedVpkSha) -and $null -ne $guard2Res.manifest -and $guard2Res.manifest.output_hashes.ContainsKey($vpkRelCanon)) {
    $expectedVpkSha = ([string]$guard2Res.manifest.output_hashes[$vpkRelCanon]).ToUpperInvariant()
    Write-Output "[INFO] Derived ExpectedVpkSha256 from verified build manifest: $expectedVpkSha"
}

# Guard 1 clean-tree check: with -BuildManifest, allow ONLY handoff/results/, handoff/builds/*.build.json,
# and the exact manifest-verified derived outputs/obsolete deletions (every other dirty file is still rejected!).
if ([string]::IsNullOrWhiteSpace($resolvedBuildManifest)) {
    $statusRes = Invoke-GitCapture $resolvedRepoRoot @("status", "--porcelain", "--", ".", ":!handoff/results/")
    if (-not $statusRes.ok -or -not [string]::IsNullOrWhiteSpace($statusRes.output)) {
        Write-Output "[FAIL] Guard 1 FAILED: Working tree is dirty (excluding handoff/results/). Commit or clean before processing handoff."
        exit 1
    }
    Write-Output "[INFO] Immutability verified: git diff ${reviewedCommitSha}..HEAD -- $GameScopePath tools/ is EMPTY and no ignored files exist in game scope."
} else {
    try {
        Assert-CleanTreeWithProvenance -RepoPath $resolvedRepoRoot -AllowedDirtyPaths $guard2Res.allowed_dirty_paths
    } catch {
        Write-Output "[FAIL] $($_.Exception.Message)"
        exit 1
    }
    Write-Output "[INFO] Guard 2 provenance verified: profile=$($guard2Res.geometry_profile), sources=$($guard2Res.manifest.source_hashes.Count), allowed_outputs=$($guard2Res.manifest.allowed_outputs.Count)."
}

if ($reviewFamily -eq "SAME_FAMILY_FALLBACK") {
    Write-Output "[WARN] =================================================================="
    Write-Output "[WARN] Review used SAME_FAMILY_FALLBACK — Claude cross-family unavailable."
    Write-Output "[WARN] =================================================================="
}

# 4. Independently run hardcoded tools/run_validators.ps1 (EXIT 0 required!)
$validatorsScript = Join-Path $PSScriptRoot "run_validators.ps1"
if (-not (Test-Path -LiteralPath $validatorsScript)) {
    Write-Output "[FAIL] Hardcoded validator runner missing: $validatorsScript"
    exit 1
}

Write-Output "[INFO] Running tools/run_validators.ps1 against $resolvedRepoRoot ..."
$global:LASTEXITCODE = 1
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& $validatorsScript -RepoRoot $resolvedRepoRoot 2>&1 | ForEach-Object { Write-Output ([string]$_) }
$validatorsExit = $LASTEXITCODE
$ErrorActionPreference = $prevEap

if ($null -eq $validatorsExit) { $validatorsExit = 1 }
if ($validatorsExit -ne 0) {
    Write-Output "[FAIL] Validators failed with exit code $validatorsExit. Aborting install."
    Write-ResultJson -PathOut $resolvedResultFile -ResReqId $reqIdVal -ResBranch $branchVal `
        -InstalledSha $installedCommitSha -ReviewedSha ($reviewedCommitSha.ToLowerInvariant()) `
        -ValidatorsExit ([int]$validatorsExit) -InstallStatus "FAILED_VALIDATORS" -BackupPath "" `
        -ReviewFamily $reviewFamily -VmapChanged $vmapChangedBool -L3Tasks $l3TaskList -DryRun ([bool]$WhatIf)
    exit 1
}

# 5. Invoke hardcoded tools/install_local.ps1 with explicit named parameters
$installScript = Join-Path $PSScriptRoot "install_local.ps1"
if (-not (Test-Path -LiteralPath $installScript)) {
    Write-Output "[FAIL] Hardcoded installer missing: $installScript"
    exit 1
}

$installParams = @{
    RepoRoot = $resolvedRepoRoot
    ExpectedBranch = $branchVal
    RequireClean = $true
    RequireOriginSync = (-not [bool]$SkipOriginCheck)
    ReviewFile = $resolvedReviewFile
    RequireVerified = $true
    RequestId = $reqIdVal
}
if (-not [string]::IsNullOrWhiteSpace($resolvedBuildManifest)) { $installParams["BuildManifest"] = $resolvedBuildManifest }
if (-not [string]::IsNullOrWhiteSpace($expectedProfile)) { $installParams["ExpectedProfile"] = $expectedProfile }
if ($AllowSyntheticManifestForTest) { $installParams["AllowSyntheticManifestForTest"] = $true }
if (-not [string]::IsNullOrWhiteSpace($DotaRoot)) { $installParams["DotaRoot"] = $DotaRoot }
if (-not [string]::IsNullOrWhiteSpace($BackupDir)) { $installParams["BackupDir"] = $BackupDir }
if ($includeContentBool) { $installParams["IncludeContent"] = $true }
if (-not [string]::IsNullOrWhiteSpace($expectedVpkSha)) { $installParams["ExpectedVpkSha256"] = $expectedVpkSha }
if ($SkipOriginCheck) { $installParams["SkipOriginCheck"] = $true }
if ($IgnoreDotaProcess) { $installParams["IgnoreDotaProcess"] = $true }
if ($ForceReinstall) { $installParams["ForceReinstall"] = $true }
if ($WhatIf) { $installParams["WhatIf"] = $true }

Write-Output "[INFO] Invoking tools/install_local.ps1 ..."
$installLines = New-Object System.Collections.Generic.List[string]
$global:LASTEXITCODE = 1
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& $installScript @installParams 2>&1 | ForEach-Object {
    $line = [string]$_
    $installLines.Add($line)
    Write-Output $line
}
$installExit = $LASTEXITCODE
$ErrorActionPreference = $prevEap
if ($null -eq $installExit) { $installExit = 1 }

$parsedStatus = ""
$parsedBackupDir = ""
foreach ($l in $installLines) {
    if ($l -cmatch '^\[STATUS\]\s+(COMMITTED|SKIPPED_ALREADY_APPLIED|FAILED_ROLLED_BACK|ROLLBACK_INCOMPLETE|FAILED_PRECONDITION|WHATIF|ROLLED_BACK)$') {
        $parsedStatus = $Matches[1]
    } elseif ($l -cmatch '^\[BACKUP_DIR\]\s+(.+)$') {
        $parsedBackupDir = $Matches[1].Trim()
    }
}

if ($WhatIf) {
    if ($installExit -eq 0) {
        Write-Output "[WHATIF] Handoff dry-run passed. Result JSON was not written."
        exit 0
    }
    Write-Output "[FAIL] Handoff dry-run failed (exit=$installExit)."
    exit 1
}

if ($installExit -eq 0 -and ($parsedStatus -eq "COMMITTED" -or $parsedStatus -eq "SKIPPED_ALREADY_APPLIED")) {
    Write-ResultJson -PathOut $resolvedResultFile -ResReqId $reqIdVal -ResBranch $branchVal `
        -InstalledSha $installedCommitSha -ReviewedSha ($reviewedCommitSha.ToLowerInvariant()) `
        -ValidatorsExit 0 -InstallStatus $parsedStatus -BackupPath $parsedBackupDir `
        -ReviewFamily $reviewFamily -VmapChanged $vmapChangedBool -L3Tasks $l3TaskList -DryRun $false
    Write-Output "[PASS] Handoff '$reqIdVal' finished with status $parsedStatus."
    exit 0
}

$finalFailStatus = if ($parsedStatus -in @("FAILED_ROLLED_BACK", "ROLLBACK_INCOMPLETE", "FAILED_PRECONDITION", "ROLLED_BACK")) {
    $parsedStatus
} else {
    "FAILED_UNKNOWN"
}
Write-ResultJson -PathOut $resolvedResultFile -ResReqId $reqIdVal -ResBranch $branchVal `
    -InstalledSha $installedCommitSha -ReviewedSha ($reviewedCommitSha.ToLowerInvariant()) `
    -ValidatorsExit 0 -InstallStatus $finalFailStatus -BackupPath $parsedBackupDir `
    -ReviewFamily $reviewFamily -VmapChanged $vmapChangedBool -L3Tasks $l3TaskList -DryRun $false
Write-Output "[FAIL] Handoff '$reqIdVal' failed (installExit=$installExit, status=$finalFailStatus)."
exit 1
