# Winter Coop Simulation Lab — Context Handoff Journal

> **Scope:** Isolated experimental branch `experiment/wc-simulation` in worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`. This handoff journal is strictly separate from the main team's root `HANDOFF.md`.

---

## 1. Baseline & Isolation Provenance

- **Experimental Branch:** `experiment/wc-simulation`
- **Worktree Path:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Pinned Base Commit SHA (Package 8c):** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (HEAD of `dev/r7-pkg8-l3fixes`, containing frozen reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Main Game Files Modified:** **NONE** (`files-mentioned-by-the-user-dota/`, `tools/`, `handoff/`, `main`, `dev/r7-trunk`, `dev/r7-pkg8-l3fixes` are 100% untouched).
- **4-Tier Verification Status:**
  - `L1_STATIC`: **PASS** (`0 FAIL / 1 pre-existing WARN / 12 PASS` — main addon untouched)
  - `L2_MOCK_LUA`: **PASS** (`96/96` main suite + **13/13** `test_sim_lab.py` strict black-box QA suite)
  - `L3_ENGINE_TECH`: **NOT RUN** (by design; no Source 2 / Codex / Steam / Dota 2 launch)
  - `L4_AUTHOR_PLAYTEST`: **NOT RUN** (owner playtest only after future approved integration)

---

## 2. Completed Milestones (Stages 1, 2 & 3)

### Stage 1 — Architecture, Conformance & RL/MARL Design
- Audited Package 8c Lua codebase, map geometry (`inner_3840`), AI stack (`WorldState`, `Observer`, `AIDirector`, `HordeAI`, `BossAI`, `PlayerProfiler`, `GreevilAI`, `PudgeJuniorAI`, `MirrorCopies`), and RL/MARL stack (`LuaJIT`, `Gymnasium`, `PettingZoo`, `PyTorch CTDE MAPPO`, `SB3`, `RLlib`, pure-Lua export).
- Published [docs/ARCHITECTURE_AND_FEASIBILITY.md](docs/ARCHITECTURE_AND_FEASIBILITY.md), [docs/RL_CONTRACT.md](docs/RL_CONTRACT.md), and [docs/CONFORMANCE_AND_GAPS.md](docs/CONFORMANCE_AND_GAPS.md).

### Stage 2 — Headless Source 2 Adapter, Autonomous Campaign & 2D Viewer
- `simulation/lua/{json,map_nav,s2_adapter,wc_runtime}.lua`: Deterministic `0.05s` sub-tick Source 2 API emulation layer loading **38 real Winter Coop Lua modules** with real `npc_units_custom.txt` / `npc_abilities_custom.txt` KVs, `inner_3840` nav & dynamic obstacles, finite turn rate, hull separation, lethal `ApplyDamage`, full Lua modifier lifecycle + motion controllers, active tracking/linear projectiles, and seeded PRNG.
- `simulation/lua/{hero_bots,horde_policy_bridge,sim_runner,rl_worker}.lua`: 4 AI hero bots (`juggernaut`, `puck`, `bounty_hunter`, `sven`) across 4 strategies (`balanced`, `deathball`, `kiting_split`, `aggressive_focus`), real `trolls -> rest/economy -> ogre_duo` state machine, `VICTORY` / `LEGITIMATE_WIPE` / `SOFTLOCK_HANG` detector, bit-exact 64-bit FNV-1a replay hash, and clean stdout-isolated JSON IPC worker.
- `simulation/viewer/index.html`: Zero-dependency local HTML5 Canvas 2D observer with `Arena View` (`Demo: Trained Lua` vs `Demo: Baseline HordeAI` presets, unit click-inspector, hazards, AI action labels, timeline scrub) and `Training & Eval` dashboard (learning curves, action distribution bars, Sim-to-Real & throughput tables). Works locally on author's laptop via drag-and-drop without Python/LuaJIT.

### Stage 3 — Real CTDE MAPPO Training, Pure-Lua Export & Sim-to-Real Verification
- `simulation/python/{luajit_bridge,winter_coop_env,train_horde_mappo,export_policy_lua,evaluate_and_benchmark}.py`:
  - Implements both `PettingZoo ParallelEnv` (`WinterCoopHordeMARLEnv`) and `Gymnasium Env` (`WinterCoopHordeGymEnv`).
  - Trained two 50-update CTDE MAPPO models (`seed=202`, 6 parallel LuaJIT workers, ~160k agent transitions each; validation seeds `5000..5003`):
    - **v1-DR (`artifacts/horde_policy_checkpoint_best.pt`, wall `169.7s`):** Domain Randomization (`0.2s–0.8s` cadence, physics & obs jitter). On **48 strictly unseen test episodes (`5100..5111 × 4 strategies`)**: Nominal `0.343` (`ΔTact -0.0023 ± 0.0114` vs baseline `0.346`), Stress `0.328` (**`95.7%` retention**, `ΔTact +0.0111 ± 0.0102`, statistically significant **`ΔSpread +0.0251 ± 0.0091`** and **`ΔClump -0.0465 ± 0.0122`**!).
    - **v1-NoDR (`artifacts/horde_policy_nodr_best.pt`, wall `110.9s`):** Ablation without DR. Unseen Nominal `0.344` (`ΔClump -0.0335 ± 0.0117`), Stress `0.318` (`92.5%` retention, `ΔTact +0.0010 ± 0.0097`, **`ΔClump -0.0306 ± 0.0125`**).
  - Exported `v1-DR` to **zero-dependency pure Lua**: `simulation/lua/exported_horde_policy.lua` (`max_abs_diff = 1.22e-6 < 1e-5`, `200/200` argmax parity, `policy_load_count = 1` per worker, bit-exact replay hash `2dc61b2c2d97cb5a`). On the 48 unseen test episodes: Nominal `0.337` (`ΔClump -0.0291 ± 0.0143`), Stress `0.308` (`91.3%` retention, `ΔTact -0.0097 ± 0.0098` — within 1 SE of baseline `0.317`; differs from `rl_dr` because `lua_policy` evaluates live `_interceptDecide` observations with `0` baseline fallbacks rather than 1-step IPC hold).
  - Throughput (`baseline` microbenchmark): `132.7x` real-time (`6,480 agent steps/s`) across 8 parallel LuaJIT workers on 12-core CPU (excluding PyTorch inference).

### Stage 4 — Trainable Allied Heroes, 3×3 Gift Draft, Co-Evolution, Exact `step_sync` Parity & Portable Lab
- **Expanded Runtime (`50` real Winter Coop modules):** Added `drow_ranger`, `wisp`, `pudge` (`v2_core` roster alongside `v1_classic` + custom 4-hero rosters), 4 encounters (`trolls, forest, bears, mechanical`), 3 bosses (`ogre_duo, enigma, razor`), channeling engine, `GiftDraft` (`simulation/lua/gift_draft.lua`, real `common_gifts.lua` + `gifts.lua` + `rng.lua`, max 2 personal / 3 total, zero pre-draft `wc_*`), real **hostile hero AoE hazards (`team=2`)**, deterministic hazard & wall sorting, and `--release-campaign` (`3-heart` revive, 2-wipe defeat, no post-normal-fight heal, frozen rest CDs).
- **Allied Hero MARL (`simulation/python/train_heroes_mappo.py` + `simulation/lua/hero_policy_bridge.lua`):** Shared `HeroActor (44->64->64->10)` with strict **10-action legality mask**, `CentralHeroCritic (54->64->64->1)`, and `GiftDraftNet (12->32->1)` REINFORCE with length- & hero-count-normalized returns. Trained **80 updates** (`45` initial + `35` resumed via `--resume-from`, verifying full checkpoint/best-weights/RNG resume), exported to zero-dependency `simulation/lua/exported_hero_policy.lua` (`actor_diff=4.02e-7`, `draft_diff=3.29e-8`, `200/200` argmax).
  - Unseen Eval (`5200..5207 × 5 scenarios = 40` ep, 3×3 draft, `0` errors): `trained_heroes_lua` (`rew=0.0956±0.0075`, `win=22.5%`, `deaths=0.85` [-29%], `haz=0.150` [-16%], `casts=51.5` [+88%], diverse non-collapsed actions `33.8% A0 / 31.4% A7 / 25.4% A6 / 5.3% A8 / 4.0% A2..A4`) and `mixed_2bot_2scripted` (`rew=0.1208±0.0095`, `ΔRew=+0.0475±0.0132`, `t=+3.61`) vs `scripted_heroes` (`rew=0.0733±0.0135`, `win=20.0%`, `deaths=1.20`, `casts=27.4`).
- **Co-Evolution Gen-2 `HordeAI` (`simulation/python/train_coevolution.py`):** Warm-started from Gen-1 across 4 encounters + hostile hero AoE hazards + scripted & learned Gen-1 Lua heroes (`60` total Gen-2 updates: 45 + 15 polish), exported to `simulation/lua/exported_horde_policy_gen2.lua` (`max_abs_diff=1.55e-6`, `200/200`).
  - Unseen Eval (`5200..5207 × 4 encounters = 32` ep, `0` errors): `gen1_horde_lua` (`0.4197±0.0156`, `ΔClump=-0.0685±0.0222`) & `gen2_horde_lua` (`0.4098±0.0174`, `ΔClump=-0.0602±0.0180`, richer actions `56.9% A0 / 20.9% A8 / 16.3% A2 / 3.8% A4 / 1.86% A7` [6× more AoE evasion], `97.0%` physics-perturbed retention) vs `gen0_baseline` (`0.3928±0.0177`, `clump=0.229`).
- **Exact `step_sync` Trajectory-Hash Parity (Req #7):** `exact_behavioral_parity = true`, `diff = 0.00e+00`, `policy_load_count = 1` across 3 HordeAI cases (`5201/trolls/v1/all4`, `5202/trolls/v2/draft`, `5203/forest/v2/draft`) AND masked Allied Heroes (`5201/trolls/v2/draft`).
- **Portable Offline Author Viewer & Hardened Interactive Lab:** Built `simulation/dist/winter_coop_viewer_portable.zip` (`1.01 MB`, 4 unsubsampled traces, 4 metrics JSONs, offline `file://` zero-CORS) and `simulation/python/lab_server.py` (strict static allowlist, loopback `Origin` & `application/json` CSRF checks, non-blocking `429` lock).
- **Red-Team Audit & Real Main-Game Findings:** Independent `wc-reviewer` audit caught 4 CRITICAL & 7 MAJOR issues (hero reward hacking, omnibus fallback action collapse, draft credit assignment, checkpoint resume, CSRF/static exposure, viewer co-evolution parsing) — ALL resolved and verified by **11/11** black-box QA tests. Surfaced 2 real main-game bugs in `simulation/docs/CONFIRMED_GAME_FINDINGS.md` without modifying `winter/`.

