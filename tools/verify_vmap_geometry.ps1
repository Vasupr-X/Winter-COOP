<#
.SYNOPSIS
    Deterministic VMAP & overview geometry verifier for Winter Coop.
.DESCRIPTION
    Parses the actual winter_coliseum.vmap text (never generator constants) and
    verifies Elder Titan tile count/naming/origins/extents, world_bounds, rim
    rockwall + aaa4666 snow-nav-backing slabs, dota_nav_walkable, abyss black
    material, and (when present) resource/overviews/winter_coliseum.txt.
    Compatible with Windows PowerShell 5.1. Never launches Dota 2.
.PARAMETER RepoRoot
    Repository root path. Defaults to parent of tools/.
.PARAMETER VmapPath
    Optional explicit path to winter_coliseum.vmap.
.PARAMETER OverviewTxtPath
    Optional explicit path to resource/overviews/winter_coliseum.txt.
.PARAMETER ExpectedProfile
    Expected arena geometry profile: enlarged_9000 (default) or current_6000.
.PARAMETER JsonOut
    Optional path to write a UTF-8 no-BOM JSON verification summary.
#>
param(
    [string]$RepoRoot = "",
    [string]$VmapPath = "",
    [string]$OverviewTxtPath = "",
    [ValidateSet("enlarged_9000", "current_6000")]
    [string]$ExpectedProfile = "enlarged_9000",
    [string]$JsonOut = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$InvCulture = [System.Globalization.CultureInfo]::InvariantCulture

function Parse-Vec3([string]$Text) {
    $parts = $Text.Trim() -split '\s+'
    if ($parts.Count -ne 3) { return $null }
    $x = 0.0; $y = 0.0; $z = 0.0
    if (-not [double]::TryParse($parts[0], [System.Globalization.NumberStyles]::Float, $InvCulture, [ref]$x)) { return $null }
    if (-not [double]::TryParse($parts[1], [System.Globalization.NumberStyles]::Float, $InvCulture, [ref]$y)) { return $null }
    if (-not [double]::TryParse($parts[2], [System.Globalization.NumberStyles]::Float, $InvCulture, [ref]$z)) { return $null }
    return @($x, $y, $z)
}

function Test-Approx([double]$Actual, [double]$Expected, [double]$Tol = 0.05) {
    return ([Math]::Abs($Actual - $Expected) -le $Tol)
}

function Test-BoxMatch($Mesh, [double]$Ex0, [double]$Ex1, [double]$Ey0, [double]$Ey1, [double]$Ez0, [double]$Ez1, [double]$Tol = 0.5) {
    return ((Test-Approx $Mesh.minX $Ex0 $Tol) -and
            (Test-Approx $Mesh.maxX $Ex1 $Tol) -and
            (Test-Approx $Mesh.minY $Ey0 $Tol) -and
            (Test-Approx $Mesh.maxY $Ey1 $Tol) -and
            (Test-Approx $Mesh.minZ $Ez0 $Tol) -and
            (Test-Approx $Mesh.maxZ $Ez1 $Tol))
}

function Write-Utf8NoBomLocal([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Path $FilePath -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FilePath, $Content, $utf8NoBom)
}

$Profiles = @{
    "enlarged_9000" = @{
        etGridHalf = 3
        etTileSize = 1216.0
        tileHalf = 608.0
        tileOriginZ = -168.0
        tileMinZ = -208.0
        tileMaxZ = -128.0
        expectedTileCount = 49
        worldBoundsMin = "-7800 -7800 0"
        worldBoundsMax = "7800 7800 0"
        courtHalf = 4500.0
        apertureHalf = 4256.0
        requireRockwallRim = $true
        requireBlackAbyss = $true
        requireNavWalkable = $true
        overviewPosX = "-7800"
        overviewPosY = "7800"
        overviewScale = "15.234375"
    }
    "current_6000" = @{
        etGridHalf = 2
        etTileSize = 480.0
        tileHalf = 240.0
        tileOriginZ = -168.0
        tileMinZ = -208.0
        tileMaxZ = -128.0
        expectedTileCount = 25
        worldBoundsMin = "-6200 -6200 0"
        worldBoundsMax = "6200 6200 0"
        courtHalf = 3000.0
        apertureHalf = 1200.0
        requireRockwallRim = $false
        requireBlackAbyss = $false
        requireNavWalkable = $true
        overviewPosX = "-6200"
        overviewPosY = "6200"
        overviewScale = "12.109375"
    }
}

$spec = $Profiles[$ExpectedProfile]
$errors = New-Object System.Collections.Generic.List[string]
$checks = New-Object System.Collections.Generic.List[string]

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..")).TrimEnd('\', '/')
} else {
    $resolvedRepoRoot = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\', '/')
}

