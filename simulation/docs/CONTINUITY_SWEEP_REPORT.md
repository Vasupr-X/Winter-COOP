# Track 9B — 25-Seed All-5-Preset Full Act I–III Continuity & Balance Stress Sweep

> **Scope & Verification Tier:** Headless **`L2_MOCK_LUA`** stress sweep running unmodified Winter Coop `winter/` Lua modules inside Simulation Lab (`experiment/wc-simulation`). No main-game files were modified. No Dota 2 / Steam / Source 2 launch (`L3_ENGINE_TECH` and `L4_AUTHOR_PLAYTEST` remain **NOT RUN**).

- **Runner Script:** [`simulation/python/run_continuity_sweep.py`](../python/run_continuity_sweep.py)
- **Raw Aggregate JSON (strictly finite):** [`simulation/artifacts/continuity_sweep_25ep.json`](../artifacts/continuity_sweep_25ep.json)
- **Sweep Config:** `5 presets × 5 disjoint seeds (7100, 7101, 7102, 7103, 7104) = 25 full Act I–III release-rules campaigns` (`--full-campaign --gift-mode draft --trolls-duration 12 --max-stage-time 180`, `max_workers=5`, wall time **`269.9s`**).
- **All-6 Pure-Lua ML Policies:** `exported_horde_policy_gen3.lua`, `exported_hero_policy_gen2.lua`, `exported_director_policy.lua`, `exported_mirror_policy.lua`, `exported_greevil_policy.lua`, `exported_economy_policy.lua`.
- **Roster Coverage:** **18/18 unique beta heroes** (`batrider, bounty_hunter, brewmaster, chen, drow_ranger, earth_spirit, faceless_void, juggernaut, lich, lycan, primal_beast, puck, pudge, silencer, sven, techies, templar_assassin, wisp`).
- **Retention Policy:** Passing/expected terminal runs (`VICTORY` + `LEGITIMATE_WIPE` = 7 traces) deleted after metric extraction; all `SOFTLOCK_HANG` (3) and `TIMEOUT` (15) traces retained under `simulation/runs/sweep_<preset>_<seed>.json`.

---

## 1. Executive Summary & Stability Gate

| Metric | Result | Target / Expectation |
| :--- | ---: | :--- |
| Total campaigns | `25` | `25` (`5 × 5`) |
| `VICTORY` (`release_campaign_cleared`) | **`6` (24.0%)** | Campaign completable |
| `LEGITIMATE_WIPE` (2nd full wipe under release heart rules) | **`1` (4.0%)** | Legitimate defeat (NOT a softlock) |
| `SOFTLOCK_HANG` (technical inability to progress) | **`3` (12.0%)** | **1 NEW main-game CRITICAL + 2 Sim Lab bot stalls** |
| `TIMEOUT` (`max_stage_time_180s`) | **`15` (60.0%)** | **10 `AIDirector` `EVAC`-override leaks + 5 slow boss fights** |
| `ERROR` (crash / missing or corrupt trace) | **`0` (0.0%)** | `0` |
| `runtime_errors` total (across all 25 campaigns) | **`0`** | `0` |
| `orphans_after_rest` total | **`0`** | `0` |
| Ghost `h_-1` observations / frames | **`0` / `0`** | `0` |

### All-6-AI Runtime Confirmation (Zero Python Runtime Calls)

| AI Policy | Loaded Runs | Stage Reached / Active | Total Decisions | Mean / Campaign |
| :--- | ---: | :--- | ---: | ---: |
| `horde` (`gen3`) | `25 / 25` | Always active | `394,379` | `15,775.16` |
| `hero` (`gen2`) | `25 / 25` | Always active (`12,348` casts) | `308,757` | `12,350.28` |
| `director` (`v2`) | `25 / 25` | Normal fights | `4,059` | `162.36` |
| `mirror` (`v2`) | `25 / 25` | Reached `7 / 25`, active `7 / 7` | `2,094` | `83.76` |
| `greevil` (`v2`) | `22 / 25`\* | Reached `22 / 25`, active `22 / 22` (`6,279` latches) | `215,518` | `8,620.72` |
| `economy` (`v1`) | `25 / 25` | Rest phases | `2,189` | `87.56` |

\*3 campaigns (`v1_classic 7101`, `v2_core 7101`, `v4_control_burst 7103`) hit `max_stage_time_180s` in Stage 1 before reaching any evacuation phase, so `greevil` never needed to attach.

