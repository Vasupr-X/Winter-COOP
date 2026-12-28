# Winter Coop Simulation Lab — Stage H Source 2 Transfer Blueprint

> **GOVERNANCE NOTICE (OWNER-GATED, READ-ONLY SPECIFICATION):**
> - **NO main-game files (`files-mentioned-by-the-user-dota/`) have been modified.**
> - Integrating any trained pure-Lua policy into the live Winter Coop addon requires:
>   1. Explicit owner approval;
>   2. `L3_ENGINE_TECH` compilation & live VScript profiling in Dota 2 Workshop Tools;
>   3. `L4_AUTHOR_PLAYTEST` gameplay acceptance by the owner.
> - All runtime benchmarks below were measured on standalone LuaJIT 2.1 (`L2_MOCK_LUA`), NOT inside the live Source 2 VScript VM (`L3_REQ`).

---

## 1. Zero-Dependency Runtime Guarantee

Every exported policy in `simulation/lua/exported_*_policy*.lua` is a self-contained **pure Lua 5.1 / LuaJIT arithmetic module** verified by automated regex & AST/runtime checks (`simulation/python/tests/test_sim_lab.py`):
- **Zero external dependencies:** No Python, no `ffi`, no `io.*`, no `os.*`, no `debug.*`, no `package.*`, no `require()`, no `loadfile()`/`dofile()`/`loadstring()`, no GPU, no local training server, and no paid/cloud APIs.
- **Zero per-call dynamic heap allocations (interpreter):** Pre-allocated scratch buffers (`_h1`, `_h2`, `_out`, `_probs`) yield **`0.00 B/call`** garbage collection in interpreter mode (`0.02–0.08 B/call` trace overhead for `act`, and `0.16 B/call` / `1.16 KB` retained trace overhead for `mirror_v2.act_sample` under JIT).
- **Numerical parity verified against PyTorch (`< 1e-5` max abs diff, `200/200` argmax agreement)** before export.

---

## 2. Measured LuaJIT CPU & Source 2 Server Frame Budget

Measured via [`simulation/lua/bench_policy_inference.lua`](../lua/bench_policy_inference.lua) (`2,000` warmup + `20,000` timed calls each) in both **JIT-ON** ([`policy_inference_benchmark.json`](../artifacts/policy_inference_benchmark.json)) and **JIT-OFF (`jit.off()`) conservative interpreter mode** ([`policy_inference_benchmark_nojit.json`](../artifacts/policy_inference_benchmark_nojit.json)):

| Policy Module | Architecture | Params | File Size | Pure Lua | JIT-ON (`µs/call`) | Interpreter (`jit.off()`, `µs/call`) | Interpreter GC (`B/call`) |
| :--- | :--- | ---: | ---: | :---: | ---: | ---: | ---: |
| `exported_horde_policy.lua` | `28->64->64->9` | 6,601 | 98.8 KB | YES | `11.65 µs` | `179.00 µs` | `0.00 B` |
| `exported_horde_policy_gen2.lua` | `28->64->64->9` | 6,601 | 98.4 KB | YES | `11.65 µs` | `188.95 µs` | `0.00 B` |
| `exported_horde_policy_gen3.lua` | `28->64->64->9` | 6,601 | 99.3 KB | YES | `11.70 µs` | `253.80 µs` | `0.00 B` |
| `exported_hero_policy.lua` | `44->64->64->10` + Draft `12->32->1` | 8,139 | 123.0 KB | YES | `11.80 µs` | `254.85 µs` | `0.00 B` |
| `exported_hero_policy_gen2.lua` | `44->64->64->10` + Draft `12->32->1` | 8,139 | 123.1 KB | YES | `11.80 µs` | `246.50 µs` | `0.00 B` |
| `exported_hero_policy_gen3.lua` | `55->96->96->10` + Draft `12->32->1` | 16,107 | 239.9 KB | YES | `24.40 µs` | `447.75 µs` | `0.00 B` |
| `exported_director_policy.lua` | `24->64->64->6` (masked) | 6,150 | 93.5 KB | YES | `9.20 µs` | `168.50 µs` | `0.00 B` |
| `exported_mirror_policy.lua` | `32->64->64->8` (`act` / `act_sample`) | 6,792 | 103.7 KB | YES | `10.50 µs` / `10.85 µs` | `231.20 µs` / `238.30 µs` | `0.00 B` |
| `exported_greevil_policy.lua` | `22->48->48->5` | 3,701 | 56.4 KB | YES | `5.80 µs` | `148.35 µs` | `0.00 B` |
| `exported_economy_policy.lua` | `18->48->48->7` (masked, rest phase) | 3,607 | 56.3 KB | YES | `5.65 µs` | `138.50 µs` | `0.00 B` |

