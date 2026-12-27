# Map Proportions Impact Analysis: `11×11` (`5280×5280`) vs `9×9` (`4320×4320`)

> **Status (`[В]`):** **Under owner review — NOT approved.**  
> Active profile remains **`inner_5280` (`11×11 × 480u = 5280×5280`, half `2640`)** until the owner picks one option (keep `11×11` / **Option A** / **Option B**). **Zero map or config files were edited.**

---

## 1. Core Scale Delta (`480u` ET Tile Preserved)

| Metric | Current `inner_5280` (`11×11`) | Candidate `9×9` | Delta |
|---|---:|---:|---:|
| Destructible court | `5280 × 5280` (`±2640`) | `4320 × 4320` (`±2160`) | `-480u` per side (`-960u` span) |
| Permanent stone curb (`240u`) | `±2640..±2880` (`5760×5760`) | `±2160..±2400` (`4800×4800`) | `-480u` per side |
| Elder Titan tiles | `121` (`gridHalf = 5`) | `81` (`gridHalf = 4`) | `-40` tiles (`-33.1%`) |
| Court area | `27,878,400 u²` | `18,662,400 u²` | `-33.1%` |
| ET `> 50%` restore threshold | `61 / 121` | `41 / 81` | `-20` tiles |
| Tile entity names | `et_tile_-5..5` (`detectFromMap`: `et_tile_5_5`) | `et_tile_-4..4` (`detectFromMap`: `et_tile_4_4`) | New profile ID needed (e.g. `inner_4320`) |

---

## 2. Option A vs Option B

| Dimension | **Option A — Fixed Outer Walls & Rooms** *(Minimal Blast Radius)* | **Option B — Tighten Entire Coliseum `-480u`** *(High Blast Radius)* |
|---|---|---|
| **Outer perimeter walls (`innerWall`)** | Stay at **`4880`** (`S = -120`, buttresses at `4820`) | Move inward to **`4400`** (`S = -600`, buttresses at `4340`) |
| **4 cardinal rooms (`north`/`left`/`right`/`bottom`), Old Year, Evacuation** | **Unchanged** (`north.y=4600`, `left/right=±4430`, `bottom=-4430`, `spawnY=-5230`) | **All shift `-480u` inward** (`north.y=4120`, `left/right=±3950`, `bottom=-3950`, `spawnY=-4750`) |
| **`world_bounds` & overview extent** | **Unchanged** (`±6144`, `scale = 12.0`) | Shrink to `±5664` (`scale = 11.0625`, recalibrate `overview.cjs` & `verify_vmap_geometry.ps1`) |
| **Gap between curb and walls (`Z=0` flat snow terrace)** | **Widens by `+480u` per side** — either keep `800u` ramp (`2400..3200`) and widen flat apron `200→680u` (`3200..3680`, wings `3680..4880` untouched), OR stretch ramp to `1280u` (`2400..3680`, gentler `5.7°` slope). | Keeps exact current `800u` ramp (`2400..3200`), `200u` apron (`3200..3400`), `1000u` wing depth (`3400..4400`). |
| **4 curved stone arcs, 44 pines, ruins (`hall_dressing_cfg.lua`)** | **100% untouched** (zero re-layout; clearances stay identical or wider!). | **All coordinates & clearance checks must be re-laid out** (`nw_bastion`..`sw_ruin`, `COMBAT_PINES`, `COMBAT_CLUTTER`, `VISTA_*`). |
| **Playability risk** | Low — generous flat outer snow terrace for kiting/flanking; ET/Treant/combat shrink cleanly inside `±2160`. | Medium-High — risks tight doorway/arc collisions, camera framing shifts, and extra L3/L4 visual re-acceptance across all 4 rooms. |
| **Recommended if…** | You want tighter central court fights & faster ET collapses **fast and safely** without re-doing room/prop art. | You specifically want the **entire coliseum silhouette** tighter around the `9×9` court and accept a full prop/room/overview re-pass. |

---

## 3. Exact File-by-File Impact Table

