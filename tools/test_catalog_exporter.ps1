<#
.SYNOPSIS
    Regression test harness for tools/export_dota2_catalog.ps1 (PowerShell 5.1).
.DESCRIPTION
    Creates an isolated synthetic Dota 2 installation + VPK v2 archive + tiny compiled
    mock resourceinfo.exe in %TEMP% to prove:
      1. Missing gameinfo.gi preflight -> GAME_CONTEXT_ERROR (never missing_tool).
      2. Exact Codex reproduction ("FATAL ERROR: Application unable to load gameinfo.gi
         file from directory 'dota'") -> GAME_CONTEXT_ERROR + circuit breaker + stderr_snippet.
      3. Real invocation contract (-game "<DotaRoot>\game\dota" -i "<tmpBin.*_c>" -all,
         WorkingDirectory=<DotaRoot>\game\bin\win64) parses VMDL, VPCF, and SoundEvents
         (including RED2 isolation, multiline m_attachments, nested m_flEmissionDuration,
         .vsnd_c counting, anchored RERL regex).
      4. Strict error taxonomy separation: MISSING_IN_VPK, PARSED_RERL_ONLY, TOOL_ERROR
         (exit_error + empty_output), PARTIAL_EMPTY (zero-event soundbank never inflates count),
         and missing_tool (ONLY when no tool binary exists).
      5. Category-selective resume (-ResumeMissingOnly and -Categories) preserves already-FULL
         vpk_paths.txt / items_subset.json / portraits_base.json byte-for-byte.
      6. -WhatIf, -CheckFreshnessOnly (FRESH=0 / STALE=2), and post-export sanitizer fail-fast.
    Never modifies the repository or real Dota 2 installation. Never launches Dota 2.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporterScript = Join-Path $PSScriptRoot "export_dota2_catalog.ps1"
$psExe = (Get-Command "powershell.exe").Source
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("wc_cat_test_" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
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

function Write-Utf8([string]$Path, [string]$Text) {
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    [System.IO.File]::WriteAllText($Path, $Text, $utf8NoBom)
}

function Quote-TestArg([string]$Arg) {
    if ($null -eq $Arg) { return '""' }
    if ($Arg.Length -gt 0 -and $Arg -notmatch '[\s"]') { return $Arg }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $bs = 0
    for ($i = 0; $i -lt $Arg.Length; $i++) {
        $ch = $Arg[$i]
        if ($ch -eq '\') { $bs++ }
        elseif ($ch -eq '"') { [void]$sb.Append('\', ($bs * 2) + 1); [void]$sb.Append('"'); $bs = 0 }
        else { if ($bs -gt 0) { [void]$sb.Append('\', $bs); $bs = 0 }; [void]$sb.Append($ch) }
    }
    if ($bs -gt 0) { [void]$sb.Append('\', $bs * 2) }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Run-Exporter([string[]]$ArgsList) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $psExe
    $all = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $exporterScript) + $ArgsList
    $psi.Arguments = ($all | ForEach-Object { Quote-TestArg ([string]$_) }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $p = [System.Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    $out = if ($outTask.Wait(5000)) { $outTask.Result } else { "" }
    $err = if ($errTask.Wait(5000)) { $errTask.Result } else { "" }
    return @{ exit_code = $p.ExitCode; stdout = $out; stderr = $err }
}

function Build-MockVpkV2([string]$VpkPath, [hashtable]$FilesByRelPath) {
    # Group by ext -> dir -> name
    $tree = @{}
    $dataStream = New-Object System.IO.MemoryStream
    $records = @{}
    foreach ($rel in ($FilesByRelPath.Keys | Sort-Object)) {
        $norm = $rel.Replace('\', '/')
        $dotIdx = $norm.LastIndexOf('.')
        $slashIdx = $norm.LastIndexOf('/')
        $ext = $norm.Substring($dotIdx + 1)
        $dir = if ($slashIdx -ge 0) { $norm.Substring(0, $slashIdx) } else { " " }
        $name = if ($slashIdx -ge 0) { $norm.Substring($slashIdx + 1, $dotIdx - $slashIdx - 1) } else { $norm.Substring(0, $dotIdx) }
        $bytes = $utf8NoBom.GetBytes([string]$FilesByRelPath[$rel])
        $offset = [uint32]$dataStream.Position
        $dataStream.Write($bytes, 0, $bytes.Length)
        if (-not $tree.ContainsKey($ext)) { $tree[$ext] = @{} }
        if (-not $tree[$ext].ContainsKey($dir)) { $tree[$ext][$dir] = @() }
        $tree[$ext][$dir] += @{ name = $name; offset = $offset; length = [uint32]$bytes.Length }
    }

    $treeStream = New-Object System.IO.MemoryStream
    $tbw = New-Object System.IO.BinaryWriter($treeStream, $utf8NoBom, $true)
    foreach ($ext in ($tree.Keys | Sort-Object)) {
        $tbw.Write($utf8NoBom.GetBytes($ext)); $tbw.Write([byte]0)
        foreach ($dir in ($tree[$ext].Keys | Sort-Object)) {
            $tbw.Write($utf8NoBom.GetBytes($dir)); $tbw.Write([byte]0)
            foreach ($rec in $tree[$ext][$dir]) {
                $tbw.Write($utf8NoBom.GetBytes($rec.name)); $tbw.Write([byte]0)
                $tbw.Write([uint32]0)             # CRC
                $tbw.Write([uint16]0)             # PreloadBytes
                $tbw.Write([uint16]0x7FFF)        # ArchiveIndex (inline in dir vpk)
                $tbw.Write([uint32]$rec.offset)
                $tbw.Write([uint32]$rec.length)
                $tbw.Write([uint16]0xFFFF)        # Terminator
            }
            $tbw.Write([byte]0)
        }
        $tbw.Write([byte]0)
    }
    $tbw.Write([byte]0)
    $tbw.Flush()
    $treeBytes = $treeStream.ToArray()
    $dataBytes = $dataStream.ToArray()

    $parent = Split-Path -Parent $VpkPath
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $fs = [System.IO.File]::Open($VpkPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
    try {
        $bw = New-Object System.IO.BinaryWriter($fs)
        $bw.Write([uint32]0x55AA1234)             # VPK signature
        $bw.Write([uint32]2)                      # Version 2
        $bw.Write([uint32]$treeBytes.Length)
        $bw.Write([uint32]$dataBytes.Length)
        $bw.Write([uint32]0)
        $bw.Write([uint32]0)
        $bw.Write([uint32]0)
        $bw.Write($treeBytes)
        $bw.Write($dataBytes)
        $bw.Flush()
    } finally {
        $fs.Close()
        $treeStream.Dispose()
        $dataStream.Dispose()
    }
}

function Build-MockResourceInfoExe([string]$ExePath) {
    $parent = Split-Path -Parent $ExePath
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $src = @"
using System;
using System.IO;

public class MockResourceInfo {
    public static int Main(string[] args) {
        string gameDir = null;
        string inputFile = null;
        bool hasAll = false;
        for (int i = 0; i < args.Length; i++) {
            if (args[i] == "-game" && i + 1 < args.Length) { gameDir = args[++i]; }
            else if (args[i] == "-i" && i + 1 < args.Length) { inputFile = args[++i]; }
            else if (args[i] == "-all") { hasAll = true; }
        }
        if (string.IsNullOrEmpty(gameDir) || !File.Exists(Path.Combine(gameDir, "gameinfo.gi"))) {
            Console.Error.WriteLine("FATAL ERROR: Application unable to load gameinfo.gi file from directory \"dota\"");
            return 1;
        }
        string countPath = Path.Combine(gameDir, "invocation_count.log");
        File.AppendAllText(countPath, "1\n");
        if (File.Exists(Path.Combine(gameDir, "force_gameinfo_fail.flag"))) {
            Console.Error.WriteLine("FATAL ERROR: Application unable to load gameinfo.gi file from directory \"dota\"");
            return 1;
        }
        if (string.IsNullOrEmpty(inputFile) || !File.Exists(inputFile)) {
            Console.Error.WriteLine("ERROR: Input file not found");
            return 2;
        }
        if (!hasAll) {
            Console.WriteLine("Resource Type: brief header only (18 lines without -all)");
            return 0;
        }
        string ext = Path.GetExtension(inputFile).ToLowerInvariant();
        if (!ext.EndsWith("_c")) {
            Console.Error.WriteLine("ERROR: Expected compiled *_c extension, got: " + ext);
            return 3;
        }
        string expectedCwd = Path.GetDirectoryName(typeof(MockResourceInfo).Assembly.Location);
        if (!string.Equals(Environment.CurrentDirectory.TrimEnd('\\'), expectedCwd.TrimEnd('\\'), StringComparison.OrdinalIgnoreCase)) {
            Console.Error.WriteLine("ERROR: Wrong WorkingDirectory: " + Environment.CurrentDirectory);
            return 4;
        }
        string tag = File.ReadAllText(inputFile).Trim();
        if (tag == "VMDL_OK") {
            Console.WriteLine("Resource Type: vmdl");
            Console.WriteLine("--- Block: RERL ---");
            Console.WriteLine("  materials/heroes/elder_titan/elder_titan.vmat");
            Console.WriteLine("--- Block: DATA ---");
            Console.WriteLine("m_vMinBounds = [ -48.0, -48.0, 0.0 ]");
            Console.WriteLine("m_vMaxBounds = [ 48.0, 48.0, 140.0 ]");
            Console.WriteLine("m_attachments = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_name = \"attach_hitloc\"");
            Console.WriteLine("  },");
            Console.WriteLine("  {");
            Console.WriteLine("    m_name = \"attach_attack1\"");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            Console.WriteLine("m_materialGroups = [ {");
            Console.WriteLine("  m_name = \"default\"");
            Console.WriteLine("} ]");
            Console.WriteLine("m_meshGroups = [ \"weapon_default\" ]");
            Console.WriteLine("--- Block: ASEQ ---");
            Console.WriteLine("m_localS1SeqDescArray = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_sName = \"et_echo_stomp\"");
            Console.WriteLine("    m_activityArray = [ { m_name = \"ACT_DOTA_CAST_ABILITY_1\" } ]");
            Console.WriteLine("    m_flFPS = 30.0");
            Console.WriteLine("    m_nNumFrames = 63");
            Console.WriteLine("    m_bLooping = false");
            Console.WriteLine("    m_eventArray = [ { m_name = \"AE_CL_PLAYSOUND\" } ]");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            return 0;
        }
        if (tag == "VPCF_OK") {
            Console.WriteLine("Resource Type: vpcf");
            Console.WriteLine("--- Block: RERL ---");
            Console.WriteLine("  models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire.vpcf_c");
            Console.WriteLine("  sounds/weapons/hero/ancient_apparition/ice_vortex.vsnd_c");
            Console.WriteLine("--- Block: DATA ---");
            Console.WriteLine("data = \"harmless lowercase body key must not split DATA block\"");
            Console.WriteLine("m_nControlPointNumber = 0");
            Console.WriteLine("m_nRadiusControlPoint = 5");
            Console.WriteLine("m_nCPField = 9");
            Console.WriteLine("m_ChildRef = resource:\"particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex_b.vpcf_c\"");
            Console.WriteLine("C_OP_ContinuousEmitter");
            Console.WriteLine("m_flEmissionDuration = { m_nType = \"PF_TYPE_LITERAL\" m_flLiteralValue = 2.5 }");
            return 0;
        }
        if (tag == "VPCF_RERL_ONLY") {
            Console.WriteLine("Resource Type: vpcf");
            Console.WriteLine("--- Block: RERL ---");
            Console.WriteLine("  materials/particle/snow.vtex_c");
            return 0;
        }
        if (tag == "SND_OK") {
            Console.WriteLine("Resource Type: vsndevts");
            Console.WriteLine("--- Block: RED2 ---");
            Console.WriteLine("{");
            Console.WriteLine("  m_InputDependencies = {");
            Console.WriteLine("    file = \"fake_red2_key\"");
            Console.WriteLine("  }");
            Console.WriteLine("}");
            Console.WriteLine("--- Block: DATA ---");
            Console.WriteLine("{");
            Console.WriteLine("  Hero_ElderTitan.EchoStomp = {");
            Console.WriteLine("    type = \"dota_update_default\" // comment");
            Console.WriteLine("    base = \"dota_hero_base\"");
            Console.WriteLine("    mixgroup = \"Abilities\"");
            Console.WriteLine("    vsnd_files = [ \"sounds/weapons/hero/elder_titan/echo_stomp.vsnd_c\" ]");
            Console.WriteLine("  }");
            Console.WriteLine("}");
            return 0;
        }
        if (tag == "SND_PATCH7052") {
            Console.WriteLine("Resource Type: vsndevts");
            Console.WriteLine("--- vsndevts block RED2 (512 bytes) ---");
            Console.WriteLine("{");
            Console.WriteLine("  m_SubassetDefinitions =");
            Console.WriteLine("  {");
            Console.WriteLine("    soundevent = [ \"Hero_ElderTitan.Red2LeakTest\" ]");
            Console.WriteLine("  }");
            Console.WriteLine("  m_InputDependencies =");
            Console.WriteLine("  {");
            Console.WriteLine("    file = \"fake_red2_key\"");
            Console.WriteLine("  }");
            Console.WriteLine("}");
            Console.WriteLine("--- vsndevts block DATA (2229 bytes) ---");
            Console.WriteLine("{");
            Console.WriteLine("  Hero_ElderTitan.PreAttack =");
            Console.WriteLine("  {");
            Console.WriteLine("    type = \"dota_src1_3d\"");
            Console.WriteLine("    vsnd_files = [ \"sounds/weapons/hero/elder_titan/preattack.vsnd_c\" ]");
            Console.WriteLine("  }");
            Console.WriteLine("}");
            Console.WriteLine("--- vsndevts block STAT (64 bytes) ---");
            Console.WriteLine("{");
            Console.WriteLine("  ShouldNotLeak =");
            Console.WriteLine("  {");
            Console.WriteLine("    type = \"stat_leak\"");
            Console.WriteLine("  }");
            Console.WriteLine("}");
            return 0;
        }
        if (tag == "VMDL_PATCH7052") {
            Console.WriteLine("Resource Type: vmdl");
            Console.WriteLine("--- vmdl block RERL (256 bytes) ---");
            Console.WriteLine("  materials/heroes/elder_titan/elder_titan.vmat");
            Console.WriteLine("--- vmdl block DATA (1024 bytes) ---");
            Console.WriteLine("m_vMinBounds = [ -48.0, -48.0, 0.0 ]");
            Console.WriteLine("m_vMaxBounds = [ 48.0, 48.0, 140.0 ]");
            Console.WriteLine("--- vmdl block ASEQ (12345 bytes) ---");
            Console.WriteLine("m_localS1SeqDescArray = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_sName = \"cast1_echo_stomp_anim\"");
            Console.WriteLine("    m_activityArray = [ { m_name = \"ACT_DOTA_CAST_ABILITY_1\" } ]");
            Console.WriteLine("    m_eventArray = []");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            Console.WriteLine("--- vmdl block ANIM (54321 bytes) ---");
            Console.WriteLine("m_animArray = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_eventArray = [ { m_name = \"AE_CL_PLAYSOUND\" } ]");
            Console.WriteLine("    m_activityArray = [ { m_name = \"ACT_DOTA_CAST_ABILITY_1\" } ]");
            Console.WriteLine("    m_name = \"cast1_echo_stomp_anim\"");
            Console.WriteLine("    fps = 30.0");
            Console.WriteLine("    m_nFrames = 63");
            Console.WriteLine("    m_bLooping = false");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            Console.WriteLine("--- vmdl block MVTX (99999 bytes) ---");
            Console.WriteLine("m_name = \"ShouldNotLeak\"");
            return 0;
        }
        if (tag == "VMDL_PATCH7052_AGRP") {
            Console.WriteLine("Resource Type: vmdl");
            Console.WriteLine("--- vmdl block DATA (512 bytes) ---");
            Console.WriteLine("m_vMinBounds = [ -32.0, -32.0, 0.0 ]");
            Console.WriteLine("m_vMaxBounds = [ 32.0, 32.0, 96.0 ]");
            Console.WriteLine("--- vmdl block ASEQ (2048 bytes) ---");
            Console.WriteLine("m_localS1SeqDescArray = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_sName = \"idle_at_seq\"");
            Console.WriteLine("    m_activityArray = [ { m_name = \"ACT_DOTA_IDLE\" } ]");
            Console.WriteLine("  },");
            Console.WriteLine("  {");
            Console.WriteLine("    m_sName = \"cast_via_ref_idx\"");
            Console.WriteLine("    m_fetch = { m_localReferenceArray = [ -1, 1 ] }");
            Console.WriteLine("    m_activityArray = [ { m_name = \"ACT_DOTA_ATTACK\" } ]");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            Console.WriteLine("--- vmdl block AGRP (4096 bytes) ---");
            Console.WriteLine("m_localAnimArray = [ \"@idle_at_seq\", \"@attack_clip\" ]");
            Console.WriteLine("m_animDescArray = [");
            Console.WriteLine("  {");
            Console.WriteLine("    m_name = \"@idle_at_seq\"");
            Console.WriteLine("    m_flFPS = 24.0");
            Console.WriteLine("    m_nNumFrames = 48");
            Console.WriteLine("    m_bLooping = true");
            Console.WriteLine("  },");
            Console.WriteLine("  {");
            Console.WriteLine("    m_name = \"@attack_clip\"");
            Console.WriteLine("    fps = 30.0");
            Console.WriteLine("    m_nFrames = 30");
            Console.WriteLine("    m_eventArray = [ { m_name = \"AE_CL_STOPSOUND\" } ]");
            Console.WriteLine("  }");
            Console.WriteLine("]");
            return 0;
        }
        if (tag == "VPCF_PATCH7052") {
            Console.WriteLine("Resource Type: vpcf");
            Console.WriteLine("--- vpcf block DATA (8192 bytes) ---");
            Console.WriteLine("data = \"harmless lowercase body key must not split DATA block\"");
            Console.WriteLine("m_nControlPointNumber = 2");
            Console.WriteLine("m_nMaxParticles = 32");
            return 0;
        }
        if (tag == "SND_ZERO") {
            Console.WriteLine("Resource Type: vsndevts");
            Console.WriteLine("--- Block: DATA ---");
            Console.WriteLine("{");
            Console.WriteLine("}");
            return 0;
        }
        if (tag == "TOOL_FAIL") {
            Console.Error.WriteLine("ERROR: Corrupted resource chunk header in mock test");
            return 42;
        }
        if (tag == "EMPTY_OUT") {
            return 0;
        }
        Console.WriteLine("unrecognized gibberish output");
        return 0;
    }
}
"@
    Add-Type -TypeDefinition $src -OutputType ConsoleApplication -OutputAssembly $ExePath
}

try {
    Write-Output "=== Winter Coop Catalog Exporter Regression Test Harness ==="

    # Include spaces & parentheses in mock DotaRoot to exercise real Program Files (x86) quoting!
    $mockDota = Join-Path $tmpRoot "dota 2 (beta) mock"
    $gameDota = Join-Path $mockDota "game\dota"
    $binWin64 = Join-Path $mockDota "game\bin\win64"
    $mockResInfo = Join-Path $binWin64 "resourceinfo.exe"
    $manifestPath = Join-Path $tmpRoot "filter_manifest.json"
    $outFull = Join-Path $tmpRoot "out_full"

    Write-Utf8 (Join-Path $gameDota "steam.inf") "ClientVersion=7052`nServerVersion=7052`nPatchVersion=7052`nappID=570`n"
    Write-Utf8 (Join-Path $gameDota "gameinfo.gi") "`"GameInfo`" { game `"Dota 2`" }`n"
    Build-MockResourceInfoExe $mockResInfo

    $vpkFiles = @{
        "models/heroes/elder_titan/elder_titan.vmdl_c" = "VMDL_OK"
        "particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf_c" = "VPCF_OK"
        "particles/test/rerl_only.vpcf_c" = "VPCF_RERL_ONLY"
        "particles/test/tool_fail.vpcf_c" = "TOOL_FAIL"
        "particles/test/empty_out.vpcf_c" = "EMPTY_OUT"
        "soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts_c" = "SND_OK"
        "soundevents/game_sounds_heroes/game_sounds_zero_events.vsndevts_c" = "SND_ZERO"
        "scripts/items/items_game.txt" = "`"items_game`"`n{`n `"items`"`n {`n  `"26894`"`n  {`n   `"name`" `"Frostivus ET Weapon`"`n   `"prefab`" `"wearable`"`n   `"item_slot`" `"weapon`"`n   `"model_player`" `"models/items/elder_titan/frostivus_2018forgemaster_weapon.vmdl`"`n   `"used_by_heroes`"`n   {`n    `"npc_dota_hero_elder_titan`" `"1`"`n   }`n  }`n }`n}`n"
        "scripts/npc/portraits.txt" = "`"Portraits`"`n{`n `"models/heroes/elder_titan/elder_titan.vmdl`"`n {`n  `"cameras`"`n  {`n   `"default`"`n   {`n    `"PortraitPosition`" `"100 0 80`"`n   }`n  }`n }`n}`n"
    }
    Build-MockVpkV2 (Join-Path $gameDota "pak01_dir.vpk") $vpkFiles

    $manifestObj = [ordered]@{
        schema_version = "1.0.0"
        heroes = @("npc_dota_hero_sven")
        deferred_heroes = @()
        boss_hero_refs = @("elder_titan")
        boss_units = @()
        cosmetic_tags = @("frostivus")
        shortlist = [ordered]@{
            vmdl = @("models/heroes/elder_titan/elder_titan.vmdl")
            vpcf = @(
                "particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf",
                "particles/test/rerl_only.vpcf",
                "particles/test/tool_fail.vpcf",
                "particles/test/empty_out.vpcf",
                "particles/missing_from_vpk.vpcf"
            )
            vsndevts = @(
                "soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts",
                "soundevents/game_sounds_heroes/game_sounds_zero_events.vsndevts"
            )
        }
    }
    Write-Utf8 $manifestPath ($manifestObj | ConvertTo-Json -Depth 6)

    # T1: Exact runtime gameinfo.gi reproduction (Codex defect!) + verify 1-call circuit breaker!
    $flagPath = Join-Path $gameDota "force_gameinfo_fail.flag"
    $countLog = Join-Path $gameDota "invocation_count.log"
    if (Test-Path -LiteralPath $countLog) { Remove-Item -LiteralPath $countLog -Force }
    Write-Utf8 $flagPath "1"
    $outGi = Join-Path $tmpRoot "out_gi_runtime"
    $r1 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outGi, "-FilterManifest", $manifestPath)
    Remove-Item -LiteralPath $flagPath -Force
    if ($r1.exit_code -ne 0) { Write-Output "T1_DEBUG exit=$($r1.exit_code) STDOUT=$($r1.stdout) STDERR=$($r1.stderr)" }
    $t1Invocations = if (Test-Path -LiteralPath $countLog) { @(Get-Content -LiteralPath $countLog).Count } else { 0 }
    $meta1 = Get-Content -Raw (Join-Path $outGi "export_meta.json") | ConvertFrom-Json
    $vmdl1 = Get-Content -Raw (Join-Path $outGi "vmdl_meta.json") | ConvertFrom-Json
    $et1 = $vmdl1.entries."models/heroes/elder_titan/elder_titan.vmdl"
    Assert-Test ($r1.exit_code -eq 0 -and $t1Invocations -eq 1 -and $et1.extraction_status -eq "GAME_CONTEXT_ERROR" -and $et1.source -eq "game_context_error" -and $et1.stderr_snippet.Contains("gameinfo.gi") -and $meta1.error_breakdown.game_context_error -ge 3 -and $meta1.error_breakdown.missing_tool -eq 0) `
        "gameinfo_gi_runtime_reproduction_and_circuit_breaker" `
        "invocations=$t1Invocations, status=$($et1.extraction_status), source=$($et1.source), game_ctx_errs=$($meta1.error_breakdown.game_context_error), missing_tool=$($meta1.error_breakdown.missing_tool)"

    # T2: Missing gameinfo.gi preflight detection
    $giPath = Join-Path $gameDota "gameinfo.gi"
    $giBackup = Join-Path $tmpRoot "gameinfo.gi.bak"
    Move-Item -LiteralPath $giPath -Destination $giBackup
    $outNoGi = Join-Path $tmpRoot "out_no_gi"
    $r2 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outNoGi, "-FilterManifest", $manifestPath)
    Move-Item -LiteralPath $giBackup -Destination $giPath
    $meta2 = Get-Content -Raw (Join-Path $outNoGi "export_meta.json") | ConvertFrom-Json
    Assert-Test ($r2.exit_code -eq 0 -and $meta2.exporter_tool.gameinfo_found -eq $false -and $meta2.error_breakdown.game_context_error -ge 3 -and $meta2.error_breakdown.missing_tool -eq 0) `
        "gameinfo_gi_missing_preflight" `
        "gameinfo_found=$($meta2.exporter_tool.gameinfo_found), game_ctx_errs=$($meta2.error_breakdown.game_context_error)"

    # T3 + T4: Full valid run with -game / -all / WorkingDirectory + strict error taxonomy
    $r3 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outFull, "-FilterManifest", $manifestPath)
    if ($r3.exit_code -ne 0) { Write-Output "T3_DEBUG exit=$($r3.exit_code) STDOUT=$($r3.stdout) STDERR=$($r3.stderr)" }
    $meta3 = Get-Content -Raw (Join-Path $outFull "export_meta.json") | ConvertFrom-Json
    $vmdl3 = Get-Content -Raw (Join-Path $outFull "vmdl_meta.json") | ConvertFrom-Json
    $vpcf3 = Get-Content -Raw (Join-Path $outFull "vpcf_raw_meta.json") | ConvertFrom-Json
    $snd3  = Get-Content -Raw (Join-Path $outFull "soundevents_index.json") | ConvertFrom-Json

    $etVmdl = $vmdl3.entries."models/heroes/elder_titan/elder_titan.vmdl"
    $vmdlOk = ($etVmdl.extraction_status -eq "PARSED" -and $etVmdl.attachments -contains "attach_hitloc" -and $etVmdl.sequences.Count -eq 1 -and $etVmdl.sequences[0].frame_count -eq 63 -and $etVmdl.skins -contains "default" -and $etVmdl.bodygroups -contains "weapon_default")
    Assert-Test ($r3.exit_code -eq 0 -and $vmdlOk) `
        "valid_vmdl_parsing_with_game_all_cwd" `
        "status=$($etVmdl.extraction_status), att=$($etVmdl.attachments.Count), seq=$($etVmdl.sequences.Count)"

    $aaVpcf = $vpcf3.entries."particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf"
    $hasBogusTrunc = ($aaVpcf.rerl_deps -contains "particles/crownfall_palace_brazier_fire.vpcf")
    $vpcfOk = ($aaVpcf.extraction_status -eq "PARSED" -and ($aaVpcf.control_points_used -contains 0) -and ($aaVpcf.control_points_used -contains 5) -and -not ($aaVpcf.control_points_used -contains 9) -and -not $hasBogusTrunc -and $aaVpcf.infinite_emitter_hint -eq $false)
    Assert-Test $vpcfOk `
        "valid_vpcf_parsing_and_anchored_rerl" `
        "status=$($aaVpcf.extraction_status), cps=$($aaVpcf.control_points_used -join ','), bogusTrunc=$hasBogusTrunc, infHint=$($aaVpcf.infinite_emitter_hint)"

    $hasRed2Leak = ($null -ne $snd3.entries.PSObject.Properties["m_InputDependencies"])
    $etSnd = $snd3.entries."Hero_ElderTitan.EchoStomp"
    $sndOk = ($null -ne $etSnd -and -not $hasRed2Leak -and $etSnd.vsnd_count -eq 1 -and $etSnd.base -eq "dota_hero_base" -and $snd3.extracted_files_count -eq 1 -and $snd3.file_statuses."soundevents/game_sounds_heroes/game_sounds_zero_events.vsndevts".extraction_status -eq "PARTIAL_EMPTY")
    Assert-Test $sndOk `
        "valid_soundevents_red2_isolation_and_zero_event_honesty" `
        "files_read=$($snd3.extracted_files_count)/2, red2Leak=$hasRed2Leak, vsnd=$($etSnd.vsnd_count)"

    $missEntry = $vpcf3.entries."particles/missing_from_vpk.vpcf"
    $rerlEntry = $vpcf3.entries."particles/test/rerl_only.vpcf"
    $failEntry = $vpcf3.entries."particles/test/tool_fail.vpcf"
    $emptyEntry = $vpcf3.entries."particles/test/empty_out.vpcf"
    $taxOk = ($missEntry.extraction_status -eq "MISSING_IN_VPK" -and $missEntry.source -eq "missing_in_vpk" -and ($meta3.missing_in_vpk.vpcf -contains "particles/missing_from_vpk.vpcf") -and $rerlEntry.extraction_status -eq "PARSED_RERL_ONLY" -and $failEntry.extraction_status -eq "TOOL_ERROR" -and $failEntry.source -eq "resourceinfo_exit_error" -and $failEntry.exit_code -eq 42 -and $emptyEntry.extraction_status -eq "TOOL_ERROR" -and $emptyEntry.source -eq "resourceinfo_empty_output" -and $meta3.error_breakdown.missing_tool -eq 0)
    Assert-Test $taxOk `
        "error_taxonomy_strict_separation" `
        "miss=$($missEntry.extraction_status), rerl=$($rerlEntry.extraction_status), fail=$($failEntry.source)/$($failEntry.exit_code), empty=$($emptyEntry.source), missing_tool=$($meta3.error_breakdown.missing_tool)"

    # T5: Missing tool classification (ONLY when binary absent)
    $riBak = Join-Path $tmpRoot "resourceinfo.exe.bak"
    Move-Item -LiteralPath $mockResInfo -Destination $riBak
    $outNoTool = Join-Path $tmpRoot "out_no_tool"
    $r5 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outNoTool, "-FilterManifest", $manifestPath)
    Move-Item -LiteralPath $riBak -Destination $mockResInfo
    $vmdl5 = Get-Content -Raw (Join-Path $outNoTool "vmdl_meta.json") | ConvertFrom-Json
    Assert-Test ($r5.exit_code -eq 0 -and $vmdl5.entries."models/heroes/elder_titan/elder_titan.vmdl".source -eq "missing_tool" -and $vmdl5.entries."models/heroes/elder_titan/elder_titan.vmdl".extraction_status -eq "UNAVAILABLE") `
        "missing_tool_classified_only_when_absent" `
        "source=$($vmdl5.entries.'models/heroes/elder_titan/elder_titan.vmdl'.source)"

    # T6: -ResumeMissingOnly preserves already-FULL vpk_paths/items_subset/portraits_base byte-for-byte
    $outResume = Join-Path $tmpRoot "out_resume"
    Copy-Item -LiteralPath $outNoTool -Destination $outResume -Recurse
    $shaVpkBefore = (Get-FileHash -LiteralPath (Join-Path $outResume "vpk_paths.txt") -Algorithm SHA256).Hash
    $shaItemsBefore = (Get-FileHash -LiteralPath (Join-Path $outResume "items_subset.json") -Algorithm SHA256).Hash
    $shaPortBefore = (Get-FileHash -LiteralPath (Join-Path $outResume "portraits_base.json") -Algorithm SHA256).Hash
    $r6 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-ResumeMissingOnly")
    $shaVpkAfter = (Get-FileHash -LiteralPath (Join-Path $outResume "vpk_paths.txt") -Algorithm SHA256).Hash
    $shaItemsAfter = (Get-FileHash -LiteralPath (Join-Path $outResume "items_subset.json") -Algorithm SHA256).Hash
    $shaPortAfter = (Get-FileHash -LiteralPath (Join-Path $outResume "portraits_base.json") -Algorithm SHA256).Hash
    $meta6 = Get-Content -Raw (Join-Path $outResume "export_meta.json") | ConvertFrom-Json
    $resumeOk = ($r6.exit_code -eq 0 -and $shaVpkBefore -eq $shaVpkAfter -and $shaItemsBefore -eq $shaItemsAfter -and $shaPortBefore -eq $shaPortAfter -and ($meta6.categories_preserved -contains "vpk_paths") -and ($meta6.categories_preserved -contains "items_subset") -and ($meta6.categories_preserved -contains "portraits_base") -and ($meta6.categories_run -contains "vmdl_meta") -and $meta6.counts.vmdl_extracted -eq 1 -and $meta6.counts.items_subset -eq 1 -and $meta6.counts.portraits_base -eq 1)
    Assert-Test $resumeOk `
        "resume_missing_only_preserves_full_files" `
        "preserved=$($meta6.categories_preserved -join ','), run=$($meta6.categories_run -join ','), vmdl=$($meta6.counts.vmdl_extracted), items=$($meta6.counts.items_subset)"

    # T6b: Explicit -Categories subset runs only requested categories and preserves all others
    $shaSndBefore = (Get-FileHash -LiteralPath (Join-Path $outResume "soundevents_index.json") -Algorithm SHA256).Hash
    $r6b = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-Categories", "vmdl_meta,vpcf_raw_meta")
    $shaSndAfter = (Get-FileHash -LiteralPath (Join-Path $outResume "soundevents_index.json") -Algorithm SHA256).Hash
    $meta6b = Get-Content -Raw (Join-Path $outResume "export_meta.json") | ConvertFrom-Json
    Assert-Test ($r6b.exit_code -eq 0 -and $shaSndBefore -eq $shaSndAfter -and $meta6b.categories_run.Count -eq 2 -and ($meta6b.categories_preserved -contains "soundevents_index") -and ($meta6b.categories_preserved -contains "vpk_paths")) `
        "explicit_categories_subset_preserves_others" `
        "run=$($meta6b.categories_run -join ','), preserved=$($meta6b.categories_preserved -join ',')"

    # T6c: Cross-patch guard! Changing steam.inf to 7053 MUST reject partial -Categories and force full re-run in -ResumeMissingOnly
    Write-Utf8 (Join-Path $gameDota "steam.inf") "ClientVersion=7053`nServerVersion=7053`nPatchVersion=7053`nappID=570`n"
    $r6cPartial = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-Categories", "vmdl_meta")
    $r6cResume = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-ResumeMissingOnly")
    $meta6c = Get-Content -Raw (Join-Path $outResume "export_meta.json") | ConvertFrom-Json
    Assert-Test ($r6cPartial.exit_code -ne 0 -and $r6cResume.exit_code -eq 0 -and $meta6c.categories_run.Count -eq 8 -and $meta6c.categories_preserved.Count -eq 0 -and $meta6c.patch_version -eq "7053") `
        "cross_patch_invalidates_resume_and_blocks_partial" `
        "partialExit=$($r6cPartial.exit_code), resumeRun=$($meta6c.categories_run.Count), preserved=$($meta6c.categories_preserved.Count)"

    # T6d: Filter change on same patch 7053: partial -Categories MUST report STALE on freshness; -ResumeMissingOnly preserves vpk_paths and refreshes filter-dependent categories to FRESH!
    $manifestObj.cosmetic_tags = @("frostivus", "winter")
    Write-Utf8 $manifestPath ($manifestObj | ConvertTo-Json -Depth 6)
    $shaVpk6dBefore = (Get-FileHash -LiteralPath (Join-Path $outResume "vpk_paths.txt") -Algorithm SHA256).Hash
    $r6dPartial = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-Categories", "vmdl_meta")
    $r6dFreshAfterPartial = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-CheckFreshnessOnly")
    $r6dResume = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-ResumeMissingOnly")
    $shaVpk6dAfter = (Get-FileHash -LiteralPath (Join-Path $outResume "vpk_paths.txt") -Algorithm SHA256).Hash
    $r6dFreshAfterResume = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-CheckFreshnessOnly")
    $meta6d = Get-Content -Raw (Join-Path $outResume "export_meta.json") | ConvertFrom-Json
    Assert-Test ($r6dPartial.exit_code -eq 0 -and $r6dFreshAfterPartial.exit_code -eq 2 -and $r6dResume.exit_code -eq 0 -and $shaVpk6dBefore -eq $shaVpk6dAfter -and ($meta6d.categories_preserved -contains "vpk_paths") -and ($meta6d.categories_run -contains "items_subset") -and $r6dFreshAfterResume.exit_code -eq 0) `
        "filter_change_honest_freshness_and_vpk_preserved_resume" `
        "freshAfterPartial=$($r6dFreshAfterPartial.exit_code), freshAfterResume=$($r6dFreshAfterResume.exit_code), vpkPreserved=$($shaVpk6dBefore -eq $shaVpk6dAfter), run=$($meta6d.categories_run -join ',')"

    # T6e: Missing or corrupt export_meta.json MUST block partial -Categories (fail fast) and force full re-export in -ResumeMissingOnly
    Write-Utf8 (Join-Path $outResume "export_meta.json") "{ CORRUPT META !!!"
    $r6ePartial = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-Categories", "vmdl_meta")
    $r6eResume = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-ResumeMissingOnly")
    $meta6e = Get-Content -Raw (Join-Path $outResume "export_meta.json") | ConvertFrom-Json
    Assert-Test ($r6ePartial.exit_code -ne 0 -and $r6ePartial.stderr.Contains("Refusing partial -Categories") -and $r6eResume.exit_code -eq 0 -and $meta6e.categories_run.Count -eq 8 -and $meta6e.categories_preserved.Count -eq 0) `
        "corrupt_meta_blocks_partial_and_forces_full_resume" `
        "partialExit=$($r6ePartial.exit_code), resumeRun=$($meta6e.categories_run.Count), preserved=$($meta6e.categories_preserved.Count)"

    # T7: -WhatIf and -CheckFreshnessOnly (FRESH=0, STALE=2)
    $rWhatIf = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-WhatIf")
    $rFresh = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-CheckFreshnessOnly")
    Write-Utf8 (Join-Path $gameDota "steam.inf") "ClientVersion=7054`nServerVersion=7054`nPatchVersion=7054`nappID=570`n"
    $rStale = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-CheckFreshnessOnly")
    Assert-Test ($rWhatIf.exit_code -eq 0 -and $rWhatIf.stdout.Contains("gameinfo.gi:") -and $rFresh.exit_code -eq 0 -and $rStale.exit_code -eq 2) `
        "whatif_and_freshness_checks" `
        "whatif=$($rWhatIf.exit_code), fresh=$($rFresh.exit_code), stale=$($rStale.exit_code)"

    # T8: Hard sanitizer rejects leaked disallowed file in OutDir (assert exact sanitizer error)
    Write-Utf8 (Join-Path $gameDota "steam.inf") "ClientVersion=7053`nServerVersion=7053`nPatchVersion=7053`nappID=570`n"
    Write-Utf8 (Join-Path $outResume "items_game.txt") "LEAK"
    $rSan = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outResume, "-FilterManifest", $manifestPath, "-Categories", "vmdl_meta")
    Assert-Test ($rSan.exit_code -ne 0 -and $rSan.stderr.Contains("SAFETY SANITIZER FAILED")) `
        "sanitizer_fail_fast_on_disallowed_file" `
        "exit=$($rSan.exit_code), sanitizerMsg=$($rSan.stderr.Contains('SAFETY SANITIZER FAILED'))"

    # T9: enemy_hero_refs parsing matches enemy hero items without listing them in heroes/boss_hero_refs/shortlist/tags
    $vpkFilesEnemy = $vpkFiles.Clone()
    $vpkFilesEnemy["scripts/items/items_game.txt"] = "`"items_game`"`n{`n `"items`"`n {`n  `"26894`"`n  {`n   `"name`" `"Frostivus ET Weapon`"`n   `"prefab`" `"wearable`"`n   `"item_slot`" `"weapon`"`n   `"model_player`" `"models/items/elder_titan/frostivus_2018forgemaster_weapon.vmdl`"`n   `"used_by_heroes`"`n   {`n    `"npc_dota_hero_elder_titan`" `"1`"`n   }`n  }`n  `"188`"`n  {`n   `"name`" `"Clockwerk Default Head`"`n   `"prefab`" `"default_item`"`n   `"item_slot`" `"head`"`n   `"model_player`" `"models/heroes/rattletrap/rattletrap_head.vmdl`"`n   `"used_by_heroes`"`n   {`n    `"npc_dota_hero_rattletrap`" `"1`"`n   }`n  }`n }`n}`n"
    Build-MockVpkV2 (Join-Path $gameDota "pak01_dir.vpk") $vpkFilesEnemy
    $enemyManifestPath = Join-Path $tmpRoot "filter_manifest_enemy.json"
    $enemyManifestObj = [ordered]@{
        schema_version = "1.0.0"
        heroes = @("npc_dota_hero_sven")
        deferred_heroes = @()
        boss_hero_refs = @("elder_titan")
        enemy_hero_refs = @("rattletrap")
        boss_units = @()
        cosmetic_tags = @("frostivus")
        shortlist = [ordered]@{
            vmdl = @("models/heroes/elder_titan/elder_titan.vmdl")
            vpcf = @()
            vsndevts = @()
        }
    }
    Write-Utf8 $enemyManifestPath ($enemyManifestObj | ConvertTo-Json -Depth 6)
    $outEnemy = Join-Path $tmpRoot "out_enemy_refs"
    $rEnemy = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outEnemy, "-FilterManifest", $enemyManifestPath)
    if ($rEnemy.exit_code -ne 0) { Write-Output "T9_DEBUG exit=$($rEnemy.exit_code) STDOUT=$($rEnemy.stdout) STDERR=$($rEnemy.stderr)" }
    $itemsEnemyPath = Join-Path $outEnemy "items_subset.json"
    $hasClockDefault = $false
    $enemyCount = -1
    if (Test-Path -LiteralPath $itemsEnemyPath) {
        $itemsEnemy = Get-Content -Raw $itemsEnemyPath | ConvertFrom-Json
        $enemyCount = $itemsEnemy.count
        $hasClockDefault = (@($itemsEnemy.entries | Where-Object { $_.item_def -eq "188" -and $_.hero -eq "npc_dota_hero_rattletrap" }).Count -eq 1)
    }
    Assert-Test ($rEnemy.exit_code -eq 0 -and $hasClockDefault) `
        "enemy_hero_refs_parsed_into_items_subset" `
        "exit=$($rEnemy.exit_code), count=$enemyCount, hasClockDefault=$hasClockDefault"

    # T10: Schema 2.0.0 rich VPCF/VMDL/VMAT/Panorama HUD parsing via Source2Viewer-CLI fast single-file path
    $mockS2v = Join-Path $tmpRoot "Source2Viewer-CLI.exe"
    $s2vLog = Join-Path $tmpRoot "s2v_invocations.log"
    $s2vSrc = @"
using System;
using System.IO;

public class MockS2vCli {
    public static int Main(string[] args) {
        string input = null;
        string outDir = null;
        string vpkFile = null;
        bool decomp = false;
        for (int i = 0; i < args.Length; i++) {
            if (args[i] == "-i" && i + 1 < args.Length) input = args[++i];
            else if (args[i] == "-o" && i + 1 < args.Length) outDir = args[++i];
            else if (args[i] == "--vpk_filepath" && i + 1 < args.Length) vpkFile = args[++i];
            else if (args[i] == "-d") decomp = true;
        }
        if (string.IsNullOrEmpty(input) || string.IsNullOrEmpty(outDir) || !decomp) return 2;
        string logPath = @"$($s2vLog.Replace('\', '\\'))";
        bool isVpk = input.EndsWith(".vpk", StringComparison.OrdinalIgnoreCase);
        File.AppendAllText(logPath, (isVpk ? "VPK_FALLBACK:" + vpkFile : "FAST_FILE:" + Path.GetExtension(input)) + "\n");
        Directory.CreateDirectory(outDir);
        if (!isVpk) {
            string ext = Path.GetExtension(input).ToLowerInvariant();
            string tag = File.ReadAllText(input).Trim();
            if (tag == "S2V_NEED_FALLBACK") {
                Console.Error.WriteLine("mock single-file requires vpk fallback");
                return 9;
            }
            if (tag == "S2V_VMDL_RICH") {
                File.WriteAllText(Path.Combine(outDir, "out.vmdl"),
                    "<!-- kv3 -->\n{\n" +
                    "  m_vMinBounds = [ -48.0, -48.0, 0.0 ]\n" +
                    "  m_vMaxBounds = [ 48.0, 48.0, 140.0 ]\n" +
                    "  m_attachments = [\n" +
                    "    {\n" +
                    "      m_name = \"attach_attack1\"\n" +
                    "      m_influenceNames = [ \"weapon_bone_r\" ]\n" +
                    "      m_vInfluenceOffsets = [ [ 10.0, -5.0, 3.5 ] ]\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_localS1SeqDescArray = [\n" +
                    "    {\n" +
                    "      m_sName = \"et_echo_stomp\"\n" +
                    "      m_activityArray = [ { m_name = \"ACT_DOTA_CAST_ABILITY_1\" } ]\n" +
                    "      m_flFPS = 30.0\n" +
                    "      m_nNumFrames = 63\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_materialGroups = [ { m_name = \"default\" } ]\n" +
                    "  m_meshGroups = [ \"weapon_default\" ]\n" +
                    "  m_refMat = resource:\"materials/heroes/elder_titan/elder_titan.vmat_c\"\n" +
                    "}\n");
                return 0;
            }
            if (tag == "S2V_VPCF_RICH") {
                File.WriteAllText(Path.Combine(outDir, "out.vpcf"),
                    "<!-- kv3 -->\n{\n" +
                    "  m_nMaxParticles = 128\n" +
                    "  m_ControlPointConfigurationsList = [\n" +
                    "    {\n" +
                    "      m_name = \"preview\"\n" +
                    "      m_drivers = [\n" +
                    "        {\n" +
                    "          m_iControlPoint = 0\n" +
                    "          m_iAttachType = \"PATTACH_WORLDORIGIN\"\n" +
                    "          m_entityName = \"self\"\n" +
                    "          m_attachmentName = \"attach_hitloc\"\n" +
                    "          m_vecOffset = [ 1.0, 2.0, 3.0 ]\n" +
                    "          m_angOffset = [ 0.0, 90.0, 0.0 ]\n" +
                    "        }\n" +
                    "      ]\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_Initializers = [\n" +
                    "    {\n" +
                    "      _class = \"C_INIT_CreateWithinSphere\"\n" +
                    "      m_nControlPointNumber = 0\n" +
                    "      m_nFieldOutput = \"PF_OUTPUT_POSITION\"\n" +
                    "      m_flLifetimeMin = 0.5\n" +
                    "      m_flLifetimeMax = 1.5\n" +
                    "      m_flConstantLifespan = 1.0\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_Operators = [\n" +
                    "    {\n" +
                    "      _class = \"C_OP_SetPositionToControlPoint\"\n" +
                    "      m_nControlPointNumber = 1\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_Emitters = [\n" +
                    "    {\n" +
                    "      _class = \"C_OP_ContinuousEmitter\"\n" +
                    "      m_flEmissionDuration = { m_nType = \"PF_TYPE_LITERAL\" m_flLiteralValue = 2.5 }\n" +
                    "      m_flEmitRate = 20.0\n" +
                    "      m_nParticlesToEmit = 10\n" +
                    "      m_flStartTime = 0.25\n" +
                    "    }\n" +
                    "  ]\n" +
                    "  m_Renderers = [\n" +
                    "    { _class = \"C_OP_RenderSprites\" },\n" +
                    "    { _class = \"C_OP_RenderDeferredLight\" }\n" +
                    "  ]\n" +
                    "  m_Children = [\n" +
                    "    {\n" +
                    "      m_ChildRef = resource:\"particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex_b.vpcf_c\"\n" +
                    "      m_flDelay = 0.1\n" +
                    "      m_bEndCap = true\n" +
                    "      m_bDisableChild = false\n" +
                    "    }\n" +
                    "  ]\n" +
                    "}\n");
                return 0;
            }
            if (tag == "S2V_VMAT_RICH") {
                File.WriteAllText(Path.Combine(outDir, "out.vmat"),
                    "Layer0\n{\n" +
                    "  shader = \"global_lit_simple.vfx\"\n" +
                    "  F_SPECULAR = 1\n" +
                    "  F_ALPHA_TEST = 0\n" +
                    "  TextureColor = resource:\"materials/stone/tile_stone_000_25_color.vtex\"\n" +
                    "  TextureNormal = \"materials/stone/tile_stone_000_25_normal.tga\"\n" +
                    "  g_flSpecularScale = 0.75\n" +
                    "  g_vColorTint = [ 1.0, 0.9, 0.8, 1.0 ]\n" +
                    "}\n");
                return 0;
            }
            if (tag == "S2V_VXML_RICH") {
                File.WriteAllText(Path.Combine(outDir, "out.vxml"),
                    "<root>\n" +
                    "  <styles>\n" +
                    "    <include src=\"s2r://panorama/styles/hud/dota_hud_health_mana.vcss_c\" />\n" +
                    "  </styles>\n" +
                    "  <Panel id=\"health_mana\" class=\"HudRoot MainBar\">\n" +
                    "    <Panel id=\"Ability0\" class=\"AbilitySlot\">\n" +
                    "      <Label id=\"ManaCost\" class=\"ManaLabel\" text=\"SECRET_RAW_XML_TEXT_123\" />\n" +
                    "    </Panel>\n" +
                    "  </Panel>\n" +
                    "</root>\n");
                return 0;
            }
            return 3;
        }
        if (vpkFile != null && vpkFile.Contains("fallback_test.vpcf")) {
            File.WriteAllText(Path.Combine(outDir, "fb.vpcf"),
                "<!-- kv3 -->\n{ m_nMaxParticles = 16 m_Operators = [ { _class = \"C_OP_Decay\" m_nControlPointNumber = 2 } ] }\n");
            return 0;
        }
        return 4;
    }
}
"@
    Add-Type -TypeDefinition $s2vSrc -OutputType ConsoleApplication -OutputAssembly $mockS2v

    $vpkFilesV2 = @{
        "models/heroes/elder_titan/elder_titan.vmdl_c" = "S2V_VMDL_RICH"
        "particles/test/rich_fx.vpcf_c" = "S2V_VPCF_RICH"
        "particles/test/fallback_test.vpcf_c" = "S2V_NEED_FALLBACK"
        "materials/stone/tile_stone_000_25.vmat_c" = "S2V_VMAT_RICH"
        "panorama/layout/hud/dota_hud_health_mana.vxml_c" = "S2V_VXML_RICH"
        "panorama/layout/dashboard/ignored_dash.vxml_c" = "S2V_VXML_RICH"
        "soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts_c" = "SND_OK"
        "scripts/items/items_game.txt" = $vpkFiles["scripts/items/items_game.txt"]
        "scripts/npc/portraits.txt" = $vpkFiles["scripts/npc/portraits.txt"]
    }
    Build-MockVpkV2 (Join-Path $gameDota "pak01_dir.vpk") $vpkFilesV2

    $v2ManifestPath = Join-Path $tmpRoot "filter_manifest_v2.json"
    $v2ManifestObj = [ordered]@{
        schema_version = "2.0.0"
        heroes = @("npc_dota_hero_sven")
        deferred_heroes = @()
        boss_hero_refs = @("elder_titan")
        boss_units = @()
        cosmetic_tags = @("frostivus")
        panorama_hud_filters = @("health_mana")
        shortlist = [ordered]@{
            vmdl = @("models/heroes/elder_titan/elder_titan.vmdl")
            vpcf = @("particles/test/rich_fx.vpcf", "particles/test/fallback_test.vpcf")
            vsndevts = @("soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts")
            vmat = @("materials/stone/tile_stone_000_25.vmat")
        }
    }
    Write-Utf8 $v2ManifestPath ($v2ManifestObj | ConvertTo-Json -Depth 6)

    $outV2 = Join-Path $tmpRoot "out_v2"
    $rV2 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outV2, "-FilterManifest", $v2ManifestPath, "-S2VCli", $mockS2v)
    if ($rV2.exit_code -ne 0) { Write-Output "T10_DEBUG exit=$($rV2.exit_code) STDOUT=$($rV2.stdout) STDERR=$($rV2.stderr)" }
    $metaV2 = Get-Content -Raw (Join-Path $outV2 "export_meta.json") | ConvertFrom-Json
    $vmdlV2 = Get-Content -Raw (Join-Path $outV2 "vmdl_meta.json") | ConvertFrom-Json
    $vpcfV2 = Get-Content -Raw (Join-Path $outV2 "vpcf_raw_meta.json") | ConvertFrom-Json
    $vmatV2 = Get-Content -Raw (Join-Path $outV2 "arena_vmat_meta.json") | ConvertFrom-Json
    $panoV2Raw = Get-Content -Raw (Join-Path $outV2 "panorama_hud_meta.json")
    $panoV2 = $panoV2Raw | ConvertFrom-Json
    $vpkListV2 = @(Get-Content (Join-Path $outV2 "vpk_paths.txt"))
    $s2vCalls = @(Get-Content $s2vLog)

    $etV2 = $vmdlV2.entries."models/heroes/elder_titan/elder_titan.vmdl"
    $richVmdlOk = ($vmdlV2.schema_version -eq "2.0.0" -and ($etV2.activities -contains "ACT_DOTA_CAST_ABILITY_1") -and ($etV2.materials -contains "materials/heroes/elder_titan/elder_titan.vmat") -and $etV2.attachments_detailed.Count -eq 1 -and $etV2.attachments_detailed[0].influence_bone -eq "weapon_bone_r" -and $etV2.attachments_detailed[0].offset[2] -eq 3.5)

    $fxV2 = $vpcfV2.entries."particles/test/rich_fx.vpcf"
    $richVpcfOk = ($vpcfV2.schema_version -eq "2.0.0" -and $fxV2.max_particles -eq 128 -and $fxV2.emits_deferred_light -eq $true -and ($fxV2.renderers -contains "C_OP_RenderSprites") -and ($fxV2.renderers -contains "C_OP_RenderDeferredLight") -and $fxV2.control_point_configs.Count -eq 1 -and $fxV2.control_point_configs[0].drivers[0].attach_type -eq "PATTACH_WORLDORIGIN" -and $fxV2.control_point_configs[0].drivers[0].vec_offset[2] -eq 3.0 -and $fxV2.control_point_bindings."0"[0].class -eq "C_INIT_CreateWithinSphere" -and $fxV2.control_point_bindings."0"[0].field_output -eq "PF_OUTPUT_POSITION" -and $fxV2.control_point_bindings."1"[0].class -eq "C_OP_SetPositionToControlPoint" -and $fxV2.emitters.Count -eq 1 -and $fxV2.emitters[0].emission_duration -eq 2.5 -and $fxV2.emitters[0].emit_rate -eq 20.0 -and $fxV2.emitters[0].particles_to_emit -eq 10 -and $fxV2.emitters[0].start_time -eq 0.25 -and $fxV2.lifetimes.min -eq 0.5 -and $fxV2.lifetimes.max -eq 1.5 -and $fxV2.lifetimes.constant -eq 1.0 -and $fxV2.children_detailed.Count -eq 1 -and $fxV2.children_detailed[0].delay -eq 0.1 -and $fxV2.children_detailed[0].end_cap -eq $true -and $fxV2.children_detailed[0].disable_child -eq $false)

    $vmV2 = $vmatV2.entries."materials/stone/tile_stone_000_25.vmat"
    $richVmatOk = ($vmatV2.schema_version -eq "2.0.0" -and $vmV2.shader -eq "global_lit_simple.vfx" -and ($vmV2.flags -contains "F_SPECULAR") -and -not ($vmV2.flags -contains "F_ALPHA_TEST") -and $vmV2.texture_slots.TextureNormal -eq "materials/stone/tile_stone_000_25_normal.tga" -and $vmV2.scalar_params.g_flSpecularScale -eq 0.75 -and $vmV2.tint_hint[0] -eq 1.0)

    $hmV2 = $panoV2.entries."panorama/layout/hud/dota_hud_health_mana.vxml"
    $richPanoOk = ($panoV2.schema_version -eq "2.0.0" -and $panoV2.matched_files_count -eq 1 -and $hmV2.root_tag -eq "root" -and ($hmV2.includes -contains "s2r://panorama/styles/hud/dota_hud_health_mana.vcss_c") -and (@($hmV2.panel_ids | Where-Object { $_.id -eq "ManaCost" -and $_.parent_id -eq "Ability0" }).Count -eq 1) -and -not $panoV2Raw.Contains("SECRET_RAW_XML_TEXT_123") -and -not $panoV2Raw.Contains("<Panel"))

    $fastPathCount = @($s2vCalls | Where-Object { $_ -like "FAST_FILE:*" }).Count
    $fbPathCount = @($s2vCalls | Where-Object { $_ -like "VPK_FALLBACK:*fallback_test.vpcf_c" }).Count
    $fbEntry = $vpcfV2.entries."particles/test/fallback_test.vpcf"
    $vpkClean = (@($vpkListV2 | Where-Object { $_ -match '\.(vmat|vxml)$' }).Count -eq 0)

    Assert-Test ($rV2.exit_code -eq 0 -and $metaV2.schema_version -eq "2.0.0" -and $richVmdlOk -and $richVpcfOk) `
        "v2_rich_vmdl_and_vpcf_via_s2v_fast_path" `
        "exit=$($rV2.exit_code), vmdlOk=$richVmdlOk, vpcfOk=$richVpcfOk, fastCalls=$fastPathCount"
    Assert-Test ($richVmatOk -and $richPanoOk -and $vpkClean) `
        "v2_arena_vmat_and_panorama_hud_no_raw_xml_and_clean_vpk_list" `
        "vmatOk=$richVmatOk, panoOk=$richPanoOk, vpkClean=$vpkClean, matched=$($panoV2.matched_files_count)"
    Assert-Test ($fbPathCount -eq 1 -and $fbEntry.extraction_status -eq "PARSED" -and $fbEntry.max_particles -eq 16 -and ($fbEntry.control_points_used -contains 2)) `
        "v2_s2v_vpk_filepath_fallback_on_single_file_error" `
        "fbCalls=$fbPathCount, status=$($fbEntry.extraction_status), maxP=$($fbEntry.max_particles)"

    # T12: Sanitizer rejects leaked .vxml file in OutDir
    Write-Utf8 (Join-Path $outV2 "dota_hud_main.vxml") "<root/>"
    $rSanVxml = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outV2, "-FilterManifest", $v2ManifestPath, "-S2VCli", $mockS2v, "-Categories", "arena_vmat_meta")
    Assert-Test ($rSanVxml.exit_code -ne 0 -and $rSanVxml.stderr.Contains("SAFETY SANITIZER FAILED") -and $rSanVxml.stderr.Contains(".vxml")) `
        "sanitizer_rejects_disallowed_vxml_file" `
        "exit=$($rSanVxml.exit_code), hasVxmlErr=$($rSanVxml.stderr.Contains('.vxml'))"

    # T13: StrictMode + legacy v1 filter_manifest.json (no shortlist.vmat, no panorama_hud_filters)
    $legacyStrictWrap = Join-Path $tmpRoot "strict_run.ps1"
    Write-Utf8 $legacyStrictWrap ("Set-StrictMode -Version Latest`n`$ErrorActionPreference = 'Stop'`n& '" + $exporterScript.Replace("'", "''") + "' -DotaRoot '" + $mockDota.Replace("'", "''") + "' -OutDir '" + (Join-Path $tmpRoot "out_strict_v1").Replace("'", "''") + "' -FilterManifest '" + $manifestPath.Replace("'", "''") + "' -S2VCli '" + $mockS2v.Replace("'", "''") + "'`nexit `$LASTEXITCODE`n")
    $psiS = New-Object System.Diagnostics.ProcessStartInfo
    $psiS.FileName = $psExe
    $psiS.Arguments = "-NoProfile -ExecutionPolicy Bypass -File " + (Quote-TestArg $legacyStrictWrap)
    $psiS.RedirectStandardOutput = $true; $psiS.RedirectStandardError = $true
    $psiS.UseShellExecute = $false; $psiS.CreateNoWindow = $true
    $pS = [System.Diagnostics.Process]::Start($psiS)
    $sOutT = $pS.StandardOutput.ReadToEndAsync(); $sErrT = $pS.StandardError.ReadToEndAsync()
    $pS.WaitForExit()
    $sOut = $sOutT.GetAwaiter().GetResult(); $sErr = $sErrT.GetAwaiter().GetResult()
    $metaStrict = if ($pS.ExitCode -eq 0) { Get-Content -Raw (Join-Path $tmpRoot "out_strict_v1\export_meta.json") | ConvertFrom-Json } else { $null }
    Assert-Test ($pS.ExitCode -eq 0 -and $null -ne $metaStrict -and $metaStrict.counts.vmat_shortlist -eq 0 -and $metaStrict.counts.panorama_hud_filters -eq 0) `
        "strict_mode_with_legacy_v1_manifest_graceful" `
        "exit=$($pS.ExitCode), stderr=$($sErr.Trim())"

    # T14: Real repository filter_manifest.json passes -WhatIf cleanly
    $repoManifest = Join-Path (Split-Path -Parent $PSScriptRoot) "docs\reference\dota2\catalog\filter_manifest.json"
    $rRepoWhatIf = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", (Join-Path $tmpRoot "out_never"), "-FilterManifest", $repoManifest, "-WhatIf")
    Assert-Test ($rRepoWhatIf.exit_code -eq 0 -and $rRepoWhatIf.stdout.Contains("vmat=25") -and $rRepoWhatIf.stdout.Contains("panorama_hud_filters=10")) `
        "repo_filter_manifest_v2_whatif" `
        "exit=$($rRepoWhatIf.exit_code), hasVmat25=$($rRepoWhatIf.stdout.Contains('vmat=25')), hasHud10=$($rRepoWhatIf.stdout.Contains('panorama_hud_filters=10'))"

    # T15: Binary sidecars (.png/.bin/.vtex) emitted by S2V are NEVER read as text (triggers fallback / fails with s2v_unexpected_output)
    $mockS2vSc = Join-Path $tmpRoot "Source2Viewer-CLI-sidecar.exe"
    $s2vScLog = Join-Path $tmpRoot "s2v_sidecar.log"
    $s2vScSrc = @"
using System;
using System.IO;

public class MockS2vSidecar {
    public static int Main(string[] args) {
        string input = null;
        string outDir = null;
        string vpkFile = null;
        bool decomp = false;
        for (int i = 0; i < args.Length; i++) {
            if (args[i] == "-i" && i + 1 < args.Length) input = args[++i];
            else if (args[i] == "-o" && i + 1 < args.Length) outDir = args[++i];
            else if (args[i] == "--vpk_filepath" && i + 1 < args.Length) vpkFile = args[++i];
            else if (args[i] == "-d") decomp = true;
        }
        if (string.IsNullOrEmpty(input) || string.IsNullOrEmpty(outDir) || !decomp) return 2;
        bool isVpk = input.EndsWith(".vpk", StringComparison.OrdinalIgnoreCase);
        File.AppendAllText(@"__S2V_SC_LOG__", (isVpk ? "VPK_FALLBACK:" + vpkFile : "FAST_FILE:" + Path.GetExtension(input)) + "\n");
        Directory.CreateDirectory(outDir);
        if (!isVpk) {
            string tag = File.ReadAllText(input).Trim();
            if (tag == "S2V_BINARY_SIDECAR") {
                File.WriteAllText(Path.Combine(outDir, "sidecar.png"), "m_nMaxParticles = 999\n");
                File.WriteAllText(Path.Combine(outDir, "dump.bin"), "m_nMaxParticles = 888\n");
                return 0;
            }
            if (tag == "S2V_SIDECAR_THEN_FB") {
                File.WriteAllText(Path.Combine(outDir, "preview.vtex"), "m_nMaxParticles = 777\n");
                return 0;
            }
            return 3;
        }
        if (vpkFile != null && vpkFile.Contains("sidecar_only.vpcf")) {
            File.WriteAllText(Path.Combine(outDir, "sidecar.png"), "m_nMaxParticles = 999\n");
            File.WriteAllText(Path.Combine(outDir, "dump.bin"), "m_nMaxParticles = 888\n");
            return 0;
        }
        if (vpkFile != null && vpkFile.Contains("sidecar_fb.vpcf")) {
            File.WriteAllText(Path.Combine(outDir, "sidecar_fb.vpcf"),
                "<!-- kv3 -->\n{ m_nMaxParticles = 24 m_Operators = [ { _class = \"C_OP_Decay\" m_nControlPointNumber = 3 } ] }\n");
            return 0;
        }
        return 4;
    }
}
"@
    $s2vScSrc = $s2vScSrc.Replace("__S2V_SC_LOG__", $s2vScLog.Replace('\', '\\'))
    Add-Type -TypeDefinition $s2vScSrc -OutputType ConsoleApplication -OutputAssembly $mockS2vSc

    $vpkScFiles = @{
        "particles/test/sidecar_only.vpcf_c" = "S2V_BINARY_SIDECAR"
        "particles/test/sidecar_fb.vpcf_c" = "S2V_SIDECAR_THEN_FB"
        "scripts/items/items_game.txt" = $vpkFiles["scripts/items/items_game.txt"]
        "scripts/npc/portraits.txt" = $vpkFiles["scripts/npc/portraits.txt"]
    }
    Build-MockVpkV2 (Join-Path $gameDota "pak01_dir.vpk") $vpkScFiles
    $scManifestPath = Join-Path $tmpRoot "filter_manifest_sidecar.json"
    $scManifestObj = [ordered]@{
        schema_version = "2.0.0"
        heroes = @("npc_dota_hero_sven")
        deferred_heroes = @()
        boss_hero_refs = @()
        boss_units = @()
        cosmetic_tags = @("frostivus")
        shortlist = [ordered]@{
            vmdl = @()
            vpcf = @("particles/test/sidecar_only.vpcf", "particles/test/sidecar_fb.vpcf")
            vsndevts = @()
            vmat = @()
        }
    }
    Write-Utf8 $scManifestPath ($scManifestObj | ConvertTo-Json -Depth 6)
    $outSc = Join-Path $tmpRoot "out_sidecar"
    $riBakSc = Join-Path $tmpRoot "resourceinfo.exe.scbak"
    Move-Item -LiteralPath $mockResInfo -Destination $riBakSc
    try {
        $rSc = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outSc, "-FilterManifest", $scManifestPath, "-S2VCli", $mockS2vSc)
    } finally {
        Move-Item -LiteralPath $riBakSc -Destination $mockResInfo
    }
    if ($rSc.exit_code -ne 0) { Write-Output "T15_DEBUG exit=$($rSc.exit_code) STDOUT=$($rSc.stdout) STDERR=$($rSc.stderr)" }
    $vpcfSc = Get-Content -Raw (Join-Path $outSc "vpcf_raw_meta.json") | ConvertFrom-Json
    $scOnly = $vpcfSc.entries."particles/test/sidecar_only.vpcf"
    $scFb = $vpcfSc.entries."particles/test/sidecar_fb.vpcf"
    $scCalls = @(Get-Content $s2vScLog)
    $scOnlyFbCount = @($scCalls | Where-Object { $_ -like "VPK_FALLBACK:*sidecar_only.vpcf_c" }).Count
    $scFbCount = @($scCalls | Where-Object { $_ -like "VPK_FALLBACK:*sidecar_fb.vpcf_c" }).Count
    $scOk = ($rSc.exit_code -eq 0 `
        -and $scOnly.extraction_status -eq "TOOL_ERROR" `
        -and $scOnly.source -eq "s2v_unexpected_output" `
        -and $null -eq $scOnly.max_particles `
        -and $scOnly.stderr_snippet.Contains("sidecar.png") `
        -and $scOnlyFbCount -eq 1 `
        -and $scFb.extraction_status -eq "PARSED" `
        -and $scFb.max_particles -eq 24 `
        -and $scFbCount -eq 1)
    Assert-Test $scOk `
        "s2v_binary_sidecar_never_read_as_text" `
        "onlyStatus=$($scOnly.extraction_status)/$($scOnly.source), onlyMaxP=$($scOnly.max_particles), fbStatus=$($scFb.extraction_status)/$($scFb.max_particles), fbCalls=$scOnlyFbCount/$scFbCount"

    # T16: Sanitizer fails BEFORE writing sanitizer_passed = true to export_meta.json (both fresh and existing OutDir)
    $outSanFresh = Join-Path $tmpRoot "out_san_fresh"
    Write-Utf8 (Join-Path $outSanFresh "items_game.txt") "LEAK"
    $rSanFresh = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outSanFresh, "-FilterManifest", $scManifestPath, "-S2VCli", $mockS2vSc)
    $freshMetaExists = Test-Path -LiteralPath (Join-Path $outSanFresh "export_meta.json")
    Assert-Test ($rSanFresh.exit_code -ne 0 -and $rSanFresh.stderr.Contains("SAFETY SANITIZER FAILED") -and -not $freshMetaExists) `
        "sanitizer_fails_before_creating_export_meta" `
        "exit=$($rSanFresh.exit_code), metaExists=$freshMetaExists"

    $outSanExisting = Join-Path $tmpRoot "out_san_existing"
    Copy-Item -LiteralPath $outSc -Destination $outSanExisting -Recurse
    $existingMetaPath = Join-Path $outSanExisting "export_meta.json"
    $existingMetaObj = Get-Content -Raw $existingMetaPath | ConvertFrom-Json
    $existingMetaObj.sanitizer_passed = $false
    Write-Utf8 $existingMetaPath ($existingMetaObj | ConvertTo-Json -Depth 12)
    $shaMetaBefore = (Get-FileHash -LiteralPath $existingMetaPath -Algorithm SHA256).Hash
    Write-Utf8 (Join-Path $outSanExisting "dota_hud_main.vxml") "<root/>"
    $rSanExisting = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $outSanExisting, "-FilterManifest", $scManifestPath, "-S2VCli", $mockS2vSc, "-Categories", "vpcf_raw_meta")
    $shaMetaAfter = (Get-FileHash -LiteralPath $existingMetaPath -Algorithm SHA256).Hash
    $existingMetaAfter = Get-Content -Raw $existingMetaPath | ConvertFrom-Json
    Assert-Test ($rSanExisting.exit_code -ne 0 -and $rSanExisting.stderr.Contains("SAFETY SANITIZER FAILED") -and $shaMetaBefore -eq $shaMetaAfter -and $existingMetaAfter.sanitizer_passed -eq $false) `
        "sanitizer_fails_before_overwriting_export_meta" `
        "exit=$($rSanExisting.exit_code), metaUnchanged=$($shaMetaBefore -eq $shaMetaAfter), sanitizerPassed=$($existingMetaAfter.sanitizer_passed)"

    # T17 + T18: Real patch-7052 resourceinfo.exe -all block headers ("--- <type> block <TAG> (<N> bytes) ---")
    #            + bare KV3 root brace soundevents + separate ASEQ/ANIM/AGRP animation-sequence linking.
    $vpkFiles7052 = @{
        "soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts_c" = "SND_PATCH7052"
        "models/heroes/elder_titan/elder_titan.vmdl_c" = "VMDL_PATCH7052"
        "models/heroes/elder_titan/elder_titan_agrp.vmdl_c" = "VMDL_PATCH7052_AGRP"
        "particles/test/patch7052.vpcf_c" = "VPCF_PATCH7052"
        "scripts/items/items_game.txt" = $vpkFiles["scripts/items/items_game.txt"]
        "scripts/npc/portraits.txt" = $vpkFiles["scripts/npc/portraits.txt"]
    }
    Build-MockVpkV2 (Join-Path $gameDota "pak01_dir.vpk") $vpkFiles7052
    $manifest7052Path = Join-Path $tmpRoot "filter_manifest_7052.json"
    $manifest7052Obj = [ordered]@{
        schema_version = "1.0.0"
        heroes = @("npc_dota_hero_sven")
        deferred_heroes = @()
        boss_hero_refs = @("elder_titan")
        boss_units = @()
        cosmetic_tags = @("frostivus")
        shortlist = [ordered]@{
            vmdl = @(
                "models/heroes/elder_titan/elder_titan.vmdl",
                "models/heroes/elder_titan/elder_titan_agrp.vmdl"
            )
            vpcf = @("particles/test/patch7052.vpcf")
            vsndevts = @("soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts")
        }
    }
    Write-Utf8 $manifest7052Path ($manifest7052Obj | ConvertTo-Json -Depth 6)
    $out7052 = Join-Path $tmpRoot "out_patch7052"
    $r7052 = Run-Exporter @("-DotaRoot", $mockDota, "-OutDir", $out7052, "-FilterManifest", $manifest7052Path)
    if ($r7052.exit_code -ne 0) { Write-Output "T17_T18_DEBUG exit=$($r7052.exit_code) STDOUT=$($r7052.stdout) STDERR=$($r7052.stderr)" }
    $snd7052 = Get-Content -Raw (Join-Path $out7052 "soundevents_index.json") | ConvertFrom-Json
    $vmdl7052 = Get-Content -Raw (Join-Path $out7052 "vmdl_meta.json") | ConvertFrom-Json
    $vpcf7052 = Get-Content -Raw (Join-Path $out7052 "vpcf_raw_meta.json") | ConvertFrom-Json

    $snd7052Keys = @($snd7052.entries.PSObject.Properties.Name)
    $etPre = $snd7052.entries."Hero_ElderTitan.PreAttack"
    $t17NoLeak = ($snd7052Keys.Count -eq 1 `
        -and $null -eq $snd7052.entries.PSObject.Properties["m_SubassetDefinitions"] `
        -and $null -eq $snd7052.entries.PSObject.Properties["m_InputDependencies"] `
        -and $null -eq $snd7052.entries.PSObject.Properties["Hero_ElderTitan.Red2LeakTest"] `
        -and $null -eq $snd7052.entries.PSObject.Properties["ShouldNotLeak"])
    $t17Ok = ($r7052.exit_code -eq 0 `
        -and $null -ne $etPre `
        -and $etPre.type -eq "dota_src1_3d" `
        -and $etPre.vsnd_count -eq 1 `
        -and $snd7052.extracted_files_count -eq 1 `
        -and $t17NoLeak)
    Assert-Test $t17Ok `
        "T17_patch7052_vsndevts_typed_block_header_and_red2_isolation" `
        "files=$($snd7052.extracted_files_count), keys=$($snd7052Keys -join ','), type=$(if ($etPre) { $etPre.type } else { 'null' }), vsnd=$(if ($etPre) { $etPre.vsnd_count } else { -1 }), noLeak=$t17NoLeak"

    $etVmdl7052 = $vmdl7052.entries."models/heroes/elder_titan/elder_titan.vmdl"
    $etSeq7052 = if ($etVmdl7052 -and $etVmdl7052.sequences.Count -gt 0) { $etVmdl7052.sequences[0] } else { $null }
    $mvtxLeak = (@($etVmdl7052.sequences | Where-Object { $_.name -eq "ShouldNotLeak" }).Count -gt 0 -or ($etVmdl7052.attachments -contains "ShouldNotLeak"))
    $t18Ok = ($r7052.exit_code -eq 0 `
        -and -not $mvtxLeak `
        -and $etVmdl7052.extraction_status -eq "PARSED" `
        -and $etVmdl7052.sequences.Count -eq 1 `
        -and $null -ne $etSeq7052 `
        -and $etSeq7052.name -eq "cast1_echo_stomp_anim" `
        -and $etSeq7052.activity -eq "ACT_DOTA_CAST_ABILITY_1" `
        -and $etSeq7052.frame_count -eq 63 `
        -and $etSeq7052.fps -eq 30 `
        -and $etSeq7052.duration_s -eq 2.1 `
        -and $etSeq7052.looping -eq $false `
        -and ($etSeq7052.events -contains "AE_CL_PLAYSOUND"))
    Assert-Test $t18Ok `
        "T18_patch7052_vmdl_aseq_anim_block_linking" `
        "status=$($etVmdl7052.extraction_status), seqs=$($etVmdl7052.sequences.Count), name=$(if ($etSeq7052) { $etSeq7052.name } else { 'null' }), frames=$(if ($etSeq7052) { $etSeq7052.frame_count } else { 'null' }), fps=$(if ($etSeq7052) { $etSeq7052.fps } else { 'null' }), dur=$(if ($etSeq7052) { $etSeq7052.duration_s } else { 'null' }), evts=$(if ($etSeq7052) { $etSeq7052.events -join ',' } else { '' })"

    $agrpVmdl = $vmdl7052.entries."models/heroes/elder_titan/elder_titan_agrp.vmdl"
    $idleSeq = @($agrpVmdl.sequences | Where-Object { $_.name -eq "idle_at_seq" })
    $refSeq = @($agrpVmdl.sequences | Where-Object { $_.name -eq "cast_via_ref_idx" })
    $p7052Vpcf = $vpcf7052.entries."particles/test/patch7052.vpcf"
    $t18bOk = ($idleSeq.Count -eq 1 -and $idleSeq[0].frame_count -eq 48 -and $idleSeq[0].fps -eq 24 -and $idleSeq[0].duration_s -eq 2 -and $idleSeq[0].looping -eq $true `
        -and $refSeq.Count -eq 1 -and $refSeq[0].frame_count -eq 30 -and $refSeq[0].fps -eq 30 -and $refSeq[0].duration_s -eq 1 -and ($refSeq[0].events -contains "AE_CL_STOPSOUND") `
        -and $p7052Vpcf.extraction_status -eq "PARSED" -and ($p7052Vpcf.control_points_used -contains 2) -and $p7052Vpcf.max_particles -eq 32)
    Assert-Test $t18bOk `
        "T18b_patch7052_agrp_at_prefix_ref_index_and_vpcf_header" `
        "idle=$(if ($idleSeq.Count -eq 1) { "$($idleSeq[0].frame_count)f/$($idleSeq[0].fps)fps/loop=$($idleSeq[0].looping)" } else { 'miss' }), ref=$(if ($refSeq.Count -eq 1) { "$($refSeq[0].frame_count)f/$($refSeq[0].events -join ',')" } else { 'miss' }), vpcf=$($p7052Vpcf.extraction_status)/maxP=$($p7052Vpcf.max_particles)"

    # T19: Real Valve resourceinfo.exe -all header format ("--- RERL Block (ResourceExtRefList_t) ---", "--- RED2 Block (CResourceEditInfo) ---")
    $expAst = [System.Management.Automation.Language.Parser]::ParseFile($exporterScript, [ref]$null, [ref]$null)
    $splitFnAst = $expAst.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq "Split-ResourceInfoBlocks" }, $true) | Select-Object -First 1
    Invoke-Expression $splitFnAst.Extent.Text
    $valveRealDump = @"
--- Resource External Refs: ---
Id:               Resource Name:
    097D150E77772737  materials/wc_frost/court_tga_d97bc73d.vtex
    ED3B03BD5A076225  materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex

--- Resource Blocks: Count 4 ---
    -- Block 0: RERL Size: 139 bytes +5b padding
    -- Block 1: RED2 Size: 1,490 bytes +14b padding
    -- Block 2: DATA Size: 761 bytes +7b padding
    -- Block 3: INSG Size: 522 bytes +0b padding

--- RERL Block (ResourceExtRefList_t) ---
    ResourceRefInfoList (2):
        097D150E77772737 -> "materials/wc_frost/court_tga_d97bc73d.vtex"
        ED3B03BD5A076225 -> "materials/wc_frost/court_vmat_g_tspecular_9486e11c.vtex"

--- RED2 Block (CResourceEditInfo) ---
    m_InputDependencies = "materials/wc_frost/decoy_red2.vtex"

--- DATA Block (CMaterial2) ---
    m_shaderName = "global_lit_simple.vfx"
    g_tColor = "materials/wc_frost/decoy_data.vtex"
"@
    $splitReal = Split-ResourceInfoBlocks $valveRealDump
    $t19Ok = ($splitReal.recognized_header `
        -and $splitReal.blocks.ContainsKey("RERL") `
        -and $splitReal.blocks.ContainsKey("RED2") `
        -and $splitReal.blocks.ContainsKey("DATA") `
        -and $splitReal.blocks["RERL"].Contains("court_tga_d97bc73d.vtex") `
        -and $splitReal.blocks["RERL"].Contains("court_vmat_g_tspecular_9486e11c.vtex") `
        -and -not $splitReal.blocks["RERL"].Contains("decoy_red2.vtex") `
        -and -not $splitReal.blocks["RERL"].Contains("decoy_data.vtex") `
        -and $splitReal.blocks["DATA"].Contains("global_lit_simple.vfx"))
    Assert-Test $t19Ok `
        "T19_valve_named_block_header_rerl_red2_isolation" `
        "recognized=$($splitReal.recognized_header), blocks=$($splitReal.blocks.Keys -join ',')"

    Write-Output "--- Catalog Exporter Harness Summary: $script:failCount FAIL, $script:passCount PASS ---"
    if ($script:failCount -gt 0) { exit 1 }
    exit 0
} finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
