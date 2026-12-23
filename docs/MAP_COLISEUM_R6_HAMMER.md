# Winter Coop — R6 Coliseum Map & Valve Hammer Update Guide

Because this remote workstation does not have Source 2 Workshop Tools / Valve Hammer installed, `.vmap` geometry compilation cannot be performed here. Instead, all R6 spatial systems (`winter/evacuation.lua`, `winter/bosses/elder_titan.lua`, `winter/duels.lua`) use **runtime coordinate definitions** aligned with the existing 4 cardinal alcoves in `winter/hall.lua`, and this guide specifies the exact Hammer geometry upgrades needed for full R6 visual fidelity.

## 1. What Works Programmatically on the Current `.vmap` Today
- **3 Equidistant Safe Rooms (`winter/evacuation.lua`)**:
  - `left`: `(-4550, 0, 0)`, `radius = 540`
  - `right`: `(4550, 0, 0)`, `radius = 540`
  - `bottom`: `(0, -4550, 0)`, `radius = 540`
  - Revealed at evacuation start via bright green `range_finder_aoe.vpcf` beacon halo; grants `modifier_invulnerable` inside.
- **Old Year Top Gate (`winter/evacuation.lua`)**: `(0, 4720, 36)` (matches `hall.lua` throne at `(0, 5160, 36)`).
- **Act II Duel Arenas (`winter/duels.lua`)**: Left Arena `(-1400, 0, 0)` and Right Arena `(1400, 0, 0)`.
- **Elder Titan Collapsible Tiles (`winter/bosses/elder_titan.lua`)**: 5×5 logical grid (`tileSize = 480`) registered in `WorldState.unavailableZones` and `Objects` hazards; stepping on a collapsed tile triggers chasm death (`-1` heart, safe-tile respawn).

## 2. Hammer `.vmap` Upgrades Required Locally (Source 2 Workshop Tools)
1. **Coliseum Outer Dimensions (`10,000 × 10,000`)**:
   - Expand walkable arena floor to `[-5000, +5000]` on X and Y with clean spectator walls/colonnades around the perimeter.
   - Ensure `GridNav` connectivity across `(-4550, 0)`, `(4550, 0)`, `(0, -4550)`, and `(0, 4720)`.
2. **Lowered Central Combat Bowl (`6,000 × 6,000`)**:
   - Lower the central `[-3000, +3000]` combat floor by `-128` Z with wide ramps leading cleanly toward Left, Right, Bottom Safe Rooms and Top Old Year Gate (no choke-point nav traps for 16 Greevils or HordeAI!).
3. **3 Equidistant Safe Room Alcoves**:
   - Build symmetric arched doorways at Left `(-4550, 0)`, Right `(4550, 0)`, and Bottom `(0, -4550)` with closable gate props (`prop_dynamic` or `func_door`) that open when `Evac.start()` selects that room.
   - Place the 3 Safe Room Merchant alcoves inside/adjacent to each safe room.
4. **Elder Titan Collapsible Floor Visuals (Optional Enhancement)**:
   - Bind 25 floor mesh props (`et_tile_-2_-2` .. `et_tile_2_2`) to sink `-500` Z when `ET.collapseTile()` fires.
5. **Recompile & Nav Test**:
   - Build map in Hammer (`F9`, Full Compile + GridNav) and verify `hall.lua` startup `[Winter] nav ... path=true` logs for all 4 cardinal points.
