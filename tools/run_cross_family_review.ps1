<#
.SYNOPSIS
    Cross-family independent Red-Team review wrapper using headless agy (Claude Opus 5.5).
.DESCRIPTION
    Builds a raw unparaphrased evidence pack in %TEMP%\wc_review_<reqId>\ containing:
      - git diff <BaseRef>..HEAD
      - git diff --stat <BaseRef>..HEAD
      - git log --oneline <BaseRef>..HEAD
      - git status --short
      - raw tools/run_validators.ps1 stdout/stderr + exit code

    Invokes agy with exact headless syntax:
      agy --model <model> --mode plan --print-timeout "<TimeoutSec>s" --add-dir <evidenceDir> -p=<prompt>

    Retries transient errors (e.g. loadCodeAssist: EOF) with backoff (5s, 15s, 30s),
    requiring exitCode == 0 AND no fatal stderr error AND an explicit structured
    verdict line (VERDICT: APPROVE_FOR_PLAYTEST | VERDICT: CHANGES_REQUESTED).

    Fallback chain:
      1. claude-opus-5-5-high   (CROSS_FAMILY_CLAUDE)
      2. claude-sonnet-5-5-high (CROSS_FAMILY_CLAUDE)
      3. gemini-4-carbon-high   (SAME_FAMILY_FALLBACK — loudly marked!)

    Writes UTF-8 no-BOM handoff/reviews/<req_id>.json bound to immutable
    reviewed_commit_sha = HEAD and reviewed_tree_sha = HEAD^{tree}.
    Exit codes: 0 = APPROVE_FOR_PLAYTEST (or -DryRun), 2 = CHANGES_REQUESTED, 1 = error.
    Compatible with Windows PowerShell 5.1. Never launches Dota 2.
#>
param(
    [string]$BaseRef = "dev/r7-trunk",
    [Parameter(Mandatory = $true)][string]$ReqId,
    [string]$RepoRoot = "",
    [string]$OutReviewJson = "",
    [int]$MaxRetries = 3,
    [int]$TimeoutSec = 240,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ModelChain = @(
    @{ model = "claude-opus-5-5-high";   family = "CROSS_FAMILY_CLAUDE" },
    @{ model = "claude-sonnet-5-5-high"; family = "CROSS_FAMILY_CLAUDE" },
    @{ model = "gemini-4-carbon-high";   family = "SAME_FAMILY_FALLBACK" }
)
$BackoffSeconds = @(5, 15, 30)
$GameScopePath = "files-mentioned-by-the-user-dota/"

function Test-ValidRequestId([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    if ($Val.Contains("..")) { return $false }
    return ($Val -cmatch '^[a-zA-Z0-9._-]+$')
}

function Test-ValidGitRef([string]$Val) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $false }
    if ($Val.StartsWith("-") -or $Val.Contains("..") -or $Val.Contains("@{")) { return $false }
    return ($Val -cmatch '^[a-zA-Z0-9._/^~-]+$')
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

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

function Invoke-ProcessCaptured([string]$ExePath, [string[]]$ArgList, [string]$WorkingDir, [int]$WaitTimeoutSec) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ExePath
    $psi.Arguments = ($ArgList | ForEach-Object { Quote-ProcessArg ([string]$_) }) -join " "
    if ($WorkingDir) { $psi.WorkingDirectory = $WorkingDir }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()

    $timedOut = $false
    if ($WaitTimeoutSec -gt 0) {
        $exited = $proc.WaitForExit($WaitTimeoutSec * 1000)
        if (-not $exited) {
            $timedOut = $true
            try { $proc.Kill() } catch {}
            $null = $proc.WaitForExit(5000)
        }
    } else {
        $proc.WaitForExit()
    }

    $stdout = if ($stdoutTask.Wait(5000)) { $stdoutTask.Result } else { "" }
    $stderr = if ($stderrTask.Wait(5000)) { $stderrTask.Result } else { "" }
    $exitCode = if ($timedOut) { -1 } else { $proc.ExitCode }

    return [ordered]@{
        exit_code = $exitCode
        timed_out = $timedOut
        stdout = $stdout
        stderr = $stderr
    }
}

