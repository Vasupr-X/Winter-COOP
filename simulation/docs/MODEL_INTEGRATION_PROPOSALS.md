# Winter Coop Simulation Lab — Model Integration Proposals (Owner Mandate §12)

> **Scope & Epistemic Boundary:** This document provides per-model technical integration proposals for the **8 Winter Coop AI systems** (16 exported pure-Lua modules across frozen Package 8c controls and Phase 2 Package 9 v1 retrains).
> **NO main-game files were modified for ML integration.** Every verdict reflects **`L1_STATIC` / `L2_MOCK_LUA`** evidence only. **`L3_ENGINE_TECH`** (Source 2 Workshop Tools / `WcDotaBridge` live profiling) and **`L4_AUTHOR_PLAYTEST`** (owner in-game acceptance) remain **`NOT_RUN`** for every learned policy.

---

## 1. Executive Summary Matrix (8 AI Systems)

| # | AI System | Recommended Artifact | Obs / Act / Arch | Pure Lua / GC | CPU (`jit` / `joff` µs/call) | Verdict |
| :---: | :--- | :--- | :--- | :---: | :---: | :--- |
| 1 | **BossAI** | [`exported_boss_tactics_pkg9_v1.lua`](../lua/exported_boss_tactics_pkg9_v1.lua) | `28 -> 64 -> 64 -> 5` | PASS / `0.00 B` | `10.27` / `177.00` | **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`** |
| 2 | **AI Director** | [`exported_director_policy_pkg9_v1.lua`](../lua/exported_director_policy_pkg9_v1.lua) | `24 -> 64 -> 64 -> 6` (masked) | PASS / `0.00 B` | `9.33` / `163.50` | **`READY_FOR_L3_PILOT`** |
| 3 | **HordeAI** | [`exported_horde_policy_pkg9_v1.lua`](../lua/exported_horde_policy_pkg9_v1.lua) | `32 -> 64 -> 64 -> 9` | PASS / `0.00 B` | `10.00` / `214.00` | **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`** |
| 4 | **MirrorCopies** | [`exported_mirror_policy.lua`](../lua/exported_mirror_policy.lua) *(frozen Pkg8c v2)* | `32 -> 64 -> 64 -> 8` (`act_sample`) | PASS / `0.00 B` | `10.53` / `284.00` (`sample`) | **`READY_FOR_L3_PILOT`** |
| 5 | **PudgeJuniorAI** | [`exported_pudge_junior_weights.lua`](../lua/exported_pudge_junior_weights.lua) *(frozen Pkg8c)* | `14` Utility AI table weights | PASS / `0.00 B` | `0.00` / `0.00` (`apply`: `0.20`/`0.80`) | **`READY_FOR_L3_PILOT`** |
| 6 | **Economy & Shop RL** | [`exported_economy_policy.lua`](../lua/exported_economy_policy.lua) *(frozen Pkg8c v1)* | `18 -> 48 -> 48 -> 7` (masked) | PASS / `0.00 B` | `5.60` / `166.00` *(rest-only)* | **`READY_FOR_SHADOW_PILOT`** |
| 7 | **Allied Heroes** | [`exported_hero_policy_pkg9_v1.lua`](../lua/exported_hero_policy_pkg9_v1.lua) | `55 -> 96 -> 96 -> 10` + `pickGift(12->32->1)` | PASS / `0.00 B` | `24.73` / `479.00` (`pickGift`: `3.33`/`48.0`) | **`NEEDS_TUNING` (DO NOT INTEGRATE YET)** |
| 8 | **GreevilAI** | [`exported_greevil_policy.lua`](../lua/exported_greevil_policy.lua) *(frozen Pkg8c v2)* | `22 -> 48 -> 48 -> 5` | PASS / `0.00 B` | `5.73` / `125.50` | **`NEEDS_TUNING` (DO NOT INTEGRATE YET)** |

*Frozen Base / Sync Reference:* Game Package 9 sync `origin/dev/r7-pkg9-dec28` (`d58e54fd551673092050b484c015ebe914bcceda`, reviewed game commit `40f4d4be6e7242888fafab662f392169ef041efc`) with §§3–5.1 patch applied in Simulation Lab; frozen Package 8c control group tag `sim-lab/pkg8c-baseline-stage9` (`c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`).

---

## 2. Per-Model Technical Proposals & Evidence

