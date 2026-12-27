<#
.SYNOPSIS
    Deterministic scoped Dota 2 resource metadata exporter for Winter Coop (PowerShell 5.1).
.DESCRIPTION
    Reads ONLY Winter Coop's scoped whitelist (filter_manifest.json) and extracts
    lightweight UTF-8 no-BOM metadata from the local Dota 2 installation into -OutDir.
    Never copies binaries (.vpk, .vmdl*, .vpcf*, .vsnd*, .vtex*), Valve Lua source code,
    or full raw items_game.txt / portraits.txt into -OutDir.
    Never launches Dota 2.
.PARAMETER DotaRoot
    Root path to "dota 2 beta". Default: C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta
.PARAMETER OutDir
    Destination directory for the 9 lightweight metadata files (8 categories + export_meta.json).
    Default: <RepoRoot>\docs\reference\dota2\catalog\auto (gitignored).
.PARAMETER FilterManifest
    Path to filter_manifest.json.
    Default: <RepoRoot>\docs\reference\dota2\catalog\filter_manifest.json
.PARAMETER S2VCli
    Optional path to Source2Viewer-CLI.exe / Decompiler.exe.
    If omitted, checks PATH and falls back to <DotaRoot>\game\bin\win64\resourceinfo.exe.
.PARAMETER Categories
    Optional list of categories to export: all (default), vpk_paths, items_subset,
    portraits_base, vmdl_meta, vpcf_raw_meta, soundevents_index, arena_vmat_meta,
    panorama_hud_meta.
    Omitted categories are preserved untouched from existing files in -OutDir.
.PARAMETER ResumeMissingOnly
    Reads existing <OutDir>\export_meta.json and re-exports ONLY categories whose
    extraction_capabilities.<cat>.status is not FULL (or whose output file is missing),
    preserving already-FULL output files byte-for-byte.
.PARAMETER ToolTimeoutSec
    Timeout in seconds per resourceinfo.exe / Source2Viewer-CLI invocation (default 60).
.PARAMETER CheckFreshnessOnly
    Compares local game\dota\steam.inf and filter_manifest.json SHA-256 against
    existing <OutDir>\export_meta.json. Exits 0 if fresh, 2 if stale, 1 on error.
.PARAMETER WhatIf
    Validates paths, tools, gameinfo.gi, steam.inf, and filter_manifest.json without writing files.
#>
param(
    [string]$DotaRoot = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta",
    [string]$OutDir = "",
    [string]$FilterManifest = "",
    [string]$S2VCli = "",
    [string[]]$Categories = @("all"),
    [switch]$ResumeMissingOnly,
    [int]$ToolTimeoutSec = 60,
    [switch]$CheckFreshnessOnly,
    [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

$AllCategories = @("vpk_paths", "items_subset", "portraits_base", "vmdl_meta", "vpcf_raw_meta", "soundevents_index", "arena_vmat_meta", "panorama_hud_meta")
if ($ToolTimeoutSec -lt 5 -or $ToolTimeoutSec -gt 300) {
    throw "Invalid -ToolTimeoutSec '$ToolTimeoutSec' (must be between 5 and 300)."
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if (-not $OutDir) {
    $OutDir = Join-Path $repoRoot "docs\reference\dota2\catalog\auto"
}
if (-not $FilterManifest) {
    $FilterManifest = Join-Path $repoRoot "docs\reference\dota2\catalog\filter_manifest.json"
}

$AllowedOutputFiles = @(
    "export_meta.json",
    "vpk_paths.txt",
    "vmdl_meta.json",
    "vpcf_raw_meta.json",
    "soundevents_index.json",
    "items_subset.json",
    "portraits_base.json",
    "arena_vmat_meta.json",
    "panorama_hud_meta.json"
)
$DisallowedExtensions = @(
    ".vpk", ".vmdl", ".vmdl_c", ".vpcf", ".vpcf_c",
    ".vsnd", ".vsnd_c", ".vsndevts", ".vsndevts_c",
    ".vtex", ".vtex_c", ".vmat", ".vmat_c",
    ".vxml", ".vxml_c",
    ".lua", ".dll", ".exe", ".pdb", ".bin"
)
$DisallowedNames = @("items_game.txt", "portraits.txt")

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$inv = [System.Globalization.CultureInfo]::InvariantCulture

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, $utf8NoBom)
}

function Normalize-AssetPath([string]$Path) {
    if (-not $Path) { return "" }
    $p = $Path.Trim().Replace('\', '/')
    while ($p.StartsWith("./")) { $p = $p.Substring(2) }
    $p = $p.TrimStart('/')
    if ($p.EndsWith("_c", [System.StringComparison]::OrdinalIgnoreCase)) {
        $p = $p.Substring(0, $p.Length - 2)
    }
    return $p.ToLowerInvariant()
}

function Read-SteamInf([string]$SteamInfPath) {
    $map = [ordered]@{}
    if (-not (Test-Path -LiteralPath $SteamInfPath -PathType Leaf)) {
        return $null
    }
    foreach ($rawLine in [System.IO.File]::ReadAllLines($SteamInfPath, [System.Text.Encoding]::UTF8)) {
        $line = $rawLine.Trim()
        if ($line -eq "" -or $line.StartsWith("//") -or $line.StartsWith("#")) { continue }
        $eqIdx = $line.IndexOf('=')
        if ($eqIdx -gt 0) {
            $k = $line.Substring(0, $eqIdx).Trim()
            $v = $line.Substring($eqIdx + 1).Trim()
            $map[$k] = $v
        }
    }
    $clientVer = if ($map.Contains("ClientVersion")) { $map["ClientVersion"] } else { $null }
    $serverVer = if ($map.Contains("ServerVersion")) { $map["ServerVersion"] } else { $null }
    $patchVer = if ($map.Contains("PatchVersion")) { $map["PatchVersion"] } else { $clientVer }
    $appId = 570
    if ($map.Contains("appID")) {
        $parsedApp = 0
        if ([int]::TryParse($map["appID"], [ref]$parsedApp)) { $appId = $parsedApp }
    }
    return [ordered]@{
        patch_version  = $patchVer
        client_version = $clientVer
        server_version = $serverVer
        app_id         = $appId
        raw_keys       = $map
    }
}

function Assert-OutputSanitized([string]$TargetDir, [switch]$AllowMissingMeta) {
    if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
        throw "Sanitizer error: output directory does not exist: $TargetDir"
    }
    $allowedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($f in $AllowedOutputFiles) { [void]$allowedSet.Add($f) }

    $violations = New-Object System.Collections.Generic.List[string]
    $items = Get-ChildItem -LiteralPath $TargetDir -Recurse -Force
    foreach ($item in $items) {
        if ($item.PSIsContainer) {
            $violations.Add("Unexpected subdirectory in OutDir: $($item.FullName)")
            continue
        }
        $nameLower = $item.Name.ToLowerInvariant()
        $extLower = $item.Extension.ToLowerInvariant()
        if ($DisallowedExtensions -contains $extLower) {
            $violations.Add("DISALLOWED extension '$extLower': $($item.FullName)")
        }
        if ($DisallowedNames -contains $nameLower) {
            $violations.Add("DISALLOWED raw Valve file '$nameLower': $($item.FullName)")
        }
        if (-not $allowedSet.Contains($item.Name)) {
            $violations.Add("Unexpected file outside allowed catalog schema: $($item.FullName)")
        }
    }
    if (-not $AllowMissingMeta -and -not (Test-Path -LiteralPath (Join-Path $TargetDir "export_meta.json") -PathType Leaf)) {
        $violations.Add("Missing export_meta.json in OutDir: $TargetDir")
    }
    if ($violations.Count -gt 0) {
        $msg = "SAFETY SANITIZER FAILED in '$TargetDir':`n" + ($violations -join "`n")
        throw $msg
    }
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

function Invoke-ExternalTool([string]$ExePath, [string[]]$ArgList, [string]$WorkingDir, [int]$TimeoutSec) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ExePath
    $psi.Arguments = ($ArgList | ForEach-Object { Quote-ProcessArg ([string]$_) }) -join " "
    if ($WorkingDir -and (Test-Path -LiteralPath $WorkingDir -PathType Container)) {
        $psi.WorkingDirectory = $WorkingDir
    }
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = $null
    try {
        $proc = [System.Diagnostics.Process]::Start($psi)
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        $timedOut = $false
        $exited = $proc.WaitForExit($TimeoutSec * 1000)
        if (-not $exited) {
            $timedOut = $true
            try { $proc.Kill() } catch {}
            $null = $proc.WaitForExit(5000)
        }
        $stdout = if ($stdoutTask.Wait(5000)) { $stdoutTask.Result } else { "" }
        $stderr = if ($stderrTask.Wait(5000)) { $stderrTask.Result } else { "" }
        $exitCode = if ($timedOut) { -1 } else { $proc.ExitCode }
        return [ordered]@{
            exit_code    = $exitCode
            timed_out    = $timedOut
            stdout       = $stdout
            stderr       = $stderr
            launch_error = $null
        }
    } catch {
        return [ordered]@{
            exit_code    = -1
            timed_out    = $false
            stdout       = ""
            stderr       = ""
            launch_error = $_.Exception.Message
        }
    } finally {
        if ($null -ne $proc) { $proc.Dispose() }
    }
}

function Truncate-Snippet([string]$Text, [int]$MaxLen = 300) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return "" }
    $clean = ($Text -replace '[\r\n]+', ' ').Trim()
    if ($clean.Length -le $MaxLen) { return $clean }
    return $clean.Substring(0, $MaxLen) + "..."
}

function Test-GameContextError([string]$Text) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match '(?i)(unable\s+to\s+load\s+gameinfo\.gi|gameinfo\.gi[^\r\n]{0,80}(not\s+found|failed|unable|missing)|invalid\s+game\s+directory|couldn''t\s+find\s+gameinfo\.gi)')
}

function Test-HasProperty($Obj, [string]$PropName) {
    if ($null -eq $Obj) { return $false }
    if ($Obj -is [System.Collections.IDictionary]) { return $Obj.Contains($PropName) }
    return ($null -ne $Obj.PSObject.Properties[$PropName])
}