$vmapResolved = if ([string]::IsNullOrWhiteSpace($VmapPath)) {
    Join-Path $resolvedRepoRoot "files-mentioned-by-the-user-dota\winter_coop\content\dota_addons\winter_coop\maps\winter_coliseum.vmap"
} else {
    [System.IO.Path]::GetFullPath($VmapPath)
}

$overviewExplicit = -not [string]::IsNullOrWhiteSpace($OverviewTxtPath)
$overviewResolved = if ($overviewExplicit) {
    [System.IO.Path]::GetFullPath($OverviewTxtPath)
} else {
    Join-Path $resolvedRepoRoot "files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop\resource\overviews\winter_coliseum.txt"
}

Write-Output "=== Winter Coop VMAP Geometry Verifier ==="
Write-Output "[INFO] ExpectedProfile : $ExpectedProfile"
Write-Output "[INFO] VmapPath        : $vmapResolved"
Write-Output "[INFO] OverviewTxtPath : $overviewResolved"

if (-not (Test-Path -LiteralPath $vmapResolved -PathType Leaf)) {
    Write-Output "[FAIL] VMAP file not found: $vmapResolved"
    if (-not [string]::IsNullOrWhiteSpace($JsonOut)) {
        $doc = [ordered]@{
            schema_version = 1
            expected_profile = $ExpectedProfile
            vmap_path = $vmapResolved
            passed = $false
            errors = @("VMAP file not found: $vmapResolved")
        }
        Write-Utf8NoBomLocal $JsonOut (($doc | ConvertTo-Json -Depth 6) + "`n")
    }
    exit 1
}

# Streaming parse of actual VMAP elements (CMapEntity, CMapMesh, EditGameClassProps, materials, position:0)
$depth = 0
$pendingKind = ""
$pendingArray = ""

$entityStack = New-Object System.Collections.Generic.Stack[object]
$meshStack = New-Object System.Collections.Generic.Stack[object]
$propsDepth = -1
$posStreamDepth = -1
$inMaterials = $false
$inPositions = $false
$pendingPosStream = $false

$etTiles = New-Object System.Collections.Generic.List[object]
$worldBoundsList = New-Object System.Collections.Generic.List[object]
$worldMeshes = New-Object System.Collections.Generic.List[object]

$matSnowCount = 0
$matRockwallCount = 0
$matNavCount = 0
$matBlackCount = 0