function Test-FatalStderr([string]$StderrText) {
    if ([string]::IsNullOrWhiteSpace($StderrText)) { return $null }
    # Ignore benign startup warning when agy proceeds and produces a valid verdict
    $filtered = [regex]::Replace($StderrText, '(?m)^\d{4}/\d{2}/\d{2}\s+\d{2}:\d{2}:\d{2}\s+FetchAvailableModels failed:[^\r\n]*\r?\n?', '')
    if ([string]::IsNullOrWhiteSpace($filtered)) { return $null }
    $fatalPattern = '(?i)(no\s+output\s+produced|required\s+the\s+"?command"?\s+permission|DEADLINE_EXCEEDED|print\s+timeout|Eligibility\s+check\s+failed|(?<!\w)fatal\b|panic:|connection\s+(refused|reset|closed)|context\s+deadline\s+exceeded|timed\s+out|rate\s+limit|quota\s+exceeded|unauthorized|forbidden|authentication\s+failed|invalid\s+model|unknown\s+model|(?m)^\s*error[:\s])'
    $m = [regex]::Match($filtered, $fatalPattern)
    if ($m.Success) { return $m.Value }
    return $null
}

function Parse-StructuredVerdict([string]$StdoutText) {
    if ([string]::IsNullOrWhiteSpace($StdoutText)) { return $null }
    $pattern = '(?m)^\s*(?:\*\*|`)?VERDICT:\s*(APPROVE_FOR_PLAYTEST|CHANGES_REQUESTED)(?:\*\*|`)?\s*$'
    $matchesCol = [regex]::Matches($StdoutText, $pattern)
    if ($matchesCol.Count -eq 0) { return $null }
    $unique = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($m in $matchesCol) {
        [void]$unique.Add($m.Groups[1].Value)
    }
    if ($unique.Count -ne 1) {
        # Conflicting verdicts inside same output -> malformed
        return "AMBIGUOUS"
    }
    return $matchesCol[$matchesCol.Count - 1].Groups[1].Value
}

# 1. Validate arguments
if (-not (Test-ValidRequestId $ReqId)) {
    Write-Output "[FAIL] Invalid -ReqId '$ReqId' (allowed: ^[a-zA-Z0-9._-]+$, no '..')."
    exit 1
}
if (-not (Test-ValidGitRef $BaseRef)) {
    Write-Output "[FAIL] Invalid -BaseRef '$BaseRef'."
    exit 1
}
if ($MaxRetries -lt 1 -or $MaxRetries -gt 5) {
    Write-Output "[FAIL] -MaxRetries must be between 1 and 5."
    exit 1
}
if ($TimeoutSec -lt 10 -or $TimeoutSec -gt 900) {
    Write-Output "[FAIL] -TimeoutSec must be between 10 and 900."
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

if ([string]::IsNullOrWhiteSpace($OutReviewJson)) {
    $OutReviewJson = Join-Path $resolvedRepoRoot ("handoff\reviews\" + $ReqId + ".json")
}
$resolvedOutJson = [System.IO.Path]::GetFullPath($OutReviewJson)

$gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
if (-not $gitCmd) {
    Write-Output "[FAIL] git executable not found on PATH."
    exit 1
}

# 2. Verify immutable HEAD commit & tree SHA (and clean game scope)
$headRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "rev-parse", "HEAD") $resolvedRepoRoot 30
$treeRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "rev-parse", "HEAD^{tree}") $resolvedRepoRoot 30
if ($headRes.exit_code -ne 0 -or $treeRes.exit_code -ne 0) {
    Write-Output "[FAIL] Could not resolve HEAD commit/tree SHA in '$resolvedRepoRoot'."
    exit 1
}
$reviewedCommitSha = $headRes.stdout.Trim().ToLowerInvariant()
$reviewedTreeSha = $treeRes.stdout.Trim().ToLowerInvariant()

$dirtyGameRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "status", "--porcelain", "--", $GameScopePath, "tools/") $resolvedRepoRoot 30
if (-not [string]::IsNullOrWhiteSpace($dirtyGameRes.stdout)) {
    if ($DryRun) {
        Write-Output "[WARN] Uncommitted changes exist under '$GameScopePath' or 'tools/' (allowed in -DryRun only; real review will refuse)."
    } else {
        Write-Output "[FAIL] Refusing to produce immutable review JSON while '$GameScopePath' or 'tools/' has uncommitted changes:"
        Write-Output $dirtyGameRes.stdout.Trim()
        exit 1
    }
}

$baseCheck = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "rev-parse", "--verify", $BaseRef) $resolvedRepoRoot 30
if ($baseCheck.exit_code -ne 0) {
    Write-Output "[FAIL] BaseRef '$BaseRef' could not be resolved in '$resolvedRepoRoot'."
    exit 1
}