---

## 2. Per-Preset Balance Comparison (18/18 Beta Heroes)

| Preset | Heroes | W / Wipe / Hang / TO / Err | Avg Stages Cleared (TL/33) | Avg Combat Won | Avg Dur (s) | Avg Kills | Avg Deaths | Avg Wipes | Avg Drafts |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `v1_classic` | jugg, puck, bh, sven | `1 / 0 / 0 / 4 / 0` | `14.2` | `4.8` | `623.8` | `205.2` | `18.4` | `0.20` | `6.4` |
| `v2_core` | sven, drow, wisp, pudge | `0 / 0 / 0 / 5 / 0` | `16.6` | `5.8` | `643.6` | `281.2` | `25.0` | `0.00` | `8.8` |
| `v3_magic_summon` | lich, lycan, techies, brew | `1 / 0 / 2 / 2 / 0` | `17.6` | `5.8` | `590.6` | `182.4` | `32.8` | `0.40` | `7.2` |
| `v4_control_burst` | chen, es, ta, fv | `0 / 1 / 1 / 3 / 0` | `18.4` | `6.0` | `577.6` | `267.2` | `28.2` | `0.60` | `8.8` |
| `v5_skirmish` | pb, bat, silencer, sven | **`4 / 0 / 0 / 1 / 0`** | **`29.2`** | **`10.6`** | `778.9` | `242.8` | `35.2` | **`0.00`** | `11.2` |
| **Overall (25 runs)** | **18/18 unique** | **`6 / 1 / 3 / 15 / 0`** | **`19.2`** | **`6.6`** | **`642.9`** | **`235.8`** | **`27.9`** | **`0.24`** | **`8.5`** |

**Important Balance Caveat:** Do **not** misread `v2_core` (`0/5` victories) as weak combat strength. `v2_core` suffered **`0.00` wipes**, posted the **highest average kills (`281.2`)**, and hit `TIMEOUT` in all 5 seeds purely inside normal fights affected by the `AIDirector` `EVAC`-override leak (`winged` ×3, `meepo` ×2; §4.2). Meanwhile `v5_skirmish` (`primal_beast, batrider, silencer, sven`) cleared `4/5` full campaigns (`80%`) with `0` wipes despite having the highest raw hero death count (`35.2`/run — sustained via heavy heart purchasing: `106` hearts / `21.2` per run). `v4_control_burst` recorded the sweep's sole `LEGITIMATE_WIPE` (`seed=7101`, `second_wipe_defeat_in_mechanical`, `14/33` stages cleared, `2` wipes) and `1` critical softlock (`seed=7104`, `mirror_copies`, §4.1).

---

## 3. Economy & Progression Summary

Totals across all 25 campaigns (mean per campaign in parentheses):

- **Gold Awarded (fight rewards only, excludes starting gold & NPC/thief payouts):** `1,402,132` (`56,085.28`/run)
- **Gold Spent:** `1,035,012` (`41,400.48`/run)
- **Items Bought:** `723` (`28.92`/run)
- **Hearts Bought:** **`408` (`16.32`/run)** — dominant recurring gold sink (`v5_skirmish` `106`, `v2_core` `92`, `v3_magic_summon` `88`, `v4_control_burst` `66`, `v1_classic` `56`).
- **Snowflakes Bought:** `125` (`5.00`/run) — uneven across presets (`v2_core` `41`, `v5_skirmish` `33`, `v4_control_burst` `30`, `v3_magic_summon` `11`, `v1_classic` `10`).
- **Defects Removed:** `47` (`1.88`/run)
- **Shards Bought:** `23` (`0.92`/run)
- **Scepters Bought:** **`5` (`0.20`/run)** — very low adoption under `exported_economy_policy.lua` (only `1` in `v1_classic`, `1` in `v4_control_burst`, `3` in `v5_skirmish`; `0` in `v2_core`/`v3_magic_summon`).
- **Rerolls Used:** `33` (`1.32`/run)
- **Mephistopheles Accepted:** `252` (`10.08`/run)
- **Oracle Cards:** `62` (`2.48`/run)
- **Yaykin Eggs:** `9` taken / `5` settled (`0.36` / `0.20` per run; lower settled count partly reflects campaigns ending via `TIMEOUT`/`SOFTLOCK_HANG` before boss settle).

