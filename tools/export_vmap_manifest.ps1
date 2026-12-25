<#
.SYNOPSIS
    Exports named entities and key world/environment entities from Winter Coop's
    own DMX KeyValues2 map file (winter_coliseum.vmap) into JSON (UTF-8 no BOM).
.DESCRIPTION
    Pure PowerShell 5.1 parser — requires no Node.js, Python, Workshop Tools, or Dota 2.
    Reads only the addon's own .vmap source file and writes lightweight JSON metadata.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/export_vmap_manifest.ps1
#>
param(
    [string]$VmapPath = "",
    [string]$OutPath = "",
    [switch]$IncludeUnnamed
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if (-not $VmapPath) {
    $VmapPath = Join-Path $repoRoot "files-mentioned-by-the-user-dota\winter_coop\content\dota_addons\winter_coop\maps\winter_coliseum.vmap"
}
if (-not $OutPath) {
    $OutPath = Join-Path $repoRoot "docs\reference\dota2\catalog\annotated\vmap_entities_manifest.json"
}

if (-not (Test-Path -LiteralPath $VmapPath -PathType Leaf)) {
    throw "VMAP file not found: $VmapPath"
}

$resolvedVmap = (Resolve-Path -LiteralPath $VmapPath).Path
$vmapSha256 = (Get-FileHash -LiteralPath $resolvedVmap -Algorithm SHA256).Hash.ToUpperInvariant()

# Repo-relative forward-slash path when inside repoRoot
$sourceVmapRel = $resolvedVmap
if ($resolvedVmap.StartsWith($repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    $sourceVmapRel = $resolvedVmap.Substring($repoRoot.Length).TrimStart('\', '/').Replace('\', '/')
} else {
    $sourceVmapRel = $resolvedVmap.Replace('\', '/')
}

$inv = [System.Globalization.CultureInfo]::InvariantCulture

function Parse-Vector3([string]$Raw) {
    if (-not $Raw) { return $null }
    $parts = $Raw.Trim() -split '\s+'
    if ($parts.Count -lt 3) { return $null }
    $x = 0.0; $y = 0.0; $z = 0.0
    if ([double]::TryParse($parts[0], [System.Globalization.NumberStyles]::Float, $inv, [ref]$x) -and
        [double]::TryParse($parts[1], [System.Globalization.NumberStyles]::Float, $inv, [ref]$y) -and
        [double]::TryParse($parts[2], [System.Globalization.NumberStyles]::Float, $inv, [ref]$z)) {
        return [ordered]@{ x = $x; y = $y; z = $z }
    }
    return $null
}

function Parse-Kv2Pair([string]$Trimmed) {
    # Matches: "key" "type" "value" (value may be empty)
    if ($Trimmed -match '^"([^"]+)"\s+"([^"]+)"\s+"([^"]*)"\s*$') {
        return [ordered]@{
            key   = $Matches[1]
            type  = $Matches[2]
            value = $Matches[3]
        }
    }
    return $null
}

function New-EntityRecord([hashtable]$RawEntity, [hashtable]$Props, [bool]$IsWorldSpawn) {
    $classname = ""
    if ($Props.ContainsKey("classname")) { $classname = [string]$Props["classname"] }
    elseif ($IsWorldSpawn) { $classname = "worldspawn" }

    $targetname = ""
    if ($Props.ContainsKey("targetname")) { $targetname = [string]$Props["targetname"] }

    $originVec = Parse-Vector3 ([string]$RawEntity["origin"])
    $anglesVec = Parse-Vector3 ([string]$RawEntity["angles"])

    $rec = [ordered]@{
        targetname = $targetname
        classname  = $classname
        origin     = $originVec
        angles     = $anglesVec
        element_id = if ($RawEntity.ContainsKey("id")) { [string]$RawEntity["id"] } else { $null }
    }

    # Include compact, high-value class-specific properties
    $extraKeys = @()
    switch ($classname) {
        "func_brush" {
            $extraKeys = @("Solidity", "ScriptedMovement", "StartDisabled", "disableshadows", "rendermode", "rendercolor", "renderamt")
        }
        "ent_dota_lightinfo" {
            $extraKeys = @("weather_type", "weather_effect", "outer_radius", "inner_radius", "skybox_name")
        }
        "env_global_light" {
            $extraKeys = @("StartDisabled", "enableshadows", "lightscale", "fow_darkness")
        }
        "worldspawn" {
            $extraKeys = @("skyname", "message", "chaptertitle")
        }
        "world_bounds" {
            $extraKeys = @("min", "max")
        }
        default {
            $extraKeys = @("StartDisabled", "model", "weather_effect", "spawnflags")
        }
    }

    $propOut = [ordered]@{}
    foreach ($k in $extraKeys) {
        if ($Props.ContainsKey($k) -and $null -ne $Props[$k] -and ([string]$Props[$k]) -ne "") {
            $propOut[$k] = [string]$Props[$k]
        }
    }
    if ($propOut.Count -gt 0) {
        $rec["properties"] = $propOut
    }

    return [PSCustomObject]$rec
}

# Stream-read the DMX KeyValues2 VMAP file line-by-line
$dmxHeader = ""
$allNamed = New-Object System.Collections.Generic.List[object]
$envEntities = New-Object System.Collections.Generic.List[object]
$allEntities = New-Object System.Collections.Generic.List[object]
$classCounts = [ordered]@{}

$depth = 0
$pendingBlockTag = $null
$entityStack = New-Object System.Collections.Generic.Stack[object]

$reader = New-Object System.IO.StreamReader($resolvedVmap, [System.Text.Encoding]::UTF8, $true)
try {
    $lineNo = 0
    while ($null -ne ($line = $reader.ReadLine())) {
        $lineNo++
        $t = $line.Trim()
        if ($lineNo -eq 1 -and $t.StartsWith("<!--")) {
            $dmxHeader = $t
            continue
        }
        if ($t -eq "") { continue }

        # Opening brace line
        if ($t -eq "{") {
            $depth++
            if ($pendingBlockTag -eq '"CMapEntity"' -or $pendingBlockTag -eq '"CMapWorld"') {
                $frame = [PSCustomObject]@{
                    Depth        = $depth
                    IsWorldSpawn = ($pendingBlockTag -eq '"CMapWorld"')
                    Raw          = @{}
                    Props        = @{}
                    InProps      = $false
                    PropsDepth   = -1
                }
                $entityStack.Push($frame)
            } elseif ($entityStack.Count -gt 0) {
                $top = $entityStack.Peek()
                if (-not $top.InProps -and $depth -eq ($top.Depth + 1) -and $pendingBlockTag -eq '"entity_properties" "EditGameClassProps"') {
                    $top.InProps = $true
                    $top.PropsDepth = $depth
                }
            }
            $pendingBlockTag = $null
            continue
        }

        # Closing brace line (possibly followed by comma)
        if ($t -eq "}" -or $t -eq "},") {
            if ($entityStack.Count -gt 0) {
                $top = $entityStack.Peek()
                if ($top.InProps -and $depth -eq $top.PropsDepth) {
                    $top.InProps = $false
                    $top.PropsDepth = -1
                } elseif ($depth -eq $top.Depth) {
                    [void]$entityStack.Pop()
                    $rec = New-EntityRecord -RawEntity $top.Raw -Props $top.Props -IsWorldSpawn $top.IsWorldSpawn
                    $cls = if ($rec.classname) { $rec.classname } else { "(unknown)" }
                    if ($classCounts.Contains($cls)) {
                        $classCounts[$cls] = [int]$classCounts[$cls] + 1
                    } else {
                        $classCounts[$cls] = 1
                    }

                    $hasName = ($null -ne $rec.targetname -and $rec.targetname -ne "")
                    if ($hasName) {
                        $allNamed.Add($rec)
                    } else {
                        $envEntities.Add($rec)
                    }
                    if ($IncludeUnnamed -or $hasName) {
                        $allEntities.Add($rec)
                    }
                }
            }
            $depth--
            $pendingBlockTag = $null
            continue
        }

        # Capture key/value pairs at exact target depths of the innermost open entity
        if ($entityStack.Count -gt 0) {
            $top = $entityStack.Peek()
            if ($top.InProps -and $depth -eq $top.PropsDepth) {
                $kv = Parse-Kv2Pair $t
                if ($null -ne $kv) {
                    $top.Props[$kv.key] = $kv.value
                }
                $pendingBlockTag = $null
                continue
            }
            if ($depth -eq $top.Depth) {
                $kv = Parse-Kv2Pair $t
                if ($null -ne $kv) {
                    $top.Raw[$kv.key] = $kv.value
                    $pendingBlockTag = $null
                    continue
                }
            }
        }

        # Track element headers that precede "{" on the next line
        if ($t -eq '"CMapEntity"' -or $t -eq '"entity_properties" "EditGameClassProps"') {
            $pendingBlockTag = $t
        } elseif ($t -eq '"world" "CMapWorld"') {
            $pendingBlockTag = '"CMapWorld"'
        } else {
            $pendingBlockTag = $null
        }
    }
} finally {
    $reader.Dispose()
}

if ($allNamed.Count -eq 0 -and $envEntities.Count -eq 0) {
    throw "Parser extracted 0 entities from $resolvedVmap. Unexpected VMAP format."
}

# Build deterministic sorted entity arrays
$sortedEntities = @($allEntities | Sort-Object @{ Expression = { $_.classname } }, @{ Expression = { $_.targetname } })
$sortedEnv = @($envEntities | Sort-Object @{ Expression = { $_.classname } })

# Compute Elder Titan 5x5 func_brush tile summary
$etTiles = @($allNamed | Where-Object { $_.targetname -match '^et_tile_(-?\d+)_(-?\d+)$' })
$foundTileIds = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$xs = New-Object System.Collections.Generic.List[double]
$ys = New-Object System.Collections.Generic.List[double]
$zs = New-Object System.Collections.Generic.List[double]
$gxList = New-Object System.Collections.Generic.List[int]
$gyList = New-Object System.Collections.Generic.List[int]

foreach ($tile in $etTiles) {
    [void]$foundTileIds.Add($tile.targetname)
    if ($tile.targetname -match '^et_tile_(-?\d+)_(-?\d+)$') {
        $gxList.Add([int]$Matches[1])
        $gyList.Add([int]$Matches[2])
    }
    if ($null -ne $tile.origin) {
        $xs.Add([double]$tile.origin.x)
        $ys.Add([double]$tile.origin.y)
        $zs.Add([double]$tile.origin.z)
    }
}

$missingTiles = New-Object System.Collections.Generic.List[string]
for ($gx = -2; $gx -le 2; $gx++) {
    for ($gy = -2; $gy -le 2; $gy++) {
        $tid = "et_tile_${gx}_${gy}"
        if (-not $foundTileIds.Contains($tid)) {
            $missingTiles.Add($tid)
        }
    }
}

$gridSummary = [ordered]@{
    et_tile_count          = $etTiles.Count
    expected_complete_5x5  = ($etTiles.Count -eq 25 -and $missingTiles.Count -eq 0)
    missing_tiles          = @($missingTiles)
    gx_min                 = if ($gxList.Count -gt 0) { ($gxList | Measure-Object -Minimum).Minimum } else { $null }
    gx_max                 = if ($gxList.Count -gt 0) { ($gxList | Measure-Object -Maximum).Maximum } else { $null }
    gy_min                 = if ($gyList.Count -gt 0) { ($gyList | Measure-Object -Minimum).Minimum } else { $null }
    gy_max                 = if ($gyList.Count -gt 0) { ($gyList | Measure-Object -Maximum).Maximum } else { $null }
    origin_x_unique_sorted = @($xs | Sort-Object -Unique)
    origin_y_unique_sorted = @($ys | Sort-Object -Unique)
    origin_z_unique_sorted = @($zs | Sort-Object -Unique)
}

# Sort class counts deterministically
$sortedClassCounts = [ordered]@{}
foreach ($k in ($classCounts.Keys | Sort-Object)) {
    $sortedClassCounts[$k] = $classCounts[$k]
}

$manifest = [ordered]@{
    schema_version           = "1.0.0"
    generator                = "tools/export_vmap_manifest.ps1"
    source_vmap              = $sourceVmapRel
    source_sha256            = $vmapSha256
    dmx_header               = $dmxHeader
    named_entity_count       = $allNamed.Count
    environment_entity_count = $sortedEnv.Count
    entity_counts_by_class   = $sortedClassCounts
    et_tile_grid_summary     = $gridSummary
    entities                 = $sortedEntities
    environment_entities     = $sortedEnv
}

$outParent = Split-Path -Parent $OutPath
if ($outParent -and -not (Test-Path -LiteralPath $outParent)) {
    New-Item -ItemType Directory -Path $outParent -Force | Out-Null
}

$json = ($manifest | ConvertTo-Json -Depth 10) + "`n"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($OutPath, $json, $utf8NoBom)

Write-Output "OK: Exported $($allNamed.Count) named entities ($($etTiles.Count) et_tile_* func_brush) and $($sortedEnv.Count) environment entities -> $OutPath"
Write-Output "Source SHA-256: $vmapSha256"
exit 0
