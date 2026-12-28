# Winter Coop Simulation Lab — Confirmed Main-Game Findings Report

> **Policy (§10):** Only confirmed, reproducible findings discovered while running **real unmodified Winter Coop Lua code** inside Simulation Lab are logged here for the main team. Simulation Lab does **NOT** modify `files-mentioned-by-the-user-dota/` in `experiment/wc-simulation`. Each finding explicitly states its confidence level (`L2_MOCK_LUA` vs `L3_ENGINE_TECH`).

- **Pinned Base Commit SHA:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (Package 8c game code `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Logged:** 2026-12-28

---

## Finding 1 — Indefinite Pending-Enemy Spawn Deferral When Hero Occupies Spawn Point (`forest` / `stone` / `bears` Continuity Softlock Risk)

- **Confidence:** **High (`CODE` + `L2_MOCK_LUA` reproduced across 3 encounters)** — pure Lua logic in `winter/arena.lua:103-115` (applicable to Source 2 whenever a hero stands near a queued spawn point).
- **Location:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/arena.lua:103-115`
- **Reproduction Conditions:**
  1. `forest`: `luajit-cli.exe simulation/lua/sim_runner.lua --release-campaign --team-preset v2_core --gift-mode draft --seed 42 --trolls-duration 12 --max-stage-time 180` (`t = 105.10s`, 4 heroes alive, 20/21 enemies dead, `pending = 1`, `kind = pinecone`).
  2. `stone`: `luajit-cli.exe simulation/lua/sim_runner.lua --full-campaign --team-preset v2_core --gift-mode draft --seed 33 --trolls-duration 12 --max-stage-time 180` (pre-entry fix run: `t = 76.6s`, 57/57 spawned enemies dead, `pending >= 1`).
  3. `bears`: `luajit-cli.exe simulation/lua/sim_runner.lua --full-campaign --team-preset v2_core --gift-mode draft --seed 22 --trolls-duration 12 --max-stage-time 180` (`t = 49.60s`, 4 heroes alive, 19/19 spawned bears dead, `pending >= 1`).
- **Root Cause:** In `A.update`, when `free(q.p, team)` returns `false` (a hero is standing close to `q.p`), `A.update` sets `q.at = t + 0.5` with **no maximum retry counter and no fallback spawn-point relocation**. If a hero lingers near the queued spawn point (e.g. kiting/holding near a spawn location after clearing all other enemies), the last pending creep defers indefinitely and the encounter cannot complete until the hero walks away.
- **Suggested Main-Team Fix:** After `N` deferrals (e.g., `q.retries >= 6`, `3.0s`), relocate `q.p` to an alternate free spawn point on `ArenaCfg.waveSpawnRadii` (or spawn at `FindClearSpaceForUnit` offset from the blocking hero) so encounters can never softlock on an occupied spawn pad.

---

## Finding 2 — Non-Deterministic Hazard Selection Order in `HordeAI:findNearestHazardEscape`

- **Confidence:** **High (`CODE` + `L2_MOCK_LUA` reproduced)** — pure Lua `pairs()` iteration in `winter/encounters/world_state.lua` consumed linearly by `winter/ai/horde_ai.lua:470-474`.
- **Location:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/ai/horde_ai.lua:470-474`
- **Reproduction Conditions:** Multiple overlapping hero-team hazards (`wc_dash`, `wc_orb`, `pudge_rot`, etc.) on the same enemy unit (e.g., `v2_core`, `seed=42`, `t=3.2s`, `e_117` `BASE_EVADE`).
- **Root Cause:** `findNearestHazardEscape` returns the **first** non-friendly hazard in `world.hazards` whose distance `< hz.radius + 45` rather than actually picking the **nearest** (or highest-severity) hazard with a deterministic `hz.id` tie-break. Because `world.hazards` is populated via `pairs(objects.hazards)`, LuaJIT table hash order can vary across processes.
- **Simulation Lab Mitigation:** `wc_runtime.lua` wraps `manager.world.getSnapshot` to sort `snap.hazards` by `id` (without editing `winter/`).
- **Suggested Main-Team Fix:** Update `HordeAI:findNearestHazardEscape` to pick the true nearest (or highest-severity) overlapping hazard with deterministic `hz.id` tie-break (matching its function name!).