| Preset | `goldSpent` | `items` | `hearts` | `snowflakes` | `defects` | `shards` | `scepters` | `mephisto` | `oracle` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `v1_classic` | `177,837` | `138` | `56` | `10` | `10` | `6` | `1` | `28` | `11` |
| `v2_core` | `208,034` | `127` | `92` | `41` | `10` | `3` | `0` | `50` | `16` |
| `v3_magic_summon` | `206,444` | `156` | `88` | `11` | `6` | `4` | `0` | `38` | `14` |
| `v4_control_burst` | `185,100` | `135` | `66` | `30` | `12` | `4` | `1` | `53` | `11` |
| `v5_skirmish` | `257,597` | `167` | `106` | `33` | `9` | `6` | `3` | `83` | `10` |

**Economy Observation:** Under release rules + `exported_economy_policy.lua`, teams heavily prioritize hearts (`16.32`/run) and Mephistopheles deals (`10.08`/run) while barely purchasing Aghanim's Scepters (`0.20`/run). Because 15 runs stopped early at `TIMEOUT`, total gold/item curves are right-censored; re-running this sweep after fixing the `EVAC`-override leak (§4.2) is required before tuning Scepter/heart prices.

---

## 4. Technical Softlocks, Timeouts & Root-Cause Attribution

None of the 3 `SOFTLOCK_HANG` runs matched **`CONFIRMED_GAME_FINDINGS.md` Finding #1** (`winter/arena.lua:103-115` indefinite pending-enemy deferral).

### 4.1 Confirmed `SOFTLOCK_HANG` Cases (3/25 — All Traces Retained)

1. **NEW CONFIRMED MAIN-GAME CRITICAL SOFTLOCK — `v4_control_burst`, `seed=7104`, `mirror_copies` (`32/33`, `dur=803.2s`, `hash=c29e98c4822be941`)**
   - **Reason:** `boss_dead_encounter_not_completing` (`2` heroes alive, `0` enemies in `arena.foes`).
   - **Trace:** `simulation/runs/sweep_v4_control_burst_7104.json`.
   - **Empirically Reproduced Root Cause (LuaJIT probe):** At `t=789.4s`, ally Chen (`h_0`) cast `wc_tame` on enemy final-boss copy `mirror_1` (`npc_dota_hero_earth_spirit`, `2883.7/3203` HP). `SetTeam` flipped `mirror_1` to `DOTA_TEAM_GOODGUYS (2)`, set `wcTamed=table`, healed it, and removed it from `arena.foes`. At `t=803.2s`, `mirror_0`, `mirror_2`, and `mirror_3` were dead (`team=3`), while `mirror_1` remained alive on `team=2` (`hp=3117.5`), leaving `manager:isComplete() == false` permanently (and unkillable by Radiant heroes).
   - **Exact Main-Game Code Chain (unmodified `winter/`):**
     - `winter/boss_immunity.lua:15,351,363-368` — `INCLUDE_MIRROR_COPIES = false` ⇒ `classifyUnit(copy) == "mirror_copy"` ⇒ `BossImmunity.isBoss(copy)` returns **`false`**.
     - `winter/pack_common.lua:28` — `X.ordinary(u)` checks `not (u.captain or u.elite or BossImmunity.isBoss(u) or u:IsRealHero() or u:IsAncient())` and **omits** `u.boss`, `u.wcCategory == "boss"`, `u.wc == "mirror_copy"`, `u.wcDuelist`, `u.wcSparringBot`, and `u.IsHero()`.
     - `winter/chen.lua:158-167` — `tame` accepts `X.ordinary(u)`, flips team, clears `winterFoe`, removes from `arena.foes`, and adds to `m.flock`.
   - **Engine-Verification Caveat (`L3_ENGINE_TECH`):** In headless `s2_adapter.lua:3870`, `CreateUnitByName("npc_dota_hero_*", ..., DOTA_TEAM_BADGUYS)` has `_playerId = -1` so `IsRealHero() == false`. Whether Source 2 Dota 2 returns `false` for `IsRealHero()` on non-owned hero copies created via `CreateUnitByName` is **unverified in-engine** — `X.ordinary(u)` should still explicitly reject `u.boss`, `u.wcCategory == "boss"`, `u.wc == "mirror_copy"`, `u.wcDuelist`, `u.wcSparringBot`, and `u:IsHero()` regardless.
   - **Suggested Main-Team Fix:** Tighten `X.ordinary(u)` in `winter/pack_common.lua:28` to exclude bosses, mirror copies, duelists/sparring bots, and heroes (same safeguard should be checked at every other `X.ordinary` callsite).

