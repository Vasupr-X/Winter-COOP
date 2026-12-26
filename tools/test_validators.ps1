<#
.SYNOPSIS
    Mutation / Seeded-Defect Self-Test Harness for Winter Coop Validators.
.DESCRIPTION
    Copies tools/validator_fixtures/clean/ into isolated %TEMP%\wc_mut_<case> directories,
    verifies clean baseline passes (EXIT 0, 0 FAIL), applies declarative seeded-defect
    mutations (9 L1 mutations + 1 live L2 Client-VM negative probe), asserts each fails
    with non-zero exit AND exact expected RuleId in structured JSON findings, and runs
    an UNCOVERED_RULE sanity check across validator sources.
    Always cleans up all temp directories in finally. Never launches Dota 2.
#>
param(
    [string]$LuaExe = ""
)

$ErrorActionPreference = "Stop"

$ToolsDir   = $PSScriptRoot
$RepoRoot   = (Resolve-Path (Join-Path $ToolsDir "..")).Path
$CleanDir   = Join-Path $ToolsDir "validator_fixtures\clean"
$RunVal     = Join-Path $ToolsDir "run_validators.ps1"
$SmokeLua   = Join-Path $ToolsDir "smoke_mock_dota.lua"
$AddonRel   = "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"

if (-not (Test-Path $CleanDir)) {
    Write-Error "Clean fixture directory not found: $CleanDir"
    exit 2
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
if (-not $luaBin) {
    Write-Error "No Lua 5.1 / LuaJIT executable found on PATH or in %USERPROFILE%\tools\luajit\bin\luajit-cli.exe"
    exit 2
}

function New-FixtureCopy([string]$CaseName) {
    $id = [System.Guid]::NewGuid().ToString("N").Substring(0, 8)
    $dst = Join-Path $env:TEMP ("wc_mut_${CaseName}_${id}")
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    Copy-Item -Path (Join-Path $CleanDir "*") -Destination $dst -Recurse -Force
    return $dst
}

function Assert-Replace([string]$FilePath, [string]$OldText, [string]$NewText) {
    $raw = [System.IO.File]::ReadAllText($FilePath).Replace("`r`n", "`n")
    $oldNorm = $OldText.Replace("`r`n", "`n")
    $newNorm = $NewText.Replace("`r`n", "`n")
    if (-not $raw.Contains($oldNorm)) {
        throw "Mutation target string not found in '$FilePath': $OldText"
    }
    $updated = $raw.Replace($oldNorm, $newNorm)
    [System.IO.File]::WriteAllText($FilePath, $updated, (New-Object System.Text.UTF8Encoding($false)))
}

$testResults = New-Object System.Collections.ArrayList
$failedCount = 0

function Record-Test([string]$Status, [string]$CaseId, [string]$Detail) {
    [void]$testResults.Add([PSCustomObject]@{ Status = $Status; CaseId = $CaseId; Detail = $Detail })
    if ($Status -eq "FAIL") { $script:failedCount++ }
    Write-Output ("[{0}] {1}: {2}" -f $Status, $CaseId, $Detail)
}

Write-Output "=== Winter Coop Validator Mutation Self-Test Harness ==="

# ---------------------------------------------------------------------------
# 1. Clean Baseline: L1_STATIC (KV/Static + Modifier API) & L2 Client-VM
# ---------------------------------------------------------------------------
$cleanTmp = $null
$cleanJson = $null
$cleanVmJson = $null
try {
    $cleanTmp = New-FixtureCopy "clean_baseline"
    $cleanJson = Join-Path $cleanTmp "_summary_l1.json"
    $cleanVmJson = Join-Path $cleanTmp "_summary_vm.json"

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $null = & powershell -NoProfile -ExecutionPolicy Bypass -File $RunVal -RepoRoot $cleanTmp -LuaExe $luaBin -SkipL2 -JsonSummary $cleanJson 2>&1
        $l1Rc = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    if (-not (Test-Path $cleanJson)) {
        Record-Test "FAIL" "clean_baseline_l1" "Missing JSON summary output (exit=$l1Rc)"
    } else {
        $j = [System.IO.File]::ReadAllText($cleanJson) | ConvertFrom-Json
        $failFindings = @($j.findings | Where-Object { $_.severity -eq "FAIL" })
        if ($l1Rc -eq 0 -and $j.l1_fail -eq 0 -and $failFindings.Count -eq 0) {
            Record-Test "PASS" "clean_baseline_l1" ("exit=0, l1_pass={0}, l1_fail=0, l1_warn={1}" -f $j.l1_pass, $j.l1_warn)
        } else {
            $ids = ($failFindings | ForEach-Object { $_.ruleId }) -join ","
            Record-Test "FAIL" "clean_baseline_l1" "Expected exit=0 & 0 FAIL, got exit=$l1Rc l1_fail=$($j.l1_fail) rules=[$ids]"
        }
    }

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $null = & $luaBin $SmokeLua $cleanTmp --only-client-vm --json $cleanVmJson 2>&1
        $vmRc = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    if (-not (Test-Path $cleanVmJson)) {
        Record-Test "FAIL" "clean_baseline_client_vm" "Missing Client-VM JSON summary (exit=$vmRc)"
    } else {
        $jv = [System.IO.File]::ReadAllText($cleanVmJson) | ConvertFrom-Json
        $vmFails = @($jv.findings | Where-Object { $_.severity -eq "FAIL" })
        if ($vmRc -eq 0 -and $jv.l2_fail -eq 0 -and $vmFails.Count -eq 0) {
            Record-Test "PASS" "clean_baseline_client_vm" ("exit=0, l2_pass={0}, l2_fail=0" -f $jv.l2_pass)
        } else {
            $ids = ($vmFails | ForEach-Object { $_.ruleId }) -join ","
            Record-Test "FAIL" "clean_baseline_client_vm" "Expected exit=0 & 0 FAIL, got exit=$vmRc l2_fail=$($jv.l2_fail) rules=[$ids]"
        }
    }
} finally {
    if ($cleanTmp -and (Test-Path $cleanTmp)) { Remove-Item -Recurse -Force $cleanTmp -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------------------
# 2. Declarative Seeded-Defect L1 Mutations (9 required cases)
# ---------------------------------------------------------------------------
$mutations = @(
    @{
        Name           = "et_splitter_floor_drop"
        ExpectedRuleId = "L1_AUTHOR_RULING_ET"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\winter\bosses\titan_splitter.lua"
            Assert-Replace $p "return true" "st.floor.drop(m, st, t)`n    return true"
        }
    },
    @{
        Name           = "et_splitter_missing_anchor"
        ExpectedRuleId = "L1_AUTHOR_RULING_ET"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\winter\bosses\titan_splitter.lua"
            Remove-Item -Force $p
        }
    },
    @{
        Name           = "modifier_bad_callback"
        ExpectedRuleId = "L1_MODIFIER_API_CONTRACT"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\modifier_wc_fixture_armor.lua"
            Assert-Replace $p "GetModifierPhysicalArmorBase_Percentage" "GetModifierPhysicalArmorBase"
        }
    },
    @{
        Name           = "boot_unisolated_loop"
        ExpectedRuleId = "L1_BOOT_UNISOLATED_OPTIONAL"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\addon_game_mode.lua"
            Assert-Replace $p "local ok, err = pcall(function() require(provider).init(tt) end)" "require(provider).init(tt)"
        }
    },
    @{
        Name           = "particle_double_release_bypass"
        ExpectedRuleId = "L1_PARTICLE_DOUBLE_RELEASE"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\winter\bosses\elder_titan.lua"
            $inject = @"
function ET.clearCrack(mgr, fx)
    if fx then
        mgr:untrackParticle(fx)
        local fx2 = ParticleManager:CreateParticle(ET.ASSETS.crackFx, PATTACH_WORLDORIGIN, nil)
        mgr:trackParticle(fx2)
        ParticleManager:DestroyParticle(fx2, false)
    end
end
"@
            Assert-Replace $p "function ET.clearCrack(mgr, fx)`n    if fx then mgr:releaseParticle(fx) end`nend" $inject
        }
    },
    @{
        Name           = "unused_fx_in_comment"
        ExpectedRuleId = "L1_UNUSED_ASSET_FX"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\winter\bosses\elder_titan.lua"
            Assert-Replace $p "crackFx = `"particles/test/crack.vpcf`"," "crackFx = `"particles/test/crack.vpcf`",`n    unusedFx = `"particles/test/unused.vpcf`","
            Assert-Replace $p "return ET" "-- ET.ASSETS.unusedFx`nreturn ET"
        }
    },
    @{
        Name           = "passive_with_manacost"
        ExpectedRuleId = "L1_KV_PASSIVE_ACTIVE_CONFLICT"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\npc\npc_abilities_custom.txt"
            Assert-Replace $p "DOTA_ABILITY_BEHAVIOR_NO_TARGET" "DOTA_ABILITY_BEHAVIOR_PASSIVE"
        }
    },
    @{
        Name           = "combat_debugdraw"
        ExpectedRuleId = "L1_COMBAT_DEBUGDRAW"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\winter\bosses\elder_titan.lua"
            Assert-Replace $p "ParticleManager:SetParticleControl(fx, 0, pos)" "ParticleManager:SetParticleControl(fx, 0, pos)`n    DebugDrawCircle(pos, Vector(255, 0, 0), 1, 100, true, 1)"
        }
    },
    @{
        Name           = "lua_syntax_error"
        ExpectedRuleId = "L1_LUA_SYNTAX"
        Apply          = {
            param($root)
            $p = Join-Path $root "$AddonRel\scripts\vscripts\wc_fixture_strike.lua"
            Assert-Replace $p "return true" "if then broken syntax"
        }
    }
)