### Stage 5 — Full Act I–III Release-Rules Campaign, Economy/Shop/Snowflakes/Rest NPCs & All 17 Scenarios (Red-Team Audited)
- **Expanded Runtime (`71` real Winter Coop modules):** Wired ALL 9 normal encounters (`trolls, forest, bears, mechanical, wolf, ghost, stone, winged, meepo`), ALL 7 regular bosses (`ogre_duo, treant, enigma, razor, jakiro, aa, et`), **Evacuation + 16 Greevils + Old Year** (`evacuation.lua`, `old_year.lua`, `greevil_ai.lua`), **Act II 3-Round PvP Duels** (`duels.lua`, verified `5/6` rounds settled by lethal combat kills before timeout), and **Act III Final Boss `MirrorCopies`** (`mirror_copies.lua`).
- **Release Economy, Shop, Snowflakes & Rest NPCs (`simulation/lua/rest_economy_driver.lua` + `s2_adapter.lua`):** Full 15-slot inventory aligned with all 20 `Economy.COMPONENTS`, auto-combining recipes (`dota_item_combined`), Scepter/Shard, Snowflakes (`Snowflakes.getEligiblePool`/`reconcileInventory`/`applyToHero`), Defect Remover, Passive Amp, Oracle predictions + cards, Mephistopheles deals, Yaykin Eggs + Boss settle, and Master escrow.
- **Full Act I–III Release-Rules Victory (`simulation/artifacts/demo_stage5_full_campaign.json`, seed 10, trained Lua heroes + Gen-2 Lua HordeAI):** `VICTORY (release_campaign_cleared)` in `721.80s`, `194` kills, `12` gift drafts, `0` wipes, **`0` runtime errors**, **`0` ghost `h_-1`**; `goldSpent=119,075`, `itemsBought=32`, `heartsBought=33`, `sceptersBought=1`, `shardsBought=4`, `snowflakesBought=71`, `defectsRemoved=5`, `mephistoAccepted=12`, `oracleCards=36`, `yaykinTaken=2`, `yaykinSettled=2`.
- **Stage 5 Red-Team Audit & Fixes:** Independent `wc-reviewer` caught 3 CRITICAL + 3 MAJOR issues (Act II Duels field name `rounds[round]`/`activePairs`, 6 `rest_economy_driver.lua` API mismatches for Snowflakes/Oracle/Mephisto/Yaykin/Rerolls/Defects, dead `st.errors` QA check -> `st.runtimeErrors`, `Economy.COMPONENTS` recipe sync, `IsRealHero()` `pid >= 0` fixing ghost `h_-1`, final-boss 1-retry + evacuation wipe handling) — ALL fixed and verified by **12/12** strict black-box QA tests + deterministic `manager.objects:getHazards()` sorting + blind fog-of-war arena patrol.
- **Updated Interactive Lab & Portable Viewer:** `lab_server.py` & `viewer/index.html` now expose all 9 encounters, all 8 bosses, and Full Act I–III Campaign mode; `simulation/dist/winter_coop_viewer_portable.zip` (`1.28 MB`) bundles all 4 unsubsampled Stage 1–4 traces + Stage 5 full Act I–III campaign trace.
- **Confirmed Main-Game Finding 1 Recurrences:** Logged `stone` (seed 33) and `bears` (seed 22) alongside `forest` (seed 42) in `simulation/docs/CONFIRMED_GAME_FINDINGS.md`.