2. **`v3_magic_summon`, `seed=7103`, `aa` (`9/33`, `dur=269.1s`, `hash=a617dccdd62eac32`) — Sim Lab Hero-Bot Stall (NOT `winter/arena.lua`)**
   - **Reason:** `no_progress_18s` (`1` hero alive, `1` enemy `aa_boss`).
   - **Trace:** `simulation/runs/sweep_v3_magic_summon_7103.json`.
   - **Observed Cause:** `h_0` (`lich`) and `h_1` (`lycan`) remained dead in the safe room (`y=4298`, `0` hearts). After `h_2` (`techies`) died at `t=236.5s`, lone low-HP `h_3` (`brewmaster`, `15→160` HP) continuously picked `EVADE` against `aa_boss` (`12,201→12,283` HP) with zero attacks/damage for `18s`.
   - **Ancillary Continuity Note:** During `evac_ghost`, all 4 heroes died at `t=224.2..226.8s` with `hearts=0` inside the safe room, yet `evac_ghost` cleared at `t=229.0s` (no team wipe) and `h_2` respawned at `(0, -4430)` while `h_3` executed `eco_rl:BUY_HEART` ×3 while dead and revived at `t=230.9s`. Worth auditing `sim_runner.lua:1495-1512` wipe timing during `evacuation` and `economy_policy_bridge.lua` dead-hero heart purchasing.

3. **`v3_magic_summon`, `seed=7102`, `meepo` (`17/33`, `dur=591.0s`, `hash=34e830f8c75d192e`) — Sim Lab Kite Stall + `EVAC`-Override Leak (NOT `winter/arena.lua`)**
   - **Reason:** `no_progress_18s` (`1` hero alive, `52` Meepos alive).
   - **Trace:** `simulation/runs/sweep_v3_magic_summon_7102.json`.
   - **Observed Cause:** From `t=573.0..591.0s`, lone `h_3` (`brewmaster`, `20→301` HP) continuously selected `EVADE` while `40→52` Meepos chased at `min_dist=43..46` without finishing him (attack-windup cancellation vs moving hero under `HOLD_STR`). Simultaneously, enemy count grew `+12` (`40→52`) well past `t=443.2s` (`evacuation opened`) due to the `AIDirector` `EVAC`-override leak below.

### 4.2 Root Cause of `TIMEOUT` Cases (15/25 — All Traces Retained)