| File | Option A (`walls = 4880`) | Option B (`walls = 4400`, `S = -600`) |
|---|---|---|
| `map-generator/build.cjs` (`:12, :281-364`) | Change `courtHalf: 2400`, `etGridHalf: 4` (keep `shift: -120`, `worldBoundsHalf: 6144`); adjust ramp/apron line `:308-309`. | Same + `shift: -600`, `worldBoundsHalf: 5664`, re-check wing accents (`:317-319`), buttresses (`:324-326`), rooms (`:332-357`). |
| `map-generator/frost.cjs` (`:6-8, :29-71`) | Update `courtAperture = 2160`, `courtRimOuter = 2400`, optional `480u` seam check. | Same + `S = -600`, `glowPts` (`:86-88`), start-hall pad markings (`:78-82`). |
| `map-generator/overview.cjs` (`:8, :12, :41-51`) | Update inner square `2880→2400`, `2640→2160` (`extent = 6144`, `scale = 12.0` unchanged). | Same + `S = -600`, `extent = 5664`, `scale = 11.0625`, room rectangles (`:34-36, :59-64`). |
| `content/.../maps/winter_coliseum.vmap` & local VPK | Regenerate + **1 Codex compile (`map`)** required (`81` `func_brush` tiles). | Regenerate + **1 Codex compile (`map`)** required (`81` tiles + moved walls/rooms). |
| `winter/arena_cfg.lua` (`:12-72, :198-223`) | Add/update profile (`courtHalf=2160`, `courtMeshHalf=2400`, `gridHalf=4`, `rimCenterOffset=2280`, `north=2160`, `safeRadius`/`waveSpawnRadii` tuned); `detectFromMap()` checks `et_tile_4_4`. | Same + `coliseumHalf=4400`, `worldBoundsHalf=5664`, all 4 `rooms.*` coords `-480u`. |
| `winter/bosses/treant_cfg.lua` (`:54-67`) | Adjust `maxCoord` (`2240→1760`), `bandRadii`, `cornerBandRadii` to fit `±2160` court. | Same. |
| `winter/bosses/elder_titan.lua` / `elder_titan_cfg.lua` | **Zero algorithm changes** (reads `gridHalf`/`tileSize` from `ArenaCfg.active().et`); review `squareRadii` / `spiritCooldown` tuning. | Same. |
| `winter/hall_dressing_cfg.lua` (`:169-260+`) | Update `RULES.courtHalf = 2160` (and `rampEnd` if ramp moves); **all 4 arcs, 44 pines, clutter & room props stay untouched.** | Re-author `RULES`, `COMBAT_ARCS`, `COMBAT_PINES`, `COMBAT_CLUTTER`, `VISTA_*` for `outerWallInner = 4400` / `rampEnd = 3200`. |
| `winter/hall.lua` (`:36, :138, :368-425`) | Check `profileId` gate & corner rim marker (`:422`) only. | Re-check room/gate offsets and outer-ring prop guards. |
| `winter/ai/observer.lua` (`:188`), `winter/ai/pudge_junior_ai.lua` (`:134`) | Verify `profileId` check and `courtHalf` usage. | Same + re-verify room/doorway patrol bounds. |
| `winter/run.lua` (`:35, :44`), `old_year.lua`, `evacuation.lua` | **Unchanged** (read `ArenaCfg.active()` dynamically). | **Code unchanged**, but `old_year`/`evacuation` world coordinates move `-480u` -> needs fresh L2 + L3 `12/12` GridNav check. |
| `tools/verify_vmap_geometry.ps1` (`:68-86`) & `tools/local_build_contract.ps1` (`:48-52`) | Add/update profile entry (`expectedTileCount = 81`, `courtHalf = 2400`, `apertureHalf = 2160`). | Same + `worldBounds = ±5664`, `overviewPosX/Y/Scale`. |
| Test suites (`check_hall_dressing.lua`, `check_pkg5_et_arena.lua`, `check_pkg5_aa.lua`, `check_evacuation_r7.lua`, `bosses/check_treant.lua`, `test_installer.ps1`) | Update expected tile count (`121→81`), `courtHalf`/`clamp` assertions (`±2440→±1960`), Treant `maxCoord`. | Same + update `check_evacuation_r7` room offsets (`-4430→-3950`) and `check_hall_dressing` arc/wall clearance assertions. |

---

## 4. Decision Needed From Owner
Reply with **one** choice:
1. **Keep `11×11` (`inner_5280`, default)** — zero map rework.
2. **Approve Option A (`9×9`, walls fixed at `4880`)** — state whether to keep `800u` ramp + widen flat snow terrace (`200→680u`) or stretch ramp (`1280u`, `5.7°`).
3. **Approve Option B (`9×9`, tighten walls & rooms to `4400`)** — includes full dressing/overview re-layout.
