<#
.SYNOPSIS
    Unified Winter Coop Validator Runner (L1_STATIC + L2_MOCK_LUA).
.DESCRIPTION
    Runs the KV/Static Contract Validator, the Valve Modifier API Contract Linter
    (validate_modifier_api.lua), and the real Lua 5.1/LuaJIT Mock-Dota Smoke Suite
    against the current repository (or any specified -RepoRoot worktree).
    Writes an optional structured UTF-8 (no BOM) JSON summary via -JsonSummary <path>.
    Never launches Dota 2.
#>
param(
    [string]$RepoRoot = "",
    [string]$LuaExe = "",
    [string]$JsonSummary = "",
    [switch]$SkipL1,
    [switch]$SkipL2
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $RepoRoot) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
} else {
    $RepoRoot = (Resolve-Path $RepoRoot).Path
}

function Find-Lua51([string]$Explicit) {
    if ($Explicit -and (Test-Path $Explicit)) { return $Explicit }
    foreach ($name in @("luajit", "lua5.1", "lua51", "lua")) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    if ($env:USERPROFILE) {
        $localCli = Join-Path $env:USERPROFILE "tools\luajit\bin\luajit-cli.exe"
        if (Test-Path $localCli) { return $localCli }
    }
    return $null
}

$luaBin = Find-Lua51 $LuaExe
$l1Exit = 0
$l1ModExit = 0
$l2Exit = 0

$tmpRoot = [System.IO.Path]::GetTempPath()
$tmpPrefix = "wc_val_" + [System.Guid]::NewGuid().ToString("N")
$tmpL1Json = Join-Path $tmpRoot ($tmpPrefix + "_l1.json")
$tmpModJson = Join-Path $tmpRoot ($tmpPrefix + "_mod.json")
$tmpL2Json = Join-Path $tmpRoot ($tmpPrefix + "_l2.json")

$allFindings = New-Object System.Collections.ArrayList
$l1Pass = 0
$l1Fail = 0
$l1Warn = 0
$l2Pass = 0
$l2Fail = 0

