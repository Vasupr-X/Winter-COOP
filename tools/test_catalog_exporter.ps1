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
    Assert-Test ($r6cPartial.exit_code -ne 0 -and $r6cResume.exit_code -eq 0 -and $meta6c.categories_run.Count -eq 6 -and $meta6c.categories_preserved.Count -eq 0 -and $meta6c.patch_version -eq "7053") `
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
    Assert-Test ($r6ePartial.exit_code -ne 0 -and $r6ePartial.stderr.Contains("Refusing partial -Categories") -and $r6eResume.exit_code -eq 0 -and $meta6e.categories_run.Count -eq 6 -and $meta6e.categories_preserved.Count -eq 0) `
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

    Write-Output "--- Catalog Exporter Harness Summary: $script:failCount FAIL, $script:passCount PASS ---"
    if ($script:failCount -gt 0) { exit 1 }
    exit 0
} finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