### Source 2 30 Hz (`33.33 ms/tick`) Frame-Budget Analysis

| Load Scenario | JIT-ON Spike (`ms` / `% of 33.33ms`) | Interpreter (`jit.off()`) Simultaneous Spike | Recommended Staggered Interpreter Budget |
| :--- | :---: | :---: | :---: |
| **Normal Fight (`32` Horde + `4` Heroes + `1` Director)** | `0.429 ms` (`1.29%`) | `7.201 ms` (`21.60%`) | **`~1.5 ms` (`4.5%`)** with 4–6 enemies/tick round-robin |
| **Evacuation (`16` Greevils + `4` Heroes)** | `0.140 ms` (`0.42%`) | `3.360 ms` (`10.08%`) | **`~1.6 ms` (`4.8%`)** with 4 Greevils/tick stagger |
| **Final Boss (`4` Mirror Copies + `4` Heroes)** | `0.091 ms` (`0.27%`) | `1.939 ms` (`5.82%`) | **`1.94 ms` (`5.8%`)** (no stagger needed) |
| **All Combat Systems Combined (artificial simultaneous peak)** | `0.565 ms` (`1.70%`) | `10.528 ms` (`31.58%`) | N/A (phases are mutually exclusive; Economy runs only during Rest at `<0.14 ms`) |

> **Critical Source 2 Engineering Recommendation (`L3_REQ`):**
> Dota 2's embedded LuaJIT VM frequently aborts JIT compilation across C++ VScript engine calls, so **design for interpreter-mode timings (`jit.off()`)**. Staggering `HordeAI` ML decisions across `4–6` enemies per server tick over the `0.8s` (`24-tick`) order window in `addon_game_mode.lua:364-365` keeps worst-case AI inference below **`5%` of a single 33.33 ms server tick** even if JIT is completely disabled.

---

## 3. Target Module Layout & Safe Feature Flag

When owner approval is granted for a pilot integration, place exported modules in an isolated subfolder with an opt-in kill switch defaulting to **OFF**:

```text
scripts/vscripts/winter/ai/policies/
  policy_guard.lua                 -- Shared pcall + finite-output + fallback wrapper
  exported_horde_policy_gen2.lua   -- (or gen3 for 0.8s live cadence)
  exported_director_policy.lua
  exported_mirror_policy.lua
  exported_greevil_policy.lua
  exported_economy_policy.lua
  exported_hero_policy_gen2.lua    -- (44-D best 4-bot win rate) / gen3 (55-D 18-hero ID)
```

### Mandatory `policy_guard.lua` Contract (Zero-Crash Algorithmic Fallback)
Every inference call in live Winter Coop MUST pass through a fail-safe wrapper so a missing file, `NaN`/`Inf` observation, or schema mismatch **silently and safely falls back to the unmodified algorithmic AI** (logging once per subsystem to avoid console spam):