foreach ($rawLine in [System.IO.File]::ReadLines($vmapResolved)) {
    $line = $rawLine.Trim()
    if ($line.Length -eq 0) { continue }

    if ($line -ceq "{" ) {
        $depth++
        if ($pendingKind -ceq "CMapEntity") {
            $entityStack.Push(@{
                depth = $depth
                origin = $null
                classname = ""
                targetname = ""
                min = ""
                max = ""
                meshes = (New-Object System.Collections.Generic.List[object])
            })
        } elseif ($pendingKind -ceq "CMapMesh") {
            $meshStack.Push(@{
                depth = $depth
                origin = $null
                materials = (New-Object System.Collections.Generic.List[string])
                minLocalX = [double]::PositiveInfinity
                maxLocalX = [double]::NegativeInfinity
                minLocalY = [double]::PositiveInfinity
                maxLocalY = [double]::NegativeInfinity
                minLocalZ = [double]::PositiveInfinity
                maxLocalZ = [double]::NegativeInfinity
                vertexCount = 0
            })
        } elseif ($pendingKind -ceq "EditGameClassProps") {
            $propsDepth = $depth
        } elseif ($pendingKind -ceq "Stream") {
            if ($pendingPosStream) {
                $posStreamDepth = $depth
                $pendingPosStream = $false
            }
        }
        $pendingKind = ""
        continue
    }

    if ($line -ceq "}" -or $line -ceq "},") {
        if ($depth -eq $propsDepth) {
            $propsDepth = -1
        }
        if ($depth -eq $posStreamDepth) {
            $posStreamDepth = -1
            $inPositions = $false
        }
        if ($meshStack.Count -gt 0 -and $depth -eq $meshStack.Peek().depth) {
            $m = $meshStack.Pop()
            foreach ($mat in $m.materials) {
                if ($mat -ceq "materials/blends/mod_radiant_snow_default_001.vmat") { $matSnowCount++ }
                if ($mat -ceq "materials/blends/mod_dire_rockwall_000.vmat") { $matRockwallCount++ }
                if ($mat -ceq "materials/tools/dota_nav_walkable.vmat") { $matNavCount++ }
                if ($mat -ceq "materials/models/solids/black.vmat") { $matBlackCount++ }
            }
            if ($null -ne $m.origin -and $m.vertexCount -gt 0) {
                $m.minX = $m.origin[0] + $m.minLocalX
                $m.maxX = $m.origin[0] + $m.maxLocalX
                $m.minY = $m.origin[1] + $m.minLocalY
                $m.maxY = $m.origin[1] + $m.maxLocalY
                $m.minZ = $m.origin[2] + $m.minLocalZ
                $m.maxZ = $m.origin[2] + $m.maxLocalZ
            } else {
                $m.minX = 0.0; $m.maxX = 0.0; $m.minY = 0.0; $m.maxY = 0.0; $m.minZ = 0.0; $m.maxZ = 0.0
            }
            if ($entityStack.Count -gt 0) {
                $entityStack.Peek().meshes.Add($m)
            } else {
                $worldMeshes.Add($m)
            }
        } elseif ($entityStack.Count -gt 0 -and $depth -eq $entityStack.Peek().depth) {
            $ent = $entityStack.Pop()
            if ($ent.classname -ceq "world_bounds") {
                $worldBoundsList.Add($ent)
            } elseif ($ent.classname -ceq "func_brush" -and $ent.targetname.StartsWith("et_tile_", [System.StringComparison]::Ordinal)) {
                $etTiles.Add($ent)
            } elseif ($ent.targetname.StartsWith("et_tile_", [System.StringComparison]::Ordinal)) {
                $errors.Add("Entity '$($ent.targetname)' has classname '$($ent.classname)' (expected 'func_brush').")
            }
        }
        $depth--
        $pendingKind = ""
        continue
    }

    if ($line -ceq "]") {
        $inMaterials = $false
        $inPositions = $false
        $pendingArray = ""
        continue
    }

    if ($line -ceq "[") {
        if ($pendingArray -ceq "materials") { $inMaterials = $true }
        elseif ($pendingArray -ceq "positions") { $inPositions = $true }
        $pendingArray = ""
        continue
    }

    # Handle inline array contents for materials or vertex positions
    if ($inMaterials -and $meshStack.Count -gt 0) {
        $curMesh = $meshStack.Peek()
        $matMatches = [regex]::Matches($line, '"([^"]+)"')
        foreach ($mm in $matMatches) {
            $curMesh.materials.Add($mm.Groups[1].Value)
        }
        continue
    }

    if ($inPositions -and $meshStack.Count -gt 0) {
        $curMesh = $meshStack.Peek()
        $posMatches = [regex]::Matches($line, '"([^"]+)"')
        foreach ($pm in $posMatches) {
            $v = Parse-Vec3 $pm.Groups[1].Value
            if ($null -ne $v) {
                if ($v[0] -lt $curMesh.minLocalX) { $curMesh.minLocalX = $v[0] }
                if ($v[0] -gt $curMesh.maxLocalX) { $curMesh.maxLocalX = $v[0] }
                if ($v[1] -lt $curMesh.minLocalY) { $curMesh.minLocalY = $v[1] }
                if ($v[1] -gt $curMesh.maxLocalY) { $curMesh.maxLocalY = $v[1] }
                if ($v[2] -lt $curMesh.minLocalZ) { $curMesh.minLocalZ = $v[2] }
                if ($v[2] -gt $curMesh.maxLocalZ) { $curMesh.maxLocalZ = $v[2] }
                $curMesh.vertexCount++
            }
        }
        continue
    }

    # Block header markers
    if ($line -ceq '"CMapEntity"') { $pendingKind = "CMapEntity"; continue }
    if ($line -ceq '"CMapMesh"') { $pendingKind = "CMapMesh"; continue }
    if ($line -ceq '"entity_properties" "EditGameClassProps"') { $pendingKind = "EditGameClassProps"; continue }
    if ($line -ceq '"CDmePolygonMeshDataStream"') { $pendingKind = "Stream"; $pendingPosStream = $false; continue }

    # Property lines of interest
    if ($meshStack.Count -gt 0) {
        $curMesh = $meshStack.Peek()
        if ($line.StartsWith('"origin" "vector3" "', [System.StringComparison]::Ordinal) -and $null -eq $curMesh.origin) {
            if ($line -cmatch '^"origin" "vector3" "([^"]+)"$') {
                $curMesh.origin = Parse-Vec3 $Matches[1]
            }
            continue
        }
        if ($line.StartsWith('"materials" "string_array"', [System.StringComparison]::Ordinal)) {
            if ($line -cmatch '\[([^\]]*)\]') {
                $matMatches = [regex]::Matches($Matches[1], '"([^"]+)"')
                foreach ($mm in $matMatches) { $curMesh.materials.Add($mm.Groups[1].Value) }
            } else {
                $pendingArray = "materials"
            }
            continue
        }
        if ($line -ceq '"name" "string" "position:0"') {
            $posStreamDepth = $depth
            continue
        }
        if ($posStreamDepth -gt 0 -and $depth -eq $posStreamDepth -and $line.StartsWith('"data" "vector3_array"', [System.StringComparison]::Ordinal)) {
            if ($line -cmatch '\[([^\]]*)\]') {
                $posMatches = [regex]::Matches($Matches[1], '"([^"]+)"')
                foreach ($pm in $posMatches) {
                    $v = Parse-Vec3 $pm.Groups[1].Value
                    if ($null -ne $v) {
                        if ($v[0] -lt $curMesh.minLocalX) { $curMesh.minLocalX = $v[0] }
                        if ($v[0] -gt $curMesh.maxLocalX) { $curMesh.maxLocalX = $v[0] }
                        if ($v[1] -lt $curMesh.minLocalY) { $curMesh.minLocalY = $v[1] }
                        if ($v[1] -gt $curMesh.maxLocalY) { $curMesh.maxLocalY = $v[1] }
                        if ($v[2] -lt $curMesh.minLocalZ) { $curMesh.minLocalZ = $v[2] }
                        if ($v[2] -gt $curMesh.maxLocalZ) { $curMesh.maxLocalZ = $v[2] }
                        $curMesh.vertexCount++
                    }
                }
            } else {
                $pendingArray = "positions"
            }
            continue
        }
        continue
    }

    if ($entityStack.Count -gt 0) {
        $curEnt = $entityStack.Peek()
        if ($propsDepth -gt 0 -and $depth -eq $propsDepth) {
            if ($line -cmatch '^"classname" "string" "([^"]*)"$') { $curEnt.classname = $Matches[1]; continue }
            if ($line -cmatch '^"targetname" "string" "([^"]*)"$') { $curEnt.targetname = $Matches[1]; continue }
            if ($line -cmatch '^"min" "string" "([^"]*)"$') { $curEnt.min = $Matches[1]; continue }
            if ($line -cmatch '^"max" "string" "([^"]*)"$') { $curEnt.max = $Matches[1]; continue }
        } elseif ($line.StartsWith('"origin" "vector3" "', [System.StringComparison]::Ordinal) -and $null -eq $curEnt.origin) {
            if ($line -cmatch '^"origin" "vector3" "([^"]+)"$') {
                $curEnt.origin = Parse-Vec3 $Matches[1]
            }
        }
    }
}

