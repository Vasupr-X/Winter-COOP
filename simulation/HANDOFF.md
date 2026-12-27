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
  - `L2_MOCK_LUA`: **PASS** (`96/96` main suite + `test_sim_lab.py` Simulation Lab QA suite)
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

---

## 3. Artifact & Model Registry

| Artifact | Purpose / Generation |
| :--- | :--- |
| `simulation/artifacts/horde_policy_checkpoint_best.pt` | Trained `HordeAI` CTDE MAPPO v1-DR (`seed=202`, `domain_rand=True`, `gamma=0.88`) |
| `simulation/artifacts/horde_policy_nodr_best.pt` | Trained `HordeAI` CTDE MAPPO v1-NoDR ablation (`seed=202`, `domain_rand=False`) |
| `simulation/lua/exported_horde_policy.lua` | Exported zero-dependency pure-Lua MLP actor (`28 -> 64 -> 64 -> 9`, tanh) from `v1-DR` |
| `simulation/artifacts/training_metrics.json` / `training_metrics_nodr.json` | Full per-update & eval learning curves |
| `simulation/artifacts/evaluation_report.json` | Held-out 12-seed Nominal vs Sim-to-Real Stress & 1/4/8-worker throughput benchmark |
| `simulation/artifacts/demo_run_trace.json` | Seed-42 autonomous campaign trace (`trolls -> rest -> ogre_duo`) using pure-Lua `exported_horde_policy.lua` |
| `simulation/artifacts/demo_baseline_trace.json` | Seed-42 paired baseline trace using unmodified Winter Coop `HordeAI` |

---

## 4. Exact Continuation Plan (For Next Agent / Next Session)

### Next Immediate Milestone — Stage 4 (Stage E): Trainable Allied Heroes + 3×3 Gift Draft + Co-Evolution
1. **Add Hero Adapter Bridges (`simulation/lua/s2_adapter.lua` + `wc_runtime.lua`):**
   - Wire `Drow Ranger` (cursor-aim channel `h.wcDrowAim.targetPos` + Ice Shards), `Io` (`wisp_tether` proxy), and `Pudge` (`pudge_rot`/`pudge_meat_hook` + `PudgeJuniorAI`) alongside the existing `{Juggernaut, Puck, Bounty Hunter, Sven}` baseline team.
2. **Add 3×3 Gift Draft Module (`simulation/lua/gift_draft.lua`):**
   - Implement exact KB §1.2/§1.4 release rules: 3 drafts per run (before fight 1, after boss 1, after boss 2), 3 random eligible choices, max 2 personal gifts, transforming gifts prioritized while unowned, common gifts included.
   - Surface offered 3 gifts + chosen gift + active transformation flags in `viewer/index.html` and hero observation vector.
3. **Train Shared-Foundation Hero MARL Policy (`simulation/python/train_heroes_mappo.py`):**
   - Shared tactical actor conditioned on `hero_id` + active ability/gift transform mask + optional human teammate ping channel (`follow`, `hold`, `retreat`, `focus`, `assist`).
   - Strict fairness: heroes observe ONLY legally visible arena info (no future RNG or hidden state).
   - Co-evolution league: train against mixed generations (`gen_0` baseline `HordeAI` + `gen_1` `exported_horde_policy.lua`) AND mixed teammate compositions (1–3 scripted teammates + 1–3 learned bots).
   - Export trained allied hero policy to `simulation/lua/exported_hero_policy.lua` and verify side-by-side in `viewer/index.html`.

### Subsequent Milestones — Stages 5 & 6 (Stages F–H)
- **Stage 5 (Full Release-Rules Playthrough):** Wire all 7+ normal encounters, all 7 regular bosses (`elder_titan` `et_tile_*` GridNav, `treant` temp trees, `enigma`, `razor`, `jakiro`, `aa`), strict Level-1 start, no post-normal-fight heal/frozen CDs, `run.lua` 3-heart individual revive & 2-wipe defeat, `economy.lua` component shop + snowflakes/defects, 7 Rest NPCs, `evacuation.lua` + `greevil_ai.lua`, `duels.lua`, and `mirror_copies.lua`.
- **Stage 6 (Multi-System AI & Controlled Transfer):** Train `MirrorCopies` (Imitation Learning on `PlayerProfiler`), `AIDirector` (Gymnasium + PPO pacing/drama), `BossAI`, `GreevilAI`, `PudgeJuniorAI`; expand allied bots to 18 heroes; prepare owner-approved feature-flagged integration PR for `L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST`.