# 3. Generate raw unparaphrased evidence pack in %TEMP%\wc_review_<reqId>\
$tempRoot = if ($env:TEMP) { $env:TEMP } else { [System.IO.Path]::GetTempPath() }
$evidenceDir = [System.IO.Path]::GetFullPath((Join-Path $tempRoot ("wc_review_" + $ReqId)))
if (-not (Test-Path -LiteralPath $evidenceDir)) {
    New-Item -ItemType Directory -Path $evidenceDir -Force | Out-Null
} else {
    Get-ChildItem -LiteralPath $evidenceDir -Filter "attempt_*.txt" -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}

$diffRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "diff", "${BaseRef}..HEAD") $resolvedRepoRoot 60
$diffCodeRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "diff", "${BaseRef}..HEAD", "--", ":!docs/reference/dota2/catalog/*.json", ":!docs/reference/dota2/catalog/**/*.json", ":!docs/technical-findings/*.md") $resolvedRepoRoot 60
$statRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "diff", "--stat", "${BaseRef}..HEAD") $resolvedRepoRoot 60
$logRes  = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "log", "--oneline", "${BaseRef}..HEAD") $resolvedRepoRoot 60
$statShortRes = Invoke-ProcessCaptured $gitCmd.Source @("-C", $resolvedRepoRoot, "status", "--short") $resolvedRepoRoot 30

$diffPath = Join-Path $evidenceDir "git_diff.patch"
$diffCodePath = Join-Path $evidenceDir "git_diff_code.patch"
$statPath = Join-Path $evidenceDir "git_diff_stat.txt"
$logPath = Join-Path $evidenceDir "git_log.txt"
$statusPath = Join-Path $evidenceDir "git_status.txt"
$valPath = Join-Path $evidenceDir "validators_stdout.txt"
$valExitPath = Join-Path $evidenceDir "validators_exit.txt"
$mutPath = Join-Path $evidenceDir "mutation_tests_stdout.txt"
$mutExitPath = Join-Path $evidenceDir "mutation_tests_exit.txt"
$instTestPath = Join-Path $evidenceDir "installer_tests_stdout.txt"
$instTestExitPath = Join-Path $evidenceDir "installer_tests_exit.txt"
$catTestPath = Join-Path $evidenceDir "catalog_exporter_tests_stdout.txt"
$catTestExitPath = Join-Path $evidenceDir "catalog_exporter_tests_exit.txt"
$promptPath = Join-Path $evidenceDir "review_prompt.txt"
$summaryPath = Join-Path $evidenceDir "review_summary.md"

Write-Utf8NoBom $diffPath $diffRes.stdout
Write-Utf8NoBom $diffCodePath $diffCodeRes.stdout
Write-Utf8NoBom $statPath $statRes.stdout
Write-Utf8NoBom $logPath $logRes.stdout
Write-Utf8NoBom $statusPath $statShortRes.stdout

# Run raw tools/run_validators.ps1 directly (zero paraphrasing!)
$validatorsScript = Join-Path $PSScriptRoot "run_validators.ps1"
$valExit = 1
$valCombined = ""
if (Test-Path -LiteralPath $validatorsScript) {
    $psExe = (Get-Command "powershell.exe" -ErrorAction SilentlyContinue)
    $psPath = if ($psExe) { $psExe.Source } else { "powershell.exe" }
    $valRes = Invoke-ProcessCaptured $psPath @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $validatorsScript, "-RepoRoot", $resolvedRepoRoot) $resolvedRepoRoot 120
    $valExit = $valRes.exit_code
    $valCombined = $valRes.stdout
    if (-not [string]::IsNullOrWhiteSpace($valRes.stderr)) {
        $valCombined += "`n--- STDERR ---`n" + $valRes.stderr
    }
} else {
    $valCombined = "[FAIL] tools/run_validators.ps1 not found at $validatorsScript"
    $valExit = 1
}
Write-Utf8NoBom $valPath $valCombined
Write-Utf8NoBom $valExitPath ([string]$valExit)

