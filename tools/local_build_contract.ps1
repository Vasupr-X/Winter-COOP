<#
.SYNOPSIS
    Shared strict derived-artifact catalog and Guard 2 provenance verifier.
.DESCRIPTION
    Dot-sourced by tools/build_local_artifacts.ps1, tools/process_handoff.ps1,
    and tools/install_local.ps1. Never classifies derived artifacts solely by
    file extension: every allowed derived output path (or strict 8-hex .vtex_c
    regex) is mapped explicitly to its exact reviewed source inputs and tool.
    Compatible with Windows PowerShell 5.1 (Set-StrictMode -Version Latest).
#>

Set-StrictMode -Version Latest

$script:WcAddonBase = "files-mentioned-by-the-user-dota/winter_coop"
$script:WcMapGenDir = "$script:WcAddonBase/map-generator"
$script:WcContentDir = "$script:WcAddonBase/content/dota_addons/winter_coop"
$script:WcGameDir = "$script:WcAddonBase/game/dota_addons/winter_coop"

$script:WcBuildJsInputs = @(
    "$script:WcMapGenDir/build.cjs",
    "$script:WcMapGenDir/mesh.txt",
    "$script:WcMapGenDir/mats.txt",
    "$script:WcMapGenDir/header.txt",
    "$script:WcMapGenDir/footer.txt",
    "$script:WcMapGenDir/global-light.txt",
    "$script:WcMapGenDir/dota-lighting.txt",
    "$script:WcMapGenDir/world-bounds.txt"
)

$script:WcAllowedBuildManifestKeys = @(
    "schema_version",
    "req_id",
    "reviewed_commit_sha",
    "reviewed_tree_sha",
    "geometry_profile",
    "source_hashes",
    "commands",
    "tool_versions",
    "allowed_outputs",
    "output_hashes",
    "deleted_obsolete_outputs",
    "verification_results",
    "diff_from_reviewed_tree",
    "reused_from",
    "created_utc"
)

$script:WcAllowedGeometryProfiles = @(
    "inner_3840",
    "inner_5280",
    "enlarged_9000",
    "current_6000"
)

function Test-ContractHasProperty($Obj, [string]$Name) {
    if ($null -eq $Obj) { return $false }
    return ($null -ne $Obj.PSObject.Properties[$Name])
}

function Test-ContractIsInteger($Val) {
    if ($null -eq $Val) { return $false }
    return (($Val -is [int]) -or ($Val -is [long]))
}

