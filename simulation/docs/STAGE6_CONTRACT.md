# Winter Coop Simulation Lab — Stage 6 Contract (Multi-System AI Training & 18-Hero Expansion)

- **Branch / Worktree:** `experiment/wc-simulation` (`E:\Projects\tempdoner\.worktrees\wc-simulation`)
- **Stage 5 Base SHA:** `87147f61ef4bb866a2d239fec82b883dc28ca0cc`
- **Strict Isolation:** Zero modifications to `files-mentioned-by-the-user-dota/`, `tools/`, `handoff/`, or main checkout `E:\Projects\tempdoner`.

---

## 1. Stage 6A — Three Parallel Specialized AI Systems (Disjoint Ownership)

Every system MUST:
1. Reuse real unmodified Winter Coop Lua modules (`winter/ai/director.lua`, `winter/ai/mirror_copies.lua`, `winter/ai/player_profiler.lua`, `winter/ai/greevil_ai.lua`, `winter/evacuation.lua`).
2. Perform **real PyTorch training** (PPO / Behavioral Cloning + KL / CTDE MAPPO) on real LuaJIT simulation data — never hard-coded rule tuning disguised as ML.
3. Export trained weights to **zero-dependency pure Lua 5.1 / LuaJIT** (`max_abs_diff < 1e-5`, `100%` argmax parity on 200 test inputs, zero FFI/Python/I/O at inference).
4. Evaluate quantitatively (`mean ± SE`) on **strictly disjoint unseen seeds** vs the unmodified real Winter Coop baseline, verifying `0` runtime errors and finite JSON metrics.
5. Respect game-design reward integrity: **NEVER** use "kill all heroes" as a universal reward for `AI Director` or `MirrorCopies`!

---

### Track 6A-1: `AI Director` Dramaturgy & Pacing PPO
- **Files:** `simulation/lua/director_policy_bridge.lua`, `simulation/lua/director_rl_worker.lua`, `simulation/python/train_director_ppo.py`
- **Artifacts:** `simulation/lua/exported_director_policy.lua`, `simulation/artifacts/director_policy_checkpoint.pt`, `simulation/artifacts/director_training_metrics.json`
- **Observation (`24-D`, bounded `[-2, 2]`):**
  - `[1..6]` pacingState one-hot (`OPEN, RISE, CREST, DRAIN, SPACE, OTHER`)
  - `[7..11]` motif one-hot (`pressure, crisis, cooperation, triumph, respite`)
  - `[12]` `intensity` (`0..1`), `[13]` `effectiveIntensity` (`0..1`), `[14]` `upcomingThreat` (`0..1`), `[15]` `teamReserve` (`0..1`)
  - `[16]` `avgHeroHpPct / 100`, `[17]` `minHeroHpPct / 100`, `[18]` `aliveHeroes / 4`, `[19]` `overloadedCount / 4`
  - `[20]` `enemyCount / 32`, `[21]` `pendingCount / 16`, `[22]` `elapsedFrac (t / duration)`, `[23]` `stateDwellFrac (dwell / 20)`, `[24]` `motifDiversityRatio (distinct recent motifs / 5)`