# 1. Verify et_tile_* func_brush count, uniqueness, origins, and half-extents
$seenTiles = @{}
$dupTiles = New-Object System.Collections.Generic.List[string]
$badTileNames = New-Object System.Collections.Generic.List[string]
$G = [int]$spec.etGridHalf
$T = [double]$spec.etTileSize
$H = [double]$spec.tileHalf
$oz = [double]$spec.tileOriginZ

foreach ($tile in $etTiles) {
    $tname = $tile.targetname
    if ($tname -cnotmatch '^et_tile_(-?\d+)_(-?\d+)$') {
        $badTileNames.Add($tname)
        continue
    }
    $ti = [int]$Matches[1]
    $tj = [int]$Matches[2]
    if ($seenTiles.ContainsKey($tname)) {
        $dupTiles.Add($tname)
        continue
    }
    $seenTiles[$tname] = $tile

    if ($ti -lt (-$G) -or $ti -gt $G -or $tj -lt (-$G) -or $tj -gt $G) {
        $errors.Add("Tile '$tname' is outside expected grid [-$G..$G] x [-$G..$G] for profile '$ExpectedProfile'.")
        continue
    }

    $expOx = $ti * $T
    $expOy = $tj * $T
    if ($null -eq $tile.origin) {
        $errors.Add("Tile '$tname' is missing entity origin.")
    } else {
        if (-not (Test-Approx $tile.origin[0] $expOx 0.05) -or
            -not (Test-Approx $tile.origin[1] $expOy 0.05) -or
            -not (Test-Approx $tile.origin[2] $oz 0.05)) {
            $errors.Add("Tile '$tname' origin ($($tile.origin -join ' ')) != expected ($expOx $expOy $oz).")
        }
    }

    if ($tile.meshes.Count -ne 1) {
        $errors.Add("Tile '$tname' has $($tile.meshes.Count) child CMapMesh block(s) (expected 1).")
        continue
    }
    $tm = $tile.meshes[0]
    if ($tm.vertexCount -lt 8) {
        $errors.Add("Tile '$tname' child mesh has only $($tm.vertexCount) vertices (expected >= 8).")
        continue
    }
    $halfX = ($tm.maxLocalX - $tm.minLocalX) / 2.0
    $halfY = ($tm.maxLocalY - $tm.minLocalY) / 2.0
    if (-not (Test-Approx $tm.minLocalX (-$H) 0.1) -or -not (Test-Approx $tm.maxLocalX $H 0.1) -or
        -not (Test-Approx $tm.minLocalY (-$H) 0.1) -or -not (Test-Approx $tm.maxLocalY $H 0.1) -or
        -not (Test-Approx $halfX $H 0.1) -or -not (Test-Approx $halfY $H 0.1)) {
        $errors.Add("Tile '$tname' local XY extents [$([Math]::Round($tm.minLocalX,3))..$([Math]::Round($tm.maxLocalX,3))] x [$([Math]::Round($tm.minLocalY,3))..$([Math]::Round($tm.maxLocalY,3))] != expected [-$H..$H] x [-$H..$H].")
    }
    if (-not (Test-Approx $tm.minZ $spec.tileMinZ 0.2) -or -not (Test-Approx $tm.maxZ $spec.tileMaxZ 0.2)) {
        $errors.Add("Tile '$tname' world Z range [$([Math]::Round($tm.minZ,3))..$([Math]::Round($tm.maxZ,3))] != expected [$($spec.tileMinZ)..$($spec.tileMaxZ)].")
    }
}