### Stage 6A — Multi-System AI Training (`AI Director` PPO, `MirrorCopies` Imitation Learning, `GreevilAI` MARL)
- **Track 6A-1 (`AI Director` Dramaturgy & Pacing PPO):** `director_policy_bridge.lua`, `director_rl_worker.lua`, `train_director_ppo.py` -> zero-dependency `exported_director_policy.lua` (`max_abs_diff=5.01e-6`, `200/200` argmax, **`py_vs_lua_max_drama_diff=0.000000`**).
  - Strictly disjoint unseen test (`6100..6115`, 16 paired episodes, `0` errors, `0` cap violations): `drama_score = +0.2853 ± 0.0252` vs baseline `+0.0014 ± 0.0271` (**`Δ = +0.2839 ± 0.0120`**, `16/16` improved), `tension_arc +0.0226`, `respite_fairness +0.0448`, `motif_entropy +0.1317`, `close_call +0.0190`, `hero_deaths 0.75 vs 0.81`. Closed-loop respite fires **2.4× more** when heroes are low-HP/overloaded (`33.3%` vs `13.8%`) and **10.4× less** when healthy (`0.5%` vs `5.5%`).
- **Track 6A-2 (`MirrorCopies` Style-Conditioned Imitation Learning on `PlayerProfiler`):** `mirror_policy_bridge.lua`, `mirror_demo_collector.lua`, `train_mirror_imitation.py` -> zero-dependency `exported_mirror_policy.lua` (`max_abs_diff=9.54e-7`, `200/200` argmax). Trained `MirrorBCNet (32->64->64->8)` with `masked_CE + 0.35*KL` on `17,927` real multi-style hero demonstrations across all 7 heroes.
  - Strictly disjoint unseen test (`6200..6215`, 16 seeds, `0` errors):
    - `real_hero_bots`: `action_tvd = 0.2219 ± 0.0153` vs baseline `0.3102 ± 0.0206` (**`Δ = -0.0883 ± 0.0158`, `5.6 SE` better**), `cosine_sim = 0.9355` vs `0.8806` (**`+0.0549 ± 0.0115`**).
    - `synthetic_4style` (4 personalities on same hero): `action_tvd = 0.4774 ± 0.0145` vs `0.5521` (**`Δ = -0.0747 ± 0.0127`, `5.9 SE` better**), `cosine_sim = 0.7949` vs `0.6843` (**`+0.1106 ± 0.0145`, `7.6 SE` better**), preserving high personality separation (`style_distinguishability_tvd = 0.7624`).
