# Winter Coop Simulation Lab — Conformance Registry, Gaps & Open Questions

- **Worktree / Branch:** `experiment/wc-simulation`
- **Pinned Game Code Base SHA:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (Package 8c `dev/r7-pkg8-l3fixes` HEAD, containing frozen reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Last Updated:** 2026-12-28 (Stage 4 Complete & Red-Team Audited)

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
| **Normal Encounters (`trolls, forest, bears, mechanical`)** | **ORIG + ADAPT** | `winter/encounters/{manager,common,trolls,forest,bears,mechanical}.lua`, `winter/arena.lua`. | 4 of 9 normal encounters running live (`wolf, ghost, stone, winged, meepo` scheduled for Stage 5B). Note real main-game spawn deferral bug found in `forest` (`CONFIRMED_GAME_FINDINGS.md`). |
| **Bosses (`ogre_duo, enigma, razor`)** | **ORIG + ADAPT** | `winter/bosses/{ogre_duo,cast_driver,modifier_wc_ogre_motion,enigma,razor}.lua`, `winter/encounters/boss_phase.lua`, `winter/boss_immunity.lua`. | 3 of 7 regular bosses running live (`treant, jakiro, ancient_apparition, elder_titan` scheduled for Stage 5B). Visual gestures/particles stubbed. |
| **Other 5 Normal Encounters & 4 Regular Bosses** | **MISSING (Stage 5B)** | `wolf`, `ghost`, `stone`, `winged`, `meepo`; `treant`, `jakiro`, `ancient_apparition`, `elder_titan`. | See `STAGE5_CONTRACT.md`: `treant` needs temp-tree GridNav; `elder_titan` needs `et_tile_0_0..7_7` `func_brush`; `wolf`/`ghost` tick via `Combat.tick`. |
| **7 Stage-4 Heroes (`v2_core` + `v1_classic`)** | **ORIG + ADAPT** | `sven`, `drow_ranger` (`wc_drow_slide_multishot` + Gust walls + `drow_ranger_frost_arrows`), `wisp` (`wc_link`/`wc_rotate`/`wc_move` + Io Empathy filters), `pudge` (`wc_reverse_hook`, `pudge_rot` gas push, `PudgeJuniorAI`), plus `juggernaut`, `puck`, `bounty_hunter`. | All 7 heroes run real Winter Coop `wc_*` Lua + minimal native spell proxies (`drow_ranger_frost_arrows/multishot/wave_of_silence`, `wisp_tether/spirits/overcharge`, `pudge_meat_hook/rot/dismember/flesh_heap`). Remaining 11 heroes scheduled for Stage 6. |
| **Release Rules: 3×3 Gift Draft** | **ORIG + SPEC** | `simulation/lua/gift_draft.lua` reusing real `winter/common_gifts.lua`, `winter/gifts.lua` (`Gifts.sync`), and `winter/rng.lua` (max 2 personal / 3 total, transforming priority, 3 stages in `--release-campaign`, zero free pre-draft `wc_*`). | Exact personal-vs-common weights & transforming flags beyond `lich#4` remain configurable (`GiftDraft.CFG`) pending owner KB ruling. `CommonGifts.onFightStart`/`onDeath` wired; shop-specific common gifts (`merchants_favor`, `roomy_backpack`, `heritage`, `rune_stash`) activate in Stage 5A. |
| **Hearts, Death, Revive & 2-Wipe Game Over** | **ORIG + ADAPT** | `winter/run.lua` driven live in `--release-campaign`: 3-heart on-spot 4s revive WITHOUT CD reset, `REST_NORMAL` no-heal + frozen CDs, `REST_BOSS` full heal + CD reset, 1st wipe emergency rescue vs 2nd wipe permanent defeat. | Active in `--release-campaign`; heart buying (`800g`) and full shop/snowflakes/NPCs scheduled for Stage 5A (`STAGE5_CONTRACT.md`). |
| **Evacuation & 16 Greevils (`GreevilAI`)** | **MISSING (Stage 5–6)** | `winter/evacuation.lua`, `winter/ai/greevil_ai.lua` (3 safe rooms, Old Year 1-hit kill, 3-attack detach, Hook does not detach). | Requires safe-room doorway triggers in `map_nav.lua` + `evacuation.lua` adapter hooks. |
| **Duel Tournament & Final Boss (`MirrorCopies`)** | **MISSING (Stage 5–6)** | `winter/duels.lua`, `winter/ai/mirror_copies.lua` (`1v2+3v4`, `1v3+2v4`, `1v4+2v3` -> 4 mirror copies). | `mirror_copies.lua` maps `wc_*` back to native Valve abilities (`Tier 3`), requiring native spell proxies + Imitation Learning pipeline. |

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