$missingTiles = New-Object System.Collections.Generic.List[string]
for ($i = -$G; $i -le $G; $i++) {
    for ($j = -$G; $j -le $G; $j++) {
        $expectedName = "et_tile_${i}_${j}"
        if (-not $seenTiles.ContainsKey($expectedName)) {
            $missingTiles.Add($expectedName)
        }
    }
}

if ($etTiles.Count -ne $spec.expectedTileCount) {
    $errors.Add("func_brush et_tile_* count is $($etTiles.Count) (expected EXACTLY $($spec.expectedTileCount) for '$ExpectedProfile').")
}
if ($dupTiles.Count -gt 0) {
    $errors.Add("Duplicate et_tile_* names found ($($dupTiles.Count)): $($dupTiles -join ', ').")
}
if ($badTileNames.Count -gt 0) {
    $errors.Add("Malformed et_tile_* names found: $($badTileNames -join ', ').")
}
if ($missingTiles.Count -gt 0) {
    $sample = ($missingTiles | Select-Object -First 8) -join ', '
    $errors.Add("Missing expected et_tile_* entities ($($missingTiles.Count)): $sample")
}
if ($etTiles.Count -eq $spec.expectedTileCount -and $dupTiles.Count -eq 0 -and $badTileNames.Count -eq 0 -and $missingTiles.Count -eq 0) {
    $checks.Add("et_tiles=$($etTiles.Count) (${T}x${T}, half=${H}x${H}, originZ=${oz})")
}