- **Track 6A-3 (`GreevilAI` Evacuation Pack Coordination CTDE MAPPO):** `greevil_policy_bridge.lua`, `greevil_rl_worker.lua`, `train_greevil_mappo.py` -> zero-dependency `exported_greevil_policy.lua` (`max_abs_diff=1.95e-7`, `200/200` argmax, **exact `0.0 ± 0.0` Python-vs-Lua parity** across 16 unseen episodes, `0` invariant violations, `0` errors).
  - Unseen test (`6400..6415`, 16 episodes across all 3 safe rooms): beats baseline on `latches_per_ep` (`44.56 ± 1.57` vs `42.94 ± 1.31`), `intercept_alignment` (`0.341` vs `0.304`), and `avg_escape_delay_s` (`21.16s` vs `20.62s`), while trailing on `pack_angular_spread` (`0.419` vs `0.577`) due to symmetric shared-actor flank selection (logged honestly for Stage 6B unit-parity symmetry fix).

---

## 3. Artifact & Model Registry

| Artifact | Purpose / Generation |
| :--- | :--- |
| `simulation/lua/exported_director_policy.lua` / `artifacts/director_training_metrics.json` | Stage 6A `AI Director` Dramaturgy & Pacing PPO (`24->64->64->6`, unseen `Δdrama=+0.2839`, `0` errors) |
| `simulation/lua/exported_mirror_policy.lua` / `artifacts/mirror_imitation_report.json` | Stage 6A `MirrorCopies` Style-Conditioned Imitation Learning (`32->64->64->8`, unseen `ΔTVD=-0.0883`, `0` errors) |
| `simulation/lua/exported_greevil_policy.lua` / `artifacts/greevil_training_metrics.json` | Stage 6A `GreevilAI` Evacuation Pack CTDE MAPPO (`20->48->48->5`, exact `py==lua`, `0` invariant violations) |
| `simulation/artifacts/demo_stage5_full_campaign.json` | Stage 5 Full 14-Stage Act I–III Release Campaign Victory trace (trained Lua heroes + Gen-2 HordeAI, Economy/Snowflakes/NPCs/Duels/Mirrors) |
| `simulation/artifacts/generations/horde_gen1_dr.pt` / `exported_horde_gen1.lua` | Gen-1 `HordeAI` CTDE MAPPO v1-DR (`seed=202`, `28->64->64->9`) |
| `simulation/artifacts/generations/heroes_gen1_mappo.pt` / `exported_heroes_gen1.lua` | Gen-1 Allied Heroes CTDE MAPPO + `GiftDraftNet` (`44->64->64->10` masked + `12->32->1`) |
| `simulation/artifacts/generations/horde_gen2_coevo.pt` / `exported_horde_gen2.lua` | Gen-2 Co-Evolved `HordeAI` across 4 encounters + hero AoEs + Gen-1 Lua heroes |
| `simulation/artifacts/hero_training_metrics.json` & `coevolution_report.json` | Full Stage 4 training curves, unseen cross-generation matchups (`mean ± SE`), and multi-seed `step_sync` hashes |
| `simulation/artifacts/demo_stage4_{scripted,trained_heroes}.json` | Paired seed-7 release-campaign traces (`v2_core`, `draft`, Gen-2 HordeAI) |
| `simulation/dist/winter_coop_viewer_portable.zip` | Portable zero-dependency offline browser viewer bundle for author's PC (`1.28 MB`, 5 demo traces + 4 metrics JSONs) |
| `simulation/artifacts/horde_policy_checkpoint_best.pt` / `horde_policy_nodr_best.pt` | Stage 3 DR & NoDR checkpoints (`evaluation_report.json`, `demo_run_trace.json`, `demo_baseline_trace.json`) |

