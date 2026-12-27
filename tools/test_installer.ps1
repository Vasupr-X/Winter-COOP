<#
.SYNOPSIS
    Regression test harness for tools/install_local.ps1 and tools/process_handoff.ps1.
.DESCRIPTION
    Exercises isolated %TEMP% synthetic Dota installations to prove:
      1. Atomic install + SHA-256 verification + COMMITTED journal & external ledger.
      2. Corrupt applied_ledger.json mid-transaction rolls back cleanly and preserves
         the pre-existing live addon byte-for-byte (never deletes live addon!).
      3. Crash recovery of SWAPPED state WITH __prev_ restores original addon cleanly.
      4. Crash recovery of SWAPPED state WITHOUT __prev_ (when existed_before=true)
         refuses to falsely claim ROLLED_BACK and fails fast (exit != 0).
      5. Guard 4 idempotency skip on repeat install and reinstall when live folder deleted.
      6. Strict JSON schema rejection of unknown keys (e.g. "command": "calc.exe")
         in tools/process_handoff.ps1.
    Never modifies the repository or real Dota 2 installation. PowerShell 5.1 compatible.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
$installScript = Join-Path $PSScriptRoot "install_local.ps1"
$handoffScript = Join-Path $PSScriptRoot "process_handoff.ps1"
$buildScript = Join-Path $PSScriptRoot "build_local_artifacts.ps1"
$genHandoffScript = Join-Path $PSScriptRoot "gen_handoff.ps1"
$verifyGeomScript = Join-Path $PSScriptRoot "verify_vmap_geometry.ps1"
$contractScript = Join-Path $PSScriptRoot "local_build_contract.ps1"
$psExe = (Get-Command "powershell.exe").Source

$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("wc_inst_test_" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
$fakeRepo = Join-Path $tmpRoot "repo"
$fakeDota = Join-Path $tmpRoot "dota_root"
$backupRoot = Join-Path $tmpRoot "backups"
$script:passCount = 0
$script:failCount = 0

function Assert-Test([bool]$Cond, [string]$Name, [string]$Detail) {
    if ($Cond) {
        $script:passCount++
        Write-Output "[PASS] ${Name}: $Detail"
    } else {
        $script:failCount++
        Write-Output "[FAIL] ${Name}: $Detail"
    }
}

function Run-Ps([string[]]$ArgsList, [int]$TimeoutMs = 60000) {
    $effectiveArgs = @($ArgsList)
    if ($effectiveArgs -notcontains "-NonInteractive") {
        $effectiveArgs = @("-NonInteractive") + $effectiveArgs
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $psExe
    $psi.Arguments = ($effectiveArgs | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutMs)) {
        try { $p.Kill() } catch {}
        throw "Run-Ps timed out after ${TimeoutMs}ms: $($effectiveArgs -join ' ')"
    }
    $out = $outTask.GetAwaiter().GetResult()
    $err = $errTask.GetAwaiter().GetResult()
    return @{ exit_code = $p.ExitCode; stdout = $out; stderr = $err }
}

function Run-Git([string]$RepoDir, [string[]]$GitArgs, [int]$TimeoutMs = 60000) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = (Get-Command "git").Source
    $allArgs = @("-C", $RepoDir) + $GitArgs
    $psi.Arguments = ($allArgs | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutMs)) {
        try { $p.Kill() } catch {}
        throw "Run-Git timed out after ${TimeoutMs}ms: git $($GitArgs -join ' ')"
    }
    $out = $outTask.GetAwaiter().GetResult()
    $err = $errTask.GetAwaiter().GetResult()
    if ($p.ExitCode -ne 0) { throw "git $($GitArgs -join ' ') failed ($($p.ExitCode)): $err" }
    return $out.Trim()
}

