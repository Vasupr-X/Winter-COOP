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
    [string]$JsonSummary = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $RepoRoot) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
} else {
    $RepoRoot = (Resolve-Path $RepoRoot).Path
}

$AddonRoot = [System.IO.Path]::Combine($RepoRoot, "files-mentioned-by-the-user-dota", "winter_coop", "game", "dota_addons", "winter_coop")
$NpcDir    = [System.IO.Path]::Combine($AddonRoot, "scripts", "npc")
$Vscripts  = [System.IO.Path]::Combine($AddonRoot, "scripts", "vscripts")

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
# Helper: Strip Lua comments while preserving strings and line numbers
# ---------------------------------------------------------------------------
function Remove-LuaComments([string]$Src) {
    if ([string]::IsNullOrEmpty($Src)) { return "" }
    $sb = New-Object System.Text.StringBuilder($Src.Length)
    $i = 0
    $n = $Src.Length
    while ($i -lt $n) {
        $ch = $Src[$i]
        if ($ch -eq '"' -or $ch -eq "'") {
            $q = $ch
            [void]$sb.Append($ch)
            $i++
            while ($i -lt $n) {
                $c = $Src[$i]
                [void]$sb.Append($c)
                if ($c -eq '\' -and ($i + 1) -lt $n) {
                    $i++
                    [void]$sb.Append($Src[$i])
                    $i++
                } elseif ($c -eq $q) {
                    $i++
                    break
                } else {
                    $i++
                }
            }
            continue
        }
        if ($ch -eq '[') {
            $m = [regex]::Match($Src.Substring($i), '^\[(=*)\[')
            if ($m.Success) {
                $closeTok = "]" + $m.Groups[1].Value + "]"
                $closeIdx = $Src.IndexOf($closeTok, $i + $m.Length, [System.StringComparison]::Ordinal)
                $stop = if ($closeIdx -ge 0) { $closeIdx + $closeTok.Length } else { $n }
                [void]$sb.Append($Src.Substring($i, $stop - $i))
                $i = $stop
                continue
            }
        }
        if ($ch -eq '-' -and ($i + 1) -lt $n -and $Src[$i + 1] -eq '-') {
            $m = [regex]::Match($Src.Substring($i), '^--\[(=*)\[')
            if ($m.Success) {
                $closeTok = "]" + $m.Groups[1].Value + "]"
                $closeIdx = $Src.IndexOf($closeTok, $i + $m.Length, [System.StringComparison]::Ordinal)
                $stop = if ($closeIdx -ge 0) { $closeIdx + $closeTok.Length } else { $n }
                for ($k = $i; $k -lt $stop; $k++) {
                    if ($Src[$k] -eq "`n") { [void]$sb.Append("`n") }
                    elseif ($Src[$k] -eq "`r") { [void]$sb.Append("`r") }
                    else { [void]$sb.Append(' ') }
                }
                $i = $stop
                continue
            }
            while ($i -lt $n -and $Src[$i] -ne "`n" -and $Src[$i] -ne "`r") {
                [void]$sb.Append(' ')
                $i++
            }
            continue
        }
        [void]$sb.Append($ch)
        $i++
    }
    return $sb.ToString()
}

