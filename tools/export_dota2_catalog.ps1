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
    Destination directory for the 7 lightweight metadata files.
    Default: <RepoRoot>\docs\reference\dota2\catalog\auto (gitignored).
.PARAMETER FilterManifest
    Path to filter_manifest.json.
    Default: <RepoRoot>\docs\reference\dota2\catalog\filter_manifest.json
.PARAMETER S2VCli
    Optional path to Source2Viewer-CLI.exe / Decompiler.exe.
    If omitted, checks PATH and falls back to <DotaRoot>\game\bin\win64\resourceinfo.exe.
.PARAMETER CheckFreshnessOnly
    Compares local game\dota\steam.inf and filter_manifest.json SHA-256 against
    existing <OutDir>\export_meta.json. Exits 0 if fresh, 2 if stale, 1 on error.
.PARAMETER WhatIf
    Validates paths, tools, steam.inf, and filter_manifest.json without writing files.
#>
param(
    [string]$DotaRoot = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta",
    [string]$OutDir = "",
    [string]$FilterManifest = "",
    [string]$S2VCli = "",
    [switch]$CheckFreshnessOnly,
    [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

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
    "portraits_base.json"
)
$DisallowedExtensions = @(
    ".vpk", ".vmdl", ".vmdl_c", ".vpcf", ".vpcf_c",
    ".vsnd", ".vsnd_c", ".vsndevts", ".vsndevts_c",
    ".vtex", ".vtex_c", ".vmat", ".vmat_c",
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

function Assert-OutputSanitized([string]$TargetDir) {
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
    if ($violations.Count -gt 0) {
        $msg = "SAFETY SANITIZER FAILED in '$TargetDir':`n" + ($violations -join "`n")
        throw $msg
    }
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
    $resInfoCandidate = Join-Path $Root "game\bin\win64\resourceinfo.exe"
    $resInfoPath = if (Test-Path -LiteralPath $resInfoCandidate -PathType Leaf) { $resInfoCandidate } else { $null }
    return [ordered]@{
        s2v_cli      = $s2vPath
        resourceinfo = $resInfoPath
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
    foreach ($h in @($FilterObj.heroes)) { if ($h) { [void]$heroSet.Add([string]$h) } }
    foreach ($h in @($FilterObj.deferred_heroes)) { if ($h) { [void]$heroSet.Add([string]$h) } }
    foreach ($bh in @($FilterObj.boss_hero_refs)) {
        if ($bh) {
            $s = [string]$bh
            [void]$heroSet.Add($s)
            if (-not $s.StartsWith("npc_dota_hero_")) { [void]$heroSet.Add("npc_dota_hero_" + $s) }
        }
    }
    $tagList = @($FilterObj.cosmetic_tags | ForEach-Object { ([string]$_).ToLowerInvariant() } | Where-Object { $_ -ne "" })
    $shortModels = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($m in @($FilterObj.shortlist.vmdl)) {
        if ($m) { [void]$shortModels.Add((Normalize-AssetPath ([string]$m))) }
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
    foreach ($m in @($FilterObj.shortlist.vmdl)) {
        if ($m) { [void]$shortModels.Add((Normalize-AssetPath ([string]$m))) }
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

# Resilient parsers for decompiled KV3 / resourceinfo text dumps
function Parse-VmdlText([string]$Text, [string]$SourceTag) {
    $bMin = $null; $bMax = $null
    if ($Text -match 'm_vMinBounds\s*=\s*\[\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)') {
        $bMin = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    } elseif ($Text -match 'Mins\s*[\(:]?\s*([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)') {
        $bMin = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    }
    if ($Text -match 'm_vMaxBounds\s*=\s*\[\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)\s*,\s*([-\d\.eE\+]+)') {
        $bMax = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    } elseif ($Text -match 'Maxs\s*[\(:]?\s*([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)[,\s]+([-\d\.eE\+]+)') {
        $bMax = @([double]::Parse($Matches[1], $inv), [double]::Parse($Matches[2], $inv), [double]::Parse($Matches[3], $inv))
    }

    $attachments = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($m in [regex]::Matches($Text, 'm_name\s*=\s*"([^"]+)"[^\r\n]{0,80}(?:attach|hitloc|mouth|hand|head|eye|weapon|origin)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)) {
        [void]$attachments.Add($m.Groups[1].Value)
    }
    foreach ($m in [regex]::Matches($Text, '(?im)^\s*attachment\s+"?([A-Za-z0-9_]+)"?')) {
        [void]$attachments.Add($m.Groups[1].Value)
    }

    $sequences = New-Object System.Collections.Generic.List[object]
    foreach ($m in [regex]::Matches($Text, '(?is)(?:m_sName|name)\s*=\s*"([^"]+)"(.{0,500}?)(?=(?:m_sName\s*=|$))')) {
        $seqName = $m.Groups[1].Value
        $chunk = $m.Groups[2].Value
        if ($chunk -notmatch 'fps|m_flFPS|ACT_|m_bLooping|m_nNumFrames') { continue }
        $act = $null
        if ($chunk -match '(ACT_[A-Z0-9_]+)') { $act = $Matches[1] }
        $fps = $null
        if ($chunk -match '(?:fps|m_flFPS)\s*=\s*([-\d\.]+)') { $fps = [double]::Parse($Matches[1], $inv) }
        $frames = $null
        if ($chunk -match '(?:m_nNumFrames|num_frames|frame_count)\s*=\s*(\d+)') { $frames = [int]$Matches[1] }
        $dur = if ($null -ne $fps -and $fps -gt 0 -and $null -ne $frames) { [Math]::Round($frames / $fps, 4) } else { $null }
        $loop = ($chunk -match 'm_bLooping\s*=\s*true')
        $evts = @([regex]::Matches($chunk, 'm_sEvent\s*=\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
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

    $skins = @([regex]::Matches($Text, '(?im)(?:skin_group|m_sSkinName)\s*=\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $bodygroups = @([regex]::Matches($Text, '(?im)(?:m_meshGroupName|body_group)\s*=\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)

    return [ordered]@{
        bounds_min        = $bMin
        bounds_max        = $bMax
        attachments       = @($attachments | Sort-Object)
        sequences         = @($sequences)
        skins             = $skins
        bodygroups        = $bodygroups
        extraction_status = if ($null -ne $bMin -or $sequences.Count -gt 0 -or $attachments.Count -gt 0) { "PARSED" } else { "PARTIAL_EMPTY" }
        source            = $SourceTag
    }
}

function Parse-VpcfText([string]$Text, [string]$SourceTag) {
    $cps = New-Object 'System.Collections.Generic.HashSet[int]'
    foreach ($m in [regex]::Matches($Text, '(?:m_nControlPoint|m_nCP|m_iControlPoint|m_nOutputCP|m_nInputCP|m_nCPInput|m_nPositionCP|ControlPoint)\s*=\s*(\d+)')) {
        [void]$cps.Add([int]$Matches[1])
    }
    $children = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($m in [regex]::Matches($Text, 'm_ChildRef\s*=\s*(?:resource(?:_name)?:\s*)?"([^"]+\.vpcf)"')) {
        [void]$children.Add((Normalize-AssetPath $m.Groups[1].Value))
    }
    $rerl = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($m in [regex]::Matches($Text, 'resource(?:_name)?:\s*"([^"]+)"')) {
        [void]$rerl.Add((Normalize-AssetPath $m.Groups[1].Value))
    }
    foreach ($m in [regex]::Matches($Text, '(?i)(?:particles|models|materials|soundevents)/[a-z0-9_/\-\.]+\.(?:vpcf|vmdl|vmat|vtex|vsndevts)')) {
        [void]$rerl.Add((Normalize-AssetPath $m.Value))
    }
    $hasContinuous = ($Text -match 'C_OP_ContinuousEmitter')
    $hasPositiveDur = ($Text -match 'm_flEmissionDuration\s*=\s*(?:[1-9]\d*(?:\.\d+)?|0\.\d*[1-9]\d*)')
    $infHint = ($hasContinuous -and -not $hasPositiveDur)

    return [ordered]@{
        control_points_used   = @($cps | Sort-Object)
        children              = @($children | Sort-Object)
        rerl_deps             = @($rerl | Sort-Object)
        infinite_emitter_hint = $infHint
        extraction_status     = if ($cps.Count -gt 0 -or $children.Count -gt 0 -or $rerl.Count -gt 0) { "PARSED" } else { "PARTIAL_EMPTY" }
        source                = $SourceTag
    }
}

function Parse-SoundEventsText([string]$Text, [string]$SourceFile, [hashtable]$OutIndex) {
    $isKv3 = ($Text -match '(?i)<!--\s*kv3\b')
    $lines = $Text -split '\r?\n'
    $depth = 0
    $eventName = $null
    $eventDepth = -1
    $eventType = $null
    $mixerGroup = $null
    $vsndCount = 0
    $loopProp = $false
    $vsndHitLoop = $false
    $pendingKey = $null
    $kv1Wrapped = $false

    foreach ($rawLine in $lines) {
        $line = $rawLine.Trim()
        if ($line -eq "" -or $line.StartsWith("//") -or $line.StartsWith("<!--")) { continue }

        # KV3 inline: key = { or "key" = {
        if ($line -match '^"?([^"=\s]+)"?\s*=\s*\{\s*$') {
            $depth++
            $key = $Matches[1]
            $targetEventDepth = if ($isKv3) { 2 } else { 1 }
            if ($depth -eq $targetEventDepth -and -not $eventName) {
                $eventName = $key; $eventDepth = $depth
                $eventType = $null; $mixerGroup = $null; $vsndCount = 0; $loopProp = $false; $vsndHitLoop = $false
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
                    $eventType = $null; $mixerGroup = $null; $vsndCount = 0; $loopProp = $false; $vsndHitLoop = $false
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
                $OutIndex[$eventName] = [ordered]@{
                    file         = $SourceFile
                    type         = $eventType
                    is_loop_hint = [bool]$isLoop
                    vsnd_count   = $vsndCount
                    mixer_group  = $mixerGroup
                }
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
            } elseif ($line -match '(?i)(?:^mixgroup\s*=\s*"([^"]+)"|^"mixgroup"\s+"([^"]+)")') {
                $mixerGroup = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
            } elseif ($line -match '(?i)(?:loop|is_looping)\s*[= ]\s*"?(?:1|true)"?') {
                $loopProp = $true
            }
            if ($line -match '(?i)\.vsnd') {
                $vsndCount += ([regex]::Matches($line, '(?i)\.vsnd\b')).Count
                if ($line -match '(?i)(?:_lp\.vsnd|loop.*\.vsnd)') { $vsndHitLoop = $true }
            }
        } elseif ($line -match '^"([^"]+)"\s*$') {
            $pendingKey = $Matches[1]
        }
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
$tools = Find-Tools -Root $DotaRoot -ExplicitS2V $S2VCli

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
    if ([string]$meta.filter_manifest_sha256 -ne [string]$filterSha256) {
        $reasons.Add("filter_manifest_sha256 changed ($($meta.filter_manifest_sha256) != $filterSha256)")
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
if ($WhatIf) {
    Write-Output "=== export_dota2_catalog.ps1 -WhatIf ==="
    Write-Output "DotaRoot:           $DotaRoot (exists=$(Test-Path -LiteralPath $DotaRoot))"
    Write-Output "steam.inf:          $steamInfPath (exists=$($null -ne $steamInfo))"
    if ($null -ne $steamInfo) {
        Write-Output "  patch=$($steamInfo.patch_version) client=$($steamInfo.client_version) server=$($steamInfo.server_version) app_id=$($steamInfo.app_id)"
    }
    Write-Output "pak01_dir.vpk:      $pakDirPath (exists=$(Test-Path -LiteralPath $pakDirPath))"
    Write-Output "FilterManifest:     $FilterManifest (sha256=$filterSha256)"
    Write-Output "  heroes=$($filterObj.heroes.Count) deferred=$($filterObj.deferred_heroes.Count) boss_units=$($filterObj.boss_units.Count)"
    Write-Output "  shortlist: vmdl=$($filterObj.shortlist.vmdl.Count) vpcf=$($filterObj.shortlist.vpcf.Count) vsndevts=$($filterObj.shortlist.vsndevts.Count)"
    Write-Output "OutDir:             $OutDir"
    Write-Output "Source2Viewer-CLI:  $(if ($tools.s2v_cli) { $tools.s2v_cli } else { '(not found)' })"
    Write-Output "resourceinfo.exe:   $(if ($tools.resourceinfo) { $tools.resourceinfo } else { '(not found)' })"
    Write-Output "Loose items_game:   $(Test-Path -LiteralPath (Join-Path $DotaRoot 'game\dota\scripts\items\items_game.txt'))"
    Write-Output "Loose portraits:    $(Test-Path -LiteralPath (Join-Path $DotaRoot 'game\dota\scripts\npc\portraits.txt'))"
    Write-Output "Mode: WhatIf complete (no files written)."
    exit 0
}

# ==============================================================================
# 4. Full Export (writes strictly 7 lightweight metadata files into -OutDir)
# ==============================================================================
if ($null -eq $steamInfo) {
    throw "steam.inf not found at '$steamInfPath'. Pass a valid -DotaRoot."
}

if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

$warnings = New-Object System.Collections.Generic.List[string]
$stageDir = Join-Path ([System.IO.Path]::GetTempPath()) ("wc_catalog_stage_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null

$caps = [ordered]@{}
$pakSha256 = $null
$vpkPathsList = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$vpkEntryMap = @{}
$vpkVersion = 0
$vpkTreeSize = [uint32]0
$vpkReaderUsed = "none"

try {
    # --- 4a. Read pak01_dir.vpk index ---
    if (Test-Path -LiteralPath $pakDirPath -PathType Leaf) {
        $pakSha256 = (Get-FileHash -LiteralPath $pakDirPath -Algorithm SHA256).Hash.ToUpperInvariant()
        Ensure-VpkReaderType
        $wantedExt = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($e in @("vmdl", "vmdl_c", "vpcf", "vpcf_c", "vsndevts", "vsndevts_c")) { [void]$wantedExt.Add($e) }
        $wantedExact = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        [void]$wantedExact.Add("scripts/items/items_game.txt")
        [void]$wantedExact.Add("scripts/npc/portraits.txt")

        $entries = [WinterCoop.VpkV2Reader]::ReadDirectory($pakDirPath, $wantedExt, $wantedExact, [ref]$vpkTreeSize, [ref]$vpkVersion)
        $vpkReaderUsed = "native_ps_vpk_v${vpkVersion}"
        foreach ($ent in $entries) {
            $norm = Normalize-AssetPath $ent.FullPath
            $vpkEntryMap[$norm] = $ent
            if ($ent.Extension -in @("vmdl", "vmdl_c", "vpcf", "vpcf_c", "vsndevts", "vsndevts_c")) {
                [void]$vpkPathsList.Add($norm)
            }
        }
        $caps["vpk_paths"] = [ordered]@{
            status = "FULL"
            method = $vpkReaderUsed
            notes  = "Parsed $($entries.Count) matching entries from pak01_dir.vpk (normalized, _c stripped)."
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

    $vpkVmdlCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vmdl") }).Count
    $vpkVpcfCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vpcf") }).Count
    $vpkVsndCount = @($sortedVpkPaths | Where-Object { $_.EndsWith(".vsndevts") }).Count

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
            try {
                & $tools.s2v_cli -i $pakDirPath --vpk_filepath $RelPath -o $tmpDir | Out-Null
                $found = Get-ChildItem -LiteralPath $tmpDir -Recurse -File | Select-Object -First 1
                if ($found) {
                    return [ordered]@{ path = $found.FullName; method = "Source2Viewer-CLI" }
                }
            } catch {
                $warnings.Add("S2V CLI extraction failed for '$RelPath': $($_.Exception.Message)")
            }
        }
        return $null
    }

    # --- 4b. items_subset.json ---
    $itemsSrc = Get-TextSource "scripts/items/items_game.txt"
    $itemsEntries = @()
    if ($null -ne $itemsSrc) {
        $itemsEntries = Parse-ItemsGameSubset -ItemsGamePath $itemsSrc.path -FilterObj $filterObj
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
    $itemsPayload = [ordered]@{
        schema_version = "1.0.0"
        count          = $itemsEntries.Count
        entries        = @($itemsEntries)
    }
    Write-Utf8NoBom (Join-Path $OutDir "items_subset.json") (($itemsPayload | ConvertTo-Json -Depth 8) + "`n")

    # --- 4c. portraits_base.json ---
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
    $portraitsPayload = [ordered]@{
        schema_version = "1.0.0"
        count          = $portraitEntries.Count
        entries        = $portraitEntries
    }
    Write-Utf8NoBom (Join-Path $OutDir "portraits_base.json") (($portraitsPayload | ConvertTo-Json -Depth 8) + "`n")

    # Helper to decompile/inspect a compiled resource (*_c) via S2V CLI or resourceinfo.exe
    function Inspect-CompiledResource([string]$NormAssetPath) {
        $compiledNorm = $NormAssetPath + "_c"
        if (-not $vpkEntryMap.ContainsKey($compiledNorm) -and -not $vpkEntryMap.ContainsKey($NormAssetPath)) {
            return [ordered]@{ ok = $false; source = "missing_in_vpk"; text = $null }
        }
        $key = if ($vpkEntryMap.ContainsKey($compiledNorm)) { $compiledNorm } else { $NormAssetPath }

        if ($tools.s2v_cli) {
            $tmpDir = Join-Path $stageDir ("res_" + [Guid]::NewGuid().ToString("N"))
            New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
            try {
                & $tools.s2v_cli -i $pakDirPath --vpk_filepath $key -o $tmpDir -d 2>$null | Out-Null
                $outFile = Get-ChildItem -LiteralPath $tmpDir -Recurse -File | Select-Object -First 1
                if ($outFile) {
                    $txt = [System.IO.File]::ReadAllText($outFile.FullName, [System.Text.Encoding]::UTF8)
                    return [ordered]@{ ok = $true; source = "Source2Viewer-CLI"; text = $txt }
                }
            } catch {
                # Fall through to resourceinfo.exe
            } finally {
                Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        if ($tools.resourceinfo) {
            $tmpBin = Join-Path $stageDir ("ri_" + [Guid]::NewGuid().ToString("N") + [System.IO.Path]::GetExtension($key))
            try {
                $bytes = [WinterCoop.VpkV2Reader]::ExtractEntry($pakDirPath, $vpkVersion, $vpkTreeSize, $vpkEntryMap[$key])
                [System.IO.File]::WriteAllBytes($tmpBin, $bytes)
                $output = & $tools.resourceinfo -i $tmpBin 2>&1
                if ($LASTEXITCODE -eq 0 -and $output) {
                    return [ordered]@{ ok = $true; source = "resourceinfo.exe"; text = ($output -join "`n") }
                }
            } catch {
                return [ordered]@{ ok = $false; source = "resourceinfo_error"; text = $null }
            } finally {
                Remove-Item -LiteralPath $tmpBin -Force -ErrorAction SilentlyContinue
            }
        }

        return [ordered]@{ ok = $false; source = "no_decompiler_tool"; text = $null }
    }

    # --- 4d. vmdl_meta.json ---
    $vmdlEntries = [ordered]@{}
    $vmdlExtracted = 0
    $vmdlSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $shortVmdls = @($filterObj.shortlist.vmdl | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
    foreach ($mp in $shortVmdls) {
        if (-not $tools.s2v_cli -and -not $tools.resourceinfo) {
            $vmdlEntries[$mp] = [ordered]@{
                bounds_min        = $null
                bounds_max        = $null
                attachments       = @()
                sequences         = @()
                skins             = @()
                bodygroups        = @()
                extraction_status = "UNAVAILABLE"
                source            = "no_decompiler_tool"
            }
            continue
        }
        $insp = Inspect-CompiledResource $mp
        if ($insp.ok) {
            $parsed = Parse-VmdlText -Text $insp.text -SourceTag $insp.source
            $vmdlEntries[$mp] = $parsed
            [void]$vmdlSources.Add($insp.source)
            if ($parsed.extraction_status -eq "PARSED") { $vmdlExtracted++ }
        } else {
            $vmdlEntries[$mp] = [ordered]@{
                bounds_min        = $null
                bounds_max        = $null
                attachments       = @()
                sequences         = @()
                skins             = @()
                bodygroups        = @()
                extraction_status = "UNAVAILABLE"
                source            = $insp.source
            }
        }
    }
    $caps["vmdl_meta"] = [ordered]@{
        status = if ($vmdlExtracted -eq $shortVmdls.Count -and $shortVmdls.Count -gt 0) { "FULL" } elseif ($vmdlExtracted -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
        method = if ($vmdlSources.Count -gt 0) { ($vmdlSources -join "+") } else { "none" }
        notes  = "Parsed $vmdlExtracted/$($shortVmdls.Count) shortlist VMDLs. resourceinfo.exe output varies by engine build; prefer Source2Viewer-CLI for full sequence/activity extraction."
    }
    $vmdlPayload = [ordered]@{
        schema_version = "1.0.0"
        shortlist_count = $shortVmdls.Count
        extracted_count = $vmdlExtracted
        entries        = $vmdlEntries
    }
    Write-Utf8NoBom (Join-Path $OutDir "vmdl_meta.json") (($vmdlPayload | ConvertTo-Json -Depth 10) + "`n")

    # --- 4e. vpcf_raw_meta.json ---
    $vpcfEntries = [ordered]@{}
    $vpcfExtracted = 0
    $vpcfSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $shortVpcfs = @($filterObj.shortlist.vpcf | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
    foreach ($pp in $shortVpcfs) {
        if (-not $tools.s2v_cli -and -not $tools.resourceinfo) {
            $vpcfEntries[$pp] = [ordered]@{
                control_points_used   = @()
                children              = @()
                rerl_deps             = @()
                infinite_emitter_hint = $null
                extraction_status     = "UNAVAILABLE"
                source                = "no_decompiler_tool"
            }
            continue
        }
        $insp = Inspect-CompiledResource $pp
        if ($insp.ok) {
            $parsed = Parse-VpcfText -Text $insp.text -SourceTag $insp.source
            $vpcfEntries[$pp] = $parsed
            [void]$vpcfSources.Add($insp.source)
            if ($parsed.extraction_status -eq "PARSED") { $vpcfExtracted++ }
        } else {
            $vpcfEntries[$pp] = [ordered]@{
                control_points_used   = @()
                children              = @()
                rerl_deps             = @()
                infinite_emitter_hint = $null
                extraction_status     = "UNAVAILABLE"
                source                = $insp.source
            }
        }
    }
    $caps["vpcf_raw_meta"] = [ordered]@{
        status = if ($vpcfExtracted -eq $shortVpcfs.Count -and $shortVpcfs.Count -gt 0) { "FULL" } elseif ($vpcfExtracted -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
        method = if ($vpcfSources.Count -gt 0) { ($vpcfSources -join "+") } else { "none" }
        notes  = "Parsed $vpcfExtracted/$($shortVpcfs.Count) shortlist VPCFs. infinite_emitter_hint is a static heuristic only."
    }
    $vpcfPayload = [ordered]@{
        schema_version  = "1.0.0"
        shortlist_count = $shortVpcfs.Count
        extracted_count = $vpcfExtracted
        entries         = $vpcfEntries
    }
    Write-Utf8NoBom (Join-Path $OutDir "vpcf_raw_meta.json") (($vpcfPayload | ConvertTo-Json -Depth 10) + "`n")

    # --- 4f. soundevents_index.json ---
    $sndIndex = @{}
    $sndExtractedFiles = 0
    $sndSources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $shortSnd = @($filterObj.shortlist.vsndevts | ForEach-Object { Normalize-AssetPath ([string]$_) } | Sort-Object -Unique)
    foreach ($sf in $shortSnd) {
        $loose = Join-Path $DotaRoot ("game\dota\" + $sf.Replace('/', '\'))
        if (Test-Path -LiteralPath $loose -PathType Leaf) {
            $txt = [System.IO.File]::ReadAllText($loose, [System.Text.Encoding]::UTF8)
            Parse-SoundEventsText -Text $txt -SourceFile $sf -OutIndex $sndIndex
            $sndExtractedFiles++
            [void]$sndSources.Add("loose_file")
            continue
        }
        if ($tools.s2v_cli -or $tools.resourceinfo) {
            $insp = Inspect-CompiledResource $sf
            if ($insp.ok) {
                Parse-SoundEventsText -Text $insp.text -SourceFile $sf -OutIndex $sndIndex
                $sndExtractedFiles++
                [void]$sndSources.Add($insp.source)
            }
        }
    }
    $sortedSnd = [ordered]@{}
    foreach ($ek in ($sndIndex.Keys | Sort-Object)) { $sortedSnd[$ek] = $sndIndex[$ek] }
    $caps["soundevents_index"] = [ordered]@{
        status = if ($sndExtractedFiles -eq $shortSnd.Count -and $shortSnd.Count -gt 0) { "FULL" } elseif ($sndExtractedFiles -gt 0) { "PARTIAL" } else { "UNAVAILABLE" }
        method = if ($sndSources.Count -gt 0) { ($sndSources -join "+") } else { "none" }
        notes  = "Parsed $($sortedSnd.Count) events from $sndExtractedFiles/$($shortSnd.Count) shortlist .vsndevts files. is_loop_hint is a heuristic only."
    }
    $sndPayload = [ordered]@{
        schema_version        = "1.0.0"
        shortlist_files_count = $shortSnd.Count
        extracted_files_count = $sndExtractedFiles
        event_count           = $sortedSnd.Count
        entries               = $sortedSnd
    }
    Write-Utf8NoBom (Join-Path $OutDir "soundevents_index.json") (($sndPayload | ConvertTo-Json -Depth 8) + "`n")

    # --- 4g. export_meta.json ---
    $primaryTool = if ($tools.s2v_cli) { "Source2Viewer-CLI" } elseif ($tools.resourceinfo) { "resourceinfo.exe" } elseif ($vpkReaderUsed -ne "none") { $vpkReaderUsed } else { "text_only" }
    $metaPayload = [ordered]@{
        schema_version          = "1.0.0"
        patch_version           = $steamInfo.patch_version
        client_version          = $steamInfo.client_version
        server_version          = $steamInfo.server_version
        app_id                  = $steamInfo.app_id
        export_timestamp_utc    = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
        exporter_tool           = [ordered]@{
            name              = "tools/export_dota2_catalog.ps1"
            primary_tool      = $primaryTool
            s2v_cli_found     = ($null -ne $tools.s2v_cli)
            resourceinfo_found = ($null -ne $tools.resourceinfo)
            vpk_reader        = $vpkReaderUsed
        }
        pak01_dir_sha256        = $pakSha256
        filter_manifest_sha256  = $filterSha256
        counts                  = [ordered]@{
            vpk_paths_total        = $sortedVpkPaths.Count
            vpk_vmdl               = $vpkVmdlCount
            vpk_vpcf               = $vpkVpcfCount
            vpk_vsndevts           = $vpkVsndCount
            vmdl_shortlist         = $shortVmdls.Count
            vmdl_extracted         = $vmdlExtracted
            vpcf_shortlist         = $shortVpcfs.Count
            vpcf_extracted         = $vpcfExtracted
            soundevents_shortlist  = $shortSnd.Count
            soundevents_files_read = $sndExtractedFiles
            soundevents_events     = $sortedSnd.Count
            items_subset           = $itemsEntries.Count
            portraits_base         = $portraitEntries.Count
        }
        extraction_capabilities = $caps
        sanitizer_passed        = $true
        warnings                = @($warnings)
    }
    Write-Utf8NoBom (Join-Path $OutDir "export_meta.json") (($metaPayload | ConvertTo-Json -Depth 10) + "`n")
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
Write-Output "  vpk_paths=$($sortedVpkPaths.Count) vmdl=$vmdlExtracted/$($shortVmdls.Count) vpcf=$vpcfExtracted/$($shortVpcfs.Count) soundevents=$($sortedSnd.Count) items=$($itemsEntries.Count) portraits=$($portraitEntries.Count)"
Write-Output "  sanitizer=PASS"
exit 0