function Write-Utf8([string]$Path, [string]$Text) {
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

function New-SyntheticMeshBlock(
    [double]$X0, [double]$X1, [double]$Y0, [double]$Y1, [double]$Z0, [double]$Z1,
    [string[]]$Materials,
    [double]$OriginOffsetX = 0.0
) {
    $ox = (($X0 + $X1) / 2.0) + $OriginOffsetX
    $oy = ($Y0 + $Y1) / 2.0
    $oz = ($Z0 + $Z1) / 2.0
    $hx = ($X1 - $X0) / 2.0
    $hy = ($Y1 - $Y0) / 2.0
    $hz = ($Z1 - $Z0) / 2.0
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $fmt = { param($n) $n.ToString("0.###", $inv) }
    $matLines = ($Materials | ForEach-Object { "`t`t`t`t`t`t`"$_`"" }) -join ",`n"
    $verts = @(
        "$(& $fmt (-$hx)) $(& $fmt (-$hy)) $(& $fmt $hz)",
        "$(& $fmt $hx) $(& $fmt (-$hy)) $(& $fmt $hz)",
        "$(& $fmt (-$hx)) $(& $fmt $hy) $(& $fmt $hz)",
        "$(& $fmt $hx) $(& $fmt (-$hy)) $(& $fmt (-$hz))",
        "$(& $fmt (-$hx)) $(& $fmt $hy) $(& $fmt (-$hz))",
        "$(& $fmt $hx) $(& $fmt $hy) $(& $fmt (-$hz))",
        "$(& $fmt $hx) $(& $fmt $hy) $(& $fmt $hz)",
        "$(& $fmt (-$hx)) $(& $fmt (-$hy)) $(& $fmt (-$hz))"
    )
    $vertLines = ($verts | ForEach-Object { "`t`t`t`t`t`t`t`"$_`"" }) -join ",`n"
    return @"
"CMapMesh"
{
	"origin" "vector3" "$(& $fmt $ox) $(& $fmt $oy) $(& $fmt $oz)"
	"angles" "qangle" "0 0 0"
	"scales" "vector3" "1 1 1"
	"meshData" "CDmePolygonMesh"
	{
		"materials" "string_array"
		[
$matLines
		]
		"vertexData" "CDmePolygonMeshDataArray"
		{
			"streams" "element_array"
			[
				"CDmePolygonMeshDataStream"
				{
					"name" "string" "position:0"
					"data" "vector3_array"
					[
$vertLines
					]
				}
			]
		}
	}
}
"@
}

function New-SyntheticVmapText(
    [string]$Profile,
    [switch]$OmitSnowBacking,
    [double]$SnowBackingMaxZ = -129.0,
    [string]$TileScales = "1 1 1",
    [string]$TileAngles = "0 0 0",
    [double]$ShiftFirstTileMeshX = 0.0,
    [switch]$OmitAbyssWall
) {
    $isEnlarged = ($Profile -eq "enlarged_9000")
    $isInner3840 = ($Profile -eq "inner_3840")
    $isInner = ($Profile -eq "inner_5280")
    $hasRimAndAbyss = ($isEnlarged -or $isInner -or $isInner3840)
    $GMin = if ($isInner3840) { 0 } elseif ($isEnlarged) { -3 } elseif ($isInner) { -5 } else { -2 }
    $GMax = if ($isInner3840) { 7 } elseif ($isEnlarged) { 3 } elseif ($isInner) { 5 } else { 2 }
    $CenterIdx = ($GMin + $GMax) * 0.5
    $Count = $GMax - $GMin + 1
    $T = if ($isEnlarged) { 1216 } else { 480 }
    $H = $T / 2
    $C = if ($isEnlarged) { 4500 } elseif ($isInner3840) { 2160 } elseif ($isInner) { 2880 } else { 3000 }
    $A = $Count * $H
    $W = $A + 64
    $wb = if ($isEnlarged) { 7800 } elseif ($isInner -or $isInner3840) { 6144 } else { 6200 }
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $blocks = New-Object System.Collections.Generic.List[string]

    if ($hasRimAndAbyss) {
        foreach ($rb in @(@(-$C, -$A, -$C, $C), @($A, $C, -$C, $C), @(-$A, $A, -$C, -$A), @(-$A, $A, $A, $C))) {
            if (-not $OmitSnowBacking) {
                $blocks.Add((New-SyntheticMeshBlock $rb[0] $rb[1] $rb[2] $rb[3] -288 $SnowBackingMaxZ @("materials/blends/mod_radiant_snow_default_001.vmat")))
            }
            $blocks.Add((New-SyntheticMeshBlock $rb[0] $rb[1] $rb[2] $rb[3] -288 -128 @("materials/blends/mod_dire_rockwall_000.vmat", "materials/wc_frost/court.vmat")))
        }
        $blocks.Add((New-SyntheticMeshBlock (-$A) $A (-$A) $A -131 -129 @("materials/tools/dota_nav_walkable.vmat")))
        $abyssWalls = @(@(-$W, -$A, -$W, $W), @($A, $W, -$W, $W), @(-$A, $A, -$W, -$A), @(-$A, $A, $A, $W))
        for ($wi = 0; $wi -lt $abyssWalls.Count; $wi++) {
            if ($OmitAbyssWall -and $wi -eq 0) { continue }
            $ab = $abyssWalls[$wi]
            $blocks.Add((New-SyntheticMeshBlock $ab[0] $ab[1] $ab[2] $ab[3] -2048 -288 @("materials/models/solids/black.vmat")))
        }
        $blocks.Add((New-SyntheticMeshBlock (-$W) $W (-$W) $W -2112 -2048 @("materials/models/solids/black.vmat")))
    } else {
        $blocks.Add((New-SyntheticMeshBlock (-$A) $A (-$A) $A -131 -129 @("materials/tools/dota_nav_walkable.vmat")))
        $blocks.Add((New-SyntheticMeshBlock (-$C) (-$A) (-$C) $C -288 -129 @("materials/blends/mod_radiant_snow_default_001.vmat")))
    }

    for ($i = $GMin; $i -le $GMax; $i++) {
        for ($j = $GMin; $j -le $GMax; $j++) {
            $x = ($i - $CenterIdx) * $T
            $y = ($j - $CenterIdx) * $T
            $shiftX = if ($i -eq $GMin -and $j -eq $GMin) { $ShiftFirstTileMeshX } else { 0.0 }
            $mesh = New-SyntheticMeshBlock ($x - $H) ($x + $H) ($y - $H) ($y + $H) -208 -128 @("materials/blends/stone_path001_winter.vmat", "materials/wc_frost/court.vmat") -OriginOffsetX $shiftX
            $blocks.Add(@"
"CMapEntity"
{
	"origin" "vector3" "$($x.ToString($inv)) $($y.ToString($inv)) -168"
	"angles" "qangle" "$TileAngles"
	"scales" "vector3" "$TileScales"
	"children" "element_array"
	[
$mesh
	]
	"entity_properties" "EditGameClassProps"
	{
		"classname" "string" "func_brush"
		"targetname" "string" "et_tile_${i}_${j}"
	}
}
"@)
        }
    }

    $blocks.Add(@"
"CMapEntity"
{
	"origin" "vector3" "0 0 256"
	"children" "element_array"
	[
	]
	"entity_properties" "EditGameClassProps"
	{
		"classname" "string" "world_bounds"
"min" "string" "-$wb -$wb 0"
"max" "string" "$wb $wb 0"
	}
}
"@)
    return ($blocks -join ",`n") + "`n"
}

function New-SyntheticOverviewTxt([string]$Profile) {
    if ($Profile -eq "inner_3840" -or $Profile -eq "inner_5280") {
        return "`"winter_coliseum`"`n{`n    `"material`" `"materials/overviews/winter_coliseum.vmat`"`n    `"pos_x`" `"-6144`"`n    `"pos_y`" `"6144`"`n    `"scale`" `"12.0`"`n}`n"
    }
    if ($Profile -eq "enlarged_9000") {
        return "`"winter_coliseum`"`n{`n    `"material`" `"materials/overviews/winter_coliseum.vmat`"`n    `"pos_x`" `"-7800`"`n    `"pos_y`" `"7800`"`n    `"scale`" `"15.234375`"`n}`n"
    }
    return "`"winter_coliseum`"`n{`n    `"material`" `"materials/overviews/winter_coliseum.vmat`"`n    `"pos_x`" `"-6200`"`n    `"pos_y`" `"6200`"`n    `"scale`" `"12.109375`"`n}`n"
}

function Seed-ProvenanceRepo([string]$Dir, [string]$Profile = "enlarged_9000") {
    $base = Join-Path $Dir "files-mentioned-by-the-user-dota\winter_coop"
    $mg = Join-Path $base "map-generator"
    $content = Join-Path $base "content\dota_addons\winter_coop"
    $game = Join-Path $base "game\dota_addons\winter_coop"

    # Seed map-generator inputs
    foreach ($f in @("build.cjs", "mesh.txt", "mats.txt", "header.txt", "footer.txt", "global-light.txt", "dota-lighting.txt", "world-bounds.txt", "frost.cjs", "overview.cjs")) {
        Write-Utf8 (Join-Path $mg $f) "// seed $f`n"
    }
    # Seed reviewed Lua, KV, Panorama sources
    Write-Utf8 (Join-Path $game "scripts\vscripts\addon_game_mode.lua") "-- PROV LUA V1`n"
    Write-Utf8 (Join-Path $game "scripts\npc\npc_units_custom.txt") "`"DOTAUnits`" { }`n"
    Write-Utf8 (Join-Path $game "addoninfo.txt") "`"AddonInfo`" { }`n"
    Write-Utf8 (Join-Path $game "resource\addon_russian.txt") "`"lang`" { }`n"
    Write-Utf8 (Join-Path $game "resource\overviews\winter_coliseum.txt") (New-SyntheticOverviewTxt $Profile)
    Write-Utf8 (Join-Path $content "maps\winter_coliseum.vmap") (New-SyntheticVmapText $Profile)
    Write-Utf8 (Join-Path $content "materials\wc_frost\court.tga") "TGA_COURT_SEED"
    Write-Utf8 (Join-Path $content "materials\wc_frost\court.vmat") "Layer0`n{`n`tF_SPECULAR `"1`"`n`tTextureColor `"materials/wc_frost/court.tga`"`n}`n"
    Write-Utf8 (Join-Path $content "materials\overviews\winter_coliseum.tga") "TGA_OV_SEED"
    Write-Utf8 (Join-Path $content "materials\overviews\winter_coliseum.vmat") "Layer0 {}`n"
    Write-Utf8 (Join-Path $content "panorama\layout\custom_game\custom_ui_manifest.xml") "<root />`n"
    Write-Utf8 (Join-Path $content "panorama\layout\custom_game\winter.xml") "<root />`n"
    Write-Utf8 (Join-Path $content "panorama\scripts\custom_game\winter.js") "// panorama v1`n"
    Write-Utf8 (Join-Path $content "panorama\styles\custom_game\winter.css") "/* css v1 */`n"
    # Seed prior compiled outputs including obsolete .vtex_c to test replacement!
    Write-Utf8 (Join-Path $game "maps\winter_coliseum.vpk") "OLD_VPK_V0"
    Write-Utf8 (Join-Path $game "materials\wc_frost\court.vmat_c") "OLD_COURT_VMAT_C"
    Write-Utf8 (Join-Path $game "materials\wc_frost\court_tga_00000000.vtex_c") "OLD_COURT_VTEX"
    Write-Utf8 (Join-Path $game "materials\wc_frost\court_vmat_g_tspecular_00000000.vtex_c") "OLD_COURT_SPECULAR_VTEX"
    Write-Utf8 (Join-Path $game "materials\overviews\winter_coliseum.vmat_c") "OLD_OV_VMAT_C"
    Write-Utf8 (Join-Path $game "materials\overviews\winter_coliseum_tga_00000001.vtex_c") "OLD_OV_VTEX"
    Write-Utf8 (Join-Path $game "panorama\layout\custom_game\custom_ui_manifest.vxml_c") "OLD_MANIFEST_VXML"
    Write-Utf8 (Join-Path $game "panorama\layout\custom_game\winter.vxml_c") "OLD_WINTER_VXML"
    Write-Utf8 (Join-Path $game "panorama\scripts\custom_game\winter.vjs_c") "OLD_WINTER_VJS"
    Write-Utf8 (Join-Path $game "panorama\styles\custom_game\winter.vcss_c") "OLD_WINTER_VCSS"

    # Copy real tool scripts + stub run_validators.ps1 so process_handoff.ps1 runs end-to-end inside $Dir
    $tDir = Join-Path $Dir "tools"
    New-Item -ItemType Directory -Path $tDir -Force | Out-Null
    foreach ($ts in @("local_build_contract.ps1", "verify_vmap_geometry.ps1", "build_local_artifacts.ps1", "process_handoff.ps1", "install_local.ps1")) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $ts) -Destination (Join-Path $tDir $ts) -Force
    }
    Write-Utf8 (Join-Path $tDir "run_validators.ps1") "param([string]`$RepoRoot = '')`nWrite-Output '[PASS] Stub validators OK'`nexit 0`n"
    Write-Utf8 (Join-Path $Dir ".gitignore") "*.tmp`n"
    Write-Utf8 (Join-Path $Dir ".gitattributes") "* text=auto`n"

    $null = Run-Git $Dir @("init", "-b", "dev/r7-trunk")
    $null = Run-Git $Dir @("config", "core.autocrlf", "false")
    $null = Run-Git $Dir @("config", "user.email", "test@example.com")
    $null = Run-Git $Dir @("config", "user.name", "Test")
    $null = Run-Git $Dir @("add", "-A")
    $null = Run-Git $Dir @("commit", "-m", "seed provenance repo")
    $sha = Run-Git $Dir @("rev-parse", "HEAD")
    $tree = Run-Git $Dir @("rev-parse", "HEAD^{tree}")

    $reqObj = [ordered]@{
        schema_version = 1; req_id = "prov-pkg61"; branch = "dev/r7-trunk"; slice = "pkg61-test"
        include_content = $true; vmap_changed = $true; expected_vpk_sha256 = ""
        playtest_card = "test"; l3_tasks = @(); created_utc = "2026-12-26T00:00:00Z"
    }
    $revObj = [ordered]@{
        schema_version = 1; req_id = "prov-pkg61"; base_ref = "dev/r7-trunk"
        reviewed_commit_sha = $sha; reviewed_tree_sha = $tree; verdict = "APPROVE_FOR_PLAYTEST"
        reviewer_model = "claude-opus-5-5-high"; review_family = "CROSS_FAMILY_CLAUDE"
        attempts = 1; validators_exit = 0; timestamp_utc = "2026-12-26T00:00:00Z"
        summary_path = "handoff/reviews/prov-pkg61.md"
    }
    Write-Utf8 (Join-Path $Dir "handoff\requests\prov-pkg61.json") (($reqObj | ConvertTo-Json -Depth 6) + "`n")
    Write-Utf8 (Join-Path $Dir "handoff\reviews\prov-pkg61.json") (($revObj | ConvertTo-Json -Depth 6) + "`n")
    $null = Run-Git $Dir @("add", "handoff/")
    $null = Run-Git $Dir @("commit", "-m", "add handoff request and review")
    return @{
        sha = $sha
        tree = $tree
        req_file = (Join-Path $Dir "handoff\requests\prov-pkg61.json")
        rev_file = (Join-Path $Dir "handoff\reviews\prov-pkg61.json")
        manifest_file = (Join-Path $Dir "handoff\builds\prov-pkg61.build.json")
        game_dir = $game
        content_dir = $content
        mg_dir = $mg
    }
}

function Seed-FakeDotaRoot([string]$DotaDir) {
    $gameDota = Join-Path $DotaDir "game\dota"
    New-Item -ItemType Directory -Path $gameDota -Force | Out-Null
    Write-Utf8 (Join-Path $gameDota "gameinfo.gi") "`"GameInfo`"`n{`n    game `"Dota 2`"`n}`n"
    New-Item -ItemType Directory -Path (Join-Path $DotaDir "game\dota_addons") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $DotaDir "content\dota_addons") -Force | Out-Null
}

function Write-SyntheticCompilerStub([string]$Dir, [switch]$FailMode, [string]$CallLogPath = "", [switch]$OmitSpecular) {
    $stubPs = Join-Path $Dir "stub_compiler.ps1"
    $stubCmd = Join-Path $Dir "stub_compiler.cmd"
    $logLine = if ([string]::IsNullOrWhiteSpace($CallLogPath)) { "" } else {
        "[System.IO.File]::AppendAllText('$($CallLogPath.Replace("'", "''"))', (`$args -join ' ') + `"`n`", (New-Object System.Text.UTF8Encoding(`$false)))`r`n"
    }
    $specLine = if ($OmitSpecular) { "" } else { "        Put `"materials\wc_frost\court_vmat_g_tspecular_99aabbcc.vtex_c`" `"COMPILED_COURT_SPECULAR_VTEX_V2`"`r`n" }
    if ($FailMode) {
        Write-Utf8 $stubPs ($logLine + "Write-Output '[STUB] Forced compile failure'`nexit 2`n")
    } else {
        $body = @'
$gameDir = ""
$addonName = ""
$inPath = ""
$hasF = $false
$hasNoAssetBuild = $false
for ($i = 0; $i -lt $args.Count; $i++) {
    $tok = [string]$args[$i]
    if ($tok -eq "-game" -and ($i + 1) -lt $args.Count) { $gameDir = [string]$args[$i + 1]; $i++ }
    elseif ($tok -eq "-addon" -and ($i + 1) -lt $args.Count) { $addonName = [string]$args[$i + 1]; $i++ }
    elseif ($tok -eq "-i" -and ($i + 1) -lt $args.Count) { $inPath = [string]$args[$i + 1]; $i++ }
    elseif ($tok -eq "-f") { $hasF = $true }
    elseif ($tok -eq "-noassetbuild") { $hasNoAssetBuild = $true }
}
if ([string]::IsNullOrWhiteSpace($gameDir) -or -not (Test-Path -LiteralPath (Join-Path $gameDir "gameinfo.gi") -PathType Leaf)) {
    [Console]::Error.WriteLine("FATAL ERROR: Application unable to load gameinfo.gi")
    exit 1
}
if ([string]::IsNullOrWhiteSpace($addonName) -or $addonName -ieq "winter_coop" -or $addonName -cnotmatch '^wc_build_[0-9a-f]{12}$') {
    [Console]::Error.WriteLine("STUB ERROR: -addon must be isolated wc_build_<12hex>, got '$addonName'")
    exit 4
}
if (-not $hasF) {
    [Console]::Error.WriteLine("STUB ERROR: missing -f flag")
    exit 5
}
if ([string]::IsNullOrWhiteSpace($inPath) -or -not (Test-Path -LiteralPath $inPath -PathType Leaf)) {
    [Console]::Error.WriteLine("STUB ERROR: missing input '$inPath'")
    exit 6
}
$dotaRoot = Split-Path -Path (Split-Path -Path $gameDir -Parent) -Parent
$expectedContentPrefix = (Join-Path $dotaRoot "content\dota_addons\$addonName\")
if (-not [System.IO.Path]::GetFullPath($inPath).StartsWith([System.IO.Path]::GetFullPath($expectedContentPrefix), [System.StringComparison]::OrdinalIgnoreCase)) {
    [Console]::Error.WriteLine("STUB ERROR: input '$inPath' not under scratch content '$expectedContentPrefix'")
    exit 7
}
$scratchGame = Join-Path $dotaRoot "game\dota_addons\$addonName"
$leaf = [System.IO.Path]::GetFileName($inPath).ToLowerInvariant()
function Put([string]$rel, [string]$val) {
    $p = Join-Path $scratchGame $rel
    $d = Split-Path -Parent $p
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    [System.IO.File]::WriteAllText($p, $val, (New-Object System.Text.UTF8Encoding($false)))
}
switch ($leaf) {
    "winter_coliseum.vmap" {
        if (-not $hasNoAssetBuild) { [Console]::Error.WriteLine("STUB ERROR: vmap missing -noassetbuild"); exit 8 }
        if (-not (Test-Path -LiteralPath (Join-Path $scratchGame "materials\wc_frost\court.vmat_c") -PathType Leaf)) {
            [Console]::Error.WriteLine("STUB ERROR: court.vmat_c must be compiled BEFORE winter_coliseum.vmap")
            exit 9
        }
        Put "maps\winter_coliseum.vpk" "COMPILED_VPK_V2_9000"
    }
    "court.vmat" {
        if ($hasNoAssetBuild) { [Console]::Error.WriteLine("STUB ERROR: court.vmat must not pass -noassetbuild"); exit 10 }
        Put "materials\wc_frost\court.vmat_c" "COMPILED_COURT_VMAT_V2"
        Put "materials\wc_frost\court_tga_11223344.vtex_c" "COMPILED_COURT_VTEX_V2"
__SPEC_LINE__    }
    "winter_coliseum.vmat" {
        if ($hasNoAssetBuild) { [Console]::Error.WriteLine("STUB ERROR: overview vmat must not pass -noassetbuild"); exit 11 }
        Put "materials\overviews\winter_coliseum.vmat_c" "COMPILED_OV_VMAT_V2"
        Put "materials\overviews\winter_coliseum_tga_55667788.vtex_c" "COMPILED_OV_VTEX_V2"
    }
    "custom_ui_manifest.xml" { Put "panorama\layout\custom_game\custom_ui_manifest.vxml_c" "COMPILED_MANIFEST_VXML_V2" }
    "winter.xml" { Put "panorama\layout\custom_game\winter.vxml_c" "COMPILED_WINTER_VXML_V2" }
    "winter.js" { Put "panorama\scripts\custom_game\winter.vjs_c" "COMPILED_WINTER_VJS_V2" }
    "winter.css" { Put "panorama\styles\custom_game\winter.vcss_c" "COMPILED_WINTER_VCSS_V2" }
    default { Write-Error "Unexpected input: $inPath"; exit 3 }
}
exit 0
'@
        Write-Utf8 $stubPs ($logLine + $body.Replace("__SPEC_LINE__", $specLine))
    }
    Write-Utf8 $stubCmd "@echo off`r`npowershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$stubPs`" %*`r`nexit /b %ERRORLEVEL%`r`n"
    return $stubCmd
}

function Write-SyntheticResourceInfoStub([string]$Dir, [ValidateSet("ok", "ok_quoted", "ok_valve", "missing_dep", "fail_exit", "no_rerl")][string]$Mode = "ok") {
    $stubPs = Join-Path $Dir "stub_resourceinfo.ps1"
    $stubCmd = Join-Path $Dir "stub_resourceinfo.cmd"
    $body = @'
$mode = "__MODE__"
$inPath = ""
for ($i = 0; $i -lt $args.Count; $i++) {
    if ([string]$args[$i] -eq "-i" -and ($i + 1) -lt $args.Count) {
        $inPath = [string]$args[$i + 1]
        $i++
    }
}
if ($mode -eq "fail_exit") {
    [Console]::Error.WriteLine("[STUB resourceinfo] forced failure")
    exit 3
}
if ($mode -eq "no_rerl") {
    Write-Output "Resource Type: vmat"
    Write-Output "--- vmat block DATA (64 bytes) ---"
    Write-Output "  m_shaderName = `"global_lit_simple.vfx`""
    exit 0
}
$norm = $inPath.Replace('\', '/').ToLowerInvariant()
if ($mode -eq "ok_valve") {
    if ($norm.EndsWith("/materials/wc_frost/court.vmat_c")) {
        Write-Output "--- Resource External Refs: ---"
        Write-Output "Id:               Resource Name:"
        Write-Output "    097D150E77772737  materials/wc_frost/court_tga_11223344.vtex"
        Write-Output "`tED3B03BD5A076225`tmaterials/wc_frost/court_vmat_g_tspecular_99aabbcc.vtex"
        Write-Output ""
        Write-Output "--- Resource Blocks: Count 4 ---"
        Write-Output "    -- Block 0: RERL Size: 139 bytes +5b padding"
        Write-Output "    -- Block 1: RED2 Size: 1,490 bytes +14b padding"
        Write-Output "    -- Block 2: DATA Size: 761 bytes +7b padding"
        Write-Output "    -- Block 3: INSG Size: 522 bytes +0b padding"
        Write-Output ""
        Write-Output "--- RERL Block (ResourceExtRefList_t) ---"
        Write-Output "    ResourceRefInfoList (2):"
        Write-Output "        097D150E77772737 -> `"materials/wc_frost/court_tga_11223344.vtex`""
        Write-Output "`t`tED3B03BD5A076225 -> `"materials/wc_frost/court_vmat_g_tspecular_99aabbcc.vtex`""
        Write-Output ""
        Write-Output "--- RED2 Block (CResourceEditInfo) ---"
        Write-Output "  m_InputDependencies = `"materials/wc_frost/court_vmat_g_tred2_decoy_deadbeef.vtex`""
        Write-Output "--- DATA Block (CMaterial2) ---"
        Write-Output "  g_tColor = `"materials/wc_frost/court_vmat_g_tdata_decoy_cafebabe.vtex`""
        exit 0
    } elseif ($norm.EndsWith("/materials/overviews/winter_coliseum.vmat_c")) {
        Write-Output "--- Resource External Refs: ---"
        Write-Output "    Id:               Resource Name:"
        Write-Output "50882AEEF476D47E  materials/overviews/winter_coliseum_tga_55667788.vtex"
        Write-Output ""
        Write-Output "--- Resource Blocks: Count 4 ---"
        Write-Output "    -- Block 0: RERL Size: 78 bytes +2b padding"
        Write-Output "    -- Block 1: RED2 Size: 1,228 bytes +4b padding"
        Write-Output "    -- Block 2: DATA Size: 548 bytes +12b padding"
        Write-Output "    -- Block 3: INSG Size: 345 bytes +3b padding"
        Write-Output ""
        Write-Output "--- RERL Block (ResourceExtRefList_t) ---"
        Write-Output "    ResourceRefInfoList (1):"
        Write-Output "        50882AEEF476D47E -> `"materials/overviews/winter_coliseum_tga_55667788.vtex`""
        Write-Output "--- RED2 Block (CResourceEditInfo) ---"
        Write-Output "  m_InputDependencies = `"materials/overviews/winter_coliseum_decoy_deadbeef.vtex`""
        exit 0
    } else {
        [Console]::Error.WriteLine("[STUB resourceinfo] unexpected input: $inPath")
        exit 9
    }
}
Write-Output "Resource Type: vmat"
if ($mode -eq "ok_quoted") {
    Write-Output "-- Block: RERL  Size: 256 bytes"
    Write-Output "-- Block: XXXX  Size: 64 bytes"
    Write-Output "--- Data for block `"RERL`" ---"
} else {
    Write-Output "--- vmat block RERL (256 bytes) ---"
}
if ($norm.EndsWith("/materials/wc_frost/court.vmat_c")) {
    Write-Output "  00: 0x0000000011223344  materials/wc_frost/court_tga_11223344.vtex"
    Write-Output "  01: 0x0000000099aabbcc  materials/wc_frost/court_vmat_g_tspecular_99aabbcc.vtex"
    Write-Output "  02: 0x00000000abcdef01  materials/default/default_normal.vtex"
    if ($mode -eq "missing_dep") {
        Write-Output "  03: 0x00000000deadbeef  materials/wc_frost/court_vmat_g_tmissing_deadbeef.vtex"
    }
} elseif ($norm.EndsWith("/materials/overviews/winter_coliseum.vmat_c")) {
    Write-Output "  00: 0x0000000055667788  materials/overviews/winter_coliseum_tga_55667788.vtex"
} else {
    [Console]::Error.WriteLine("[STUB resourceinfo] unexpected input: $inPath")
    exit 9
}
if ($mode -eq "ok_quoted") {
    Write-Output "--- Data for block `"XXXX`" ---"
    Write-Output "  leaked_unknown = `"materials/wc_frost/court_vmat_g_tbleed_unknown_deadbeef.vtex`""
    Write-Output "--- Data for block `"DATA`" ---"
} else {
    Write-Output "--- vmat block DATA (128 bytes) ---"
}
Write-Output "  g_tColor = `"materials/wc_frost/court_vmat_g_tignored_data_block_12345678.vtex`""
exit 0
'@
    Write-Utf8 $stubPs $body.Replace("__MODE__", $Mode)
    Write-Utf8 $stubCmd "@echo off`r`npowershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$stubPs`" %*`r`nexit /b %ERRORLEVEL%`r`n"
    return $stubCmd
}

function Get-ProcessHandoffAstFlags([string]$ScriptPath) {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($ScriptPath, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) {
        $errMsgs = @($errors | ForEach-Object { $_.Message }) -join ", "
        throw "AST parse errors in ${ScriptPath}: $errMsgs"
    }
    $valid = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($p in $ast.ParamBlock.Parameters) {
        [void]$valid.Add([string]$p.Name.VariablePath.UserPath)
        foreach ($attr in $p.Attributes) {
            if ($attr -is [System.Management.Automation.Language.AttributeAst] -and $attr.TypeName.Name -ieq "Alias") {
                foreach ($arg in $attr.PositionalArguments) {
                    if ($arg -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
                        [void]$valid.Add([string]$arg.Value)
                    }
                }
            }
        }
    }
    return $valid
}

function Find-InvalidProcessHandoffCliFlags([string]$Text, [string]$SourceLabel, $ValidFlags) {
    $bad = New-Object System.Collections.Generic.List[string]
    $lines = $Text -split "`r?`n"
    for ($idx = 0; $idx -lt $lines.Count; $idx++) {
        $line = $lines[$idx]
        if ($line -notmatch 'process_handoff\.ps1') { continue }
        # Join PowerShell backtick line continuations
        $cmdLine = $line
        $j = $idx
        while ($cmdLine.TrimEnd().EndsWith('`') -and ($j + 1) -lt $lines.Count) {
            $j++
            $cmdLine = $cmdLine.TrimEnd().TrimEnd('`') + " " + $lines[$j]
        }
        $m = [regex]::Match($cmdLine, 'process_handoff\.ps1[`''"]?(?=\s|$)([^`;|)]*)')
        if (-not $m.Success) { continue }
        $argSlice = $m.Groups[1].Value
        # Strip quoted strings so values containing hyphens are ignored
        $argSlice = [regex]::Replace($argSlice, '"[^"]*"', ' ')
        $argSlice = [regex]::Replace($argSlice, "'[^']*'", ' ')
        $flagMatches = [regex]::Matches($argSlice, '(?:^|\s)-([A-Za-z][A-Za-z0-9_]*)(?=\s|$|:)')
        foreach ($fm in $flagMatches) {
            $flagName = $fm.Groups[1].Value
            if (-not $ValidFlags.Contains($flagName)) {
                $bad.Add("${SourceLabel}:$($idx + 1): -$flagName")
            }
        }
    }
    return @($bad.ToArray())
}

try {
    Write-Output "=== Winter Coop Installer Rollback & Security Test Harness ==="

    # Seed minimal fake repo source + existing fake Dota addon
    $srcAddon = Join-Path $fakeRepo "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"
    $liveAddon = Join-Path $fakeDota "game\dota_addons\winter_coop"
    Write-Utf8 (Join-Path $srcAddon "scripts\vscripts\addon_game_mode.lua") "-- NEW VERSION V2`n"
    Write-Utf8 (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua") "-- OLD VERSION V1`n"
    New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null

    # Test 1: Corrupt applied_ledger.json MUST roll back AND preserve OLD VERSION V1 byte-for-byte!
    $ledgerPath = Join-Path $backupRoot "applied_ledger.json"
    Write-Utf8 $ledgerPath "{ CORRUPT JSON !!!"
    $r1 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-corrupt-ledger", "-ForceReinstall")
    $liveStillExists = Test-Path -LiteralPath (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $liveText = if ($liveStillExists) { Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua") } else { "<MISSING>" }
    $txAfter1 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r1.exit_code -ne 0 -and $liveStillExists -and $liveText.Contains("OLD VERSION V1") -and $txAfter1.state -eq "ROLLED_BACK") `
        "corrupt_ledger_preserves_live_addon" `
        "exit=$($r1.exit_code), liveExists=$liveStillExists, restoredV1=$($liveText.Contains('OLD VERSION V1')), txState=$($txAfter1.state)"

    # Fix ledger for clean install test
    Remove-Item -LiteralPath $ledgerPath -Force

    # Test 2: Clean atomic install writes COMMITTED, verifies V2, removes __prev_
    $r2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    $liveV2 = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $txAfter2 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    $leftoverPrev = @(Get-ChildItem -LiteralPath (Join-Path $fakeDota "game\dota_addons") -Filter "winter_coop.__prev_*" -ErrorAction SilentlyContinue)
    Assert-Test ($r2.exit_code -eq 0 -and $liveV2.Contains("NEW VERSION V2") -and $txAfter2.state -eq "COMMITTED" -and $leftoverPrev.Count -eq 0) `
        "clean_atomic_install_committed" `
        "exit=$($r2.exit_code), hasV2=$($liveV2.Contains('NEW VERSION V2')), txState=$($txAfter2.state), leftoverPrev=$($leftoverPrev.Count)"

    # Test 3: Guard 4 idempotency skip on repeat run
    $r3 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    Assert-Test ($r3.exit_code -eq 0 -and $r3.stdout.Contains("ALREADY_APPLIED")) `
        "idempotency_skip_on_repeat" `
        "exit=$($r3.exit_code), alreadyApplied=$($r3.stdout.Contains('ALREADY_APPLIED'))"

    # Test 4: Crash recovery of SWAPPED state WITH __prev_ restores original directory cleanly
    $cTxId = "20261225_000001_aaaaaaaa"
    $parentAddon = Join-Path $fakeDota "game\dota_addons"
    $prevCrashDir = Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId)
    $stagCrashDir = Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId)
    Write-Utf8 (Join-Path $prevCrashDir "scripts\vscripts\addon_game_mode.lua") "-- RECOVERED PREV V0`n"
    Write-Utf8 (Join-Path $stagCrashDir "stale.txt") "stale"
    $txSwappedWithPrev = [ordered]@{
        schema_version = 1; tx_id = $cTxId; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @([ordered]@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon; staging_dir = $stagCrashDir; prev_dir = $prevCrashDir
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    }
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") ($txSwappedWithPrev | ConvertTo-Json -Depth 6)
    $r4 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-after-recovery", "-ForceReinstall")
    $r4Recovered = $r4.stdout.Contains("Recovered target [game\dota_addons\winter_coop]: restored previous directory")
    $r4Live = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    $txAfter4 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r4.exit_code -ne 0 -and $r4Recovered -and $r4Live.Contains("RECOVERED PREV V0") -and $txAfter4.state -eq "ROLLED_BACK" -and -not (Test-Path -LiteralPath $prevCrashDir) -and -not (Test-Path -LiteralPath $stagCrashDir)) `
        "crash_recovery_swapped_with_prev" `
        "exit=$($r4.exit_code), recoveredMsg=$r4Recovered, restoredV0=$($r4Live.Contains('RECOVERED PREV V0')), txState=$($txAfter4.state)"

    # Test 5: Crash recovery of SWAPPED state WITHOUT __prev_ (existed_before=true) MUST fail fast and NEVER claim ROLLED_BACK
    $cTxId2 = "20261225_000002_bbbbbbbb"
    $txSwappedNoPrev = [ordered]@{
        schema_version = 1; tx_id = $cTxId2; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @([ordered]@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon
            staging_dir = (Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId2))
            prev_dir = (Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId2))
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    }
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") ($txSwappedNoPrev | ConvertTo-Json -Depth 6)
    $r5 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-unrecoverable", "-ForceReinstall")
    $txAfter5 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r5.exit_code -ne 0 -and $r5.stdout.Contains("Unrecoverable SWAPPED") -and $txAfter5.state -eq "SWAPPED") `
        "crash_recovery_swapped_without_prev_fails_loudly" `
        "exit=$($r5.exit_code), refusedFalseRollback=$($r5.stdout.Contains('Unrecoverable SWAPPED')), txStateUnchanged=$($txAfter5.state)"

    # Test 6: Strict JSON schema rejects unknown command injection key in process_handoff.ps1
    $badReqPath = Join-Path $tmpRoot "evil_req.json"
    Write-Utf8 $badReqPath '{"schema_version":1,"req_id":"evil-1","branch":"dev/r7-trunk","include_content":false,"command":"calc.exe"}'
    $r6 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $handoffScript,
        "-RequestFile", $badReqPath, "-DotaRoot", $fakeDota, "-RepoRoot", $repoRoot, "-BackupDir", $backupRoot, "-SkipOriginCheck")
    Assert-Test ($r6.exit_code -ne 0 -and $r6.stdout.Contains("SECURITY VIOLATION: Disallowed/unknown key 'command'")) `
        "handoff_rejects_unknown_command_key" `
        "exit=$($r6.exit_code), rejectedCommandKey=$($r6.stdout.Contains(""SECURITY VIOLATION: Disallowed/unknown key 'command'""))"

    # Test 7: Guard 4 reinstalls cleanly when live folder was manually deleted (must NOT falsely skip!)
    Remove-Item -LiteralPath (Join-Path $backupRoot "install_tx.json") -Force
    Remove-Item -LiteralPath $liveAddon -Recurse -Force
    $r7 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-clean-v2")
    $r7Exists = Test-Path -LiteralPath (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r7.exit_code -eq 0 -and $r7Exists -and -not $r7.stdout.Contains("ALREADY_APPLIED")) `
        "reinstall_when_live_folder_deleted" `
        "exit=$($r7.exit_code), restoredLive=$r7Exists, skipped=$($r7.stdout.Contains('ALREADY_APPLIED'))"

    # Test 8: Real temporary git repo verifying Guard 1 (wrong branch) & Guard 2 (wrong verdict, post-review tools/ edit, gitignored junk in game folder)
    $gitRepo = Join-Path $tmpRoot "git_repo"
    $gitAddon = Join-Path $gitRepo "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop"
    Write-Utf8 (Join-Path $gitRepo ".gitignore") "*.tmp`n"
    Write-Utf8 (Join-Path $gitAddon "scripts\vscripts\addon_game_mode.lua") "-- GIT V1`n"
    Write-Utf8 (Join-Path $gitRepo "tools\dummy.ps1") "# v1`n"
    $null = Run-Git $gitRepo @("init", "-b", "dev/r7-trunk")
    $null = Run-Git $gitRepo @("config", "core.autocrlf", "false")
    $null = Run-Git $gitRepo @("config", "user.email", "test@example.com")
    $null = Run-Git $gitRepo @("config", "user.name", "Test")
    $null = Run-Git $gitRepo @("add", "-A")
    $null = Run-Git $gitRepo @("commit", "-m", "init")
    $revSha = Run-Git $gitRepo @("rev-parse", "HEAD")
    $revTree = Run-Git $gitRepo @("rev-parse", "HEAD^{tree}")

    $revDir = Join-Path $gitRepo "handoff\reviews"
    $badVerdictPath = Join-Path $revDir "bad-verdict.json"
    Write-Utf8 $badVerdictPath (@{ schema_version=1; req_id="bad-verdict"; base_ref="dev/r7-trunk"; reviewed_commit_sha=$revSha; reviewed_tree_sha=$revTree; verdict="CHANGES_REQUESTED"; reviewer_model="claude-opus-5-5-high"; review_family="CROSS_FAMILY_CLAUDE"; attempts=1; validators_exit=0; timestamp_utc="2026-12-25T00:00:00Z"; summary_path="handoff/reviews/bad-verdict.md" } | ConvertTo-Json)
    $goodRevPath = Join-Path $revDir "good-rev.json"
    Write-Utf8 $goodRevPath (@{ schema_version=1; req_id="good-rev"; base_ref="dev/r7-trunk"; reviewed_commit_sha=$revSha; reviewed_tree_sha=$revTree; verdict="APPROVE_FOR_PLAYTEST"; reviewer_model="claude-opus-5-5-high"; review_family="CROSS_FAMILY_CLAUDE"; attempts=1; validators_exit=0; timestamp_utc="2026-12-25T00:00:00Z"; summary_path="handoff/reviews/good-rev.md" } | ConvertTo-Json)
    $null = Run-Git $gitRepo @("add", "handoff/reviews/")
    $null = Run-Git $gitRepo @("commit", "-m", "add reviews")

    # 8a: Wrong branch rejected
    $r8a = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "main", "-RequireClean", "-SkipOriginCheck")
    Assert-Test ($r8a.exit_code -ne 0 -and $r8a.stdout.Contains("Guard 1 FAILED")) `
        "guard1_rejects_wrong_branch" "exit=$($r8a.exit_code)"

    # 8b: CHANGES_REQUESTED verdict rejected
    $r8b = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $badVerdictPath, "-SkipOriginCheck")
    Assert-Test ($r8b.exit_code -ne 0 -and $r8b.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_changes_requested_verdict" "exit=$($r8b.exit_code)"

    # 8c: Gitignored junk inside game folder rejected by Guard 2
    $junkFile = Join-Path $gitAddon "unreviewed.tmp"
    Write-Utf8 $junkFile "junk"
    $r8c = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-SkipOriginCheck")
    Remove-Item -LiteralPath $junkFile -Force
    Assert-Test ($r8c.exit_code -ne 0 -and $r8c.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_gitignored_file_in_game_scope" "exit=$($r8c.exit_code)"

    # 8c-ok: Positive approved path — valid review on clean repo MUST succeed and commit!
    $r8ok = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-RequestId", "good-rev", "-SkipOriginCheck")
    $r8okLive = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r8ok.exit_code -eq 0 -and $r8ok.stdout.Contains("[STATUS] COMMITTED") -and $r8okLive.Contains("GIT V1")) `
        "guard2_approves_valid_review_and_commits" "exit=$($r8ok.exit_code), committed=$($r8ok.stdout.Contains('[STATUS] COMMITTED'))"

    # 8d: Post-review commit touching tools/ rejected by Guard 2
    Write-Utf8 (Join-Path $gitRepo "tools\dummy.ps1") "# tampered after review`n"
    $null = Run-Git $gitRepo @("add", "tools/dummy.ps1")
    $null = Run-Git $gitRepo @("commit", "-m", "tamper tools")
    $r8d = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $gitRepo, "-BackupDir", $backupRoot,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified", "-ReviewFile", $goodRevPath, "-SkipOriginCheck")
    Assert-Test ($r8d.exit_code -ne 0 -and $r8d.stdout.Contains("Guard 2 FAILED")) `
        "guard2_rejects_post_review_tools_change" "exit=$($r8d.exit_code)"

    # Test 9: Stale install.lock from dead PID is reclaimed so crash recovery restores __prev_ cleanly
    $cTxId3 = "20261225_000003_cccccccc"
    $prevStaleDir = Join-Path $parentAddon ("winter_coop.__prev_" + $cTxId3)
    Write-Utf8 (Join-Path $prevStaleDir "scripts\vscripts\addon_game_mode.lua") "-- RECOVERED AFTER STALE LOCK`n"
    Write-Utf8 (Join-Path $backupRoot "install.lock") (@{ pid = 999999; req_id = "dead-run"; created_utc = "2026-12-25T00:00:00Z"; user = $env:USERNAME } | ConvertTo-Json)
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") (@{
        schema_version = 1; tx_id = $cTxId3; state = "SWAPPED"; backup_dir = $backupRoot
        targets = @(@{
            name = "game"; target_rel_path = "game\dota_addons\winter_coop"
            target_dir = $liveAddon
            staging_dir = (Join-Path $parentAddon ("winter_coop.__staging_" + $cTxId3))
            prev_dir = $prevStaleDir
            existed_before = $true; swapped_prev = $true; swapped_new = $true
        })
    } | ConvertTo-Json -Depth 6)
    $r9 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-stale-lock", "-ForceReinstall")
    $r9Live = Get-Content -Raw (Join-Path $liveAddon "scripts\vscripts\addon_game_mode.lua")
    Assert-Test ($r9.exit_code -ne 0 -and $r9.stdout.Contains("Reclaiming stale lock") -and $r9Live.Contains("RECOVERED AFTER STALE LOCK")) `
        "crash_recovery_reclaims_stale_lock_and_restores_prev" `
        "exit=$($r9.exit_code), reclaimed=$($r9.stdout.Contains('Reclaiming stale lock')), restored=$($r9Live.Contains('RECOVERED AFTER STALE LOCK'))"

    # Test 10: ROLLBACK_INCOMPLETE journal is NEVER relabelled ROLLED_BACK on next run
    Write-Utf8 (Join-Path $backupRoot "install_tx.json") (@{
        schema_version = 1; tx_id = "20261225_000004_dddddddd"; state = "ROLLBACK_INCOMPLETE"; backup_dir = $backupRoot; targets = @()
    } | ConvertTo-Json -Depth 4)
    $r10 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $installScript,
        "-DotaRoot", $fakeDota, "-RepoRoot", $fakeRepo, "-BackupDir", $backupRoot,
        "-RequestId", "test-incomplete-state", "-ForceReinstall")
    $txAfter10 = Get-Content -Raw (Join-Path $backupRoot "install_tx.json") | ConvertFrom-Json
    Assert-Test ($r10.exit_code -ne 0 -and $r10.stdout.Contains("[STATUS] ROLLBACK_INCOMPLETE") -and $txAfter10.state -eq "ROLLBACK_INCOMPLETE") `
        "crash_recovery_refuses_rollback_incomplete_state" `
        "exit=$($r10.exit_code), statusIncomplete=$($r10.stdout.Contains('[STATUS] ROLLBACK_INCOMPLETE')), txStateUnchanged=$($txAfter10.state)"

    # ========================================================================
    # Package 6.1 §4: Guard 2 Derived-Artifact Provenance Protocol Tests (13/13)
    # ========================================================================
    Write-Output "--- Package 6.1 Guard 2 Provenance & VMAP Geometry Tests ---"

    $provRepo = Join-Path $tmpRoot "prov_repo"
    $provDota = Join-Path $tmpRoot "prov_dota"
    $provBackup = Join-Path $tmpRoot "prov_backups"
    Seed-FakeDotaRoot $provDota
    New-Item -ItemType Directory -Path $provBackup -Force | Out-Null
    $provInfo = Seed-ProvenanceRepo $provRepo "enlarged_9000"
    $stubDir = Join-Path $tmpRoot "stub_tools"
    $okCompiler = Write-SyntheticCompilerStub $stubDir
    $failCompiler = Write-SyntheticCompilerStub (Join-Path $tmpRoot "stub_fail") -FailMode

    # Build real valid provenance manifest via build_local_artifacts.ps1 (using default CompileTargets via -File!)
    $rb = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $provRepo, "-DotaRoot", $provDota,
        "-GeometryProfile", "enlarged_9000", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $manifestExists = Test-Path -LiteralPath $provInfo.manifest_file -PathType Leaf
    $manifestObj = if ($manifestExists) { Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }

    # Check UTF-8 no-BOM on generated build manifest
    $noBom = $false
    if ($manifestExists) {
        $rawBytes = [System.IO.File]::ReadAllBytes($provInfo.manifest_file)
        $noBom = -not ($rawBytes.Length -ge 3 -and $rawBytes[0] -eq 0xEF -and $rawBytes[1] -eq 0xBB -and $rawBytes[2] -eq 0xBF)
    }

    # Test P1: Unmodified reviewed sources + valid build manifest -> process_handoff.ps1 PASS & COMMITTED!
    $provHandoffScript = Join-Path $provRepo "tools\process_handoff.ps1"
    $provInstallScript = Join-Path $provRepo "tools\install_local.ps1"
    $p1 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provHandoffScript,
        "-RequestFile", $provInfo.req_file, "-BuildManifest", $provInfo.manifest_file,
        "-DotaRoot", $provDota, "-BackupDir", $provBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $p1Vpk = Join-Path $provDota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk"
    $p1VpkText = if (Test-Path -LiteralPath $p1Vpk) { Get-Content -Raw $p1Vpk } else { "<MISSING>" }
    $p1ObsGone = -not (Test-Path -LiteralPath (Join-Path $provDota "game\dota_addons\winter_coop\materials\wc_frost\court_tga_00000000.vtex_c"))
    $p1VpkDerived = $p1.stdout.Contains("Derived ExpectedVpkSha256 from verified build manifest:")
    $p1BackupDir = if ($p1.stdout -cmatch '(?m)^\[BACKUP_DIR\]\s+(.+)$') { $Matches[1].Trim() } else { "" }
    $p1InstMan = if ($p1BackupDir -and (Test-Path -LiteralPath (Join-Path $p1BackupDir "install_manifest.json"))) { Get-Content -LiteralPath (Join-Path $p1BackupDir "install_manifest.json") -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $p1VpkVerified = ($null -ne $p1InstMan -and [bool]$p1InstMan.vpk_sha256_verified)
    Assert-Test ($rb.exit_code -eq 0 -and $manifestExists -and $noBom -and $p1.exit_code -eq 0 -and $p1.stdout.Contains("[STATUS] COMMITTED") -and $p1VpkText -eq "COMPILED_VPK_V2_9000" -and $p1ObsGone -and $p1VpkDerived -and $p1VpkVerified) `
        "proto01_unmodified_sources_valid_manifest_commits" `
        "buildExit=$($rb.exit_code), noBom=$noBom, handoffExit=$($p1.exit_code), vpkOk=$($p1VpkText -eq 'COMPILED_VPK_V2_9000'), obsoleteRemoved=$p1ObsGone, vpkDerived=$p1VpkDerived, vpkVerified=$p1VpkVerified"

    # Test P2: Modified .lua file after review (even with valid manifest!) -> BLOCKED
    $luaPath = Join-Path $provInfo.game_dir "scripts\vscripts\addon_game_mode.lua"
    $origLua = Get-Content -Raw $luaPath
    Write-Utf8 $luaPath "-- TAMPERED LUA`n"
    $p2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $luaPath $origLua
    Assert-Test ($p2.exit_code -ne 0 -and $p2.stdout.Contains("Guard 2 FAILED")) `
        "proto02_modified_lua_blocked_even_with_manifest" "exit=$($p2.exit_code)"

    # Test P3: Modified KV file after review -> BLOCKED
    $kvPath = Join-Path $provInfo.game_dir "scripts\npc\npc_units_custom.txt"
    $origKv = Get-Content -Raw $kvPath
    Write-Utf8 $kvPath "`"DOTAUnits`" { `"tampered`" `"1`" }`n"
    $p3 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $kvPath $origKv
    Assert-Test ($p3.exit_code -ne 0 -and $p3.stdout.Contains("Guard 2 FAILED")) `
        "proto03_modified_kv_blocked_even_with_manifest" "exit=$($p3.exit_code)"

    # Test P4: Modified Panorama source after review -> BLOCKED
    $panoSrc = Join-Path $provInfo.content_dir "panorama\scripts\custom_game\winter.js"
    $origPano = Get-Content -Raw $panoSrc
    Write-Utf8 $panoSrc "// tampered panorama source`n"
    $p4 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $panoSrc $origPano
    Assert-Test ($p4.exit_code -ne 0 -and $p4.stdout.Contains("Guard 2 FAILED")) `
        "proto04_modified_panorama_source_blocked" "exit=$($p4.exit_code)"

    # Test P5: Modified map-generator script after review -> BLOCKED
    $mgSrc = Join-Path $provInfo.mg_dir "build.cjs"
    $origMg = Get-Content -Raw $mgSrc
    Write-Utf8 $mgSrc "// tampered generator`n"
    $p5 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $mgSrc $origMg
    Assert-Test ($p5.exit_code -ne 0 -and $p5.stdout.Contains("Guard 2 FAILED")) `
        "proto05_modified_map_generator_blocked" "exit=$($p5.exit_code)"

    # Test P6: Undeclared derived files (extra .vpk AND undeclared 8-hex .vtex_c) -> BLOCKED
    $extraVpk = Join-Path $provInfo.game_dir "maps\extra_sneaky.vpk"
    Write-Utf8 $extraVpk "SNEAKY_VPK"
    $p6a = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Remove-Item -LiteralPath $extraVpk -Force

    $extraVtex = Join-Path $provInfo.game_dir "materials\wc_frost\court_tga_deadbeef.vtex_c"
    Write-Utf8 $extraVtex "UNDECLARED_VTEX"
    $p6b = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Remove-Item -LiteralPath $extraVtex -Force
    Assert-Test ($p6a.exit_code -ne 0 -and $p6a.stdout.Contains("Guard 2 FAILED") -and $p6b.exit_code -ne 0 -and $p6b.stdout.Contains("Guard 2 FAILED")) `
        "proto06_undeclared_derived_file_blocked" "extraVpkExit=$($p6a.exit_code), undeclaredVtexExit=$($p6b.exit_code)"

    # Test P7: Post-manifest byte tamper on declared derived artifact -> BLOCKED
    $repoVpk = Join-Path $provInfo.game_dir "maps\winter_coliseum.vpk"
    $origRepoVpk = Get-Content -Raw $repoVpk
    Write-Utf8 $repoVpk ($origRepoVpk + "X")
    $p7 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $repoVpk $origRepoVpk
    Assert-Test ($p7.exit_code -ne 0 -and $p7.stdout.Contains("Guard 2 FAILED") -and $p7.stdout.Contains("tampering")) `
        "proto07_post_manifest_artifact_tamper_blocked" "exit=$($p7.exit_code)"

    # Test P8: reviewed_commit_sha / reviewed_tree_sha mismatch between review & manifest -> BLOCKED
    $badShaManifest = Join-Path $tmpRoot "bad_sha.build.json"
    $badObj = Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $badObj.reviewed_commit_sha = "0000000000000000000000000000000000000000"
    Write-Utf8 $badShaManifest (($badObj | ConvertTo-Json -Depth 10) + "`n")
    $p8a = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $badShaManifest,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    $badObj2 = Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $badObj2.reviewed_tree_sha = "1111111111111111111111111111111111111111"
    Write-Utf8 $badShaManifest (($badObj2 | ConvertTo-Json -Depth 10) + "`n")
    $p8b = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $badShaManifest,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Assert-Test ($p8a.exit_code -ne 0 -and $p8a.stdout.Contains("Guard 2 FAILED") -and $p8b.exit_code -ne 0 -and $p8b.stdout.Contains("Guard 2 FAILED")) `
        "proto08_reviewed_sha_mismatch_blocked" "commitMismatchExit=$($p8a.exit_code), treeMismatchExit=$($p8b.exit_code)"

    # Test P9: Missing mandatory declared artifact on disk -> BLOCKED
    $vjsPath = Join-Path $provInfo.game_dir "panorama\scripts\custom_game\winter.vjs_c"
    $origVjs = Get-Content -Raw $vjsPath
    Remove-Item -LiteralPath $vjsPath -Force
    $p9 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Write-Utf8 $vjsPath $origVjs
    Assert-Test ($p9.exit_code -ne 0 -and $p9.stdout.Contains("Guard 2 FAILED") -and ($p9.stdout.Contains("Deleted file") -or $p9.stdout.Contains("missing"))) `
        "proto09_missing_mandatory_artifact_blocked" "exit=$($p9.exit_code)"

    # Test P10: 25-tile (current_6000) VMAP MUST FAIL enlarged_9000 in both verify_vmap_geometry.ps1 & Guard 2!
    $vmap25Path = Join-Path $tmpRoot "vmap_25.vmap"
    $ov25Path = Join-Path $tmpRoot "ov_25.txt"
    Write-Utf8 $vmap25Path (New-SyntheticVmapText "current_6000")
    Write-Utf8 $ov25Path (New-SyntheticOverviewTxt "current_6000")
    $g10fail = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript,
        "-VmapPath", $vmap25Path, "-OverviewTxtPath", $ov25Path, "-ExpectedProfile", "enlarged_9000")
    $g10ok = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript,
        "-VmapPath", $vmap25Path, "-OverviewTxtPath", $ov25Path, "-ExpectedProfile", "current_6000")
    $vmapNoSnow = Join-Path $tmpRoot "vmap_nosnow.vmap"
    $ov9000 = Join-Path $tmpRoot "ov_9000.txt"
    Write-Utf8 $vmapNoSnow (New-SyntheticVmapText "enlarged_9000" -OmitSnowBacking)
    Write-Utf8 $ov9000 (New-SyntheticOverviewTxt "enlarged_9000")
    $g10nosnow = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript,
        "-VmapPath", $vmapNoSnow, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    # Also test Guard 2 live rejection when a separate 25-tile repo pretends to be enlarged_9000
    $repo25 = Join-Path $tmpRoot "repo_25"
    $info25 = Seed-ProvenanceRepo $repo25 "current_6000"
    $fake25Manifest = Join-Path $tmpRoot "fake25.build.json"
    $f25Obj = Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $f25Obj.reviewed_commit_sha = $info25.sha
    $f25Obj.reviewed_tree_sha = $info25.tree
    # Recompute source_hashes for repo25 so only VMAP geometry blocks it!
    $f25Src = [ordered]@{}
    foreach ($sp in $f25Obj.source_hashes.PSObject.Properties) {
        $ap = Join-Path $repo25 ($sp.Name.Replace('/', '\'))
        if (Test-Path -LiteralPath $ap -PathType Leaf) {
            $f25Src[$sp.Name] = (Get-FileHash -LiteralPath $ap -Algorithm SHA256).Hash.ToUpperInvariant()
        }
    }
    $f25Obj.source_hashes = $f25Src
    Write-Utf8 $fake25Manifest (($f25Obj | ConvertTo-Json -Depth 10) + "`n")
    # Copy matching compiled outputs into repo25 and remove obsolete .vtex_c so only live VMAP geometry blocks it!
    foreach ($op in $f25Obj.output_hashes.PSObject.Properties) {
        Copy-Item -LiteralPath (Join-Path $provRepo ($op.Name.Replace('/', '\'))) -Destination (Join-Path $repo25 ($op.Name.Replace('/', '\'))) -Force
    }
    foreach ($delObs in @($f25Obj.deleted_obsolete_outputs)) {
        $absDel = Join-Path $repo25 ($delObs.Replace('/', '\'))
        if (Test-Path -LiteralPath $absDel) { Remove-Item -LiteralPath $absDel -Force }
    }
    $p10g2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $repo25 "tools\install_local.ps1"),
        "-DotaRoot", $provDota, "-RepoRoot", $repo25, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $info25.rev_file, "-BuildManifest", $fake25Manifest,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Assert-Test ($g10fail.exit_code -eq 1 -and $g10ok.exit_code -eq 0 -and $g10nosnow.exit_code -eq 1 -and $p10g2.exit_code -ne 0 -and $p10g2.stdout.Contains("geometry check failed")) `
        "proto10_25_tile_vmap_fails_enlarged_9000" `
        "geom25As9000=$($g10fail.exit_code), geom25As6000=$($g10ok.exit_code), noSnowBack=$($g10nosnow.exit_code), guard2Exit=$($p10g2.exit_code)"

    # Test P11: Compilation failure aborts cleanly, deletes stale manifest, cleans scratch dirs, ZERO partial install!
    $repoFail = Join-Path $tmpRoot "repo_fail"
    $dotaFail = Join-Path $tmpRoot "dota_fail"
    $backupFail = Join-Path $tmpRoot "backup_fail"
    Seed-FakeDotaRoot $dotaFail
    New-Item -ItemType Directory -Path (Join-Path $dotaFail "game\dota_addons\winter_coop\maps") -Force | Out-Null
    Write-Utf8 (Join-Path $dotaFail "game\dota_addons\winter_coop\maps\winter_coliseum.vpk") "LIVE_UNTOUCHED_V0"
    $infoFail = Seed-ProvenanceRepo $repoFail "enlarged_9000"
    # Pre-seed stale manifest to confirm build_local_artifacts.ps1 removes it on failure!
    Write-Utf8 $infoFail.manifest_file '{"stale":true}'
    $rbFail = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $repoFail, "-DotaRoot", $dotaFail,
        "-GeometryProfile", "enlarged_9000", "-CompileTargets", "map",
        "-CompilerExe", $failCompiler, "-AllowSyntheticCompilerForTest")
    $staleGone = -not (Test-Path -LiteralPath $infoFail.manifest_file)
    $leftoverScratchFail = @(Get-ChildItem -LiteralPath (Join-Path $dotaFail "game\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count +
                           @(Get-ChildItem -LiteralPath (Join-Path $dotaFail "content\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count
    $p11Inst = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $repoFail "tools\install_local.ps1"),
        "-DotaRoot", $dotaFail, "-RepoRoot", $repoFail, "-BackupDir", $backupFail,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $infoFail.rev_file, "-BuildManifest", $infoFail.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess")
    $liveUntouched = Get-Content -Raw (Join-Path $dotaFail "game\dota_addons\winter_coop\maps\winter_coliseum.vpk")
    Assert-Test ($rbFail.exit_code -eq 1 -and $staleGone -and $leftoverScratchFail -eq 0 -and $p11Inst.exit_code -ne 0 -and $liveUntouched -eq "LIVE_UNTOUCHED_V0") `
        "proto11_compile_failure_no_valid_manifest_no_install" `
        "buildExit=$($rbFail.exit_code), staleDeleted=$staleGone, leftoverScratch=$leftoverScratchFail, installExit=$($p11Inst.exit_code), untouched=$($liveUntouched -eq 'LIVE_UNTOUCHED_V0')"

    # Test P12: Install failure (corrupt ledger) during manifest-backed install -> FULL ROLLBACK preserving previous live addon!
    $dotaRb = Join-Path $tmpRoot "dota_rb"
    $backupRb = Join-Path $tmpRoot "backup_rb"
    New-Item -ItemType Directory -Path $backupRb -Force | Out-Null
    Write-Utf8 (Join-Path $dotaRb "game\dota_addons\winter_coop\maps\winter_coliseum.vpk") "OLD_LIVE_V0"
    Write-Utf8 (Join-Path $backupRb "applied_ledger.json") "{ CORRUPT !!!"
    $p12 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $dotaRb, "-RepoRoot", $provRepo, "-BackupDir", $backupRb,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    $rbVpk = Get-Content -Raw (Join-Path $dotaRb "game\dota_addons\winter_coop\maps\winter_coliseum.vpk")
    $txRb = Get-Content -Raw (Join-Path $backupRb "install_tx.json") | ConvertFrom-Json
    Assert-Test ($p12.exit_code -ne 0 -and $rbVpk -eq "OLD_LIVE_V0" -and $txRb.state -eq "ROLLED_BACK") `
        "proto12_install_failure_with_manifest_full_rollback" `
        "exit=$($p12.exit_code), preservedV0=$($rbVpk -eq 'OLD_LIVE_V0'), txState=$($txRb.state)"

    # Bonus P13b: Unknown key in build manifest JSON & -BuildManifest without -RequireVerified rejected!
    $evilManifest = Join-Path $tmpRoot "evil.build.json"
    $evilObj = Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $evilObj | Add-Member -NotePropertyName "command" -NotePropertyValue "calc.exe"
    Write-Utf8 $evilManifest (($evilObj | ConvertTo-Json -Depth 10) + "`n")
    $pEvil = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $evilManifest,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    $pNoVer = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-BuildManifest", $provInfo.manifest_file, "-IgnoreDotaProcess", "-ForceReinstall")
    Assert-Test ($pEvil.exit_code -ne 0 -and $pEvil.stdout.Contains("Disallowed/unknown key 'command'") -and $pNoVer.exit_code -ne 0 -and $pNoVer.stdout.Contains("requires -RequireVerified")) `
        "proto_bonus_manifest_unknown_key_and_unverified_blocked" `
        "evilKeyExit=$($pEvil.exit_code), noVerifyExit=$($pNoVer.exit_code)"

    # Bonus P13c: Committed-on-local-branch derived outputs with valid manifest -> PASS (and no extra source diff)
    $null = Run-Git $provRepo @("add", "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/maps", "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials", "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/panorama")
    $null = Run-Git $provRepo @("commit", "-m", "commit compiled derived outputs")
    $pCommOk = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provHandoffScript,
        "-RequestFile", $provInfo.req_file, "-BuildManifest", $provInfo.manifest_file,
        "-DotaRoot", $provDota, "-BackupDir", $provBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Assert-Test ($pCommOk.exit_code -eq 0 -and $pCommOk.stdout.Contains("[STATUS] COMMITTED")) `
        "proto_bonus_committed_derived_outputs_supported" "exit=$($pCommOk.exit_code)"

    # ========================================================================
    # Red-Team Review Regression Tests (MAJOR #1-#6 + Key Minors)
    # ========================================================================
    Write-Output "--- Red-Team Guard 2 Review Regression Tests ---"

    # REG #1: geometry_profile downgrade bypass (enlarged_9000 -> current_6000) BLOCKED + gen_handoff -GeometryProfile
    $genWithProf = Join-Path $tmpRoot "gen_prof.json"
    $genNoProf = Join-Path $tmpRoot "gen_noprof.json"
    $rGen1 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $genHandoffScript,
        "-ReqId", "gen-prof-1", "-Branch", "dev/r7-trunk", "-Slice", "test", "-VmapChanged",
        "-GeometryProfile", "enlarged_9000", "-NoVpkHash", "-RepoRoot", $provRepo, "-OutFile", $genWithProf, "-Force")
    $rGen2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $genHandoffScript,
        "-ReqId", "gen-prof-2", "-Branch", "dev/r7-trunk", "-Slice", "test", "-VmapChanged",
        "-NoVpkHash", "-RepoRoot", $provRepo, "-OutFile", $genNoProf, "-Force")
    $genWithProfObj = Get-Content -LiteralPath $genWithProf -Raw -Encoding UTF8 | ConvertFrom-Json
    $genNoProfObj = Get-Content -LiteralPath $genNoProf -Raw -Encoding UTF8 | ConvertFrom-Json
    $genHasProp = ($null -ne $genWithProfObj.PSObject.Properties["geometry_profile"] -and $genWithProfObj.geometry_profile -ceq "enlarged_9000")
    $genOmitsProp = ($null -eq $genNoProfObj.PSObject.Properties["geometry_profile"])

    $downRepo = Join-Path $tmpRoot "repo_downgrade"
    $downDota = Join-Path $tmpRoot "dota_downgrade"
    $downBackup = Join-Path $tmpRoot "backup_downgrade"
    Seed-FakeDotaRoot $downDota
    $downInfo = Seed-ProvenanceRepo $downRepo "current_6000"
    $rbDown = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $downRepo, "-DotaRoot", $downDota,
        "-GeometryProfile", "current_6000", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $rDownHandoff = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $downRepo "tools\process_handoff.ps1"),
        "-RequestFile", $downInfo.req_file, "-BuildManifest", $downInfo.manifest_file,
        "-DotaRoot", $downDota, "-BackupDir", $downBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $rDownInstall = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $downRepo "tools\install_local.ps1"),
        "-DotaRoot", $downDota, "-RepoRoot", $downRepo, "-BackupDir", $downBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $downInfo.rev_file, "-BuildManifest", $downInfo.manifest_file,
        "-ExpectedProfile", "enlarged_9000", "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    Assert-Test ($rGen1.exit_code -eq 0 -and $rGen2.exit_code -eq 0 -and $genHasProp -and $genOmitsProp -and $rbDown.exit_code -eq 0 -and $rDownHandoff.exit_code -ne 0 -and $rDownHandoff.stdout.Contains("downgrade/mismatch blocked") -and $rDownInstall.exit_code -ne 0 -and $rDownInstall.stdout.Contains("downgrade/mismatch blocked")) `
        "proto_reg1_geometry_profile_downgrade_blocked" `
        "genHasProp=$genHasProp, genOmitsProp=$genOmitsProp, downBuild=$($rbDown.exit_code), handoffExit=$($rDownHandoff.exit_code), installExit=$($rDownInstall.exit_code)"

    # REG #1b: inner_3840 default in build_local_artifacts + verify_vmap_geometry; inner_5280 kept compatible with gen_handoff/install_local
    $inner3840Repo = Join-Path $tmpRoot "repo_inner_3840"
    $inner3840Dota = Join-Path $tmpRoot "dota_inner_3840"
    Seed-FakeDotaRoot $inner3840Dota
    $inner3840Info = Seed-ProvenanceRepo $inner3840Repo "inner_3840"
    $rbInner3840Def = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $inner3840Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $inner3840Repo, "-DotaRoot", $inner3840Dota,
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $inner3840ManObj = if (Test-Path -LiteralPath $inner3840Info.manifest_file) { Get-Content -LiteralPath $inner3840Info.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $inner3840DefOk = ($rbInner3840Def.exit_code -eq 0 -and $null -ne $inner3840ManObj -and $inner3840ManObj.geometry_profile -ceq "inner_3840")
    $rv3840 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $inner3840Repo "tools\verify_vmap_geometry.ps1"),
        "-RepoRoot", $inner3840Repo, "-ExpectedProfile", "inner_3840")
    Assert-Test ($inner3840DefOk -and $rv3840.exit_code -eq 0) `
        "inner_3840_default_profile_and_vmap_geometry" `
        "buildDef3840Ok=$inner3840DefOk, buildExit=$($rbInner3840Def.exit_code), vmapExit=$($rv3840.exit_code)"

    $genInner = Join-Path $tmpRoot "gen_inner_5280.json"
    $rGenInner = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $genHandoffScript,
        "-ReqId", "gen-inner-1", "-Branch", "dev/r7-trunk", "-Slice", "test-inner", "-VmapChanged",
        "-GeometryProfile", "inner_5280", "-NoVpkHash", "-RepoRoot", $provRepo, "-OutFile", $genInner, "-Force")
    $genInnerObj = if (Test-Path -LiteralPath $genInner) { Get-Content -LiteralPath $genInner -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $genInnerOk = ($rGenInner.exit_code -eq 0 -and $null -ne $genInnerObj -and $null -ne $genInnerObj.PSObject.Properties["geometry_profile"] -and $genInnerObj.geometry_profile -ceq "inner_5280")
    $innerRepo = Join-Path $tmpRoot "repo_inner_5280"
    $innerDota = Join-Path $tmpRoot "dota_inner_5280"
    $innerBackup = Join-Path $tmpRoot "backup_inner_5280"
    Seed-FakeDotaRoot $innerDota
    $innerInfo = Seed-ProvenanceRepo $innerRepo "inner_5280"
    $rbInnerDef = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $innerRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $innerRepo, "-DotaRoot", $innerDota,
        "-GeometryProfile", "inner_5280", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $innerManObj = if (Test-Path -LiteralPath $innerInfo.manifest_file) { Get-Content -LiteralPath $innerInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $innerDefProfileOk = ($rbInnerDef.exit_code -eq 0 -and $null -ne $innerManObj -and $innerManObj.geometry_profile -ceq "inner_5280")
    $rInnerMismatch = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $innerRepo "tools\install_local.ps1"),
        "-DotaRoot", $innerDota, "-RepoRoot", $innerRepo, "-BackupDir", $innerBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $innerInfo.rev_file, "-BuildManifest", $innerInfo.manifest_file,
        "-ExpectedProfile", "enlarged_9000", "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $rInnerOk = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $innerRepo "tools\install_local.ps1"),
        "-DotaRoot", $innerDota, "-RepoRoot", $innerRepo, "-BackupDir", $innerBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $innerInfo.rev_file, "-BuildManifest", $innerInfo.manifest_file,
        "-ExpectedProfile", "inner_5280", "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    Assert-Test ($genInnerOk -and $innerDefProfileOk -and $rInnerMismatch.exit_code -ne 0 -and $rInnerMismatch.stdout.Contains("downgrade/mismatch blocked") -and $rInnerOk.exit_code -eq 0 -and $rInnerOk.stdout.Contains("[STATUS] COMMITTED")) `
        "inner_5280_validate_set_and_default_profile" `
        "genInnerOk=$genInnerOk, buildDefInnerOk=$innerDefProfileOk, mismatchExit=$($rInnerMismatch.exit_code), okExit=$($rInnerOk.exit_code)"

    # REG #2: synthetic = true manifest MUST be rejected without -AllowSyntheticManifestForTest!
    $rSynHandoff = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provHandoffScript,
        "-RequestFile", $provInfo.req_file, "-BuildManifest", $provInfo.manifest_file,
        "-DotaRoot", $provDota, "-BackupDir", $provBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall")
    $rSynInstall = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
        "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $provInfo.manifest_file,
        "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall")
    Assert-Test ($rSynHandoff.exit_code -ne 0 -and $rSynHandoff.stdout.Contains("synthetic=true") -and $rSynInstall.exit_code -ne 0 -and $rSynInstall.stdout.Contains("synthetic=true")) `
        "proto_reg2_synthetic_manifest_blocked_without_flag" `
        "handoffExit=$($rSynHandoff.exit_code), installExit=$($rSynInstall.exit_code)"

    # REG #3: Non-zero/empty/non-int compile_exit_codes, empty commands, non-int schema_version, missing synthetic -> BLOCKED!
    $reg3Path = Join-Path $tmpRoot "reg3.build.json"
    $reg3Cases = @(
        @{ name = "nonzero_exit"; mut = { param($o) $o.verification_results.compile_exit_codes.'map:winter_coliseum.vmap' = 1 } },
        @{ name = "empty_exit_codes"; mut = { param($o) $o.verification_results.compile_exit_codes = [PSCustomObject]@{} } },
        @{ name = "str_zero_exit"; mut = { param($o) $o.verification_results.compile_exit_codes.'map:winter_coliseum.vmap' = "0" } },
        @{ name = "bool_false_exit"; mut = { param($o) $o.verification_results.compile_exit_codes.'map:winter_coliseum.vmap' = $false } },
        @{ name = "empty_commands"; mut = { param($o) $o.commands = @() } },
        @{ name = "bool_schema"; mut = { param($o) $o.schema_version = $true } },
        @{ name = "str_schema"; mut = { param($o) $o.schema_version = "1" } },
        @{ name = "missing_synthetic"; mut = { param($o) $o.tool_versions.resourcecompiler.PSObject.Properties.Remove("synthetic") } }
    )
    $reg3FailedNames = New-Object System.Collections.Generic.List[string]
    foreach ($rc in $reg3Cases) {
        $co = Get-Content -LiteralPath $provInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
        & $rc.mut $co
        Write-Utf8 $reg3Path (($co | ConvertTo-Json -Depth 10) + "`n")
        $rr = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $provInstallScript,
            "-DotaRoot", $provDota, "-RepoRoot", $provRepo, "-BackupDir", $provBackup,
            "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
            "-ReviewFile", $provInfo.rev_file, "-BuildManifest", $reg3Path,
            "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
        if ($rr.exit_code -eq 0 -or -not $rr.stdout.Contains("Guard 2 FAILED")) {
            $reg3FailedNames.Add("$($rc.name)(exit=$($rr.exit_code))")
        }
    }
    Assert-Test ($reg3FailedNames.Count -eq 0) `
        "proto_reg3_bad_compile_exit_codes_commands_schema_blocked" `
        "tested=$($reg3Cases.Count), bypassed=$($reg3FailedNames -join ',')"

    # REG #4: Guard 4 MUST reinstall rebuilt derived artifact v2 for SAME req_id|reviewed_commit_sha (never falsely skip!)
    $g4Repo = Join-Path $tmpRoot "repo_g4"
    $g4Dota = Join-Path $tmpRoot "dota_g4"
    $g4Backup = Join-Path $tmpRoot "backup_g4"
    Seed-FakeDotaRoot $g4Dota
    $g4Info = Seed-ProvenanceRepo $g4Repo "enlarged_9000"
    $rbG4 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $g4Repo, "-DotaRoot", $g4Dota,
        "-GeometryProfile", "enlarged_9000", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $g4Handoff = Join-Path $g4Repo "tools\process_handoff.ps1"
    $g4V1 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $g4Handoff,
        "-RequestFile", $g4Info.req_file, "-BuildManifest", $g4Info.manifest_file,
        "-DotaRoot", $g4Dota, "-BackupDir", $g4Backup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $g4V1ManSha = (Get-FileHash -LiteralPath $g4Info.manifest_file -Algorithm SHA256).Hash.ToUpperInvariant()
    $g4Ledger1 = Get-Content -LiteralPath (Join-Path $g4Backup "applied_ledger.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $g4Key = "prov-pkg61|$($g4Info.sha.ToLowerInvariant())"
    $g4Entry1 = $g4Ledger1.entries.$g4Key
    $g4Ledger1Ok = ($null -ne $g4Entry1 -and $g4Entry1.build_manifest_sha256 -ceq $g4V1ManSha -and $g4Entry1.geometry_profile -ceq "enlarged_9000")

    # Rebuild derived winter_coliseum.vpk (v2) with identical req_id and reviewed_commit_sha
    $g4VpkSrc = Join-Path $g4Info.game_dir "maps\winter_coliseum.vpk"
    Write-Utf8 $g4VpkSrc "COMPILED_VPK_V3_REBUILT"
    $g4VpkShaV2 = (Get-FileHash -LiteralPath $g4VpkSrc -Algorithm SHA256).Hash.ToUpperInvariant()
    $g4ManV2Path = Join-Path $g4Repo "handoff\builds\prov-pkg61-v2.build.json"
    $g4ManV2Obj = Get-Content -LiteralPath $g4Info.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $g4ManV2Obj.output_hashes.'files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/maps/winter_coliseum.vpk' = $g4VpkShaV2
    Write-Utf8 $g4ManV2Path (($g4ManV2Obj | ConvertTo-Json -Depth 10) + "`n")
    $g4V2ManSha = (Get-FileHash -LiteralPath $g4ManV2Path -Algorithm SHA256).Hash.ToUpperInvariant()
    $g4V2 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $g4Handoff,
        "-RequestFile", $g4Info.req_file, "-BuildManifest", $g4ManV2Path,
        "-DotaRoot", $g4Dota, "-BackupDir", $g4Backup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $g4LiveVpk = Get-Content -Raw (Join-Path $g4Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk")
    $g4Ledger2 = Get-Content -LiteralPath (Join-Path $g4Backup "applied_ledger.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    $g4Entry2 = $g4Ledger2.entries.$g4Key
    $g4Ledger2Ok = ($null -ne $g4Entry2 -and $g4Entry2.build_manifest_sha256 -ceq $g4V2ManSha -and $g4Entry2.geometry_profile -ceq "enlarged_9000")
    Assert-Test ($rbG4.exit_code -eq 0 -and $g4V1.exit_code -eq 0 -and $g4Ledger1Ok -and $g4V2.exit_code -eq 0 -and $g4V2.stdout.Contains("[STATUS] COMMITTED") -and -not $g4V2.stdout.Contains("SKIPPED_ALREADY_APPLIED") -and $g4LiveVpk -ceq "COMPILED_VPK_V3_REBUILT" -and $g4Ledger2Ok) `
        "proto_reg4_guard4_reinstalls_rebuilt_derived_artifacts" `
        "v1Exit=$($g4V1.exit_code), ledger1Ok=$g4Ledger1Ok, v2Exit=$($g4V2.exit_code), v2Committed=$($g4V2.stdout.Contains('[STATUS] COMMITTED')), liveV3=$($g4LiveVpk -ceq 'COMPILED_VPK_V3_REBUILT'), ledger2Ok=$g4Ledger2Ok"

    # REG #5: verify_vmap_geometry.ps1 rejects scales!=1, angles!=0, shifted child mesh origin, z-fight backing at -128.0, missing abyss wall
    $vmapScale = Join-Path $tmpRoot "vmap_scale.vmap"
    $vmapAngle = Join-Path $tmpRoot "vmap_angle.vmap"
    $vmapShift = Join-Path $tmpRoot "vmap_shift.vmap"
    $vmapZfight = Join-Path $tmpRoot "vmap_zfight.vmap"
    $vmapNoAbyss = Join-Path $tmpRoot "vmap_noabyss.vmap"
    Write-Utf8 $vmapScale (New-SyntheticVmapText "enlarged_9000" -TileScales "0.42 0.42 1")
    Write-Utf8 $vmapAngle (New-SyntheticVmapText "enlarged_9000" -TileAngles "0 90 0")
    Write-Utf8 $vmapShift (New-SyntheticVmapText "enlarged_9000" -ShiftFirstTileMeshX 64.0)
    Write-Utf8 $vmapZfight (New-SyntheticVmapText "enlarged_9000" -SnowBackingMaxZ -128.0)
    Write-Utf8 $vmapNoAbyss (New-SyntheticVmapText "enlarged_9000" -OmitAbyssWall)
    $g5Scale = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript, "-VmapPath", $vmapScale, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    $g5Angle = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript, "-VmapPath", $vmapAngle, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    $g5Shift = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript, "-VmapPath", $vmapShift, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    $g5Zfight = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript, "-VmapPath", $vmapZfight, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    $g5NoAbyss = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $verifyGeomScript, "-VmapPath", $vmapNoAbyss, "-OverviewTxtPath", $ov9000, "-ExpectedProfile", "enlarged_9000")
    Assert-Test ($g5Scale.exit_code -eq 1 -and $g5Scale.stdout.Contains("scales='0.42 0.42 1'") -and
                 $g5Angle.exit_code -eq 1 -and $g5Angle.stdout.Contains("angles='0 90 0'") -and
                 $g5Shift.exit_code -eq 1 -and $g5Shift.stdout.Contains("world XY bounds") -and
                 $g5Zfight.exit_code -eq 1 -and $g5Zfight.stdout.Contains("aaa4666") -and
                 $g5NoAbyss.exit_code -eq 1 -and $g5NoAbyss.stdout.Contains("black.vmat abyss shaft box")) `
        "proto_reg5_vmap_verifier_catches_scale_angle_shift_zfight_abyss" `
        "scale=$($g5Scale.exit_code), angle=$($g5Angle.exit_code), shift=$($g5Shift.exit_code), zfight=$($g5Zfight.exit_code), noAbyss=$($g5NoAbyss.exit_code)"

    # REG #6: build_local_artifacts.ps1 uses -game <DotaRoot>\game\dota + isolated -addon wc_build_*, keeps live winter_coop untouched, cleans scratch dirs, validates params before deleting stale manifest, and clears WC_* env for node
    $r6Repo = Join-Path $tmpRoot "repo_r6"
    $r6Dota = Join-Path $tmpRoot "dota_r6"
    Seed-FakeDotaRoot $r6Dota
    Write-Utf8 (Join-Path $r6Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk") "LIVE_PKG3_GAME_SENTINEL"
    Write-Utf8 (Join-Path $r6Dota "content\dota_addons\winter_coop\maps\winter_coliseum.vmap") "LIVE_PKG3_CONTENT_SENTINEL"
    $r6Info = Seed-ProvenanceRepo $r6Repo "enlarged_9000"
    $rbR6 = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota,
        "-GeometryProfile", "enlarged_9000", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r6ManObj = if (Test-Path -LiteralPath $r6Info.manifest_file) { Get-Content -LiteralPath $r6Info.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $r6ExpectedGameArg = Join-Path $r6Dota "game\dota"
    $r6ForbiddenLiveAddon = Join-Path $r6Dota "game\dota_addons\winter_coop"
    $r6CmdList = if ($null -ne $r6ManObj) { @($r6ManObj.commands) } else { @() }
    $r6CmdJoined = $r6CmdList -join "`n"
    $r6RcCmds = @($r6CmdList | Where-Object { ([string]$_).Contains("[SYNTHETIC]") })
    $r6OrderOk = ($r6RcCmds.Count -eq 3 -and
                  $r6RcCmds[0].Contains("court.vmat") -and
                  $r6RcCmds[1].Contains("winter_coliseum.vmat") -and
                  $r6RcCmds[2].Contains("winter_coliseum.vmap") -and
                  $r6RcCmds[2].Contains("-noassetbuild"))
    $r6GameArgOk = ($r6CmdJoined.Contains("-game $r6ExpectedGameArg") -and
                    ($r6CmdJoined -match '-addon wc_build_[0-9a-f]{12}') -and
                    (-not $r6CmdJoined.Contains("-addon winter_coop")) -and
                    (-not $r6CmdJoined.Contains($r6ForbiddenLiveAddon)))
    $r6LiveUntouched = ((Get-Content -Raw (Join-Path $r6Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk")) -ceq "LIVE_PKG3_GAME_SENTINEL") -and
                       ((Get-Content -Raw (Join-Path $r6Dota "content\dota_addons\winter_coop\maps\winter_coliseum.vmap")) -ceq "LIVE_PKG3_CONTENT_SENTINEL")
    $r6LeftoverScratch = @(Get-ChildItem -LiteralPath (Join-Path $r6Dota "game\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count +
                         @(Get-ChildItem -LiteralPath (Join-Path $r6Dota "content\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count

    # Param validation before deleting stale manifest
    $sentinelMan = Join-Path $tmpRoot "sentinel.build.json"
    Write-Utf8 $sentinelMan '{"sentinel":"KEEP"}'
    $r6BadTarget = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota, "-CompileTargets", "bogus", "-OutManifest", $sentinelMan, "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r6BadReview = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota, "-ReviewFile", "$tmpRoot\missing.json", "-CompileTargets", "map", "-OutManifest", $sentinelMan, "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r6BadExt = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota, "-CompileTargets", "map", "-OutManifest", "$tmpRoot\bad.json", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r6InsideGame = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota, "-CompileTargets", "map", "-OutManifest", "$($r6Info.game_dir)\evil.build.json", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r6InsideTools = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r6Repo, "-DotaRoot", $r6Dota, "-CompileTargets", "map", "-OutManifest", "$r6Repo\tools\evil.build.json", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $sentinelKept = (Test-Path -LiteralPath $sentinelMan) -and ((Get-Content -Raw $sentinelMan) -ceq '{"sentinel":"KEEP"}')

    # Node child env clearing test via spy node.cmd on child PATH
    $nodeSpyDir = Join-Path $tmpRoot "node_spy"
    New-Item -ItemType Directory -Path $nodeSpyDir -Force | Out-Null
    Write-Utf8 (Join-Path $nodeSpyDir "node.cmd") "@echo off`r`nif `"%~1`"==`"--version`" (echo v20.0.0-spy & exit /b 0)`r`nif defined WC_ABYSS_MAT exit /b 91`r`nif defined WC_MAP_PROFILE exit /b 92`r`nexit /b 0`r`n"
    $envRepo = Join-Path $tmpRoot "repo_env"
    $null = Seed-ProvenanceRepo $envRepo "enlarged_9000"
    $r6NodeEnv = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-Command",
        "`$env:PATH = '$nodeSpyDir;' + `$env:PATH; `$env:WC_ABYSS_MAT = 'BAD_MAT'; `$env:WC_MAP_PROFILE = 'current_6000'; & '$buildScript' -ReqId 'prov-pkg61' -RepoRoot '$envRepo' -GeometryProfile 'enlarged_9000' -RunMapGen -CompileTargets @() -AllowSyntheticCompilerForTest; exit `$LASTEXITCODE")

    Assert-Test ($rbR6.exit_code -eq 0 -and $r6GameArgOk -and $r6OrderOk -and $r6LiveUntouched -and $r6LeftoverScratch -eq 0 -and $r6BadTarget.exit_code -eq 1 -and $r6BadReview.exit_code -eq 1 -and $r6BadExt.exit_code -eq 1 -and $r6InsideGame.exit_code -eq 1 -and $r6InsideTools.exit_code -eq 1 -and $sentinelKept -and $r6NodeEnv.exit_code -eq 0) `
        "proto_reg6_build_runner_gameinfo_scratch_isolation_and_env_clear" `
        "buildExit=$($rbR6.exit_code), gameArgOk=$r6GameArgOk, orderOk=$r6OrderOk, liveUntouched=$r6LiveUntouched, scratchLeft=$r6LeftoverScratch, sentinelKept=$sentinelKept, badTarget=$($r6BadTarget.exit_code), badReview=$($r6BadReview.exit_code), badExt=$($r6BadExt.exit_code), insideGame=$($r6InsideGame.exit_code), insideTools=$($r6InsideTools.exit_code), nodeEnvExit=$($r6NodeEnv.exit_code)"

    # REG #7: Missing gameinfo.gi preflight fails fast BEFORE invoking compiler (0 compiler invocations, 0 scratch dirs)
    $r7Repo = Join-Path $tmpRoot "repo_r7"
    $r7Dota = Join-Path $tmpRoot "dota_r7_nogi"
    New-Item -ItemType Directory -Path (Join-Path $r7Dota "game\dota") -Force | Out-Null
    $null = Seed-ProvenanceRepo $r7Repo "enlarged_9000"
    $r7CallLog = Join-Path $tmpRoot "r7_compiler_calls.log"
    $r7SpyCompiler = Write-SyntheticCompilerStub (Join-Path $tmpRoot "stub_r7_spy") -CallLogPath $r7CallLog
    $r7Run = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r7Repo, "-DotaRoot", $r7Dota,
        "-GeometryProfile", "enlarged_9000", "-CompilerExe", $r7SpyCompiler, "-AllowSyntheticCompilerForTest")
    $r7Calls = if (Test-Path -LiteralPath $r7CallLog) { @(Get-Content -LiteralPath $r7CallLog).Count } else { 0 }
    $r7Scratch = @(Get-ChildItem -LiteralPath (Join-Path $r7Dota "game\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count
    Assert-Test ($r7Run.exit_code -eq 1 -and $r7Run.stdout.Contains("gameinfo.gi not found") -and $r7Calls -eq 0 -and $r7Scratch -eq 0) `
        "proto_reg7_gameinfo_preflight_blocks_before_compiler" `
        "exit=$($r7Run.exit_code), calls=$r7Calls, scratch=$r7Scratch"

    # REG #8: Real powershell.exe -File CLI syntax (-ProbeOnly non-destructive, comma-separated -CompileTargets map,panorama, malformed trailing comma rejected)
    $r8Repo = Join-Path $tmpRoot "repo_r8"
    $r8Dota = Join-Path $tmpRoot "dota_r8"
    Seed-FakeDotaRoot $r8Dota
    Write-Utf8 (Join-Path $r8Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk") "LIVE_PKG3_R8"
    $r8Info = Seed-ProvenanceRepo $r8Repo "enlarged_9000"
    $r8SentinelMan = Join-Path $tmpRoot "r8_keep.build.json"
    Write-Utf8 $r8SentinelMan '{"keep":"PROBE"}'
    $r8Probe = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r8Repo, "-DotaRoot", $r8Dota,
        "-GeometryProfile", "enlarged_9000", "-OutManifest", $r8SentinelMan,
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest", "-ProbeOnly")
    $r8ProbeCleanRepo = (Run-Git $r8Repo @("status", "--porcelain")) -eq ""
    $r8ProbeManKept = (Test-Path -LiteralPath $r8SentinelMan) -and ((Get-Content -Raw $r8SentinelMan) -ceq '{"keep":"PROBE"}')
    $r8ProbeLiveKept = (Get-Content -Raw (Join-Path $r8Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk")) -ceq "LIVE_PKG3_R8"
    $r8ProbeScratch = @(Get-ChildItem -LiteralPath (Join-Path $r8Dota "game\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count +
                      @(Get-ChildItem -LiteralPath (Join-Path $r8Dota "content\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count
    $r8BadComma = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r8Repo, "-DotaRoot", $r8Dota,
        "-GeometryProfile", "enlarged_9000", "-CompileTargets", "map,",
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r8Comma = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $buildScript,
        "-ReqId", "prov-pkg61", "-RepoRoot", $r8Repo, "-DotaRoot", $r8Dota,
        "-GeometryProfile", "enlarged_9000", "-CompileTargets", "map,panorama",
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r8CommaMan = if (Test-Path -LiteralPath $r8Info.manifest_file) { Get-Content -LiteralPath $r8Info.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $r8BothTargets = ($null -ne $r8CommaMan -and $r8CommaMan.allowed_outputs.Count -ge 9)
    Assert-Test ($r8Probe.exit_code -eq 0 -and $r8Probe.stdout.Contains("[PASS] Probe completed") -and $r8ProbeCleanRepo -and $r8ProbeManKept -and $r8ProbeLiveKept -and $r8ProbeScratch -eq 0 -and $r8BadComma.exit_code -eq 1 -and $r8Comma.exit_code -eq 0 -and $r8BothTargets) `
        "proto_reg8_cli_comma_targets_and_probe_only_non_destructive" `
        "probeExit=$($r8Probe.exit_code), cleanRepo=$r8ProbeCleanRepo, manKept=$r8ProbeManKept, liveKept=$r8ProbeLiveKept, scratch=$r8ProbeScratch, badComma=$($r8BadComma.exit_code), commaExit=$($r8Comma.exit_code), bothTargets=$r8BothTargets"

    # REG #9: Integrated E2E process_handoff.ps1 -> REAL run_validators.ps1 -> REAL validate_kv_and_static.ps1 (inherited StrictMode!) -> REAL install_local.ps1 atomic COMMITTED
    $r9Repo = Join-Path $tmpRoot "repo_r9_realval"
    $r9Dota = Join-Path $tmpRoot "dota_r9_realval"
    $r9Backup = Join-Path $tmpRoot "backup_r9_realval"
    Seed-FakeDotaRoot $r9Dota
    New-Item -ItemType Directory -Path $r9Backup -Force | Out-Null
    $r9Info = Seed-ProvenanceRepo $r9Repo "enlarged_9000"
    # Replace stub run_validators.ps1 with REAL run_validators.ps1 + REAL validate_kv_and_static.ps1 + REAL validate_modifier_api.lua + real KV/ET anchors
    foreach ($realTool in @("run_validators.ps1", "validate_kv_and_static.ps1", "validate_modifier_api.lua")) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $realTool) -Destination (Join-Path $r9Repo "tools\$realTool") -Force
    }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "schemas") -Destination (Join-Path $r9Repo "tools\schemas") -Recurse -Force
    Write-Utf8 (Join-Path $r9Repo "tools\smoke_mock_dota.lua") "print('[PASS] Minimal L2 stub for E2E process_handoff test')`n"
    Write-Utf8 (Join-Path $r9Info.game_dir "scripts\npc\npc_abilities_custom.txt") "`"DOTAAbilities`"`n{`n `"Version`" `"1`"`n `"wc_test_passive`" { `"BaseClass`" `"ability_lua`" `"ScriptFile`" `"addon_game_mode`" `"AbilityBehavior`" `"DOTA_ABILITY_BEHAVIOR_PASSIVE`" `"AbilityManaCost`" `"0`" `"AbilityCooldown`" `"0`" }`n}`n"
    Write-Utf8 (Join-Path $r9Info.game_dir "scripts\vscripts\addon_game_mode.lua") "function Activate()`n return true`nend`n"
    Write-Utf8 (Join-Path $r9Info.game_dir "scripts\vscripts\winter\bosses\elder_titan.lua") "local M = {}`nfunction M.castEarthSplitter()`n ParticleManager:CreateParticle('particles/test.vpcf', 0, nil)`nend`nreturn M`n"
    Write-Utf8 (Join-Path $r9Info.game_dir "scripts\vscripts\winter\bosses\titan_splitter.lua") "local S = {}`nreturn S`n"
    $null = Run-Git $r9Repo @("add", "-A")
    $null = Run-Git $r9Repo @("commit", "-m", "wire real validators for integrated E2E test")
    $r9Sha = Run-Git $r9Repo @("rev-parse", "HEAD")
    $r9Tree = Run-Git $r9Repo @("rev-parse", "HEAD^{tree}")
    $r9RevObj = Get-Content -LiteralPath $r9Info.rev_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $r9RevObj.reviewed_commit_sha = $r9Sha
    $r9RevObj.reviewed_tree_sha = $r9Tree
    Write-Utf8 $r9Info.rev_file (($r9RevObj | ConvertTo-Json -Depth 6) + "`n")
    $null = Run-Git $r9Repo @("add", "handoff/")
    $null = Run-Git $r9Repo @("commit", "-m", "update review SHA for real validator E2E test")
    $r9Build = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r9Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r9Repo, "-DotaRoot", $r9Dota,
        "-GeometryProfile", "enlarged_9000", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r9Handoff = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r9Repo "tools\process_handoff.ps1"),
        "-RequestFile", $r9Info.req_file, "-BuildManifest", $r9Info.manifest_file,
        "-DotaRoot", $r9Dota, "-BackupDir", $r9Backup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $r9LiveVpk = Join-Path $r9Dota "game\dota_addons\winter_coop\maps\winter_coliseum.vpk"
    $r9RealL1Ran = $r9Handoff.stdout.Contains("=== L1_STATIC Validator") -and $r9Handoff.stdout.Contains("L1_KV_GRAMMAR")
    $r9Committed = ($r9Handoff.exit_code -eq 0 -and $r9Handoff.stdout.Contains("[STATUS] COMMITTED") -and (Test-Path -LiteralPath $r9LiveVpk) -and ((Get-Content -Raw $r9LiveVpk) -ceq "COMPILED_VPK_V2_9000"))
    Assert-Test ($r9Build.exit_code -eq 0 -and $r9RealL1Ran -and $r9Committed) `
        "proto_reg9_integrated_real_validator_via_process_handoff" `
        "buildExit=$($r9Build.exit_code), handoffExit=$($r9Handoff.exit_code), realL1Ran=$r9RealL1Ran, committed=$r9Committed"

    # REG #10: Honest verified artifact reuse (-ReuseManifest) preserves Guard 2, blocks tampered artifacts, blocks changed compile inputs, blocks chained reuse
    $r10Repo = Join-Path $tmpRoot "repo_r10_reuse"
    $r10Dota = Join-Path $tmpRoot "dota_r10_reuse"
    $r10Backup = Join-Path $tmpRoot "backup_r10_reuse"
    Seed-FakeDotaRoot $r10Dota
    New-Item -ItemType Directory -Path $r10Backup -Force | Out-Null
    $r10Info = Seed-ProvenanceRepo $r10Repo "enlarged_9000"
    # Step A: Initial compile on commit A
    $r10BuildA = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r10Repo, "-DotaRoot", $r10Dota,
        "-GeometryProfile", "enlarged_9000", "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $r10PriorManCopy = Join-Path $tmpRoot "r10_prior.build.json"
    Copy-Item -LiteralPath $r10Info.manifest_file -Destination $r10PriorManCopy -Force
    $r10PriorSha = $r10Info.sha

    # Step B: Commit a Lua-only fix (commit B) without touching any map/texture/panorama source!
    Write-Utf8 (Join-Path $r10Info.game_dir "scripts\vscripts\addon_game_mode.lua") "-- PROV LUA V2 (L3 fix only)`n"
    $null = Run-Git $r10Repo @("add", "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/addon_game_mode.lua")
    $null = Run-Git $r10Repo @("commit", "-m", "lua-only fix after compile")
    $r10ShaB = Run-Git $r10Repo @("rev-parse", "HEAD")
    $r10TreeB = Run-Git $r10Repo @("rev-parse", "HEAD^{tree}")
    $r10RevB = Get-Content -LiteralPath $r10Info.rev_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $r10RevB.reviewed_commit_sha = $r10ShaB
    $r10RevB.reviewed_tree_sha = $r10TreeB
    Write-Utf8 $r10Info.rev_file (($r10RevB | ConvertTo-Json -Depth 6) + "`n")
    $null = Run-Git $r10Repo @("add", "handoff/reviews/prov-pkg61.json")
    $null = Run-Git $r10Repo @("commit", "-m", "review commit B")

    # In-place -ReuseManifest (NO -DotaRoot, NO compiler needed!)
    $r10Reuse = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r10Repo, "-GeometryProfile", "enlarged_9000",
        "-ReuseManifest", $r10Info.manifest_file, "-AllowSyntheticCompilerForTest")
    $r10ManB = if (Test-Path -LiteralPath $r10Info.manifest_file) { Get-Content -LiteralPath $r10Info.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $r10HasReusedFrom = ($null -ne $r10ManB -and $null -ne $r10ManB.reused_from -and $r10ManB.reused_from.prior_reviewed_commit_sha -ceq $r10PriorSha.ToLowerInvariant() -and $r10ManB.reviewed_commit_sha -ceq $r10ShaB.ToLowerInvariant())
    $r10HandoffB = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\process_handoff.ps1"),
        "-RequestFile", $r10Info.req_file, "-BuildManifest", $r10Info.manifest_file,
        "-DotaRoot", $r10Dota, "-BackupDir", $r10Backup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")

    # Negative 1: Chained reuse disallowed
    $r10ChainFail = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r10Repo, "-GeometryProfile", "enlarged_9000",
        "-ReuseManifest", $r10Info.manifest_file, "-OutManifest", "$tmpRoot\chain.build.json", "-AllowSyntheticCompilerForTest")

    # Negative 2: Tampered compiled artifact on disk blocks -ReuseManifest
    $r10VpkPath = Join-Path $r10Info.game_dir "maps\winter_coliseum.vpk"
    Write-Utf8 $r10VpkPath "TAMPERED_VPK"
    $r10TamperFail = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r10Repo, "-GeometryProfile", "enlarged_9000",
        "-ReuseManifest", $r10PriorManCopy, "-OutManifest", "$tmpRoot\tamper.build.json", "-AllowSyntheticCompilerForTest")
    Write-Utf8 $r10VpkPath "COMPILED_VPK_V2_9000"

    # Negative 3: Changing a Panorama source (winter.css) between commit A and commit C blocks -ReuseManifest!
    Write-Utf8 (Join-Path $r10Info.content_dir "panorama\styles\custom_game\winter.css") "/* css v2 changed! */`n"
    $null = Run-Git $r10Repo @("add", "files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/styles/custom_game/winter.css")
    $null = Run-Git $r10Repo @("commit", "-m", "change panorama source")
    $r10ShaC = Run-Git $r10Repo @("rev-parse", "HEAD")
    $r10TreeC = Run-Git $r10Repo @("rev-parse", "HEAD^{tree}")
    $r10RevC = Get-Content -LiteralPath $r10Info.rev_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $r10RevC.reviewed_commit_sha = $r10ShaC
    $r10RevC.reviewed_tree_sha = $r10TreeC
    Write-Utf8 $r10Info.rev_file (($r10RevC | ConvertTo-Json -Depth 6) + "`n")
    $null = Run-Git $r10Repo @("add", "handoff/reviews/prov-pkg61.json")
    $null = Run-Git $r10Repo @("commit", "-m", "review commit C")
    $r10SrcChangedFail = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $r10Repo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $r10Repo, "-GeometryProfile", "enlarged_9000",
        "-ReuseManifest", $r10PriorManCopy, "-OutManifest", "$tmpRoot\srcchg.build.json", "-AllowSyntheticCompilerForTest")

    Assert-Test ($r10BuildA.exit_code -eq 0 -and $r10Reuse.exit_code -eq 0 -and $r10HasReusedFrom -and $r10HandoffB.exit_code -eq 0 -and $r10HandoffB.stdout.Contains("[STATUS] COMMITTED") -and $r10ChainFail.exit_code -eq 1 -and $r10TamperFail.exit_code -eq 1 -and $r10SrcChangedFail.exit_code -eq 1 -and $r10SrcChangedFail.stdout.Contains("Compile input(s) changed")) `
        "proto_reg10_reuse_manifest_honest_provenance_and_guards" `
        "buildA=$($r10BuildA.exit_code), reuseExit=$($r10Reuse.exit_code), reusedFromOk=$r10HasReusedFrom, handoffB=$($r10HandoffB.exit_code), chainFail=$($r10ChainFail.exit_code), tamperFail=$($r10TamperFail.exit_code), srcChgFail=$($r10SrcChangedFail.exit_code)"

    # ========================================================================
    # Package 6.1 §3: AST Installer CLI Interface Regression Test
    # ========================================================================
    $validCliFlags = Get-ProcessHandoffAstFlags $handoffScript
    $cliScanTargets = @(
        (Join-Path $repoRoot "HANDOFF.md"),
        (Join-Path $repoRoot "handoff\reviews"),
        (Join-Path $repoRoot "docs"),
        (Join-Path $repoRoot "tools")
    )
    $cliViolations = New-Object System.Collections.Generic.List[string]
    foreach ($scanTarget in $cliScanTargets) {
        if (-not (Test-Path -LiteralPath $scanTarget)) { continue }
        $files = @(Get-ChildItem -LiteralPath $scanTarget -File -Recurse -ErrorAction SilentlyContinue | Where-Object {
            ($_.Extension -ieq ".md" -or $_.Extension -ieq ".ps1") -and ($_.FullName -ine $PSCommandPath)
        })
        foreach ($f in $files) {
            $relLabel = $f.FullName.Substring($repoRoot.Length + 1).Replace('\', '/')
            $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
            foreach ($v in (Find-InvalidProcessHandoffCliFlags $text $relLabel $validCliFlags)) {
                $cliViolations.Add($v)
            }
        }
    }
    # Self-test: prove our AST scanner catches obsolete -RequestPath (unquoted, backtick-wrapped, and double-quoted)
    # and does NOT false-positive on prose referencing valid flags.
    $selfCatch1 = @(Find-InvalidProcessHandoffCliFlags "powershell -File tools/process_handoff.ps1 -RequestPath handoff/requests/x.json" "selftest1" $validCliFlags)
    $selfCatch2 = @(Find-InvalidProcessHandoffCliFlags 'Run `tools/process_handoff.ps1` -RequestPath handoff/requests/x.json' "selftest2" $validCliFlags)
    $selfCatch3 = @(Find-InvalidProcessHandoffCliFlags 'powershell -File "tools/process_handoff.ps1" -RequestPath "handoff/requests/x.json"' "selftest3" $validCliFlags)
    $selfOkProse = @(Find-InvalidProcessHandoffCliFlags 'Params of `tools/process_handoff.ps1`: `-RequestFile`, `-BuildManifest`.' "selftest4" $validCliFlags)
    $selfOkAll = ($selfCatch1.Count -eq 1 -and $selfCatch1[0].Contains("-RequestPath") -and
                  $selfCatch2.Count -eq 1 -and $selfCatch2[0].Contains("-RequestPath") -and
                  $selfCatch3.Count -eq 1 -and $selfCatch3[0].Contains("-RequestPath") -and
                  $selfOkProse.Count -eq 0)
    Assert-Test ($cliViolations.Count -eq 0 -and $selfOkAll -and $validCliFlags.Contains("RequestFile") -and $validCliFlags.Contains("BuildManifest") -and $validCliFlags.Contains("AllowSyntheticManifestForTest")) `
        "doc_cli_flags_match_process_handoff_params" `
        "validFlags=$($validCliFlags.Count), violations=$($cliViolations.Count), selfOk=$selfOkAll, bad=$($cliViolations -join '; ')"

    # ========================================================================
    # L3 Track A: court_vmat_g_tspecular_<8hex>.vtex_c contract + RERL checks
    # ========================================================================
    Write-Output "--- L3 Track A Specular & RERL Dependency Tests ---"

    . $contractScript
    $specValidRel = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex_c"
    $specInvalidRel = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_vmat_g_tspecular_BAD.vtex_c"
    $specRule = Get-DerivedArtifactRule $specValidRel
    $specRuleOk = ($null -ne $specRule -and $specRule.obsolete_group -ceq "wc_frost_court_specular_vtex" -and -not (Test-AllowedDerivedArtifactPath $specInvalidRel))

    $specRepo = Join-Path $tmpRoot "repo_spec"
    $specDota = Join-Path $tmpRoot "dota_spec"
    $specBackup = Join-Path $tmpRoot "backup_spec"
    Seed-FakeDotaRoot $specDota
    New-Item -ItemType Directory -Path $specBackup -Force | Out-Null
    $specInfo = Seed-ProvenanceRepo $specRepo "inner_5280"
    $noSpecCompiler = Write-SyntheticCompilerStub (Join-Path $tmpRoot "stub_nospec") -OmitSpecular

    # 1. Missing specular .vtex_c when court.vmat has F_SPECULAR "1" MUST fail fast
    $specMissRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $specRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $specRepo, "-DotaRoot", $specDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $noSpecCompiler, "-AllowSyntheticCompilerForTest")
    $specMissBlocked = ($specMissRun.exit_code -eq 1 -and $specMissRun.stdout.Contains("wc_frost_court_specular_vtex") -and -not (Test-Path -LiteralPath $specInfo.manifest_file))

    # 2. Normal build rotates obsolete 00000000 -> 99aabbcc in repo, manifest, and installed Dota dir
    $specOkRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $specRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $specRepo, "-DotaRoot", $specDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-AllowSyntheticCompilerForTest")
    $specOldRepoRel = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_vmat_g_tspecular_00000000.vtex_c"
    $specNewRepoRel = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_vmat_g_tspecular_99aabbcc.vtex_c"
    $specManObj = if (Test-Path -LiteralPath $specInfo.manifest_file) { Get-Content -LiteralPath $specInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $specOldGoneRepo = -not (Test-Path -LiteralPath (Join-Path $specInfo.game_dir "materials\wc_frost\court_vmat_g_tspecular_00000000.vtex_c"))
    $specNewExistsRepo = Test-Path -LiteralPath (Join-Path $specInfo.game_dir "materials\wc_frost\court_vmat_g_tspecular_99aabbcc.vtex_c")
    $specManOk = ($null -ne $specManObj -and (@($specManObj.allowed_outputs) -contains $specNewRepoRel) -and (@($specManObj.deleted_obsolete_outputs) -contains $specOldRepoRel))
    $specReqPath = Join-Path $tmpRoot "spec_inner_req.json"
    $specReqObj = Get-Content -LiteralPath $specInfo.req_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $specReqObj | Add-Member -NotePropertyName "geometry_profile" -NotePropertyValue "inner_5280"
    Write-Utf8 $specReqPath (($specReqObj | ConvertTo-Json -Depth 6) + "`n")
    $specHandoff = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $specRepo "tools\process_handoff.ps1"),
        "-RequestFile", $specReqPath, "-BuildManifest", $specInfo.manifest_file,
        "-DotaRoot", $specDota, "-BackupDir", $specBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")
    $specOldGoneLive = -not (Test-Path -LiteralPath (Join-Path $specDota "game\dota_addons\winter_coop\materials\wc_frost\court_vmat_g_tspecular_00000000.vtex_c"))
    $specNewExistsLive = Test-Path -LiteralPath (Join-Path $specDota "game\dota_addons\winter_coop\materials\wc_frost\court_vmat_g_tspecular_99aabbcc.vtex_c")

    # 3. Undeclared extra specular .vtex_c blocked by Guard 2
    $extraSpecVtex = Join-Path $specInfo.game_dir "materials\wc_frost\court_vmat_g_tspecular_deadbeef.vtex_c"
    Write-Utf8 $extraSpecVtex "UNDECLARED_SPECULAR"
    $specUndecl = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $specRepo "tools\install_local.ps1"),
        "-DotaRoot", $specDota, "-RepoRoot", $specRepo, "-BackupDir", $specBackup,
        "-ExpectedBranch", "dev/r7-trunk", "-RequireClean", "-RequireVerified",
        "-ReviewFile", $specInfo.rev_file, "-BuildManifest", $specInfo.manifest_file,
        "-ExpectedProfile", "inner_5280", "-RequestId", "prov-pkg61", "-SkipOriginCheck", "-IgnoreDotaProcess", "-ForceReinstall", "-AllowSyntheticManifestForTest")
    Remove-Item -LiteralPath $extraSpecVtex -Force

    Assert-Test ($specRuleOk -and $specMissBlocked -and $specOkRun.exit_code -eq 0 -and $specOldGoneRepo -and $specNewExistsRepo -and $specManOk -and $specHandoff.exit_code -eq 0 -and $specOldGoneLive -and $specNewExistsLive -and $specUndecl.exit_code -ne 0 -and $specUndecl.stdout.Contains("Guard 2 FAILED")) `
        "proto_l3a_court_specular_vtex_contract_and_hash_rotation" `
        "ruleOk=$specRuleOk, missBlocked=$specMissBlocked, buildExit=$($specOkRun.exit_code), oldGoneRepo=$specOldGoneRepo, newRepo=$specNewExistsRepo, manOk=$specManOk, handoffExit=$($specHandoff.exit_code), oldGoneLive=$specOldGoneLive, newLive=$specNewExistsLive, undeclExit=$($specUndecl.exit_code)"

    # RERL dependency check tests (patch-7052 format, .vtex without _c, DATA-block ignore, fail-fast on missing dep/exit/no-RERL)
    $rerlRepo = Join-Path $tmpRoot "repo_rerl"
    $rerlDota = Join-Path $tmpRoot "dota_rerl"
    Seed-FakeDotaRoot $rerlDota
    $rerlInfo = Seed-ProvenanceRepo $rerlRepo "inner_5280"
    $riOk = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_ok") -Mode "ok"
    $riQuoted = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_quoted") -Mode "ok_quoted"
    $riMissing = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_missing") -Mode "missing_dep"
    $riFail = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_fail") -Mode "fail_exit"
    $riNoRerl = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_norerl") -Mode "no_rerl"

    $rerlOkRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlRepo, "-DotaRoot", $rerlDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riOk, "-AllowSyntheticCompilerForTest")
    $rerlManObj = if (Test-Path -LiteralPath $rerlInfo.manifest_file) { Get-Content -LiteralPath $rerlInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $rerlOkMeta = ($null -ne $rerlManObj -and $rerlManObj.verification_results.compile_exit_codes.'rerl:court.vmat_c' -eq 0 -and $rerlManObj.verification_results.compile_exit_codes.'rerl:winter_coliseum.vmat_c' -eq 0 -and [bool]$rerlManObj.tool_versions.resourceinfo.synthetic)

    # Quoted Valve header format ('--- Data for block "RERL" ---') + unknown block ('XXXX') bleed isolation
    $rerlQuotedRepo = Join-Path $tmpRoot "repo_rerl_quoted"
    $rerlQuotedDota = Join-Path $tmpRoot "dota_rerl_quoted"
    Seed-FakeDotaRoot $rerlQuotedDota
    $null = Seed-ProvenanceRepo $rerlQuotedRepo "inner_5280"
    $rerlQuotedRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlQuotedRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlQuotedRepo, "-DotaRoot", $rerlQuotedDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riQuoted, "-AllowSyntheticCompilerForTest")

    # Clean fresh repo for negative RERL tests to confirm refusal, ZERO copy-back, and stale manifest removal
    $rerlNegRepo = Join-Path $tmpRoot "repo_rerl_neg"
    $rerlNegDota = Join-Path $tmpRoot "dota_rerl_neg"
    Seed-FakeDotaRoot $rerlNegDota
    $rerlNegInfo = Seed-ProvenanceRepo $rerlNegRepo "inner_5280"
    # Non-resourceinfo.exe refused without -AllowSyntheticCompilerForTest (must run on clean repo with fake rc + pak01_dir.vpk!)
    $rerlRefusedDota = Join-Path $tmpRoot "dota_rerl_refused"
    Seed-FakeDotaRoot $rerlRefusedDota
    Write-Utf8 (Join-Path $rerlRefusedDota "game\dota\pak01_dir.vpk") "DUMMY_PAK01"
    Write-Utf8 (Join-Path $rerlRefusedDota "game\bin\win64\resourcecompiler.exe") "DUMMY_RC"
    $rerlRefused = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlNegRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlNegRepo, "-DotaRoot", $rerlRefusedDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map", "-ResourceInfoExe", $riOk)
    Write-Utf8 $rerlNegInfo.manifest_file '{"stale":true}'
    $rerlMissRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlNegRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlNegRepo, "-DotaRoot", $rerlNegDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riMissing, "-AllowSyntheticCompilerForTest")
    $rerlNegNoCopyBack = ((Get-Content -Raw (Join-Path $rerlNegInfo.game_dir "materials\wc_frost\court.vmat_c")) -ceq "OLD_COURT_VMAT_C")
    $rerlNegStaleGone = -not (Test-Path -LiteralPath $rerlNegInfo.manifest_file)
    $rerlNegScratch = @(Get-ChildItem -LiteralPath (Join-Path $rerlNegDota "game\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count +
                      @(Get-ChildItem -LiteralPath (Join-Path $rerlNegDota "content\dota_addons") -Directory -Filter "wc_build_*" -ErrorAction SilentlyContinue).Count
    $rerlFailRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlNegRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlNegRepo, "-DotaRoot", $rerlNegDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riFail, "-AllowSyntheticCompilerForTest")
    $rerlNoBlockRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $rerlNegRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $rerlNegRepo, "-DotaRoot", $rerlNegDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")

    Assert-Test ($rerlOkRun.exit_code -eq 0 -and $rerlOkMeta -and $rerlQuotedRun.exit_code -eq 0 -and $rerlRefused.exit_code -eq 1 -and $rerlRefused.stdout.Contains("Non-resourceinfo executable") -and $rerlMissRun.exit_code -eq 1 -and $rerlMissRun.stdout.Contains("RERL dependency check FAILED") -and $rerlMissRun.stdout.Contains("court_vmat_g_tmissing_deadbeef.vtex_c") -and $rerlNegNoCopyBack -and $rerlNegStaleGone -and $rerlNegScratch -eq 0 -and $rerlFailRun.exit_code -eq 1 -and $rerlNoBlockRun.exit_code -eq 1 -and $rerlNoBlockRun.stdout.Contains("no RERL block found")) `
        "proto_l3a_rerl_dependency_check_pass_and_fail_fast" `
        "okExit=$($rerlOkRun.exit_code), quotedExit=$($rerlQuotedRun.exit_code), okMeta=$rerlOkMeta, refusedExit=$($rerlRefused.exit_code), missExit=$($rerlMissRun.exit_code), noCopyBack=$rerlNegNoCopyBack, staleGone=$rerlNegStaleGone, scratch=$rerlNegScratch, failExit=$($rerlFailRun.exit_code), noRerlExit=$($rerlNoBlockRun.exit_code)"

    # ========================================================================
    # Real Valve resourceinfo.exe -all format regression + negative tests + binary RERL + Quarantine/Resume
    # ========================================================================
    Write-Output "--- Real Valve RERL Parser, Binary RERL & Quarantine/Resume Tests ---"

    $valveCourtTxt = @"
--- Resource External Refs: ---
Id:               Resource Name:
    097D150E77772737  materials/wc_frost/court_tga_d97bc73d.vtex
`tED3B03BD5A076225`tmaterials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex

--- Resource Blocks: Count 4 ---
    -- Block 0: RERL Size: 139 bytes +5b padding
    -- Block 1: RED2 Size: 1,490 bytes +14b padding
    -- Block 2: DATA Size: 761 bytes +7b padding
    -- Block 3: INSG Size: 522 bytes +0b padding

--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (2):
        097D150E77772737 -> "materials/wc_frost/court_tga_d97bc73d.vtex"
`t`tED3B03BD5A076225 -> "materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex"

--- RED2 Block (CResourceEditInfo) ---
    m_InputDependencies = "materials/wc_frost/court_vmat_g_tred2_decoy_deadbeef.vtex"
--- DATA Block (CMaterial2) ---
    g_tColor = "materials/wc_frost/court_vmat_g_tdata_decoy_cafebabe.vtex"
--- INSG Block (CInsg) ---
    decoy = "materials/wc_frost/court_vmat_g_tinsg_decoy_11223344.vtex"
"@
    $valveOvTxt = @"
--- Resource External Refs: ---
    Id:               Resource Name:
50882AEEF476D47E  materials/overviews/winter_coliseum_tga_1a1e5769.vtex

--- Resource Blocks: Count 4 ---
    -- Block 0: RERL Size: 78 bytes +2b padding
    -- Block 1: RED2 Size: 1,228 bytes +4b padding
    -- Block 2: DATA Size: 548 bytes +12b padding
    -- Block 3: INSG Size: 345 bytes +3b padding

--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        50882AEEF476D47E -> "materials/overviews/winter_coliseum_tga_1a1e5769.vtex"
--- RED2 Block (CResourceEditInfo) ---
    m_InputDependencies = "materials/overviews/winter_coliseum_decoy_deadbeef.vtex"
"@

    $vcDeps = Get-ResourceInfoRerlVtexDeps $valveCourtTxt "materials/wc_frost/court.vmat_c"
    $voDeps = Get-ResourceInfoRerlVtexDeps $valveOvTxt "materials/overviews/winter_coliseum.vmat_c"
    $vcOk = ($vcDeps.Count -eq 2 -and $vcDeps[0] -ceq "materials/wc_frost/court_tga_d97bc73d.vtex_c" -and $vcDeps[1] -ceq "materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex_c")
    $voOk = ($voDeps.Count -eq 1 -and $voDeps[0] -ceq "materials/overviews/winter_coliseum_tga_1a1e5769.vtex_c")

    function Test-RerlThrows([string]$Txt, [string]$ExpectedSubstr) {
        try {
            $null = Get-ResourceInfoRerlVtexDeps $Txt "test.vmat_c"
            return $false
        } catch {
            return ([string]$_.Exception.Message).Contains($ExpectedSubstr)
        }
    }

    $negEmpty = Test-RerlThrows "   `r`n  " "output is empty"
    $negUsage = Test-RerlThrows "Usage: resourceinfo.exe -i <file> [-all]`n  -game <path>" "no RERL block found"
    $negRed2Only = Test-RerlThrows @"
--- Resource Blocks: Count 2 ---
    -- Block 0: RED2 Size: 1,490 bytes +14b padding
    -- Block 1: DATA Size: 761 bytes +7b padding
--- RED2 Block (CResourceEditInfo) ---
    m_InputDependencies = "materials/wc_frost/court_tga_d97bc73d.vtex"
--- DATA Block (CMaterial2) ---
    g_tColor = "materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex"
"@ "no RERL block found"
    $negCorruptBlk = Test-RerlThrows @"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        CORRUPT_GARBAGE_LINE_WITHOUT_HEX_ID
--- RED2 Block (CResourceEditInfo) ---
"@ "malformed entry in RERL block"
    $negCorruptExt = Test-RerlThrows @"
--- Resource External Refs: ---
    Id:               Resource Name:
    NOT_A_VALID_REF_ROW
--- Resource Blocks: Count 1 ---
"@ "malformed entry in Resource External Refs"
    $negCountMismatch = Test-RerlThrows @"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (2):
        097D150E77772737 - "materials/wc_frost/court_tga_d97bc73d.vtex"
--- RED2 Block (CResourceEditInfo) ---
"@ "reference count mismatch"
    $negCrossMismatch = Test-RerlThrows @"
--- Resource External Refs: ---
    Id:               Resource Name:
    097D150E77772737  materials/wc_frost/court_tga_d97bc73d.vtex
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (2):
        097D150E77772737 - "materials/wc_frost/court_tga_d97bc73d.vtex"
        ED3B03BD5A076225 - "materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex"
--- RED2 Block (CResourceEditInfo) ---
"@ "mismatch between Resource External Refs"
    $negDupBlock = Test-RerlThrows @"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        097D150E77772737 -> "materials/wc_frost/court_tga_d97bc73d.vtex"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        097D150E77772737 -> "materials/wc_frost/court_tga_d97bc73d.vtex"
"@ "duplicate RERL block"
    $negBadSep = Test-RerlThrows @"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        097D150E77772737 -- "materials/wc_frost/court_tga_d97bc73d.vtex"
"@ "malformed entry in RERL block"
    $valveDashCompatTxt = @"
--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (1):
        097D150E77772737 - "materials/wc_frost/court_tga_d97bc73d.vtex"
--- RED2 Block (CResourceEditInfo) ---
"@
    $dashCompatDeps = Get-ResourceInfoRerlVtexDeps $valveDashCompatTxt "court_dash.vmat_c"
    $dashCompatOk = ($dashCompatDeps.Count -eq 1 -and $dashCompatDeps[0] -ceq "materials/wc_frost/court_tga_d97bc73d.vtex_c")

    Assert-Test ($vcOk -and $voOk -and $dashCompatOk -and $negEmpty -and $negUsage -and $negRed2Only -and $negCorruptBlk -and $negCorruptExt -and $negCountMismatch -and $negCrossMismatch -and $negDupBlock -and $negBadSep) `
        "proto_l3a_valve_real_rerl_parser_and_negative_cases" `
        "vcOk=$vcOk, voOk=$voOk, dashOk=$dashCompatOk, empty=$negEmpty, usage=$negUsage, red2Only=$negRed2Only, corruptBlk=$negCorruptBlk, corruptExt=$negCorruptExt, countMis=$negCountMismatch, crossMis=$negCrossMismatch, dupBlk=$negDupBlock, badSep=$negBadSep"

    # Binary Source 2 RERL reader tested on REAL compiled .vmat_c binaries in repo + corrupt binary negative test
    $realCourtVmatC = Join-Path $repoRoot "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop\materials\wc_frost\court.vmat_c"
    $realOvVmatC = Join-Path $repoRoot "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop\materials\overviews\winter_coliseum.vmat_c"
    $binCourt = Get-CompiledResourceBinaryRerlVtexDeps $realCourtVmatC "court.vmat_c"
    $binOv = Get-CompiledResourceBinaryRerlVtexDeps $realOvVmatC "winter_coliseum.vmat_c"
    $binCourtOk = ($binCourt.Count -ge 1 -and ($binCourt -contains "materials/wc_frost/court_tga_d97bc73d.vtex_c"))
    $binOvOk = ($binOv.Count -ge 1 -and ($binOv -contains "materials/overviews/winter_coliseum_tga_1a1e5769.vtex_c"))
    $corruptBinPath = Join-Path $tmpRoot "corrupt_vmat.vmat_c"
    Write-Utf8 $corruptBinPath "NOT_A_SOURCE2_RESOURCE_BINARY"
    $binCorruptBlocked = $false
    try {
        $null = Get-CompiledResourceBinaryRerlVtexDeps $corruptBinPath "corrupt.vmat_c"
    } catch {
        $binCorruptBlocked = ([string]$_.Exception.Message).Contains("Binary RERL check FAILED")
    }
    Assert-Test ($binCourtOk -and $binOvOk -and $binCorruptBlocked) `
        "proto_l3a_binary_rerl_reader_real_vmat_c" `
        "binCourt=$($binCourt -join ','), binOv=$($binOv -join ','), corruptBlocked=$binCorruptBlocked"

    # Quarantine preservation on post-compile RERL failure + tampered refusal + source-change refusal + verified resume & atomic install
    $quarRepo = Join-Path $tmpRoot "repo_quar"
    $quarDota = Join-Path $tmpRoot "dota_quar"
    $quarBackup = Join-Path $tmpRoot "backup_quar"
    Seed-FakeDotaRoot $quarDota
    New-Item -ItemType Directory -Path $quarBackup -Force | Out-Null
    $quarInfo = Seed-ProvenanceRepo $quarRepo "inner_5280"
    $riValve = Write-SyntheticResourceInfoStub (Join-Path $tmpRoot "ri_valve") -Mode "ok_valve"
    $quarCallLog = Join-Path $tmpRoot "quar_compiler_calls.log"
    $quarCompiler = Write-SyntheticCompilerStub (Join-Path $tmpRoot "stub_quar_comp") -CallLogPath $quarCallLog

    # Step 1: Compile succeeds but RERL fails -> artifacts quarantined (UNVERIFIED), repo untouched, no .build.json, direct install refused
    $qFailBuild = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $quarRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $quarRepo, "-DotaRoot", $quarDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-CompilerExe", $quarCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")
    $qManifestPath = Join-Path $quarRepo "handoff\builds\quarantine\prov-pkg61\quarantine.json"
    $qExists = Test-Path -LiteralPath $qManifestPath -PathType Leaf
    $qObj = if ($qExists) { Get-Content -LiteralPath $qManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $qStatusOk = ($null -ne $qObj -and $qObj.status -ceq "QUARANTINED_UNVERIFIED")
    $qNoBuildManifest = -not (Test-Path -LiteralPath $quarInfo.manifest_file)
    $qRepoUntouched = ((Get-Content -Raw (Join-Path $quarInfo.game_dir "materials\wc_frost\court.vmat_c")) -ceq "OLD_COURT_VMAT_C")
    $qDirectInstallRefused = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $quarRepo "tools\process_handoff.ps1"),
        "-RequestFile", $quarInfo.req_file, "-BuildManifest", $qManifestPath,
        "-DotaRoot", $quarDota, "-BackupDir", $quarBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")

    # Step 2: Tamper with quarantined file -> -ResumeFromQuarantine MUST fail and leave repo untouched
    $qCourtFile = Join-Path $quarRepo "handoff\builds\quarantine\prov-pkg61\files\files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop\materials\wc_frost\court.vmat_c"
    $origQCourt = Get-Content -LiteralPath $qCourtFile -Raw
    Write-Utf8 $qCourtFile "TAMPERED_COURT_VMAT_V2"
    $qTamperResume = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $quarRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $quarRepo, "-DotaRoot", $quarDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", $qManifestPath,
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")
    Write-Utf8 $qCourtFile $origQCourt

    # Step 3: Commit a tools/-only fix (zero compile-input diffs), update review JSON, and resume with real-format valve RERL stub -> 0 recompiles + valid manifest + COMMITTED install
    $callsBeforeResume = @(Get-Content -LiteralPath $quarCallLog).Count
    Write-Utf8 (Join-Path $quarRepo "tools\rerl_fix_note.txt") "fixed parser"
    Run-Git $quarRepo @("add", "tools/rerl_fix_note.txt")
    Run-Git $quarRepo @("commit", "-m", "fix(tools): real valve RERL parser")
    $newQuarSha = (Invoke-ContractGitCapture $quarRepo @("rev-parse", "HEAD")).output
    $newQuarTree = (Invoke-ContractGitCapture $quarRepo @("rev-parse", "HEAD^{tree}")).output
    $qRevObj = Get-Content -LiteralPath $quarInfo.rev_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $qRevObj.reviewed_commit_sha = $newQuarSha
    $qRevObj.reviewed_tree_sha = $newQuarTree
    Write-Utf8 $quarInfo.rev_file (($qRevObj | ConvertTo-Json -Depth 6) + "`n")
    Run-Git $quarRepo @("add", "handoff/reviews/prov-pkg61.json")
    Run-Git $quarRepo @("commit", "-m", "chore(handoff): rebind review after tools fix")

    $qResumeOk = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $quarRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $quarRepo, "-DotaRoot", $quarDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", $qManifestPath,
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")
    $callsAfterResume = @(Get-Content -LiteralPath $quarCallLog).Count
    $qZeroRecompiles = ($callsAfterResume -eq $callsBeforeResume)
    $qCleanedUp = -not (Test-Path -LiteralPath (Join-Path $quarRepo "handoff\builds\quarantine\prov-pkg61"))
    $qResumedMan = if (Test-Path -LiteralPath $quarInfo.manifest_file) { Get-Content -LiteralPath $quarInfo.manifest_file -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
    $qResumedMetaOk = ($null -ne $qResumedMan -and $null -ne $qResumedMan.reused_from -and $qResumedMan.verification_results.compile_exit_codes.'rerl:court.vmat_c' -eq 0 -and $qResumedMan.verification_results.compile_exit_codes.'rerl:winter_coliseum.vmat_c' -eq 0)

    $qReqPath = Join-Path $tmpRoot "quar_inner_req.json"
    $qReqObj = Get-Content -LiteralPath $quarInfo.req_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $qReqObj | Add-Member -NotePropertyName "geometry_profile" -NotePropertyValue "inner_5280"
    Write-Utf8 $qReqPath (($qReqObj | ConvertTo-Json -Depth 6) + "`n")
    $qHandoffOk = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $quarRepo "tools\process_handoff.ps1"),
        "-RequestFile", $qReqPath, "-BuildManifest", $quarInfo.manifest_file,
        "-DotaRoot", $quarDota, "-BackupDir", $quarBackup, "-SkipOriginCheck", "-IgnoreDotaProcess", "-AllowSyntheticManifestForTest")

    # Step 4: Source change after quarantine MUST refuse resume (separate clean repo)
    $qSrcRepo = Join-Path $tmpRoot "repo_quar_srcchg"
    $qSrcDota = Join-Path $tmpRoot "dota_quar_srcchg"
    Seed-FakeDotaRoot $qSrcDota
    $qSrcInfo = Seed-ProvenanceRepo $qSrcRepo "inner_5280"
    $qExtDir = Join-Path $tmpRoot "ext_quar_srcchg"
    $null = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSrcRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSrcRepo, "-DotaRoot", $qSrcDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-QuarantineDir", $qExtDir, "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")
    Write-Utf8 (Join-Path $qSrcInfo.content_dir "materials\wc_frost\court.vmat") "Layer0`n{`n    F_SPECULAR `"1`"`n    TextureColor `"materials/wc_frost/court.tga`"`n    // changed`n}`n"
    Run-Git $qSrcRepo @("add", "files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/materials/wc_frost/court.vmat")
    Run-Git $qSrcRepo @("commit", "-m", "feat: change court.vmat")
    $qSrcSha = (Invoke-ContractGitCapture $qSrcRepo @("rev-parse", "HEAD")).output
    $qSrcTree = (Invoke-ContractGitCapture $qSrcRepo @("rev-parse", "HEAD^{tree}")).output
    $qSrcRev = Get-Content -LiteralPath $qSrcInfo.rev_file -Raw -Encoding UTF8 | ConvertFrom-Json
    $qSrcRev.reviewed_commit_sha = $qSrcSha
    $qSrcRev.reviewed_tree_sha = $qSrcTree
    Write-Utf8 $qSrcInfo.rev_file (($qSrcRev | ConvertTo-Json -Depth 6) + "`n")
    Run-Git $qSrcRepo @("add", "handoff/reviews/prov-pkg61.json")
    Run-Git $qSrcRepo @("commit", "-m", "chore: update review after court.vmat change")
    $qSrcChgResume = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSrcRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSrcRepo, "-DotaRoot", $qSrcDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", (Join-Path $qExtDir "quarantine.json"),
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")

    Assert-Test ($qFailBuild.exit_code -eq 1 -and $qExists -and $qStatusOk -and $qNoBuildManifest -and $qRepoUntouched -and $qDirectInstallRefused.exit_code -ne 0 -and $qTamperResume.exit_code -eq 1 -and $qResumeOk.exit_code -eq 0 -and $qZeroRecompiles -and $qCleanedUp -and $qResumedMetaOk -and $qHandoffOk.exit_code -eq 0 -and $qSrcChgResume.exit_code -eq 1 -and $qSrcChgResume.stdout.Contains("Compile input(s) changed")) `
        "proto_l3a_quarantine_unverified_and_verified_resume" `
        "failExit=$($qFailBuild.exit_code), qExists=$qExists, qStatusOk=$qStatusOk, noMan=$qNoBuildManifest, untouched=$qRepoUntouched, directRefused=$($qDirectInstallRefused.exit_code), tamperExit=$($qTamperResume.exit_code), resumeExit=$($qResumeOk.exit_code), zeroRecomp=$qZeroRecompiles, cleaned=$qCleanedUp, metaOk=$qResumedMetaOk, handoffExit=$($qHandoffOk.exit_code), srcChgExit=$($qSrcChgResume.exit_code)"

    # Security hardening tests for quarantine/resume (MAJOR #1-#3): mapgen smuggling, unsafe -QuarantineDir, partial compile_exit_codes, duplicate canonical keys
    $qSecRepo = Join-Path $tmpRoot "repo_quar_sec"
    $qSecDota = Join-Path $tmpRoot "dota_quar_sec"
    Seed-FakeDotaRoot $qSecDota
    $qSecInfo = Seed-ProvenanceRepo $qSecRepo "inner_5280"
    $qSecBadDirRepoRoot = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-QuarantineDir", $qSecRepo, "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")
    $qSecBadDirGit = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-QuarantineDir", (Join-Path $qSecRepo ".git"), "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")
    $qSecValidDir = Join-Path $tmpRoot "ext_quar_sec"
    $null = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-CompileTargets", "map",
        "-QuarantineDir", $qSecValidDir, "-CompilerExe", $okCompiler, "-ResourceInfoExe", $riNoRerl, "-AllowSyntheticCompilerForTest")
    $qSecMan = Join-Path $qSecValidDir "quarantine.json"
    $qSecOrigText = Get-Content -LiteralPath $qSecMan -Raw -Encoding UTF8

    # 1. Smuggling mapgen court.vmat inside quarantined_files MUST be blocked
    $qSmugObj = $qSecOrigText | ConvertFrom-Json
    $smugRel = "files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/materials/wc_frost/court.vmat"
    $smugAbs = Join-Path $qSecValidDir ("files\" + $smugRel.Replace('/', '\'))
    New-Item -ItemType Directory -Path (Split-Path -Parent $smugAbs) -Force | Out-Null
    Write-Utf8 $smugAbs "SMUGGLED_COURT_VMAT"
    $smugSha = (Get-FileHash -LiteralPath $smugAbs -Algorithm SHA256).Hash.ToUpperInvariant()
    $smugLen = [int64](Get-Item -LiteralPath $smugAbs).Length
    $qSmugObj.quarantined_files | Add-Member -NotePropertyName $smugRel -NotePropertyValue ([ordered]@{ rel_path = "files/$smugRel"; sha256 = $smugSha; size = $smugLen })
    $qSmugObj.source_hashes.PSObject.Properties.Remove($smugRel)
    Write-Utf8 $qSecMan (($qSmugObj | ConvertTo-Json -Depth 10) + "`n")
    $qSecSmugRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", $qSecMan,
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")

    # 2. Missing required per-target compile_exit_codes key MUST be blocked
    $qPartObj = $qSecOrigText | ConvertFrom-Json
    $qPartObj.compile_exit_codes.PSObject.Properties.Remove("map:winter_coliseum.vmap")
    Write-Utf8 $qSecMan (($qPartObj | ConvertTo-Json -Depth 10) + "`n")
    $qSecPartRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", $qSecMan,
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")

    # 3. Duplicate canonical key ("./files-...") in quarantined_files MUST be blocked
    $qDupObj = $qSecOrigText | ConvertFrom-Json
    $dupSrcKey = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court.vmat_c"
    $qDupObj.quarantined_files | Add-Member -NotePropertyName ("./" + $dupSrcKey) -NotePropertyValue $qDupObj.quarantined_files.$dupSrcKey
    Write-Utf8 $qSecMan (($qDupObj | ConvertTo-Json -Depth 10) + "`n")
    $qSecDupRun = Run-Ps @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $qSecRepo "tools\build_local_artifacts.ps1"),
        "-ReqId", "prov-pkg61", "-RepoRoot", $qSecRepo, "-DotaRoot", $qSecDota,
        "-GeometryProfile", "inner_5280", "-ResumeFromQuarantine", $qSecMan,
        "-ResourceInfoExe", $riValve, "-AllowSyntheticCompilerForTest")

    Assert-Test ($qSecBadDirRepoRoot.exit_code -eq 1 -and $qSecBadDirGit.exit_code -eq 1 -and $qSecSmugRun.exit_code -eq 1 -and $qSecSmugRun.stdout.Contains("non-compiled") -and $qSecPartRun.exit_code -eq 1 -and $qSecPartRun.stdout.Contains("missing required step") -and $qSecDupRun.exit_code -eq 1 -and $qSecDupRun.stdout.Contains("Duplicate canonical")) `
        "proto_l3a_quarantine_security_guards_mapgen_dir_codes_dups" `
        "badRoot=$($qSecBadDirRepoRoot.exit_code), badGit=$($qSecBadDirGit.exit_code), smug=$($qSecSmugRun.exit_code), part=$($qSecPartRun.exit_code), dup=$($qSecDupRun.exit_code)"

    Write-Output "--- Installer Harness Summary: $script:failCount FAIL, $script:passCount PASS ---"
    if ($script:failCount -gt 0) { exit 1 }
    exit 0
} finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