# Run raw tools/test_validators.ps1 (mutation self-test harness) if present
$mutScript = Join-Path $PSScriptRoot "test_validators.ps1"
$mutExit = 0
$mutCombined = "[SKIP] tools/test_validators.ps1 not present"
if (Test-Path -LiteralPath $mutScript) {
    $psExe = (Get-Command "powershell.exe" -ErrorAction SilentlyContinue)
    $psPath = if ($psExe) { $psExe.Source } else { "powershell.exe" }
    $mutRes = Invoke-ProcessCaptured $psPath @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $mutScript) $resolvedRepoRoot 120
    $mutExit = $mutRes.exit_code
    $mutCombined = $mutRes.stdout
    if (-not [string]::IsNullOrWhiteSpace($mutRes.stderr)) {
        $mutCombined += "`n--- STDERR ---`n" + $mutRes.stderr
    }
}
Write-Utf8NoBom $mutPath $mutCombined
Write-Utf8NoBom $mutExitPath ([string]$mutExit)

# Run raw tools/test_installer.ps1 (installer rollback/recovery/guard harness) if present
$instTestScript = Join-Path $PSScriptRoot "test_installer.ps1"
$instTestExit = 0
$instTestCombined = "[SKIP] tools/test_installer.ps1 not present"
if (Test-Path -LiteralPath $instTestScript) {
    $psExe = (Get-Command "powershell.exe" -ErrorAction SilentlyContinue)
    $psPath = if ($psExe) { $psExe.Source } else { "powershell.exe" }
    $instRes = Invoke-ProcessCaptured $psPath @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $instTestScript) $resolvedRepoRoot 120
    $instTestExit = $instRes.exit_code
    $instTestCombined = $instRes.stdout
    if (-not [string]::IsNullOrWhiteSpace($instRes.stderr)) {
        $instTestCombined += "`n--- STDERR ---`n" + $instRes.stderr
    }
}
Write-Utf8NoBom $instTestPath $instTestCombined
Write-Utf8NoBom $instTestExitPath ([string]$instTestExit)

# Run raw tools/test_catalog_exporter.ps1 (catalog exporter regression harness) if present
$catTestScript = Join-Path $PSScriptRoot "test_catalog_exporter.ps1"
$catTestExit = 0
$catTestCombined = "[SKIP] tools/test_catalog_exporter.ps1 not present"
if (Test-Path -LiteralPath $catTestScript) {
    $psExe = (Get-Command "powershell.exe" -ErrorAction SilentlyContinue)
    $psPath = if ($psExe) { $psExe.Source } else { "powershell.exe" }
    $catRes = Invoke-ProcessCaptured $psPath @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $catTestScript) $resolvedRepoRoot 120
    $catTestExit = $catRes.exit_code
    $catTestCombined = $catRes.stdout
    if (-not [string]::IsNullOrWhiteSpace($catRes.stderr)) {
        $catTestCombined += "`n--- STDERR ---`n" + $catRes.stderr
    }
}
Write-Utf8NoBom $catTestPath $catTestCombined
Write-Utf8NoBom $catTestExitPath ([string]$catTestExit)

$fullDiffBytes = [System.Text.Encoding]::UTF8.GetByteCount($diffRes.stdout)
$codeDiffBytes = [System.Text.Encoding]::UTF8.GetByteCount($diffCodeRes.stdout)
$diffGuidance = if ($fullDiffBytes -gt 120000) {
    "- Code/script/rule diff patch (${codeDiffBytes} bytes — start here for fast focused audit): $diffCodePath`n- Full diff patch including large JSON/docs (${fullDiffBytes} bytes — spot-check selectively via read_file): $diffPath"
} else {
    "- Full diff patch (${fullDiffBytes} bytes): $diffPath"
}

$reviewPrompt = @"
You are the Independent Red-Team Reviewer for Winter Coop (headless read-only plan mode).
Review commit $reviewedCommitSha (tree $reviewedTreeSha) against base ref $BaseRef for request '$ReqId'.

CRITICAL HEADLESS TOOL RULE:
- NEVER call run_command, bash, powershell, or any command-execution tool. Command tools are disabled in headless mode and invoking one immediately aborts your turn with empty output!
- Use ONLY read_file (never edit files, never run commands). Keep your reads targeted so you finish well inside the ${TimeoutSec}s timeout.

Read the RAW unparaphrased evidence files directly:
- Diff stat:  $statPath
- Commit log: $logPath
- Git status: $statusPath
- Validators stdout (exit=$valExit): $valPath
- Mutation self-test harness stdout (exit=$mutExit): $mutPath
- Installer rollback/recovery test stdout (exit=$instTestExit): $instTestPath
- Catalog exporter regression test stdout (exit=$catTestExit): $catTestPath
$diffGuidance