function Find-Tools([string]$Root, [string]$ExplicitS2V) {
    $s2vPath = $null
    if ($ExplicitS2V) {
        if (-not (Test-Path -LiteralPath $ExplicitS2V -PathType Leaf)) {
            throw "Explicit -S2VCli path not found: $ExplicitS2V"
        }
        $s2vPath = (Resolve-Path -LiteralPath $ExplicitS2V).Path
    } else {
        foreach ($candidate in @("Source2Viewer-CLI.exe", "Source2Viewer-CLI", "Decompiler.exe", "Decompiler")) {
            $cmd = Get-Command $candidate -ErrorAction SilentlyContinue
            if ($cmd) { $s2vPath = $cmd.Source; break }
        }
    }
    $cleanRoot = $Root.TrimEnd('\', '/')
    $gameDir = (Join-Path $cleanRoot "game\dota").TrimEnd('\', '/')
    $gameInfoPath = Join-Path $gameDir "gameinfo.gi"
    $gameInfoExists = Test-Path -LiteralPath $gameInfoPath -PathType Leaf
    $binDir = (Join-Path $cleanRoot "game\bin\win64").TrimEnd('\', '/')
    $resInfoCandidate = Join-Path $binDir "resourceinfo.exe"
    $resInfoPath = if (Test-Path -LiteralPath $resInfoCandidate -PathType Leaf) { $resInfoCandidate } else { $null }
    $workDir = if (Test-Path -LiteralPath $binDir -PathType Container) { $binDir } elseif (Test-Path -LiteralPath $gameDir -PathType Container) { $gameDir } else { $cleanRoot }
    return [ordered]@{
        s2v_cli         = $s2vPath
        resourceinfo    = $resInfoPath
        game_dir        = $gameDir
        gameinfo_path   = $gameInfoPath
        gameinfo_exists = $gameInfoExists
        bin_dir         = $binDir
        working_dir     = $workDir
    }
}

# Embedded C# Source 2 VPK v2 directory reader (fast, zero external tools required)
function Ensure-VpkReaderType {
    if ("WinterCoop.VpkV2Reader" -as [type]) { return }
    Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

namespace WinterCoop {
    public class VpkEntry {
        public string FullPath;
        public string Extension;
        public uint Crc;
        public ushort PreloadBytes;
        public ushort ArchiveIndex;
        public uint EntryOffset;
        public uint EntryLength;
        public byte[] PreloadData;
    }

    public static class VpkV2Reader {
        private static string ReadNullTermString(BinaryReader br) {
            List<byte> bytes = new List<byte>(64);
            while (true) {
                int b = br.ReadByte();
                if (b == 0) break;
                bytes.Add((byte)b);
            }
            return Encoding.UTF8.GetString(bytes.ToArray());
        }

        public static List<VpkEntry> ReadDirectory(string dirVpkPath, HashSet<string> wantedExtensions, HashSet<string> wantedExactPaths, out uint treeSizeOut, out int versionOut) {
            List<VpkEntry> results = new List<VpkEntry>();
            using (FileStream fs = new FileStream(dirVpkPath, FileMode.Open, FileAccess.Read, FileShare.Read))
            using (BinaryReader br = new BinaryReader(fs)) {
                uint sig = br.ReadUInt32();
                if (sig != 0x55AA1234u) {
                    throw new InvalidDataException("Invalid VPK signature: 0x" + sig.ToString("X8"));
                }
                uint ver = br.ReadUInt32();
                if (ver != 1 && ver != 2) {
                    throw new InvalidDataException("Unsupported VPK version: " + ver);
                }
                versionOut = (int)ver;
                uint treeSize = br.ReadUInt32();
                treeSizeOut = treeSize;
                long headerSize = (ver == 2) ? 28L : 12L;
                if (ver == 2) {
                    br.ReadUInt32(); // fileDataSectionSize
                    br.ReadUInt32(); // archiveMD5SectionSize
                    br.ReadUInt32(); // otherMD5SectionSize
                    br.ReadUInt32(); // signatureSectionSize
                }
                long treeEnd = headerSize + treeSize;
                while (fs.Position < treeEnd) {
                    string ext = ReadNullTermString(br);
                    if (ext.Length == 0) break;
                    string extLower = ext.ToLowerInvariant();
                    while (fs.Position < treeEnd) {
                        string dir = ReadNullTermString(br);
                        if (dir.Length == 0) break;
                        while (fs.Position < treeEnd) {
                            string name = ReadNullTermString(br);
                            if (name.Length == 0) break;
                            uint crc = br.ReadUInt32();
                            ushort preloadBytes = br.ReadUInt16();
                            ushort archiveIndex = br.ReadUInt16();
                            uint entryOffset = br.ReadUInt32();
                            uint entryLength = br.ReadUInt32();
                            ushort term = br.ReadUInt16();
                            if (term != 0xFFFF) {
                                throw new InvalidDataException("Invalid VPK entry terminator: 0x" + term.ToString("X4"));
                            }
                            byte[] preload = null;
                            string fullPath = (dir == " " || dir.Length == 0)
                                ? (name + "." + ext)
                                : (dir.Replace('\\', '/') + "/" + name + "." + ext);
                            string normLower = fullPath.ToLowerInvariant();
                            bool keep = (wantedExtensions != null && wantedExtensions.Contains(extLower))
                                     || (wantedExactPaths != null && wantedExactPaths.Contains(normLower));
                            if (preloadBytes > 0) {
                                if (keep) {
                                    preload = br.ReadBytes(preloadBytes);
                                } else {
                                    fs.Seek(preloadBytes, SeekOrigin.Current);
                                }
                            }
                            if (keep) {
                                results.Add(new VpkEntry {
                                    FullPath = fullPath,
                                    Extension = extLower,
                                    Crc = crc,
                                    PreloadBytes = preloadBytes,
                                    ArchiveIndex = archiveIndex,
                                    EntryOffset = entryOffset,
                                    EntryLength = entryLength,
                                    PreloadData = preload
                                });
                            }
                        }
                    }
                }
            }
            return results;
        }

        public static byte[] ExtractEntry(string dirVpkPath, int version, uint treeSize, VpkEntry entry) {
            int preloadLen = (entry.PreloadData != null) ? entry.PreloadData.Length : 0;
            byte[] buf = new byte[preloadLen + entry.EntryLength];
            if (preloadLen > 0) {
                Buffer.BlockCopy(entry.PreloadData, 0, buf, 0, preloadLen);
            }
            if (entry.EntryLength > 0) {
                string archivePath;
                long baseOffset = 0;
                if (entry.ArchiveIndex == 0x7FFF) {
                    archivePath = dirVpkPath;
                    long headerSize = (version == 2) ? 28L : 12L;
                    baseOffset = headerSize + treeSize;
                } else {
                    string dirName = Path.GetDirectoryName(dirVpkPath);
                    string baseName = Path.GetFileName(dirVpkPath);
                    string prefix = baseName.EndsWith("_dir.vpk", StringComparison.OrdinalIgnoreCase)
                        ? baseName.Substring(0, baseName.Length - 8)
                        : Path.GetFileNameWithoutExtension(dirVpkPath);
                    archivePath = Path.Combine(dirName, string.Format("{0}_{1:D3}.vpk", prefix, entry.ArchiveIndex));
                }
                if (!File.Exists(archivePath)) {
                    throw new FileNotFoundException("Referenced VPK archive chunk not found: " + archivePath);
                }
                using (FileStream afs = new FileStream(archivePath, FileMode.Open, FileAccess.Read, FileShare.Read)) {
                    afs.Seek(baseOffset + entry.EntryOffset, SeekOrigin.Begin);
                    int readTotal = 0;
                    while (readTotal < (int)entry.EntryLength) {
                        int n = afs.Read(buf, preloadLen + readTotal, (int)entry.EntryLength - readTotal);
                        if (n <= 0) break;
                        readTotal += n;
                    }
                }
            }
            return buf;
        }
    }
}
"@
}

# Stream-parse Valve KeyValues1 items_game.txt strictly matching filter manifest
function Parse-ItemsGameSubset([string]$ItemsGamePath, $FilterObj) {
    $heroSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if (Test-HasProperty $FilterObj "heroes") {
        foreach ($h in @($FilterObj.heroes)) { if ($h) { [void]$heroSet.Add([string]$h) } }
    }
    if (Test-HasProperty $FilterObj "deferred_heroes") {
        foreach ($h in @($FilterObj.deferred_heroes)) { if ($h) { [void]$heroSet.Add([string]$h) } }
    }
    if (Test-HasProperty $FilterObj "boss_hero_refs") {
        foreach ($bh in @($FilterObj.boss_hero_refs)) {
            if ($bh) {
                $s = [string]$bh
                [void]$heroSet.Add($s)
                if (-not $s.StartsWith("npc_dota_hero_")) { [void]$heroSet.Add("npc_dota_hero_" + $s) }
            }
        }
    }
    if (Test-HasProperty $FilterObj "enemy_hero_refs") {
        foreach ($eh in @($FilterObj.enemy_hero_refs)) {
            if ($eh) {
                $s = [string]$eh
                [void]$heroSet.Add($s)
                if (-not $s.StartsWith("npc_dota_hero_")) { [void]$heroSet.Add("npc_dota_hero_" + $s) }
            }
        }
    }
    $tagList = if (Test-HasProperty $FilterObj "cosmetic_tags") {
        @($FilterObj.cosmetic_tags | ForEach-Object { ([string]$_).ToLowerInvariant() } | Where-Object { $_ -ne "" })
    } else { @() }
    $shortModels = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if ((Test-HasProperty $FilterObj "shortlist") -and (Test-HasProperty $FilterObj.shortlist "vmdl")) {
        foreach ($m in @($FilterObj.shortlist.vmdl)) {
            if ($m) { [void]$shortModels.Add((Normalize-AssetPath ([string]$m))) }
        }
    }

    $matched = New-Object System.Collections.Generic.List[object]

    $reader = New-Object System.IO.StreamReader($ItemsGamePath, [System.Text.Encoding]::UTF8, $true)
    try {
        $depth = 0
        $pendingKey = $null
        $inItems = $false
        $itemsDepth = -1
        $itemDepth = -1

        $curId = $null
        $curName = $null
        $curItemName = $null
        $curPrefab = $null
        $curSlot = $null
        $curModel = $null
        $curDesc = $null
        $curHeroes = New-Object System.Collections.Generic.List[string]
        $curStyles = New-Object System.Collections.Generic.List[string]
        $curVisualMods = New-Object System.Collections.Generic.List[string]
        $curTags = New-Object System.Collections.Generic.List[string]

        $subSection = $null
        $subDepth = -1
        $inStyleEntry = $false
        $styleDepth = -1
        $inVisualModifier = $false
        $visModDepth = -1

        while ($null -ne ($rawLine = $reader.ReadLine())) {
            $line = $rawLine.Trim()
            if ($line -eq "" -or $line.StartsWith("//")) { continue }

            # Strip trailing inline comments outside quotes conservatively
            if ($line -match '^"((?:\\.|[^"])*)"\s+"((?:\\.|[^"])*)"') {
                $k = $Matches[1]
                $v = $Matches[2]
                if ($inItems -and $itemDepth -gt 0) {
                    if ($depth -eq $itemDepth) {
                        switch ($k.ToLowerInvariant()) {
                            "name"             { $curName = $v }
                            "item_name"        { $curItemName = $v }
                            "prefab"           { $curPrefab = $v }
                            "item_slot"        { $curSlot = $v }
                            "model_player"     { $curModel = $v }
                            "item_description" { $curDesc = $v }
                        }
                    } elseif ($subSection -eq "used_by_heroes" -and $depth -eq $subDepth) {
                        if ($v -eq "1" -or $v -eq "true") {
                            $curHeroes.Add($k)
                        }
                    } elseif ($subSection -eq "visuals" -and $inStyleEntry -and $depth -eq $styleDepth) {
                        if ($k.ToLowerInvariant() -eq "name") { $curStyles.Add($v) }
                    } elseif ($subSection -eq "visuals" -and $inVisualModifier -and $depth -eq $visModDepth) {
                        $kl = $k.ToLowerInvariant()
                        if ($kl -eq "type" -or $kl -eq "asset" -or $kl -eq "modifier") {
                            $curVisualMods.Add("${k}:${v}")
                        }
                    } elseif ($subSection -eq "tags" -and $depth -eq $subDepth) {
                        $curTags.Add("${k}:${v}")
                    }
                }
                $pendingKey = $null
                continue
            }

            if ($line -match '^"((?:\\.|[^"])*)"\s*$') {
                $pendingKey = $Matches[1]
                continue
            }

            if ($line -eq "{") {
                $depth++
                if (-not $inItems -and $pendingKey -eq "items" -and $depth -eq 2) {
                    $inItems = $true
                    $itemsDepth = $depth
                } elseif ($inItems -and $depth -eq ($itemsDepth + 1) -and $null -ne $pendingKey) {
                    $itemDepth = $depth
                    $curId = $pendingKey
                    $curName = $null; $curItemName = $null; $curPrefab = $null
                    $curSlot = $null; $curModel = $null; $curDesc = $null
                    $curHeroes.Clear(); $curStyles.Clear(); $curVisualMods.Clear(); $curTags.Clear()
                    $subSection = $null; $subDepth = -1
                    $inStyleEntry = $false; $styleDepth = -1
                    $inVisualModifier = $false; $visModDepth = -1
                } elseif ($inItems -and $itemDepth -gt 0 -and $depth -eq ($itemDepth + 1) -and $null -ne $pendingKey) {
                    $subSection = $pendingKey.ToLowerInvariant()
                    $subDepth = $depth
                } elseif ($subSection -eq "visuals" -and $depth -eq ($subDepth + 2) -and $null -ne $pendingKey) {
                    # Inside visuals -> styles -> <idx> OR asset_modifier*
                    if ($pendingKey -match '^\d+$') {
                        $inStyleEntry = $true
                        $styleDepth = $depth
                    }
                } elseif ($subSection -eq "visuals" -and $depth -eq ($subDepth + 1) -and $null -ne $pendingKey -and $pendingKey.ToLowerInvariant().StartsWith("asset_modifier")) {
                    $inVisualModifier = $true
                    $visModDepth = $depth
                }
                $pendingKey = $null
                continue
            }

            if ($line -eq "}") {
                if ($inVisualModifier -and $depth -eq $visModDepth) {
                    $inVisualModifier = $false; $visModDepth = -1
                } elseif ($inStyleEntry -and $depth -eq $styleDepth) {
                    $inStyleEntry = $false; $styleDepth = -1
                } elseif ($null -ne $subSection -and $depth -eq $subDepth) {
                    $subSection = $null; $subDepth = -1
                } elseif ($inItems -and $depth -eq $itemDepth) {
                    # Evaluate filter match
                    $heroMatch = $null
                    foreach ($hh in $curHeroes) {
                        if ($heroSet.Contains($hh)) { $heroMatch = $hh; break }
                    }
                    $modelNorm = if ($curModel) { Normalize-AssetPath $curModel } else { "" }
                    $modelMatch = ($modelNorm -ne "" -and $shortModels.Contains($modelNorm))
                    $tagMatch = $false
                    if ($null -eq $heroMatch -and -not $modelMatch -and $tagList.Count -gt 0) {
                        $haystack = (@($curName, $curItemName, $curModel, $curDesc) + @($curTags)) -join " "
                        $hayLower = $haystack.ToLowerInvariant()
                        foreach ($tg in $tagList) {
                            if ($hayLower.Contains($tg)) { $tagMatch = $true; break }
                        }
                    }

                    if ($null -ne $heroMatch -or $modelMatch -or $tagMatch) {
                        $heroOut = if ($null -ne $heroMatch) { $heroMatch } elseif ($curHeroes.Count -gt 0) { $curHeroes[0] } else { $null }
                        $matched.Add([PSCustomObject][ordered]@{
                            item_def         = $curId
                            name             = $curName
                            prefab           = $curPrefab
                            hero             = $heroOut
                            slot             = $curSlot
                            model_player     = if ($curModel) { Normalize-AssetPath $curModel } else { $null }
                            styles           = @($curStyles)
                            visual_modifiers = @($curVisualMods)
                        })
                    }
                    $itemDepth = -1
                } elseif ($inItems -and $depth -eq $itemsDepth) {
                    $inItems = $false; $itemsDepth = -1
                }
                $depth--
                $pendingKey = $null
                continue
            }

            $pendingKey = $null
        }
    } finally {
        $reader.Dispose()
    }

    return @($matched | Sort-Object @{ Expression = { $_.item_def } })
}

# Stream-parse scripts/npc/portraits.txt strictly matching shortlist models
function Parse-PortraitsSubset([string]$PortraitsPath, $FilterObj) {
    $shortModels = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if ((Test-HasProperty $FilterObj "shortlist") -and (Test-HasProperty $FilterObj.shortlist "vmdl")) {
        foreach ($m in @($FilterObj.shortlist.vmdl)) {
            if ($m) { [void]$shortModels.Add((Normalize-AssetPath ([string]$m))) }
        }
    }

    $entries = [ordered]@{}
    $reader = New-Object System.IO.StreamReader($PortraitsPath, [System.Text.Encoding]::UTF8, $true)
    try {
        $depth = 0
        $pendingKey = $null
        $inPortraits = $false
        $portraitsDepth = -1
        $entryDepth = -1
        $curModelKey = $null
        $curCam = $null
        $curBg = $null
        $curAnimRate = $null
        $subKey = $null
        $subDepth = -1
        $curCameras = $null
        $curCamName = $null
        $curCamDepth = -1
        $curCamProps = $null

        while ($null -ne ($rawLine = $reader.ReadLine())) {
            $line = $rawLine.Trim()
            if ($line -eq "" -or $line.StartsWith("//")) { continue }

            if ($line -match '^"((?:\\.|[^"])*)"\s+"((?:\\.|[^"])*)"') {
                $k = $Matches[1]; $v = $Matches[2]
                if ($inPortraits -and $entryDepth -gt 0) {
                    if ($depth -eq $entryDepth) {
                        switch ($k.ToLowerInvariant()) {
                            "portraitbackgroundmodel" { $curBg = $v }
                            "portraitanimationactivity" { }
                            "portraitanimationrate" {
                                $rate = 0.0
                                if ([double]::TryParse($v, [System.Globalization.NumberStyles]::Float, $inv, [ref]$rate)) {
                                    $curAnimRate = $rate
                                } else {
                                    $curAnimRate = $v
                                }
                            }
                        }
                    } elseif ($subKey -eq "cameras" -and $curCamDepth -gt 0 -and $depth -eq $curCamDepth) {
                        $curCamProps[$k] = $v
                    } elseif ($null -eq $subKey -and $k.ToLowerInvariant().StartsWith("portrait")) {
                        if ($k.ToLowerInvariant() -eq "portraitcameraposition" -or $k.ToLowerInvariant() -eq "portraitcameraangles") {
                            $curCamProps = if ($null -eq $curCam) { [ordered]@{} } else { $curCam }
                            $curCamProps[$k] = $v
                            $curCam = $curCamProps
                        }
                    }
                }
                $pendingKey = $null
                continue
            }

            if ($line -match '^"((?:\\.|[^"])*)"\s*$') {
                $pendingKey = $Matches[1]
                continue
            }

            if ($line -eq "{") {
                $depth++
                if (-not $inPortraits -and $pendingKey -eq "Portraits" -and $depth -eq 1) {
                    $inPortraits = $true
                    $portraitsDepth = $depth
                } elseif ($inPortraits -and $depth -eq ($portraitsDepth + 1) -and $null -ne $pendingKey) {
                    $entryDepth = $depth
                    $curModelKey = Normalize-AssetPath $pendingKey
                    $curBg = $null; $curAnimRate = $null; $curCam = $null
                    $curCameras = [ordered]@{}
                    $subKey = $null; $subDepth = -1
                    $curCamName = $null; $curCamDepth = -1; $curCamProps = $null
                } elseif ($inPortraits -and $entryDepth -gt 0 -and $depth -eq ($entryDepth + 1) -and $null -ne $pendingKey) {
                    $subKey = $pendingKey.ToLowerInvariant()
                    $subDepth = $depth
                } elseif ($subKey -eq "cameras" -and $depth -eq ($subDepth + 1) -and $null -ne $pendingKey) {
                    $curCamName = $pendingKey
                    $curCamDepth = $depth
                    $curCamProps = [ordered]@{}
                }
                $pendingKey = $null
                continue
            }

            if ($line -eq "}") {
                if ($subKey -eq "cameras" -and $depth -eq $curCamDepth) {
                    if ($null -ne $curCamName) { $curCameras[$curCamName] = $curCamProps }
                    $curCamName = $null; $curCamDepth = -1; $curCamProps = $null
                } elseif ($null -ne $subKey -and $depth -eq $subDepth) {
                    $subKey = $null; $subDepth = -1
                } elseif ($inPortraits -and $depth -eq $entryDepth) {
                    if ($curModelKey -and $shortModels.Contains($curModelKey)) {
                        $camOut = if ($curCameras.Count -gt 0) { $curCameras } elseif ($null -ne $curCam) { [ordered]@{ default = $curCam } } else { [ordered]@{} }
                        $entries[$curModelKey] = [ordered]@{
                            model_path       = $curModelKey
                            cameras          = $camOut
                            background_model = if ($curBg) { Normalize-AssetPath $curBg } else { $null }
                            animation_rate   = $curAnimRate
                        }
                    }
                    $entryDepth = -1
                } elseif ($inPortraits -and $depth -eq $portraitsDepth) {
                    $inPortraits = $false; $portraitsDepth = -1
                }
                $depth--
                $pendingKey = $null
                continue
            }

            $pendingKey = $null
        }
    } finally {
        $reader.Dispose()
    }

    $sorted = [ordered]@{}
    foreach ($k in ($entries.Keys | Sort-Object)) { $sorted[$k] = $entries[$k] }
    return $sorted
}

# Split resourceinfo.exe -all sequential blocks (RERL, RED2, DATA, ASEQ, AGRP, MDAT, CTRL, etc.)
function Split-ResourceInfoBlocks([string]$Text) {
    $blocks = @{}
    $recognized = $false
    if ([string]::IsNullOrWhiteSpace($Text)) {
        return [ordered]@{ blocks = $blocks; recognized_header = $false; full_text = "" }
    }
    $knownBlockNames = 'RERL|RED2|REDI|DATA|ASEQ|AGRP|MDAT|CTRL|NTRO|MBUF|PHYS|ANIM|INSG|VBIB|SNAP'
    $extRefsHeaderPattern = '^\s*(?:={2,}|-{2,})\s*Resource\s+External\s+Refs\s*:?\s*(?:={2,}|-{2,})?\s*$'
    $resourceBlocksHeaderPattern = '^\s*(?:={2,}|-{2,})\s*Resource\s+Blocks\s*:.*$'
    $summaryBlockLinePattern = '^\s*--\s*Block(?:\s+\d+)?\s*:\s*[A-Z][A-Z0-9_]*\s+Size\s*:'
    $valveNamedBlockHeaderPattern = '^\s*(?:={2,}|-{2,})\s*"?([A-Z][A-Z0-9_]{1,7})"?\s+[Bb]lock(?:\s*\([^)]*\))?\s*(?:={2,}|-{2,})?\s*$'
    $quotedBlockHeaderPattern = '^\s*(?:={2,}|-{2,})\s*Data\s+for\s+block\s+"([A-Z][A-Z0-9_]{1,7})"\s*(?:={2,}|-{2,})?\s*$'
    $headerPrefix = '(?:={2,}\s*|-{2,}\s*|Block\s*[:=]\s*)(?:(?:[A-Za-z0-9_]+\s+)?[Bb]lock\s*[:=]?\s*)?'
    $headerLinePattern = '^\s*' + $headerPrefix + '"?(' + $knownBlockNames + ')"?\b(?:\s*\([^)]*\))?(?:\s*[:=-]+\s*.*)?\s*$'
    $recognizedPattern = '(?m)(?:^|\n)\s*(?:' + $headerPrefix + '(?:' + $knownBlockNames + ')\b|(?:={2,}|-{2,})\s*(?:(?:' + $knownBlockNames + ')\s+[Bb]lock\b|Resource\s+External\s+Refs\b|Data\s+for\s+block\s+"[A-Z][A-Z0-9_]{1,7}"))'
    $unknownTypedHeaderPattern = '^\s*(?:={2,}|-{2,})\s+[A-Za-z0-9_]+\s+[Bb]lock\s+[A-Z][A-Z0-9]{2,3}\s*\(\d+\s*bytes?\)\s*(?:={2,}|-{2,})\s*$'
    if ($Text -cmatch $recognizedPattern -or $Text -match '(?im)Resource\s+Type:|<!--\s*kv3\b') {
        $recognized = $true
    }
    $lines = $Text -split '\r?\n'
    $curBlock = $null
    $sbMap = @{}
    $extRefsSb = $null
    foreach ($line in $lines) {
        if ($line -cmatch $summaryBlockLinePattern -or $line -imatch $resourceBlocksHeaderPattern) {
            $curBlock = $null
            $recognized = $true
            continue
        }
        if ($line -imatch $extRefsHeaderPattern) {
            $curBlock = "__EXT_REFS__"
            if ($null -eq $extRefsSb) { $extRefsSb = New-Object System.Text.StringBuilder }
            $recognized = $true
            continue
        }
        if ($line -cmatch $valveNamedBlockHeaderPattern) {
            $cand = $Matches[1].ToUpperInvariant()
            $recognized = $true
            if ($cand -cmatch ('^(?:' + $knownBlockNames + ')$')) {
                $curBlock = $cand
                if (-not $sbMap.ContainsKey($curBlock)) {
                    $sbMap[$curBlock] = New-Object System.Text.StringBuilder
                }
            } else {
                $curBlock = $null
            }
            continue
        }
        if ($line -cmatch $quotedBlockHeaderPattern) {
            $cand = $Matches[1].ToUpperInvariant()
            $recognized = $true
            if ($cand -cmatch ('^(?:' + $knownBlockNames + ')$')) {
                $curBlock = $cand
                if (-not $sbMap.ContainsKey($curBlock)) {
                    $sbMap[$curBlock] = New-Object System.Text.StringBuilder
                }
            } else {
                $curBlock = $null
            }
            continue
        }
        if ($line -cmatch $headerLinePattern) {
            $curBlock = $Matches[1].ToUpperInvariant()
            if (-not $sbMap.ContainsKey($curBlock)) {
                $sbMap[$curBlock] = New-Object System.Text.StringBuilder
            }
            $recognized = $true
            continue
        }
        if ($line -cmatch $unknownTypedHeaderPattern -or $line -cmatch '^\s*(?:={2,}|-{2,})\s*.+?\s*(?:={2,}|-{2,})\s*$') {
            $curBlock = $null
            $recognized = $true
            continue
        }
        if ($curBlock -ceq "__EXT_REFS__" -and $null -ne $extRefsSb) {
            [void]$extRefsSb.AppendLine($line)
        } elseif ($null -ne $curBlock) {
            [void]$sbMap[$curBlock].AppendLine($line)
        }
    }
    foreach ($k in $sbMap.Keys) {
        $blocks[$k] = $sbMap[$k].ToString()
    }
    if (-not $blocks.ContainsKey("RERL") -and $null -ne $extRefsSb -and $extRefsSb.Length -gt 0) {
        $blocks["RERL"] = $extRefsSb.ToString()
    }
    return [ordered]@{
        blocks            = $blocks
        recognized_header = $recognized
        full_text         = $Text
    }
}

function Extract-KvArrayBlock([string]$Text, [string]$KeyName) {
    $pattern = '(?i)\b' + [regex]::Escape($KeyName) + '\s*=\s*\['
    $m = [regex]::Match($Text, $pattern)
    if (-not $m.Success) { return $null }
    $start = $m.Index + $m.Length
    $depth = 1
    $inStr = $false
    $esc = $false
    for ($i = $start; $i -lt $Text.Length; $i++) {
        $ch = $Text[$i]
        if ($inStr) {
            if ($esc) { $esc = $false }
            elseif ($ch -eq '\') { $esc = $true }
            elseif ($ch -eq '"') { $inStr = $false }
            continue
        }
        if ($ch -eq '"') { $inStr = $true; continue }
        if ($ch -eq '[') { $depth++ }
        elseif ($ch -eq ']') {
            $depth--
            if ($depth -eq 0) {
                return $Text.Substring($start, $i - $start)
            }
        }
    }
    return $null
}

function Split-KvTopLevelObjects([string]$ArrayBody) {
    $objs = New-Object System.Collections.Generic.List[string]
    if ([string]::IsNullOrWhiteSpace($ArrayBody)) { return @() }
    $depth = 0
    $objStart = -1
    $inStr = $false
    $esc = $false
    for ($i = 0; $i -lt $ArrayBody.Length; $i++) {
        $ch = $ArrayBody[$i]
        if ($inStr) {
            if ($esc) { $esc = $false }
            elseif ($ch -eq '\') { $esc = $true }
            elseif ($ch -eq '"') { $inStr = $false }
            continue
        }
        if ($ch -eq '"') { $inStr = $true; continue }
        if ($ch -eq '{') {
            if ($depth -eq 0) { $objStart = $i }
            $depth++
        } elseif ($ch -eq '}') {
            $depth--
            if ($depth -eq 0 -and $objStart -ge 0) {
                $objs.Add($ArrayBody.Substring($objStart, $i - $objStart + 1))
                $objStart = -1
            }
        }
    }
    return @($objs.ToArray())
}

function Extract-KvSubObjectBlock([string]$Text, [string]$KeyName) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $pattern = '(?i)\b' + [regex]::Escape($KeyName) + '\s*=\s*\{'
    $m = [regex]::Match($Text, $pattern)
    if (-not $m.Success) { return $null }
    $start = $m.Index + $m.Length
    $depth = 1
    $inStr = $false
    $esc = $false
    for ($i = $start; $i -lt $Text.Length; $i++) {
        $ch = $Text[$i]
        if ($inStr) {
            if ($esc) { $esc = $false }
            elseif ($ch -eq '\') { $esc = $true }
            elseif ($ch -eq '"') { $inStr = $false }
            continue
        }
        if ($ch -eq '"') { $inStr = $true; continue }
        if ($ch -eq '{') { $depth++ }
        elseif ($ch -eq '}') {
            $depth--
            if ($depth -eq 0) {
                return $Text.Substring($start, $i - $start)
            }
        }
    }
    return $null
}

function Extract-KvFloatInputValue([string]$Text, [string]$KeyName) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $numPat = '([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)'
    $mScalar = [regex]::Match($Text, '(?im)\b' + [regex]::Escape($KeyName) + '\s*=\s*' + $numPat + '(?=\s+(?:[,}\r\nA-Za-z_]|$)|[,}\r\n]|$)')
    if ($mScalar.Success) {
        return [double]::Parse($mScalar.Groups[1].Value, $inv)
    }
    $sub = Extract-KvSubObjectBlock $Text $KeyName
    if ($null -ne $sub) {
        $mLit = [regex]::Match($sub, '(?im)\b(?:m_flLiteralValue|m_nLiteralValue)\s*=\s*' + $numPat + '\b')
        if ($mLit.Success) {
            return [double]::Parse($mLit.Groups[1].Value, $inv)
        }
    }
    return $null
}

function Extract-KvIntInputValue([string]$Text, [string]$KeyName) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $mScalar = [regex]::Match($Text, '(?im)\b' + [regex]::Escape($KeyName) + '\s*=\s*(-?\d+)(?=\s+(?:[,}\r\nA-Za-z_]|$)|[,}\r\n]|$)')
    if ($mScalar.Success) {
        return [int]$mScalar.Groups[1].Value
    }
    $sub = Extract-KvSubObjectBlock $Text $KeyName
    if ($null -ne $sub) {
        $mLit = [regex]::Match($sub, '(?im)\b(?:m_nLiteralValue|m_flLiteralValue)\s*=\s*(-?\d+(?:\.\d+)?)\b')
        if ($mLit.Success) {
            return [int][Math]::Round([double]::Parse($mLit.Groups[1].Value, $inv))
        }
    }
    return $null
}

function Extract-KvFloatArray([string]$Text, [string]$KeyName) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $m = [regex]::Match($Text, '(?is)\b' + [regex]::Escape($KeyName) + '\s*=\s*\[\s*([^\[\]]+?)\s*\]')
    if (-not $m.Success) { return $null }
    $parts = @([regex]::Matches($m.Groups[1].Value, '[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?') | ForEach-Object { [double]::Parse($_.Value, $inv) })
    if ($parts.Count -eq 0) { return $null }
    return ,$parts
}

function Get-KvTopLevelStringField([string]$ObjText, [string[]]$Keys) {
    if ([string]::IsNullOrWhiteSpace($ObjText) -or $null -eq $Keys -or $Keys.Count -eq 0) { return $null }
    $sb = New-Object System.Text.StringBuilder
    $braceDepth = 0
    $bracketDepth = 0
    $inStr = $false
    $esc = $false
    for ($i = 0; $i -lt $ObjText.Length; $i++) {
        $ch = $ObjText[$i]
        if ($inStr) {
            if ($braceDepth -eq 1 -and $bracketDepth -eq 0) { [void]$sb.Append($ch) }
            if ($esc) { $esc = $false }
            elseif ($ch -eq '\') { $esc = $true }
            elseif ($ch -eq '"') { $inStr = $false }
            continue
        }
        if ($ch -eq '"') {
            $inStr = $true
            if ($braceDepth -eq 1 -and $bracketDepth -eq 0) { [void]$sb.Append($ch) }
            continue
        }
        if ($ch -eq '{') {
            $braceDepth++
            if ($braceDepth -eq 1 -and $bracketDepth -eq 0) { [void]$sb.Append($ch) }
            continue
        }
        if ($ch -eq '}') {
            if ($braceDepth -eq 1 -and $bracketDepth -eq 0) { [void]$sb.Append($ch) }
            $braceDepth--
            continue
        }
        if ($ch -eq '[') {
            $bracketDepth++
            continue
        }
        if ($ch -eq ']') {
            if ($bracketDepth -gt 0) { $bracketDepth-- }
            continue
        }
        if ($braceDepth -eq 1 -and $bracketDepth -eq 0) {
            [void]$sb.Append($ch)
        }
    }
    $topText = $sb.ToString()
    $keyAlt = ($Keys | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $m = [regex]::Match($topText, '(?i)(?:(?m)^\s*|\{\s*)(?:' + $keyAlt + ')\s*=\s*"([^"]+)"')
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}

# Resilient parsers for decompiled KV3 / resourceinfo -all text dumps
function Parse-VmdlText([string]$Text, [string]$SourceTag) {
    $split = Split-ResourceInfoBlocks $Text
    $primaryParts = New-Object System.Collections.Generic.List[string]
    foreach ($blkKey in @("DATA", "MDAT", "ASEQ", "AGRP", "ANIM")) {
        if ($split.blocks.ContainsKey($blkKey) -and -not [string]::IsNullOrWhiteSpace($split.blocks[$blkKey])) {
            $primaryParts.Add($split.blocks[$blkKey])
        }
    }
    $primaryText = if ($primaryParts.Count -gt 0) {
        $primaryParts -join "`n"
    } else {
        $Text
    }

    $bMin = $null; $bMax = $null
    if ($primaryText -match '(?:m_vMinBounds|m_vecMins)\s*=\s*\[\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)') {
        $bMin = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    } elseif ($primaryText -match 'Mins?\s*[\(:=]?\s*([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)') {
        $bMin = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    }
    if ($primaryText -match '(?:m_vMaxBounds|m_vecMaxs)\s*=\s*\[\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)') {
        $bMax = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    } elseif ($primaryText -match 'Maxs?\s*[\(:=]?\s*([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)') {
        $bMax = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    }

    $attachments = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $attachmentsDetailed = New-Object System.Collections.Generic.List[object]
    $attDetailSeen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($attKey in @("m_attachments", "Attachments")) {
        $attBlock = Extract-KvArrayBlock $primaryText $attKey
        if ($attBlock) {
            foreach ($attObj in (Split-KvTopLevelObjects $attBlock)) {
                $mName = [regex]::Match($attObj, '(?i)(?:(?m)^\s*|\{\s*)(?:m_name|m_sName|name)\s*=\s*"([^"]+)"')
                if (-not $mName.Success) { continue }
                $aName = $mName.Groups[1].Value
                [void]$attachments.Add($aName)
                if ($attDetailSeen.Add($aName)) {
                    $infBone = $null
                    $infArr = Extract-KvArrayBlock $attObj "m_influenceNames"
                    if ($infArr) {
                        $mBone = [regex]::Match($infArr, '"([^"]+)"')
                        if ($mBone.Success) { $infBone = $mBone.Groups[1].Value }
                    }
                    if (-not $infBone) {
                        $mBoneSingle = [regex]::Match($attObj, '(?i)\b(?:m_influenceName|influence_bone|parent_bone)\s*=\s*"([^"]+)"')
                        if ($mBoneSingle.Success) { $infBone = $mBoneSingle.Groups[1].Value }
                    }
                    $aOffset = $null
                    $offArr = Extract-KvArrayBlock $attObj "m_vInfluenceOffsets"
                    if ($offArr) {
                        $mOff = [regex]::Match($offArr, '\[\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)\s*,\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)\s*,\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)\s*\]')
                        if ($mOff.Success) {
                            $aOffset = @([double]::Parse($mOff.Groups[1].Value, $inv), [double]::Parse($mOff.Groups[2].Value, $inv), [double]::Parse($mOff.Groups[3].Value, $inv))
                        }
                    }
                    if ($null -eq $aOffset) {
                        $aOffset = Extract-KvFloatArray $attObj "m_vOffset"
                    }
                    if ($null -eq $aOffset) {
                        $aOffset = Extract-KvFloatArray $attObj "offset"
                    }
                    $attachmentsDetailed.Add([PSCustomObject][ordered]@{
                        name           = $aName
                        influence_bone = $infBone
                        offset         = $aOffset
                    })
                }
            }
            foreach ($m in [regex]::Matches($attBlock, '(?m)^\s*(?:m_name|m_sName|name)\s*=\s*"([^"]+)"')) {
                [void]$attachments.Add($m.Groups[1].Value)
            }
        }
    }
    foreach ($m in [regex]::Matches($primaryText, '(?im)^\s*attachment\s+"?([A-Za-z0-9_]+)"?')) {
        [void]$attachments.Add($m.Groups[1].Value)
    }

    $sequences = New-Object System.Collections.Generic.List[object]
    $seqSeen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $activitySet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($am in [regex]::Matches($primaryText, '\b(ACT_[A-Z0-9_]+)\b')) {
        [void]$activitySet.Add($am.Groups[1].Value)
    }
    # Build animation metadata lookup across ANIM / AGRP / DATA (and fallback $primaryText)
    # because Source 2 .vmdl_c splits ASEQ (m_localS1SeqDescArray) and ANIM/AGRP (m_animArray).
    $animInfoByName = @{}
    $animInfoList = New-Object System.Collections.Generic.List[object]
    $animSourceTexts = New-Object System.Collections.Generic.List[string]
    foreach ($blkKey in @("ANIM", "AGRP", "DATA")) {
        if ($split.blocks.ContainsKey($blkKey) -and -not [string]::IsNullOrWhiteSpace($split.blocks[$blkKey])) {
            $animSourceTexts.Add($split.blocks[$blkKey])
        }
    }
    if ($animSourceTexts.Count -eq 0 -and -not [string]::IsNullOrWhiteSpace($primaryText)) {
        $animSourceTexts.Add($primaryText)
    }

    $localAnimNames = New-Object System.Collections.Generic.List[string]
    foreach ($srcText in $animSourceTexts) {
        $laArr = Extract-KvArrayBlock $srcText "m_localAnimArray"
        if (-not $laArr) { continue }
        $laObjs = @(Split-KvTopLevelObjects $laArr)
        if ($laObjs.Count -gt 0) {
            foreach ($lo in $laObjs) {
                $mLa = [regex]::Match($lo, '(?i)(?:(?m)^\s*|\{\s*)(?:m_sName|m_szName|m_name|name)\s*=\s*"([^"]+)"')
                if ($mLa.Success) { $localAnimNames.Add($mLa.Groups[1].Value) }
            }
        } else {
            foreach ($mLa in [regex]::Matches($laArr, '"([^"]+)"')) {
                $localAnimNames.Add($mLa.Groups[1].Value)
            }
        }
        if ($localAnimNames.Count -gt 0) { break }
    }

    foreach ($srcText in $animSourceTexts) {
        foreach ($animKey in @("m_animArray", "m_animDescArray")) {
            $animArr = Extract-KvArrayBlock $srcText $animKey
            if (-not $animArr) { continue }
            $recordIndex = ($animInfoList.Count -eq 0)
            foreach ($animObj in (Split-KvTopLevelObjects $animArr)) {
                $aName = Get-KvTopLevelStringField $animObj @("m_sName", "m_szName", "m_name", "name")
                if (-not $aName) {
                    if ($recordIndex) { $animInfoList.Add($null) }
                    continue
                }
                if ($aName -match '^(?:ACT_|AE_)') {
                    if ($recordIndex) { $animInfoList.Add($null) }
                    continue
                }
                $aFps = $null
                if ($animObj -match '(?i)\b(?:fps|m_flFPS)\s*=\s*([-\d\.]+)') {
                    $aFps = [double]::Parse($Matches[1], $inv)
                }
                $aFrames = $null
                if ($animObj -match '(?i)\b(?:m_nNumFrames|m_nFrames|m_numFrames|num_frames|frame_count)\s*=\s*(\d+)') {
                    $aFrames = [int]$Matches[1]
                }
                $aHasLoop = ($animObj -match '(?i)\bm_bLooping\s*=\s*(?:true|false)\b')
                $aLoop = ($animObj -match '(?i)\bm_bLooping\s*=\s*true\b')
                $aEvts = @([regex]::Matches($animObj, '(?:m_sEvent\s*=\s*"([^"]+)"|"(AE_[A-Z0-9_]+)")') | ForEach-Object {
                    if ($_.Groups[1].Success) { $_.Groups[1].Value } else { $_.Groups[2].Value }
                } | Sort-Object -Unique)

                $entry = $null
                if ($animInfoByName.ContainsKey($aName)) {
                    $entry = $animInfoByName[$aName]
                    if ($null -eq $entry.fps -and $null -ne $aFps) { $entry.fps = $aFps }
                    if ($null -eq $entry.frame_count -and $null -ne $aFrames) { $entry.frame_count = $aFrames }
                    if (-not $entry.has_looping -and $aHasLoop) {
                        $entry.looping = $aLoop
                        $entry.has_looping = $true
                    }
                    if ($aEvts.Count -gt 0) {
                        $entry.events = @((@($entry.events) + @($aEvts)) | Where-Object { $_ } | Sort-Object -Unique)
                    }
                } else {
                    $entry = [PSCustomObject][ordered]@{
                        name        = $aName
                        fps         = $aFps
                        frame_count = $aFrames
                        looping     = $aLoop
                        has_looping = $aHasLoop
                        events      = $aEvts
                    }
                    $animInfoByName[$aName] = $entry
                }
                $strippedName = $aName.TrimStart('@')
                if ($strippedName -and $strippedName -ne $aName -and -not $animInfoByName.ContainsKey($strippedName)) {
                    $animInfoByName[$strippedName] = $entry
                }
                if ($recordIndex) { $animInfoList.Add($entry) }
            }
        }
    }

    $resolveAnimInfo = {
        param([string]$SeqName, [string]$ObjText)
        if ($SeqName -and $animInfoByName.ContainsKey($SeqName)) {
            $direct = $animInfoByName[$SeqName]
            if (-not $SeqName.StartsWith('@')) {
                $atKey = '@' + $SeqName
                if ($animInfoByName.ContainsKey($atKey)) {
                    $atEntry = $animInfoByName[$atKey]
                    if ($null -eq $direct.frame_count -or $null -eq $direct.fps) {
                        return [PSCustomObject][ordered]@{
                            name        = $direct.name
                            fps         = if ($null -ne $direct.fps) { $direct.fps } else { $atEntry.fps }
                            frame_count = if ($null -ne $direct.frame_count) { $direct.frame_count } else { $atEntry.frame_count }
                            looping     = if ($direct.has_looping) { $direct.looping } else { $atEntry.looping }
                            has_looping = ($direct.has_looping -or $atEntry.has_looping)
                            events      = @((@($direct.events) + @($atEntry.events)) | Where-Object { $_ } | Sort-Object -Unique)
                        }
                    }
                }
            }
            return $direct
        }
        $strippedSeq = if ($SeqName) { $SeqName.TrimStart('@') } else { "" }
        if ($strippedSeq -and $animInfoByName.ContainsKey($strippedSeq)) {
            return $animInfoByName[$strippedSeq]
        }
        if (-not [string]::IsNullOrWhiteSpace($ObjText)) {
            foreach ($mRef in [regex]::Matches($ObjText, '(?i)\b(?:m_sAnimName|m_animName|m_szAnimName)\s*=\s*"([^"]+)"')) {
                $cand = $mRef.Groups[1].Value
                if ($animInfoByName.ContainsKey($cand)) { return $animInfoByName[$cand] }
                $candStrip = $cand.TrimStart('@')
                if ($candStrip -and $animInfoByName.ContainsKey($candStrip)) { return $animInfoByName[$candStrip] }
            }
            $refArr = Extract-KvArrayBlock $ObjText "m_localReferenceArray"
            if ($refArr) {
                $strRefs = @([regex]::Matches($refArr, '"([^"]+)"'))
                foreach ($mSr in $strRefs) {
                    $cand = $mSr.Groups[1].Value
                    if ($animInfoByName.ContainsKey($cand)) { return $animInfoByName[$cand] }
                    $candStrip = $cand.TrimStart('@')
                    if ($candStrip -and $animInfoByName.ContainsKey($candStrip)) { return $animInfoByName[$candStrip] }
                }
                if ($strRefs.Count -eq 0) {
                    foreach ($mIdx in [regex]::Matches($refArr, '(?<![-\w])(\d+)(?!\w)')) {
                        $idx = [int]$mIdx.Groups[1].Value
                        if ($localAnimNames.Count -gt 0) {
                            if ($idx -ge 0 -and $idx -lt $localAnimNames.Count) {
                                $lName = $localAnimNames[$idx]
                                if ($animInfoByName.ContainsKey($lName)) { return $animInfoByName[$lName] }
                                $lStrip = $lName.TrimStart('@')
                                if ($lStrip -and $animInfoByName.ContainsKey($lStrip)) { return $animInfoByName[$lStrip] }
                            }
                        } elseif ($idx -ge 0 -and $idx -lt $animInfoList.Count -and $null -ne $animInfoList[$idx]) {
                            return $animInfoList[$idx]
                        }
                    }
                }
            }
            foreach ($mQ in [regex]::Matches($ObjText, '"([^"]+)"')) {
                $cand = $mQ.Groups[1].Value
                if (-not $cand -or $cand -eq $SeqName -or $cand -match '^(?:ACT_|AE_)') { continue }
                if ($animInfoByName.ContainsKey($cand)) { return $animInfoByName[$cand] }
                $candStrip = $cand.TrimStart('@')
                if ($candStrip -and $animInfoByName.ContainsKey($candStrip)) { return $animInfoByName[$candStrip] }
            }
        }
        return $null
    }

    $seqArr = Extract-KvArrayBlock $primaryText "m_localSequenceNameArray"
    $seqDescArr = Extract-KvArrayBlock $primaryText "m_localS1SeqDescArray"
    if (-not $seqDescArr) { $seqDescArr = Extract-KvArrayBlock $primaryText "m_seqDescArray" }
    if (-not $seqDescArr) { $seqDescArr = Extract-KvArrayBlock $primaryText "m_animArray" }

    if ($seqDescArr) {
        foreach ($objText in (Split-KvTopLevelObjects $seqDescArr)) {
            $seqName = Get-KvTopLevelStringField $objText @("m_sName", "m_szName", "m_name", "name")
            if (-not $seqName) { continue }
            if ($seqName -match '^(?:ACT_|AE_)' -or -not $seqSeen.Add($seqName)) { continue }
            $act = $null
            $acts = @([regex]::Matches($objText, '(ACT_[A-Z0-9_]+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
            if ($acts.Count -gt 0) { $act = $acts[0] }
            $fps = $null
            if ($objText -match '(?i)\b(?:fps|m_flFPS)\s*=\s*([-\d\.]+)') { $fps = [double]::Parse($Matches[1], $inv) }
            $frames = $null
            if ($objText -match '(?i)\b(?:m_nNumFrames|m_nFrames|m_numFrames|num_frames|frame_count)\s*=\s*(\d+)') { $frames = [int]$Matches[1] }
            $hasLoop = ($objText -match '(?i)\bm_bLooping\s*=\s*(?:true|false)\b')
            $loop = ($objText -match '(?i)\bm_bLooping\s*=\s*true\b')
            $evts = @([regex]::Matches($objText, '(?:m_sEvent\s*=\s*"([^"]+)"|"(AE_[A-Z0-9_]+)")') | ForEach-Object { if ($_.Groups[1].Success) { $_.Groups[1].Value } else { $_.Groups[2].Value } } | Sort-Object -Unique)
            $animInfo = & $resolveAnimInfo $seqName $objText
            if ($null -ne $animInfo) {
                if ($null -eq $fps -and $null -ne $animInfo.fps) { $fps = $animInfo.fps }
                if ($null -eq $frames -and $null -ne $animInfo.frame_count) { $frames = $animInfo.frame_count }
                if (-not $hasLoop -and $animInfo.has_looping) { $loop = [bool]$animInfo.looping }
                if (@($animInfo.events).Count -gt 0) {
                    $evts = @((@($evts) + @($animInfo.events)) | Where-Object { $_ } | Sort-Object -Unique)
                }
            }
            $dur = if ($null -ne $fps -and $fps -gt 0 -and $null -ne $frames) { [Math]::Round($frames / $fps, 4) } else { $null }
            $sequences.Add([PSCustomObject][ordered]@{
                name        = $seqName
                activity    = $act
                frame_count = $frames
                fps         = $fps
                duration_s  = $dur
                looping     = $loop
                events      = $evts
            })
        }
    } else {
        foreach ($m in [regex]::Matches($primaryText, '(?is)(?:m_sName|m_szName)\s*=\s*"([^"]+)"(.{0,900}?)(?=(?:\b(?:m_sName|m_szName)\s*=\s*"|$))')) {
            $seqName = $m.Groups[1].Value
            $chunk = $m.Groups[2].Value
            if ($seqName -match '^(?:ACT_|AE_)' -or $chunk -notmatch '(?:fps|m_flFPS|ACT_|m_bLooping|m_nNumFrames|m_nFrames|m_numFrames|m_activityArray)') { continue }
            if (-not $seqSeen.Add($seqName)) { continue }
            $act = $null
            $acts = @([regex]::Matches($chunk, '(ACT_[A-Z0-9_]+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
            if ($acts.Count -gt 0) { $act = $acts[0] }
            $fps = $null
            if ($chunk -match '(?i)\b(?:fps|m_flFPS)\s*=\s*([-\d\.]+)') { $fps = [double]::Parse($Matches[1], $inv) }
            $frames = $null
            if ($chunk -match '(?i)\b(?:m_nNumFrames|m_nFrames|m_numFrames|num_frames|frame_count)\s*=\s*(\d+)') { $frames = [int]$Matches[1] }
            $hasLoop = ($chunk -match '(?i)\bm_bLooping\s*=\s*(?:true|false)\b')
            $loop = ($chunk -match '(?i)\bm_bLooping\s*=\s*true\b')
            $evts = @([regex]::Matches($chunk, '(?:m_sEvent\s*=\s*"([^"]+)"|"(AE_[A-Z0-9_]+)")') | ForEach-Object { if ($_.Groups[1].Success) { $_.Groups[1].Value } else { $_.Groups[2].Value } } | Sort-Object -Unique)
            $animInfo = & $resolveAnimInfo $seqName $chunk
            if ($null -ne $animInfo) {
                if ($null -eq $fps -and $null -ne $animInfo.fps) { $fps = $animInfo.fps }
                if ($null -eq $frames -and $null -ne $animInfo.frame_count) { $frames = $animInfo.frame_count }
                if (-not $hasLoop -and $animInfo.has_looping) { $loop = [bool]$animInfo.looping }
                if (@($animInfo.events).Count -gt 0) {
                    $evts = @((@($evts) + @($animInfo.events)) | Where-Object { $_ } | Sort-Object -Unique)
                }
            }
            $dur = if ($null -ne $fps -and $fps -gt 0 -and $null -ne $frames) { [Math]::Round($frames / $fps, 4) } else { $null }
            $sequences.Add([PSCustomObject][ordered]@{
                name        = $seqName
                activity    = $act
                frame_count = $frames
                fps         = $fps
                duration_s  = $dur
                looping     = $loop
                events      = $evts
            })
        }
    }
    if ($sequences.Count -eq 0 -and $seqArr) {
        foreach ($m in [regex]::Matches($seqArr, '"([^"]+)"')) {
            $sn = $m.Groups[1].Value
            if ($seqSeen.Add($sn)) {
                $sFps = $null; $sFrames = $null; $sLoop = $false; $sEvts = @()
                $animInfo = & $resolveAnimInfo $sn ""
                if ($null -ne $animInfo) {
                    $sFps = $animInfo.fps
                    $sFrames = $animInfo.frame_count
                    $sLoop = [bool]$animInfo.looping
                    $sEvts = @($animInfo.events)
                }
                $sDur = if ($null -ne $sFps -and $sFps -gt 0 -and $null -ne $sFrames) { [Math]::Round($sFrames / $sFps, 4) } else { $null }
                $sequences.Add([PSCustomObject][ordered]@{
                    name = $sn; activity = $null; frame_count = $sFrames; fps = $sFps; duration_s = $sDur; looping = $sLoop; events = $sEvts
                })
            }
        }
    }

    $skinSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $matGroups = Extract-KvArrayBlock $primaryText "m_materialGroups"
    if ($matGroups) {
        foreach ($m in [regex]::Matches($matGroups, '(?m)^\s*(?:m_name|name)\s*=\s*"([^"]+)"')) { [void]$skinSet.Add($m.Groups[1].Value) }
    }
    foreach ($m in [regex]::Matches($primaryText, '(?im)(?:skin_group|m_sSkinName)\s*=\s*"([^"]+)"')) { [void]$skinSet.Add($m.Groups[1].Value) }

    $bgSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $meshGroups = Extract-KvArrayBlock $primaryText "m_meshGroups"
    if ($meshGroups) {
        foreach ($m in [regex]::Matches($meshGroups, '"([^"]+)"')) { [void]$bgSet.Add($m.Groups[1].Value) }
    }
    foreach ($m in [regex]::Matches($primaryText, '(?im)(?:m_meshGroupName|body_group)\s*=\s*"([^"]+)"')) { [void]$bgSet.Add($m.Groups[1].Value) }

    $materialSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($mm in [regex]::Matches($Text, 'resource(?:_name)?:\s*"([^"]+\.vmat(?:_c)?)"')) {
        [void]$materialSet.Add((Normalize-AssetPath $mm.Groups[1].Value))
    }
    foreach ($mm in [regex]::Matches($Text, '(?i)(?<![a-z0-9_/])(?:materials|models|maps)/[a-z0-9_/\-\.]+\.vmat(?:_c)?')) {
        [void]$materialSet.Add((Normalize-AssetPath $mm.Value))
    }

    $hasData = ($null -ne $bMin -or $sequences.Count -gt 0 -or $attachments.Count -gt 0 -or $skinSet.Count -gt 0 -or $bgSet.Count -gt 0 -or $materialSet.Count -gt 0)
    $status = if ($hasData) { "PARSED" } elseif ($split.recognized_header) { "PARTIAL_EMPTY" } else { "PARSE_FAILED" }

    return [ordered]@{
        bounds_min           = $bMin
        bounds_max           = $bMax
        attachments          = @($attachments | Sort-Object)
        attachments_detailed = @($attachmentsDetailed.ToArray())
        sequences            = @($sequences.ToArray())
        activities           = @($activitySet | Sort-Object)
        skins                = @($skinSet | Sort-Object)
        bodygroups           = @($bgSet | Sort-Object)
        materials            = @($materialSet | Sort-Object)
        extraction_status    = $status
        source               = $SourceTag
    }
}

function Parse-VpcfText([string]$Text, [string]$SourceTag) {
    $split = Split-ResourceInfoBlocks $Text
    $dataText = if ($split.blocks.ContainsKey("DATA")) { $split.blocks["DATA"] } else { $Text }

    $cps = New-Object 'System.Collections.Generic.HashSet[int]'
    $cpParamRegex = '(?i)\b(m_nControlPoint(?:Number|[AB])?|m_nCP(?:\d+|Input|Index)?|m_iControlPoint|m_n(?:Output|Input|Position|Start|End|Target|Parent|LocalCoordinate|Scale|Distance|Color|Alpha|Duration|Attach|Orient|Direction|Ref|Source|Dest|Model)CP|m_n(?:Radius|Snapshot)ControlPoint|ControlPoint)\s*=\s*(?<![-\w])(\d+)\b'
    foreach ($m in [regex]::Matches($dataText, $cpParamRegex)) {
        $cpVal = [int]$m.Groups[2].Value
        if ($cpVal -ge 0 -and $cpVal -le 63) {
            [void]$cps.Add($cpVal)
        }
    }

    # Control point configurations (m_ControlPointConfigurationsList)
    $cpConfigs = New-Object System.Collections.Generic.List[object]
    $cpCfgArr = Extract-KvArrayBlock $dataText "m_ControlPointConfigurationsList"
    if ($cpCfgArr) {
        foreach ($cfgObj in (Split-KvTopLevelObjects $cpCfgArr)) {
            $mCfgName = [regex]::Match($cfgObj, '(?i)(?:(?m)^\s*|\{\s*)(?:m_name|name)\s*=\s*"([^"]+)"')
            $cfgName = if ($mCfgName.Success) { $mCfgName.Groups[1].Value } else { "unnamed" }
            $drivers = New-Object System.Collections.Generic.List[object]
            $drvArr = Extract-KvArrayBlock $cfgObj "m_drivers"
            if ($drvArr) {
                foreach ($drvObj in (Split-KvTopLevelObjects $drvArr)) {
                    $drvCp = $null
                    $mCp = [regex]::Match($drvObj, '(?i)\b(?:m_iControlPoint|m_nControlPoint)\s*=\s*(\d+)\b')
                    if ($mCp.Success) {
                        $drvCp = [int]$mCp.Groups[1].Value
                        if ($drvCp -ge 0 -and $drvCp -le 63) { [void]$cps.Add($drvCp) }
                    }
                    $mAttachType = [regex]::Match($drvObj, '(?i)\bm_iAttachType\s*=\s*"([^"]+)"')
                    $mEntity = [regex]::Match($drvObj, '(?i)\bm_entityName\s*=\s*"([^"]+)"')
                    $mAttachName = [regex]::Match($drvObj, '(?i)\bm_attachmentName\s*=\s*"([^"]+)"')
                    $drivers.Add([PSCustomObject][ordered]@{
                        cp              = $drvCp
                        attach_type     = if ($mAttachType.Success) { $mAttachType.Groups[1].Value } else { $null }
                        entity_name     = if ($mEntity.Success) { $mEntity.Groups[1].Value } else { $null }
                        attachment_name = if ($mAttachName.Success) { $mAttachName.Groups[1].Value } else { $null }
                        vec_offset      = (Extract-KvFloatArray $drvObj "m_vecOffset")
                        ang_offset      = (Extract-KvFloatArray $drvObj "m_angOffset")
                    })
                }
            }
            $cpConfigs.Add([PSCustomObject][ordered]@{
                name    = $cfgName
                drivers = @($drivers.ToArray())
            })
        }
    }

    # Control point bindings across particle operator sections (deduped, capped at 25/CP)
    $cpBindBuckets = @{}
    $cpBindSeen = @{}
    $renderersSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $emittersList = New-Object System.Collections.Generic.List[object]
    $vpcfSections = @("m_Initializers", "m_Operators", "m_Emitters", "m_ForceGenerators", "m_Constraints", "m_Renderers")
    foreach ($secName in $vpcfSections) {
        $secArr = Extract-KvArrayBlock $dataText $secName
        if (-not $secArr) { continue }
        foreach ($objText in (Split-KvTopLevelObjects $secArr)) {
            $mCls = [regex]::Match($objText, '(?i)\b_class\s*=\s*"([^"]+)"')
            $clsName = if ($mCls.Success) { $mCls.Groups[1].Value } else { "unknown" }
            $mFieldOut = [regex]::Match($objText, '(?i)\bm_nFieldOutput\s*=\s*(?:"([^"]+)"|(\d+))')
            $fieldOut = if ($mFieldOut.Success) {
                if ($mFieldOut.Groups[1].Success) { $mFieldOut.Groups[1].Value } else { $mFieldOut.Groups[2].Value }
            } else { $null }

            if ($secName -eq "m_Renderers" -and $clsName -ne "unknown") {
                [void]$renderersSet.Add($clsName)
            }
            if ($secName -eq "m_Emitters") {
                $emittersList.Add([PSCustomObject][ordered]@{
                    class             = $clsName
                    emission_duration = (Extract-KvFloatInputValue $objText "m_flEmissionDuration")
                    emit_rate         = (Extract-KvFloatInputValue $objText "m_flEmitRate")
                    particles_to_emit = (Extract-KvIntInputValue $objText "m_nParticlesToEmit")
                    start_time        = (Extract-KvFloatInputValue $objText "m_flStartTime")
                })
            }

            foreach ($cm in [regex]::Matches($objText, $cpParamRegex)) {
                $cpNum = [int]$cm.Groups[2].Value
                if ($cpNum -lt 0 -or $cpNum -gt 63) { continue }
                [void]$cps.Add($cpNum)
                $cpKey = [string]$cpNum
                if (-not $cpBindBuckets.ContainsKey($cpKey)) {
                    $cpBindBuckets[$cpKey] = New-Object System.Collections.Generic.List[object]
                    $cpBindSeen[$cpKey] = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
                }
                if ($cpBindBuckets[$cpKey].Count -ge 25) { continue }
                $paramName = $cm.Groups[1].Value
                $dedupKey = "$secName|$clsName|$paramName|$fieldOut"
                if ($cpBindSeen[$cpKey].Add($dedupKey)) {
                    $cpBindBuckets[$cpKey].Add([PSCustomObject][ordered]@{
                        section      = $secName
                        class        = $clsName
                        param        = $paramName
                        field_output = $fieldOut
                    })
                }
            }
        }
    }
    $cpBindingsOrdered = [ordered]@{}
    foreach ($cpInt in (@($cpBindBuckets.Keys | ForEach-Object { [int]$_ }) | Sort-Object)) {
        $k = [string]$cpInt
        $cpBindingsOrdered[$k] = @($cpBindBuckets[$k].ToArray())
    }

    $renderers = @($renderersSet | Sort-Object)
    $emitsDeferredLight = ($renderers -contains "C_OP_RenderDeferredLight")
    $maxParticles = Extract-KvIntInputValue $dataText "m_nMaxParticles"
    $lifetimes = [ordered]@{
        min      = (Extract-KvFloatInputValue $dataText "m_flLifetimeMin")
        max      = (Extract-KvFloatInputValue $dataText "m_flLifetimeMax")
        constant = (Extract-KvFloatInputValue $dataText "m_flConstantLifespan")
    }

    $children = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $childrenDetailed = New-Object System.Collections.Generic.List[object]
    $childArr = Extract-KvArrayBlock $dataText "m_Children"
    if ($childArr) {
        foreach ($chObj in (Split-KvTopLevelObjects $childArr)) {
            $mRef = [regex]::Match($chObj, 'm_ChildRef\s*=\s*(?:resource(?:_name)?:\s*)?"([^"]+\.vpcf(?:_c)?)"')
            if (-not $mRef.Success) { continue }
            $chPath = Normalize-AssetPath $mRef.Groups[1].Value
            [void]$children.Add($chPath)
            $childrenDetailed.Add([PSCustomObject][ordered]@{
                path          = $chPath
                delay         = (Extract-KvFloatInputValue $chObj "m_flDelay")
                end_cap       = [bool]($chObj -match '(?im)\bm_bEndCap\s*=\s*true\b')
                disable_child = [bool]($chObj -match '(?im)\bm_bDisableChild\s*=\s*true\b')
            })
        }
    }
    foreach ($m in [regex]::Matches($Text, 'm_ChildRef\s*=\s*(?:resource(?:_name)?:\s*)?"([^"]+\.vpcf(?:_c)?)"')) {
        [void]$children.Add((Normalize-AssetPath $m.Groups[1].Value))
    }

    $rerl = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($m in [regex]::Matches($Text, 'resource(?:_name)?:\s*"([^"]+)"')) {
        [void]$rerl.Add((Normalize-AssetPath $m.Groups[1].Value))
    }
    foreach ($m in [regex]::Matches($Text, '(?i)(?<![a-z0-9_/])(?:particles|models|materials|soundevents|sounds)/[a-z0-9_/\-\.]+\.(?:vpcf|vmdl|vmat|vtex|vsndevts|vsnd|vsnap|vanmgrph)(?:_c)?')) {
        [void]$rerl.Add((Normalize-AssetPath $m.Value))
    }

    $hasContinuous = ($dataText -match 'C_OP_ContinuousEmitter')
    $hasPositiveDur = ($dataText -match 'm_flEmissionDuration\s*=\s*(?:[1-9]\d*(?:\.\d+)?|0\.\d*[1-9]\d*)') -or
                      ($dataText -match '(?is)m_flEmissionDuration\s*=\s*\{[^\}]{0,300}m_flLiteralValue\s*=\s*(?:[1-9]\d*(?:\.\d+)?|0\.\d*[1-9]\d*)')
    $infHint = ($hasContinuous -and -not $hasPositiveDur)

    $status = if ($cps.Count -gt 0 -or $children.Count -gt 0 -or $emittersList.Count -gt 0 -or $renderers.Count -gt 0) {
        "PARSED"
    } elseif ($rerl.Count -gt 0) {
        "PARSED_RERL_ONLY"
    } elseif ($split.recognized_header) {
        "PARTIAL_EMPTY"
    } else {
        "PARSE_FAILED"
    }

    return [ordered]@{
        control_points_used    = @($cps | Sort-Object)
        control_point_configs  = @($cpConfigs.ToArray())
        control_point_bindings = $cpBindingsOrdered
        emitters               = @($emittersList.ToArray())
        lifetimes              = $lifetimes
        children               = @($children | Sort-Object)
        children_detailed      = @($childrenDetailed.ToArray())
        renderers              = $renderers
        emits_deferred_light   = [bool]$emitsDeferredLight
        max_particles          = $maxParticles
        rerl_deps              = @($rerl | Sort-Object)
        infinite_emitter_hint  = $infHint
        extraction_status      = $status
        source                 = $SourceTag
    }
}

function Parse-SoundEventsText([string]$Text, [string]$SourceFile, [hashtable]$OutIndex) {
    $split = Split-ResourceInfoBlocks $Text
    # Strictly prefer DATA block when present so RED2/EditInfo KV3 metadata never pollutes soundevent names
    $parseText = if ($split.blocks.ContainsKey("DATA")) { $split.blocks["DATA"] } else { $Text }

    $lines = $parseText -split '\r?\n'
    $isKv3 = ($parseText -match '(?i)<!--\s*kv3\b')
    if (-not $isKv3) {
        # Auto-detect stripped KV3 root brace (first non-empty/non-comment line is bare "{")
        foreach ($rl in $lines) {
            $t = $rl.Trim()
            if ($t -eq "" -or $t.StartsWith("//") -or $t.StartsWith("<!--")) { continue }
            if ($t -eq "{") { $isKv3 = $true }
            break
        }
    }

    $depth = 0
    $eventName = $null
    $eventDepth = -1
    $eventType = $null
    $eventBase = $null
    $mixerGroup = $null
    $vsndCount = 0
    $loopProp = $false
    $vsndHitLoop = $false
    $pendingKey = $null
    $kv1Wrapped = $false
    $eventsAdded = 0

    foreach ($rawLine in $lines) {
        # Strip inline // comments outside quotes conservatively
        $line = ($rawLine -replace '(?<=^[^"]*)\/\/.*$', '').Trim()
        if ($line -eq "" -or $line.StartsWith("//") -or $line.StartsWith("<!--")) { continue }

        # KV3 inline: key = { or "key" = {
        if ($line -match '^"?([^"=\s]+)"?\s*=\s*\{\s*$') {
            $depth++
            $key = $Matches[1]
            $targetEventDepth = if ($isKv3) { 2 } else { 1 }
            if ($depth -eq $targetEventDepth -and -not $eventName) {
                $eventName = $key; $eventDepth = $depth
                $eventType = $null; $eventBase = $null; $mixerGroup = $null; $vsndCount = 0; $loopProp = $false; $vsndHitLoop = $false
            }
            $pendingKey = $null
            continue
        }
        # KV3 two-line header: key = (opening "{" on next line)
        if ($line -match '^"?([^"=\s]+)"?\s*=\s*$') {
            $pendingKey = $Matches[1]
            continue
        }
        # Opening brace line
        if ($line -eq "{") {
            $depth++
            if (-not $isKv3 -and $depth -eq 1 -and $pendingKey -and $pendingKey -match '^(?i)soundevents$') {
                $kv1Wrapped = $true
            } elseif (-not $eventName) {
                $targetEventDepth = if ($isKv3 -or $kv1Wrapped) { 2 } else { 1 }
                if ($depth -eq $targetEventDepth -and $pendingKey) {
                    $eventName = $pendingKey; $eventDepth = $depth
                    $eventType = $null; $eventBase = $null; $mixerGroup = $null; $vsndCount = 0; $loopProp = $false; $vsndHitLoop = $false
                }
            }
            $pendingKey = $null
            continue
        }
        if ($line -eq "}" -or $line -eq "},") {
            if ($eventName -and $depth -eq $eventDepth) {
                $isLoop = $loopProp -or $vsndHitLoop -or
                          ($eventName -match '(?i)(?:loop|_lp$|\.lp$)') -or
                          ($eventType -and $eventType -match '(?i)loop')
                $entryObj = [ordered]@{
                    file         = $SourceFile
                    type         = $eventType
                    is_loop_hint = [bool]$isLoop
                    vsnd_count   = $vsndCount
                    mixer_group  = $mixerGroup
                }
                if ($eventBase) { $entryObj["base"] = $eventBase }
                $OutIndex[$eventName] = $entryObj
                $eventsAdded++
                $eventName = $null; $eventDepth = -1
            }
            $depth--
            if ($depth -eq 0) { $kv1Wrapped = $false }
            $pendingKey = $null
            continue
        }
        if ($eventName) {
            if ($line -match '(?i)(?:^type\s*=\s*"([^"]+)"|^"type"\s+"([^"]+)")') {
                $eventType = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
            } elseif ($line -match '(?i)(?:^base\s*=\s*"([^"]+)"|^"base"\s+"([^"]+)")') {
                $eventBase = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
            } elseif ($line -match '(?i)(?:^mixgroup\s*=\s*"([^"]+)"|^"mixgroup"\s+"([^"]+)")') {
                $mixerGroup = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
            } elseif ($line -match '(?i)(?:loop|is_looping)\s*[= ]\s*"?(?:1|true)"?') {
                $loopProp = $true
            }
            if ($line -match '(?i)\.vsnd(?:_c)?\b') {
                $vsndCount += ([regex]::Matches($line, '(?i)\.vsnd(?:_c)?\b')).Count
                if ($line -match '(?i)(?:_lp\.vsnd|loop.*\.vsnd)') { $vsndHitLoop = $true }
            }
        } elseif ($line -match '^"([^"]+)"\s*$') {
            $pendingKey = $Matches[1]
        }
    }

    return [ordered]@{
        events_added      = $eventsAdded
        recognized_header = $split.recognized_header
    }
}

function Parse-VmatText([string]$Text, [string]$SourceTag) {
    $split = Split-ResourceInfoBlocks $Text
    $dataText = if ($split.blocks.ContainsKey("DATA")) { $split.blocks["DATA"] } else { $Text }

    $shader = $null
    $mShader = [regex]::Match($dataText, '(?im)(?:^\s*(?:m_shaderName|shader|g_shader)\s*=\s*"([^"]+)"|^\s*"shader"\s+"([^"]+)")')
    if ($mShader.Success) {
        $shader = if ($mShader.Groups[1].Success) { $mShader.Groups[1].Value } else { $mShader.Groups[2].Value }
    }

    $flagSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $texMap = @{}
    $scalarMap = @{}

    # KV3 resourceinfo parameter arrays (m_intParams, m_floatParams, m_vectorParams, m_textureParams)
    $intArr = Extract-KvArrayBlock $dataText "m_intParams"
    if ($intArr) {
        foreach ($obj in (Split-KvTopLevelObjects $intArr)) {
            $mN = [regex]::Match($obj, '(?i)\bm_name\s*=\s*"([^"]+)"')
            $mV = [regex]::Match($obj, '(?i)\bm_nValue\s*=\s*(-?\d+)')
            if ($mN.Success -and $mN.Groups[1].Value.StartsWith("F_") -and $mV.Success -and [int]$mV.Groups[1].Value -ne 0) {
                [void]$flagSet.Add($mN.Groups[1].Value)
            }
        }
    }
    $fltArr = Extract-KvArrayBlock $dataText "m_floatParams"
    if ($fltArr) {
        foreach ($obj in (Split-KvTopLevelObjects $fltArr)) {
            $mN = [regex]::Match($obj, '(?i)\bm_name\s*=\s*"([^"]+)"')
            $mV = [regex]::Match($obj, '(?i)\bm_flValue\s*=\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)')
            if ($mN.Success -and $mV.Success -and $mN.Groups[1].Value -match '^g_fl') {
                $scalarMap[$mN.Groups[1].Value] = [double]::Parse($mV.Groups[1].Value, $inv)
            }
        }
    }
    $vecArr = Extract-KvArrayBlock $dataText "m_vectorParams"
    if ($vecArr) {
        foreach ($obj in (Split-KvTopLevelObjects $vecArr)) {
            $mN = [regex]::Match($obj, '(?i)\bm_name\s*=\s*"([^"]+)"')
            if ($mN.Success -and $mN.Groups[1].Value -match '^g_v') {
                $vArr = Extract-KvFloatArray $obj "m_value"
                if ($null -ne $vArr) { $scalarMap[$mN.Groups[1].Value] = $vArr }
            }
        }
    }
    $texArr = Extract-KvArrayBlock $dataText "m_textureParams"
    if ($texArr) {
        foreach ($obj in (Split-KvTopLevelObjects $texArr)) {
            $mN = [regex]::Match($obj, '(?i)\bm_name\s*=\s*"([^"]+)"')
            $mV = [regex]::Match($obj, 'm_pValue\s*=\s*(?:resource(?:_name)?:\s*)?"([^"]+)"')
            if ($mN.Success -and $mV.Success) {
                $texMap[$mN.Groups[1].Value] = Normalize-AssetPath $mV.Groups[1].Value
            }
        }
    }

    # Decompiled VMAT key/value lines (both KV3 `Key = val` and KV1 `"Key" "val"`)
    foreach ($m in [regex]::Matches($dataText, '(?im)(?:^\s*(F_[A-Z0-9_]+)\s*=\s*(-?\d+)|^\s*"(F_[A-Z0-9_]+)"\s+"(-?\d+)")')) {
        $fName = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[3].Value }
        $fVal = if ($m.Groups[2].Success) { [int]$m.Groups[2].Value } else { [int]$m.Groups[4].Value }
        if ($fVal -ne 0) { [void]$flagSet.Add($fName) }
    }
    foreach ($m in [regex]::Matches($dataText, '(?im)(?:^\s*((?:Texture|g_t)[A-Za-z0-9_]+)\s*=\s*(?:resource(?:_name)?:\s*)?"([^"]+)"|^\s*"((?:Texture|g_t)[A-Za-z0-9_]+)"\s+"([^"]+)")')) {
        $tKey = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[3].Value }
        $tVal = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[4].Value }
        if (-not $texMap.ContainsKey($tKey)) {
            $texMap[$tKey] = Normalize-AssetPath $tVal
        }
    }
    foreach ($m in [regex]::Matches($dataText, '(?im)(?:^\s*(g_fl[A-Za-z0-9_]+)\s*=\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)|^\s*"(g_fl[A-Za-z0-9_]+)"\s+"([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")')) {
        $sKey = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[3].Value }
        $sVal = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[4].Value }
        if (-not $scalarMap.ContainsKey($sKey)) {
            $scalarMap[$sKey] = [double]::Parse($sVal, $inv)
        }
    }
    foreach ($m in [regex]::Matches($dataText, '(?im)(?:^\s*(g_v[A-Za-z0-9_]+)\s*=\s*\[\s*([^\[\]\r\n]+?)\s*\]|^\s*"(g_v[A-Za-z0-9_]+)"\s+"\[?\s*([^\]"\r\n]+?)\s*\]?")')) {
        $vKey = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[3].Value }
        $vBody = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[4].Value }
        if (-not $scalarMap.ContainsKey($vKey)) {
            $nums = @([regex]::Matches($vBody, '[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?') | ForEach-Object { [double]::Parse($_.Value, $inv) })
            if ($nums.Count -gt 0) { $scalarMap[$vKey] = $nums }
        }
    }

    $texOrdered = [ordered]@{}
    foreach ($tk in ($texMap.Keys | Sort-Object)) { $texOrdered[$tk] = $texMap[$tk] }

    $scalarOrdered = [ordered]@{}
    $scalarCount = 0
    foreach ($sk in ($scalarMap.Keys | Sort-Object)) {
        if ($scalarCount -ge 32) { break }
        $scalarOrdered[$sk] = $scalarMap[$sk]
        $scalarCount++
    }

    $tintHint = $null
    foreach ($tintKey in @("g_vColorTint", "g_vTintColor", "m_vTintColor")) {
        if ($scalarMap.ContainsKey($tintKey)) { $tintHint = $scalarMap[$tintKey]; break }
    }
    if ($null -eq $tintHint) {
        $tintHint = Extract-KvFloatArray $dataText "m_vTintColor"
    }

    $rerlHasTex = ($Text -match '(?i)\.(?:vtex|tga|png|psd)(?:_c)?\b')
    $hasData = ($null -ne $shader -or $flagSet.Count -gt 0 -or $texOrdered.Count -gt 0 -or $scalarOrdered.Count -gt 0)
    $status = if ($hasData) {
        "PARSED"
    } elseif ($rerlHasTex) {
        "PARSED_RERL_ONLY"
    } elseif ($split.recognized_header) {
        "PARTIAL_EMPTY"
    } else {
        "PARSE_FAILED"
    }

    return [ordered]@{
        shader            = $shader
        flags             = @($flagSet | Sort-Object)
        texture_slots     = $texOrdered
        scalar_params     = $scalarOrdered
        tint_hint         = $tintHint
        extraction_status = $status
        source            = $SourceTag
    }
}

function Parse-PanoramaXmlText([string]$Text, [string]$SourceTag) {
    $split = Split-ResourceInfoBlocks $Text
    $bodyText = if ($split.blocks.ContainsKey("DATA")) { $split.blocks["DATA"] } else { $Text }

    $rootTag = $null
    $panelIds = New-Object System.Collections.Generic.List[object]
    $includeSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    $xmlStart = $bodyText.IndexOf("<root", [System.StringComparison]::OrdinalIgnoreCase)
    if ($xmlStart -lt 0) {
        $mOpen = [regex]::Match($bodyText, '<(?!\?|!--)[A-Za-z][A-Za-z0-9_:\-]*\b')
        if ($mOpen.Success) { $xmlStart = $mOpen.Index }
    }
    $xmlCandidate = if ($xmlStart -ge 0) {
        $xmlEnd = $bodyText.LastIndexOf('>')
        if ($xmlEnd -gt $xmlStart) { $bodyText.Substring($xmlStart, $xmlEnd - $xmlStart + 1) } else { "" }
    } else { "" }

    $domParsed = $false
    if (-not [string]::IsNullOrWhiteSpace($xmlCandidate)) {
        try {
            $settings = New-Object System.Xml.XmlReaderSettings
            $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
            $settings.XmlResolver = $null
            $settings.IgnoreComments = $true
            $sr = New-Object System.IO.StringReader($xmlCandidate)
            $xr = [System.Xml.XmlReader]::Create($sr, $settings)
            $doc = New-Object System.Xml.XmlDocument
            $doc.XmlResolver = $null
            try {
                $doc.Load($xr)
            } finally {
                $xr.Dispose()
                $sr.Dispose()
            }
            if ($null -ne $doc.DocumentElement) {
                $domParsed = $true
                $rootTag = $doc.DocumentElement.LocalName
                $stack = New-Object System.Collections.Generic.Stack[object]
                $stack.Push(@{ node = $doc.DocumentElement; ancestor_id = $null })
                while ($stack.Count -gt 0) {
                    $frame = $stack.Pop()
                    $node = $frame.node
                    $ancId = $frame.ancestor_id
                    if ($node.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
                    if ($node.LocalName -ieq "include") {
                        $src = $node.GetAttribute("src")
                        if (-not [string]::IsNullOrWhiteSpace($src) -and $includeSet.Count -lt 50) {
                            [void]$includeSet.Add($src.Trim().Replace('\', '/'))
                        }
                    }
                    $myId = $node.GetAttribute("id")
                    $hasId = (-not [string]::IsNullOrWhiteSpace($myId))
                    if ($hasId -and $panelIds.Count -lt 200) {
                        $clsAttr = $node.GetAttribute("class")
                        $clsArr = if (-not [string]::IsNullOrWhiteSpace($clsAttr)) {
                            @($clsAttr -split '\s+' | Where-Object { $_ -ne "" })
                        } else { @() }
                        $panelIds.Add([PSCustomObject][ordered]@{
                            id        = $myId.Trim()
                            tag       = $node.LocalName
                            classes   = $clsArr
                            parent_id = $ancId
                        })
                    }
                    $nextAnc = if ($hasId) { $myId.Trim() } else { $ancId }
                    $children = $node.ChildNodes
                    for ($i = $children.Count - 1; $i -ge 0; $i--) {
                        $ch = $children[$i]
                        if ($ch.NodeType -eq [System.Xml.XmlNodeType]::Element) {
                            $stack.Push(@{ node = $ch; ancestor_id = $nextAnc })
                        }
                    }
                }
            }
        } catch {
            $domParsed = $false
        }
    }

    if (-not $domParsed) {
        $mRoot = [regex]::Match($bodyText, '<(?!\?|!--)([A-Za-z][A-Za-z0-9_:\-]*)\b')
        if ($mRoot.Success) { $rootTag = $mRoot.Groups[1].Value }
        foreach ($mi in [regex]::Matches($bodyText, '(?i)<include\b[^>]*\bsrc\s*=\s*"([^"]+)"')) {
            if ($includeSet.Count -ge 50) { break }
            [void]$includeSet.Add($mi.Groups[1].Value.Trim().Replace('\', '/'))
        }
        foreach ($mp in [regex]::Matches($bodyText, '(?i)<([A-Za-z][A-Za-z0-9_:\-]*)\b([^>]*)>')) {
            if ($panelIds.Count -ge 200) { break }
            $attrs = $mp.Groups[2].Value
            $mId = [regex]::Match($attrs, '(?i)\bid\s*=\s*"([^"]+)"')
            if (-not $mId.Success) { continue }
            $mCls = [regex]::Match($attrs, '(?i)\bclass\s*=\s*"([^"]+)"')
            $clsArr = if ($mCls.Success -and -not [string]::IsNullOrWhiteSpace($mCls.Groups[1].Value)) {
                @($mCls.Groups[1].Value -split '\s+' | Where-Object { $_ -ne "" })
            } else { @() }
            $panelIds.Add([PSCustomObject][ordered]@{
                id        = $mId.Groups[1].Value.Trim()
                tag       = $mp.Groups[1].Value
                classes   = $clsArr
                parent_id = $null
            })
        }
    }

    $hasData = ($null -ne $rootTag -and ($panelIds.Count -gt 0 -or $includeSet.Count -gt 0 -or $domParsed))
    $status = if ($hasData) { "PARSED" } elseif ($split.recognized_header) { "PARTIAL_EMPTY" } else { "PARSE_FAILED" }

    return [ordered]@{
        root_tag          = $rootTag
        panel_ids         = @($panelIds.ToArray())
        includes          = @($includeSet | Sort-Object)
        extraction_status = $status
        source            = $SourceTag
    }
}

# ==============================================================================
# 1. Load & validate filter_manifest.json + steam.inf + tools
# ==============================================================================
if (-not (Test-Path -LiteralPath $FilterManifest -PathType Leaf)) {
    throw "Filter manifest not found: $FilterManifest"
}
$filterSha256 = (Get-FileHash -LiteralPath $FilterManifest -Algorithm SHA256).Hash.ToUpperInvariant()
$filterObj = Get-Content -LiteralPath $FilterManifest -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $filterObj.heroes -or -not $filterObj.shortlist) {
    throw "Invalid filter_manifest.json: missing 'heroes' or 'shortlist'."
}

$steamInfPath = Join-Path $DotaRoot "game\dota\steam.inf"
$steamInfo = Read-SteamInf $steamInfPath
$pakDirPath = Join-Path $DotaRoot "game\dota\pak01_dir.vpk"
$currentPakSha256 = if (Test-Path -LiteralPath $pakDirPath -PathType Leaf) {
    (Get-FileHash -LiteralPath $pakDirPath -Algorithm SHA256).Hash.ToUpperInvariant()
} else { $null }
$tools = Find-Tools -Root $DotaRoot -ExplicitS2V $S2VCli
$FilterDependentCategories = @("items_subset", "portraits_base", "vmdl_meta", "vpcf_raw_meta", "soundevents_index", "arena_vmat_meta", "panorama_hud_meta")

function Get-CategoryProvenance($MetaObj, [string]$CatName) {
    $cap = $null
    if ($null -ne $MetaObj -and (Test-HasProperty $MetaObj "extraction_capabilities") -and (Test-HasProperty $MetaObj.extraction_capabilities $CatName)) {
        $cap = $MetaObj.extraction_capabilities.$CatName
    }
    if ($null -ne $cap -and (Test-HasProperty $cap "provenance") -and $null -ne $cap.provenance) {
        return $cap.provenance
    }
    if ($null -ne $MetaObj) {
        return [ordered]@{
            patch_version          = if (Test-HasProperty $MetaObj "patch_version") { [string]$MetaObj.patch_version } else { $null }
            client_version         = if (Test-HasProperty $MetaObj "client_version") { [string]$MetaObj.client_version } else { $null }
            server_version         = if (Test-HasProperty $MetaObj "server_version") { [string]$MetaObj.server_version } else { $null }
            pak01_dir_sha256       = if (Test-HasProperty $MetaObj "pak01_dir_sha256") { [string]$MetaObj.pak01_dir_sha256 } else { $null }
            filter_manifest_sha256 = if (Test-HasProperty $MetaObj "filter_manifest_sha256") { [string]$MetaObj.filter_manifest_sha256 } else { $null }
        }
    }
    return $null
}

function Stamp-CategoryProvenance([System.Collections.IDictionary]$CapObj, [string]$CatName) {
    $prov = [ordered]@{
        patch_version    = $steamInfo.patch_version
        client_version   = $steamInfo.client_version
        server_version   = $steamInfo.server_version
        pak01_dir_sha256 = $currentPakSha256
    }
    if ($FilterDependentCategories -contains $CatName) {
        $prov["filter_manifest_sha256"] = $filterSha256
    }
    $CapObj["provenance"] = $prov
    return $CapObj
}

function Preserve-CategoryCapability($PriorMetaObj, [string]$CatName, [string]$FallbackNote) {
    $prov = Get-CategoryProvenance $PriorMetaObj $CatName
    $prevCap = $null
    if ($null -ne $PriorMetaObj -and (Test-HasProperty $PriorMetaObj "extraction_capabilities") -and (Test-HasProperty $PriorMetaObj.extraction_capabilities $CatName)) {
        $prevCap = $PriorMetaObj.extraction_capabilities.$CatName
    }
    $out = [ordered]@{
        status = if ($null -ne $prevCap -and (Test-HasProperty $prevCap "status")) { [string]$prevCap.status } else { "UNKNOWN_PROVENANCE" }
        method = if ($null -ne $prevCap -and (Test-HasProperty $prevCap "method")) { [string]$prevCap.method } else { "preserved" }
        notes  = if ($null -ne $prevCap -and (Test-HasProperty $prevCap "notes")) { [string]$prevCap.notes } else { $FallbackNote }
    }
    if ($null -ne $prov) {
        $provCopy = [ordered]@{
            patch_version    = if (Test-HasProperty $prov "patch_version") { [string]$prov.patch_version } else { "UNKNOWN" }
            client_version   = if (Test-HasProperty $prov "client_version") { [string]$prov.client_version } else { "UNKNOWN" }
            server_version   = if (Test-HasProperty $prov "server_version") { [string]$prov.server_version } else { "UNKNOWN" }
            pak01_dir_sha256 = if (Test-HasProperty $prov "pak01_dir_sha256") { [string]$prov.pak01_dir_sha256 } else { "UNKNOWN" }
        }
        if ($FilterDependentCategories -contains $CatName) {
            $provCopy["filter_manifest_sha256"] = if (Test-HasProperty $prov "filter_manifest_sha256") { [string]$prov.filter_manifest_sha256 } else { "UNKNOWN" }
        }
        $out["provenance"] = $provCopy
    } else {
        $unkProv = [ordered]@{
            patch_version    = "UNKNOWN"
            client_version   = "UNKNOWN"
            server_version   = "UNKNOWN"
            pak01_dir_sha256 = "UNKNOWN"
        }
        if ($FilterDependentCategories -contains $CatName) { $unkProv["filter_manifest_sha256"] = "UNKNOWN" }
        $out["provenance"] = $unkProv
    }
    return $out
}

# ==============================================================================
# 2. Freshness check mode (-CheckFreshnessOnly)
# ==============================================================================
if ($CheckFreshnessOnly) {
    if ($null -eq $steamInfo) {
        Write-Output "ERROR: steam.inf not found at $steamInfPath"
        exit 1
    }
    $metaPath = Join-Path $OutDir "export_meta.json"
    if (-not (Test-Path -LiteralPath $metaPath -PathType Leaf)) {
        Write-Output "STALE: export_meta.json not found at $metaPath"
        exit 2
    }
    $meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $reasons = New-Object System.Collections.Generic.List[string]
    if ([string]$meta.patch_version -ne [string]$steamInfo.patch_version) {
        $reasons.Add("patch_version ($($meta.patch_version) != $($steamInfo.patch_version))")
    }
    if ([string]$meta.client_version -ne [string]$steamInfo.client_version) {
        $reasons.Add("client_version ($($meta.client_version) != $($steamInfo.client_version))")
    }
    if ([string]$meta.server_version -ne [string]$steamInfo.server_version) {
        $reasons.Add("server_version ($($meta.server_version) != $($steamInfo.server_version))")
    }
    if ($null -ne $currentPakSha256 -and (Test-HasProperty $meta "pak01_dir_sha256") -and [string]$meta.pak01_dir_sha256 -ne [string]$currentPakSha256) {
        $reasons.Add("pak01_dir_sha256 changed ($($meta.pak01_dir_sha256) != $currentPakSha256)")
    }
    if ([string]$meta.filter_manifest_sha256 -ne [string]$filterSha256) {
        $reasons.Add("filter_manifest_sha256 changed ($($meta.filter_manifest_sha256) != $filterSha256)")
    }
    foreach ($cat in $AllCategories) {
        $prov = Get-CategoryProvenance $meta $cat
        if ($null -eq $prov) { continue }
        $pPatch = if (Test-HasProperty $prov "patch_version") { [string]$prov.patch_version } else { "" }
        $pClient = if (Test-HasProperty $prov "client_version") { [string]$prov.client_version } else { "" }
        $pServer = if (Test-HasProperty $prov "server_version") { [string]$prov.server_version } else { "" }
        $pPak = if (Test-HasProperty $prov "pak01_dir_sha256") { [string]$prov.pak01_dir_sha256 } else { "" }
        if ($pPatch -ne [string]$steamInfo.patch_version -or $pClient -ne [string]$steamInfo.client_version -or $pServer -ne [string]$steamInfo.server_version) {
            $reasons.Add("category '$cat' stale game version ($pPatch/$pClient/$pServer != $($steamInfo.patch_version)/$($steamInfo.client_version)/$($steamInfo.server_version))")
        } elseif ($null -ne $currentPakSha256 -and $pPak -and $pPak -ne [string]$currentPakSha256) {
            $reasons.Add("category '$cat' stale pak01_dir_sha256")
        } elseif ($FilterDependentCategories -contains $cat) {
            $pFilt = if (Test-HasProperty $prov "filter_manifest_sha256") { [string]$prov.filter_manifest_sha256 } else { "" }
            if ($pFilt -ne [string]$filterSha256) {
                $reasons.Add("category '$cat' stale filter_manifest_sha256 ($pFilt != $filterSha256)")
            }
        }
    }
    if ($reasons.Count -gt 0) {
        Write-Output ("STALE: " + ($reasons -join "; "))
        exit 2
    }
    Write-Output "FRESH: patch=$($steamInfo.patch_version) client=$($steamInfo.client_version) server=$($steamInfo.server_version) filter_sha256=$filterSha256"
    exit 0
}

# ==============================================================================
# 3. Validate mode (-WhatIf) — zero writes!
# ==============================================================================
$CategoryFileMap = [ordered]@{
    vpk_paths         = "vpk_paths.txt"
    items_subset      = "items_subset.json"
    portraits_base    = "portraits_base.json"
    vmdl_meta         = "vmdl_meta.json"
    vpcf_raw_meta     = "vpcf_raw_meta.json"
    soundevents_index = "soundevents_index.json"
    arena_vmat_meta   = "arena_vmat_meta.json"
    panorama_hud_meta = "panorama_hud_meta.json"
}

function Resolve-SelectedCategories([string[]]$RawCategories, [switch]$ResumeFlag, [string]$TargetOutDir) {
    $selected = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $explicitAll = $false
    $tokens = New-Object System.Collections.Generic.List[string]
    foreach ($c in @($RawCategories)) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        foreach ($part in ($c -split ',')) {
            $t = $part.Trim().ToLowerInvariant()
            if ($t -ne "") { $tokens.Add($t) }
        }
    }
    if ($tokens.Count -eq 0) { $tokens.Add("all") }

    foreach ($t in $tokens) {
        if ($t -eq "all") {
            $explicitAll = $true
        } elseif ($AllCategories -contains $t) {
            [void]$selected.Add($t)
        } else {
            throw "Invalid category '$t' in -Categories. Allowed: all, $($AllCategories -join ', ')."
        }
    }

    if ($explicitAll) {
        foreach ($ac in $AllCategories) { [void]$selected.Add($ac) }
    }

    $priorMeta = $null
    $priorMetaCorrupt = $false
    $priorMetaPath = Join-Path $TargetOutDir "export_meta.json"
    if (Test-Path -LiteralPath $priorMetaPath -PathType Leaf) {
        try {
            $priorMeta = Get-Content -LiteralPath $priorMetaPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -eq $priorMeta) { $priorMetaCorrupt = $true }
        } catch {
            $priorMeta = $null
            $priorMetaCorrupt = $true
        }
    }

    $isPartialExplicit = (-not $ResumeFlag -and -not $explicitAll -and $selected.Count -lt $AllCategories.Count)
    if ($isPartialExplicit -and ($null -eq $priorMeta -or $priorMetaCorrupt)) {
        $why = if ($priorMetaCorrupt) { "existing export_meta.json is unreadable/corrupt" } else { "export_meta.json is missing in '$TargetOutDir'" }
        throw "Refusing partial -Categories run because $why — provenance of preserved files cannot be verified. Run with -Categories all or -ResumeMissingOnly."
    }

    $invalidationNotes = New-Object System.Collections.Generic.List[string]
    if ($ResumeFlag -and ($null -eq $priorMeta -or $priorMetaCorrupt)) {
        $invalidationNotes.Add("Prior export_meta.json missing or unreadable; -ResumeMissingOnly forcing full export of all categories.")
    }
    $gameBuildChanged = $false
    if ($null -ne $priorMeta -and $null -ne $steamInfo) {
        $prevPatch = if (Test-HasProperty $priorMeta "patch_version") { [string]$priorMeta.patch_version } else { "" }
        $prevClient = if (Test-HasProperty $priorMeta "client_version") { [string]$priorMeta.client_version } else { "" }
        $prevServer = if (Test-HasProperty $priorMeta "server_version") { [string]$priorMeta.server_version } else { "" }
        $prevPak = if (Test-HasProperty $priorMeta "pak01_dir_sha256") { [string]$priorMeta.pak01_dir_sha256 } else { "" }
        if ($prevPatch -ne [string]$steamInfo.patch_version -or $prevClient -ne [string]$steamInfo.client_version -or $prevServer -ne [string]$steamInfo.server_version) {
            $gameBuildChanged = $true
            $invalidationNotes.Add("Game build changed ($prevPatch/$prevClient/$prevServer -> $($steamInfo.patch_version)/$($steamInfo.client_version)/$($steamInfo.server_version))")
        } elseif ($null -ne $currentPakSha256 -and $prevPak -and $prevPak -ne [string]$currentPakSha256) {
            $gameBuildChanged = $true
            $invalidationNotes.Add("pak01_dir_sha256 changed ($prevPak -> $currentPakSha256)")
        }
    }

    if ($gameBuildChanged) {
        if ($ResumeFlag) {
            # Never mix categories across different Dota 2 patches/VPK builds: force all categories to re-run
            foreach ($ac in $AllCategories) { [void]$selected.Add($ac) }
            $invalidationNotes.Add("-ResumeMissingOnly invalidated all categories to prevent cross-patch mixing.")
            return [ordered]@{
                run_set            = $selected
                prior_meta         = $priorMeta
                invalidation_notes = @($invalidationNotes.ToArray())
            }
        } elseif (-not $explicitAll -and $selected.Count -lt $AllCategories.Count) {
            throw ("Refusing partial -Categories run across different Dota 2 build/VPK (" + ($invalidationNotes -join "; ") + "). Re-run with -Categories all or -ResumeMissingOnly to prevent mixed-patch catalog data.")
        }
    }

    if ($ResumeFlag) {
        $toRun = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($cat in $AllCategories) {
            if (-not $selected.Contains($cat)) { continue }
            $catFile = Join-Path $TargetOutDir $CategoryFileMap[$cat]
            $fileOk = (Test-Path -LiteralPath $catFile -PathType Leaf) -and ((Get-Item -LiteralPath $catFile).Length -gt 0)
            $prevFull = $false
            $provFresh = $true
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities $cat)) {
                $prevCap = $priorMeta.extraction_capabilities.$cat
                if ((Test-HasProperty $prevCap "status") -and [string]$prevCap.status -eq "FULL") {
                    $prevFull = $true
                }
            }
            if ($prevFull -and $null -ne $steamInfo) {
                $prov = Get-CategoryProvenance $priorMeta $cat
                if ($null -ne $prov) {
                    $pPatch = if (Test-HasProperty $prov "patch_version") { [string]$prov.patch_version } else { "" }
                    $pClient = if (Test-HasProperty $prov "client_version") { [string]$prov.client_version } else { "" }
                    $pServer = if (Test-HasProperty $prov "server_version") { [string]$prov.server_version } else { "" }
                    $pPak = if (Test-HasProperty $prov "pak01_dir_sha256") { [string]$prov.pak01_dir_sha256 } else { "" }
                    if ($pPatch -ne [string]$steamInfo.patch_version -or $pClient -ne [string]$steamInfo.client_version -or $pServer -ne [string]$steamInfo.server_version -or ($null -ne $currentPakSha256 -and $pPak -and $pPak -ne [string]$currentPakSha256)) {
                        $provFresh = $false
                    } elseif ($FilterDependentCategories -contains $cat) {
                        $pFilt = if (Test-HasProperty $prov "filter_manifest_sha256") { [string]$prov.filter_manifest_sha256 } else { "" }
                        if ($pFilt -ne [string]$filterSha256) {
                            $provFresh = $false
                        }
                    }
                } else {
                    $provFresh = $false
                }
            }
            if (-not ($fileOk -and $prevFull -and $provFresh)) {
                [void]$toRun.Add($cat)
            }
        }
        $selected = $toRun
    }

    return [ordered]@{
        run_set            = $selected
        prior_meta         = $priorMeta
        invalidation_notes = @($invalidationNotes.ToArray())
    }
}

$catPlan = Resolve-SelectedCategories -RawCategories $Categories -ResumeFlag:$ResumeMissingOnly -TargetOutDir $OutDir
$runSet = $catPlan.run_set
$priorMeta = $catPlan.prior_meta
$invalidationNotes = @($catPlan.invalidation_notes)
$categoriesRun = @($AllCategories | Where-Object { $runSet.Contains($_) })
$categoriesPreserved = @($AllCategories | Where-Object { -not $runSet.Contains($_) })

if ($WhatIf) {
    Write-Output "=== export_dota2_catalog.ps1 -WhatIf ==="
    Write-Output "DotaRoot:           $DotaRoot (exists=$(Test-Path -LiteralPath $DotaRoot))"
    Write-Output "GameDir:            $($tools.game_dir)"
    Write-Output "gameinfo.gi:        $($tools.gameinfo_path) (exists=$($tools.gameinfo_exists))"
    Write-Output "WorkingDirectory:   $($tools.working_dir)"
    Write-Output "steam.inf:          $steamInfPath (exists=$($null -ne $steamInfo))"
    if ($null -ne $steamInfo) {
        Write-Output "  patch=$($steamInfo.patch_version) client=$($steamInfo.client_version) server=$($steamInfo.server_version) app_id=$($steamInfo.app_id)"
    }
    Write-Output "pak01_dir.vpk:      $pakDirPath (exists=$(Test-Path -LiteralPath $pakDirPath))"
    Write-Output "FilterManifest:     $FilterManifest (sha256=$filterSha256)"
    $defHeroCount = if (Test-HasProperty $filterObj "deferred_heroes") { @($filterObj.deferred_heroes).Count } else { 0 }
    $bossUnitCount = if (Test-HasProperty $filterObj "boss_units") { @($filterObj.boss_units).Count } else { 0 }
    $vmdlShortCount = if (Test-HasProperty $filterObj.shortlist "vmdl") { @($filterObj.shortlist.vmdl).Count } else { 0 }
    $vpcfShortCount = if (Test-HasProperty $filterObj.shortlist "vpcf") { @($filterObj.shortlist.vpcf).Count } else { 0 }
    $sndShortCount = if (Test-HasProperty $filterObj.shortlist "vsndevts") { @($filterObj.shortlist.vsndevts).Count } else { 0 }
    $vmatShortCount = if (Test-HasProperty $filterObj.shortlist "vmat") { @($filterObj.shortlist.vmat).Count } else { 0 }
    $panoFilterCount = if (Test-HasProperty $filterObj "panorama_hud_filters") { @($filterObj.panorama_hud_filters).Count } else { 0 }
    Write-Output "  heroes=$(@($filterObj.heroes).Count) deferred=$defHeroCount boss_units=$bossUnitCount"
    Write-Output "  shortlist: vmdl=$vmdlShortCount vpcf=$vpcfShortCount vsndevts=$sndShortCount vmat=$vmatShortCount panorama_hud_filters=$panoFilterCount"
    Write-Output "OutDir:             $OutDir"
    Write-Output "CategoriesToRun:    $(if ($categoriesRun.Count -gt 0) { $categoriesRun -join ', ' } else { '(none - all already FULL)' })"
    Write-Output "CategoriesPreserved:$(if ($categoriesPreserved.Count -gt 0) { ' ' + ($categoriesPreserved -join ', ') } else { ' (none)' })"
    Write-Output "Source2Viewer-CLI:  $(if ($tools.s2v_cli) { $tools.s2v_cli } else { '(not found)' })"
    Write-Output "resourceinfo.exe:   $(if ($tools.resourceinfo) { $tools.resourceinfo } else { '(not found)' })"
    Write-Output "Loose items_game:   $(Test-Path -LiteralPath (Join-Path $DotaRoot 'game\dota\scripts\items\items_game.txt'))"
    Write-Output "Loose portraits:    $(Test-Path -LiteralPath (Join-Path $DotaRoot 'game\dota\scripts\npc\portraits.txt'))"
    Write-Output "Mode: WhatIf complete (no files written)."
    exit 0
}

# ==============================================================================
# 4. Full or Category-Selective Export (strictly 9 lightweight metadata files)
# ==============================================================================
if ($null -eq $steamInfo) {
    throw "steam.inf not found at '$steamInfPath'. Pass a valid -DotaRoot."
}

if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

$warnings = New-Object System.Collections.Generic.List[string]
$stderrSamples = New-Object System.Collections.Generic.List[object]
$errorBreakdown = [ordered]@{
    missing_tool       = 0
    missing_in_vpk     = 0
    game_context_error = 0
    tool_error         = 0
    parse_failed       = 0
    partial_empty      = 0
    parsed_rerl_only   = 0
}
$missingInVpk = [ordered]@{
    vmdl     = New-Object System.Collections.Generic.List[string]
    vpcf     = New-Object System.Collections.Generic.List[string]
    vsndevts = New-Object System.Collections.Generic.List[string]
    vmat     = New-Object System.Collections.Generic.List[string]
}

function Record-StderrSample([string]$Asset, [string]$Source, $ExitCode, [string]$Snippet) {
    if ($stderrSamples.Count -ge 10) { return }
    if ([string]::IsNullOrWhiteSpace($Snippet) -and $null -eq $ExitCode) { return }
    $stderrSamples.Add([PSCustomObject][ordered]@{
        asset          = $Asset
        source         = $Source
        exit_code      = $ExitCode
        stderr_snippet = (Truncate-Snippet $Snippet 300)
    })
}

$stageDir = Join-Path ([System.IO.Path]::GetTempPath()) ("wc_catalog_stage_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null

$caps = [ordered]@{}
$pakSha256 = $null
$vpkPathsList = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$vpkEntryMap = @{}
$vpkVersion = 0
$vpkTreeSize = [uint32]0
$vpkReaderUsed = "none"
$script:preflightGameContextError = $null

$shortVmdls = if ((Test-HasProperty $filterObj.shortlist "vmdl") -and $null -ne $filterObj.shortlist.vmdl) {
    @($filterObj.shortlist.vmdl | Where-Object { $_ } | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
} else { @() }
$shortVpcfs = if ((Test-HasProperty $filterObj.shortlist "vpcf") -and $null -ne $filterObj.shortlist.vpcf) {
    @($filterObj.shortlist.vpcf | Where-Object { $_ } | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
} else { @() }
$shortSnd = if ((Test-HasProperty $filterObj.shortlist "vsndevts") -and $null -ne $filterObj.shortlist.vsndevts) {
    @($filterObj.shortlist.vsndevts | Where-Object { $_ } | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
} else { @() }
$shortVmat = if ((Test-HasProperty $filterObj.shortlist "vmat") -and $null -ne $filterObj.shortlist.vmat) {
    @($filterObj.shortlist.vmat | Where-Object { $_ } | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
} else { @() }
$panoFilters = if ((Test-HasProperty $filterObj "panorama_hud_filters") -and $null -ne $filterObj.panorama_hud_filters) {
    @($filterObj.panorama_hud_filters | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object { ([string]$_).Trim().ToLowerInvariant() } | Sort-Object -Unique)
} else { @() }
$panoramaHudMatched = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

$needVpkIndex = $runSet.Contains("vpk_paths") -or $runSet.Contains("items_subset") -or $runSet.Contains("portraits_base") -or $runSet.Contains("vmdl_meta") -or $runSet.Contains("vpcf_raw_meta") -or $runSet.Contains("soundevents_index") -or $runSet.Contains("arena_vmat_meta") -or $runSet.Contains("panorama_hud_meta")

try {
    # --- 4a. Read pak01_dir.vpk index (in memory; only write vpk_paths.txt if selected) ---
    if ($needVpkIndex -and (Test-Path -LiteralPath $pakDirPath -PathType Leaf)) {
        $pakSha256 = $currentPakSha256
        Ensure-VpkReaderType
        $wantedExt = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($e in @("vmdl", "vmdl_c", "vpcf", "vpcf_c", "vsndevts", "vsndevts_c")) { [void]$wantedExt.Add($e) }
        $wantPanoScan = ($runSet.Contains("panorama_hud_meta") -and @($panoFilters).Count -gt 0)
        if ($wantPanoScan) {
            [void]$wantedExt.Add("vxml")
            [void]$wantedExt.Add("vxml_c")
        }
        $wantedExact = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        [void]$wantedExact.Add("scripts/items/items_game.txt")
        [void]$wantedExact.Add("scripts/npc/portraits.txt")
        if ($runSet.Contains("arena_vmat_meta") -and @($shortVmat).Count -gt 0) {
            foreach ($vm in $shortVmat) {
                [void]$wantedExact.Add($vm)
                [void]$wantedExact.Add($vm + "_c")
            }
        }

        $entries = [WinterCoop.VpkV2Reader]::ReadDirectory($pakDirPath, $wantedExt, $wantedExact, [ref]$vpkTreeSize, [ref]$vpkVersion)
        $vpkReaderUsed = "native_ps_vpk_v${vpkVersion}"
        foreach ($ent in $entries) {
            $norm = Normalize-AssetPath $ent.FullPath
            $extL = $ent.Extension
            $isCompiled = $extL.EndsWith("_c", [System.StringComparison]::OrdinalIgnoreCase)
            if ($extL -in @("vxml", "vxml_c")) {
                if (-not $wantPanoScan -or -not $norm.StartsWith("panorama/layout/hud/")) { continue }
                $matchedHud = $false
                foreach ($flt in $panoFilters) {
                    if ($norm.Contains($flt)) { $matchedHud = $true; break }
                }
                if (-not $matchedHud) { continue }
                [void]$panoramaHudMatched.Add($norm)
                if (-not $vpkEntryMap.ContainsKey($norm) -or $isCompiled) {
                    $vpkEntryMap[$norm] = $ent
                }
                continue
            }
            # Prefer compiled *_c entry when both compiled and uncompiled entries normalize to the same key
            if (-not $vpkEntryMap.ContainsKey($norm) -or $isCompiled) {
                $vpkEntryMap[$norm] = $ent
            }
            if ($extL -in @("vmdl", "vmdl_c", "vpcf", "vpcf_c", "vsndevts", "vsndevts_c")) {
                [void]$vpkPathsList.Add($norm)
            }
        }
    } elseif ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "pak01_dir_sha256")) {
        $pakSha256 = [string]$priorMeta.pak01_dir_sha256
    }

    $vpkPathsTotal = 0
    $vpkVmdlCount = 0
    $vpkVpcfCount = 0
    $vpkVsndCount = 0
    if ($runSet.Contains("vpk_paths")) {
        if ($vpkReaderUsed -ne "none") {
            $caps["vpk_paths"] = [ordered]@{
                status = "FULL"
                method = $vpkReaderUsed
                notes  = "Parsed $($vpkPathsList.Count) normalized asset paths from pak01_dir.vpk (_c stripped)."
            }
        } else {
            $warnings.Add("pak01_dir.vpk not found at '$pakDirPath'; vpk_paths.txt will be empty.")
            $caps["vpk_paths"] = [ordered]@{
                status = "UNAVAILABLE"
                method = "none"
                notes  = "pak01_dir.vpk not present at expected path."
            }
        }
        $sortedVpkPaths = @($vpkPathsList | Sort-Object)
        $vpkPathsText = if ($sortedVpkPaths.Count -gt 0) { ($sortedVpkPaths -join "`n") + "`n" } else { "" }
        Write-Utf8NoBom (Join-Path $OutDir "vpk_paths.txt") $vpkPathsText
        $vpkPathsTotal = $sortedVpkPaths.Count
        $vpkVmdlCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vmdl") }).Count
        $vpkVpcfCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vpcf") }).Count
        $vpkVsndCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vsndevts") }).Count
    } else {
        $existingVpkFile = Join-Path $OutDir "vpk_paths.txt"
        if (Test-Path -LiteralPath $existingVpkFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") `
                -and (Test-HasProperty $priorMeta.counts "vpk_paths_total") `
                -and (Test-HasProperty $priorMeta.counts "vpk_vmdl") `
                -and (Test-HasProperty $priorMeta.counts "vpk_vpcf") `
                -and (Test-HasProperty $priorMeta.counts "vpk_vsndevts")) {
                $vpkPathsTotal = [int]$priorMeta.counts.vpk_paths_total
                $vpkVmdlCount = [int]$priorMeta.counts.vpk_vmdl
                $vpkVpcfCount = [int]$priorMeta.counts.vpk_vpcf
                $vpkVsndCount = [int]$priorMeta.counts.vpk_vsndevts
            } else {
                $exLines = @([System.IO.File]::ReadAllLines($existingVpkFile, [System.Text.Encoding]::UTF8) | Where-Object { $_ -ne "" })
                $vpkPathsTotal = $exLines.Count
                $vpkVmdlCount = @($exLines | Where-Object { $_.EndsWith(".vmdl") }).Count
                $vpkVpcfCount = @($exLines | Where-Object { $_.EndsWith(".vpcf") }).Count
                $vpkVsndCount = @($exLines | Where-Object { $_.EndsWith(".vsndevts") }).Count
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "vpk_paths")) {
                $caps["vpk_paths"] = $priorMeta.extraction_capabilities.vpk_paths
            } else {
                $caps["vpk_paths"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing vpk_paths.txt untouched." }
            }
        } else {
            $warnings.Add("Category 'vpk_paths' was skipped but existing vpk_paths.txt was not found in '$OutDir'.")
            $caps["vpk_paths"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; vpk_paths.txt not present in OutDir." }
        }
    }

    # Helper to extract a text file either from loose DotaRoot or VPK
    function Get-TextSource([string]$RelPath) {
        $loose = Join-Path $DotaRoot ("game\dota\" + $RelPath.Replace('/', '\'))
        if (Test-Path -LiteralPath $loose -PathType Leaf) {
            return [ordered]@{ path = $loose; method = "loose_file" }
        }
        $norm = Normalize-AssetPath $RelPath
        if ($vpkEntryMap.ContainsKey($norm)) {
            $tmpOut = Join-Path $stageDir ($norm.Replace('/', '_'))
            $bytes = [WinterCoop.VpkV2Reader]::ExtractEntry($pakDirPath, $vpkVersion, $vpkTreeSize, $vpkEntryMap[$norm])
            [System.IO.File]::WriteAllBytes($tmpOut, $bytes)
            return [ordered]@{ path = $tmpOut; method = $vpkReaderUsed }
        }
        if ($tools.s2v_cli -and (Test-Path -LiteralPath $pakDirPath -PathType Leaf)) {
            $tmpDir = Join-Path $stageDir ("s2v_" + ($norm -replace '[^a-z0-9_]', '_'))
            New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
            $res = Invoke-ExternalTool -ExePath $tools.s2v_cli -ArgList @("-i", $pakDirPath, "--vpk_filepath", $RelPath, "-o", $tmpDir) -WorkingDir $tools.working_dir -TimeoutSec $ToolTimeoutSec
            if ($res.exit_code -eq 0 -and -not $res.timed_out -and -not $res.launch_error) {
                $targetName = [System.IO.Path]::GetFileName($norm)
                $targetStem = [System.IO.Path]::GetFileNameWithoutExtension($norm)
                $targetExt = [System.IO.Path]::GetExtension($norm)
                $allowedTextExts = @(".txt", ".xml", ".kv", ".kv3")
                $allFound = @(Get-ChildItem -LiteralPath $tmpDir -Recurse -File -ErrorAction SilentlyContinue)
                $found = $allFound | Where-Object { $_.Name -ieq $targetName } | Select-Object -First 1
                if (-not $found -and $targetExt) {
                    $found = $allFound | Where-Object { $_.BaseName -ieq $targetStem -and $_.Extension -ieq $targetExt } | Select-Object -First 1
                }
                if (-not $found) {
                    $found = $allFound | Where-Object { $_.BaseName -ieq $targetStem -and ($allowedTextExts -contains $_.Extension.ToLowerInvariant()) } | Select-Object -First 1
                }
                if ($found) {
                    return [ordered]@{ path = $found.FullName; method = "Source2Viewer-CLI" }
                }
                $warnings.Add("S2V CLI produced no matching text output (.txt/.xml/.kv/.kv3) for '$RelPath' (files: $(($allFound | ForEach-Object { $_.Name }) -join ', ')).")
            } else {
                $warnings.Add("S2V CLI extraction failed for '$RelPath' (exit=$($res.exit_code)): $(Truncate-Snippet $res.stderr 200)")
            }
        }
        return $null
    }

    # --- 4b. items_subset.json ---
    $itemsCount = 0
    if ($runSet.Contains("items_subset")) {
        $itemsSrc = Get-TextSource "scripts/items/items_game.txt"
        $itemsEntries = @()
        if ($null -ne $itemsSrc) {
            $itemsEntries = @(Parse-ItemsGameSubset -ItemsGamePath $itemsSrc.path -FilterObj $filterObj)
            $caps["items_subset"] = [ordered]@{
                status = "FULL"
                method = $itemsSrc.method
                notes  = "Stream-filtered $($itemsEntries.Count) matching entries; raw items_game.txt never copied."
            }
        } else {
            $warnings.Add("scripts/items/items_game.txt not found (loose or in VPK).")
            $caps["items_subset"] = [ordered]@{
                status = "UNAVAILABLE"
                method = "none"
                notes  = "items_game.txt not available."
            }
        }
        $itemsCount = @($itemsEntries).Count
        $itemsPayload = [ordered]@{
            schema_version = "1.0.0"
            count          = $itemsCount
            entries        = @($itemsEntries)
        }
        Write-Utf8NoBom (Join-Path $OutDir "items_subset.json") (($itemsPayload | ConvertTo-Json -Depth 8) + "`n")
    } else {
        $existingItemsFile = Join-Path $OutDir "items_subset.json"
        if (Test-Path -LiteralPath $existingItemsFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") -and (Test-HasProperty $priorMeta.counts "items_subset")) {
                $itemsCount = [int]$priorMeta.counts.items_subset
            } else {
                $exItems = Get-Content -LiteralPath $existingItemsFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $itemsCount = if (Test-HasProperty $exItems "count") { [int]$exItems.count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "items_subset")) {
                $caps["items_subset"] = $priorMeta.extraction_capabilities.items_subset
            } else {
                $caps["items_subset"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing items_subset.json untouched." }
            }
        } else {
            $warnings.Add("Category 'items_subset' was skipped but existing items_subset.json was not found in '$OutDir'.")
            $caps["items_subset"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; items_subset.json not present in OutDir." }
        }
    }

    # --- 4c. portraits_base.json ---
    $portraitsCount = 0
    if ($runSet.Contains("portraits_base")) {
        $portraitsSrc = Get-TextSource "scripts/npc/portraits.txt"
        $portraitEntries = [ordered]@{}
        if ($null -ne $portraitsSrc) {
            $portraitEntries = Parse-PortraitsSubset -PortraitsPath $portraitsSrc.path -FilterObj $filterObj
            $caps["portraits_base"] = [ordered]@{
                status = "FULL"
                method = $portraitsSrc.method
                notes  = "Filtered $($portraitEntries.Count) portrait entries matching shortlist models."
            }
        } else {
            $warnings.Add("scripts/npc/portraits.txt not found (loose or in VPK).")
            $caps["portraits_base"] = [ordered]@{
                status = "UNAVAILABLE"
                method = "none"
                notes  = "portraits.txt not available."
            }
        }
        $portraitsCount = $portraitEntries.Count
        $portraitsPayload = [ordered]@{
            schema_version = "1.0.0"
            count          = $portraitsCount
            entries        = $portraitEntries
        }
        Write-Utf8NoBom (Join-Path $OutDir "portraits_base.json") (($portraitsPayload | ConvertTo-Json -Depth 8) + "`n")
    } else {
        $existingPortraitsFile = Join-Path $OutDir "portraits_base.json"
        if (Test-Path -LiteralPath $existingPortraitsFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") -and (Test-HasProperty $priorMeta.counts "portraits_base")) {
                $portraitsCount = [int]$priorMeta.counts.portraits_base
            } else {
                $exPortraits = Get-Content -LiteralPath $existingPortraitsFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $portraitsCount = if (Test-HasProperty $exPortraits "count") { [int]$exPortraits.count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "portraits_base")) {
                $caps["portraits_base"] = $priorMeta.extraction_capabilities.portraits_base
            } else {
                $caps["portraits_base"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing portraits_base.json untouched." }
            }
        } else {
            $warnings.Add("Category 'portraits_base' was skipped but existing portraits_base.json was not found in '$OutDir'.")
            $caps["portraits_base"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; portraits_base.json not present in OutDir." }
        }
    }

    # Helper to decompile/inspect a compiled resource (*_c) via S2V CLI or resourceinfo.exe
    # Strictly separates: missing_in_vpk, missing_tool, game_context_error, tool errors, and success.
    function Inspect-CompiledResource([string]$NormAssetPath) {
        if (-not $vpkEntryMap.ContainsKey($NormAssetPath)) {
            return [ordered]@{
                ok             = $false
                status         = "MISSING_IN_VPK"
                source         = "missing_in_vpk"
                exit_code      = $null
                stderr_snippet = $null
                text           = $null
            }
        }
        $ent = $vpkEntryMap[$NormAssetPath]
        $exactVpkPath = $ent.FullPath

        if (-not $tools.s2v_cli -and -not $tools.resourceinfo) {
            return [ordered]@{
                ok             = $false
                status         = "UNAVAILABLE"
                source         = "missing_tool"
                exit_code      = $null
                stderr_snippet = $null
                text           = $null
            }
        }

        $lastFail = $null

        if ($tools.s2v_cli) {
            $realExt = [System.IO.Path]::GetExtension($exactVpkPath)
            $expectedDecompExt = $realExt -replace '_c$', ''
            $vpkStem = [System.IO.Path]::GetFileNameWithoutExtension($exactVpkPath)
            $tmpDir = Join-Path $stageDir ("res_" + [Guid]::NewGuid().ToString("N"))
            $tmpBin = Join-Path $stageDir ("s2v_" + [Guid]::NewGuid().ToString("N") + $realExt)
            $tmpBinStem = [System.IO.Path]::GetFileNameWithoutExtension($tmpBin)
            New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
            try {
                $pickS2vOutput = {
                    param([string]$OutFolder, [string]$PreferredStem)
                    $allOut = @(Get-ChildItem -LiteralPath $OutFolder -Recurse -File -ErrorAction SilentlyContinue)
                    if ($allOut.Count -eq 0) { return $null }
                    $allowedTextExts = @(".vmdl", ".vpcf", ".vsndevts", ".vmat", ".vxml", ".xml", ".txt", ".kv3")
                    $chosen = $null
                    if ($PreferredStem) {
                        $chosen = $allOut | Where-Object { $_.BaseName -ieq $PreferredStem -and $_.Extension -ieq $expectedDecompExt } | Select-Object -First 1
                        if (-not $chosen) {
                            $chosen = $allOut | Where-Object { $_.BaseName -ieq $PreferredStem -and ($allowedTextExts -contains $_.Extension.ToLowerInvariant()) } | Select-Object -First 1
                        }
                    }
                    if (-not $chosen) {
                        $chosen = $allOut | Where-Object { $_.Extension -ieq $expectedDecompExt } | Select-Object -First 1
                    }
                    if (-not $chosen) {
                        $chosen = $allOut | Where-Object { $allowedTextExts -contains $_.Extension.ToLowerInvariant() } | Select-Object -First 1
                    }
                    return $chosen
                }

                # Fast path: extract single *_c entry in-memory so Source2Viewer-CLI never re-parses pak01_dir.vpk
                $tmpBinReady = $false
                $needVpkFallback = $false
                try {
                    $bytes = [WinterCoop.VpkV2Reader]::ExtractEntry($pakDirPath, $vpkVersion, $vpkTreeSize, $ent)
                    [System.IO.File]::WriteAllBytes($tmpBin, $bytes)
                    $tmpBinReady = $true
                } catch {
                    $needVpkFallback = $true
                }

                if ($tmpBinReady) {
                    $res = Invoke-ExternalTool -ExePath $tools.s2v_cli -ArgList @("-i", $tmpBin, "-o", $tmpDir, "-d") -WorkingDir $tools.working_dir -TimeoutSec $ToolTimeoutSec
                    if ($res.launch_error) {
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_error"; exit_code = -1; stderr_snippet = (Truncate-Snippet $res.launch_error 300); text = $null }
                    } elseif ($res.timed_out) {
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_timeout"; exit_code = -1; stderr_snippet = "Timed out after ${ToolTimeoutSec}s"; text = $null }
                    } elseif ($res.exit_code -eq 0) {
                        $anyOut = @(Get-ChildItem -LiteralPath $tmpDir -Recurse -File -ErrorAction SilentlyContinue)
                        $outFile = & $pickS2vOutput $tmpDir $tmpBinStem
                        if ($outFile) {
                            $txt = [System.IO.File]::ReadAllText($outFile.FullName, [System.Text.Encoding]::UTF8)
                            if (-not [string]::IsNullOrWhiteSpace($txt)) {
                                return [ordered]@{ ok = $true; status = "OK"; source = "Source2Viewer-CLI"; exit_code = 0; stderr_snippet = $null; text = $txt }
                            }
                        }
                        $needVpkFallback = $true
                        $failSrc = if ($anyOut.Count -gt 0 -and -not $outFile) { "s2v_unexpected_output" } else { "s2v_empty_output" }
                        $failMsg = if ($anyOut.Count -gt 0 -and -not $outFile) {
                            Truncate-Snippet ("Unexpected S2V output file(s): " + (($anyOut | ForEach-Object { $_.Name }) -join ", ") + " " + $res.stderr) 300
                        } else {
                            Truncate-Snippet $res.stderr 300
                        }
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = $failSrc; exit_code = 0; stderr_snippet = $failMsg; text = $null }
                    } else {
                        $needVpkFallback = $true
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_exit_error"; exit_code = $res.exit_code; stderr_snippet = (Truncate-Snippet ($res.stderr + " " + $res.stdout) 300); text = $null }
                    }
                }

                # Fallback ONLY if single-file extraction failed or returned non-zero/empty/unexpected output
                if ($needVpkFallback -and (Test-Path -LiteralPath $pakDirPath -PathType Leaf)) {
                    Get-ChildItem -LiteralPath $tmpDir -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                    $resFb = Invoke-ExternalTool -ExePath $tools.s2v_cli -ArgList @("-i", $pakDirPath, "--vpk_filepath", $exactVpkPath, "-o", $tmpDir, "-d") -WorkingDir $tools.working_dir -TimeoutSec $ToolTimeoutSec
                    if ($resFb.launch_error) {
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_error"; exit_code = -1; stderr_snippet = (Truncate-Snippet $resFb.launch_error 300); text = $null }
                    } elseif ($resFb.timed_out) {
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_timeout"; exit_code = -1; stderr_snippet = "Timed out after ${ToolTimeoutSec}s"; text = $null }
                    } elseif ($resFb.exit_code -eq 0) {
                        $anyOutFb = @(Get-ChildItem -LiteralPath $tmpDir -Recurse -File -ErrorAction SilentlyContinue)
                        $outFileFb = & $pickS2vOutput $tmpDir $vpkStem
                        if ($outFileFb) {
                            $txtFb = [System.IO.File]::ReadAllText($outFileFb.FullName, [System.Text.Encoding]::UTF8)
                            if (-not [string]::IsNullOrWhiteSpace($txtFb)) {
                                return [ordered]@{ ok = $true; status = "OK"; source = "Source2Viewer-CLI"; exit_code = 0; stderr_snippet = $null; text = $txtFb }
                            }
                        }
                        $failSrcFb = if ($anyOutFb.Count -gt 0 -and -not $outFileFb) { "s2v_unexpected_output" } else { "s2v_empty_output" }
                        $failMsgFb = if ($anyOutFb.Count -gt 0 -and -not $outFileFb) {
                            Truncate-Snippet ("Unexpected S2V output file(s): " + (($anyOutFb | ForEach-Object { $_.Name }) -join ", ") + " " + $resFb.stderr) 300
                        } else {
                            Truncate-Snippet $resFb.stderr 300
                        }
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = $failSrcFb; exit_code = 0; stderr_snippet = $failMsgFb; text = $null }
                    } else {
                        $lastFail = [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "s2v_exit_error"; exit_code = $resFb.exit_code; stderr_snippet = (Truncate-Snippet ($resFb.stderr + " " + $resFb.stdout) 300); text = $null }
                    }
                }
            } finally {
                Remove-Item -LiteralPath $tmpBin -Force -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        if ($tools.resourceinfo) {
            if (-not $tools.gameinfo_exists) {
                return [ordered]@{
                    ok             = $false
                    status         = "GAME_CONTEXT_ERROR"
                    source         = "game_context_error"
                    exit_code      = $null
                    stderr_snippet = "gameinfo.gi not found at '$($tools.gameinfo_path)'"
                    text           = $null
                }
            }
            if ($null -ne $script:preflightGameContextError) {
                return $script:preflightGameContextError
            }

            $realExt = [System.IO.Path]::GetExtension($exactVpkPath)
            $tmpBin = Join-Path $stageDir ("ri_" + [Guid]::NewGuid().ToString("N") + $realExt)
            try {
                $bytes = [WinterCoop.VpkV2Reader]::ExtractEntry($pakDirPath, $vpkVersion, $vpkTreeSize, $ent)
                [System.IO.File]::WriteAllBytes($tmpBin, $bytes)
                $res = Invoke-ExternalTool -ExePath $tools.resourceinfo -ArgList @("-game", $tools.game_dir, "-i", $tmpBin, "-all") -WorkingDir $tools.working_dir -TimeoutSec $ToolTimeoutSec
                $combinedDiag = ($res.stderr + "`n" + $res.stdout)
                if ($res.launch_error) {
                    return [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "resourceinfo_error"; exit_code = -1; stderr_snippet = (Truncate-Snippet $res.launch_error 300); text = $null }
                }
                if ($res.timed_out) {
                    return [ordered]@{ ok = $false; status = "TOOL_ERROR"; source = "resourceinfo_timeout"; exit_code = -1; stderr_snippet = "resourceinfo.exe timed out after ${ToolTimeoutSec}s"; text = $null }
                }
                if (($res.exit_code -ne 0 -or [string]::IsNullOrWhiteSpace($res.stdout)) -and (Test-GameContextError $combinedDiag)) {
                    $gcErr = [ordered]@{
                        ok             = $false
                        status         = "GAME_CONTEXT_ERROR"
                        source         = "game_context_error"
                        exit_code      = $res.exit_code
                        stderr_snippet = (Truncate-Snippet $combinedDiag 300)
                        text           = $null
                    }
                    $script:preflightGameContextError = $gcErr
                    return $gcErr
                }
                if ($res.exit_code -ne 0) {
                    return [ordered]@{
                        ok             = $false
                        status         = "TOOL_ERROR"
                        source         = "resourceinfo_exit_error"
                        exit_code      = $res.exit_code
                        stderr_snippet = (Truncate-Snippet $combinedDiag 300)
                        text           = $null
                    }
                }
                if ([string]::IsNullOrWhiteSpace($res.stdout)) {
                    return [ordered]@{
                        ok             = $false
                        status         = "TOOL_ERROR"
                        source         = "resourceinfo_empty_output"
                        exit_code      = 0
                        stderr_snippet = (Truncate-Snippet $res.stderr 300)
                        text           = $null
                    }
                }
                return [ordered]@{
                    ok             = $true
                    status         = "OK"
                    source         = "resourceinfo.exe"
                    exit_code      = 0
                    stderr_snippet = $null
                    text           = $res.stdout
                }
            } catch {
                return [ordered]@{
                    ok             = $false
                    status         = "TOOL_ERROR"
                    source         = "resourceinfo_error"
                    exit_code      = -1
                    stderr_snippet = (Truncate-Snippet $_.Exception.Message 300)
                    text           = $null
                }
            } finally {
                Remove-Item -LiteralPath $tmpBin -Force -ErrorAction SilentlyContinue
            }
        }

        if ($null -ne $lastFail) { return $lastFail }
        return [ordered]@{ ok = $false; status = "UNAVAILABLE"; source = "missing_tool"; exit_code = $null; stderr_snippet = $null; text = $null }
    }

    # Preflight warning if resourceinfo.exe is present without gameinfo.gi
    $needCompiledInspection = $runSet.Contains("vmdl_meta") -or $runSet.Contains("vpcf_raw_meta") -or $runSet.Contains("soundevents_index") -or $runSet.Contains("arena_vmat_meta") -or $runSet.Contains("panorama_hud_meta")
    if ($needCompiledInspection -and $tools.resourceinfo -and -not $tools.s2v_cli -and -not $tools.gameinfo_exists) {
        $warnings.Add("Game context invalid for resourceinfo.exe: gameinfo.gi not found at '$($tools.gameinfo_path)'.")
    }

    # --- 4d. vmdl_meta.json ---
    $vmdlExtracted = 0
    if ($runSet.Contains("vmdl_meta")) {
        $vmdlEntries = [ordered]@{}
        $vmdlSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $vmdlMissingCount = 0
        $vmdlGameCtxCount = 0
        $vmdlToolErrCount = 0
        foreach ($mp in $shortVmdls) {
            $insp = Inspect-CompiledResource $mp
            if ($insp.ok) {
                $parsed = Parse-VmdlText -Text $insp.text -SourceTag $insp.source
                $vmdlEntries[$mp] = $parsed
                [void]$vmdlSources.Add($insp.source)
                if ($parsed.extraction_status -eq "PARSED") {
                    $vmdlExtracted++
                } elseif ($parsed.extraction_status -eq "PARTIAL_EMPTY") {
                    $errorBreakdown.partial_empty++
                } elseif ($parsed.extraction_status -eq "PARSE_FAILED") {
                    $errorBreakdown.parse_failed++
                }
            } else {
                $errEntry = [ordered]@{
                    bounds_min           = $null
                    bounds_max           = $null
                    attachments          = @()
                    attachments_detailed = @()
                    sequences            = @()
                    activities           = @()
                    skins                = @()
                    bodygroups           = @()
                    materials            = @()
                    extraction_status    = $insp.status
                    source               = $insp.source
                }
                if ($null -ne $insp.exit_code) { $errEntry["exit_code"] = $insp.exit_code }
                if ($insp.stderr_snippet) { $errEntry["stderr_snippet"] = $insp.stderr_snippet }
                $vmdlEntries[$mp] = $errEntry
                switch ($insp.status) {
                    "MISSING_IN_VPK"     { $vmdlMissingCount++; $errorBreakdown.missing_in_vpk++; $missingInVpk.vmdl.Add($mp) }
                    "GAME_CONTEXT_ERROR" { $vmdlGameCtxCount++; $errorBreakdown.game_context_error++; Record-StderrSample $mp $insp.source $insp.exit_code $insp.stderr_snippet }
                    "TOOL_ERROR"         { $vmdlToolErrCount++; $errorBreakdown.tool_error++; Record-StderrSample $mp $insp.source $insp.exit_code $insp.stderr_snippet }
                    default              { $errorBreakdown.missing_tool++ }
                }
            }
        }
        if ($vmdlMissingCount -gt 0) { $warnings.Add("vmdl_meta: $vmdlMissingCount shortlist model(s) missing in pak01_dir.vpk.") }
        if ($vmdlGameCtxCount -gt 0) { $warnings.Add("vmdl_meta: $vmdlGameCtxCount model(s) failed due to gameinfo.gi / game context error.") }
        if ($vmdlToolErrCount -gt 0) { $warnings.Add("vmdl_meta: $vmdlToolErrCount model(s) failed with tool execution error.") }
        $caps["vmdl_meta"] = [ordered]@{
            status = if ($vmdlExtracted -eq @($shortVmdls).Count -and @($shortVmdls).Count -gt 0) { "FULL" } elseif ($vmdlExtracted -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
            method = if ($vmdlSources.Count -gt 0) { (@($vmdlSources) -join "+") } else { "none" }
            notes  = "Parsed $vmdlExtracted/$(@($shortVmdls).Count) shortlist VMDLs (missing_in_vpk=$vmdlMissingCount, game_context_error=$vmdlGameCtxCount, tool_error=$vmdlToolErrCount)."
        }
        $vmdlPayload = [ordered]@{
            schema_version  = "2.0.0"
            shortlist_count = @($shortVmdls).Count
            extracted_count = $vmdlExtracted
            entries         = $vmdlEntries
        }
        Write-Utf8NoBom (Join-Path $OutDir "vmdl_meta.json") (($vmdlPayload | ConvertTo-Json -Depth 12) + "`n")
    } else {
        $existingVmdlFile = Join-Path $OutDir "vmdl_meta.json"
        if (Test-Path -LiteralPath $existingVmdlFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") -and (Test-HasProperty $priorMeta.counts "vmdl_extracted")) {
                $vmdlExtracted = [int]$priorMeta.counts.vmdl_extracted
            } else {
                $exVmdl = Get-Content -LiteralPath $existingVmdlFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $vmdlExtracted = if (Test-HasProperty $exVmdl "extracted_count") { [int]$exVmdl.extracted_count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "vmdl_meta")) {
                $caps["vmdl_meta"] = $priorMeta.extraction_capabilities.vmdl_meta
            } else {
                $caps["vmdl_meta"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing vmdl_meta.json untouched." }
            }
        } else {
            $warnings.Add("Category 'vmdl_meta' was skipped but existing vmdl_meta.json was not found in '$OutDir'.")
            $caps["vmdl_meta"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; vmdl_meta.json not present in OutDir." }
        }
    }

    # --- 4e. vpcf_raw_meta.json ---
    $vpcfExtracted = 0
    if ($runSet.Contains("vpcf_raw_meta")) {
        $vpcfEntries = [ordered]@{}
        $vpcfSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $vpcfMissingCount = 0
        $vpcfGameCtxCount = 0
        $vpcfToolErrCount = 0
        $vpcfRerlOnlyCount = 0
        foreach ($pp in $shortVpcfs) {
            $insp = Inspect-CompiledResource $pp
            if ($insp.ok) {
                $parsed = Parse-VpcfText -Text $insp.text -SourceTag $insp.source
                $vpcfEntries[$pp] = $parsed
                [void]$vpcfSources.Add($insp.source)
                if ($parsed.extraction_status -eq "PARSED") {
                    $vpcfExtracted++
                } elseif ($parsed.extraction_status -eq "PARSED_RERL_ONLY") {
                    $vpcfRerlOnlyCount++
                    $errorBreakdown.parsed_rerl_only++
                } elseif ($parsed.extraction_status -eq "PARTIAL_EMPTY") {
                    $errorBreakdown.partial_empty++
                } elseif ($parsed.extraction_status -eq "PARSE_FAILED") {
                    $errorBreakdown.parse_failed++
                }
            } else {
                $errEntry = [ordered]@{
                    control_points_used    = @()
                    control_point_configs  = @()
                    control_point_bindings = [ordered]@{}
                    emitters               = @()
                    lifetimes              = [ordered]@{ min = $null; max = $null; constant = $null }
                    children               = @()
                    children_detailed      = @()
                    renderers              = @()
                    emits_deferred_light   = $false
                    max_particles          = $null
                    rerl_deps              = @()
                    infinite_emitter_hint  = $null
                    extraction_status      = $insp.status
                    source                 = $insp.source
                }
                if ($null -ne $insp.exit_code) { $errEntry["exit_code"] = $insp.exit_code }
                if ($insp.stderr_snippet) { $errEntry["stderr_snippet"] = $insp.stderr_snippet }
                $vpcfEntries[$pp] = $errEntry
                switch ($insp.status) {
                    "MISSING_IN_VPK"     { $vpcfMissingCount++; $errorBreakdown.missing_in_vpk++; $missingInVpk.vpcf.Add($pp) }
                    "GAME_CONTEXT_ERROR" { $vpcfGameCtxCount++; $errorBreakdown.game_context_error++; Record-StderrSample $pp $insp.source $insp.exit_code $insp.stderr_snippet }
                    "TOOL_ERROR"         { $vpcfToolErrCount++; $errorBreakdown.tool_error++; Record-StderrSample $pp $insp.source $insp.exit_code $insp.stderr_snippet }
                    default              { $errorBreakdown.missing_tool++ }
                }
            }
        }
        if ($vpcfMissingCount -gt 0) { $warnings.Add("vpcf_raw_meta: $vpcfMissingCount shortlist particle(s) missing in pak01_dir.vpk.") }
        if ($vpcfGameCtxCount -gt 0) { $warnings.Add("vpcf_raw_meta: $vpcfGameCtxCount particle(s) failed due to gameinfo.gi / game context error.") }
        if ($vpcfToolErrCount -gt 0) { $warnings.Add("vpcf_raw_meta: $vpcfToolErrCount particle(s) failed with tool execution error.") }
        if ($vpcfRerlOnlyCount -gt 0) { $warnings.Add("vpcf_raw_meta: $vpcfRerlOnlyCount particle(s) returned RERL dependencies only without DATA/CP fields (PARSED_RERL_ONLY).") }
        $caps["vpcf_raw_meta"] = [ordered]@{
            status = if ($vpcfExtracted -eq @($shortVpcfs).Count -and @($shortVpcfs).Count -gt 0) { "FULL" } elseif ($vpcfExtracted -gt 0 -or $vpcfRerlOnlyCount -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
            method = if ($vpcfSources.Count -gt 0) { (@($vpcfSources) -join "+") } else { "none" }
            notes  = "Parsed $vpcfExtracted/$(@($shortVpcfs).Count) shortlist VPCFs (rerl_only=$vpcfRerlOnlyCount, missing_in_vpk=$vpcfMissingCount, game_context_error=$vpcfGameCtxCount, tool_error=$vpcfToolErrCount). infinite_emitter_hint is a static heuristic only."
        }
        $vpcfPayload = [ordered]@{
            schema_version  = "2.0.0"
            shortlist_count = @($shortVpcfs).Count
            extracted_count = $vpcfExtracted
            entries         = $vpcfEntries
        }
        Write-Utf8NoBom (Join-Path $OutDir "vpcf_raw_meta.json") (($vpcfPayload | ConvertTo-Json -Depth 12) + "`n")
    } else {
        $existingVpcfFile = Join-Path $OutDir "vpcf_raw_meta.json"
        if (Test-Path -LiteralPath $existingVpcfFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") -and (Test-HasProperty $priorMeta.counts "vpcf_extracted")) {
                $vpcfExtracted = [int]$priorMeta.counts.vpcf_extracted
            } else {
                $exVpcf = Get-Content -LiteralPath $existingVpcfFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $vpcfExtracted = if (Test-HasProperty $exVpcf "extracted_count") { [int]$exVpcf.extracted_count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "vpcf_raw_meta")) {
                $caps["vpcf_raw_meta"] = $priorMeta.extraction_capabilities.vpcf_raw_meta
            } else {
                $caps["vpcf_raw_meta"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing vpcf_raw_meta.json untouched." }
            }
        } else {
            $warnings.Add("Category 'vpcf_raw_meta' was skipped but existing vpcf_raw_meta.json was not found in '$OutDir'.")
            $caps["vpcf_raw_meta"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; vpcf_raw_meta.json not present in OutDir." }
        }
    }

    # --- 4f. soundevents_index.json ---
    $sndExtractedFiles = 0
    $sndEventCount = 0
    if ($runSet.Contains("soundevents_index")) {
        $sndIndex = @{}
        $sndFileStatuses = [ordered]@{}
        $sndSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $sndMissingCount = 0
        $sndGameCtxCount = 0
        $sndToolErrCount = 0
        $sndZeroEvtCount = 0
        foreach ($sf in $shortSnd) {
            $loose = Join-Path $DotaRoot ("game\dota\" + $sf.Replace('/', '\'))
            if (Test-Path -LiteralPath $loose -PathType Leaf) {
                $txt = [System.IO.File]::ReadAllText($loose, [System.Text.Encoding]::UTF8)
                $pRes = Parse-SoundEventsText -Text $txt -SourceFile $sf -OutIndex $sndIndex
                if ($pRes.events_added -gt 0) {
                    $sndExtractedFiles++
                    [void]$sndSources.Add("loose_file")
                    $sndFileStatuses[$sf] = [ordered]@{ extraction_status = "PARSED"; source = "loose_file"; events_added = $pRes.events_added }
                } else {
                    $sndZeroEvtCount++
                    $stTag = if ($pRes.recognized_header) { "PARTIAL_EMPTY" } else { "PARSE_FAILED" }
                    if ($stTag -eq "PARTIAL_EMPTY") { $errorBreakdown.partial_empty++ } else { $errorBreakdown.parse_failed++ }
                    $sndFileStatuses[$sf] = [ordered]@{ extraction_status = $stTag; source = "loose_file"; events_added = 0 }
                }
                continue
            }
            $insp = Inspect-CompiledResource $sf
            if ($insp.ok) {
                $pRes = Parse-SoundEventsText -Text $insp.text -SourceFile $sf -OutIndex $sndIndex
                if ($pRes.events_added -gt 0) {
                    $sndExtractedFiles++
                    [void]$sndSources.Add($insp.source)
                    $sndFileStatuses[$sf] = [ordered]@{ extraction_status = "PARSED"; source = $insp.source; events_added = $pRes.events_added }
                } else {
                    $sndZeroEvtCount++
                    $stTag = if ($pRes.recognized_header) { "PARTIAL_EMPTY" } else { "PARSE_FAILED" }
                    if ($stTag -eq "PARTIAL_EMPTY") { $errorBreakdown.partial_empty++ } else { $errorBreakdown.parse_failed++ }
                    $sndFileStatuses[$sf] = [ordered]@{ extraction_status = $stTag; source = $insp.source; events_added = 0 }
                }
            } else {
                $stEntry = [ordered]@{ extraction_status = $insp.status; source = $insp.source; events_added = 0 }
                if ($null -ne $insp.exit_code) { $stEntry["exit_code"] = $insp.exit_code }
                if ($insp.stderr_snippet) { $stEntry["stderr_snippet"] = $insp.stderr_snippet }
                $sndFileStatuses[$sf] = $stEntry
                switch ($insp.status) {
                    "MISSING_IN_VPK"     { $sndMissingCount++; $errorBreakdown.missing_in_vpk++; $missingInVpk.vsndevts.Add($sf) }
                    "GAME_CONTEXT_ERROR" { $sndGameCtxCount++; $errorBreakdown.game_context_error++; Record-StderrSample $sf $insp.source $insp.exit_code $insp.stderr_snippet }
                    "TOOL_ERROR"         { $sndToolErrCount++; $errorBreakdown.tool_error++; Record-StderrSample $sf $insp.source $insp.exit_code $insp.stderr_snippet }
                    default              { $errorBreakdown.missing_tool++ }
                }
            }
        }
        if ($sndMissingCount -gt 0) { $warnings.Add("soundevents_index: $sndMissingCount shortlist soundbank(s) missing in pak01_dir.vpk.") }
        if ($sndGameCtxCount -gt 0) { $warnings.Add("soundevents_index: $sndGameCtxCount soundbank(s) failed due to gameinfo.gi / game context error.") }
        if ($sndToolErrCount -gt 0) { $warnings.Add("soundevents_index: $sndToolErrCount soundbank(s) failed with tool execution error.") }
        if ($sndZeroEvtCount -gt 0) { $warnings.Add("soundevents_index: $sndZeroEvtCount soundbank(s) produced 0 parsed events (PARTIAL_EMPTY/PARSE_FAILED).") }
        $sortedSnd = [ordered]@{}
        foreach ($ek in ($sndIndex.Keys | Sort-Object)) { $sortedSnd[$ek] = $sndIndex[$ek] }
        $sndEventCount = $sortedSnd.Count
        $caps["soundevents_index"] = [ordered]@{
            status = if ($sndExtractedFiles -eq @($shortSnd).Count -and @($shortSnd).Count -gt 0) { "FULL" } elseif ($sndExtractedFiles -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
            method = if ($sndSources.Count -gt 0) { (@($sndSources) -join "+") } else { "none" }
            notes  = "Parsed $sndEventCount events from $sndExtractedFiles/$(@($shortSnd).Count) shortlist .vsndevts files (zero_event=$sndZeroEvtCount, missing_in_vpk=$sndMissingCount, game_context_error=$sndGameCtxCount, tool_error=$sndToolErrCount). is_loop_hint is a heuristic only."
        }
        $sndPayload = [ordered]@{
            schema_version        = "1.0.0"
            shortlist_files_count = @($shortSnd).Count
            extracted_files_count = $sndExtractedFiles
            event_count           = $sndEventCount
            file_statuses         = $sndFileStatuses
            entries               = $sortedSnd
        }
        Write-Utf8NoBom (Join-Path $OutDir "soundevents_index.json") (($sndPayload | ConvertTo-Json -Depth 8) + "`n")
    } else {
        $existingSndFile = Join-Path $OutDir "soundevents_index.json"
        if (Test-Path -LiteralPath $existingSndFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") `
                -and (Test-HasProperty $priorMeta.counts "soundevents_files_read") `
                -and (Test-HasProperty $priorMeta.counts "soundevents_events")) {
                $sndExtractedFiles = [int]$priorMeta.counts.soundevents_files_read
                $sndEventCount = [int]$priorMeta.counts.soundevents_events
            } else {
                $exSnd = Get-Content -LiteralPath $existingSndFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $sndExtractedFiles = if (Test-HasProperty $exSnd "extracted_files_count") { [int]$exSnd.extracted_files_count } else { 0 }
                $sndEventCount = if (Test-HasProperty $exSnd "event_count") { [int]$exSnd.event_count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "soundevents_index")) {
                $caps["soundevents_index"] = $priorMeta.extraction_capabilities.soundevents_index
            } else {
                $caps["soundevents_index"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing soundevents_index.json untouched." }
            }
        } else {
            $warnings.Add("Category 'soundevents_index' was skipped but existing soundevents_index.json was not found in '$OutDir'.")
            $caps["soundevents_index"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; soundevents_index.json not present in OutDir." }
        }
    }

    # --- 4f2. arena_vmat_meta.json ---
    $vmatExtracted = 0
    if ($runSet.Contains("arena_vmat_meta")) {
        $vmatEntries = [ordered]@{}
        $vmatSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $vmatMissingCount = 0
        $vmatGameCtxCount = 0
        $vmatToolErrCount = 0
        $vmatRerlOnlyCount = 0
        foreach ($vm in $shortVmat) {
            $insp = Inspect-CompiledResource $vm
            if ($insp.ok) {
                $parsed = Parse-VmatText -Text $insp.text -SourceTag $insp.source
                $vmatEntries[$vm] = $parsed
                [void]$vmatSources.Add($insp.source)
                if ($parsed.extraction_status -eq "PARSED") {
                    $vmatExtracted++
                } elseif ($parsed.extraction_status -eq "PARSED_RERL_ONLY") {
                    $vmatRerlOnlyCount++
                    $errorBreakdown.parsed_rerl_only++
                } elseif ($parsed.extraction_status -eq "PARTIAL_EMPTY") {
                    $errorBreakdown.partial_empty++
                } elseif ($parsed.extraction_status -eq "PARSE_FAILED") {
                    $errorBreakdown.parse_failed++
                }
            } else {
                $errEntry = [ordered]@{
                    shader            = $null
                    flags             = @()
                    texture_slots     = [ordered]@{}
                    scalar_params     = [ordered]@{}
                    tint_hint         = $null
                    extraction_status = $insp.status
                    source            = $insp.source
                }
                if ($null -ne $insp.exit_code) { $errEntry["exit_code"] = $insp.exit_code }
                if ($insp.stderr_snippet) { $errEntry["stderr_snippet"] = $insp.stderr_snippet }
                $vmatEntries[$vm] = $errEntry
                switch ($insp.status) {
                    "MISSING_IN_VPK"     { $vmatMissingCount++; $errorBreakdown.missing_in_vpk++; $missingInVpk.vmat.Add($vm) }
                    "GAME_CONTEXT_ERROR" { $vmatGameCtxCount++; $errorBreakdown.game_context_error++; Record-StderrSample $vm $insp.source $insp.exit_code $insp.stderr_snippet }
                    "TOOL_ERROR"         { $vmatToolErrCount++; $errorBreakdown.tool_error++; Record-StderrSample $vm $insp.source $insp.exit_code $insp.stderr_snippet }
                    default              { $errorBreakdown.missing_tool++ }
                }
            }
        }
        if ($vmatMissingCount -gt 0) { $warnings.Add("arena_vmat_meta: $vmatMissingCount shortlist material(s) missing in pak01_dir.vpk.") }
        if ($vmatGameCtxCount -gt 0) { $warnings.Add("arena_vmat_meta: $vmatGameCtxCount material(s) failed due to gameinfo.gi / game context error.") }
        if ($vmatToolErrCount -gt 0) { $warnings.Add("arena_vmat_meta: $vmatToolErrCount material(s) failed with tool execution error.") }
        if ($vmatRerlOnlyCount -gt 0) { $warnings.Add("arena_vmat_meta: $vmatRerlOnlyCount material(s) returned RERL textures only without DATA fields (PARSED_RERL_ONLY).") }
        if (@($shortVmat).Count -eq 0) {
            $caps["arena_vmat_meta"] = [ordered]@{
                status = "FULL"
                method = "empty_whitelist"
                notes  = "No shortlist.vmat configured in filter_manifest.json (0 requested)."
            }
        } else {
            $caps["arena_vmat_meta"] = [ordered]@{
                status = if ($vmatExtracted -eq @($shortVmat).Count) { "FULL" } elseif ($vmatExtracted -gt 0 -or $vmatRerlOnlyCount -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
                method = if ($vmatSources.Count -gt 0) { (@($vmatSources) -join "+") } else { "none" }
                notes  = "Parsed $vmatExtracted/$(@($shortVmat).Count) shortlist VMATs (rerl_only=$vmatRerlOnlyCount, missing_in_vpk=$vmatMissingCount, game_context_error=$vmatGameCtxCount, tool_error=$vmatToolErrCount)."
            }
        }
        $vmatPayload = [ordered]@{
            schema_version  = "2.0.0"
            shortlist_count = @($shortVmat).Count
            extracted_count = $vmatExtracted
            entries         = $vmatEntries
        }
        Write-Utf8NoBom (Join-Path $OutDir "arena_vmat_meta.json") (($vmatPayload | ConvertTo-Json -Depth 10) + "`n")
    } else {
        $existingVmatFile = Join-Path $OutDir "arena_vmat_meta.json"
        if (Test-Path -LiteralPath $existingVmatFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts") -and (Test-HasProperty $priorMeta.counts "vmat_extracted")) {
                $vmatExtracted = [int]$priorMeta.counts.vmat_extracted
            } else {
                $exVmat = Get-Content -LiteralPath $existingVmatFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $vmatExtracted = if (Test-HasProperty $exVmat "extracted_count") { [int]$exVmat.extracted_count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "arena_vmat_meta")) {
                $caps["arena_vmat_meta"] = $priorMeta.extraction_capabilities.arena_vmat_meta
            } else {
                $caps["arena_vmat_meta"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing arena_vmat_meta.json untouched." }
            }
        } else {
            $warnings.Add("Category 'arena_vmat_meta' was skipped but existing arena_vmat_meta.json was not found in '$OutDir'.")
            $caps["arena_vmat_meta"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; arena_vmat_meta.json not present in OutDir." }
        }
    }

    # --- 4f3. panorama_hud_meta.json ---
    $panoExtracted = 0
    $panoMatchedList = @($panoramaHudMatched | Sort-Object)
    $panoMatchedTotal = $panoMatchedList.Count
    $panoCapped = $false
    if ($panoMatchedTotal -gt 100) {
        $panoCapped = $true
        $warnings.Add("panorama_hud_meta: $panoMatchedTotal files matched under panorama/layout/hud/; capped at 100 to keep catalog scoped.")
        $panoMatchedList = @($panoMatchedList | Select-Object -First 100)
    }
    $panoMatchedCount = @($panoMatchedList).Count
    if ($runSet.Contains("panorama_hud_meta")) {
        $panoEntries = [ordered]@{}
        $panoSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $panoGameCtxCount = 0
        $panoToolErrCount = 0
        foreach ($pf in $panoMatchedList) {
            $insp = Inspect-CompiledResource $pf
            if ($insp.ok) {
                $parsed = Parse-PanoramaXmlText -Text $insp.text -SourceTag $insp.source
                $panoEntries[$pf] = $parsed
                [void]$panoSources.Add($insp.source)
                if ($parsed.extraction_status -eq "PARSED") {
                    $panoExtracted++
                } elseif ($parsed.extraction_status -eq "PARTIAL_EMPTY") {
                    $errorBreakdown.partial_empty++
                } elseif ($parsed.extraction_status -eq "PARSE_FAILED") {
                    $errorBreakdown.parse_failed++
                }
            } else {
                $errEntry = [ordered]@{
                    root_tag          = $null
                    panel_ids         = @()
                    includes          = @()
                    extraction_status = $insp.status
                    source            = $insp.source
                }
                if ($null -ne $insp.exit_code) { $errEntry["exit_code"] = $insp.exit_code }
                if ($insp.stderr_snippet) { $errEntry["stderr_snippet"] = $insp.stderr_snippet }
                $panoEntries[$pf] = $errEntry
                switch ($insp.status) {
                    "GAME_CONTEXT_ERROR" { $panoGameCtxCount++; $errorBreakdown.game_context_error++; Record-StderrSample $pf $insp.source $insp.exit_code $insp.stderr_snippet }
                    "TOOL_ERROR"         { $panoToolErrCount++; $errorBreakdown.tool_error++; Record-StderrSample $pf $insp.source $insp.exit_code $insp.stderr_snippet }
                    default              { $errorBreakdown.missing_tool++ }
                }
            }
        }
        if ($panoGameCtxCount -gt 0) { $warnings.Add("panorama_hud_meta: $panoGameCtxCount layout(s) failed due to gameinfo.gi / game context error.") }
        if ($panoToolErrCount -gt 0) { $warnings.Add("panorama_hud_meta: $panoToolErrCount layout(s) failed with tool execution error.") }
        if (@($panoFilters).Count -eq 0) {
            $caps["panorama_hud_meta"] = [ordered]@{
                status = "FULL"
                method = "empty_whitelist"
                notes  = "No panorama_hud_filters configured in filter_manifest.json (0 requested)."
            }
        } elseif ($panoMatchedCount -eq 0) {
            $caps["panorama_hud_meta"] = [ordered]@{
                status = "FULL"
                method = $vpkReaderUsed
                notes  = "Scanned panorama/layout/hud/ with $(@($panoFilters).Count) filter(s); 0 files matched."
            }
        } else {
            $panoStatus = if (-not $panoCapped -and $panoExtracted -eq $panoMatchedCount) { "FULL" } elseif ($panoExtracted -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
            $panoNote = if ($panoCapped) {
                "Parsed structural JSON summary of $panoExtracted/$panoMatchedCount capped panorama/layout/hud/*.vxml files ($panoMatchedTotal total matched; capped at 100, no raw Valve XML written)."
            } else {
                "Parsed structural JSON summary of $panoExtracted/$panoMatchedCount matched panorama/layout/hud/*.vxml files (no raw Valve XML written)."
            }
            $caps["panorama_hud_meta"] = [ordered]@{
                status = $panoStatus
                method = if ($panoSources.Count -gt 0) { (@($panoSources) -join "+") } else { "none" }
                notes  = $panoNote
            }
        }
        $panoPayload = [ordered]@{
            schema_version      = "2.0.0"
            filter_count        = @($panoFilters).Count
            matched_files_count = $panoMatchedCount
            extracted_count     = $panoExtracted
            entries             = $panoEntries
        }
        Write-Utf8NoBom (Join-Path $OutDir "panorama_hud_meta.json") (($panoPayload | ConvertTo-Json -Depth 10) + "`n")
    } else {
        $existingPanoFile = Join-Path $OutDir "panorama_hud_meta.json"
        if (Test-Path -LiteralPath $existingPanoFile -PathType Leaf) {
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "counts")) {
                $panoMatchedCount = if (Test-HasProperty $priorMeta.counts "panorama_hud_matched") { [int]$priorMeta.counts.panorama_hud_matched } else { 0 }
                $panoExtracted = if (Test-HasProperty $priorMeta.counts "panorama_hud_extracted") { [int]$priorMeta.counts.panorama_hud_extracted } else { 0 }
            } else {
                $exPano = Get-Content -LiteralPath $existingPanoFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $panoMatchedCount = if (Test-HasProperty $exPano "matched_files_count") { [int]$exPano.matched_files_count } else { 0 }
                $panoExtracted = if (Test-HasProperty $exPano "extracted_count") { [int]$exPano.extracted_count } else { 0 }
            }
            if ($null -ne $priorMeta -and (Test-HasProperty $priorMeta "extraction_capabilities") -and (Test-HasProperty $priorMeta.extraction_capabilities "panorama_hud_meta")) {
                $caps["panorama_hud_meta"] = $priorMeta.extraction_capabilities.panorama_hud_meta
            } else {
                $caps["panorama_hud_meta"] = [ordered]@{ status = "FULL"; method = "preserved"; notes = "Preserved existing panorama_hud_meta.json untouched." }
            }
        } else {
            $warnings.Add("Category 'panorama_hud_meta' was skipped but existing panorama_hud_meta.json was not found in '$OutDir'.")
            $caps["panorama_hud_meta"] = [ordered]@{ status = "UNAVAILABLE"; method = "preserved_missing"; notes = "Skipped category; panorama_hud_meta.json not present in OutDir." }
        }
    }

    # --- 4g. export_meta.json ---
    foreach ($inote in $invalidationNotes) { $warnings.Add($inote) }
    foreach ($cat in $AllCategories) {
        if (-not $caps.Contains($cat)) { continue }
        if ($runSet.Contains($cat)) {
            $caps[$cat] = Stamp-CategoryProvenance $caps[$cat] $cat
        } elseif ([string]$caps[$cat].method -ne "preserved_missing") {
            $caps[$cat] = Preserve-CategoryCapability $priorMeta $cat ("Preserved existing " + $CategoryFileMap[$cat] + " untouched.")
        }
    }
    $primaryTool = if ($tools.s2v_cli) { "Source2Viewer-CLI" } elseif ($tools.resourceinfo) { "resourceinfo.exe" } elseif ($vpkReaderUsed -ne "none") { $vpkReaderUsed } else { "text_only" }
    $metaPayload = [ordered]@{
        schema_version          = "2.0.0"
        patch_version           = $steamInfo.patch_version
        client_version          = $steamInfo.client_version
        server_version          = $steamInfo.server_version
        app_id                  = $steamInfo.app_id
        export_timestamp_utc    = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
        exporter_tool           = [ordered]@{
            name               = "tools/export_dota2_catalog.ps1"
            primary_tool       = $primaryTool
            s2v_cli_found      = ($null -ne $tools.s2v_cli)
            resourceinfo_found = ($null -ne $tools.resourceinfo)
            gameinfo_found     = [bool]$tools.gameinfo_exists
            vpk_reader         = $vpkReaderUsed
        }
        pak01_dir_sha256        = $pakSha256
        filter_manifest_sha256  = $filterSha256
        categories_run          = @($categoriesRun)
        categories_preserved    = @($categoriesPreserved)
        counts                  = [ordered]@{
            vpk_paths_total        = $vpkPathsTotal
            vpk_vmdl               = $vpkVmdlCount
            vpk_vpcf               = $vpkVpcfCount
            vpk_vsndevts           = $vpkVsndCount
            vmdl_shortlist         = @($shortVmdls).Count
            vmdl_extracted         = $vmdlExtracted
            vpcf_shortlist         = @($shortVpcfs).Count
            vpcf_extracted         = $vpcfExtracted
            soundevents_shortlist  = @($shortSnd).Count
            soundevents_files_read = $sndExtractedFiles
            soundevents_events     = $sndEventCount
            vmat_shortlist         = @($shortVmat).Count
            vmat_extracted         = $vmatExtracted
            panorama_hud_filters   = @($panoFilters).Count
            panorama_hud_matched   = $panoMatchedCount
            panorama_hud_extracted = $panoExtracted
            items_subset           = $itemsCount
            portraits_base         = $portraitsCount
        }
        extraction_capabilities = $caps
        error_breakdown         = $errorBreakdown
        missing_in_vpk          = [ordered]@{
            vmdl     = @($missingInVpk.vmdl.ToArray())
            vpcf     = @($missingInVpk.vpcf.ToArray())
            vsndevts = @($missingInVpk.vsndevts.ToArray())
            vmat     = @($missingInVpk.vmat.ToArray())
        }
        stderr_samples          = @($stderrSamples.ToArray())
        sanitizer_passed        = $true
        warnings                = @($warnings.ToArray())
    }
    # Run hard safety sanitizer BEFORE writing export_meta.json so disallowed files
    # fail fast without ever stamping sanitizer_passed = true onto export_meta.json.
    Assert-OutputSanitized -TargetDir $OutDir -AllowMissingMeta

    Write-Utf8NoBom (Join-Path $OutDir "export_meta.json") (($metaPayload | ConvertTo-Json -Depth 12) + "`n")
} finally {
    if (Test-Path -LiteralPath $stageDir) {
        Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ==============================================================================
# 5. Hard Post-Export Safety Sanitizer Check
# ==============================================================================
Assert-OutputSanitized -TargetDir $OutDir

Write-Output "OK: Exported scoped Dota 2 catalog metadata -> $OutDir"
Write-Output "  patch=$($steamInfo.patch_version) client=$($steamInfo.client_version) server=$($steamInfo.server_version) primary_tool=$primaryTool"
Write-Output "  categories_run=$($categoriesRun -join ',') preserved=$(if (@($categoriesPreserved).Count -gt 0) { $categoriesPreserved -join ',' } else { 'none' })"
Write-Output "  vpk_paths=$vpkPathsTotal vmdl=$vmdlExtracted/$(@($shortVmdls).Count) vpcf=$vpcfExtracted/$(@($shortVpcfs).Count) soundevents=$sndEventCount ($sndExtractedFiles/$(@($shortSnd).Count) files) vmat=$vmatExtracted/$(@($shortVmat).Count) pano_hud=$panoExtracted/$panoMatchedCount items=$itemsCount portraits=$portraitsCount"
Write-Output "  errors: missing_tool=$($errorBreakdown.missing_tool) missing_in_vpk=$($errorBreakdown.missing_in_vpk) game_context=$($errorBreakdown.game_context_error) tool_err=$($errorBreakdown.tool_error) parse_failed=$($errorBreakdown.parse_failed) partial_empty=$($errorBreakdown.partial_empty) rerl_only=$($errorBreakdown.parsed_rerl_only)"
Write-Output "  sanitizer=PASS"
exit 0
