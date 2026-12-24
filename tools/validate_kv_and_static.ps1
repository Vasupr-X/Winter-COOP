<#
.SYNOPSIS
    Winter Coop L1 Static & KV Contract Validator (Windows PowerShell 5.1).
.DESCRIPTION
    Catches real structural defects in KV files, Lua syntax (via real Lua 5.1 / LuaJIT),
    Precache coverage, modifier reference typos, particle double-release hazards,
    unsafe Activate() boot wiring, engine anti-patterns, and recorded author rulings.
    Fail Fast in validators/tests/dev mode (exit code 1 on any FAIL).
#>
param(
    [string]$RepoRoot = "",
    [string]$LuaExe = "",
    [switch]$JsonSummary
)

$ErrorActionPreference = "Stop"

if (-not $RepoRoot) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
} else {
    $RepoRoot = (Resolve-Path $RepoRoot).Path
}

$AddonRoot = Join-Path $RepoRoot "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"
$NpcDir    = Join-Path $AddonRoot "scripts\npc"
$Vscripts  = Join-Path $AddonRoot "scripts\vscripts"

if (-not (Test-Path $Vscripts)) {
    Write-Error "Vscripts directory not found at: $Vscripts"
    exit 2
}

$findings = New-Object System.Collections.ArrayList

function Add-Finding {
    param(
        [ValidateSet("FAIL","WARN","PASS")]
        [string]$Severity,
        [string]$RuleId,
        [string]$Message,
        [string]$Location = ""
    )
    [void]$findings.Add([PSCustomObject]@{
        Severity = $Severity
        RuleId   = $RuleId
        Location = $Location
        Message  = $Message
    })
}