### 2.1 BossAI — `exported_boss_tactics_pkg9_v1.lua` (28-D) — **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`** *(downgraded after Independent Red-Team Audit §13)*
- **Source Report:** [`artifacts/boss_tactics_pkg9_report.json`](../artifacts/boss_tactics_pkg9_report.json) (Group-DRO paired counterfactual optimization; `144` unseen episodes on seeds `9601..9608`, `n = 48`/policy, `3 bosses × 2 presets`).
- **Comparison vs Scripted Baseline & Frozen Pkg8c Control (`exported_boss_tactics_policy.lua`, 16-D):**
  - **Overall dramatic score:** `baseline = 0.6244 ± 0.0105`, `pkg8c_hybrid_16d = 0.6409 ± 0.0051` (`+0.0165`, CI `[-0.0003, +0.0334]`, `t = +1.97`, n.s.), **`pkg9_hybrid_28d = 0.6679 ± 0.0086`** (**`Δ vs base = +0.0436`, 95% CI `[+0.0351, +0.0521]`, `t = +10.31`, `47/48` wins**; **`Δ vs pkg8c = +0.0271`, CI `[+0.0154, +0.0387]`, `t = +4.68`, `34/48` wins**).
  - **Overall hero deaths:** `baseline = 0.3125`, `pkg8c_hybrid_16d = 0.4375`, **`pkg9_hybrid_28d = 0.2500`**.
  - **Resolved Package 9 zero-shot Razor & Enigma degradation (`v2_core`):**
    - In zero-shot (`pkg9_zeroshot_benchmark.json`), frozen 16-D Pkg8c degraded on `enigma/v2_core` (`-0.0493, t=-2.08`) and `razor/v2_core` (`-0.0514, t=-7.08`) due to missing boss-ID features and blind 1 Hz `MoveToTargetToAttack` overrides.
    - With mechanic-safe `obsVersion=2` (28-D) and Group-DRO, **all 6/6 `(boss, preset)` cells beat baseline with 95% CI strictly > 0**:
      - `ogre_duo/v2_core`: `+0.0320` `[+0.0194, +0.0445]` (`t = +6.04`)
      - `ogre_duo/v4_control_burst`: `+0.0235` `[+0.0179, +0.0290]` (`t = +10.05`)
      - `enigma/v2_core`: `+0.0555` `[+0.0268, +0.0842]` (`t = +4.57`)
      - `enigma/v4_control_burst`: `+0.0688` `[+0.0390, +0.0987]` (`t = +5.45`)
      - `razor/v2_core`: `+0.0163` `[+0.0106, +0.0221]` (`t = +6.76`)
      - `razor/v4_control_burst`: `+0.0653` `[+0.0572, +0.0734]` (`t = +19.01`)
  - **Per-boss means (`n = 16`/boss):**
    - `ogre_duo`: `base 0.6494` / `pkg8c 0.6479` / **`pkg9 0.6771`** (`+0.0277` vs base, `+0.0292` vs pkg8c).
    - `enigma`: `base 0.5857` / `pkg8c 0.6269` / **`pkg9 0.6479`** (`+0.0622` vs base, `+0.0209` vs pkg8c).
    - `razor`: `base 0.6380` / `pkg8c 0.6479` / **`pkg9 0.6788`** (`+0.0408` vs base, `+0.0310` vs pkg8c).
  - **Strict Safety & Parity:** `telegraph_violations_total = 0`, `mutated_boss_stats_total = 0`, `boss_cc_leaks_total = 0` (`4,031` CC blocked under pkg9 policy), `runtime_errors_total = 0`, export `max_abs_diff = 1.4305e-06` (`300/300` argmax), closed-loop `py_vs_lua_diff = 0.0` on all 3 bosses (`ogre_duo`, `enigma`, `razor`).
  - **CPU Cost (`1.0 Hz` / `1 call/s`):** `0.0003 ms/tick` (JIT) / **`0.0059 ms/tick` (`joff`)** — negligible (`0.018%` of 33.33 ms tick).