---

## 4. Exact Continuation Plan (Stage 6 Active)

### Stage 6A — Train Specialized Enemy AI Systems & Export to Pure Lua
1. **`AI Director` (Gymnasium + PPO):** Train pacing/drama/encounter-variety controller (`train_director_ppo.py`) optimizing tension curve, respite windows, and variety (NEVER hero-kill maximization!) and export pure-Lua policy (`exported_director_policy.lua`).
2. **`MirrorCopies` (Imitation Learning on `PlayerProfiler`):** Train behavioral-cloning policy (`train_mirror_imitation.py`) from hero match/duel trajectories so Act III Mirror Copies reproduce each hero's actual combat style, positioning, and spell cadence; export pure-Lua policy (`exported_mirror_policy.lua`) and compare behavioral similarity vs baseline `mirror_copies.lua`.
3. **`GreevilAI` (MARL Pack Coordination):** Train multi-agent Greevil pack interception/flanking during real `evacuation.lua` runs (`train_greevil_mappo.py`), export `exported_greevil_policy.lua`, and evaluate vs baseline `greevil_ai.lua`.

### Stage 6B — Gen-2 Multi-Scenario Allied Heroes, Gen-3 Co-Evolved HordeAI & 18-Hero Expansion
- Retrain **Gen-2 Allied Heroes** across ALL 9 encounters + bosses (including destructible objectives like Meepo Holes & itemized builds) and **Gen-3 Co-Evolved HordeAI** across all 9 encounters.
- Progressively expand hero adapter support from 7 heroes toward all 18 Winter Coop beta heroes (`lich`, `lycan`, `beastmaster`, `techies`, `brewmaster`, `chen`, `earth_spirit`, `templar_assassin`, `faceless_void`, `rubick`, `bane`).