```lua
-- Blueprint only (not yet added to main addon):
local PolicyGuard = {}
PolicyGuard.ENABLED = {
    horde = false,    -- Owner-gated opt-in switches (all false by default)
    director = false,
    mirror = false,
    greevil = false,
    allied_bots = false,
}

function PolicyGuard.safeAct(sysKey, mod, obs, mask, actDim, extraFn)
    if not PolicyGuard.ENABLED[sysKey] or type(mod) ~= "table" then
        return nil
    end
    for i = 1, #obs do
        local v = obs[i]
        if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
            return nil
        end
    end
    local ok, action = pcall(function()
        if extraFn then return extraFn(mod, obs, mask) end
        if mask then return mod.act(obs, mask) end
        return mod.act(obs)
    end)
    if not ok or type(action) ~= "number" or action ~= action or action < 0 or action >= actDim then
        return nil
    end
    return math.floor(action)
end
```

---

## 4. Per-System Drop-In Integration Hooks (Grounded in Package 8c Code)

| System | Exact Package 8c Integration Point | Observation Adapter Source | Hard Safety Guard & Algorithmic Fallback | Recommended Pilot Order |
| :--- | :--- | :--- | :--- | :---: |
| **`AI Director` v2 PPO** | `winter/ai/director.lua:350-435` (`_updatePacingState`, `_selectMotif`) inside `AIDirector:onTick` | `world.telemetry` (`intensity`, `upcomingThreat`, `teamReserve`, `overloadedCount`), hero HP/alive ratios, live `stateDwell` / `motifDwell` (`24-D` + `6-D` mask) | Hard `6.0s` `MIN_STATE_DWELL_S` mask enforced inside the ML bridge wrapper (complementing native `director.lua:361,369` `transitionCd`/`minStateTime`) + emergency respite override (`hp < 0.38` or `alive <= 2`); **MANDATORY: call `aiDirector:clearOverrides()` and suspend ML decisions the instant `enc.evacuationOpen` or `cancelReinforcements()` fires** (otherwise `director.lua:336-350` overrides suppress `EVAC` and keep spawning waves!). `PolicyGuard.safeAct == nil` or action `5` (`DEFER_BASELINE`) executes unmodified `director.lua` verbatim. Lowest CPU cost (`0.5 Hz`). | **1st (Lowest Risk)** |
| **`MirrorCopies` v2 IL** | `winter/ai/mirror_copies.lua` action selection inside per-copy combat tick (reading live `PlayerProfiler:getActionDistribution`) | `16-D` combat context + `16-D` `PlayerProfiler` summary (`32-D` + `8-D` legality mask) calling `M.act_sample(obs, mask, rngU, 0.85)` | Strict 8-action legality mask (cannot cast CD/OOM/silenced spells); fallback calls existing weighted `PlayerProfiler` heuristic in `mirror_copies.lua`. Active only in Act III Final Boss (`4` copies). | **2nd** |
| **`GreevilAI` v2 CTDE MAPPO** | `winter/ai/greevil_ai.lua` (`planTick` / `pickNavSafeMoveDest` `:135-170`) during `winter/evacuation.lua` | `22-D` canonical `hero -> safeRoom` escape frame + deterministic `unit_parity`/`unit_slot_norm` using ONLY observed positions/velocities | Hard invariants enforced *after* policy intent: `maxLatchedPerHero = 4`, `jumpTriggerDist = 600`, `jumpFixedDist = 800`, `perHeroJumpStagger = 0.65`, `GridNav:IsTraversable` on jump midpoint & destination. Fallback runs unmodified `greevil_ai.lua`. | **3rd** |
| **`HordeAI` Gen-2/3 MAPPO** | `winter/ai/horde_ai.lua` (`decide` / `acquireSlot` `:364-420`) called from `addon_game_mode.lua:364-365` (`Encounters:stepEnemies`) | `28-D` enemy-local obs (role, target dist, ally crowding, `WorldState` hazards, flank openness) | Stagger evaluation `4–6` units/tick across the `0.8s` window; keep `HordeAI`'s `acquireSlot` / `isWalkable` / `hasCrossTargetContention` collision guards; fallback runs unmodified `horde_ai.lua`. | **4th** |
| **Allied Hero Bots + 3×3 Gift Draft + Economy RL** | Dedicated `winter/ai/allied_bot_controller.lua` hooked into `addon_game_mode.lua` ONLY for empty/bot-filled player slots (`1–3` human + `1–3` bot co-op), `winter/gifts.lua` draft prompt, and Rest shop (`winter/economy.lua` / `snowflakes.lua` / `npcs.lua`) | `44-D` (`gen2`) or `55-D` (`gen3` 18-hero unique one-hot) hero obs + `10-D` strict action legality mask + `12-D` per-card `GiftDraftNet` (**`M.pickGift`**) + `18-D` -> `7-D` masked `exported_economy_policy.lua` during Rest | Zero hidden info (no future encounter knowledge); respects identical cast ranges, cooldowns, mana, silence/root/stun states, and release economy rules as human players. **Note:** `gen2` (44-D) currently outperforms `gen3` (55-D) on 4-bot win rate & hazard avoidance (`41.7%` vs `38.3%`, `haz 0.114` vs `0.168`), and `exported_economy_policy.lua` needs progression-only reward tuning before live pilot; L3 native ability binding audit required. | **5th (Highest Scope)** |