# 2. Verify world_bounds
if ($worldBoundsList.Count -ne 1) {
    $errors.Add("Expected exactly 1 world_bounds entity, found $($worldBoundsList.Count).")
} else {
    $wb = $worldBoundsList[0]
    if ($wb.min -cne $spec.worldBoundsMin) {
        $errors.Add("world_bounds min='$($wb.min)' != expected '$($spec.worldBoundsMin)'.")
    }
    if ($wb.max -cne $spec.worldBoundsMax) {
        $errors.Add("world_bounds max='$($wb.max)' != expected '$($spec.worldBoundsMax)'.")
    }
    if ($wb.min -ceq $spec.worldBoundsMin -and $wb.max -ceq $spec.worldBoundsMax) {
        $checks.Add("world_bounds=$($wb.min) .. $($wb.max)")
    }
}

# 3. Verify critical materials & aaa4666 snow-nav-backing slabs
if ($spec.requireNavWalkable) {
    if ($matNavCount -lt 1) {
        $errors.Add("Missing required material 'materials/tools/dota_nav_walkable.vmat'.")
    } else {
        $A = [double]$spec.apertureHalf
        $navMatched = $false
        foreach ($wm in $worldMeshes) {
            if ($wm.materials -ccontains "materials/tools/dota_nav_walkable.vmat") {
                if (Test-BoxMatch $wm (-$A) $A (-$A) $A -131.0 -129.0 1.0) {
                    $navMatched = $true
                    break
                }
            }
        }
        if (-not $navMatched) {
            $errors.Add("dota_nav_walkable.vmat mesh does not cover expected aperture [-$A..$A] x [-$A..$A] at Z [-131..-129].")
        } else {
            $checks.Add("dota_nav_walkable=[-$A..$A]")
        }
    }
}

if ($spec.requireRockwallRim) {
    $C = [double]$spec.courtHalf
    $A = [double]$spec.apertureHalf
    $rimBoxes = @(
        @{ name = "west";  x0 = -$C; x1 = -$A; y0 = -$C; y1 = $C },
        @{ name = "east";  x0 = $A;  x1 = $C;  y0 = -$C; y1 = $C },
        @{ name = "south"; x0 = -$A; x1 = $A;  y0 = -$C; y1 = -$A },
        @{ name = "north"; x0 = -$A; x1 = $A;  y0 = $A;  y1 = $C }
    )
    if ($matRockwallCount -lt 4) {
        $errors.Add("Found only $matRockwallCount mesh(es) using 'materials/blends/mod_dire_rockwall_000.vmat' (expected >= 4 rim slabs).")
    }
    if ($matSnowCount -lt 4) {
        $errors.Add("Found only $matSnowCount mesh(es) using 'materials/blends/mod_radiant_snow_default_001.vmat' (expected >= 4 aaa4666 backing slabs).")
    }
    $matchedRimCount = 0
    $matchedSnowBackCount = 0
    foreach ($rb in $rimBoxes) {
        $hasRim = $false
        $hasSnowBack = $false
        foreach ($wm in $worldMeshes) {
            if (($wm.materials -ccontains "materials/blends/mod_dire_rockwall_000.vmat") -and
                (Test-BoxMatch $wm $rb.x0 $rb.x1 $rb.y0 $rb.y1 -288.0 -128.0 1.0)) {
                $hasRim = $true
            }
            if (($wm.materials.Count -eq 1) -and
                ($wm.materials[0] -ceq "materials/blends/mod_radiant_snow_default_001.vmat") -and
                (Test-BoxMatch $wm $rb.x0 $rb.x1 $rb.y0 $rb.y1 -288.0 -129.0 1.0)) {
                $hasSnowBack = $true
            }
        }
        if (-not $hasRim) {
            $errors.Add("Missing mod_dire_rockwall_000.vmat rim slab ($($rb.name): [$($rb.x0)..$($rb.x1)] x [$($rb.y0)..$($rb.y1)], Z [-288..-128]).")
        } else {
            $matchedRimCount++
        }
        if (-not $hasSnowBack) {
            $errors.Add("Missing aaa4666 mod_radiant_snow_default_001.vmat nav-backing slab beneath $($rb.name) rim ([$($rb.x0)..$($rb.x1)] x [$($rb.y0)..$($rb.y1)], Z [-288..-129]).")
        } else {
            $matchedSnowBackCount++
        }
    }
    if ($matchedRimCount -eq 4 -and $matchedSnowBackCount -eq 4) {
        $checks.Add("rim_rockwall=4, aaa4666_snow_nav_backing=4")
    }
}