- **10 Normal-Fight Timeouts (`winged` ×5, `meepo` ×4, `stone` ×1) — `AIDirector:forcePacingState` `EVAC`-Suppression Leak:**
  - `v1_classic 7101 (winged)`, `v2_core 7101/7102/7104 (winged)`, `v5_skirmish 7104 (winged)`, `v2_core 7100/7103 (meepo)`, `v4_control_burst 7100/7102 (meepo)`, `v4_control_burst 7103 (stone)`.
  - **Code Chain:** `simulation/lua/sim_runner.lua:1355-1366` keeps running `directorBridge:applyAction` every `2.0s` even after `reinfCancelled = true` and `encSt.endsAt = now` (`trollsDuration = 12s`). `director_policy_bridge.lua:738` calls `dir:forcePacingState(...)`, and **`winter/ai/director.lua:336-350`** returns immediately on `if self.overrides.pacingState` **before** checking `enc.evacuationOpen` or `enc.remaining <= 0`. Because `director.lua:555` gates reinforcements on `self.pacingState == EVAC/DONE` (not `enc.evacuationOpen`), `AIDirector` kept spawning reinforcements indefinitely until the `180s` cap.
  - **LuaJIT Re-Probes (3 Stage-1 runs confirmed `pend=0`, NOT Finding #1):**
    - `v1_classic 7101 (winged)`: `15` post-start `[WC] wave 1 scheduled` waves, `reinf=false`, `endsAt=22.1`, `t=190.1`, `alive=34`, `pend=0`, `kills=58`.
    - `v2_core 7101 (winged)`: `12` `[WC] wave 1 scheduled` waves, `reinf=false`, `endsAt=22.1`, `t=190.1`, `alive=8`, `pend=0`, `kills=66`.
    - `v4_control_burst 7103 (stone)`: `13` `[WC] wave 1 scheduled` waves, `reinf=false`, `endsAt=22.1`, `t=190.1`, `alive=5`, `pend=0`, `kills=128`.
  - *(Epistemic note: the remaining 7 normal-fight timeouts were not individually re-probed for `pend=0`; all exhibited the same post-12s wave-count escalation in trace frames.)*
  - **Fix Needed (Both Repos):**
    1. **Sim Lab (`sim_runner.lua:1355`):** Stop calling `directorBridge:applyAction` (and detach/clear `forcePacingState`) once `reinfCancelled == true`.
    2. **Main Game API Safety (`winter/ai/director.lua:336-350, 554-569`):** Check `enc.evacuationOpen` / `enc.remaining <= 0` **before** honoring `self.overrides.pacingState`, and reject `c.kind == "reinforce"` whenever `enc.evacuationOpen == true` so any future ML director or test tool can never suppress evacuation end-of-fight.

- **5 Boss-Fight Timeouts (`ogre_duo` ×4, `enigma` ×1) — Genuine Slow Boss DPS / Attrition Cap:**
  - `directorBridge` is **not** attached during boss fights. These 5 runs simply hit `max_stage_time_180s` mid-fight:
    - `v1_classic 7100` (`ogre_duo`, `2` heroes vs `1` boss, `dur=482.5s`)
    - `v1_classic 7102` (`ogre_duo`, `4` heroes vs `ogre_brute` `2,939/14,000` HP, `dur=399.6s`)
    - `v1_classic 7103` (`ogre_duo`, `1` hero vs `ogre_brute` `14,000` + `ogre_frostmage` `6,357`, `dur=791.4s`)
    - `v3_magic_summon 7104` (`ogre_duo`, `1` hero vs `ogre_brute` `2,976/14,000` HP, `dur=360.4s`)
    - `v3_magic_summon 7101` (`enigma`, `2` heroes vs `enigma_boss` `6,497/14,200` + `6` eidolons, `dur=715.5s`)

---

## 5. Complete 25-Run Table

| Preset | Seed | Outcome | Reason | Cleared (TL/33) | Dur (s) | Kills | Deaths | Wipes | Hash |
| :--- | ---: | :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| `v1_classic` | `7100` | `TIMEOUT` | `max_stage_time_180s_in_ogre_duo` | `9/33` | `482.5` | `102` | `14` | `0` | `5a6a40b7ef7195e8` |
| `v1_classic` | `7101` | `TIMEOUT` | `max_stage_time_180s_in_winged` | `0/33` | `180.1` | `58` | `0` | `0` | `2d5104627767d613` |
| `v1_classic` | `7102` | `TIMEOUT` | `max_stage_time_180s_in_ogre_duo` | `9/33` | `399.6` | `90` | `11` | `0` | `36958652d900bf94` |
| `v1_classic` | `7103` | `TIMEOUT` | `max_stage_time_180s_in_ogre_duo` | `20/33` | `791.4` | `285` | `29` | `1` | `2113f3d490957a31` |
| `v1_classic` | `7104` | `VICTORY` | `release_campaign_cleared` | `33/33` | `1265.4` | `491` | `38` | `0` | `55f79e1a9fc88011` |
| `v2_core` | `7100` | `TIMEOUT` | `max_stage_time_180s_in_meepo` | `29/33` | `1007.7` | `450` | `45` | `0` | `07cb5611c6ca5375` |
| `v2_core` | `7101` | `TIMEOUT` | `max_stage_time_180s_in_winged` | `0/33` | `180.1` | `66` | `0` | `0` | `5cb9657a4c53f54f` |
| `v2_core` | `7102` | `TIMEOUT` | `max_stage_time_180s_in_winged` | `26/33` | `1011.0` | `432` | `42` | `0` | `e862a269f4e19653` |
| `v2_core` | `7103` | `TIMEOUT` | `max_stage_time_180s_in_meepo` | `14/33` | `539.9` | `278` | `22` | `0` | `9e07fc620126b608` |
| `v2_core` | `7104` | `TIMEOUT` | `max_stage_time_180s_in_winged` | `14/33` | `479.2` | `180` | `16` | `0` | `289444cdcfada4b3` |
| `v3_magic_summon` | `7100` | `VICTORY` | `release_campaign_cleared` | `33/33` | `1017.0` | `298` | `68` | `1` | `901eeb96ba13357f` |
| `v3_magic_summon` | `7101` | `TIMEOUT` | `max_stage_time_180s_in_enigma` | `20/33` | `715.5` | `237` | `39` | `1` | `27c64af982a71040` |
| `v3_magic_summon` | `7102` | `SOFTLOCK_HANG` | `no_progress_18s` (`meepo`) | `17/33` | `591.0` | `242` | `27` | `0` | `34e830f8c75d192e` |
| `v3_magic_summon` | `7103` | `SOFTLOCK_HANG` | `no_progress_18s` (`aa`) | `9/33` | `269.1` | `75` | `15` | `0` | `a617dccdd62eac32` |
| `v3_magic_summon` | `7104` | `TIMEOUT` | `max_stage_time_180s_in_ogre_duo` | `9/33` | `360.4` | `60` | `15` | `0` | `65d19e5801643ab4` |
| `v4_control_burst` | `7100` | `TIMEOUT` | `max_stage_time_180s_in_meepo` | `29/33` | `881.2` | `422` | `51` | `1` | `667955ed78ec09a6` |
| `v4_control_burst` | `7101` | `LEGITIMATE_WIPE` | `second_wipe_defeat_in_mechanical` | `14/33` | `358.8` | `140` | `30` | `2` | `30542020a6e17d81` |
| `v4_control_burst` | `7102` | `TIMEOUT` | `max_stage_time_180s_in_meepo` | `17/33` | `664.7` | `406` | `26` | `0` | `4ac2cc51d6cd73fd` |
| `v4_control_burst` | `7103` | `TIMEOUT` | `max_stage_time_180s_in_stone` | `0/33` | `180.1` | `128` | `0` | `0` | `2200d05b7e7aaace` |
| `v4_control_burst` | `7104` | `SOFTLOCK_HANG` | `boss_dead_encounter_not_completing` (`mirror_copies`) | `32/33` | `803.2` | `240` | `34` | `0` | `c29e98c4822be941` |
| `v5_skirmish` | `7100` | `VICTORY` | `release_campaign_cleared` | `33/33` | `784.4` | `237` | `40` | `0` | `c50c276aa2ab8da3` |
| `v5_skirmish` | `7101` | `VICTORY` | `release_campaign_cleared` | `33/33` | `968.1` | `353` | `40` | `0` | `85976183f6e2c7ab` |
| `v5_skirmish` | `7102` | `VICTORY` | `release_campaign_cleared` | `33/33` | `761.5` | `221` | `43` | `0` | `6942c3ef48c4130a` |
| `v5_skirmish` | `7103` | `VICTORY` | `release_campaign_cleared` | `33/33` | `949.7` | `279` | `36` | `0` | `00bd0bca9e8b26e4` |
| `v5_skirmish` | `7104` | `TIMEOUT` | `max_stage_time_180s_in_winged` | `14/33` | `430.6` | `124` | `17` | `0` | `c3c999ecd16e2acd` |

---

## 6. Recommended Next Actions (Out of Track 9B Scope)

1. **Main Team (CRITICAL):** Tighten `X.ordinary(u)` in `winter/pack_common.lua:28` to exclude `u.boss`, `u.wcCategory == "boss"`, `u.wc == "mirror_copy"`, `u.wcDuelist`, `u.wcSparringBot`, and `u.IsHero()` (plus log as Finding 5 in `CONFIRMED_GAME_FINDINGS.md`).
2. **Main Team (Safety Guard) + Sim Lab (`sim_runner.lua:1355`):** Guard `AIDirector:_updatePacing` and `filterCandidates` (`winter/ai/director.lua:336-350, 554-569`) against `overrides.pacingState` suppressing `EVAC`, and stop invoking `directorBridge:applyAction` once `reinfCancelled == true` in `sim_runner.lua`.
3. **Sim Lab QA Follow-up:** Fix lone low-HP `brewmaster` continuous `EVADE` stall in `hero_policy_bridge.lua`, audit `evac_ghost` wipe timing + dead-hero `BUY_HEART`, and re-run `run_continuity_sweep.py` to get uncensored full-campaign balance and Scepter/heart economy curves.