Audit STRICTLY against:
1. Approved design (Winter_Coop_Knowledge_Base.md / latest owner rulings — flag unapproved changes or contradictions).
2. Original Dota 2 resources & Source 2 authenticity (no fake imitations, DebugDraw* in combat, or unverified VPK/CP claims presented as proven facts).
3. Research traceability (CIA / AI research integrated in runtime, not isolated showroom helpers).
4. Cleanup & safety (Manager:trackParticle/releaseParticle, StopSoundOn on end/abort/cleanup, timer/modifier cleanup, Fail Fast in validators/tests vs pcall isolation in user runtime, zero arbitrary command execution).
5. Evidence honesty (L1/L2/L3/L4 strictly separated; tests must verify real behavior and negative cases).
6. If validators exit != 0 or critical bugs/security issues exist, you MUST issue CHANGES_REQUESTED.

List concrete findings with file:line references (concise, focused on real defects/risks).
End your response with EXACTLY one standalone verdict line:
VERDICT: APPROVE_FOR_PLAYTEST
or
VERDICT: CHANGES_REQUESTED
"@
Write-Utf8NoBom $promptPath $reviewPrompt

$compactPrompt = "Headless read-only Red-Team review for Winter Coop req '$ReqId' (commit $reviewedCommitSha vs $BaseRef). CRITICAL: NEVER call run_command or any shell/command tool (it auto-denies and aborts headless turns); use ONLY read_file. Read '$promptPath', inspect the referenced evidence files (do NOT edit any file), list concrete file:line findings concisely, and end with one exact standalone line: VERDICT: APPROVE_FOR_PLAYTEST or VERDICT: CHANGES_REQUESTED"

Write-Output "=== Winter Coop Cross-Family Review Wrapper ==="
Write-Output "[INFO] req_id              : $ReqId"
Write-Output "[INFO] base_ref            : $BaseRef"
Write-Output "[INFO] reviewed_commit_sha : $reviewedCommitSha"
Write-Output "[INFO] reviewed_tree_sha   : $reviewedTreeSha"
Write-Output "[INFO] evidence_dir        : $evidenceDir"
Write-Output "[INFO] validators_exit     : $valExit"
Write-Output "[INFO] out_review_json     : $resolvedOutJson"

if ($DryRun) {
    Write-Output ""
    Write-Output "[DRYRUN] Evidence pack generated cleanly (agy NOT invoked, review JSON NOT written)."
    Write-Output "[DRYRUN] Fallback chain:"
    foreach ($entry in $ModelChain) {
        Write-Output "  - $($entry.model) [$($entry.family)] (max_retries=$MaxRetries, timeout=${TimeoutSec}s)"
    }
    Write-Output "[DRYRUN] Sample CLI invocation (agy 1.6.0 syntax):"
    Write-Output "  agy --model claude-opus-5-5-high --mode plan --print-timeout `"${TimeoutSec}s`" --add-dir `"$evidenceDir`" -p=`"$compactPrompt`""
    Write-Output "[DRYRUN] Evidence files:"
    Get-ChildItem -LiteralPath $evidenceDir -File | Sort-Object Name | ForEach-Object {
        Write-Output ("  - {0} ({1} bytes)" -f $_.Name, $_.Length)
    }
    exit 0
}

if ($valExit -ne 0 -or $mutExit -ne 0 -or $instTestExit -ne 0 -or $catTestExit -ne 0) {
    Write-Output "[FAIL] Pre-review verification failed (validators_exit=$valExit, mutation_exit=$mutExit, installer_test_exit=$instTestExit, catalog_test_exit=$catTestExit). Refusing to run approval review or write review JSON."
    Write-Output "[INFO] Inspect raw outputs in: $evidenceDir"
    exit 1
}

$agyCmd = Get-Command "agy" -ErrorAction SilentlyContinue
if (-not $agyCmd) {
    Write-Output "[FAIL] agy CLI not found on PATH."
    exit 1
}

# 4. Bounded retry & explicit fallback chain
$totalAttempts = 0
$chosenVerdict = $null
$chosenModel = $null
$chosenFamily = $null
$chosenStdout = ""