function Get-RelPath([string]$FullPath) {
    if ($FullPath.StartsWith($RepoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $FullPath.Substring($RepoRoot.Length).TrimStart('\','/') -replace '\\','/'
    }
    return $FullPath -replace '\\','/'
}

# ---------------------------------------------------------------------------
# Helper: Auto-locate real Lua 5.1 / LuaJIT parser
# ---------------------------------------------------------------------------
function Resolve-LuaRuntime([string]$Explicit) {
    if ($Explicit -and (Test-Path $Explicit)) { return $Explicit }
    foreach ($name in @("luajit", "lua5.1", "lua51", "lua")) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    $localCli = Join-Path $env:USERPROFILE "tools\luajit\bin\luajit-cli.exe"
    if (Test-Path $localCli) { return $localCli }
    return $null
}

# ---------------------------------------------------------------------------
# L1.1 Valve KeyValues Tokenizer & Grammar Check (scripts/npc/*.txt)
# ---------------------------------------------------------------------------
function Parse-ValveKV {
    param([string]$FilePath)
    $raw = [System.IO.File]::ReadAllText($FilePath)
    $rel = Get-RelPath $FilePath

    # Tokenize: quoted string, '{', '}', or bareword; strip // comments outside quotes
    $tokens = New-Object System.Collections.ArrayList
    $line = 1
    $i = 0
    $len = $raw.Length
    while ($i -lt $len) {
        $ch = $raw[$i]
        if ($ch -eq "`r") { $i++; continue }
        if ($ch -eq "`n") { $line++; $i++; continue }
        if ($ch -eq ' ' -or $ch -eq "`t") { $i++; continue }
        if ($ch -eq '/' -and ($i + 1) -lt $len -and $raw[$i + 1] -eq '/') {
            while ($i -lt $len -and $raw[$i] -ne "`n") { $i++ }
            continue
        }
        if ($ch -eq '{' -or $ch -eq '}') {
            [void]$tokens.Add([PSCustomObject]@{ Type = [string]$ch; Value = [string]$ch; Line = $line })
            $i++; continue
        }
        if ($ch -eq '"') {
            $startLine = $line
            $i++
            $sb = New-Object System.Text.StringBuilder
            $closed = $false
            while ($i -lt $len) {
                $c = $raw[$i]
                if ($c -eq '\' -and ($i + 1) -lt $len) {
                    [void]$sb.Append($raw[$i + 1])
                    $i += 2; continue
                }
                if ($c -eq '"') { $closed = $true; $i++; break }
                if ($c -eq "`n") { $line++ }
                [void]$sb.Append($c)
                $i++
            }
            if (-not $closed) {
                Add-Finding "FAIL" "L1_KV_GRAMMAR" "Unclosed quoted string starting at line $startLine" "${rel}:$startLine"
                return $null
            }
            [void]$tokens.Add([PSCustomObject]@{ Type = "STR"; Value = $sb.ToString(); Line = $startLine })
            continue
        }
        # Bare token
        $startLine = $line
        $sb = New-Object System.Text.StringBuilder
        while ($i -lt $len -and $raw[$i] -notin @(' ',"`t","`r","`n",'{','}','"')) {
            [void]$sb.Append($raw[$i])
            $i++
        }
        [void]$tokens.Add([PSCustomObject]@{ Type = "STR"; Value = $sb.ToString(); Line = $startLine })
    }

    # Recursive descent parser for KeyValues blocks
    $script:kvIdx = 0
    function Parse-Block([string]$BlockName, [int]$Depth) {
        $map = [ordered]@{}
        $seen = @{}
        while ($script:kvIdx -lt $tokens.Count) {
            $tok = $tokens[$script:kvIdx]
            if ($tok.Type -eq '}') {
                if ($Depth -eq 0) {
                    Add-Finding "FAIL" "L1_KV_GRAMMAR" "Unexpected closing brace '}' at root" "${rel}:$($tok.Line)"
                }
                $script:kvIdx++
                return $map
            }
            if ($tok.Type -ne "STR") {
                Add-Finding "FAIL" "L1_KV_GRAMMAR" "Unexpected token '$($tok.Value)' inside '$BlockName'" "${rel}:$($tok.Line)"
                $script:kvIdx++
                continue
            }
            $key = $tok.Value
            $keyLine = $tok.Line
            $script:kvIdx++
            if ($script:kvIdx -ge $tokens.Count) {
                Add-Finding "FAIL" "L1_KV_GRAMMAR" "Key '$key' missing value at EOF" "${rel}:$keyLine"
                break
            }
            $valTok = $tokens[$script:kvIdx]
            if ($seen.ContainsKey($key) -and $Depth -le 1) {
                Add-Finding "FAIL" "L1_KV_DUPLICATE_KEY" "Duplicate key '$key' in block '$BlockName' (previous at line $($seen[$key]))" "${rel}:$keyLine"
            }
            $seen[$key] = $keyLine
            if ($valTok.Type -eq '{') {
                $script:kvIdx++
                $child = Parse-Block $key ($Depth + 1)
                $map[$key] = [PSCustomObject]@{ Line = $keyLine; IsBlock = $true; Value = $child }
            } elseif ($valTok.Type -eq "STR") {
                $script:kvIdx++
                $map[$key] = [PSCustomObject]@{ Line = $keyLine; IsBlock = $false; Value = $valTok.Value }
            } else {
                Add-Finding "FAIL" "L1_KV_GRAMMAR" "Unexpected token '$($valTok.Value)' as value for '$key'" "${rel}:$($valTok.Line)"
                $script:kvIdx++
            }
        }
        if ($Depth -gt 0) {
            Add-Finding "FAIL" "L1_KV_GRAMMAR" "Unclosed block '$BlockName' (missing '}')" $rel
        }
        return $map
    }

    return Parse-Block "<root>" 0
}

$kvFiles = Get-ChildItem $NpcDir -Filter "*.txt" | Sort-Object Name
$parsedKv = @{}
$kvErrorsBefore = ($findings | Where-Object Severity -eq "FAIL").Count
foreach ($f in $kvFiles) {
    $parsedKv[$f.Name] = Parse-ValveKV $f.FullName
}
if ((($findings | Where-Object Severity -eq "FAIL").Count) -eq $kvErrorsBefore) {
    Add-Finding "PASS" "L1_KV_GRAMMAR" "All $($kvFiles.Count) NPC KeyValues files parsed with balanced braces and no duplicate sibling keys" "scripts/npc/"
}

# ---------------------------------------------------------------------------
# L1.2 KV Ability Contract <-> Lua Cross-Checks (npc_abilities_custom.txt)
# ---------------------------------------------------------------------------
$abKv = $parsedKv["npc_abilities_custom.txt"]
$customUnitNames = New-Object 'System.Collections.Generic.HashSet[string]'
if ($parsedKv.ContainsKey("npc_units_custom.txt") -and $parsedKv["npc_units_custom.txt"].Contains("DOTAUnits")) {
    foreach ($uName in $parsedKv["npc_units_custom.txt"]["DOTAUnits"].Value.Keys) {
        if ($uName -ne "Version") { [void]$customUnitNames.Add($uName) }
    }
}

$abErrorsBefore = ($findings | Where-Object Severity -eq "FAIL").Count
if ($abKv -and $abKv.Contains("DOTAAbilities")) {
    $abilities = $abKv["DOTAAbilities"].Value
    $abRel = Get-RelPath (Join-Path $NpcDir "npc_abilities_custom.txt")
    foreach ($abName in $abilities.Keys) {
        if ($abName -eq "Version") { continue }
        $entry = $abilities[$abName]
        if (-not $entry.IsBlock) { continue }
        $props = $entry.Value
        $line = $entry.Line

        # Verify ScriptFile exists
        if ($props.Contains("ScriptFile")) {
            $sf = $props["ScriptFile"].Value
            $sfPath = Join-Path $Vscripts ($sf + ".lua")
            if (-not (Test-Path $sfPath)) {
                Add-Finding "FAIL" "L1_KV_SCRIPT_MISSING" "Ability '$abName' references missing ScriptFile '$sf.lua'" "${abRel}:$line"
            }
        }

        # Catch PASSIVE ability that declares non-zero mana cost or cooldown (e.g. Io wc_link!)
        $beh = if ($props.Contains("AbilityBehavior")) { $props["AbilityBehavior"].Value } else { "" }
        if ($beh -match "DOTA_ABILITY_BEHAVIOR_PASSIVE") {
            $mana = if ($props.Contains("AbilityManaCost")) { $props["AbilityManaCost"].Value.Trim() } else { "0" }
            $cd   = if ($props.Contains("AbilityCooldown")) { $props["AbilityCooldown"].Value.Trim() } else { "0" }
            $hasMana = ($mana -split '\s+' | Where-Object { $_ -match '^[0-9.]+$' -and [double]$_ -gt 0 }).Count -gt 0
            $hasCd   = ($cd   -split '\s+' | Where-Object { $_ -match '^[0-9.]+$' -and [double]$_ -gt 0 }).Count -gt 0
            if ($hasMana -or $hasCd) {
                Add-Finding "FAIL" "L1_KV_PASSIVE_ACTIVE_CONFLICT" "Ability '$abName' is DOTA_ABILITY_BEHAVIOR_PASSIVE but declares active ManaCost='$mana' / Cooldown='$cd' (uncastable by player!)" "${abRel}:$line"
            }
        }
    }
}
if ((($findings | Where-Object Severity -eq "FAIL").Count) -eq $abErrorsBefore) {
    Add-Finding "PASS" "L1_KV_ABILITY_CONTRACT" "All custom abilities have valid ScriptFile paths and consistent PASSIVE/active KV flags" "npc_abilities_custom.txt"
}

# ---------------------------------------------------------------------------
# L1.3 Real Lua 5.1 / LuaJIT Syntax Verification
# ---------------------------------------------------------------------------
$luaFiles = Get-ChildItem $Vscripts -Recurse -Filter "*.lua" | Sort-Object FullName
$luaBin = Resolve-LuaRuntime $LuaExe
if (-not $luaBin) {
    Add-Finding "WARN" "L1_LUA_SYNTAX" "No Lua 5.1 / LuaJIT binary found; syntax parsing skipped" ""
} else {
    $syntaxFails = 0
    $isLuajitCli = ($luaBin -match "luajit-cli\.exe$")
    $isLuac = ($luaBin -match "luac")
    foreach ($lf in $luaFiles) {
        if ($isLuajitCli -or $isLuac) {
            $err = & $luaBin -p $lf.FullName 2>&1
        } else {
            # Standard lua5.1 / luajit via assert(loadfile(...))
            $escaped = $lf.FullName -replace '\\','\\\\'
            $err = & $luaBin -e "assert(loadfile('$escaped'))" 2>&1
        }
        if ($LASTEXITCODE -ne 0) {
            $syntaxFails++
            Add-Finding "FAIL" "L1_LUA_SYNTAX" "Lua 5.1 syntax error: $($err -join ' ')" (Get-RelPath $lf.FullName)
        }
    }
    if ($syntaxFails -eq 0) {
        Add-Finding "PASS" "L1_LUA_SYNTAX" "Parsed all $($luaFiles.Count) Lua files cleanly with $([System.IO.Path]::GetFileName($luaBin))" "scripts/vscripts/"
    }
}

# Read all Lua files once for static contract checks
$fileTexts = @{}
foreach ($lf in $luaFiles) {
    $fileTexts[$lf.FullName] = [System.IO.File]::ReadAllText($lf.FullName)
}

# ---------------------------------------------------------------------------
# L1.4 Precache Coverage Check (Particles, Units, Cross-Hero Soundfiles)
# ---------------------------------------------------------------------------
$precachedAssets = New-Object 'System.Collections.Generic.HashSet[string]'
$precachedUnits  = New-Object 'System.Collections.Generic.HashSet[string]'

foreach ($lf in $luaFiles) {
    $txt = $fileTexts[$lf.FullName]
    # Direct PrecacheResource calls
    foreach ($m in [regex]::Matches($txt, 'PrecacheResource\s*\(\s*"[^"]+"\s*,\s*"([^"]+)"')) {
        [void]$precachedAssets.Add($m.Groups[1].Value)
    }
    foreach ($m in [regex]::Matches($txt, 'PrecacheUnitByNameSync\s*\(\s*"([^"]+)"')) {
        [void]$precachedUnits.Add($m.Groups[1].Value)
    }
    # Heuristic for table-driven precache functions inside the same file (files that actually define precache(ctx))
    if ($txt -match 'function\s+[A-Za-z0-9_.:]*precache\s*\(') {
        # Collect all .vpcf / .vsndevts / .vmdl in files whose precache loops over ASSETS or literal tables
        if ($txt -match 'PrecacheResource\s*\(\s*"particle"' -and $txt -match 'pairs\s*\(') {
            foreach ($m in [regex]::Matches($txt, '"(particles/[^"]+\.vpcf)"')) {
                # Only auto-count if file loops over ASSETS/table rather than listing individual keys
                if ($txt -match 'for\s+[A-Za-z0-9_,\s]+in\s+(?:pairs|ipairs)\s*\([^)]*(?:ASSETS|fx|particles|list|sound)') {
                    [void]$precachedAssets.Add($m.Groups[1].Value)
                }
            }
        }
        # Capture explicit array literals passed to precache loops: {"...", "..."}
        foreach ($m in [regex]::Matches($txt, 'for\s+[A-Za-z0-9_,\s]+in\s+ipairs\s*\(\s*\{([^}]+)\}\s*\)\s*do\s*PrecacheResource')) {
            foreach ($s in [regex]::Matches($m.Groups[1].Value, '"([^"]+)"')) {
                [void]$precachedAssets.Add($s.Groups[1].Value)
            }
        }
        foreach ($m in [regex]::Matches($txt, 'for\s+[A-Za-z0-9_,\s]+in\s+ipairs\s*\(\s*\{([^}]+)\}\s*\)\s*do\s*PrecacheUnitByNameSync')) {
            foreach ($s in [regex]::Matches($m.Groups[1].Value, '"([^"]+)"')) {
                [void]$precachedUnits.Add($s.Groups[1].Value)
            }
        }
    }
}

# Check explicit unprecached CreateUnitByName("npc_dota_...") calls for non-custom Valve units
$precacheFails = 0
foreach ($lf in $luaFiles) {
    $rel = Get-RelPath $lf.FullName
    if ($rel -match 'check_.*\.lua$' -or $rel -match 'test_tools\.lua$') { continue }
    $txt = $fileTexts[$lf.FullName]
    foreach ($m in [regex]::Matches($txt, 'CreateUnitByName\s*\(\s*"(npc_[^"]+)"')) {
        $uname = $m.Groups[1].Value
        if ($uname -eq "npc_dota_thinker") { continue }
        if (-not $precachedUnits.Contains($uname) -and -not $customUnitNames.Contains($uname)) {
            $precacheFails++
            Add-Finding "WARN" "L1_PRECACHE_UNIT" "Spawned Valve unit '$uname' has no explicit PrecacheUnitByNameSync" $rel
        }
    }
    # Check boss/evac ASSETS tables whose precache() lists individual keys explicitly (catches chasmFx, chainFx!)
    if ($txt -match '\.ASSETS\s*=\s*\{') {
        $assetsBlock = [regex]::Match($txt, '\.ASSETS\s*=\s*\{([\s\S]*?)\n\}')
        if ($assetsBlock.Success) {
            $precacheMatch = [regex]::Match($txt, 'function\s+[A-Za-z0-9_.:]*precache\s*\([\s\S]*?\nend')
            if ($precacheMatch.Success -and ($precacheMatch.Value -notmatch 'pairs\s*\([^)]*ASSETS')) {
                foreach ($am in [regex]::Matches($assetsBlock.Groups[1].Value, '(\w+)\s*=\s*"(particles/[^"]+\.vpcf)"')) {
                    $key = $am.Groups[1].Value
                    $path = $am.Groups[2].Value
                    if (($precacheMatch.Value -notmatch [regex]::Escape($key)) -and (-not $precachedAssets.Contains($path))) {
                        $precacheFails++
                        Add-Finding "FAIL" "L1_PRECACHE_ASSET" "Asset key '$key' ('$path') is defined in ASSETS but omitted from precache(ctx)" $rel
                    }
                }
            }
        }
    }
}
if ($precacheFails -eq 0) {
    Add-Finding "PASS" "L1_PRECACHE" "No unprecached ASSETS particles or non-custom spawned units detected" "scripts/vscripts/"
}

# ---------------------------------------------------------------------------
# L1.5 Particle Double-Release Hazard Check
# ---------------------------------------------------------------------------
$doubleRelFails = 0
foreach ($lf in $luaFiles) {
    $rel = Get-RelPath $lf.FullName
    if ($rel -match 'check_.*\.lua$' -or $rel -match 'manager\.lua$') { continue }
    $txt = $fileTexts[$lf.FullName]
    $tracksFx = ($txt -match ':trackParticle\s*\(')
    $manualDestroy = ($txt -match 'ParticleManager:DestroyParticle\s*\(')
    $hasUntrack = ($txt -match ':untrackParticle\s*\(|:releaseParticle\s*\(')
    if ($tracksFx -and $manualDestroy -and -not $hasUntrack) {
        $doubleRelFails++
        Add-Finding "FAIL" "L1_PARTICLE_DOUBLE_RELEASE" "File tracks particles via :trackParticle() AND manually calls ParticleManager:DestroyParticle() without untracking (risk of destroying recycled Source 2 particle IDs)" $rel
    }
}
if ($doubleRelFails -eq 0) {
    Add-Finding "PASS" "L1_PARTICLE_DOUBLE_RELEASE" "No tracked-particle manual double-destroy hazards found" "scripts/vscripts/"
}

# ---------------------------------------------------------------------------
# L1.6 Engine & Visual Anti-Patterns (DebugDraw, GetBehavior, Invisible Boss, Motion, 5 Hz)
# ---------------------------------------------------------------------------
$antiFails = 0
$motionRealCount = 0
$motionNoneCount = 0

foreach ($lf in $luaFiles) {
    $rel = Get-RelPath $lf.FullName
    $txt = $fileTexts[$lf.FullName]
    $lines = $txt -split "`r?`n"

    # DebugDraw in combat/boss files
    if ($rel -match 'winter/(bosses|encounters)/' -and $rel -notmatch 'check_') {
        for ($li = 0; $li -lt $lines.Count; $li++) {
            if ($lines[$li] -match 'DebugDraw(Circle|Line|Box|Sphere)') {
                $antiFails++
                Add-Finding "FAIL" "L1_COMBAT_DEBUGDRAW" "DebugDraw visual used in combat code (invisible/unreliable in normal play): $($lines[$li].Trim())" "${rel}:$($li+1)"
                break
            }
        }
    }

    # bit.band with GetBehavior() instead of GetBehaviorInt()
    for ($li = 0; $li -lt $lines.Count; $li++) {
        if ($lines[$li] -match 'bit\.band\s*\([^)]*:GetBehavior\s*\(\s*\)') {
            $antiFails++
            Add-Finding "FAIL" "L1_GETBEHAVIOR_UINT64" "bit.band(...:GetBehavior()) crashes on Source 2 uint64 userdata; use :GetBehaviorInt()" "${rel}:$($li+1)"
        }
    }

    # Bosses with cast* functions but ZERO CreateParticle calls (catches invisible Jakiro on ea64a2a)
    if ($rel -match 'winter/bosses/(elder_titan|ancient_apparition|jakiro|enigma|razor|ogre_duo|treant)\.lua$') {
        $hasCast = ($txt -match 'function\s+[A-Za-z0-9_.:]*cast[A-Z]')
        $hasFx = ($txt -match 'CreateParticle')
        if ($hasCast -and -not $hasFx) {
            $antiFails++
            Add-Finding "FAIL" "L1_BOSS_NO_PARTICLES" "Boss defines cast* abilities but NEVER calls ParticleManager:CreateParticle (100% invisible abilities!)" $rel
        }
    }

    # Motion controller census
    $motionRealCount += ([regex]::Matches($txt, 'LUA_MODIFIER_MOTION_(HORIZONTAL|VERTICAL|BOTH)')).Count
    $motionNoneCount += ([regex]::Matches($txt, 'LUA_MODIFIER_MOTION_NONE')).Count
}

if ($motionRealCount -eq 0 -and $motionNoneCount -gt 0) {
    Add-Finding "WARN" "L1_NO_MOTION_CONTROLLERS" "0 real LUA_MODIFIER_MOTION_{HORIZONTAL,VERTICAL,BOTH} controllers across addon ($motionNoneCount LUA_MODIFIER_MOTION_NONE)" "scripts/vscripts/"
}

# Check main combat tick interval in addon_game_mode.lua
$agmPath = Join-Path $Vscripts "addon_game_mode.lua"
if ($fileTexts.ContainsKey($agmPath)) {
    $agmTxt = $fileTexts[$agmPath]
    if ($agmTxt -match 'local\s+function\s+tick\s*\([\s\S]*?return\s+0\.2\b') {
        Add-Finding "WARN" "L1_TICK_RATE_5HZ" "Main combat/evacuation tick() in addon_game_mode.lua runs at 5 Hz (return 0.2); movement-critical mechanics need 20-30 Hz or Motion Controllers" (Get-RelPath $agmPath)
    }
}

if ($antiFails -eq 0) {
    Add-Finding "PASS" "L1_ENGINE_ANTIPATTERNS" "No combat DebugDraw, GetBehavior uint64 bugs, or particle-less boss controllers detected" "scripts/vscripts/"
}

# ---------------------------------------------------------------------------
# L1.7 Dead-Asset & Unconsumed Gameplay Symbol Checks
# (Full runtime LinkLuaModifier cross-check runs in L2_MOCK_LUA after Activate())
# ---------------------------------------------------------------------------
$unusedAssetFails = 0
foreach ($lf in $luaFiles) {
    $rel = Get-RelPath $lf.FullName
    if ($rel -match 'check_.*\.lua$') { continue }
    $txt = $fileTexts[$lf.FullName]
    $assetsMatch = [regex]::Match($txt, '(\w+)\.ASSETS\s*=\s*\{([\s\S]*?)\n\}')
    if ($assetsMatch.Success) {
        $tblPrefix = $assetsMatch.Groups[1].Value
        $body = $assetsMatch.Groups[2].Value
        $codeOnly = $txt.Replace($assetsMatch.Value, "")
        $codeOnly = [regex]::Replace($codeOnly, 'function\s+[A-Za-z0-9_.:]*precache\s*\([\s\S]*?\nend', '')
        foreach ($am in [regex]::Matches($body, '(\w+Fx)\s*=\s*"(particles/[^"]+\.vpcf)"')) {
            $key = $am.Groups[1].Value
            if ($codeOnly -notmatch "\b$([regex]::Escape($key))\b") {
                $unusedAssetFails++
                Add-Finding "FAIL" "L1_UNUSED_ASSET_FX" "VFX asset '$tblPrefix.ASSETS.$key' ('$($am.Groups[2].Value)') is defined/precached but NEVER instantiated in gameplay code" $rel
            }
        }
    }
}
if ($unusedAssetFails -eq 0) {
    Add-Finding "PASS" "L1_UNUSED_ASSET_FX" "All declared *.ASSETS.*Fx particles are instantiated in runtime code" "scripts/vscripts/"
}

# Dead-symbol check (strip comments & debug X.log lines so write-only / uncalled symbols are caught)
$runtimeLines = foreach ($lf in ($luaFiles | Where-Object { $_.Name -notmatch '^check_' })) {
    ($fileTexts[$lf.FullName] -split "`r?`n") | Where-Object { $_ -notmatch '^\s*--' -and $_ -notmatch 'X\.log\s*\(' }
}
$runtimeText = $runtimeLines -join "`n"
$deadChecks = @(
    @{ Symbol = "nextShell";          Hint = "Brewmaster G4 nextShell/SHELL_ORDER helper defined in support.lua but never called by R ability" },
    @{ Symbol = "rollBonusDmg";       Hint = "Earth Spirit rollBonusDmg assigned/logged but never read in damage calculation" },
    @{ Symbol = "hookParallelOffset"; Hint = "Pudge Junior hookParallelOffset configured but never applied" }
)
$deadFound = 0
foreach ($dc in $deadChecks) {
    $sym = $dc.Symbol
    $mcount = ([regex]::Matches($runtimeText, "\b$sym\b")).Count
    if ($mcount -eq 1 -or ($sym -eq "rollBonusDmg" -and $runtimeText -notmatch 'damage\s*=\s*[^,\r\n]*rollBonusDmg|[\+\*]\s*[^,\r\n]*rollBonusDmg')) {
        if ($mcount -gt 0) {
            $deadFound++
            Add-Finding "FAIL" "L1_DEAD_SYMBOL" "Unconsumed runtime symbol '$sym' ($mcount non-log occurrences): $($dc.Hint)" "scripts/vscripts/"
        }
    }
}
if ($deadFound -eq 0) {
    Add-Finding "PASS" "L1_DEAD_SYMBOLS" "Tracked gameplay symbols are actively consumed in runtime code" "scripts/vscripts/"
}

# ---------------------------------------------------------------------------
# L1.8 User-Build Boot Safety (Requirement #8: isolate optional test/self-test modules in Activate())
# ---------------------------------------------------------------------------
$bootFails = 0
if ($fileTexts.ContainsKey($agmPath)) {
    $agmLines = $fileTexts[$agmPath] -split "`r?`n"
    $inActivate = $false
    for ($li = 0; $li -lt $agmLines.Count; $li++) {
        $ln = $agmLines[$li]
        if ($ln -match '^\s*function\s+Activate\s*\(') { $inActivate = $true; continue }
        if ($inActivate -and $ln -match '^end\s*$') { $inActivate = $false; break }
        if ($inActivate) {
            if (($ln -match 'require\s*\(\s*"[^"]*(?:_test_tools|check_[^"]*)"\s*\)') -and ($ln -notmatch '\bpcall\b')) {
                $bootFails++
                Add-Finding "FAIL" "L1_BOOT_UNISOLATED_OPTIONAL" "Optional test/self-test module called in Activate() without pcall isolation (can block user-build startup!): $($ln.Trim())" "$(Get-RelPath $agmPath):$($li+1)"
            }
        }
    }
}
if ($bootFails -eq 0) {
    Add-Finding "PASS" "L1_BOOT_SAFETY" "Optional test/self-test modules in Activate() are isolated with pcall" "addon_game_mode.lua"
}

# ---------------------------------------------------------------------------
# L1.9 Recorded Author Ruling Guardrail — Elder Titan (R7_AUDIT_RECONCILIATION.md)
# ---------------------------------------------------------------------------
$etPath = Join-Path $Vscripts "winter\bosses\elder_titan.lua"
if ($fileTexts.ContainsKey($etPath)) {
    $etTxt = $fileTexts[$etPath]
    $splitterMatch = [regex]::Match($etTxt, 'function\s+[A-Za-z0-9_.:]*castEarthSplitter[\s\S]*?\nend')
    if ($splitterMatch.Success -and ($splitterMatch.Value -match 'collapseTile')) {
        Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "elder_titan.lua calls collapseTile inside castEarthSplitter, violating the recorded author ruling (only Astral Spirit Echo Stomp may temporarily destroy floor)" (Get-RelPath $etPath)
    } else {
        Add-Finding "PASS" "L1_AUTHOR_RULING_ET" "Elder Titan Earth Splitter does not destroy floor tiles" (Get-RelPath $etPath)
    }
}

# ---------------------------------------------------------------------------
# Output Summary
# ---------------------------------------------------------------------------
$fails = @($findings | Where-Object Severity -eq "FAIL")
$warns = @($findings | Where-Object Severity -eq "WARN")
$passes = @($findings | Where-Object Severity -eq "PASS")

if ($JsonSummary) {
    [PSCustomObject]@{
        Tier = "L1_STATIC"
        RepoRoot = $RepoRoot
        FailCount = $fails.Count
        WarnCount = $warns.Count
        PassCount = $passes.Count
        Findings = $findings
    } | ConvertTo-Json -Depth 5
} else {
    Write-Output "=== L1_STATIC Validator ($RepoRoot) ==="
    foreach ($f in $findings) {
        $loc = if ($f.Location) { " [$($f.Location)]" } else { "" }
        Write-Output ("[{0}] {1}{2}: {3}" -f $f.Severity, $f.RuleId, $loc, $f.Message)
    }
    Write-Output ("--- L1_STATIC Summary: {0} FAIL, {1} WARN, {2} PASS ---" -f $fails.Count, $warns.Count, $passes.Count)
}

if ($fails.Count -gt 0) { exit 1 }
exit 0
