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

---

## Finding 3 — Non-Deterministic Entity-Keyed `pairs(m.flock)` Formation Slot Ordering in Chen (`winter/chen.lua`)

- **Confidence:** **High (`CODE` + `L2_MOCK_LUA` reproduced bit-exact)** — `m.flock` is keyed by entity table handle `u`, so `pairs(m.flock)` flips formation slot index `i` (and thus `angle` and `ringRadius`) depending on LuaJIT heap addresses across resets/processes.
- **Location:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/chen.lua:290-306`
- **Reproduction Conditions:** `meepo`, `seed=6703`, `team_preset=v4_control_burst`, `gift_mode=draft`, `hero_policy=exported_hero_policy_gen2.lua` at `t=47.20s` (step 372): `chen.flock` yielded `305,170,115` in Run 1/3 (`115.MoveToPosition(521.9987, 289.7281)`) vs `305,115,170` in Run 2 (`115.MoveToPosition(466.9987, 1025.8497)`).
- **Simulation Lab Mitigation:** `wc_runtime.lua` wraps `M.Roster.modules.chen.tick` environment (`setfenv`) so `pairs(m.flock)` iterates deterministically sorted by `u:entindex()` without modifying `winter/`.
- **Suggested Main-Team Fix:** Collect `m.flock` keys into an array and `table.sort` by `entindex()` before computing `angle` and `ringRadius`.

---

## Finding 4 — `Evac.setHooks` Cannot Unregister Hook Slots with `nil` Values (`winter/evacuation.lua`)

- **Confidence:** **High (`CODE` + `L2_MOCK_LUA` reproduced)** — Lua `pairs(hooks)` skips keys whose value is `nil`.
- **Location:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/evacuation.lua:76-83`
- **Reproduction Conditions:** Re-attaching and detaching `GreevilPolicyBridge` across 3 consecutive evacuations caused `onHeroLatched` wrappers to chain recursively (`EV#1 latches=45 -> EV#2 latches=420405 -> EV#3 latches=420381`; 7-evac campaign reported `2,702,312` latches) because `Evac.setHooks(self.origHooks)` skipped `nil` entries and never cleared the prior wrapper.
- **Simulation Lab Mitigation:** `sim_runner.lua` snapshots and explicitly restores all 5 `Evac.hooks` keys (`onEvacStart`, `onHeroLatched`, `onHeroDetached`, `onOldYearDelivery`, `onEvacCleanup`) after `greevilBridge:detach()`.
- **Suggested Main-Team Fix:** Assign the 5 whitelisted hook keys directly (`Evac.hooks[k] = type(hooks[k]) == "function" and hooks[k] or nil`) or expose `Evac.clearHook(name)` / `Evac.replaceHooks(hooks)`.

---

## Note 5 — Track 7A `v3_magic_summon` Seed-14 `no_progress_18s` (NOT a `winter/arena.lua` Main-Game Softlock)

- **Confidence:** **High (`L2_MOCK_LUA` reproduced + frame-level trace verified)**
- **Reproduction Command:** `luajit-cli.exe simulation/lua/sim_runner.lua --full-campaign --team-preset v3_magic_summon --gift-mode draft --hero-policy lua_policy --hero-policy-path simulation/lua/exported_hero_policy_gen2.lua --policy lua_policy --policy-path simulation/lua/exported_horde_policy_gen2.lua --seed 14 --trolls-duration 12 --max-stage-time 180`
- **Observed Result:** `SOFTLOCK_HANG (no_progress_18s)` at `dur=482.30s` inside `trolls` (`pending=0`; `forest`, `mechanical`, `winged`, `jakiro` all cleared cleanly with `runtime_errors=0`, `wipes=0`, `kills=72`, `drafts=8`).
- **Exact Root Cause (Sim Lab bot + R7 `wc_orbit` interaction, NOT `winter/arena.lua` spawn deferral):**
  1. `simulation/lua/hero_policy_bridge.lua:2395,2475-2479`: `h_2` (`techies`, HP `270..364 / 1600`, `< 45%`) selected `EVADE_HAZARD` with zero active hazards and sprinted away from `e_714` (`troll_thief`, hp `297.2/1650`) into the bottom-right corner `(1794.7, -1800)`.
  2. `simulation/lua/hero_policy_bridge.lua:2396,2505-2510`: `h_1` (`lycan`, 100% HP) and `h_3` (`brewmaster`, 100% HP) selected `PEEL_LOW_ALLY` to protect `techies`, which orders `_orderMove(ally.pos + dir * 110)` when `dist2D(hPos, attacker.pos) > 210`, huddling both full-HP melee heroes in the corner (`(1668.3, -1756.6)` and `(1714.4, -1752.4)`) instead of chasing `troll_thief`.
  3. `winter/second_lich.lua:288,486-505` (intentional R7 §17.3.13 design): `h_0` (`lich`, Gift 3 `wc_orbit`) remains `MODIFIER_STATE_INVULNERABLE` orbiting dead target `e_657`'s death point `(680, -630)` awaiting manual `wc_jump` (which `hero_policy_bridge.lua` does not cast when `target == nil`). Combined with `troll_thief` fleeing/flanking (`winter/encounters/trolls.lua:632-638`), zero damage/kills occurred for `18.3s` (`t=464.0..482.3s`).
- **Action Needed:** Main-game `winter/` needs **no change** for this case (unless owner later desires an idle timeout on `wc_orbit`). Simulation Lab follow-up: update `hero_policy_bridge.lua` (out of Track 8A edit scope) so melee `PEEL_LOW_ALLY` engages the attacker when safe and Lich issues `wc_jump` when `wcOrbit.target == nil`.