function ConvertTo-CanonicalRepoRelPath([string]$RawPath) {
    if ([string]::IsNullOrWhiteSpace($RawPath)) { return $null }
    if ($RawPath -match '[\x00-\x1f]') { return $null }
    $p = $RawPath.Replace('\', '/').Trim()
    while ($p.StartsWith("./", [System.StringComparison]::Ordinal)) {
        $p = $p.Substring(2)
    }
    if ($p.Length -eq 0) { return $null }
    if ($p.StartsWith("/", [System.StringComparison]::Ordinal)) { return $null }
    if ($p.Contains(":")) { return $null }
    if ($p.EndsWith("/", [System.StringComparison]::Ordinal)) { return $null }
    $segments = $p -split '/'
    foreach ($seg in $segments) {
        if ($seg.Length -eq 0 -or $seg -eq "." -or $seg -eq "..") { return $null }
    }
    return $p
}

function Test-ForbiddenDerivedPath([string]$CanonPath) {
    if ([string]::IsNullOrWhiteSpace($CanonPath)) { return $true }
    $lower = $CanonPath.ToLowerInvariant()
    if ($lower.EndsWith(".lua")) { return $true }
    if ($lower -match '(^|/)scripts/npc/') { return $true }
    if ($lower -match '(^|/)addoninfo\.txt$') { return $true }
    if ($lower -match '(^|/)resource/addon_russian\.txt$') { return $true }
    if ($lower.StartsWith("$script:WcContentDir/panorama/")) { return $true }
    if ($lower.StartsWith("$script:WcMapGenDir/")) { return $true }
    if ($lower.StartsWith("tools/")) { return $true }
    if ($lower.StartsWith("handoff/")) { return $true }
    if ($lower.StartsWith("docs/")) { return $true }
    if ($lower -eq ".gitattributes" -or $lower -eq ".gitignore") { return $true }
    return $false
}

function Get-DerivedArtifactCatalog {
    $frostSrc = @("$script:WcMapGenDir/frost.cjs")
    $overviewSrc = @("$script:WcMapGenDir/overview.cjs")
    $vpkImmutable = @($script:WcBuildJsInputs) + @("$script:WcMapGenDir/frost.cjs")

    return @(
        # --- Map-generator outputs (tool: node + map-generator/*.cjs) ---
        @{
            pattern = "$script:WcContentDir/maps/winter_coliseum.vmap"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/build.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = @($script:WcBuildJsInputs)
        },
        @{
            pattern = "$script:WcContentDir/materials/wc_frost/court.tga"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/frost.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = $frostSrc
        },
        @{
            pattern = "$script:WcContentDir/materials/wc_frost/court.vmat"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/frost.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = $frostSrc
        },
        @{
            pattern = "$script:WcContentDir/materials/overviews/winter_coliseum.tga"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/overview.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = $overviewSrc
        },
        @{
            pattern = "$script:WcContentDir/materials/overviews/winter_coliseum.vmat"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/overview.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = $overviewSrc
        },
        @{
            pattern = "$script:WcGameDir/resource/overviews/winter_coliseum.txt"
            is_regex = $false
            kind = "mapgen"
            tool = "node"
            generator = "$script:WcMapGenDir/overview.cjs"
            target = "map"
            obsolete_group = ""
            compile_inputs = @()
            immutable_source_inputs = $overviewSrc
        },
        # --- Workshop Tools compiled outputs (tool: resourcecompiler.exe) ---
        @{
            pattern = "$script:WcGameDir/maps/winter_coliseum.vpk"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = ""
            compile_inputs = @(
                "$script:WcContentDir/maps/winter_coliseum.vmap",
                "$script:WcContentDir/materials/wc_frost/court.vmat",
                "$script:WcContentDir/materials/wc_frost/court.tga"
            )
            immutable_source_inputs = $vpkImmutable
        },
        @{
            pattern = "$script:WcGameDir/materials/wc_frost/court.vmat_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = ""
            compile_inputs = @(
                "$script:WcContentDir/materials/wc_frost/court.vmat",
                "$script:WcContentDir/materials/wc_frost/court.tga"
            )
            immutable_source_inputs = $frostSrc
        },
        @{
            pattern = "^files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_tga_[0-9a-f]{8}\.vtex_c$"
            is_regex = $true
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = "wc_frost_court_vtex"
            compile_inputs = @("$script:WcContentDir/materials/wc_frost/court.tga")
            immutable_source_inputs = $frostSrc
        },
        @{
            pattern = "^files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/wc_frost/court_vmat_g_tspecular_[0-9a-f]{8}\.vtex_c$"
            is_regex = $true
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = "wc_frost_court_specular_vtex"
            compile_inputs = @("$script:WcContentDir/materials/wc_frost/court.vmat")
            immutable_source_inputs = $frostSrc
        },
        @{
            pattern = "$script:WcGameDir/materials/overviews/winter_coliseum.vmat_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = ""
            compile_inputs = @(
                "$script:WcContentDir/materials/overviews/winter_coliseum.vmat",
                "$script:WcContentDir/materials/overviews/winter_coliseum.tga"
            )
            immutable_source_inputs = $overviewSrc
        },
        @{
            pattern = "^files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/materials/overviews/winter_coliseum_tga_[0-9a-f]{8}\.vtex_c$"
            is_regex = $true
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "map"
            obsolete_group = "overview_winter_coliseum_vtex"
            compile_inputs = @("$script:WcContentDir/materials/overviews/winter_coliseum.tga")
            immutable_source_inputs = $overviewSrc
        },
        @{
            pattern = "$script:WcGameDir/panorama/layout/custom_game/custom_ui_manifest.vxml_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "panorama"
            obsolete_group = ""
            compile_inputs = @("$script:WcContentDir/panorama/layout/custom_game/custom_ui_manifest.xml")
            immutable_source_inputs = @("$script:WcContentDir/panorama/layout/custom_game/custom_ui_manifest.xml")
        },
        @{
            pattern = "$script:WcGameDir/panorama/layout/custom_game/winter.vxml_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "panorama"
            obsolete_group = ""
            compile_inputs = @("$script:WcContentDir/panorama/layout/custom_game/winter.xml")
            immutable_source_inputs = @("$script:WcContentDir/panorama/layout/custom_game/winter.xml")
        },
        @{
            pattern = "$script:WcGameDir/panorama/scripts/custom_game/winter.vjs_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "panorama"
            obsolete_group = ""
            compile_inputs = @("$script:WcContentDir/panorama/scripts/custom_game/winter.js")
            immutable_source_inputs = @("$script:WcContentDir/panorama/scripts/custom_game/winter.js")
        },
        @{
            pattern = "$script:WcGameDir/panorama/styles/custom_game/winter.vcss_c"
            is_regex = $false
            kind = "compiled"
            tool = "resourcecompiler.exe"
            generator = ""
            target = "panorama"
            obsolete_group = ""
            compile_inputs = @("$script:WcContentDir/panorama/styles/custom_game/winter.css")
            immutable_source_inputs = @("$script:WcContentDir/panorama/styles/custom_game/winter.css")
        }
    )
}

function Get-DerivedArtifactRule([string]$RelPath) {
    $canon = ConvertTo-CanonicalRepoRelPath $RelPath
    if ($null -eq $canon) { return $null }
    if (Test-ForbiddenDerivedPath $canon) { return $null }
    foreach ($rule in (Get-DerivedArtifactCatalog)) {
        if ([bool]$rule.is_regex) {
            if ($canon -cmatch [string]$rule.pattern) { return $rule }
        } else {
            if ([string]::Equals($canon, [string]$rule.pattern, [System.StringComparison]::Ordinal)) { return $rule }
        }
    }
    return $null
}

function Test-AllowedDerivedArtifactPath([string]$RelPath) {
    return ($null -ne (Get-DerivedArtifactRule $RelPath))
}

function Test-VmatHasSpecularEnabled([string]$VmatPath) {
    if (-not (Test-Path -LiteralPath $VmatPath -PathType Leaf)) { return $false }
    $raw = [System.IO.File]::ReadAllText($VmatPath, [System.Text.Encoding]::UTF8)
    $noBlock = [regex]::Replace($raw, '(?s)/\*.*?\*/', '')
    foreach ($rawLine in ($noBlock -split "`r?`n")) {
        $stripped = [regex]::Replace($rawLine, '//.*$', '').Trim()
        if ($stripped -match '^"?F_SPECULAR"?\s+"?1"?(\s|$)') {
            return $true
        }
    }
    return $false
}

function Get-ResourceInfoRerlVtexDeps([string]$ResourceInfoText, [string]$Label = "") {
    $ctx = if ([string]::IsNullOrWhiteSpace($Label)) { "<resource>" } else { $Label }
    if ([string]::IsNullOrWhiteSpace($ResourceInfoText)) {
        throw "RERL dependency check FAILED: resourceinfo output is empty for '$ctx'."
    }
    $knownBlockNames = 'RERL|RED2|REDI|DATA|ASEQ|AGRP|MDAT|CTRL|NTRO|MBUF|PHYS|ANIM|INSG|VBIB|SNAP'
    $extRefsHeaderPattern = '^\s*(?:={2,}|-{2,})\s*Resource\s+External\s+Refs\s*:?\s*(?:={2,}|-{2,})?\s*$'
    $valveNamedBlockHeaderPattern = '^\s*(?:={2,}|-{2,})\s*"?([A-Z][A-Z0-9_]{1,7})"?\s+[Bb]lock(?:\s*\([^)]*\))?\s*(?:={2,}|-{2,})?\s*$'
    $quotedBlockHeaderPattern = '^\s*(?:={2,}|-{2,})\s*Data\s+for\s+block\s+"([A-Z][A-Z0-9_]{1,7})"\s*(?:={2,}|-{2,})?\s*$'
    $headerPrefix = '(?:={2,}\s*|-{2,}\s*|Block\s*[:=]\s*)(?:(?:[A-Za-z0-9_]+\s+)?[Bb]lock\s*[:=]?\s*)?'
    $headerLinePattern = '^\s*' + $headerPrefix + '"?(' + $knownBlockNames + ')"?\b(?:\s*\([^)]*\))?(?:\s*[:=-]+\s*.*)?\s*$'
    $summaryBlockLinePattern = '^\s*--\s*Block(?:\s+\d+)?\s*:\s*[A-Z][A-Z0-9_]*\s+Size\s*:'
    $genericSectionHeaderPattern = '^\s*(?:(?:={2,}|-{2,})\s*.+?\s*(?:={2,}|-{2,})?\s*|Block\s*[:=]\s*\S.*)$'

    $extRefsColHeaderPattern = '^\s*Id\s*:\s*Resource\s+Name\s*:?\s*$'
    $refInfoListHeaderPattern = '^\s*ResourceRefInfoList\s*\(\s*(\d+)\s*\)\s*:\s*$'
    $quotedRefEntryPattern = '^\s*(?:0x)?([0-9a-fA-F]{16})\s*(?:->|=>|-|:|=)\s*"([^"\r\n]+)"\s*$'
    $tabularRefEntryPattern = '^\s*(?:\d+\s*:\s*)?(?:0x)?([0-9a-fA-F]{16})\s+([^\s"\r\n]+)\s*$'

    $activeSection = $null
    $sawExtRefs = $false
    $sawRerlBlock = $false
    $declaredRerlCount = $null
    $extRefs = New-Object System.Collections.Generic.List[object]
    $rerlBlockRefs = New-Object System.Collections.Generic.List[object]

    foreach ($rawLine in ($ResourceInfoText -split "`r?`n")) {
        $line = [string]$rawLine

        # Ignore block summary lines ("-- Block 0: RERL Size: 139 bytes +5b padding" or "-- Block: RERL Size: 256 ...")
        if ($line -cmatch $summaryBlockLinePattern) {
            $activeSection = $null
            continue
        }

        # Real Valve top-level "Resource External Refs" section header
        if ($line -imatch $extRefsHeaderPattern) {
            if ($sawExtRefs) {
                throw "RERL dependency check FAILED: duplicate Resource External Refs section in resourceinfo output for '$ctx'."
            }
            $sawExtRefs = $true
            $activeSection = "EXT_REFS"
            continue
        }

        # Real Valve block header: "--- RERL Block (ResourceExtRefList_t) ---", "--- RED2 Block (CResourceEditInfo) ---", etc.
        if ($line -cmatch $valveNamedBlockHeaderPattern) {
            $blkName = $Matches[1].ToUpperInvariant()
            if ($blkName -ceq "RERL") {
                if ($sawRerlBlock) {
                    throw "RERL dependency check FAILED: duplicate RERL block in resourceinfo output for '$ctx'."
                }
                $sawRerlBlock = $true
                $activeSection = "RERL_BLOCK"
            } else {
                $activeSection = $null
            }
            continue
        }

        # Quoted block header: '--- Data for block "RERL" ---' / '--- Data for block "XXXX" ---'
        if ($line -cmatch $quotedBlockHeaderPattern) {
            $blkName = $Matches[1].ToUpperInvariant()
            if ($blkName -ceq "RERL") {
                if ($sawRerlBlock) {
                    throw "RERL dependency check FAILED: duplicate RERL block in resourceinfo output for '$ctx'."
                }
                $sawRerlBlock = $true
                $activeSection = "RERL_BLOCK"
            } else {
                $activeSection = $null
            }
            continue
        }

        # Legacy / synthetic typed block header: "--- vmat block RERL (256 bytes) ---" / "Block: RERL"
        if ($line -cmatch $headerLinePattern) {
            $blkName = $Matches[1].ToUpperInvariant()
            if ($blkName -ceq "RERL") {
                if ($sawRerlBlock) {
                    throw "RERL dependency check FAILED: duplicate RERL block in resourceinfo output for '$ctx'."
                }
                $sawRerlBlock = $true
                $activeSection = "RERL_BLOCK"
            } else {
                $activeSection = $null
            }
            continue
        }

        # Any other section/block delimiter ("--- Resource Blocks: Count 4 ---", "--- Unknown ---", etc.) closes active RERL section
        if ($line -cmatch $genericSectionHeaderPattern) {
            $activeSection = $null
            continue
        }

        if ($null -eq $activeSection) { continue }
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        if ($activeSection -ceq "EXT_REFS") {
            if ($line -imatch $extRefsColHeaderPattern) { continue }
            if ($line -cmatch $tabularRefEntryPattern) {
                $idHex = $Matches[1].ToUpperInvariant()
                $rawPath = $Matches[2].Replace('\', '/').Trim()
                $extRefs.Add(@{ id = $idHex; path = $rawPath })
                continue
            }
            if ($line -cmatch $quotedRefEntryPattern) {
                $idHex = $Matches[1].ToUpperInvariant()
                $rawPath = $Matches[2].Replace('\', '/').Trim()
                $extRefs.Add(@{ id = $idHex; path = $rawPath })
                continue
            }
            throw "RERL dependency check FAILED: malformed entry in Resource External Refs for '$ctx': '$($line.Trim())'."
        }

        if ($activeSection -ceq "RERL_BLOCK") {
            if ($line -cmatch $refInfoListHeaderPattern) {
                $parsedDecl = [int]$Matches[1]
                if ($null -ne $declaredRerlCount) {
                    throw "RERL dependency check FAILED: duplicate ResourceRefInfoList header in RERL block for '$ctx'."
                }
                $declaredRerlCount = $parsedDecl
                continue
            }
            if ($line -cmatch $quotedRefEntryPattern) {
                $idHex = $Matches[1].ToUpperInvariant()
                $rawPath = $Matches[2].Replace('\', '/').Trim()
                $rerlBlockRefs.Add(@{ id = $idHex; path = $rawPath })
                continue
            }
            if ($line -cmatch $tabularRefEntryPattern) {
                $idHex = $Matches[1].ToUpperInvariant()
                $rawPath = $Matches[2].Replace('\', '/').Trim()
                $rerlBlockRefs.Add(@{ id = $idHex; path = $rawPath })
                continue
            }
            throw "RERL dependency check FAILED: malformed entry in RERL block for '$ctx': '$($line.Trim())'."
        }
    }

    if (-not $sawRerlBlock -and -not $sawExtRefs) {
        throw "RERL dependency check FAILED: no RERL block found in resourceinfo output for '$ctx'."
    }

    if ($sawRerlBlock -and $null -ne $declaredRerlCount -and $rerlBlockRefs.Count -ne $declaredRerlCount) {
        throw "RERL dependency check FAILED: RERL reference count mismatch for '$ctx' (declared=$declaredRerlCount, parsed=$($rerlBlockRefs.Count))."
    }

    if ($sawExtRefs -and $sawRerlBlock) {
        if ($extRefs.Count -ne $rerlBlockRefs.Count) {
            throw "RERL dependency check FAILED: reference count mismatch between Resource External Refs ($($extRefs.Count)) and RERL Block ($($rerlBlockRefs.Count)) for '$ctx'."
        }
        $extKeys = @($extRefs | ForEach-Object { "$($_.id)|$($_.path.ToLowerInvariant())" } | Sort-Object)
        $blkKeys = @($rerlBlockRefs | ForEach-Object { "$($_.id)|$($_.path.ToLowerInvariant())" } | Sort-Object)
        for ($i = 0; $i -lt $extKeys.Count; $i++) {
            if ($extKeys[$i] -cne $blkKeys[$i]) {
                throw "RERL dependency check FAILED: entry mismatch between Resource External Refs ('$($extKeys[$i])') and RERL Block ('$($blkKeys[$i])') for '$ctx'."
            }
        }
    }

    $authoritativeRefs = if ($sawRerlBlock) { $rerlBlockRefs } else { $extRefs }
    if ($authoritativeRefs.Count -eq 0) {
        throw "RERL dependency check FAILED: zero external references found in RERL for '$ctx'."
    }

    $deps = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($ref in $authoritativeRefs) {
        $p = ([string]$ref.path).Replace('\', '/').Trim()
        while ($p.StartsWith("./", [System.StringComparison]::Ordinal)) { $p = $p.Substring(2) }
        if ($p -imatch '^(materials/(?:wc_frost|overviews)/[a-z0-9_/\-\.]+\.vtex)(?:_c)?$') {
            $depPath = $Matches[1].ToLowerInvariant() + "_c"
            [void]$deps.Add($depPath)
        }
    }

    $sorted = New-Object System.Collections.Generic.List[string]
    foreach ($d in ($deps | Sort-Object)) {
        $sorted.Add([string]$d)
    }
    return ,$sorted.ToArray()
}

function Get-CompiledResourceBinaryRerlVtexDeps([string]$FilePath, [string]$Label = "") {
    $ctx = if ([string]::IsNullOrWhiteSpace($Label)) { $FilePath } else { $Label }
    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        throw "Binary RERL check FAILED: file not found '$ctx'."
    }
    $bytes = [System.IO.File]::ReadAllBytes($FilePath)
    if ($bytes.Length -lt 16) {
        throw "Binary RERL check FAILED: compiled resource '$ctx' is truncated ($($bytes.Length) bytes)."
    }
    $fileSize = [BitConverter]::ToUInt32($bytes, 0)
    $headerVer = [BitConverter]::ToUInt16($bytes, 4)
    $blockOff = [BitConverter]::ToUInt32($bytes, 8)
    $blockCnt = [BitConverter]::ToUInt32($bytes, 12)
    if ($headerVer -ne 12) {
        throw "Binary RERL check FAILED: unsupported Source 2 header version $headerVer in '$ctx' (expected 12)."
    }
    if ($fileSize -lt 16 -or $fileSize -gt [uint32]$bytes.Length) {
        throw "Binary RERL check FAILED: header fileSize ($fileSize) out of bounds for actual size ($($bytes.Length)) in '$ctx'."
    }
    $tableStart = 8L + [int64]$blockOff
    if ($blockCnt -eq 0 -or $blockCnt -gt 64 -or ($tableStart + ([int64]$blockCnt * 12L)) -gt [int64]$bytes.Length) {
        throw "Binary RERL check FAILED: invalid block directory (offset=$blockOff, count=$blockCnt) in '$ctx'."
    }

    $rerlAbsOff = -1L
    $rerlSize = 0L
    $rerlFoundCount = 0
    $dirEnd = $tableStart + ([int64]$blockCnt * 12L)
    for ($i = 0; $i -lt [int]$blockCnt; $i++) {
        $entryPos = [int]($tableStart + ($i * 12L))
        $fourCc = [System.Text.Encoding]::ASCII.GetString($bytes, $entryPos, 4)
        $relOff = [int64][BitConverter]::ToUInt32($bytes, $entryPos + 4)
        $sz = [int64][BitConverter]::ToUInt32($bytes, $entryPos + 8)
        if ($fourCc -ceq "RERL") {
            $rerlFoundCount++
            if ($rerlFoundCount -gt 1) {
                throw "Binary RERL check FAILED: duplicate RERL block directory entry in '$ctx'."
            }
            $rerlAbsOff = [int64]($entryPos + 4) + $relOff
            $rerlSize = $sz
        }
    }
    if ($rerlFoundCount -ne 1 -or $rerlAbsOff -lt $dirEnd -or $rerlSize -lt 8 -or ($rerlAbsOff + $rerlSize) -gt [int64]$fileSize) {
        throw "Binary RERL check FAILED: valid RERL block not found in compiled resource '$ctx'."
    }

    $arrRel = [int64][BitConverter]::ToUInt32($bytes, [int]$rerlAbsOff)
    $refCnt = [int64][BitConverter]::ToUInt32($bytes, [int]($rerlAbsOff + 4))
    $arrStart = $rerlAbsOff + $arrRel
    if ($refCnt -lt 0 -or $refCnt -gt 4096 -or $arrStart -lt ($rerlAbsOff + 8L) -or ($arrStart + ($refCnt * 16L)) -gt ($rerlAbsOff + $rerlSize)) {
        throw "Binary RERL check FAILED: corrupt RERL reference array (offset=$arrRel, count=$refCnt) in '$ctx'."
    }

    $deps = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    for ($j = 0; $j -lt [int]$refCnt; $j++) {
        $ep = [int]($arrStart + ($j * 16L))
        $strRel = [int64][BitConverter]::ToUInt32($bytes, $ep + 8)
        $strAbs = [int64]($ep + 8) + $strRel
        if ($strAbs -lt $rerlAbsOff -or $strAbs -ge ($rerlAbsOff + $rerlSize)) {
            throw "Binary RERL check FAILED: out-of-bounds RERL string offset at index $j in '$ctx'."
        }
        $end = [int]$strAbs
        $limit = [int]($rerlAbsOff + $rerlSize)
        while ($end -lt $limit -and $bytes[$end] -ne 0) { $end++ }
        if ($end -ge $limit) {
            throw "Binary RERL check FAILED: unterminated RERL string at index $j in '$ctx'."
        }
        $rawPath = [System.Text.Encoding]::UTF8.GetString($bytes, [int]$strAbs, $end - [int]$strAbs).Replace('\', '/').Trim()
        while ($rawPath.StartsWith("./", [System.StringComparison]::Ordinal)) { $rawPath = $rawPath.Substring(2) }
        if ($rawPath -imatch '^(materials/(?:wc_frost|overviews)/[a-z0-9_/\-\.]+\.vtex)(?:_c)?$') {
            $depPath = $Matches[1].ToLowerInvariant() + "_c"
            [void]$deps.Add($depPath)
        }
    }

    $sorted = New-Object System.Collections.Generic.List[string]
    foreach ($d in ($deps | Sort-Object)) {
        $sorted.Add([string]$d)
    }
    return ,$sorted.ToArray()
}

function Get-AllImmutableReviewedSourcePaths {
    $set = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($rule in (Get-DerivedArtifactCatalog)) {
        foreach ($src in @($rule.immutable_source_inputs)) {
            [void]$set.Add([string]$src)
        }
    }
    $list = @($set) | Sort-Object
    return ,$list
}

function Get-MapGenOutputPaths {
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($rule in (Get-DerivedArtifactCatalog)) {
        if ($rule.kind -ceq "mapgen") { $out.Add([string]$rule.pattern) }
    }
    return ,$out.ToArray()
}

function Quote-ContractArg([string]$Arg) {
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

function Invoke-ContractGitCapture([string]$RepoPath, [string[]]$GitArgs, [switch]$NoTrim) {
    $gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        return [ordered]@{ ok = $false; exit_code = -1; output = ""; stderr = "git not found" }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $gitCmd.Source
    $allArgs = @("-C", $RepoPath) + $GitArgs
    $psi.Arguments = ($allArgs | ForEach-Object { Quote-ContractArg ([string]$_) }) -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    $proc.WaitForExit()
    $rawOut = $stdoutTask.GetAwaiter().GetResult()
    $rawErr = $stderrTask.GetAwaiter().GetResult()
    return [ordered]@{
        ok = ($proc.ExitCode -eq 0)
        exit_code = $proc.ExitCode
        output = if ($NoTrim) { $rawOut } else { $rawOut.Trim() }
        stderr = $rawErr.Trim()
    }
}

function Get-FileSha256Hex([string]$AbsPath) {
    if (-not (Test-Path -LiteralPath $AbsPath -PathType Leaf)) {
        throw "File not found for SHA-256: $AbsPath"
    }
    return (Get-FileHash -LiteralPath $AbsPath -Algorithm SHA256).Hash.ToUpperInvariant()
}

function ConvertTo-RepoAbsPath([string]$RepoPath, [string]$CanonRelPath) {
    $normRoot = [System.IO.Path]::GetFullPath($RepoPath).TrimEnd('\', '/')
    $full = [System.IO.Path]::GetFullPath((Join-Path $normRoot ($CanonRelPath.Replace('/', '\'))))
    $prefix = $normRoot + "\"
    if (-not $full.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "SAFETY VIOLATION: Path escapes repository root: '$CanonRelPath'"
    }
    return $full
}

function Assert-LiveFileMatchesReviewedCommit([string]$RepoPath, [string]$ReviewedCommitSha, [string]$CanonRelPath) {
    $absPath = ConvertTo-RepoAbsPath $RepoPath $CanonRelPath
    if (-not (Test-Path -LiteralPath $absPath -PathType Leaf)) {
        throw "Guard 2 FAILED: Mandatory reviewed source file missing on disk: '$CanonRelPath'"
    }
    $blobOidRes = Invoke-ContractGitCapture $RepoPath @("rev-parse", "--verify", "${ReviewedCommitSha}:${CanonRelPath}")
    if (-not $blobOidRes.ok -or ($blobOidRes.output -cnotmatch '^[0-9a-fA-F]{40}$')) {
        throw "Guard 2 FAILED: Reviewed source file '$CanonRelPath' does not exist in reviewed commit '$ReviewedCommitSha'."
    }
    # Use --path so Git applies the repo's exact .gitattributes clean filter (e.g. * text=auto on Windows CRLF)
    $workOidRes = Invoke-ContractGitCapture $RepoPath @("hash-object", "--path=$CanonRelPath", "--", $absPath)
    if (-not $workOidRes.ok -or ($workOidRes.output -cnotmatch '^[0-9a-fA-F]{40}$')) {
        throw "Guard 2 FAILED: Could not hash live source file '$CanonRelPath': $($workOidRes.stderr)"
    }
    if (-not $workOidRes.output.Equals($blobOidRes.output, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Guard 2 FAILED: Reviewed source file '$CanonRelPath' differs from reviewed_commit_sha '$ReviewedCommitSha' (expected blob=$($blobOidRes.output), live=$($workOidRes.output))."
    }
}

function Get-GitStatusEntries([string]$RepoPath, [string[]]$ScopePaths, [switch]$IncludeIgnored) {
    $gitArgs = @("-c", "core.quotepath=false", "status", "--porcelain", "-uall")
    if ($IncludeIgnored) { $gitArgs += "--ignored" }
    if ($ScopePaths -and $ScopePaths.Count -gt 0) {
        $gitArgs += "--"
        $gitArgs += $ScopePaths
    }
    $res = Invoke-ContractGitCapture $RepoPath $gitArgs -NoTrim
    if (-not $res.ok) {
        throw "git status failed: $($res.stderr)"
    }
    $entries = New-Object System.Collections.Generic.List[object]
    if ([string]::IsNullOrEmpty($res.output)) { return ,$entries.ToArray() }
    foreach ($rawLine in ($res.output -split "`r?`n")) {
        if ($rawLine.Length -lt 4) { continue }
        $xy = $rawLine.Substring(0, 2)
        $rest = $rawLine.Substring(3)
        if ($rest -match '^(.+) -> (.+)$') {
            $oldP = ConvertTo-CanonicalRepoRelPath $Matches[1]
            $newP = ConvertTo-CanonicalRepoRelPath $Matches[2]
            if ($null -eq $oldP -or $null -eq $newP) {
                throw "Guard 2 FAILED: Invalid renamed path in git status: '$rawLine'"
            }
            $entries.Add(@{ code = $xy; status = "D"; path = $oldP; raw = $rawLine })
            $entries.Add(@{ code = $xy; status = "A"; path = $newP; raw = $rawLine })
        } else {
            $cp = ConvertTo-CanonicalRepoRelPath $rest
            if ($null -eq $cp) {
                throw "Guard 2 FAILED: Invalid path in git status: '$rawLine'"
            }
            $st = if ($xy -ceq "??") { "U" }
                  elseif ($xy -ceq "!!") { "I" }
                  elseif ($xy.Contains("D")) { "D" }
                  else { "M" }
            $entries.Add(@{ code = $xy; status = $st; path = $cp; raw = $rawLine })
        }
    }
    return ,$entries.ToArray()
}

function Get-GitDiffNameStatusEntries([string]$RepoPath, [string]$FromSha, [string]$ToRef, [string[]]$ScopePaths) {
    $gitArgs = @("-c", "core.quotepath=false", "diff", "--name-status", "${FromSha}..${ToRef}")
    if ($ScopePaths -and $ScopePaths.Count -gt 0) {
        $gitArgs += "--"
        $gitArgs += $ScopePaths
    }
    $res = Invoke-ContractGitCapture $RepoPath $gitArgs -NoTrim
    if (-not $res.ok) {
        throw "git diff --name-status failed: $($res.stderr)"
    }
    $entries = New-Object System.Collections.Generic.List[object]
    if ([string]::IsNullOrEmpty($res.output)) { return ,$entries.ToArray() }
    foreach ($rawLine in ($res.output -split "`r?`n")) {
        if ([string]::IsNullOrWhiteSpace($rawLine)) { continue }
        $cols = $rawLine -split "`t"
        if ($cols.Count -lt 2) {
            throw "Guard 2 FAILED: Unexpected git diff line: '$rawLine'"
        }
        $code = $cols[0]
        if (($code.StartsWith("R") -or $code.StartsWith("C")) -and $cols.Count -ge 3) {
            $oldP = ConvertTo-CanonicalRepoRelPath $cols[1]
            $newP = ConvertTo-CanonicalRepoRelPath $cols[2]
            if ($null -eq $oldP -or $null -eq $newP) {
                throw "Guard 2 FAILED: Invalid renamed/copied path in git diff: '$rawLine'"
            }
            if ($code.StartsWith("R")) {
                $entries.Add(@{ code = $code; status = "D"; path = $oldP; raw = $rawLine })
            }
            $entries.Add(@{ code = $code; status = "A"; path = $newP; raw = $rawLine })
        } else {
            $cp = ConvertTo-CanonicalRepoRelPath $cols[1]
            if ($null -eq $cp) {
                throw "Guard 2 FAILED: Invalid path in git diff: '$rawLine'"
            }
            $st = if ($code -ceq "D") { "D" } elseif ($code -ceq "A") { "A" } else { "M" }
            $entries.Add(@{ code = $code; status = $st; path = $cp; raw = $rawLine })
        }
    }
    return ,$entries.ToArray()
}

function Read-AndValidateBuildManifest(
    [string]$ManifestPath,
    [string]$ExpectedReqId,
    [string]$ExpectedReviewedCommitSha,
    [string]$ExpectedReviewedTreeSha,
    [string]$ExpectedProfile = "",
    [switch]$AllowSyntheticManifestForTest
) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw "Guard 2 FAILED: Build manifest file not found: $ManifestPath"
    }
    $rawBytes = [System.IO.File]::ReadAllBytes($ManifestPath)
    if ($rawBytes.Length -eq 0) {
        throw "Guard 2 FAILED: Build manifest is empty: $ManifestPath"
    }
    $shaObj = [System.Security.Cryptography.SHA256]::Create()
    try {
        $manifestSha256 = ([System.BitConverter]::ToString($shaObj.ComputeHash($rawBytes)).Replace("-", "")).ToUpperInvariant()
    } finally {
        $shaObj.Dispose()
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $bomOffset = if ($rawBytes.Length -ge 3 -and $rawBytes[0] -eq 0xEF -and $rawBytes[1] -eq 0xBB -and $rawBytes[2] -eq 0xBF) { 3 } else { 0 }
    $raw = $utf8NoBom.GetString($rawBytes, $bomOffset, $rawBytes.Length - $bomOffset)
    if ([string]::IsNullOrWhiteSpace($raw)) {
        throw "Guard 2 FAILED: Build manifest is empty: $ManifestPath"
    }
    $obj = $null
    try {
        $obj = $raw | ConvertFrom-Json
    } catch {
        throw "Guard 2 FAILED: Build manifest is not valid JSON ($ManifestPath): $($_.Exception.Message)"
    }
    if ($null -eq $obj -or -not ($obj -is [System.Management.Automation.PSCustomObject])) {
        throw "Guard 2 FAILED: Build manifest must be a JSON object: $ManifestPath"
    }

    foreach ($prop in $obj.PSObject.Properties) {
        if ($script:WcAllowedBuildManifestKeys -notcontains $prop.Name) {
            throw "Guard 2 FAILED: SECURITY VIOLATION: Disallowed/unknown key '$($prop.Name)' in build manifest JSON."
        }
    }

    if (-not (Test-ContractHasProperty $obj "schema_version") -or -not (Test-ContractIsInteger $obj.schema_version) -or ([int64]$obj.schema_version -ne 1L)) {
        throw "Guard 2 FAILED: Build manifest schema_version must be integer 1."
    }

    $mReqId = if (Test-ContractHasProperty $obj "req_id") { [string]$obj.req_id } else { "" }
    if ([string]::IsNullOrWhiteSpace($mReqId) -or $mReqId.Contains("..") -or ($mReqId -cnotmatch '^[a-zA-Z0-9._-]+$')) {
        throw "Guard 2 FAILED: Build manifest req_id '$mReqId' is invalid."
    }
    if (-not [string]::IsNullOrWhiteSpace($ExpectedReqId) -and $mReqId -cne $ExpectedReqId) {
        throw "Guard 2 FAILED: Build manifest req_id '$mReqId' does not match expected '$ExpectedReqId'."
    }

    $mCommit = if (Test-ContractHasProperty $obj "reviewed_commit_sha") { [string]$obj.reviewed_commit_sha } else { "" }
    $mTree = if (Test-ContractHasProperty $obj "reviewed_tree_sha") { [string]$obj.reviewed_tree_sha } else { "" }
    if ($mCommit -cnotmatch '^[0-9a-fA-F]{40}$' -or $mTree -cnotmatch '^[0-9a-fA-F]{40}$') {
        throw "Guard 2 FAILED: Build manifest reviewed_commit_sha/reviewed_tree_sha format invalid."
    }
    if (-not $mCommit.Equals($ExpectedReviewedCommitSha, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Guard 2 FAILED: Build manifest reviewed_commit_sha '$mCommit' does not match review '$ExpectedReviewedCommitSha'."
    }
    if (-not $mTree.Equals($ExpectedReviewedTreeSha, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Guard 2 FAILED: Build manifest reviewed_tree_sha '$mTree' does not match review '$ExpectedReviewedTreeSha'."
    }

    $mProfile = if ((Test-ContractHasProperty $obj "geometry_profile") -and ($obj.geometry_profile -is [string])) { [string]$obj.geometry_profile } else { "" }
    if ($script:WcAllowedGeometryProfiles -notcontains $mProfile) {
        throw "Guard 2 FAILED: Build manifest geometry_profile '$mProfile' is invalid (allowed: $($script:WcAllowedGeometryProfiles -join ', '))."
    }
    if (-not [string]::IsNullOrWhiteSpace($ExpectedProfile)) {
        if ($script:WcAllowedGeometryProfiles -notcontains $ExpectedProfile) {
            throw "Guard 2 FAILED: ExpectedProfile '$ExpectedProfile' is invalid (allowed: $($script:WcAllowedGeometryProfiles -join ', '))."
        }
        if ($mProfile -cne $ExpectedProfile) {
            throw "Guard 2 FAILED: Build manifest geometry_profile '$mProfile' does not match expected profile '$ExpectedProfile' (downgrade/mismatch blocked)."
        }
    }

    # Strict verification_results validation
    if (-not (Test-ContractHasProperty $obj "verification_results") -or $null -eq $obj.verification_results -or -not ($obj.verification_results -is [System.Management.Automation.PSCustomObject])) {
        throw "Guard 2 FAILED: Build manifest missing verification_results object."
    }
    $vr = $obj.verification_results
    $allowedVrKeys = @("pre_source_check", "post_source_check", "vmap_geometry", "compile_exit_codes")
    foreach ($vrProp in $vr.PSObject.Properties) {
        if ($allowedVrKeys -notcontains $vrProp.Name) {
            throw "Guard 2 FAILED: Disallowed/unknown key '$($vrProp.Name)' in verification_results."
        }
    }
    foreach ($vrKey in @("pre_source_check", "post_source_check", "vmap_geometry")) {
        if (-not (Test-ContractHasProperty $vr $vrKey) -or -not ($vr.$vrKey -is [string])) {
            throw "Guard 2 FAILED: Build manifest verification_results.$vrKey must be string 'PASS'."
        }
        $vrVal = [string]$vr.$vrKey
        if ($vrVal -cne "PASS") {
            throw "Guard 2 FAILED: Build manifest verification_results.$vrKey is '$vrVal' (must be 'PASS')."
        }
    }
    if (-not (Test-ContractHasProperty $vr "compile_exit_codes") -or $null -eq $vr.compile_exit_codes -or -not ($vr.compile_exit_codes -is [System.Management.Automation.PSCustomObject])) {
        throw "Guard 2 FAILED: Build manifest verification_results.compile_exit_codes must be a non-empty JSON object."
    }
    $compileCodeProps = @($vr.compile_exit_codes.PSObject.Properties)
    if ($compileCodeProps.Count -lt 1) {
        throw "Guard 2 FAILED: Build manifest verification_results.compile_exit_codes cannot be empty."
    }
    foreach ($cp in $compileCodeProps) {
        if ([string]::IsNullOrWhiteSpace($cp.Name)) {
            throw "Guard 2 FAILED: Build manifest verification_results.compile_exit_codes contains an empty key."
        }
        if (-not (Test-ContractIsInteger $cp.Value) -or ([int64]$cp.Value -ne 0L)) {
            $valType = if ($null -eq $cp.Value) { "null" } else { $cp.Value.GetType().Name }
            throw "Guard 2 FAILED: Build manifest verification_results.compile_exit_codes.'$($cp.Name)' must be integer 0 (got '$($cp.Value)' of type $valType)."
        }
    }

    # Parse source_hashes dictionary
    if (-not (Test-ContractHasProperty $obj "source_hashes") -or $null -eq $obj.source_hashes -or -not ($obj.source_hashes -is [System.Management.Automation.PSCustomObject])) {
        throw "Guard 2 FAILED: Build manifest missing source_hashes object."
    }
    $sourceHashes = @{}
    foreach ($sp in $obj.source_hashes.PSObject.Properties) {
        $canonSrc = ConvertTo-CanonicalRepoRelPath $sp.Name
        $sha = [string]$sp.Value
        if ($null -eq $canonSrc) {
            throw "Guard 2 FAILED: Invalid source_hashes path '$($sp.Name)'."
        }
        if ($sha -cnotmatch '^[0-9a-fA-F]{64}$') {
            throw "Guard 2 FAILED: Invalid SHA-256 for source '$canonSrc': '$sha'."
        }
        $sourceHashes[$canonSrc] = $sha.ToUpperInvariant()
    }

    # Parse allowed_outputs array
    if (-not (Test-ContractHasProperty $obj "allowed_outputs") -or $null -eq $obj.allowed_outputs) {
        throw "Guard 2 FAILED: Build manifest missing allowed_outputs array."
    }
    $allowedOutputs = New-Object System.Collections.Generic.List[string]
    $allowedOutSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($rawOut in @($obj.allowed_outputs)) {
        if (-not ($rawOut -is [string])) {
            throw "Guard 2 FAILED: Build manifest allowed_outputs entries must be strings."
        }
        $canonOut = ConvertTo-CanonicalRepoRelPath ([string]$rawOut)
        if ($null -eq $canonOut) {
            throw "Guard 2 FAILED: Invalid allowed_outputs path '$rawOut'."
        }
        if (-not (Test-AllowedDerivedArtifactPath $canonOut)) {
            throw "Guard 2 FAILED: Disallowed derived output path in manifest allowed_outputs: '$canonOut'."
        }
        if (-not $allowedOutSet.Add($canonOut)) {
            throw "Guard 2 FAILED: Duplicate path in manifest allowed_outputs: '$canonOut'."
        }
        $allowedOutputs.Add($canonOut)
    }
    if ($allowedOutputs.Count -eq 0) {
        throw "Guard 2 FAILED: Build manifest allowed_outputs cannot be empty."
    }

    # Parse output_hashes dictionary (must match allowed_outputs 1-to-1)
    if (-not (Test-ContractHasProperty $obj "output_hashes") -or $null -eq $obj.output_hashes) {
        throw "Guard 2 FAILED: Build manifest missing output_hashes object."
    }
    $outputHashes = @{}
    foreach ($op in $obj.output_hashes.PSObject.Properties) {
        $canonOutKey = ConvertTo-CanonicalRepoRelPath $op.Name
        $sha = [string]$op.Value
        if ($null -eq $canonOutKey) {
            throw "Guard 2 FAILED: Invalid output_hashes path '$($op.Name)'."
        }
        if (-not (Test-AllowedDerivedArtifactPath $canonOutKey)) {
            throw "Guard 2 FAILED: Disallowed derived output path in manifest output_hashes: '$canonOutKey'."
        }
        if (-not $allowedOutSet.Contains($canonOutKey)) {
            throw "Guard 2 FAILED: output_hashes contains '$canonOutKey' which is not declared in allowed_outputs."
        }
        if ($sha -cnotmatch '^[0-9a-fA-F]{64}$') {
            throw "Guard 2 FAILED: Invalid SHA-256 for output '$canonOutKey': '$sha'."
        }
        $outputHashes[$canonOutKey] = $sha.ToUpperInvariant()
    }
    foreach ($ao in $allowedOutputs) {
        if (-not $outputHashes.ContainsKey($ao)) {
            throw "Guard 2 FAILED: allowed_outputs entry '$ao' is missing from output_hashes."
        }
    }

    # Parse optional deleted_obsolete_outputs (strictly obsolete 8-hex .vtex_c with replacement in same group)
    $deletedObsolete = New-Object System.Collections.Generic.List[string]
    $deletedObsoleteSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    if ((Test-ContractHasProperty $obj "deleted_obsolete_outputs") -and $null -ne $obj.deleted_obsolete_outputs) {
        foreach ($rawDel in @($obj.deleted_obsolete_outputs)) {
            if (-not ($rawDel -is [string])) {
                throw "Guard 2 FAILED: deleted_obsolete_outputs entries must be strings."
            }
            $canonDel = ConvertTo-CanonicalRepoRelPath ([string]$rawDel)
            if ($null -eq $canonDel) {
                throw "Guard 2 FAILED: Invalid deleted_obsolete_outputs path '$rawDel'."
            }
            $delRule = Get-DerivedArtifactRule $canonDel
            if ($null -eq $delRule -or [string]::IsNullOrWhiteSpace([string]$delRule.obsolete_group)) {
                throw "Guard 2 FAILED: Only obsolete content-hashed .vtex_c files may appear in deleted_obsolete_outputs; rejected '$canonDel'."
            }
            $hasReplacement = $false
            foreach ($ao in $allowedOutputs) {
                $aoRule = Get-DerivedArtifactRule $ao
                if ($null -ne $aoRule -and ([string]$aoRule.obsolete_group -ceq [string]$delRule.obsolete_group) -and ($ao -cne $canonDel)) {
                    $hasReplacement = $true
                    break
                }
            }
            if (-not $hasReplacement) {
                throw "Guard 2 FAILED: Obsolete output '$canonDel' has no replacement in group '$($delRule.obsolete_group)' inside allowed_outputs."
            }
            if ($deletedObsoleteSet.Add($canonDel)) {
                $deletedObsolete.Add($canonDel)
            }
        }
    }

    # Validate required metadata fields exist with right types
    if (-not (Test-ContractHasProperty $obj "commands") -or $null -eq $obj.commands -or -not ($obj.commands -is [System.Array])) {
        throw "Guard 2 FAILED: Build manifest missing commands array."
    }
    $cmdList = @($obj.commands)
    if ($cmdList.Count -lt 1) {
        throw "Guard 2 FAILED: Build manifest commands array cannot be empty."
    }
    foreach ($cmd in $cmdList) {
        if (-not ($cmd -is [string]) -or [string]::IsNullOrWhiteSpace([string]$cmd)) {
            throw "Guard 2 FAILED: Build manifest commands entries must be non-empty strings."
        }
    }
    if (-not (Test-ContractHasProperty $obj "tool_versions") -or $null -eq $obj.tool_versions -or -not ($obj.tool_versions -is [System.Management.Automation.PSCustomObject])) {
        throw "Guard 2 FAILED: Build manifest missing tool_versions object."
    }
    $tvProps = @($obj.tool_versions.PSObject.Properties)
    if ($tvProps.Count -lt 1) {
        throw "Guard 2 FAILED: Build manifest tool_versions cannot be empty."
    }
    $syntheticUsed = $false
    foreach ($tvProp in $tvProps) {
        $tvVal = $tvProp.Value
        if ($null -eq $tvVal -or -not ($tvVal -is [System.Management.Automation.PSCustomObject])) {
            throw "Guard 2 FAILED: Build manifest tool_versions.$($tvProp.Name) must be an object."
        }
        if (-not (Test-ContractHasProperty $tvVal "synthetic") -or -not ($tvVal.synthetic -is [bool])) {
            throw "Guard 2 FAILED: Build manifest tool_versions.$($tvProp.Name).synthetic must be a boolean."
        }
        if ([bool]$tvVal.synthetic) {
            $syntheticUsed = $true
            if (-not $AllowSyntheticManifestForTest) {
                throw "Guard 2 FAILED: Build manifest tool_versions.$($tvProp.Name) has synthetic=true (rejected without -AllowSyntheticManifestForTest)."
            }
        }
    }
    $diffList = New-Object System.Collections.Generic.List[string]
    if (-not (Test-ContractHasProperty $obj "diff_from_reviewed_tree") -or $null -eq $obj.diff_from_reviewed_tree -or -not ($obj.diff_from_reviewed_tree -is [System.Array])) {
        throw "Guard 2 FAILED: Build manifest missing diff_from_reviewed_tree array."
    }
    foreach ($dp in @($obj.diff_from_reviewed_tree)) {
        if (-not ($dp -is [string])) {
            throw "Guard 2 FAILED: Build manifest diff_from_reviewed_tree entries must be strings."
        }
        $canonDp = ConvertTo-CanonicalRepoRelPath ([string]$dp)
        if ($null -eq $canonDp) {
            throw "Guard 2 FAILED: Invalid path in diff_from_reviewed_tree: '$dp'."
        }
        if (-not $allowedOutSet.Contains($canonDp) -and -not $deletedObsoleteSet.Contains($canonDp)) {
            throw "Guard 2 FAILED: diff_from_reviewed_tree contains undeclared path '$canonDp'."
        }
        $diffList.Add($canonDp)
    }
    $reusedFrom = $null
    if ((Test-ContractHasProperty $obj "reused_from") -and $null -ne $obj.reused_from) {
        if (-not ($obj.reused_from -is [System.Management.Automation.PSCustomObject])) {
            throw "Guard 2 FAILED: Build manifest reused_from must be a JSON object."
        }
        $allowedReusedKeys = @(
            "prior_req_id",
            "prior_reviewed_commit_sha",
            "prior_reviewed_tree_sha",
            "prior_manifest_sha256",
            "prior_created_utc"
        )
        foreach ($rk in $obj.reused_from.PSObject.Properties) {
            if ($allowedReusedKeys -notcontains $rk.Name) {
                throw "Guard 2 FAILED: Disallowed/unknown key '$($rk.Name)' in build manifest reused_from."
            }
        }
        foreach ($reqRk in $allowedReusedKeys) {
            if (-not (Test-ContractHasProperty $obj.reused_from $reqRk) -or -not ($obj.reused_from.$reqRk -is [string]) -or [string]::IsNullOrWhiteSpace([string]$obj.reused_from.$reqRk)) {
                throw "Guard 2 FAILED: Build manifest reused_from.$reqRk must be a non-empty string."
            }
        }
        $pReqId = [string]$obj.reused_from.prior_req_id
        $pCommit = ([string]$obj.reused_from.prior_reviewed_commit_sha).ToLowerInvariant()
        $pTree = ([string]$obj.reused_from.prior_reviewed_tree_sha).ToLowerInvariant()
        $pManSha = ([string]$obj.reused_from.prior_manifest_sha256).ToUpperInvariant()
        $pCreated = [string]$obj.reused_from.prior_created_utc
        if ($pReqId.Contains("..") -or ($pReqId -cnotmatch '^[a-zA-Z0-9._-]+$')) {
            throw "Guard 2 FAILED: Build manifest reused_from.prior_req_id '$pReqId' is invalid."
        }
        if ($pCommit -cnotmatch '^[0-9a-f]{40}$' -or $pTree -cnotmatch '^[0-9a-f]{40}$') {
            throw "Guard 2 FAILED: Build manifest reused_from commit/tree SHA format invalid."
        }
        if ($pManSha -cnotmatch '^[0-9A-F]{64}$') {
            throw "Guard 2 FAILED: Build manifest reused_from.prior_manifest_sha256 format invalid."
        }
        $reusedFrom = [ordered]@{
            prior_req_id = $pReqId
            prior_reviewed_commit_sha = $pCommit
            prior_reviewed_tree_sha = $pTree
            prior_manifest_sha256 = $pManSha
            prior_created_utc = $pCreated
        }
    }

    $createdUtc = if ((Test-ContractHasProperty $obj "created_utc") -and ($obj.created_utc -is [string])) { [string]$obj.created_utc } else { "" }
    if ([string]::IsNullOrWhiteSpace($createdUtc)) {
        throw "Guard 2 FAILED: Build manifest missing created_utc."
    }

    return @{
        req_id = $mReqId
        reviewed_commit_sha = $mCommit.ToLowerInvariant()
        reviewed_tree_sha = $mTree.ToLowerInvariant()
        geometry_profile = $mProfile
        build_manifest_sha256 = $manifestSha256
        synthetic_used = $syntheticUsed
        source_hashes = $sourceHashes
        commands = $cmdList
        tool_versions_obj = $obj.tool_versions
        compile_exit_codes_obj = $vr.compile_exit_codes
        allowed_outputs = @($allowedOutputs.ToArray())
        allowed_output_set = $allowedOutSet
        output_hashes = $outputHashes
        deleted_obsolete_outputs = @($deletedObsolete.ToArray())
        deleted_obsolete_set = $deletedObsoleteSet
        diff_from_reviewed_tree = @($diffList.ToArray())
        reused_from = $reusedFrom
        created_utc = $createdUtc
    }
}

function Assert-CleanTreeWithProvenance(
    [string]$RepoPath,
    [string[]]$AllowedDirtyPaths
) {
    $allowedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($ap in @($AllowedDirtyPaths)) {
        if (-not [string]::IsNullOrWhiteSpace($ap)) { [void]$allowedSet.Add($ap) }
    }
    $statusEntries = Get-GitStatusEntries -RepoPath $RepoPath -ScopePaths @()
    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $statusEntries) {
        $p = [string]$entry.path
        if ($p.StartsWith("handoff/results/", [System.StringComparison]::Ordinal)) { continue }
        if ($p -cmatch '^handoff/builds/[a-zA-Z0-9._-]+\.build\.json$') { continue }
        if ($allowedSet.Contains($p)) { continue }
        $bad.Add("$($entry.code) $p")
    }
    if ($bad.Count -gt 0) {
        throw "Guard 1 FAILED: Working tree contains unapproved uncommitted change(s):`n$($bad -join "`n")"
    }
}

function Assert-Guard2WithProvenance(
    [string]$RepoPath,
    [string]$ReviewedCommitSha,
    [string]$ReviewedTreeSha,
    [string]$ExpectedReqId,
    [string]$BuildManifestPath,
    [string]$ExpectedProfile = "",
    [switch]$AllowSyntheticManifestForTest
) {
    $gameScope = "$script:WcAddonBase/"

    # Case A: Strict original check (no build manifest supplied)
    if ([string]::IsNullOrWhiteSpace($BuildManifestPath)) {
        $diffEntries = Get-GitDiffNameStatusEntries -RepoPath $RepoPath -FromSha $ReviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope, "tools/", ".gitattributes")
        if ($diffEntries.Count -gt 0) {
            $lines = @($diffEntries | ForEach-Object { $_.raw }) -join "`n"
            throw "Guard 2 FAILED: Game or tools/ files changed after reviewed_commit_sha '$ReviewedCommitSha':`n$lines"
        }
        $dirtyGame = Get-GitStatusEntries -RepoPath $RepoPath -ScopePaths @($gameScope) -IncludeIgnored
        if ($dirtyGame.Count -gt 0) {
            $lines = @($dirtyGame | ForEach-Object { $_.raw }) -join "`n"
            throw "Guard 2 FAILED: Uncommitted or gitignored files exist in '$gameScope' relative to reviewed commit:`n$lines"
        }
        $dirtyTools = Get-GitStatusEntries -RepoPath $RepoPath -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
        if ($dirtyTools.Count -gt 0) {
            $lines = @($dirtyTools | ForEach-Object { $_.raw }) -join "`n"
            throw "Guard 2 FAILED: Uncommitted modifications exist in 'tools/' relative to reviewed commit:`n$lines"
        }
        return @{
            provenance_used = $false
            geometry_profile = ""
            build_manifest_sha256 = ""
            synthetic_used = $false
            allowed_dirty_paths = @()
            manifest = $null
        }
    }

    # Case B: Hardened Guard 2 with controlled derived-artifact provenance manifest
    $manifest = Read-AndValidateBuildManifest -ManifestPath $BuildManifestPath `
        -ExpectedReqId $ExpectedReqId `
        -ExpectedReviewedCommitSha $ReviewedCommitSha `
        -ExpectedReviewedTreeSha $ReviewedTreeSha `
        -ExpectedProfile $ExpectedProfile `
        -AllowSyntheticManifestForTest:$AllowSyntheticManifestForTest

    # 1. tools/ and .gitattributes must have ZERO diffs and ZERO uncommitted/ignored modifications
    $toolsDiff = Get-GitDiffNameStatusEntries -RepoPath $RepoPath -FromSha $ReviewedCommitSha -ToRef "HEAD" -ScopePaths @("tools/", ".gitattributes")
    if ($toolsDiff.Count -gt 0) {
        $lines = @($toolsDiff | ForEach-Object { $_.raw }) -join "`n"
        throw "Guard 2 FAILED: 'tools/' or '.gitattributes' changed after reviewed_commit_sha '$ReviewedCommitSha':`n$lines"
    }
    $toolsDirty = Get-GitStatusEntries -RepoPath $RepoPath -ScopePaths @("tools/", ".gitattributes") -IncludeIgnored
    if ($toolsDirty.Count -gt 0) {
        $lines = @($toolsDirty | ForEach-Object { $_.raw }) -join "`n"
        throw "Guard 2 FAILED: Uncommitted or gitignored modifications exist in 'tools/' or '.gitattributes':`n$lines"
    }

    # 2. Compute all mandatory reviewed source anchors for declared outputs
    $mandatorySources = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $hasMapGenOutput = $false
    foreach ($outRel in $manifest.allowed_outputs) {
        $rule = Get-DerivedArtifactRule $outRel
        if ($null -eq $rule) {
            throw "Guard 2 FAILED: Disallowed output path '$outRel'."
        }
        if ($rule.kind -ceq "mapgen") { $hasMapGenOutput = $true }
        foreach ($immSrc in @($rule.immutable_source_inputs)) {
            [void]$mandatorySources.Add([string]$immSrc)
        }
        foreach ($cmpIn in @($rule.compile_inputs)) {
            $cmpInStr = [string]$cmpIn
            if (-not $manifest.allowed_output_set.Contains($cmpInStr)) {
                [void]$mandatorySources.Add($cmpInStr)
            }
        }
    }
    if ($hasMapGenOutput) {
        foreach ($reqNodeKey in @("node:build.cjs", "node:frost.cjs", "node:overview.cjs")) {
            if (-not (Test-ContractHasProperty $manifest.compile_exit_codes_obj $reqNodeKey) -or
                -not (Test-ContractIsInteger $manifest.compile_exit_codes_obj.$reqNodeKey) -or
                ([int64]$manifest.compile_exit_codes_obj.$reqNodeKey -ne 0L)) {
                throw "Guard 2 FAILED: Mapgen output declared in allowed_outputs without verified '$reqNodeKey=0' in compile_exit_codes."
            }
        }
    }

    foreach ($ms in $mandatorySources) {
        if (-not $manifest.source_hashes.ContainsKey($ms)) {
            throw "Guard 2 FAILED: Mandatory reviewed source anchor '$ms' is missing from manifest.source_hashes."
        }
    }

    # 3. Verify EVERY source_hashes entry matches BOTH reviewed_commit_sha blob AND live disk SHA-256
    foreach ($srcRel in $manifest.source_hashes.Keys) {
        if ($manifest.allowed_output_set.Contains($srcRel)) {
            throw "Guard 2 FAILED: Path '$srcRel' cannot appear in both source_hashes and allowed_outputs."
        }
        Assert-LiveFileMatchesReviewedCommit -RepoPath $RepoPath -ReviewedCommitSha $ReviewedCommitSha -CanonRelPath $srcRel
        $absSrc = ConvertTo-RepoAbsPath $RepoPath $srcRel
        $liveSha = Get-FileSha256Hex $absSrc
        $expSha = [string]$manifest.source_hashes[$srcRel]
        if (-not $liveSha.Equals($expSha, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Guard 2 FAILED: Reviewed source SHA-256 mismatch for '$srcRel' (manifest=$expSha, live=$liveSha)."
        }
    }

    # 3b. If manifest records honest artifact reuse (reused_from), verify prior reviewed commit is an ancestor
    #     with matching tree AND zero diffs across every compile input in source_hashes between prior and current reviewed commits.
    if ($null -ne $manifest.reused_from) {
        $rf = $manifest.reused_from
        $priorCommit = [string]$rf.prior_reviewed_commit_sha
        $priorTree = [string]$rf.prior_reviewed_tree_sha
        $priorTreeCheck = Invoke-ContractGitCapture $RepoPath @("rev-parse", "${priorCommit}^{tree}")
        if (-not $priorTreeCheck.ok -or -not $priorTreeCheck.output.Equals($priorTree, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Guard 2 FAILED: reused_from.prior_reviewed_tree_sha mismatch for '$priorCommit'."
        }
        $priorAnc = Invoke-ContractGitCapture $RepoPath @("merge-base", "--is-ancestor", $priorCommit, $ReviewedCommitSha)
        if (-not $priorAnc.ok) {
            throw "Guard 2 FAILED: reused_from.prior_reviewed_commit_sha '$priorCommit' is not an ancestor of '$ReviewedCommitSha'."
        }
        $srcScopeList = @($manifest.source_hashes.Keys | Sort-Object)
        if ($srcScopeList.Count -gt 0) {
            $priorSrcDiff = Get-GitDiffNameStatusEntries -RepoPath $RepoPath -FromSha $priorCommit -ToRef $ReviewedCommitSha -ScopePaths $srcScopeList
            if ($priorSrcDiff.Count -gt 0) {
                $dLines = @($priorSrcDiff | ForEach-Object { $_.raw }) -join "; "
                throw "Guard 2 FAILED: Cannot reuse artifacts from '$priorCommit' because compile input(s) changed before '$ReviewedCommitSha': $dLines"
            }
        }
    }

    # 4. Inspect ALL committed-after-review AND uncommitted/untracked/gitignored changes under files-mentioned-by-the-user-dota/
    $changedMap = @{}
    $diffGame = Get-GitDiffNameStatusEntries -RepoPath $RepoPath -FromSha $ReviewedCommitSha -ToRef "HEAD" -ScopePaths @($gameScope)
    foreach ($de in $diffGame) {
        $changedMap[$de.path] = $de.status
    }
    $dirtyGame = Get-GitStatusEntries -RepoPath $RepoPath -ScopePaths @($gameScope) -IncludeIgnored
    foreach ($se in $dirtyGame) {
        $changedMap[$se.path] = $se.status
    }

    # Validate every single changed/added/deleted/untracked/gitignored entry
    foreach ($chgPath in ($changedMap.Keys | Sort-Object)) {
        $chgStatus = $changedMap[$chgPath]
        $absChg = ConvertTo-RepoAbsPath $RepoPath $chgPath
        if ($chgStatus -ceq "D") {
            if (-not $manifest.deleted_obsolete_set.Contains($chgPath)) {
                throw "Guard 2 FAILED: Deleted file '$chgPath' is not listed in manifest.deleted_obsolete_outputs."
            }
            if (Test-Path -LiteralPath $absChg) {
                throw "Guard 2 FAILED: Obsolete output '$chgPath' marked deleted still exists on disk."
            }
            continue
        }
        if (-not (Test-AllowedDerivedArtifactPath $chgPath)) {
            throw "Guard 2 FAILED: Non-whitelisted file modified/added/untracked in '$gameScope' (status=$chgStatus): '$chgPath'"
        }
        if (-not $manifest.allowed_output_set.Contains($chgPath)) {
            throw "Guard 2 FAILED: Derived file '$chgPath' changed/appeared on disk but is NOT declared in manifest.allowed_outputs."
        }
        if (-not (Test-Path -LiteralPath $absChg -PathType Leaf)) {
            throw "Guard 2 FAILED: Changed declared output '$chgPath' is missing on disk."
        }
        $liveChgSha = Get-FileSha256Hex $absChg
        $expChgSha = [string]$manifest.output_hashes[$chgPath]
        if (-not $liveChgSha.Equals($expChgSha, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Guard 2 FAILED: Post-manifest tampering detected for '$chgPath' (manifest=$expChgSha, live=$liveChgSha)."
        }
    }

    # 5. Verify EVERY declared allowed output exists on disk & matches manifest.output_hashes byte-for-byte
    foreach ($ao in $manifest.allowed_outputs) {
        $absAo = ConvertTo-RepoAbsPath $RepoPath $ao
        if (-not (Test-Path -LiteralPath $absAo -PathType Leaf)) {
            throw "Guard 2 FAILED: Mandatory declared output artifact is missing on disk: '$ao'."
        }
        $liveAoSha = Get-FileSha256Hex $absAo
        $expAoSha = [string]$manifest.output_hashes[$ao]
        if (-not $liveAoSha.Equals($expAoSha, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Guard 2 FAILED: SHA-256 mismatch for declared output '$ao' (manifest=$expAoSha, live=$liveAoSha)."
        }
    }

    # 6. Verify every deleted_obsolete_outputs entry is absent on disk
    foreach ($delPath in $manifest.deleted_obsolete_outputs) {
        $absDel = ConvertTo-RepoAbsPath $RepoPath $delPath
        if (Test-Path -LiteralPath $absDel) {
            throw "Guard 2 FAILED: Obsolete output '$delPath' listed in deleted_obsolete_outputs still exists on disk."
        }
    }

    # 7. Re-run deterministic VMAP geometry verifier on live winter_coliseum.vmap
    $verifierScript = Join-Path $PSScriptRoot "verify_vmap_geometry.ps1"
    if (-not (Test-Path -LiteralPath $verifierScript -PathType Leaf)) {
        throw "Guard 2 FAILED: Geometry verifier script missing: $verifierScript"
    }
    $global:LASTEXITCODE = 1
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $verOutput = & $verifierScript -RepoRoot $RepoPath -ExpectedProfile $manifest.geometry_profile 2>&1
    $verExit = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
    if ($null -eq $verExit -or $verExit -ne 0) {
        $verText = ($verOutput | ForEach-Object { [string]$_ }) -join "`n"
        throw "Guard 2 FAILED: Live VMAP geometry check failed for profile '$($manifest.geometry_profile)':`n$verText"
    }

    $allowedDirty = New-Object System.Collections.Generic.List[string]
    foreach ($ao in $manifest.allowed_outputs) { $allowedDirty.Add($ao) }
    foreach ($dp in $manifest.deleted_obsolete_outputs) { $allowedDirty.Add($dp) }

    return @{
        provenance_used = $true
        geometry_profile = $manifest.geometry_profile
        build_manifest_sha256 = $manifest.build_manifest_sha256
        synthetic_used = [bool]$manifest.synthetic_used
        allowed_dirty_paths = @($allowedDirty.ToArray())
        manifest = $manifest
    }
}