foreach ($m in $mutations) {
    $tmp = $null
    try {
        $tmp = New-FixtureCopy $m.Name
        # Normalize CRLF -> LF on mutated fixture targets? Assert-Replace handles both; normalize in Apply cleanly
        try {
            & $m.Apply $tmp
        } catch {
            # Retry with normalized LF if line endings differed
            $errMsg = $_.Exception.Message
            Record-Test "FAIL" ("mut_" + $m.Name) "Failed to apply mutation: $errMsg"
            continue
        }
        $sumJson = Join-Path $tmp "_summary.json"
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $null = & powershell -NoProfile -ExecutionPolicy Bypass -File $RunVal -RepoRoot $tmp -LuaExe $luaBin -SkipL2 -JsonSummary $sumJson 2>&1
            $rc = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $prevEap
        }
        if (-not (Test-Path $sumJson)) {
            Record-Test "FAIL" ("mut_" + $m.Name) "Validator exited $rc without producing JSON summary"
            continue
        }
        $j = [System.IO.File]::ReadAllText($sumJson) | ConvertFrom-Json
        $hit = @($j.findings | Where-Object { $_.severity -eq "FAIL" -and $_.ruleId -eq $m.ExpectedRuleId })
        if ($rc -ne 0 -and $hit.Count -gt 0) {
            Record-Test "PASS" ("mut_" + $m.Name) ("exit=$rc, caught exact RuleId=$($m.ExpectedRuleId) ($($hit.Count) hit(s))")
        } else {
            $gotRules = (@($j.findings | Where-Object { $_.severity -eq "FAIL" } | ForEach-Object { $_.ruleId }) -join ",")
            Record-Test "FAIL" ("mut_" + $m.Name) "Expected exit!=0 & FAIL RuleId=$($m.ExpectedRuleId), got exit=$rc FAIL rules=[$gotRules]"
        }
    } finally {
        if ($tmp -and (Test-Path $tmp)) { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
    }
}