function Get-LineNumber([string]$Text, [int]$Offset) {
    $line = 1
    for ($k = 0; $k -lt $Offset -and $k -lt $Text.Length; $k++) {
        if ($Text[$k] -eq "`n") { $line++ }
    }
    return $line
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
    if ($env:USERPROFILE) {
        $localCli = Join-Path $env:USERPROFILE "tools\luajit\bin\luajit-cli.exe"
        if (Test-Path $localCli) { return $localCli }
    }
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

$kvFiles = @(Get-ChildItem $NpcDir -Filter "*.txt" | Sort-Object Name)
$parsedKv = @{}
$kvErrorsBefore = @($findings | Where-Object { $_.Severity -eq "FAIL" }).Count
foreach ($f in $kvFiles) {
    $parsedKv[$f.Name] = Parse-ValveKV $f.FullName
}
if (@($findings | Where-Object { $_.Severity -eq "FAIL" }).Count -eq $kvErrorsBefore) {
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

$abErrorsBefore = @($findings | Where-Object { $_.Severity -eq "FAIL" }).Count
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
            $hasMana = @($mana -split '\s+' | Where-Object { $_ -match '^[0-9.]+$' -and [double]$_ -gt 0 }).Count -gt 0
            $hasCd   = @($cd   -split '\s+' | Where-Object { $_ -match '^[0-9.]+$' -and [double]$_ -gt 0 }).Count -gt 0
            if ($hasMana -or $hasCd) {
                Add-Finding "FAIL" "L1_KV_PASSIVE_ACTIVE_CONFLICT" "Ability '$abName' is DOTA_ABILITY_BEHAVIOR_PASSIVE but declares active ManaCost='$mana' / Cooldown='$cd' (uncastable by player!)" "${abRel}:$line"
            }
        }
    }
}
if (@($findings | Where-Object { $_.Severity -eq "FAIL" }).Count -eq $abErrorsBefore) {
    Add-Finding "PASS" "L1_KV_ABILITY_CONTRACT" "All custom abilities have valid ScriptFile paths and consistent PASSIVE/active KV flags" "npc_abilities_custom.txt"
}