foreach ($entry in $ModelChain) {
    $modelName = [string]$entry.model
    $familyTag = [string]$entry.family

    if ($familyTag -eq "SAME_FAMILY_FALLBACK") {
        Write-Output "[WARN] =================================================================="
        Write-Output "[WARN] ALL CROSS-FAMILY CLAUDE MODELS FAILED — FALLING BACK TO $modelName"
        Write-Output "[WARN] Review will be explicitly marked SAME_FAMILY_FALLBACK!"
        Write-Output "[WARN] =================================================================="
    }

    for ($attempt = 1; $attempt -le $MaxRetries; $attempt++) {
        $totalAttempts++
        Write-Output "[INFO] Attempt #$totalAttempts (model=$modelName, family=$familyTag, try $attempt/$MaxRetries, timeout=${TimeoutSec}s)..."

        $agyArgs = @(
            "--model", $modelName,
            "--mode", "plan",
            "--print-timeout", "${TimeoutSec}s",
            "--add-dir", $evidenceDir,
            "-p=$compactPrompt"
        )
        $res = Invoke-ProcessCaptured $agyCmd.Source $agyArgs $resolvedRepoRoot ($TimeoutSec + 30)

        $attemptBase = Join-Path $evidenceDir ("attempt_{0}_{1}" -f $totalAttempts, ($modelName -replace '[^a-zA-Z0-9._-]', '_'))
        Write-Utf8NoBom ($attemptBase + ".stdout.txt") $res.stdout
        Write-Utf8NoBom ($attemptBase + ".stderr.txt") $res.stderr

        $fatalMatch = Test-FatalStderr $res.stderr
        $parsedVerdict = Parse-StructuredVerdict $res.stdout

        if (-not $res.timed_out -and $res.exit_code -eq 0 -and $null -eq $fatalMatch -and ($parsedVerdict -eq "APPROVE_FOR_PLAYTEST" -or $parsedVerdict -eq "CHANGES_REQUESTED")) {
            $chosenVerdict = $parsedVerdict
            $chosenModel = $modelName
            $chosenFamily = $familyTag
            $chosenStdout = $res.stdout
            break
        }

        $reason = if ($res.timed_out) {
            "wall-clock timeout"
        } elseif ($res.exit_code -ne 0) {
            "exit_code=$($res.exit_code)"
        } elseif ($null -ne $fatalMatch) {
            "fatal stderr match '$fatalMatch'"
        } elseif ($parsedVerdict -eq "AMBIGUOUS") {
            "ambiguous/conflicting verdict lines in stdout"
        } else {
            "missing explicit VERDICT line in stdout"
        }
        Write-Output "[WARN] Attempt #$totalAttempts failed ($reason)."

        if ($attempt -lt $MaxRetries) {
            $backoffIdx = [Math]::Min($attempt - 1, $BackoffSeconds.Count - 1)
            $sleepSec = $BackoffSeconds[$backoffIdx]
            Write-Output "[INFO] Backing off ${sleepSec}s before retry..."
            Start-Sleep -Seconds $sleepSec
        }
    }

    if ($null -ne $chosenVerdict) { break }
}

if ($null -eq $chosenVerdict) {
    Write-Output "[FAIL] All models and retries exhausted ($totalAttempts total attempt(s)). No review JSON written."
    Write-Output "[INFO] Inspect attempt logs in: $evidenceDir"
    exit 1
}

Write-Utf8NoBom $summaryPath $chosenStdout
$durableSummaryPath = [System.IO.Path]::ChangeExtension($resolvedOutJson, ".md")
Write-Utf8NoBom $durableSummaryPath $chosenStdout
$summaryRel = $durableSummaryPath
if ($durableSummaryPath.StartsWith($resolvedRepoRoot + "\", [System.StringComparison]::OrdinalIgnoreCase)) {
    $summaryRel = $durableSummaryPath.Substring($resolvedRepoRoot.Length + 1).Replace('\', '/')
}

$reviewObj = [ordered]@{
    schema_version = 1
    req_id = $ReqId
    base_ref = $BaseRef
    reviewed_commit_sha = $reviewedCommitSha
    reviewed_tree_sha = $reviewedTreeSha
    verdict = $chosenVerdict
    reviewer_model = $chosenModel
    review_family = $chosenFamily
    attempts = $totalAttempts
    validators_exit = $valExit
    timestamp_utc = (Get-Date).ToUniversalTime().ToString("o")
    summary_path = $summaryRel
}
Write-Utf8NoBom $resolvedOutJson (($reviewObj | ConvertTo-Json -Depth 6) + "`n")

Write-Output "[PASS] Review saved (UTF-8 no BOM): $resolvedOutJson"
Write-Output "[INFO] verdict=$chosenVerdict, model=$chosenModel, review_family=$chosenFamily, attempts=$totalAttempts, validators_exit=$valExit"
Write-Output "[INFO] summary_path=$summaryRel"

if ($chosenVerdict -eq "CHANGES_REQUESTED") {
    exit 2
}
exit 0