---

## 5. Known Sim-to-Real Risks & Mandatory `L3` / `L4` Acceptance Gates

Before promoting ANY system from `experiment/wc-simulation` into the live game:

1. **Sim-to-Real Discrepancies (`CONFORMANCE_AND_GAPS.md`):**
   - **Tick cadence:** Live `addon_game_mode.lua:365` runs `stepEnemies` at `0.8s` (`1.25 Hz`), whereas sim training uses `0.2s–0.8s` Domain Randomization.
   - **3D Source 2 Navmesh & Body-Blocking:** Sim uses 2D `map_nav.lua` + soft hull separation (`ADAPT + SIMPL`); Source 2 `GridNav:IsTraversable`, `DOTA_HULL_SIZE_*` body-blocking, and ramp vision differ (`L3_REQ`).
   - **Native Valve Abilities (`Allied Bots` only):** Sim uses manually tabulated KVs and upgraded Lua proxies (with `brewmaster_primal_split` and `batrider_flaming_lasso` explicitly `SIMPL_PLACEHOLDER`); live Dota 2 executes native C++ Valve abilities directly, so `hero_policy_bridge.lua` order dispatch (`ExecuteOrderFromTable`) must be verified against live C++ cast behaviors (`L3_REQ`).
2. **Mandatory `L3_ENGINE_TECH` Gate (Workshop Tools / Local Codex):**
   - Run `tools/run_validators.ps1` (`L1_STATIC=PASS`, `L2_MOCK_LUA=PASS`) with `WINTER_ML_POLICIES_ENABLED` toggled both `false` and `true`.
   - Profile real VScript server tick time (`vscript_profile` / `cl_showfps` / server tick ms) in Dota 2 Workshop Tools to verify actual VM overhead matches interpreter-mode bounds (`< 5%` tick budget).
   - Verify `0` VScript errors, `0` console spam, and clean `PolicyGuard` fallback when a policy file is intentionally missing or returns an invalid action.
3. **Mandatory `L4_AUTHOR_PLAYTEST` Gate (Owner-Only):**
   - **`AI Director`:** Does pacing feel dramatically varied without abrupt mood whiplash, and do breathers arrive fairly when the team is bruised?
   - **`MirrorCopies`:** Do copies noticeably mirror each human player's aggression/kiting/spell habits rather than feeling like generic bots?
   - **`GreevilAI`:** Do Greevils feel coordinated and readable during Evacuation without unfair unavoidable stunlocks or stuck jumps?
   - **`HordeAI`:** Does the horde flank, surround, and react to hero AoEs believably without clumping or jittering?
   - **`Allied Bots`:** Can 1–3 human players genuinely enjoy clearing Act I–III alongside bot teammates without bots stalling, feeding into telegraphed boss AoEs, or breaking rest/shop flow?