# ---------------------------------------------------------------------------
# 3. Live L2 Client-VM Negative Probe
# ---------------------------------------------------------------------------
$vmTmp = $null
try {
    $vmTmp = New-FixtureCopy "l2_client_vm_trace_pull"
    $badModPath = Join-Path $vmTmp "$AddonRel\scripts\vscripts\modifier_wc_bad_trace.lua"
    [System.IO.File]::WriteAllText($badModPath, "require(`"winter.trace`")`nmodifier_wc_bad_trace = class({})`n", (New-Object System.Text.UTF8Encoding($false)))
    $agmPath = Join-Path $vmTmp "$AddonRel\scripts\vscripts\addon_game_mode.lua"
    Assert-Replace $agmPath 'LinkLuaModifier("modifier_wc_fixture_armor", "modifier_wc_fixture_armor", LUA_MODIFIER_MOTION_NONE)' "LinkLuaModifier(`"modifier_wc_fixture_armor`", `"modifier_wc_fixture_armor`", LUA_MODIFIER_MOTION_NONE)`n    LinkLuaModifier(`"modifier_wc_bad_trace`", `"modifier_wc_bad_trace`", LUA_MODIFIER_MOTION_NONE)"

    $vmJson = Join-Path $vmTmp "_summary_vm.json"
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $null = & $luaBin $SmokeLua $vmTmp --only-client-vm --json $vmJson 2>&1
        $vmRc = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    if (-not (Test-Path $vmJson)) {
        Record-Test "FAIL" "mut_l2_client_vm_trace_pull" "smoke_mock_dota.lua exited $vmRc without producing JSON summary"
    } else {
        $jv = [System.IO.File]::ReadAllText($vmJson) | ConvertFrom-Json
        $hit = @($jv.findings | Where-Object { $_.severity -eq "FAIL" -and $_.ruleId -eq "L2_CLIENT_VM_ALL_LINKED" })
        if ($vmRc -ne 0 -and $hit.Count -gt 0) {
            Record-Test "PASS" "mut_l2_client_vm_trace_pull" ("exit=$vmRc, caught exact RuleId=L2_CLIENT_VM_ALL_LINKED: " + $hit[0].message)
        } else {
            $gotRules = (@($jv.findings | Where-Object { $_.severity -eq "FAIL" } | ForEach-Object { $_.ruleId }) -join ",")
            Record-Test "FAIL" "mut_l2_client_vm_trace_pull" "Expected exit!=0 & FAIL RuleId=L2_CLIENT_VM_ALL_LINKED, got exit=$vmRc FAIL rules=[$gotRules]"
        }
    }
} finally {
    if ($vmTmp -and (Test-Path $vmTmp)) { Remove-Item -Recurse -Force $vmTmp -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------------------
# 3b. StrictMode Empty / Single / Multi Selection Regression (inherited Set-StrictMode -Version Latest)
# ---------------------------------------------------------------------------
$smTmp0 = $null; $smTmp1 = $null; $smTmp2 = $null
try {
    $smTmp0 = New-FixtureCopy "strictmode_zero_fails"
    $smTmp1 = New-FixtureCopy "strictmode_one_fail"
    $smTmp2 = New-FixtureCopy "strictmode_multi_fails"

    # 1 FAIL: passive ability with non-zero mana/cooldown (single Where-Object hit)
    $ab1 = Join-Path $smTmp1 "$AddonRel\scripts\npc\npc_abilities_custom.txt"
    Assert-Replace $ab1 "DOTA_ABILITY_BEHAVIOR_NO_TARGET" "DOTA_ABILITY_BEHAVIOR_PASSIVE"

    # 2+ FAILs: passive ability conflict + Lua syntax error
    $ab2 = Join-Path $smTmp2 "$AddonRel\scripts\npc\npc_abilities_custom.txt"
    Assert-Replace $ab2 "DOTA_ABILITY_BEHAVIOR_NO_TARGET" "DOTA_ABILITY_BEHAVIOR_PASSIVE"
    $lua2 = Join-Path $smTmp2 "$AddonRel\scripts\vscripts\wc_fixture_strike.lua"
    Assert-Replace $lua2 "return true" "if then broken syntax"

    $valScript = Join-Path $ToolsDir "validate_kv_and_static.ps1"
    function Invoke-UnderInheritedStrictMode([string]$TargetRoot, [string]$OutJson) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $out = & powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "Set-StrictMode -Version Latest; `$ErrorActionPreference = 'Stop'; & '$valScript' -RepoRoot '$TargetRoot' -LuaExe '$luaBin' -JsonSummary '$OutJson'; exit `$LASTEXITCODE" 2>&1
            return @{ exit_code = $LASTEXITCODE; output = ($out -join "`n") }
        } finally {
            $ErrorActionPreference = $prevEap
        }
    }

    $smJ0 = Join-Path $smTmp0 "_sm0.json"
    $smJ1 = Join-Path $smTmp1 "_sm1.json"
    $smJ2 = Join-Path $smTmp2 "_sm2.json"
    $rSm0 = Invoke-UnderInheritedStrictMode $smTmp0 $smJ0
    $rSm1 = Invoke-UnderInheritedStrictMode $smTmp1 $smJ1
    $rSm2 = Invoke-UnderInheritedStrictMode $smTmp2 $smJ2

    $ok0 = ($rSm0.exit_code -eq 0 -and (Test-Path $smJ0) -and (([System.IO.File]::ReadAllText($smJ0) | ConvertFrom-Json).l1_fail -eq 0))
    $ok1 = ($rSm1.exit_code -eq 1 -and (Test-Path $smJ1) -and (([System.IO.File]::ReadAllText($smJ1) | ConvertFrom-Json).l1_fail -eq 1))
    $ok2 = ($rSm2.exit_code -eq 1 -and (Test-Path $smJ2) -and (([System.IO.File]::ReadAllText($smJ2) | ConvertFrom-Json).l1_fail -ge 2))
    if ($ok0 -and $ok1 -and $ok2) {
        Record-Test "PASS" "strictmode_empty_single_multi_selections" "zeroExit=$($rSm0.exit_code), oneExit=$($rSm1.exit_code), multiExit=$($rSm2.exit_code) (no PropertyNotFoundStrict)"
    } else {
        Record-Test "FAIL" "strictmode_empty_single_multi_selections" "ok0=$ok0 (exit=$($rSm0.exit_code)), ok1=$ok1 (exit=$($rSm1.exit_code)), ok2=$ok2 (exit=$($rSm2.exit_code))"
    }
} finally {
    foreach ($d in @($smTmp0, $smTmp1, $smTmp2)) {
        if ($d -and (Test-Path $d)) { Remove-Item -Recurse -Force $d -ErrorAction SilentlyContinue }
    }
}