if ($spec.requireBlackAbyss) {
    if ($matBlackCount -lt 5) {
        $errors.Add("Found only $matBlackCount mesh(es) using 'materials/models/solids/black.vmat' (expected >= 5 abyss slabs: 4 walls + 1 floor).")
    } else {
        $checks.Add("black_abyss_slabs=$matBlackCount")
    }
}

# 4. Verify resource/overviews/winter_coliseum.txt when present (or fail if explicitly specified and missing)
$overviewChecked = $false
if ($overviewExplicit -and -not (Test-Path -LiteralPath $overviewResolved -PathType Leaf)) {
    $errors.Add("Explicitly specified overview txt not found: $overviewResolved")
} elseif (Test-Path -LiteralPath $overviewResolved -PathType Leaf) {
    $overviewChecked = $true
    $ovText = Get-Content -LiteralPath $overviewResolved -Raw -Encoding UTF8
    $ovPosX = if ($ovText -cmatch '"pos_x"\s+"([^"]*)"') { $Matches[1] } else { "" }
    $ovPosY = if ($ovText -cmatch '"pos_y"\s+"([^"]*)"') { $Matches[1] } else { "" }
    $ovScale = if ($ovText -cmatch '"scale"\s+"([^"]*)"') { $Matches[1] } else { "" }
    if ($ovPosX -cne $spec.overviewPosX) {
        $errors.Add("Overview pos_x='$ovPosX' != expected '$($spec.overviewPosX)'.")
    }
    if ($ovPosY -cne $spec.overviewPosY) {
        $errors.Add("Overview pos_y='$ovPosY' != expected '$($spec.overviewPosY)'.")
    }
    if ($ovScale -cne $spec.overviewScale) {
        $errors.Add("Overview scale='$ovScale' != expected '$($spec.overviewScale)'.")
    }
    if ($ovPosX -ceq $spec.overviewPosX -and $ovPosY -ceq $spec.overviewPosY -and $ovScale -ceq $spec.overviewScale) {
        $checks.Add("overview=($ovPosX, $ovPosY, scale=$ovScale)")
    }
} else {
    Write-Output "[INFO] Overview file not present, skipping overview check."
}

$passed = ($errors.Count -eq 0)
if (-not [string]::IsNullOrWhiteSpace($JsonOut)) {
    $outDoc = [ordered]@{
        schema_version = 1
        expected_profile = $ExpectedProfile
        vmap_path = $vmapResolved
        overview_checked = $overviewChecked
        et_tile_count = $etTiles.Count
        world_bounds_count = $worldBoundsList.Count
        snow_mesh_count = $matSnowCount
        rockwall_mesh_count = $matRockwallCount
        nav_walkable_count = $matNavCount
        black_abyss_count = $matBlackCount
        passed = $passed
        checks = @($checks.ToArray())
        errors = @($errors.ToArray())
    }
    Write-Utf8NoBomLocal $JsonOut (($outDoc | ConvertTo-Json -Depth 6) + "`n")
}

if ($passed) {
    Write-Output "[PASS] VMAP geometry verified for profile '$ExpectedProfile': $($checks -join '; ')"
    exit 0
}

foreach ($err in $errors) {
    Write-Output "[FAIL] $err"
}
Write-Output "[FAIL] VMAP geometry verification FAILED for profile '$ExpectedProfile' ($($errors.Count) error(s))."
exit 1
