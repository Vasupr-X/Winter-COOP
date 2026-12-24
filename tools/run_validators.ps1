<#
.SYNOPSIS
    Unified Winter Coop Validator Runner (L1_STATIC + L2_MOCK_LUA).
.DESCRIPTION
    Runs both the KV/Static Contract Validator and the real Lua 5.1/LuaJIT Mock-Dota
    Smoke Suite against the current repository (or any specified -RepoRoot worktree).
    Never launches Dota 2.
#>
param(
    [string]$RepoRoot = "",
    [string]$LuaExe = "",
    [switch]$SkipL1,
    [switch]$SkipL2
)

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
    $localCli = Join-Path $env:USERPROFILE "tools\luajit\bin\luajit-cli.exe"
    if (Test-Path $localCli) { return $localCli }
    return $null
}

$luaBin = Find-Lua51 $LuaExe
$l1Exit = 0
$l2Exit = 0

if (-not $SkipL1) {
    $l1Script = Join-Path $PSScriptRoot "validate_kv_and_static.ps1"
    $luaArg = if ($luaBin) { $luaBin } else { "" }
    & $l1Script -RepoRoot $RepoRoot -LuaExe $luaArg
    $l1Exit = $LASTEXITCODE
}

if (-not $SkipL2) {
    Write-Output ""
    Write-Output "=== L2_MOCK_LUA Smoke Suite ($RepoRoot) ==="
    if (-not $luaBin) {
        Write-Output "[FAIL] L2_LUA_RUNTIME: No Lua 5.1 / LuaJIT executable found on PATH or in %USERPROFILE%\tools\luajit\bin\luajit-cli.exe"
        $l2Exit = 1
    } else {
        $smokeScript = Join-Path $PSScriptRoot "smoke_mock_dota.lua"
        & $luaBin $smokeScript $RepoRoot
        $l2Exit = $LASTEXITCODE
    }
}

$l1Tag = if ($l1Exit -eq 0) { "PASS" } else { "FAIL($l1Exit)" }
$l2Tag = if ($l2Exit -eq 0) { "PASS" } else { "FAIL($l2Exit)" }
Write-Output ""
Write-Output "=== OVERALL VALIDATOR RESULT: L1_STATIC=$l1Tag, L2_MOCK_LUA=$l2Tag ==="

if ($l1Exit -ne 0 -or $l2Exit -ne 0) { exit 1 }
exit 0