# ---------------------------------------------------------------------------
# L1.3 Real Lua 5.1 / LuaJIT Syntax Verification
# ---------------------------------------------------------------------------
$luaFiles = @(Get-ChildItem $Vscripts -Recurse -Filter "*.lua" | Sort-Object FullName)
$luaBin = Resolve-LuaRuntime $LuaExe
if (-not $luaBin) {
    Add-Finding "WARN" "L1_LUA_SYNTAX" "No Lua 5.1 / LuaJIT binary found; syntax parsing skipped" ""
} else {
    $syntaxFails = 0
    $isLuajitCli = ($luaBin -match "luajit-cli\.exe$")
    $isLuac = ($luaBin -match "luac")
    foreach ($lf in $luaFiles) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $err = @()
        $parseRc = 0
        try {
            if ($isLuajitCli -or $isLuac) {
                $err = & $luaBin -p $lf.FullName 2>&1
            } else {
                # Standard lua5.1 / luajit via assert(loadfile(...))
                $escaped = $lf.FullName -replace '\\','\\\\'
                $err = & $luaBin -e "assert(loadfile('$escaped'))" 2>&1
            }
            $parseRc = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $prevEap
        }
        if ($parseRc -ne 0) {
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
# L1.5 Particle Double-Release Hazard Check (per-variable / per-callsite, comment-safe)
# ---------------------------------------------------------------------------
$doubleRelFails = 0
foreach ($lf in $luaFiles) {
    $rel = Get-RelPath $lf.FullName
    if ($rel -match 'check_.*\.lua$' -or $rel -match 'manager\.lua$') { continue }
    $clean = Remove-LuaComments $fileTexts[$lf.FullName]
    $trackMatches = [regex]::Matches($clean, ':trackParticle\s*\(\s*([^,\)\s]+)')
    if ($trackMatches.Count -eq 0) { continue }

    $trackedVars = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($tm in $trackMatches) {
        [void]$trackedVars.Add($tm.Groups[1].Value.Trim())
    }
    # Also capture table names that store tracked particle vars (e.g., teleFx[#teleFx+1]=fx)
    $trackedTables = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($tv in $trackedVars) {
        foreach ($am in [regex]::Matches($clean, '(\w+)\s*\[\s*[^\]]+\s*\]\s*=\s*' + [regex]::Escape($tv) + '\b')) {
            [void]$trackedTables.Add($am.Groups[1].Value)
        }
    }

    # Collect standalone helper functions wrapping ParticleManager:DestroyParticle(param, ...)
    $helperRanges = New-Object System.Collections.ArrayList
    $helperFns = @{}
    foreach ($hm in [regex]::Matches($clean, '(?m)^\s*local\s+function\s+(\w+)\s*\(\s*(\w+)\s*\)([\s\S]*?)^\s*end\s*$')) {
        $fnName = $hm.Groups[1].Value
        $paramName = $hm.Groups[2].Value
        $body = $hm.Groups[3].Value
        if ($body -match ('ParticleManager:DestroyParticle\s*\(\s*' + [regex]::Escape($paramName) + '\b')) {
            $helperFns[$fnName] = $true
            [void]$helperRanges.Add(@{ Start = $hm.Index; End = ($hm.Index + $hm.Length); Param = $paramName })
            # Verify no callsite of this helper passes a tracked variable or tracked particle table
            foreach ($cm in [regex]::Matches($clean, '\b' + [regex]::Escape($fnName) + '\s*\(\s*([^,\)\s]+)')) {
                $arg = $cm.Groups[1].Value.Trim()
                $argBase = ($arg -replace '\[.*$', '').Trim()
                if ($trackedVars.Contains($arg) -or $trackedTables.Contains($argBase)) {
                    $ln = Get-LineNumber $clean $cm.Index
                    $doubleRelFails++
                    Add-Finding "FAIL" "L1_PARTICLE_DOUBLE_RELEASE" "Tracked particle '$arg' passed to manual destroy helper '$fnName()' (risk of double-destroying recycled Source 2 particle IDs)" "${rel}:$ln"
                }
            }
        }
    }

    # Check every direct ParticleManager:DestroyParticle(arg, ...) callsite individually
    $lines = @($clean -split "`r?`n")
    foreach ($dm in [regex]::Matches($clean, 'ParticleManager:DestroyParticle\s*\(\s*([^,\)\s]+)')) {
        $arg = $dm.Groups[1].Value.Trim()
        $argBase = ($arg -replace '\[.*$', '').Trim()
        $pos = $dm.Index
        $inHelper = $false
        foreach ($hr in $helperRanges) {
            if ($pos -ge $hr.Start -and $pos -le $hr.End -and $arg -eq $hr.Param) {
                $inHelper = $true
                break
            }
        }
        if ($inHelper) { continue }
        # Only flag if this variable or table was tracked via :trackParticle()
        if (-not ($trackedVars.Contains($arg) -or $trackedTables.Contains($argBase))) { continue }

        $ln = Get-LineNumber $clean $pos
        # Require an explicit :untrackParticle(<same arg>) BEFORE this DestroyParticle in the same function block
        # (:releaseParticle does NOT guard a manual DestroyParticle — it destroys AND releases!)
        $funcStartLine = 0
        for ($k = $ln - 1; $k -ge 0; $k--) {
            if ($lines[$k] -match '^\s*(local\s+)?function\b') { $funcStartLine = $k; break }
        }
        $precedingLines = ($lines[$funcStartLine..($ln - 1)] -join "`n")
        $untrackPattern = ':untrackParticle\s*\(\s*' + [regex]::Escape($arg) + '\s*\)'
        if ($precedingLines -notmatch $untrackPattern) {
            $doubleRelFails++
            Add-Finding "FAIL" "L1_PARTICLE_DOUBLE_RELEASE" "Tracked particle '$arg' manually destroyed via ParticleManager:DestroyParticle($arg, ...) without a preceding :untrackParticle($arg) in the same function" "${rel}:$ln"
        }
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
    $lines = @($txt -split "`r?`n")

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
    $assetsMatch = [regex]::Match($txt, '(\w+)\.ASSETS\s*=\s*\{([\s\S]*?)\r?\n\}')
    if ($assetsMatch.Success) {
        $tblPrefix = $assetsMatch.Groups[1].Value
        $body = $assetsMatch.Groups[2].Value
        $codeOnly = $txt.Replace($assetsMatch.Value, "")
        $codeOnly = Remove-LuaComments $codeOnly
        $codeOnly = [regex]::Replace($codeOnly, 'function\s+[A-Za-z0-9_.:]*precache\s*\([\s\S]*?\r?\nend', '')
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
$runtimeLines = @(foreach ($lf in @($luaFiles | Where-Object { $_.Name -notmatch '^check_' })) {
    @($fileTexts[$lf.FullName] -split "`r?`n") | Where-Object { $_ -notmatch '^\s*--' -and $_ -notmatch 'X\.log\s*\(' }
})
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
    $agmClean = Remove-LuaComments $fileTexts[$agmPath]
    $agmLines = @($agmClean -split "`r?`n")
    $inActivate = $false
    $optionalTables = New-Object 'System.Collections.Generic.HashSet[string]'
    $activeLoopVars = New-Object 'System.Collections.Generic.List[object]'
    $blockDepth = 0
    for ($li = 0; $li -lt $agmLines.Count; $li++) {
        $ln = $agmLines[$li]
        if (-not $inActivate) {
            if ($ln -match '^\s*function\s+Activate\s*\(') {
                $inActivate = $true
                $blockDepth = 1
            }
            continue
        }
        # Track local tables containing optional _test_tools / check_ module names
        $tblAssign = [regex]::Match($ln, '\blocal\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\{([^}]*)\}')
        if ($tblAssign.Success -and $tblAssign.Groups[2].Value -match '(?:_test_tools|check_)') {
            [void]$optionalTables.Add($tblAssign.Groups[1].Value)
        }
        # Detect inline or table-driven loops iterating over optional provider/check modules
        $loopStart = [regex]::Match($ln, '\bfor\s+(?:[A-Za-z_][A-Za-z0-9_]*\s*,\s*)?([A-Za-z_][A-Za-z0-9_]*)\s+in\s+(?:i?pairs)\s*\(\s*([^)]+)\)')
        if ($loopStart.Success) {
            $iterVar = $loopStart.Groups[1].Value
            $iterExpr = $loopStart.Groups[2].Value.Trim()
            $isOptLoop = ($iterExpr -match '(?:_test_tools|check_)') -or $optionalTables.Contains($iterExpr)
            if ($isOptLoop) {
                [void]$activeLoopVars.Add(@{ Var = $iterVar; Depth = ($blockDepth + 1) })
            }
        }
        # Check direct literal require("..._test_tools|check_...") without pcall
        if (($ln -match 'require\s*\(\s*["''][^"'']*(?:_test_tools|check_[^"'']*)["'']\s*\)') -and ($ln -notmatch '\bpcall\b')) {
            $bootFails++
            Add-Finding "FAIL" "L1_BOOT_UNISOLATED_OPTIONAL" "Optional test/self-test module called in Activate() without pcall isolation (can block user-build startup!): $($ln.Trim())" "$(Get-RelPath $agmPath):$($li+1)"
        }
        # Check loop-variable require(var) over optional provider/check modules without pcall
        foreach ($lv in $activeLoopVars) {
            $reqVarPat = '\brequire\s*\(\s*' + [regex]::Escape($lv.Var) + '\s*\)'
            if (($ln -match $reqVarPat) -and ($ln -notmatch '\bpcall\b')) {
                $bootFails++
                Add-Finding "FAIL" "L1_BOOT_UNISOLATED_OPTIONAL" "Optional test/self-test module variable '$($lv.Var)' required in Activate() loop without pcall isolation: $($ln.Trim())" "$(Get-RelPath $agmPath):$($li+1)"
            }
        }
        # Maintain simple block depth (ignore 'do' paired with for/while on same line)
        $lineForDepth = [regex]::Replace($ln, '(["''])(?:\\.|(?!\1).)*\1', '""')
        $opens = ([regex]::Matches($lineForDepth, '\b(function|if|for|while|repeat)\b')).Count
        $closes = ([regex]::Matches($lineForDepth, '\b(end|until)\b')).Count
        $blockDepth += ($opens - $closes)
        for ($ai = $activeLoopVars.Count - 1; $ai -ge 0; $ai--) {
            if ($blockDepth -lt $activeLoopVars[$ai].Depth) {
                $activeLoopVars.RemoveAt($ai)
            }
        }
        if ($blockDepth -le 0) {
            $inActivate = $false
            break
        }
    }
}
if ($bootFails -eq 0) {
    Add-Finding "PASS" "L1_BOOT_SAFETY" "Optional test/self-test modules in Activate() are isolated with pcall" "addon_game_mode.lua"
}

# ---------------------------------------------------------------------------
# L1.9 Recorded Author Ruling Guardrail — Elder Titan (R7_AUDIT_RECONCILIATION.md) — FAIL-CLOSED
# ---------------------------------------------------------------------------
$etPath = [System.IO.Path]::Combine($Vscripts, "winter", "bosses", "elder_titan.lua")
$splitterPath = [System.IO.Path]::Combine($Vscripts, "winter", "bosses", "titan_splitter.lua")
$etRulingFails = 0
$forbiddenFloorPattern = '\b(collapseTile|setUnavailableZone)\b|\b[Ff]loor\.drop\b'

if (-not $fileTexts.ContainsKey($etPath)) {
    $etRulingFails++
    Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "Missing required Elder Titan anchor file 'winter/bosses/elder_titan.lua' (fail-closed guard)" "scripts/vscripts/winter/bosses/elder_titan.lua"
} else {
    $etClean = Remove-LuaComments $fileTexts[$etPath]
    $splitterMatch = [regex]::Match($etClean, 'function\s+[A-Za-z0-9_.:]*castEarthSplitter\s*\([\s\S]*?\r?\nend\b')
    if (-not $splitterMatch.Success) {
        $etRulingFails++
        Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "Missing required anchor function 'castEarthSplitter' in elder_titan.lua (fail-closed guard)" (Get-RelPath $etPath)
    } elseif ($splitterMatch.Value -match $forbiddenFloorPattern) {
        $etRulingFails++
        Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "elder_titan.lua calls forbidden floor-destruction API '$($Matches[0])' inside castEarthSplitter, violating the recorded author ruling (only Astral Spirit Echo Stomp may temporarily destroy floor)" (Get-RelPath $etPath)
    }
}

if (-not $fileTexts.ContainsKey($splitterPath)) {
    $etRulingFails++
    Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "Missing required Elder Titan splitter anchor file 'winter/bosses/titan_splitter.lua' (fail-closed guard)" "scripts/vscripts/winter/bosses/titan_splitter.lua"
} else {
    $spClean = Remove-LuaComments $fileTexts[$splitterPath]
    $spHit = [regex]::Match($spClean, $forbiddenFloorPattern)
    if ($spHit.Success) {
        $hitLine = Get-LineNumber $spClean $spHit.Index
        $etRulingFails++
        Add-Finding "FAIL" "L1_AUTHOR_RULING_ET" "titan_splitter.lua calls forbidden floor-destruction API '$($spHit.Value)', violating the recorded author ruling (only Astral Spirit Echo Stomp may temporarily destroy floor)" "$(Get-RelPath $splitterPath):$hitLine"
    }
}

if ($etRulingFails -eq 0) {
    Add-Finding "PASS" "L1_AUTHOR_RULING_ET" "Elder Titan Earth Splitter (elder_titan.lua + titan_splitter.lua) verified present and free of floor-destruction calls" "winter/bosses/{elder_titan,titan_splitter}.lua"
}

# ---------------------------------------------------------------------------
# L1.10 Hero Native Wearables Guard (npc_heroes_custom.txt) & Creature AttachWearables ItemDefs
# ---------------------------------------------------------------------------
$heroesFails = 0
if ($parsedKv.ContainsKey("npc_heroes_custom.txt") -and $parsedKv["npc_heroes_custom.txt"] -and $parsedKv["npc_heroes_custom.txt"].Contains("DOTAHeroes")) {
    $heroesRel = Get-RelPath (Join-Path $NpcDir "npc_heroes_custom.txt")
    $heroesBlock = $parsedKv["npc_heroes_custom.txt"]["DOTAHeroes"].Value
    foreach ($heroName in $heroesBlock.Keys) {
        if ($heroName -eq "Version") { continue }
        $hEntry = $heroesBlock[$heroName]
        if (-not $hEntry.IsBlock) { continue }
        if ($hEntry.Value.Contains("DisableWearables")) {
            $dw = $hEntry.Value["DisableWearables"]
            if ($dw.Value.Trim() -eq "1") {
                $heroesFails++
                Add-Finding "FAIL" "L1_HERO_DISABLE_WEARABLES" "Hero '$heroName' sets DisableWearables '1' (strips native Valve wearables, Arcanas, Personas, and portraits!)" "${heroesRel}:$($dw.Line)"
            }
        }
    }
    if ($heroesFails -eq 0) {
        Add-Finding "PASS" "L1_HERO_DISABLE_WEARABLES" "No hero in npc_heroes_custom.txt sets DisableWearables '1'" "npc_heroes_custom.txt"
    }
}

$wearableCacheInfo = $null
$vpkCacheDir = [System.IO.Path]::Combine($RepoRoot, "local_vpk_cache", "auto-7052-v2")
if (-not (Test-Path $vpkCacheDir)) {
    $parentDir = Split-Path -Parent $RepoRoot
    if ($parentDir -and (Split-Path -Leaf $parentDir) -eq ".worktrees") {
        $mainRepo = Split-Path -Parent $parentDir
        $candidate = [System.IO.Path]::Combine($mainRepo, "local_vpk_cache", "auto-7052-v2")
        if (Test-Path $candidate) { $vpkCacheDir = $candidate }
    }
}
$itemsSubsetPath = Join-Path $vpkCacheDir "items_subset.json"
$vpkPathsPath = Join-Path $vpkCacheDir "vpk_paths.txt"
if ((Test-Path $itemsSubsetPath) -and (Test-Path $vpkPathsPath)) {
    if ($parsedKv.ContainsKey("npc_units_custom.txt") -and $parsedKv["npc_units_custom.txt"] -and $parsedKv["npc_units_custom.txt"].Contains("DOTAUnits")) {
        $unitsRel = Get-RelPath (Join-Path $NpcDir "npc_units_custom.txt")
        $itemsJson = [System.IO.File]::ReadAllText($itemsSubsetPath) | ConvertFrom-Json
        $itemMap = @{}
        foreach ($itemEntry in $itemsJson.entries) {
            if ($null -ne $itemEntry.item_def) {
                $itemMap[[string]$itemEntry.item_def] = $itemEntry
            }
        }
        $vpkSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($vpkLine in [System.IO.File]::ReadLines($vpkPathsPath)) {
            $trimmed = $vpkLine.Trim()
            if ($trimmed) { [void]$vpkSet.Add($trimmed) }
        }
        $unitDefFails = 0
        $checkedDefs = 0
        $unitsBlock = $parsedKv["npc_units_custom.txt"]["DOTAUnits"].Value
        foreach ($uName in $unitsBlock.Keys) {
            if ($uName -eq "Version") { continue }
            $uEntry = $unitsBlock[$uName]
            if (-not $uEntry.IsBlock -or -not $uEntry.Value.Contains("Creature")) { continue }
            $creatureEntry = $uEntry.Value["Creature"]
            if (-not $creatureEntry.IsBlock -or -not $creatureEntry.Value.Contains("AttachWearables")) { continue }
            $awEntry = $creatureEntry.Value["AttachWearables"]
            if (-not $awEntry.IsBlock) { continue }
            foreach ($wKey in $awEntry.Value.Keys) {
                $wEntry = $awEntry.Value[$wKey]
                if (-not $wEntry.IsBlock -or -not $wEntry.Value.Contains("ItemDef")) { continue }
                $idNode = $wEntry.Value["ItemDef"]
                $itemDefId = $idNode.Value.Trim()
                $checkedDefs++
                if (-not $itemMap.ContainsKey($itemDefId)) {
                    $unitDefFails++
                    Add-Finding "FAIL" "L1_UNIT_WEARABLE_ITEMDEF" "Unit '$uName' $wKey references ItemDef '$itemDefId' missing from items_subset.json" "${unitsRel}:$($idNode.Line)"
                } else {
                    $mp = $itemMap[$itemDefId].model_player
                    if ([string]::IsNullOrWhiteSpace($mp)) {
                        $unitDefFails++
                        Add-Finding "FAIL" "L1_UNIT_WEARABLE_ITEMDEF" "Unit '$uName' $wKey ItemDef '$itemDefId' has empty model_player in items_subset.json" "${unitsRel}:$($idNode.Line)"
                    } elseif (-not $vpkSet.Contains($mp)) {
                        $unitDefFails++
                        Add-Finding "FAIL" "L1_UNIT_WEARABLE_ITEMDEF" "Unit '$uName' $wKey ItemDef '$itemDefId' model_player '$mp' missing from vpk_paths.txt" "${unitsRel}:$($idNode.Line)"
                    }
                }
            }
        }
        if ($unitDefFails -eq 0) {
            Add-Finding "PASS" "L1_UNIT_WEARABLE_ITEMDEF" "All $checkedDefs Creature.AttachWearables ItemDefs verified in items_subset.json and vpk_paths.txt" "npc_units_custom.txt"
        }
    }
} else {
    $wearableCacheInfo = "[INFO] L1_UNIT_WEARABLE_ITEMDEF [npc_units_custom.txt]: Skipped (local_vpk_cache/auto-7052-v2/{items_subset.json,vpk_paths.txt} absent)"
}

# ---------------------------------------------------------------------------
# Output Summary
# ---------------------------------------------------------------------------
$fails = @($findings | Where-Object { $_.Severity -eq "FAIL" })
$warns = @($findings | Where-Object { $_.Severity -eq "WARN" })
$passes = @($findings | Where-Object { $_.Severity -eq "PASS" })

Write-Output "=== L1_STATIC Validator ($RepoRoot) ==="
foreach ($f in $findings) {
    $loc = if ($f.Location) { " [$($f.Location)]" } else { "" }
    Write-Output ("[{0}] {1}{2}: {3}" -f $f.Severity, $f.RuleId, $loc, $f.Message)
}
if ($wearableCacheInfo) { Write-Output $wearableCacheInfo }
Write-Output ("--- L1_STATIC Summary: {0} FAIL, {1} WARN, {2} PASS ---" -f $fails.Count, $warns.Count, $passes.Count)

if ($JsonSummary) {
    $outFindings = @($findings | ForEach-Object {
        [ordered]@{
            severity = $_.Severity
            ruleId   = $_.RuleId
            location = $_.Location
            message  = $_.Message
        }
    })
    $payload = [ordered]@{
        l1_pass  = $passes.Count
        l1_fail  = $fails.Count
        l1_warn  = $warns.Count
        l2_pass  = 0
        l2_fail  = 0
        findings = $outFindings
    }
    $jsonDir = Split-Path -Parent $JsonSummary
    if ($jsonDir -and -not (Test-Path $jsonDir)) {
        New-Item -ItemType Directory -Path $jsonDir -Force | Out-Null
    }
    $jsonText = $payload | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText($JsonSummary, $jsonText, (New-Object System.Text.UTF8Encoding($false)))
}

if ($fails.Count -gt 0) { exit 1 }
exit 0