try {
    if (-not $SkipL1) {
        $l1Script = Join-Path $PSScriptRoot "validate_kv_and_static.ps1"
        $luaArg = if ($luaBin) { $luaBin } else { "" }
        & $l1Script -RepoRoot $RepoRoot -LuaExe $luaArg -JsonSummary $tmpL1Json
        $l1Exit = $LASTEXITCODE

        if (Test-Path $tmpL1Json) {
            $d1 = [System.IO.File]::ReadAllText($tmpL1Json) | ConvertFrom-Json
            $l1Pass += [int]$d1.l1_pass
            $l1Fail += [int]$d1.l1_fail
            $l1Warn += [int]$d1.l1_warn
            foreach ($f in @($d1.findings)) {
                [void]$allFindings.Add([ordered]@{
                    severity = [string]$f.severity
                    ruleId   = [string]$f.ruleId
                    location = [string]$f.location
                    message  = [string]$f.message
                })
            }
        }

        Write-Output ""
        if (-not $luaBin) {
            Write-Output "[FAIL] L1_MODIFIER_API_CONTRACT: No Lua 5.1 / LuaJIT executable found on PATH or in %USERPROFILE%\tools\luajit\bin\luajit-cli.exe"
            $l1ModExit = 1
            $l1Fail++
            [void]$allFindings.Add([ordered]@{
                severity = "FAIL"
                ruleId   = "L1_MODIFIER_API_CONTRACT"
                location = ""
                message  = "No Lua 5.1 / LuaJIT runtime found"
            })
        } else {
            $modScript = Join-Path $PSScriptRoot "validate_modifier_api.lua"
            $schemaPath = [System.IO.Path]::Combine($PSScriptRoot, "schemas", "dota_modifier_api.json")
            & $luaBin $modScript $RepoRoot --schema $schemaPath --json $tmpModJson
            $l1ModExit = $LASTEXITCODE

            if (Test-Path $tmpModJson) {
                $dm = [System.IO.File]::ReadAllText($tmpModJson) | ConvertFrom-Json
                $l1Pass += [int]$dm.pass
                $l1Fail += [int]$dm.fail
                foreach ($f in @($dm.findings)) {
                    [void]$allFindings.Add([ordered]@{
                        severity = [string]$f.severity
                        ruleId   = [string]$f.ruleId
                        location = [string]$f.location
                        message  = [string]$f.message
                    })
                }
            } elseif ($l1ModExit -ne 0) {
                $l1Fail++
                [void]$allFindings.Add([ordered]@{
                    severity = "FAIL"
                    ruleId   = "L1_MODIFIER_API_CONTRACT"
                    location = ""
                    message  = "validate_modifier_api.lua exited $l1ModExit without writing JSON output"
                })
            }
        }
    }

    if (-not $SkipL2) {
        Write-Output ""
        Write-Output "=== L2_MOCK_LUA Smoke Suite ($RepoRoot) ==="
        if (-not $luaBin) {
            Write-Output "[FAIL] L2_LUA_RUNTIME: No Lua 5.1 / LuaJIT executable found on PATH or in %USERPROFILE%\tools\luajit\bin\luajit-cli.exe"
            $l2Exit = 1
            $l2Fail++
            [void]$allFindings.Add([ordered]@{
                severity = "FAIL"
                ruleId   = "L2_LUA_RUNTIME"
                location = ""
                message  = "No Lua 5.1 / LuaJIT runtime found"
            })
        } else {
            $smokeScript = Join-Path $PSScriptRoot "smoke_mock_dota.lua"
            & $luaBin $smokeScript $RepoRoot --json $tmpL2Json
            $l2Exit = $LASTEXITCODE

            if (Test-Path $tmpL2Json) {
                $d2 = [System.IO.File]::ReadAllText($tmpL2Json) | ConvertFrom-Json
                $l2Pass += [int]$d2.l2_pass
                $l2Fail += [int]$d2.l2_fail
                foreach ($f in @($d2.findings)) {
                    [void]$allFindings.Add([ordered]@{
                        severity = [string]$f.severity
                        ruleId   = [string]$f.ruleId
                        location = [string]$f.location
                        message  = [string]$f.message
                    })
                }
            } elseif ($l2Exit -ne 0) {
                $l2Fail++
                [void]$allFindings.Add([ordered]@{
                    severity = "FAIL"
                    ruleId   = "L2_MOCK_LUA"
                    location = ""
                    message  = "smoke_mock_dota.lua exited $l2Exit without writing JSON output"
                })
            }
        }
    }

    if ($JsonSummary) {
        $summaryObj = [ordered]@{
            l1_pass  = $l1Pass
            l1_fail  = $l1Fail
            l1_warn  = $l1Warn
            l2_pass  = $l2Pass
            l2_fail  = $l2Fail
            findings = @($allFindings)
        }
        $sumDir = Split-Path -Parent $JsonSummary
        if ($sumDir -and -not (Test-Path $sumDir)) {
            New-Item -ItemType Directory -Path $sumDir -Force | Out-Null
        }
        $jsonText = $summaryObj | ConvertTo-Json -Depth 6
        [System.IO.File]::WriteAllText($JsonSummary, $jsonText, (New-Object System.Text.UTF8Encoding($false)))
    }
} finally {
    foreach ($tf in @($tmpL1Json, $tmpModJson, $tmpL2Json)) {
        if (Test-Path $tf) { Remove-Item -Force $tf -ErrorAction SilentlyContinue }
    }
}

$l1CombinedExit = if ($l1Exit -ne 0 -or $l1ModExit -ne 0) { if ($l1Exit -ne 0) { $l1Exit } else { $l1ModExit } } else { 0 }
$l1Tag = if ($l1CombinedExit -eq 0) { "PASS" } else { "FAIL($l1CombinedExit)" }
$l2Tag = if ($l2Exit -eq 0) { "PASS" } else { "FAIL($l2Exit)" }
Write-Output ""
Write-Output "=== OVERALL VALIDATOR RESULT: L1_STATIC=$l1Tag, L2_MOCK_LUA=$l2Tag ==="

if ($l1CombinedExit -ne 0 -or $l2Exit -ne 0) { exit 1 }
exit 0
