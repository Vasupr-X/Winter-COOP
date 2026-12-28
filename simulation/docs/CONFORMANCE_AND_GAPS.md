# Winter Coop Simulation Lab — Conformance Registry, Gaps & Open Questions

- **Worktree / Branch:** `experiment/wc-simulation`
- **Pinned Game Code Base SHA:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (Package 8c `dev/r7-pkg8-l3fixes` HEAD, containing frozen reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Last Updated:** 2026-12-28 (Stage 8 Complete — Reset Determinism Fixed, Full-Stack All-6-AI Campaign, Gen-3 55-D 18-Hero Identity MAPPO & Interactive Lab All-6-AI Controls)

> **Epistemic Honesty Principle:** Passing headless LuaJIT simulation (`L2_MOCK_LUA`) or achieving high RL metrics NEVER implies `L3_ENGINE_TECH` (Source 2 compilation/runtime) or `L4_AUTHOR_PLAYTEST` acceptance. Every simplification and discrepancy is tracked openly below.

---

## 1. Conformance Registry (`Реестр соответствия игровых систем`)

Status legend:
- **ORIG** — Reused directly from original Winter Coop Lua code (zero modifications).
- **ADAPT** — Real Winter Coop Lua executed through Source 2 API adapter (`simulation/lua/s2_adapter.lua` + `map_nav.lua`).
- **SPEC** — Implemented according to approved KB specification where engine hooks differ.
- **SIMPL** — Temporarily simplified for Stage 1–3 prototype.
- **MISSING** — Not yet wired in Simulation Lab (scheduled for Stages 4–6).
- **L3_REQ** — Requires verification in live Source 2 Dota 2 engine before production adoption.

| Subsystem / Mechanic | Status | Exact Modules / Implementation Details | Known Discrepancies vs Real Source 2 |
| :--- | :--- | :--- | :--- |
| **PRNG & Arena Config** | **ORIG** | `winter/rng.lua`, `winter/arena_cfg.lua`, `winter/spatial.lua` | None (pure Lua math; `inner_3840` profile exact `±1920`, curb `±2160`, limit `±1720`). |
| **WorldState, Observer, Director, BossAI, HordeAI, PlayerProfiler** | **ORIG + ADAPT** | `winter/encounters/world_state.lua`, `winter/ai/{observer,director,horde_ai,boss_ai,player_profiler}.lua` | Live `addon_game_mode.lua:365` calls `shouldOrder` at `0.8s` (`1.25 Hz`), whereas sim supports configurable `0.2s–0.8s` DR cadence. |
| **Navigation & Collisions (`inner_3840`)** | **ADAPT + SIMPL + L3_REQ** | `simulation/lua/map_nav.lua` built directly from `arena_cfg.lua` (`PROFILES.inner_3840`); wall sliding, soft unit separation, dynamic obstacles (`point_simple_obstruction`). | 2D nav + coarse BFS instead of C++ 3D Source 2 navmesh; ramp elevation Z is linear (`-128..0`) without full cliff-vision/pathing edge cases. |
| **Movement & Kinematics** | **ADAPT + SIMPL + L3_REQ** | Continuous `0.05s` sub-tick integration with finite turn-rate limit (`turnRateScale`), `moveSpeedScale`, `hullSeparation`. | Simplified turn-rate and acceleration model vs C++ Source 2 locomotion & `DOTA_HULL_SIZE_*` body-blocking. |
| **Attacks, Projectiles & Damage Mitigation** | **ADAPT + SIMPL + L3_REQ** | Auto-attack FSM (`AttackRate`, `AttackAnimationPoint`), active tracking/linear `ProjectileManager`, Dota 2 armor/MR/pure formulas, lethal `ApplyDamage`, `SetDamageFilter`. | Hero base stats & native Valve `orig` ability KVs in `s2_adapter.lua` are manually tabulated (`UNVERIFIED_L3` vs patch-7052 VPKs). |
| **Modifiers, Auras & Motion Controllers** | **ADAPT + L3_REQ** | Real Lua modifier lifecycle (`OnCreated`/`OnRefresh`/`OnIntervalThink`/`OnDestroy`, `LUA_MODIFIER_MOTION_HORIZONTAL/VERTICAL`, `CheckState`, `DeclareFunctions`, `SetModifierGainedFilter`). | Aura radius polling is handled by Lua modifier thinks; native C++ Valve buff/debuff modifiers (`sven_warcry`, `bounty_hunter_wind_walk`, etc.) are minimal stubs or omitted. |
| **All 9 Normal Encounters** | **ORIG + ADAPT** | `winter/encounters/{manager,common,trolls,forest,bears,mechanical,stone,winged,meepo}.lua`, `winter/combat.lua` (`wolf`, `ghost`), `winter/arena.lua`. | All 9 normal encounters execute live in LuaJIT (`0` runtime errors). Note real main-game spawn deferral bug reproduced in `forest`, `stone`, and `bears` (`CONFIRMED_GAME_FINDINGS.md`). |
| **All 7 Regular Bosses** | **ORIG + ADAPT** | `winter/bosses/{ogre_duo,cast_driver,modifier_wc_ogre_motion,treant,enigma,razor,jakiro,ancient_apparition,elder_titan}.lua`, `winter/encounters/boss_phase.lua`, `winter/boss_immunity.lua`. | All 7 regular bosses execute live (`treant` temp-tree GridNav + `tree_cut`; `ancient_apparition` 6-hit Snowman; `elder_titan` 64 `et_tile_0_0..7_7` `func_brush`). Visual gestures/particles stubbed (`L3_REQ`). |
| **Economy, Shop, Items, Snowflakes & Rest NPCs** | **ORIG + ADAPT** | `simulation/lua/rest_economy_driver.lua` + Stage 7C contextual Economy RL (`economy_policy_bridge.lua`, `exported_economy_policy.lua`, `18->48->48->7` masked) driving real `winter/economy.lua`, `winter/snowflakes.lua`, `winter/snowflakes_data.lua`, `winter/modifier_wc_snowflakes.lua`, `winter/npcs.lua`, `winter/npc_modifiers.lua`, `winter/common_gifts.lua`; 15-slot inventory + `Economy.COMPONENTS` stats/recipes + `dota_item_combined` in `s2_adapter.lua`. | All 20 `Economy.COMPONENTS`, auto-combines, Scepter/Shard, Snowflakes + Defects + Passive Amp, Oracle predictions/cards, Mephistopheles deals, Yaykin eggs + boss settle, and Master escrow run live. Learned `exported_economy_policy.lua` beats both `no_spend` (`+1.08`, 12W/4L) and `heuristic_driver` (`+0.52`, 11W/1T/4L) on unseen multi-fight return (`0` errors). Known determinism notes: `wc_runtime:reset()` has a cross-episode leak on `meepo` + `v4_control_burst` (use fresh workers for bit-exact parity), and `winter/encounters/stone.lua:413` iterates `pairs()` unsorted (rare jitter on seed `6809`). Exact active-item casts (BKB/Force/Shivas) remain simplified (`SIMPL`). |
| **Evacuation & 16 Greevils (`GreevilAI` + `OldYear`)** | **ORIG + ADAPT** | `winter/evacuation.lua`, `winter/old_year.lua`, `winter/ai/greevil_ai.lua` + Stage 6A v2 CTDE MAPPO (`greevil_policy_bridge.lua`, `exported_greevil_policy.lua`, `OBS_DIM=22` canonical escape frame + `unit_parity`/`unit_slot_norm`). | Clears cleanly in `--full-campaign`. Exported pure-Lua Greevil v2 (`max_abs_diff=7.02e-7`, `0` errors, `0` invariant violations, **`0.0` unassigned fallbacks in `live_decide`**) beats baseline on `mean_step_reward` (`0.2455` vs `0.2207`, **`+3.57 SE`** across all 3 safe rooms), `HARASS_RESCUER` (`18.64%`), `r_rescuer_disrupt` (`+3.45 SE`), `r_intercept_cutoff` (`+8.91 SE`), and `latches_per_ep` (`45.0` vs `42.94`). Honest caveat: `pack_angular_spread` improved (`0.419 -> 0.474`) but still trails baseline (`0.577`, `FLANK_LEFT=0%`), `old_year_deliveries = 3.9375` vs `4.0`. |
| **Act II Duel Tournament & Act III Final Boss (`MirrorCopies`)** | **ORIG + ADAPT** | `winter/duels.lua` (`1v2+3v4`, `1v3+2v4`, `1v4+2v3` with live combat kills) and `winter/ai/mirror_copies.lua` + Stage 6A v2 Style-Conditioned IL (`mirror_policy_bridge.lua`, `exported_mirror_policy.lua`, `T=0.85` deterministic `act_sample`). | Both execute end-to-end in `--full-campaign`. Exported pure-Lua `MirrorBCNet` (`max_abs_diff=1.43e-6`, trained across **18/18 heroes** on `15,496` demos with **`80.0%` real hero controllers** + `0.15 KL`) lowers unseen Action TVD on `real_hero_bots` (`0.3132` vs `0.3957`, `-2.40 SE`; cosine `0.818` vs `0.821` flat) and `synthetic_4style` (`0.2548` vs `0.5102`, `-13.0 SE`; cosine `0.879` vs `0.708`, `+6.8 SE`; `hold_attack=0.0775`). Honest caveat: `peel_ally` on real bots is `0.0030` (8× above v1, legal on `<1.5%` ticks). |
| **AI Director Dramaturgy & Pacing** | **ORIG + ADAPT** | `winter/ai/director.lua`, `winter/ai/observer.lua` + Stage 6A v2 Anti-Strobing Dwell-Gated PPO (`director_policy_bridge.lua`, `exported_director_policy.lua`). | Exported pure-Lua Director v2 PPO (`max_abs_diff=5.48e-6`, `0.0` Py-vs-Lua drama diff, `0` cap violations, `0` illegal fallbacks) enforces a hard `6.0s` dwell gate (`motif_switches = 4.875/ep`, `avg_dwell_s = 7.73s`, `fast_state_switches = 0.0`) and achieves `drama_score = +0.2888` vs `+0.1785` baseline (`+4.5 SE`, **`61.6%`** of gain from `r_respite_fairness`, `28.4%` from `r_motif_variety`; `unfair_wipe_rate` halved `0.0625` vs `0.125`). Honest caveat: greedy policy delegates `RISE`/`CREST` via `DEFER_BASELINE` (`BUILD_PRESSURE`/`ESCALATE_CREST` `0%`). |
| **All 18/18 Active Beta Heroes & 3×3 Gift Draft** | **ORIG + ADAPT + SIMPL** | All 18 active `mode_cfg.lua` beta heroes (`sven, drow_ranger, wisp, pudge, juggernaut, puck, bounty_hunter, lich, lycan, techies, brewmaster, chen, earth_spirit, templar_assassin, faceless_void, primal_beast, batrider, silencer`; `rubick`/`bane` deferred post-beta) via `wc_runtime.lua`, `gift_draft.lua`, `hero_policy_bridge.lua` (`44-D` legacy + `55-D` full 18-hero unique one-hot identity), `exported_hero_policy_gen{2,3}.lua`. | Real `wc_*` hero scripts + 3×3 `GiftDraft` + `FindUnitsInRadius/Line` `targetType`/`targetFlags` filters + hostile AoE hazards for all 9 new AoE heroes execute with `0` errors across 240 unseen 12×5 episodes. Upgraded proxies: bouncing `lich_chain_frost`, moving `earth_spirit_rolling_boulder`, persistent `3.5s` `faceless_void_chronosphere`, placed proximity `techies_land_mines`/`templar_assassin_psionic_trap`, capped/converting `chen_holy_persuasion`, damage-stacking `primal_beast_uproar`. Remaining `SIMPL_PLACEHOLDER` proxies (`L3_REQ`): `brewmaster_primal_split` (heal+AoE burst instead of 3 brewlings), `batrider_flaming_lasso` (stun+dmg without drag tether), bare `CreateIllusions`, and `modifier_wc_orbit` invulnerability / `wc_jump`/`wc_exit` passive behavior flags in `s2_adapter.lua`. |

---

## 2. Release Rules vs Current Test-Mode Relaxations (Audit)

Per the updated Simulation Lab mandate (§2), full playthroughs (Stage 5) MUST strictly enforce **release rules** and forbid test-mode relaxations:

| Rule Area | Current Main-Game Test Mode (`test`) | Approved Release Rule (KB §1.2–1.5, §14–17) | Enforcement in Simulation Lab |
| :--- | :--- | :--- | :--- |
| **Hero Starting Level & Gold** | Often boosted / free test commands | Level 1 start, normal starting gold & stats | Stage 2–3: fixed level-12 combat benchmark (`Specialized Training` mode). Stage 5 (`Full Playthrough` mode): strict Level 1 + normal starting gold. |
| **Gifts** | All 4 personal gifts enabled simultaneously | **3 choices per run** (before fight 1, after boss 1, after boss 2), **3 random options per draft**, **max 2 personal gifts** (0/1/2 possible) + common gifts (§14), transforming gifts prioritized until owned | Stage 4–5: `GiftDraftEnv` implements exact 3×3 draft; heroes observe offered 3 cards and pick 1 autonomously. |
| **Scepter / Shard** | Free test buttons | Earned via normal recipe/component purchase or rare shop special offer (`3%` Scepter / Shard rules in `economy.lua`) | Stage 5: zero free grants. |
| **Between-Fight Recovery** | Full heal/reset in test | After **normal fights**: NO auto HP/mana refill, cooldowns frozen, abilities blocked out of combat. After **bosses**: full HP/mana restore & CD reset | Stage 5: enforced verbatim in `FullRunManager`. |
| **Hearts & Wipes** | Test revive / godmode | Individual hearts (base max 3, price 800g); death with heart = 4s revive on spot (full HP/mana, no CD reset); 0 hearts = wait until fight end + deduct heart cost; 1st full team wipe without hearts = emergency rescue; **2nd full wipe = permanent run defeat** | Stage 5: driven directly by `winter/run.lua`. |
| **Shop & NPCs** | Auto-init universal shop (`0g`), all 7 NPCs present simultaneously | Physical 3 room merchants + stage-gated Rest NPCs; component-only item purchases; snowflakes with positive & negative defects | Stage 5: driven by `winter/economy.lua`, `winter/npcs.lua`, `winter/snowflakes.lua`. |

---

## 3. Hero Roster Justification (Stage 2–3 vs Stage 4)

The updated spec proposes `{Sven, Drow Ranger, Io, Pudge}` as a preliminary starting roster, explicitly noting: *"Если анализ технической реализации покажет необходимость другого состава, обоснуй выбор."*

**Why Stage 2–3 used `{Juggernaut, Puck, Bounty Hunter, Sven}`:**
- Audit of `npc_abilities_custom.txt` and `winter/*.lua` showed that `swordsman.lua` (`wc_dash`/`wc_dance`/`wc_steps`), `mages.lua` (`wc_orb`/`wc_jaunt`/`wc_phase`/`wc_anchor`), `hunter.lua` (`wc_toss`/`wc_track`/poisons), and `pack_sven.lua` (`wc_sven_storm_bolt`) have **near-100% pure-Lua `wc_*` execution** without requiring unimplemented C++ native spell emulation or Panorama `wc_cursor` mouse-stream injection.
- By contrast, `{Drow Ranger, Io, Pudge}` rely on several engine-specific mechanisms that need dedicated Stage 4 adapter work:
  - **Drow Ranger:** `wc_drow_slide_multishot` streams live mouse coordinates via Panorama `wc_cursor` (`h.wcDrowAim.targetPos`) and relies on `point_simple_obstruction` Ice Shards + native `drow_ranger_frost_arrows` orb modifier.
  - **Io (Wisp):** Relies on native C++ `wisp_tether` link/heal-transfer (`SetHealingFilter`), `wisp_spirits`, and `entindex_inflictor_const` damage attribution.
  - **Pudge:** Relies on native C++ `pudge_rot` toggle aura + `pudge_dismember` channel + `pudge_meat_hook` (while `wc_reverse_hook` attempts `orig:OnSpellStart()`) + companion `PudgeJuniorAI`.

**Stage 4 Plan:** Keep `{Juggernaut, Puck, Bounty Hunter, Sven}` as the verified baseline 4-hero regression suite AND add targeted adapter bridges for **`Drow Ranger`, `Io`, and `Pudge`** (injecting `h.wcDrowAim.targetPos` from the RL action vector, emulating `wisp_tether` & `pudge_rot`/`meat_hook`) so Stage 4 trains allied hero bots on `{Sven, Drow, Io, Pudge}` as well as mixed teams!

---

## 4. Contradictions & Unresolved Game-Design Questions (Do Not Invent)

Extracted directly from `Winter_Coop_Knowledge_Base.md` and `HANDOFF.md` (requires owner ruling before locking Stage 5 release-run rules):
1. **Gift Draft Exact Probabilities:** KB §1.2/§1.4 establishes 3 drafts, 3 options, max 2 personal gifts, and priority for transforming gifts, but exact numeric weights between personal vs common gifts (`§14`) and exact list of "transforming" gifts beyond Bane/Lich/Rubick are marked TBD (`не утверждены`).
2. **Duel Tournament vs 2nd Mini-Game (`KB §1.2`):** After Boss 2, the 6-pair duel tournament (`1v2+3v4`, `1v3+2v4`, `1v4+2v3`) is mandatory, while exact rules for rewards, timers, hearts, recovery, and whether it replaces or accompanies the 2nd mini-game remain open.
3. **0-Heart Debt / Emergency Wipe Rewards (`KB §1.3`):** Exact handling when a 0-heart hero cannot afford heart cost deduction (debt vs zero floor), heart price scaling, and reward policy on 1st emergency wipe remain open.
4. **Encounter Pool Schedule (`KB §1.2`):** Act-by-act encounter pools, repeat rules, and boss selection weights across the 7 regular bosses remain open.
5. **Hero/Snowflake Open Items (`HANDOFF.md`):** `def_mana_tax` on Lich, `lich_11` vs 0-mana creeps, `techies_5` with G2, BH/Void 4th gifts, and Greevil `[П]` scaling formula.

---

## 5. Real Reward-Hacking & Action-Design Case Studies (Observed Live During Training!)

During our live CTDE MAPPO experiments, we diagnosed and resolved **two genuine RL failure modes** before arriving at the final verified models:

### Case Study A — Survival-Horizon Reward Hacking (Run #1)
- **Symptom:** Training transitions per update climbed from `2,600 -> 4,724`, while held-out tactical score *dropped* (`0.322 -> 0.236`) and action distribution collapsed to **`98.7%` Action 4 (`STANDOFF_KITE_SMART`)** across all roles including melee trolls.
- **Root Cause:** (1) `r_encircle` and `r_pressure_balance` granted positive living credit even at `d > 800u` while fleeing, so with `gamma=0.97` running away for 50 steps yielded higher cumulative discounted return than fighting & dying in 12 steps. (2) Shared `clip_grad_norm_(actor + critic, 0.5)` allowed large critic MSE (`vf=2.6`) to squash actor updates (`kl=0.0002`).
- **Fix:** Grounded `r_encircle` and `r_pressure_balance` strictly within role engagement distance (`<= 480u` melee/captain, `<= 760u` ranged/caster/support), penalized melee fleeing (`-0.25`), lowered `gamma` to `0.88–0.90`, and clipped `actor` and `critic` gradients independently.

### Case Study B — Omnibus Fallback Action Collapse (Run #2)
- **Symptom:** Even after fixing Run #1, `rl_nodr` collapsed to **`98.8%` Action 7 (`EVADE_HAZARD_SAFE`)**, worsening clumping (`0.229` vs baseline `0.135`).
- **Root Cause:** Action 7 had an overly broad fallback (`if dist < band.min then retreat else attack`) that acted as a single omnibus shortcut across all roles, while `FLANK_LEFT/RIGHT` (`A1/A2`) circled without committing attacks once uncrowded.
- **Fix:** Restricted `A7` strictly to defensive hazard/danger evasion, upgraded `A1/A2` to transition into attack once positioned on an uncrowded flank (`angularCrowding < 0.28`, `minAllyDist >= 90`), and refined `A4`/`A6` role semantics.

### Verified Outcome (Run #3 — Disjoint Unseen 48-Episode Sim-to-Real Test Set `5100..5111 × 4 strategies`)
Evaluated on **48 strictly unseen `(seed, strategy)` episodes** (zero overlap with training `100..4999` or validation `5000..5003`):
- **`baseline` (REAL unmodified `HordeAI`):** Nominal `0.346` (`clump=0.160`, `spread=0.716`), Stress `0.317` (`91.8%` retention, `clump=0.140`, `spread=0.728`).
- **`rl_nodr` (No DR, `110.9s` CPU):** Nominal `0.344` (`ΔTact -0.0014 ± 0.0108`, **`ΔClump -0.0335 ± 0.0117`**), Stress `0.318` (`92.5%` retention, `ΔTact +0.0010 ± 0.0097`, **`ΔClump -0.0306 ± 0.0125`**).
- **`rl_dr` (With DR, `169.7s` CPU):** Nominal `0.343` (`ΔTact -0.0023 ± 0.0114`, `ΔClump -0.0275 ± 0.0141`, `ΔRole +0.0101 ± 0.0072`), Stress **`0.328`** (**`95.7%` retention**, `ΔTact +0.0111 ± 0.0102`, statistically significant **`ΔSpread +0.0251 ± 0.0091`** and **`ΔClump -0.0465 ± 0.0122`**!).
- **`exported_lua` (Zero-Dependency Pure-Lua):** Executed natively inside LuaJIT with `0` Python runtime calls, `max_abs_diff = 1.22e-6 (< 1e-5 contract, 200/200 argmax)`, `policy_load_count = 1`, bit-exact replay (`2dc61b2c2d97cb5a`). Unseen Nominal `0.337` (`ΔClump -0.0291 ± 0.0143`), Stress `0.308` (`91.3%` retention, `ΔTact -0.0097 ± 0.0098` — within 1 SE of baseline; differs from `rl_dr` because `lua_policy` queries live `_interceptDecide` obs with `0` fallbacks vs 1-step IPC hold + mid-step spawn fallback in `external` mode).
- **Known Stage 3 Training Gaps (Resolved in Stage 4):** Hostile hero AoE hazards (`team=2`) are now registered live into `EM.objects`; `gen2_horde_lua` expanded action diversity (`56.9% A0, 20.9% A8, 16.3% A2, 3.8% A4, 1.86% A7`), and `step_sync` exact trajectory-hash parity (`0.00e+00`) is verified across 3 HordeAI cases and masked Allied Heroes.

### Case Study C — Allied Hero Reward Hacking & Omnibus Action Collapse (Stage 4 Red-Team Audit)
- **Symptom (Caught by Independent `wc-reviewer`):** Initial Stage 4 hero MAPPO collapsed to `98.4% A4 + 1.6% A2` (`0%` across the other 8 actions) while logging `463` `ally_heals_or_peels` with only `29` ability casts; `GiftDraftNet` rewarded stalling via unnormalized episode sum `total_reward`.
- **Root Cause:** (1) `A2`/`A4` fell back to `ATK_FB`/`EVADE_FB` on CD, dominating `A0`/`A1`/`A6`; (2) `allyHealsOrPeels`/`lastCastAt` incremented before `_issueOrder` succeeded, and `entity_hurt` credited auto-attacks without checking `entindex_inflictor`; (3) `A7` granted unconditional `+0.10` `rTeam`.
- **Fix & Verified Outcome:** Added strict 10-action legality masking (`action_mask` in Lua, PyTorch, and exported pure-Lua `M.act(obs, mask)`), removed omnibus fallbacks from `A2`/`A3`/`A4`, credited spell/heal/peel rewards strictly after verified orders & spell inflictor events, and normalized `GiftDraftNet` return by episode length & controlled hero count. Post-fix unseen 40-episode eval (`5200..5207`): `trained_heroes_lua` uses a rich tactical mix (`33.8% A0, 31.4% A7, 25.4% A6, 5.3% A8, 4.0% A2..A4`), cuts hero deaths by **`-29%`** (`0.85` vs `1.20`), reduces hazard exposure (`0.150` vs `0.180`), nearly doubles real spell casts (`51.5` vs `27.4`), and achieves `rew = 0.0956 ± 0.0075` (and `0.1208 ± 0.0095`, `t=+3.61` in `mixed_2bot_2scripted`) vs `scripted_heroes` (`0.0733 ± 0.0135`).