# ---------------------------------------------------------------------------
# 4. UNCOVERED_RULE Sanity Check
# ---------------------------------------------------------------------------
$coveredRules = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($m in $mutations) { [void]$coveredRules.Add($m.ExpectedRuleId) }
[void]$coveredRules.Add("L2_CLIENT_VM_ALL_LINKED")

$discoveredRules = New-Object 'System.Collections.Generic.HashSet[string]'
$kvSrc = [System.IO.File]::ReadAllText((Join-Path $ToolsDir "validate_kv_and_static.ps1"))
foreach ($rm in [regex]::Matches($kvSrc, 'Add-Finding\s+"FAIL"\s+"(L1_[A-Z0-9_]+)"')) {
    [void]$discoveredRules.Add($rm.Groups[1].Value)
}
$modSrc = [System.IO.File]::ReadAllText((Join-Path $ToolsDir "validate_modifier_api.lua"))
foreach ($rm in [regex]::Matches($modSrc, 'record\s*\(\s*"(?:FAIL|sev)"[^\n]*(L1_[A-Z0-9_]+)|"(L1_MODIFIER_API_CONTRACT)"')) {
    if ($rm.Groups[1].Value) { [void]$discoveredRules.Add($rm.Groups[1].Value) }
    if ($rm.Groups[2].Value) { [void]$discoveredRules.Add($rm.Groups[2].Value) }
}