- **Honest Caveats, Red-Team Audit Findings & Limitations (Why Downgraded to Shadow Pilot Pending Clean Ablation):**
  - **Metric Conflation (Red-Team MAJOR #2):** In `boss_tactics_bridge.lua`, `_recordHeroTargetSelection(pid)` injects synthetic target-selection events into `recentHitEvents` alongside real boss-damage hits, which drives `target_pressure_spread` UP while real `episode_hit_entropy` *dropped* on `enigma/v2_core` (`-0.0693, t = -2.65, 2/8 wins`) and `ogre_duo/v4_control_burst` (`-0.1320, t = -3.43, 1/8 wins`; `episode_target_entropy -0.2071, t = -32.52`). Must split `recentHitEvents` (real damage only) from `targetSelectionEvents` and re-evaluate in Wave 4!
  - **Confounded Safety-Gate Attribution:** `obsVersion = 2` bundles the 28-D MLP with `_isBossMechanicSafe` + removal of blind 1 Hz `MoveToTargetToAttack` + `1.0–2.0s` cooldowns. `razor/v2_core` chooses `DEFER_BOSS_AI` `97.78%` (`352/360`) yet gains `+0.0163`. A clean `v2_safety_gate + always_DEFER` ablation is required before live L3 rollout.
  - **Selection & GroupDRO Caveats:** Validation `strict_feasible = false` (`selection_mode = "BEST_MINIMAX_OBJECTIVE_NO_STRICT_FEASIBLE"`, `ogre_duo/v2_core` val delta `-0.0139`), GroupDRO collapsed weight `0.9761` onto `razor/v2_core` (`0.0` on `ogre_duo/v4` & `enigma/v4`), and `safe_target_switches` report stats had a zero-variance edge (`paired_std = 0.0, ci95 = [1.0, 1.0]`).
  - On `enigma/v2_core`, mean hero deaths rose (`0.500` baseline → `1.125` pkg8c → **`1.375` pkg9**; raw 8-seed `pkg9` death counts `[0,2,2,2,1,3,0,1]`). Overall `enigma` hero-death delta vs baseline is `-0.125` (`t = -0.38`, n.s.) because `enigma/v4_control_burst` improved (`-1.12`).
  - `SPLIT_TEAM_ZONE` and `PRESSURE_LOW_HP_SAFE` had **`0.0%`** share across unseen evaluation (`ogre_duo/v4` and `enigma/v4` were `100%` `FOCUS_BACKLINE_RANGED`; overall `FOCUS_BACKLINE_RANGED 53.1%`, `DEFER_BOSS_AI 37.5%`, `PRESSURE_NEAREST 9.3%`).
  - Training covered `ogre_duo`, `enigma`, `razor`; the other 4 regular bosses (`treant`, `elder_titan`, `aa`, `jakiro`) fall back to the `other` one-hot (`obs[20]=1`) and must remain on `DEFER_BOSS_AI` until trained specifically.
- **Prerequisite for Promotion:** Separate real damage hits from target-selection events in `boss_tactics_bridge.lua`, run `v2_safety_gate + always_DEFER` ablation, and keep strictly limited to non-cast target hints (`selectAttack`/`selectTarget`/`selectUnitBehavior`) with `DEFER_BOSS_AI` forced during casts/channels/recovery.

---

### 2.2 AI Director — `exported_director_policy_pkg9_v1.lua` (24-D) — **`READY_FOR_L3_PILOT`**
- **Source Report:** [`artifacts/director_pkg9_report.json`](../artifacts/director_pkg9_report.json) (`24` paired unseen episodes/policy across 6 encounters incl. unseen `stone`; seeds `16001..16004`).
- **Comparison vs Scripted Baseline & Frozen Pkg8c Control (`exported_director_policy.lua`, 24-D v2):**
  - **Drama score:** `baseline = +0.0531 ± 0.0211`, `director_v2_pkg8c = +0.1979 ± 0.0183`, **`director_pkg9_v1 = +0.2246 ± 0.0229`**.
  - **Paired `pkg9_v1 - baseline`:** **`+0.1715`** (`95% CI [+0.1183, +0.2247]`, **`t = +6.67`**, `n = 24`); `motif_variety_share_of_delta = 38.0%` (`< 50%`, driven mainly by `r_respite_fairness +0.5674, t = +11.68`).
  - **Wipe rate & deaths:** wipes dropped **`83.33% → 66.67% (v2) → 45.83% (pkg9_v1)`**; hero deaths `3.83 → 3.29 → 2.79`.
  - **Anti-strobing & Safety:** `cap_violations = 0` (after `director_policy_bridge.lua:219` `liveCap` fix), `illegal_action_fallbacks = 0`, `runtime_errors = 0`, `motif_switches = 4.42` (`max = 8.0 ≤ 8`), `avg_dwell_s = 7.80s ≥ 6.0s`.
  - **Parity:** export `max_abs_diff = 5.245e-06` (`200/200` argmax), closed-loop **`py_vs_lua_max_episode_drama_diff = 0.0`**.
  - **Zero-shot context:** On `pkg9_zeroshot_benchmark.json`, before the `liveCap` bridge fix, `director_v2` logged `164` false cap violations (baseline `233`) because of hardcoded `64` vs Act I–III `80/100/120`, while keeping `+0.1110 (t = +6.50)` delta over baseline.
  - **CPU Cost (`0.5 Hz` / `1 call per 2.0s`):** `0.0002 ms/tick` (JIT) / **`0.0027 ms/tick` (`joff`)** — negligible (`0.008%` of tick).
- **Honest Caveats:**
  - Paired delta **`pkg9_v1 - v2_pkg8c` is `+0.0267` (`95% CI [-0.0175, +0.0709]`, `t = +1.25`)** — directional improvement (especially on unseen `stone` and `ghost`), **statistically non-significant at `n = 24`**.
  - **Narrow Policy Regime & Dwell Minimum (Red-Team Minor #1):** Across the 24 unseen episodes, `BUILD_PRESSURE = 0%`, `ESCALATE_CREST = 0%`, `CREST state = 0%`, `crisis motif = 0%`, and `pacing_space_rate_healthy = 5.02%`. While mean `avg_dwell_s = 7.80s >= 6.0s`, **`min avg_dwell_s = 5.122s`** occurred on a non-truncated run (`bears` seed `16001`, `duration = 46.1s`, `motif_switches = 8`, `emergency_switches = 2`).
  - **Mandatory Main-Game Guard (Confirmed Finding #6):** Always clear overrides (`clearOverrides()` / `overrides.pacingState = nil`) when `evacuationOpen` triggers (`winter/ai/director.lua:336-350`).

---

### 2.3 HordeAI — `exported_horde_policy_pkg9_v1.lua` (32-D) — **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`** *(downgraded after Independent Red-Team Audit §13)*
- **Source Report:** [`artifacts/horde_pkg9_report.json`](../artifacts/horde_pkg9_report.json) (`135` unseen paired episodes: `5 policies × 9 encounters × 3 seeds 13001..13003`, `v1_classic`, `pkg9` density, `35.0s`).
- **Comparison vs Scripted Baseline & Frozen Pkg8c Controls (`gen1/gen2/gen3`, 28-D):**
  - **Unseen Gates:** **`10/10 PASS`**, `runtime_errors = 0` across all 5 policies, `step_sync` exact parity `true` (`3/3` cases, `mean_reward_diff = 0.0`), export `max_abs_diff = 1.161e-06` (`200/200` argmax).
  - **Reward (`n = 27`/policy, apples-to-apples):**
    - `baseline`: `r_v1 = +0.0616`, `r_v2 = +0.1454`, `deaths = 3.37`, `kills = 46.1`, `hzA = 0.000`.
    - `gen1_pkg8c`: `r_v1 = +0.0777`, `r_v2 = +0.1655`, `JSD = 0.0857 bits`, `hzA = 0.006`.
    - `gen2_pkg8c`: `r_v1 = +0.0794`, `r_v2 = +0.1636`, `JSD = 0.0952 bits`, `hzA = 0.005`, `clump = 0.607`.
    - `gen3_pkg8c`: `r_v1 = +0.0854`, `r_v2 = +0.1764`, `JSD = 0.0466 bits`, `hzA = 0.024`.
    - **`pkg9_v1` (32-D):** **`r_v1 = +0.0993`** (**`Δ vs base = +0.0377, t = +2.55`**), **`r_v2 = +0.2093`** (**`Δ vs base = +0.0639, t = +2.94`**), `role_fidelity = 0.617` (`+0.0393, t = +3.07`), `stall = 0.024` (`-0.0106, t = -2.05`).
  - **Global Action Spread & Cross-Encounter Divergence (See Red-Team Caveats Below!):**
    - Global normalized entropy **`H_norm = 0.8190`** (dominant global action `FLANK_LEFT = 26.36%`, bilateral `FLANK_RIGHT = 16.58%` [`9.78pp` L/R asymmetry], `KITE = 21.06%`, `SWITCH_ALT = 16.07%`, `CLUSTER = 7.71%`, `ORBIT = 0.94%`, **`COORDINATED_HOLD_STRIKE (A8) = 0.01%`**).
    - Cross-encounter divergence **`JSD = 0.3971 bits` (`L1 = 1.1344`) — `8.5×` higher than Gen-3 (`0.0466 bits`)**, though partly inflated by distinct per-encounter collapses (see Caveat #1 below).
    - Hazard evasion (`A7` when `hazardProx >= 0.30`): **`23.1%` (`~10×` Gen-3 `2.4%`)**, **BUT** actual `hazard_exposure_rate` was unchanged vs `gen1_pkg8c` (`delta = +0.00007, t = +0.025`).
  - **Zero-shot context (`pkg9_zeroshot_benchmark.json`):** Density shift `legacy -> pkg9` dropped all frozen 28-D models by `-0.189..-0.212` (`t ∈ [-7.33, -6.48]`) due to `obs[20]` saturation, which `obsV2` (32-D log-normalized density) directly fixed.
- **Honest Caveats & Red-Team Findings (Why Shadow-Only Pending Outcome-Reward `pkg9_v2`):**
  1. **Direct Action-ID Shaping & Per-Encounter Collapses (Red-Team MAJOR #3):** `rewardVersion = 2` (`horde_policy_bridge.lua:1407-1492`) applied direct `curAct` bonuses (`A1/A2 +0.06`, `A6 +0.12/+0.08`, `A7 +0.16/-0.10`), which drove `A7` selection to `23.1%` without reducing real `hazard_exposure_rate` vs `gen1`. Furthermore, **per-encounter collapse persists**: `ghost` collapsed to **`96.94% STANDOFF_KITE_SMART` (`H_norm = 0.0821`, `role_fidelity = 0.0093`, `collapse_flag = true`)**, while `mechanical` (`55.82% FLANK_L`, `collapse_flag = true`) and `stone` (`55.35% FLANK_L`) remain concentrated. Validation used a single seed (`val_seeds = [12001]`). Wave 4 `horde_pkg9_v2` MUST remove hard `curAct` bonuses in favor of pure physical outcome rewards and use `>= 3` validation seeds.
  2. **Main-game defect `winter/encounters/meepo.lua:221`:** bypasses `liveCap=120` (spawns `meepo_from_hole` as `category="ordinary"` directly via `EM:spawnUnit`, causing peaks up to `176`). Must be fixed in main game before tuning `horde_pkg9_v2`.
  3. **CPU budgeting at `N = 120` enemies (`joff` upper bound):** unstaggered `5 Hz` costs `4.280 ms/tick` (`12.84%`, simultaneous spike `25.68 ms` / `77%`!). **Mandatory staggered cadence: `2.0 Hz` (`1.712 ms/tick`, `5.14%`) or live `1.25 Hz` (`1.070 ms/tick`, `3.21%`)** with per-tick cap `<= 6–8` inferences!
  4. **Vs frozen Pkg8c (`gen1`/`gen2`/`gen3`) deltas are n.s. on `n=27`:** `pkg9_v1 - gen3`: `r_v1 +0.0139 (t=+0.82)`, `r_v2 +0.0330 (t=+1.27)`; `pkg9_v1 - gen1`: `r_v1 CI [-0.0141, +0.0572]`; `clumping_rate` remains `0.641` vs `baseline 0.632` (`+0.0088`, n.s.).
  5. **Lethality Drop & L4 difficulty feel check required:** `hero_deaths` fell `3.37 → 2.11` (`-1.26, t = -3.70`), **`total_hero_dmg` dropped `-24.6%` (`7,380 → 5,564`)**, and hero `enemy_kills` rose `46.1 → 61.6` (`+15.5, t = +2.78`). Verify in L4 / `pkg9_v2` so smarter flanking does not make encounters unintentionally softer.

---

### 2.4 MirrorCopies — `exported_mirror_policy.lua` (32-D, Frozen Pkg8c v2) — **`READY_FOR_L3_PILOT`**
- **Source Reports:** [`artifacts/mirror_imitation_report.json`](../artifacts/mirror_imitation_report.json) (Stage 6A v2, 18/18 active heroes, `80.0%` real demos, `15,496` rows, `T=0.85` `act_sample`) + [`artifacts/pkg9_zeroshot_benchmark.json`](../artifacts/pkg9_zeroshot_benchmark.json) (12 zero-shot episodes on Package 9).
- **Evidence under Package 9 Rules (§4 Hero CC + §5.1 Chen Guard):**
  - Zero-shot `action_tvd`: **`0.7212` (baseline) → `0.4646` (v2)** (`Δ = -0.2566, CI [-0.3345, -0.1788], t = -8.47`, **`6/6` wins**).
  - Zero-shot `action_cosine_sim`: **`+0.2530` (`t = +17.16`)**.
  - Stage 6A real hero bots (`n = 16`): `action_tvd 0.3132 vs 0.3957` (`-0.0825, -2.40 SE`); synthetic 4-style: `0.2548 vs 0.5102` (`-0.2554, -13.0 SE`).
  - **Safety Invariants:** `mirror_cc_received_total = 552` (`309` on v2, `243` on baseline), **`mirror_cc_blocked_total = 0`** (§4 obeyed!), **`chen_tame_illegal_succeeded_total = 0`** (§5.1 obeyed!), `runtime_errors = 0`.
  - **CPU Cost (`4 copies @ 5 Hz`):** `0.0070 ms/tick` (JIT) / `0.1700 ms/tick` (`joff` `act`, `0.1893 ms/tick` `act_sample`).
- **Prerequisite for Pilot:** Main game MUST apply `pkg9_boss_cc_and_chen_tame_fix.patch` (§5.1) so Chen cannot tame `mirror_1` (Finding #5).

---

### 2.5 PudgeJuniorAI — `exported_pudge_junior_weights.lua` (Frozen Pkg8c) — **`READY_FOR_L3_PILOT`**
- **Source Report:** [`artifacts/pudge_junior_opt_report.json`](../artifacts/pudge_junior_opt_report.json) (sep-CMA-ES over `14` real Utility AI weights; `16` unseen paired episodes on seeds `7000..7015`).
- **Evidence:**
  - `fitness`: **`0.8460 ± 0.0110`** vs default **`0.8130 ± 0.0116`** (**`Δ = +0.0329, t = +3.15`**, `11/16` wins, `5/5` scenarios positive).
  - `ally_peel_and_hook_value +0.0777 (t = +3.08)`, `peel_action_events +1.19 (t = +2.76)`, `son_kills +1.50 (t = +3.29)`, `son_hazard_ticks -2.56 (t = -1.17)`, `son_deaths = 0`.
  - **Export & CPU:** `max_abs_diff = 0.0`, `runtime_errors = 0`, **`0.000 ms/tick` runtime inference overhead** (pure table weights; one-time `M.apply(cfg)` setup takes `0.20 µs` JIT / `0.80 µs` `joff`).
- **Honest Caveat:** Lower `son_mean_hp_ratio` (`Δ = -0.0566, t = -5.45`) from lower `retreatHpPct` (`28 → 16`); zero deaths observed, but monitor feel in L4.

---

### 2.6 Economy & Shop RL — `exported_economy_policy.lua` (18-D, Frozen Pkg8c) — **`READY_FOR_SHADOW_PILOT`**
- **Source Report:** [`artifacts/economy_rl_report.json`](../artifacts/economy_rl_report.json) (Paired-Seed GRPO/RLOO, `18 -> 48 -> 48 -> 7` masked, `48` unseen episodes across seeds `6800..6815`).
- **Evidence:**
  - `campaign_return`: **`+1.5713`** vs `heuristic_driver +1.0500` (`+0.5212, 11W/1T/4L`) and `no_spend_baseline +0.4937` (`+1.0775, 12W/0T/4L`).
  - `hero_deaths`: `6.688` vs `7.688` heuristic (`-1.0`); `combined_items`: `4.062` vs `1.375` (`3×`); `defects_removed`: `1.625` vs `0.375` (`4.3×`).
  - **CPU Cost (rest phase only):** **`0.000 ms/tick` during combat**; `5.60 µs` JIT / `166.00 µs` `joff` per shop decision during rest pauses.
- **Why Shadow Pilot Only (Not Live Activation Yet):**
  - `heuristic_driver` cleared more stages (`3.000` vs `2.750`, boss clear `0.4375` vs `0.3750`, `0` wipes vs `1` wipe).
  - Auxiliary terminal shaping bonuses (`combinedItem` / `lowHeartReserve`) exceed the `+0.5212` `campaign_return` delta over heuristic.
  - Needs Package 9 Act I–III full-campaign validation before replacing or augmenting shop automation. Use in **shadow/log-only mode** first (record recommended purchases without spending player gold; note players shop manually anyway).

---

### 2.7 Allied Heroes — `exported_hero_policy_pkg9_v1.lua` (55-D) — **`NEEDS_TUNING` (DO NOT INTEGRATE YET)**
- **Source Report:** [`artifacts/hero_pkg9_report.json`](../artifacts/hero_pkg9_report.json) (`240` unseen paired episodes: `48/mode × 5 modes`, seeds `19101..19104`, `v1_classic/v2_core/v4_control_burst`, `wolf/ghost/trolls/ogre_duo`, `all4`, baseline Horde).
- **What Worked:**
  - `pkg9_v1` beats `scripted` on `damage_dealt` (`45,726.6` vs `37,428.0`, **`+8,298.6, t = +3.75`**), `enemy_kills` (`37.33` vs `29.79`, `+7.54, t = +2.44`), `ability_casts` (`59.31` vs `41.65`, `+17.67, t = +9.59`), and `mean_reward` (`0.2036` vs `0.1872`, `+0.0165, t = +2.20`).
  - `mixed_2pkg9_2scripted` achieves highest `mean_reward` (**`0.2282`**, **`Δ vs scripted = +0.0411, t = +6.64`**).
  - Puck `wc_orb → wc_jaunt` active (`3.44` orb casts / **`9.75` jaunts**, `12,542.5u` displacement on `v1_classic`).
  - Zero violations: `0` runtime errors, `0` illegal Chen tames (`30` illegal attempts blocked), `0` boss CC leaks (`846` blocked), `obs55_py_vs_lua_max_abs_diff = 0.0`, `step_sync = 0.0` (`4/4` cases).
- **Why `NEEDS_TUNING` (Explicit Blockers):**
  - **Higher wipe rate than scripted:** `33.33%` (`pkg9_v1`) vs **`22.92%` (`scripted`)** (`Δ = +10.42pp, t = +1.94`; `mixed = 29.17%`, `gen2 = 29.17%`, `gen3 = 35.42%`).
  - **Significantly higher hazard exposure:** `0.1449` vs **`0.0810` (`scripted`)** (`Δ = +0.0639, t = +7.42`).
  - **Slight reward regression vs `gen3_pkg8c`:** `Δ = -0.00449 (t = -2.52)`.
  - **4 dead actions (`0.0%`):** `A1 FOCUS_PRIORITY`, `A5 KITE_SAFE_SPACE`, `A8 REGROUP`, `A9 FLANK` remain unused.
- **Required Fix Before Retraining:**
  1. Fix `A5 KITE_SAFE_SPACE` wall-avoidance / center-pull in [`simulation/lua/hero_policy_bridge.lua:2940-2945`](../lua/hero_policy_bridge.lua#L2940-L2945) (currently pushes straight away from centroid into arena walls, unlike `A6 EVADE_HAZARD` which adds `center-pull + tangent`).
  2. Add `live_enemies / live_cap` density observation features (and train `--fresh` under Package 9 density with stronger survival/hazard penalties).
  3. Filter non-tameable targets in `hero_policy_bridge.lua` so Chen stops burning `wc_tame` casts on captains/bosses.

---

### 2.8 GreevilAI — `exported_greevil_policy.lua` (22-D, Frozen Pkg8c v2) — **`NEEDS_TUNING` (DO NOT INTEGRATE YET)**
- **Source Reports:** [`artifacts/greevil_training_metrics.json`](../artifacts/greevil_training_metrics.json) (Stage 6A v2, `n = 16`) + [`artifacts/pkg9_zeroshot_benchmark.json`](../artifacts/pkg9_zeroshot_benchmark.json) (`n = 12` fresh seeds `9501..9506`).
- **Evidence:**
  - Stage 6A v2 beat baseline (`0.2455 vs 0.2207`, `+0.0248, +3.57 SE`, `HARASS_RESCUER = 18.6%`), **but** suffered `FLANK_LEFT = 0.0%` collapse (`action_dist: A0=50.7%, A1=21.7%, A2=0.0%, A3=8.9%, A4=18.6%`) and lower `pack_angular_spread` (`0.4739 vs 0.5771`, `-0.1032`).
  - **Fresh Package 9 zero-shot seeds (`n = 6`/policy):** **neutral/negative delta** `mean_step_reward = -0.0086` (`CI [-0.0471, +0.0299]`, `t = -0.57`, `2W/4L`); `intercept` gain (`+0.111`) is offset by `pack_angular_spread` loss (`-0.154`).
- **Required Fix Before Retraining:** Apply anti-collapse bilateral symmetry regularization (`FLANK_LEFT` ↔ `FLANK_RIGHT`, matching `train_horde_pkg9.py`) and retrain on fresh seeds before proposing L3 pilot.

---

## 3. Source 2 Integration Guardrails & Runtime CPU Budget (§12)

### 3.1 Measured 30 Hz (33.333 ms) Server Frame Budget at `N = 80 / 100 / 120` Enemies
Source: [`artifacts/policy_inference_benchmark_pkg9.json`](../artifacts/policy_inference_benchmark_pkg9.json) (3-trial median, **16/16 `pure_lua_verified = true`**, **`0.00 B/call` GC** across all 16 policies; `joff` measured via `jit.off(); jit.flush()` since `luajit-cli.exe` rejects CLI `-joff`).

| Stack / Scenario | `N = 80` (`jit` / `joff`) | `N = 100` (`jit` / `joff`) | `N = 120` (`jit` / `joff`) | Budget Assessment |
| :--- | :---: | :---: | :---: | :--- |
| **Pkg9 + Heroes (`Horde @ 5 Hz`)** | `0.150 ms` / `3.181 ms` (`9.5%`) | `0.184 ms` / `3.895 ms` (`11.7%`) | `0.217 ms` / `4.608 ms` (`13.8%`) | **Too heavy in `joff`!** |
| **Pkg9 + Heroes (`Horde @ 2 Hz` staggered)** | `0.070 ms` / `1.469 ms` (`4.4%`) | `0.084 ms` / `1.755 ms` (`5.3%`) | `0.097 ms` / `2.040 ms` (`6.1%`) | Acceptable with stagger |
| **Pkg9 + Heroes (`Horde @ 1.25 Hz` live)** | `0.050 ms` / `1.041 ms` (`3.1%`) | `0.059 ms` / `1.220 ms` (`3.7%`) | `0.067 ms` / `1.398 ms` (`4.2%`) | Safe headroom |
| **Pilot-Ready Stack (no Heroes, `Horde @ 2 Hz`)** | `1.150 ms` (`3.5%` `joff`) | `1.435 ms` (`4.3%` `joff`) | **`1.721 ms` (`5.2%` `joff`)** | **Recommended L3 pilot** |
| **Pilot-Ready Stack (no Heroes, `Horde @ 1.25 Hz`)** | `0.722 ms` (`2.2%` `joff`) | `0.900 ms` (`2.7%` `joff`) | **`1.079 ms` (`3.2%` `joff`)** | **Safest L3 pilot** |
| **Unstaggered Single-Tick Spike (`Horde+4H+Dir+Boss`)** | `0.919 ms` / `19.38 ms` (`58%`) | `1.119 ms` / `23.66 ms` (`71%`) | `1.319 ms` / **`27.94 ms` (`84%`)** | **NEVER fire all on 1 tick!** |

*Note:* Microbenchmark measures pure neural-net forward pass only (`M.act`). Real Source 2 L3 profiling MUST additionally measure observation construction, `FindUnitsInRadius`, and LuaJIT trace aborts inside Dota 2.

### 3.2 Mandatory Engineering Guardrails for Any L3 Pilot
1. **Default-OFF Feature-Flag Kill Switch (`WinterAIConfig`):**
   ```lua
   WinterAIConfig = {
       useLearnedBossAI      = false, -- pilot candidate #1 (ogre_duo, enigma, razor only)
       useLearnedDirector    = false, -- pilot candidate #2 (requires EVAC override clear)
       useLearnedHordeAI     = false, -- pilot candidate #3 (after meepo.lua:221 fix + stagger)
       useLearnedMirrorAI    = false, -- pilot candidate #4 (requires §5.1 Chen guard)
       useLearnedPudgeJunior = false, -- pilot candidate #5 (table weights only)
       useLearnedEconomyMode = "off", -- "off" | "shadow" (log recommendations only)
       useLearnedHeroBots    = false, -- BLOCKED (NEEDS_TUNING)
       useLearnedGreevilAI   = false, -- BLOCKED (NEEDS_TUNING)
   }
   ```
2. **Automatic `pcall` + NaN/Range Fallback:** Every inference call MUST be wrapped in `pcall(policy.act, obs, mask)`. On error, `nil`, non-finite value (`x ~= x` or `math.abs(x) == math.huge`), or out-of-range action ID, log once per cooldown window and fall back seamlessly to the native scripted Winter Coop AI while optionally latching a per-subsystem circuit breaker after `N` consecutive failures.
3. **Decision-Frequency Budgeting (Staggered Queue):** Never run all `80–120` enemies on the same 30 Hz server frame. Use a round-robin budget queue (e.g., max `6`–`8` HordeAI inferences per `0.033s` tick -> `1.5–2.0 Hz` effective cadence at `N = 120`, zero spike).
4. **Telemetry & Diagnostic Logging:** Emit lightweight per-subsystem counters (`calls`, `fallbacks`, `errors`, `avg_us`, `max_us`, `action_hist`) and expose them via `winter/test_tools.lua` / `WcDotaBridge` during L3 pilots — zero per-frame console spam.
5. **Strict 4-Tier Verification Separation:**
   - `L1_STATIC`: **PASS** (pure-Lua hygiene, zero forbidden APIs).
   - `L2_MOCK_LUA`: **PASS** (unit tests, numerical parity, zero-shot + retrain benchmarks above).
   - `L3_ENGINE_TECH`: **NOT_RUN** (must execute via `WcDotaBridge` in Workshop Tools after owner approval).
   - `L4_AUTHOR_PLAYTEST`: **NOT_RUN** (owner-only in-game acceptance).
