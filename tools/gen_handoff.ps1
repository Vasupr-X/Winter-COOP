<#
.SYNOPSIS
    Generates a non-circular declarative handoff request JSON for Winter Coop.
.DESCRIPTION
    Writes handoff/requests/<req_id>.json containing ONLY strict whitelisted
    declarative fields (zero shell commands, zero self-referential commit SHA).
    Strict UTF-8 without BOM. Compatible with Windows PowerShell 5.1.
.PARAMETER ReqId
    Unique request identifier (regex: ^[a-zA-Z0-9._-]+$, no '..').
.PARAMETER Branch
    Target git branch name. Defaults to current checked-out branch (rejects detached HEAD).
.PARAMETER Slice
    Short descriptive name of the vertical slice or playtest package.
.PARAMETER IncludeContent
    Set if content\dota_addons\winter_coop must also be installed.
.PARAMETER VmapChanged
    Declarative flag noting that a map (.vmap/.vpk) changed in this package.
.PARAMETER GeometryProfile
    Optional expected arena geometry profile (inner_3840, inner_5280, enlarged_9000, or current_6000). Emitted
    as geometry_profile in request JSON when non-empty.
.PARAMETER ExpectedVpkSha256
    Optional 64-hex SHA-256 of maps\winter_coliseum.vpk. Auto-computed from repo if
    omitted unless -NoVpkHash is specified.
.PARAMETER NoVpkHash
    Leaves expected_vpk_sha256 empty instead of auto-hashing maps\winter_coliseum.vpk.
.PARAMETER PlaytestCard
    Optional short summary or relative path to the owner playtest card.
.PARAMETER L3Tasks
    Optional declarative L3 checklist tags (strictly informational, NEVER executed).
.PARAMETER RepoRoot
    Repository root path. Defaults to parent of tools/.
.PARAMETER OutFile
    Output JSON path. Defaults to <RepoRoot>\handoff\requests\<ReqId>.json.
.PARAMETER Force
    Overwrite existing request file if it already exists.
#>
param(
    [Parameter(Mandatory = $true)][string]$ReqId,
    [string]$Branch = "",
    [Parameter(Mandatory = $true)][string]$Slice,
    [switch]$IncludeContent,
    [switch]$VmapChanged,
    [ValidateSet("", "inner_3840", "inner_5280", "enlarged_9000", "current_6000")]
    [string]$GeometryProfile = "",
    [string]$ExpectedVpkSha256 = "",
    [switch]$NoVpkHash,
    [string]$PlaytestCard = "",
    [string[]]$L3Tasks = @(),
    [string]$RepoRoot = "",
    [string]$OutFile = "",
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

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

function Get-CurrentBranch([string]$RepoPath) {
    $gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        throw "git executable not found on PATH; pass -Branch explicitly."
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $gitCmd.Source
    $psi.Arguments = (@("-C", $RepoPath, "rev-parse", "--abbrev-ref", "HEAD") | ForEach-Object { Quote-ProcessArg ([string]$_) }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $out = $proc.StandardOutput.ReadToEnd().Trim()
    $err = $proc.StandardError.ReadToEnd().Trim()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($out) -or $out -eq "HEAD") {
        throw "Cannot determine non-detached branch from repo '$RepoPath': $err"
    }
    return $out
}

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

if (-not (Test-ValidRequestId $ReqId)) {
    Write-Output "[FAIL] Invalid -ReqId '$ReqId' (allowed: ^[a-zA-Z0-9._-]+$, no '..')."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($Slice)) {
    Write-Output "[FAIL] -Slice cannot be empty."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
} else {
    if (-not (Test-Path -LiteralPath $RepoRoot)) {
        Write-Output "[FAIL] Specified -RepoRoot does not exist: $RepoRoot"
        exit 1
    }
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\', '/')
}

if ([string]::IsNullOrWhiteSpace($Branch)) {
    try {
        $Branch = Get-CurrentBranch $resolvedRepoRoot
    } catch {
        Write-Output "[FAIL] $($_.Exception.Message)"
        exit 1
    }
}

if (-not (Test-ValidBranchName $Branch)) {
    Write-Output "[FAIL] Invalid -Branch '$Branch' (allowed: ^[a-zA-Z0-9._/-]+$, no '..', no leading '-')."
    exit 1
}

$finalVpkSha = ""
if (-not [string]::IsNullOrWhiteSpace($ExpectedVpkSha256)) {
    if (-not (Test-ValidSha256 $ExpectedVpkSha256)) {
        Write-Output "[FAIL] Invalid -ExpectedVpkSha256 '$ExpectedVpkSha256' (expected 64 hex chars)."
        exit 1
    }
    $finalVpkSha = $ExpectedVpkSha256.ToUpperInvariant()
} elseif (-not $NoVpkHash) {
    $vpkPath = Join-Path $resolvedRepoRoot "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop\maps\winter_coliseum.vpk"
    if (Test-Path -LiteralPath $vpkPath) {
        $finalVpkSha = (Get-FileHash -LiteralPath $vpkPath -Algorithm SHA256).Hash.ToUpperInvariant()
    }
}

$cleanTasks = @()
foreach ($t in @($L3Tasks)) {
    if ($null -eq $t) { continue }
    $trimmed = ([string]$t).Trim()
    if ($trimmed.Length -gt 0) {
        if ($trimmed -match '[\r\n]') {
            Write-Output "[FAIL] L3 task entry must be single-line declarative text."
            exit 1
        }
        $cleanTasks += $trimmed
    }
}

if ([string]::IsNullOrWhiteSpace($OutFile)) {
    $OutFile = Join-Path $resolvedRepoRoot ("handoff\requests\" + $ReqId + ".json")
}
$resolvedOut = [System.IO.Path]::GetFullPath($OutFile)

if ((Test-Path -LiteralPath $resolvedOut) -and -not $Force) {
    Write-Output "[FAIL] Request file already exists: $resolvedOut (pass -Force to overwrite)."
    exit 1
}

# Strict whitelisted declarative schema — intentionally NO commit_sha field (zero circularity!)
$reqObj = [ordered]@{
    schema_version = 1
    req_id = $ReqId
    branch = $Branch
    slice = $Slice.Trim()
    include_content = [bool]$IncludeContent
    vmap_changed = [bool]$VmapChanged
    expected_vpk_sha256 = $finalVpkSha
    playtest_card = $PlaytestCard.Trim()
    l3_tasks = @($cleanTasks)
    created_utc = (Get-Date).ToUniversalTime().ToString("o")
}
if (-not [string]::IsNullOrWhiteSpace($GeometryProfile)) {
    $reqObj["geometry_profile"] = $GeometryProfile.Trim()
}

Write-Utf8NoBom $resolvedOut (($reqObj | ConvertTo-Json -Depth 6) + "`n")
Write-Output "[PASS] Generated handoff request (UTF-8 no BOM, non-circular): $resolvedOut"
Write-Output "[INFO] req_id=$ReqId, branch=$Branch, slice=$($reqObj.slice), include_content=$($reqObj.include_content), vmap_changed=$($reqObj.vmap_changed)"
if (-not [string]::IsNullOrWhiteSpace($GeometryProfile)) {
    Write-Output "[INFO] geometry_profile=$($GeometryProfile.Trim())"
}
if ($finalVpkSha) {
    Write-Output "[INFO] expected_vpk_sha256=$finalVpkSha"
}
exit 0