- **Action Space (`6` discrete actions, `2.0s` cadence, hard `6.0s` dwell gate + emergency respite override, non-rubber-banding):**
  - `0`: `BUILD_PRESSURE` (`RISE` + `pressure`)
  - `1`: `ESCALATE_CREST` (`CREST` + `crisis`, legal when `teamReserve >= 0.45` and `aliveHeroes >= 3`)
  - `2`: `COOP_SYNERGY` (`RISE` + `cooperation`)
  - `3`: `BREATHER_RESPITE` (`SPACE` + `respite`; always legal during emergency `avgHeroHp < 0.38` or `aliveHeroes <= 2`; `AIDirector`'s `SPACE` gate blocks wave scheduling + `queueGroup` pause guard)
  - `4`: `TRIUMPH_SURGE` (`DRAIN` + `triumph`)
  - `5`: `DEFER_BASELINE` (always legal; holds locked state/motif during `< 6.0s` dwell, clears overrides once dwell expires so unmodified `AIDirector` decides)
- **Reward (Anti-Strobing Dramaturgy, Anti-Wipe, Pro-Experience):**
  - `+0.35 * r_tension_arc` (smooth wave & arc progression; penalize flat boredom `<0.12` and overload `>0.90`)
  - `+0.25 * r_respite_fairness` (positive when granting `SPACE + respite` under `avgHeroHp < 0.55` or `maxHeroIntensity > 0.65` or `overloadedCount >= 2`; penalized if wasting respite when healthy `avgHeroHp > 0.78`)
  - `+0.25 * r_motif_variety` (sustained-block diversity over `>= 6.0s` blocks + `-0.25` fast-switch penalty + `-0.15` stale `20s+` penalty; never rewards 2-second oscillation)
  - `-0.30 * r_unfair_wipe` (penalty for multi-hero deaths in one window or team wipe)
  - `+0.15 * r_close_call` (drama bonus for `0.20 <= minHeroHp <= 0.55` with `aliveHeroes >= 3`)
- **Seeds:** Train `100..2999`, Val `6000..6003`, Strictly Unseen Test `6100..6115` across encounters (`trolls, forest, bears, mechanical, wolf, stone`) and hero strategies.

---

### Track 6A-2: `MirrorCopies` Style-Conditioned Imitation Learning (`PlayerProfiler`)
- **Files:** `simulation/lua/mirror_policy_bridge.lua`, `simulation/lua/mirror_demo_collector.lua`, `simulation/python/train_mirror_imitation.py`
- **Artifacts:** `simulation/lua/exported_mirror_policy.lua`, `simulation/artifacts/mirror_policy_checkpoint.pt`, `simulation/artifacts/mirror_imitation_report.json`
- **Observation (`32-D`, bounded `[-2, 2]`):**
  - **Combat Context (`[1..16]`):** `[1]` `hpPct/100`, `[2]` `manaPct/100`, `[3]` `targetDist/1200`, `[4]` `prefRange/800`, `[5]` `(targetDist - prefRange)/600`, `[6]` `retreatMargin = (hpPct - retreatHpPct)/100`, `[7]` `clustered (0/1)`, `[8]` `allyUnderFire (0/1)`, `[9]` `hasDamageReady`, `[10]` `hasControlReady`, `[11]` `hasDefensiveReady`, `[12]` `hasAllyDefReady`, `[13]` `boardPeelBoost`, `[14]` `boardFocusBoost`, `[15]` `boardComboBoost`, `[16]` `isRanged (0/1)`
  - **Observed Player Style Profile (`[17..32]`):** `[17..24]` `profiler:getActionDistribution(pid, coarseCtx, "std")` over the 8 `Profiler.ACTIONS`, `[25]` `summary.preferredRange/800`, `[26]` `summary.retreatHpPct/100`, `[27]` `summary.reactionDelay/0.5`, `[28..31]` `targetBias` one-hot (`nearest, lowest_hp, backline, peel_ally`), `[32]` `sampleConfidence = min(1, totalSamples/60)`
- **Action Space (`8` discrete actions = exact `Profiler.ACTIONS` with strict 8-D legality mask):**
  - `1..8`: `engage_melee`, `kite_range`, `cast_damage`, `cast_control`, `cast_defensive`, `peel_ally`, `retreat_low_hp`, `hold_attack`
- **Training Method (v2 — All 18 Heroes, `>= 75%` Real Demos):** Behavioral Cloning with inverse-sqrt class weights (`[0.7, 2.0]`) on `>= 75%` real hero-controller demonstrations across all 18 active beta heroes / 5 presets / 6 controllers + gentler KL regularizer (`Loss = weighted_CE + 0.15 * KL(p_profile || p_policy)`) and deterministic-PRNG temperature-calibrated sampling (`T = 0.85`, exported via `M.act_sample(obs, mask, rng_u, temp)` alongside `M.act(obs, mask)`).
- **Evaluation Metrics (Unseen Seeds `6200..6215` — Style Fidelity, NOT kill count!):**
  - `action_tvd` (Total Variation Distance between Mirror Copy action distribution and source hero's observed distribution — LOWER is better)
  - `action_cosine_sim` (Cosine similarity of 8-D action distributions — HIGHER is better)
  - `range_mae` (Mean Absolute Error between Mirror's combat distance and copied hero's preferred range — LOWER is better)
  - `style_distinguishability_tvd` (Mean pairwise TVD across the 4 synthetic/real styles on the SAME hero — HIGHER proves distinct personalities, NOT homogenized clones!)

---

### Track 6A-3: `GreevilAI` Evacuation Pack Coordination MARL
- **Files:** `simulation/lua/greevil_policy_bridge.lua`, `simulation/lua/greevil_rl_worker.lua`, `simulation/python/train_greevil_mappo.py`
- **Artifacts:** `simulation/lua/exported_greevil_policy.lua`, `simulation/artifacts/greevil_policy_checkpoint.pt`, `simulation/artifacts/greevil_training_metrics.json`
- **Hard Rule Invariants (NEVER violated):** `maxLatchedPerHero = 4`, `jumpTriggerDist = 600`, `jumpFixedDist = 800`, `perHeroJumpStagger = 0.65`, `isNavFree`, zero future-input cheating (uses ONLY observed hero positions & velocities from `GreevilAI:updateHeroVelocities`).
- **Observation (`22-D` per free Greevil in canonical `hero -> safeRoom` escape frame, `8-D` global critic state):**
  - `[1..4]` relative `(dx, dy)/1500` to nearest non-capped hero & safe room (rotated into canonical escape frame)
  - `[5..6]` target hero observed velocity `(vx, vy)/600` (canonical escape frame)
  - `[7]` `distToHero/1000`, `[8]` `heroDistToSafeRoom/3000`, `[9]` `heroLatchedCount/4`, `[10]` `canJumpNow (0/1)`
  - `[11]` `staggerReady (0/1)`, `[12]` `anyRescuerVisible (0/1)`, `[13..14]` relative `(dx, dy)/1500` to nearest rescuer
  - `[15]` `nearbyFreeGreevils/6`, `[16]` `angularCrowding (0..1)`, `[17]` `totalLatchedTeam/12`, `[18]` `heroesRemaining/4`, `[19]` `evacElapsedFrac`, `[20]` `isInterceptAligned (-1..1)`
  - `[21]` `unit_parity` (`-1.0` / `+1.0` deterministic symmetry breaker), `[22]` `unit_slot_norm` (`(idx % 4)/1.5 - 1.0`)
- **Action Space (`5` discrete tactical intents):**
  - `0`: `PURSUE_NEAREST` (direct pursuit/leap on nearest open hero)
  - `1`: `INTERCEPT_SAFE_ROOM` (cut off hero closest to safe room along safe-room vector)
  - `2`: `FLANK_LEFT` (left angular flank + lead leap)
  - `3`: `FLANK_RIGHT` (right angular flank + lead leap)
  - `4`: `HARASS_RESCUER` (prioritize hero currently rescuing/peeling a dragged ally, fallback to highest-progress hero)
- **Reward (Pack Coordination):**
  - `+0.35 * r_latch_success` (staggered multi-hero latching without overloading 1 hero)
  - `+0.25 * r_intercept_cutoff` (positioning between runner & safe room)
  - `+0.20 * r_pack_spread` (angular encirclement around fleeing heroes, penalizing single-file clumping)
  - `+0.20 * r_rescuer_disrupt` (interrupting rescuers / slowing safe-room arrival)
- **Seeds:** Train `100..2999`, Val `6300..6303`, Strictly Unseen Test `6400..6415`.

---

## 2. Stage 6B — Gen-2 Allied Heroes, Gen-3 HordeAI & 18-Hero Expansion
Following Stage 6A verification:
1. Train **Gen-2 Allied Heroes** across all 9 encounters + bosses (including Meepo holes & itemized mid-game stats) and **Gen-3 Co-Evolved HordeAI** across all 9 encounters.
2. Expand hero roster in `wc_runtime.lua`, `s2_adapter.lua`, `hero_policy_bridge.lua`, `lab_server.py` progressively toward all 18 Winter Coop beta heroes.
3. Add Stage 6 black-box QA tests (`test_sim_lab.py`), rebuild portable viewer ZIP, run Red-Team review, and push verified Stage 6 checkpoint.