$missingExpected = @()
foreach ($cr in ($mutations | ForEach-Object { $_.ExpectedRuleId } | Select-Object -Unique)) {
    if (-not $discoveredRules.Contains($cr)) { $missingExpected += $cr }
}
if ($missingExpected.Count -gt 0) {
    Record-Test "FAIL" "rule_discovery_sanity" ("Expected RuleId(s) not found in validator source: " + ($missingExpected -join ", "))
} else {
    $uncovered = @($discoveredRules | Sort-Object | Where-Object { -not $coveredRules.Contains($_) })
    foreach ($ur in $uncovered) {
        Write-Output ("[WARN] UNCOVERED_RULE: {0} (no seeded-defect mutation test yet)" -f $ur)
    }
    Record-Test "PASS" "rule_discovery_sanity" ("All {0} mutation-targeted L1 rules verified present in source; {1}/{2} total L1 FAIL rules covered by mutation tests" -f (($mutations | ForEach-Object { $_.ExpectedRuleId } | Select-Object -Unique).Count), ($discoveredRules.Count - $uncovered.Count), $discoveredRules.Count)
}

Write-Output ("--- Mutation Harness Summary: {0} FAIL, {1} PASS ---" -f $failedCount, ($testResults.Count - $failedCount))
if ($failedCount -gt 0) { exit 1 }
exit 0
