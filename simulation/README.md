# Winter Coop Simulation Lab

Autonomous headless simulation, multi-agent reinforcement learning (MARL), and interactive 2D observation environment for **Winter Coop** (Dota 2 Source 2 PvE custom game).

- **Branch:** `experiment/wc-simulation`
- **Pinned Base Commit (Package 8c):** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (HEAD of `dev/r7-pkg8-l3fixes`, containing frozen reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Strict Isolation:** Zero modifications to `files-mentioned-by-the-user-dota/`, main branches, `tools/`, `handoff/`, or global agent settings. Reuses **71 real Winter Coop Lua modules** directly via LuaJIT.

---

## 1. Prerequisites & Environment Setup

1. **LuaJIT 2.1 (`luajit-cli.exe`):** Already expected at `%USERPROFILE%\tools\luajit\bin\luajit-cli.exe` (or override via `LUAJIT_EXE` env var).
2. **Project-Local Python RL Environment (`.venv` inside `simulation/`, gitignored):**
   ```powershell
   cd E:\Projects\tempdoner\.worktrees\wc-simulation
   & "$env:USERPROFILE\tools\uv\uv.exe" venv simulation\.venv --python 3.12
   & "$env:USERPROFILE\tools\uv\uv.exe" pip install --python simulation\.venv\Scripts\python.exe numpy gymnasium pettingzoo
   & "$env:USERPROFILE\tools\uv\uv.exe" pip install --python simulation\.venv\Scripts\python.exe torch --index-url https://download.pytorch.org/whl/cpu
   ```
   *No GPU, paid cloud services, or Steam/Dota 2 installation required.*

---

## 2. Quickstart Commands

All commands below assume working directory `E:\Projects\tempdoner\.worktrees\wc-simulation`:

### A. Autonomous Mini-Campaign Demo (`trolls -> rest/economy -> ogre_duo`)
```powershell
$lj = "$env:USERPROFILE\tools\luajit\bin\luajit-cli.exe"
# Baseline real Winter Coop HordeAI:
& $lj simulation\lua\sim_runner.lua --demo --seed 42 --policy baseline --out simulation\artifacts\demo_baseline_trace.json
# Trained zero-dependency pure-Lua HordeAI policy (ZERO Python required!):
& $lj simulation\lua\sim_runner.lua --demo --seed 42 --policy lua_policy --out simulation\artifacts\demo_run_trace.json
```

### B. Deterministic Replay & Softlock Detector Verification
```powershell
& $lj simulation\lua\sim_runner.lua --repro-check --seed 42 --policy baseline
& $lj simulation\lua\sim_runner.lua --repro-check --seed 42 --policy lua_policy
& $lj simulation\lua\sim_runner.lua --test-softlock
& $lj simulation\lua\sim_runner.lua --benchmark --episodes 3
```

### C. Interactive 2D Observation Viewer, Portable Author ZIP & Interactive Lab
- **Option 1 (Portable Offline ZIP — Zero Python, Zero LuaJIT, Zero CORS on Author's Laptop):**
  Unzip [`simulation/dist/winter_coop_viewer_portable.zip`](dist/winter_coop_viewer_portable.zip) (`~2.04 MB`, `portable_data.js` with 7 bundled traces including Stage 5 `v2_core`, Stage 7 `v4_control_burst` 18-hero, and Stage 8 All-6-AI full Act I–III campaigns + 10 metrics JSONs covering HordeAI Gen-1/2/3, Allied Heroes, AI Director v2, MirrorCopies v2, GreevilAI v2, and Economy RL + `VIEWER_README.txt`) anywhere and double-click `index.html`.
- **Option 2 (Interactive Lab Server — Custom Hero Rosters, Gifts, Policies & Live Experiments):**
  ```powershell
  simulation\.venv\Scripts\python.exe simulation\python\lab_server.py --host 127.0.0.1 --port 8765
  # Open http://127.0.0.1:8765/viewer/index.html
  ```
  Use **Arena View** (with the Gift Drafts & Hero Builds panel), **Training & Eval** (HordeAI + Hero learning curves & Co-Evolution matchups), or **Interactive Lab** (configure 4-hero rosters from **all 18/18 active beta heroes** across 5 presets, gift modes, all 9 encounters, all 8 bosses, Short/Full Act I–III Campaign, Horde & Hero policy generations, and run live experiments).

### D0. Stage 5 Command — Full Act I–III Release-Rules Playthrough (`Economy + Snowflakes + NPCs + Evacuation + Duels + Mirror Copies`)
```powershell
$lj = "$env:USERPROFILE\tools\luajit\bin\luajit-cli.exe"
& $lj simulation\lua\sim_runner.lua --full-campaign --team-preset v2_core --gift-mode draft --hero-policy lua_policy --hero-policy-path simulation\lua\exported_hero_policy.lua --policy lua_policy --policy-path simulation\lua\exported_horde_policy_gen2.lua --seed 10 --trolls-duration 12 --max-stage-time 180 --out simulation\artifacts\demo_stage5_full_campaign.json
```

### D. Stage 4 Commands — Allied Hero MARL, Co-Evolution, Release Campaign & Portable ZIP
```powershell
$py = "simulation\.venv\Scripts\python.exe"
$lj = "$env:USERPROFILE\tools\luajit\bin\luajit-cli.exe"
# Train Allied Heroes (CTDE MAPPO + 10-action legality mask + GiftDraftNet REINFORCE, resumable):
& $py simulation\python\train_heroes_mappo.py --updates 45 --num-workers 8 --steps-per-update 48 --eval-every 15 --domain-rand --horde-policy-path simulation\lua\exported_horde_policy.lua
# Resume from checkpoint:
& $py simulation\python\train_heroes_mappo.py --resume-from simulation\artifacts\hero_policy_checkpoint.pt --updates 35 --num-workers 8 --steps-per-update 48 --eval-every 15 --domain-rand --horde-policy-path simulation\lua\exported_horde_policy.lua
# Co-evolve Gen-2 HordeAI against diverse scripted + learned Lua heroes & run unseen eval + step_sync parity:
& $py simulation\python\train_coevolution.py --updates 45 --num-workers 8 --steps-per-update 48
# Run release-rules campaign (3x3 Gift Draft, v2_core = Sven/Drow/Io/Pudge, 3-heart revive, no post-normal heal):
& $lj simulation\lua\sim_runner.lua --release-campaign --team-preset v2_core --gift-mode draft --seed 7 --hero-policy lua_policy --hero-policy-path simulation\lua\exported_hero_policy.lua --policy lua_policy --policy-path simulation\lua\exported_horde_policy_gen2.lua --out simulation\artifacts\demo_stage4_trained_heroes.json
# Rebuild portable offline viewer ZIP:
& $py simulation\python\build_portable_viewer.py --out simulation\dist\winter_coop_viewer_portable.zip
```

### D. Train Hybrid `HordeAI` with PyTorch CTDE MAPPO & Export to Pure Lua
```powershell
$py = "simulation\.venv\Scripts\python.exe"
& $py simulation\python\train_horde_mappo.py `
  --updates 50 --steps-per-update 64 --num-workers 6 --seed 202 `
  --gamma 0.88 --lr 0.001 --ent-start 0.035 --ent-end 0.012 `
  --domain-rand --eval-every 5 `
  --checkpoint-out simulation\artifacts\horde_policy_checkpoint.pt `
  --metrics-out simulation\artifacts\training_metrics.json `
  --export-lua-out simulation\lua\exported_horde_policy.lua
```

### E. Held-Out Sim-to-Real Evaluation & Parallel Throughput Benchmark
```powershell
& $py simulation\python\evaluate_and_benchmark.py `
  --seeds "5000..5011" --eval-workers 6 `
  --dr-checkpoint simulation\artifacts\horde_policy_checkpoint_best.pt `
  --nodr-checkpoint simulation\artifacts\horde_policy_nodr_best.pt `
  --lua-policy simulation\lua\exported_horde_policy.lua `
  --bench-workers "1,4,8" `
  --out simulation\artifacts\evaluation_report.json
```

### F. Run Independent Black-Box QA Suite
```powershell
& $py simulation\python\tests\test_sim_lab.py -v
```

---

## 3. Verified Milestone Results (Stages 1, 2 & 3)

| Verification / Experiment | Observed Result |
| :--- | :--- |
| **Reused Real Winter Coop Modules** | **38** real modules (`rng`, `arena_cfg`, `spatial`, `run`, `progression`, `economy`, `boss_immunity`, `encounters.*`, `ai.{observer,director,horde_ai,boss_ai,player_profiler}`, `arena`, `trolls`, `cast_driver`, `ogre_duo`, `modifier_wc_ogre_motion`, `swordsman`, `mages`, `hunter`, `modifier_wc_bh_poisons`, `pack_sven`, `gifts`, etc.) |
| **Autonomous Campaign (`trolls -> rest -> ogre_duo`, seed 42)** | `VICTORY`, exact 64-bit FNV-1a replay hash match (`baseline`: `c95cc42ef37d8cd8`; `lua_policy`: `2dc61b2c2d97cb5a`) |
| **Softlock vs Wipe Detector** | Correctly classifies synthetic unreachable enemy as `SOFTLOCK_HANG` (`enemy_unreachable_oob`) distinct from `LEGITIMATE_WIPE` |
| **Pure-Lua Policy Export Parity (`exported_horde_policy.lua`)** | `max_abs_diff = 1.22e-6` (`< 1e-5` contract), `200/200` (100%) argmax match, zero FFI/Python dependencies, `policy_load_count = 1` per worker (no per-step disk reload) |
| **Disjoint Unseen Test Set (`5100..5111 × 4 strategies = 48` episodes, Nominal `0.2s`)** | `baseline`: `0.346` (`clump=0.160`, `spread=0.716`) · `rl_nodr`: `0.344` (`ΔTact -0.0014 ± 0.0108`, **`ΔClump -0.0335 ± 0.0117`**) · `rl_dr`: `0.343` (`ΔTact -0.0023 ± 0.0114`, `ΔClump -0.0275 ± 0.0141`, `ΔRole +0.0101 ± 0.0072`) · `exported_lua`: `0.337` (`ΔTact -0.0087 ± 0.0118`, **`ΔClump -0.0291 ± 0.0143`**) |
| **Disjoint Unseen Sim-to-Real Stress (`0.8s` Source 2 cadence + turn/windup jitter, `N = 48`)** | `baseline`: `0.317` (`91.8%` ret) · `rl_nodr`: `0.318` (`92.5%` ret, **`ΔClump -0.0306 ± 0.0125`**) · **`rl_dr`: `0.328` (`95.7%` ret, `ΔTact +0.0111 ± 0.0102`, **`ΔSpread +0.0251 ± 0.0091`**, **`ΔClump -0.0465 ± 0.0122`**)** · `exported_lua`: `0.308` (`91.3%` ret, `ΔTact -0.0097 ± 0.0098`, `ΔClump -0.0242 ± 0.0123`) |
| **Simulation Throughput (`baseline` microbenchmark, 12-core CPU)** | 1 worker: `36.2x` (`1,659 agent steps/s`) · 4 workers: `95.8x` (`4,671/s`) · **8 workers: `132.7x` real-time (`6,480 agent steps/s`)** *(excludes PyTorch inference overhead)* |
| **Training Compute Profile** | 50 MAPPO updates (~160k agent transitions across 6 workers): **169.7s (~2.8 min DR) / 110.9s (~1.9 min NoDR) on CPU**, ~1.2 GB RAM |

> **Honest Interpretation Notes:**
> - On the 48 truly unseen test episodes (`5100..5111`, strictly disjoint from training `100..4999` and validation `5000..5003`), the clearest statistically significant (`|mean| > 2×SE`) learned behavioral improvements are **clumping reduction (`-20%` to `-33%`)** and **`rl_dr` angular encirclement spread under `0.8s` stress (`+0.0251 ± 0.0091`)**. Overall composite `tactical_score` delta vs real Winter Coop `HordeAI` remains within `~1.1 SE` (`+0.0111 ± 0.0102` for `rl_dr` stress, `-0.0097 ± 0.0098` for `exported_lua` stress).
> - `rl_dr` (`external` IPC) and `exported_lua` (`lua_policy`) share identical weights (`max_abs_diff = 1.22e-6`, `200/200` argmax), but differ slightly over full episodes because `external` mode holds step-boundary observations across `decisionDt` and falls back to baseline on mid-step spawns, whereas `lua_policy` queries live `_interceptDecide` observations with `0` fallbacks.
> - Four actions (`A1`, `A3`, `A5`, `A6`) remain near-zero (`< 1%`) after 50 updates (`~83%` in `A0 + A8`, `~13%` in `A4`), and `hazard_exposure_rate = 0.0` in `trolls` because `troll_ground_net` is friendly-team (leaving `A7` hazard evasion without hostile AoE training signal until player AoE hazards are registered in `WorldState`).

---

## 3B. Verified Stage 4 Milestone Results (Allied Heroes, 3×3 Gift Draft, Co-Evolution, Exact `step_sync` Parity & Portable Lab)

All metrics below are verified verbatim on disk in [`artifacts/coevolution_report.json`](artifacts/coevolution_report.json) and [`artifacts/hero_training_metrics.json`](artifacts/hero_training_metrics.json) after independent Red-Team audit (`wc-reviewer`) fixes and **11/11** black-box QA tests (`test_sim_lab.py`):

| Verification / Experiment | Observed Result (`L2_MOCK_LUA` — NOT `L3`/`L4`) |
| :--- | :--- |
| **Reused Real Winter Coop Modules** | **50** real modules (added `drow`, `support`, `second_pudge`, `pudge_junior_ai`, `utility_ai`, `common_gifts`, `forest`, `bears`, `mechanical`, `enigma`, `razor`, etc.) |
| **Heroes & Scenarios Wired** | **7 heroes** (`v2_core`: `sven, drow_ranger, wisp, pudge`; `v1_classic`: `juggernaut, puck, bounty_hunter, sven`), **4 encounters** (`trolls, forest, bears, mechanical`), **3 bosses** (`ogre_duo, enigma, razor`), real **3×3 Gift Draft** (`gift_draft.lua`, max 2 personal / 3 total, zero free pre-draft `wc_*`), real **hostile hero AoE hazards (`team=2`)** |
| **Exact `step_sync` Behavioral Parity (Req #7)** | **`exact_behavioral_parity = true`**, `mean_reward_diff = 0.00e+00`, `policy_load_count = 1`, exact canonical trajectory `sha256` match across **3 HordeAI cases** (`5201/trolls/v1/all4` `1a1cf6f9b4a74550`, `5202/trolls/v2/draft` `7c5aafd089cdcac4`, `5203/forest/v2/draft` `3db07fcb12790a8f`) **AND Allied Heroes** (`5201/trolls/v2/draft` `f11b429cb3782257`, `660` decisions)! |
| **Pure-Lua Export Numerical Parity** | `exported_hero_policy.lua`: actor `max_abs_diff = 4.02e-7` (`200/200`), draft `3.29e-8` (`200/200`). `exported_horde_policy_gen2.lua`: `max_abs_diff = 1.55e-6` (`200/200`). |
| **Allied Heroes Unseen Eval (`5200..5207 × 5 scenarios = 40` ep, 3×3 draft, zero reward hacking)** | `scripted_heroes`: `rew = 0.0733 ± 0.0135`, `win = 20.0%`, `deaths = 1.20`, `haz = 0.180`, `casts = 27.4` · **`trained_heroes_lua` (4 bots):** `rew = 0.0956 ± 0.0075` (`ΔRew +0.0222 ± 0.0131`), `win = 22.5%`, **`deaths = 0.85` (`-29%` fewer deaths)**, `haz = 0.150` (`-16%`), **`casts = 51.5` (`+88%`)**, non-collapsed actions (`33.8% A0, 31.4% A7, 25.4% A6, 5.3% A8, 4.0% A2/A3/A4`) · **`mixed_2bot_2scripted`:** **`rew = 0.1208 ± 0.0095`** (**`ΔRew +0.0475 ± 0.0132`, `t = +3.61`**), `win = 22.5%`, `haz = 0.141`, `casts = 40.7`. `0` errors. |
| **HordeAI Co-Evolution Unseen Eval (`5200..5207 × 4 encounters = 32` ep, real hero AoE hazards)** | `gen0_baseline`: Nominal `0.3928 ± 0.0177` (`spread=0.767, clump=0.229, haz=0.1066`), Perturbed `0.3918 ± 0.0144` · `gen1_horde_lua`: Nominal `0.4197 ± 0.0156` (`ΔClump -0.0685 ± 0.0222`, `ΔSpread +0.0307 ± 0.0142`), Perturbed `0.4031 ± 0.0133` (`96.0%` ret) · `gen2_horde_lua`: Nominal `0.4098 ± 0.0174` (`ΔClump -0.0602 ± 0.0180`, `ΔSpread +0.0288 ± 0.0143`, richer actions: `56.9% A0, 20.9% A8, 16.3% A2, 3.8% A4, 1.86% A7` — 6× more `A7` evasion!), Perturbed `0.3974 ± 0.0123` (`97.0%` ret). `0` errors. |
| **Portable Offline Viewer & Security** | [`dist/winter_coop_viewer_portable.zip`](dist/winter_coop_viewer_portable.zip) (`1.01 MB`, 4 unsubsampled traces, 4 metrics JSONs, zero external URLs); `lab_server.py` enforces strict static allowlist (blocks `.py`/`.lua`/`.pt`/`.venv`), loopback `Origin` & `application/json` CSRF checks, and non-blocking `429` lock. |

> **Honest Stage 4 Scientific Notes:**
> - **Sim physics perturbation is L2 simulation robustness, NOT live Source 2 L3 transfer verification.**
> - On `demo_stage4_*` release campaigns (`seed=7`, `v2_core`, `draft`), both scripted and trained heroes clear `trolls -> forest` with 0 errors and hit the `120s` stage timer in `ogre_duo` because item-less `v2_core` lacks DPS to out-damage Frostmage `heal_beam` — motivating Stage 5A (real `economy.lua` shop, items & snowflakes!).
> - Single-encounter hero training trains Draft Stage 1; Draft Stages 2 & 3 run in campaigns and will train natively in Stage 5 multi-fight rollouts.
> - Between `gen1_horde_lua` and `gen2_horde_lua`, reward difference is within `~1 SE` while `gen2` achieves much richer tactical diversity (`16.3% A2` flanking + `1.86% A7` evasion vs `0.7% A2` + `0.16% A7` in `gen1`), leaving further AoE hazard-exposure reduction as a target for Stage 5/6 training.

---

## 3C. Verified Stage 5 & Stage 6 (v2 Red-Team Hardened) Milestone Results

All metrics below are verified verbatim on disk (`L2_MOCK_LUA` — NOT `L3`/`L4`) with **17/17** strict black-box QA tests (`test_sim_lab.py`) and `L1_STATIC=PASS` / `L2_MOCK_LUA=PASS`:

| System / Milestone | Observed Unseen Result (`mean ± SE`, `0` runtime errors) |
| :--- | :--- |
| **Stage 5 Full Act I–III Release Campaign (`demo_stage5_full_campaign.json`, seed 10)** | **71** real Winter Coop modules: ALL 9 encounters, ALL 7 regular bosses, Evacuation + 16 Greevils + Old Year, Act II 3-Round PvP Duels (`5/6` lethal kills), Act III `MirrorCopies`, Economy/Shop/20 Components/Snowflakes/Rest NPCs -> `VICTORY` in `721.80s`, `194` kills, `12` gift drafts, `0` wipes, `goldSpent=119,075`, `snowflakesBought=71`, `oracleCards=36`, `mephistoAccepted=12`, `yaykinSettled=2`. |
| **Stage 6A-1 `AI Director` v2 PPO (`exported_director_policy.lua`, `6100..6115`, `n=16`)** | Hard `6.0s` dwell gate (`motif_switches = 4.875/ep`, `avg_dwell_s = 7.73s`, `fast_state_switches = 0.0`, `max_abs_diff = 5.48e-6`, `py==lua` `0.0` diff): `drama_score = +0.2888` vs `+0.1785 ± 0.0232` (**`Δ = +0.1103 ± 0.0247`, `+4.5 SE`**), **`61.6%`** from `r_respite_fairness` (danger respite `62.2%` vs `1.1%`, wasted healthy `0.0%` vs `9.0%`), `28.4%` from `r_motif_variety`, `unfair_wipe_rate` `0.0625` vs `0.125`. |
| **Stage 6A-2 `MirrorCopies` v2 IL (`exported_mirror_policy.lua`, `6200..6215`, `n=16`)** | **18/18 active heroes**, `80.0%` real hero-controller demos (`15,496` rows), `T=0.85` deterministic `act_sample` (`max_abs_diff = 1.43e-6`, `200/200`): `real_hero_bots` TVD `0.3132` vs `0.3957` (**`Δ = -0.0825 ± 0.0343`, `-2.40 SE`**; cosine `0.818` vs `0.821` flat); `synthetic_4style` TVD `0.2548` vs `0.5102` (**`Δ = -0.2554 ± 0.0197`, `-13.0 SE`**; cosine `0.879` vs `0.708`, `+6.8 SE`; `hold_attack = 0.0775`). |
| **Stage 6A-3 `GreevilAI` v2 CTDE MAPPO (`exported_greevil_policy.lua`, `6400..6415`, `n=16`)** | `22-D` canonical escape frame + `unit_parity`/`unit_slot_norm`, **`live_decide` `0.0` fallbacks** (`max_abs_diff = 7.02e-7`, `0` violations, exact `0.0` `step_sync` parity): **`mean_step_reward = 0.2455` vs `0.2207` (`Δ = +0.0248 ± 0.0070`, `+3.57 SE`, beats baseline on all 3 safe rooms)**, `HARASS_RESCUER = 18.64%`, `r_rescuer_disrupt +3.45 SE`, `r_intercept_cutoff +8.91 SE`, `latches 45.0 vs 42.94`; caveat: `pack_angular_spread 0.474 vs 0.577`. |
| **Stage 6B All 18/18 Beta Heroes & Gen-2 MAPPO (`exported_hero_policy_gen2.lua`, `6600..6609`, `n=200`)** | All **18/18** active beta heroes live across 5 presets + hostile AoE hazards (`0` errors across 200 unseen episodes on 10 scenarios `trolls..meepo, ogre_duo`): `mixed_2gen2_2scripted` beats scripted (**`Δrew = +0.01384 ± 0.00561`, `t = +2.47`**, `casts +7.60`, `t = +5.36`); 4-bot `gen2_heroes_lua` casts more (`+12.98, t = +7.65`) & kills more (`+1.22`) but is flat/slightly below scripted on reward (`Δrew = -0.00272 ± 0.0053, t = -0.51`, `win 18% vs 22%`, `haz +0.0153, t = +1.96`), motivating per-hero embeddings in Stage 8. |
| **Stage 7A 18-Hero Full Campaign Showcase & Viewer (`demo_stage7_18hero_campaign.json`, seed 14)** | `v4_control_burst` (`chen, earth_spirit, templar_assassin, faceless_void`) clears Act I–III with **`VICTORY`** in `613.4s`, `216` kills, `12` gift drafts, `0` wipes, `0` errors, `0` ghost `h_-1`. `viewer/index.html` & portable ZIP (`1.56 MiB`) now include 4 live/offline Stage 6A/6B Canvas dashboards. |
| **Stage 7B Gen-3 All-9-Encounter `HordeAI` (`exported_horde_policy_gen3.lua`, `6700..6708`, `n=144`)** | Trained across all 9 encounters + 18-hero AoEs (`max_abs_diff = 1.58e-6`, `SANDBOX_OK`, exact `0.0` `step_sync` parity on `trolls/stone/meepo`, `0` errors): **#1 in `0.8s` live-cadence `physics_perturbed`** (`0.4005` vs `gen2 0.3866` [`+0.0139 ± 0.0181`, `< 1 SE`] / `base 0.3492`, **`Δ vs base = +0.0513 ± 0.0173, +2.97 SE`**, beats baseline `8/9` & Gen-2 `6/9`, but lower perturbed kills `28.39` vs `31.72`); honest `0.2s` nominal trade-off: `0.3623` vs `gen2 0.4121` (`Δ = -0.0498 ± 0.0222`, `0/9` vs Gen-2, clump `0.2214` vs `0.1840`, `A8` hold-strike `71.8%/82.1%`). |
| **Stage 7C Learned Economy & Shop RL (`exported_economy_policy.lua`, `6800..6815`, `n=48`)** | Masked `18->48->48->7` Paired-Seed GRPO/RLOO across real `economy.lua`/`snowflakes.lua`/`npcs.lua` (`max_abs_diff = 2.11e-7`, `200/200`, `0` errors): **`campaign_return = +1.571`** vs `heuristic_driver = +1.050` (`+0.521, 11W/1T/4L`) & `no_spend = +0.494` (`+1.078, 12W/0T/4L`), `-1.0` fewer hero deaths, `3×` combined items, `4.3×` defect removals, all 7/7 actions active. *Honest caveats:* `heuristic` clears more stages (`3.0` vs `2.75`, boss `0.4375` vs `0.375`, `0` wipes vs `1`), auxiliary `combinedItem` (`+0.538`) + `lowHeartReserve` (`+0.025`) bonuses exceed the `+0.521` return delta over heuristic, and `end_to_end_parity.passed = false` (`15/16` exact `0.0`; `seed 6809` `stone.lua` `pairs()` jitter). |
| **Stage 7D / Stage H Source 2 Transfer Blueprint (`docs/SOURCE2_TRANSFER_BLUEPRINT.md`)** | Read-only owner-gated integration blueprint + LuaJIT CPU/GC benchmarks across all 10 pure-Lua policies: `5.65–24.40 µs/call` JIT-ON (`1.70%` of 33.33 ms tick combined) and `138.50–447.75 µs/call` with **`0.00 B/call` GC** under `--no-jit` (`< 5%` tick with 4–6 enemy/tick stagger). Zero main-game edits. |
| **Stage 8A Full-Stack All-6-AI Campaign & Reset Determinism (`demo_stage8_fullstack_all6_ai.json`)** | Fixed `wc_runtime:reset()` determinism leak on `meepo` (`FRESH==WARM==CROSS_ENC`, `diff=0`), logged Findings 3 & 4 (`chen.lua`, `evacuation.lua`), wired ALL 6 ML systems into `sim_runner.lua` & `lab_server.py`, and achieved Full Act I–III **`VICTORY`** (`seed 13`, `776.7s`, `314` kills, `0` errors, zero Python calls: Horde `10,917`, Heroes `15,189`, Director `153`, Mirror `136`, Greevil `13,067`, Economy `155`). |
| **Stage 8B Gen-3 55-D 18-Hero Identity Allied Heroes (`exported_hero_policy_gen3.lua`, `6900..6911`, `n=240`)** | Fixed `v3_magic_summon` seed-14 corner-lock (`54.7s` softlock -> `944.3s` Act I–III **`VICTORY`**!), added backwards-compatible `55-D` 18-hero unique one-hot identity (`max_abs_diff = 1.42e-6`, exact `0.0` `step_sync`, `0` errors across 240 unseen 12×5 episodes): `mixed_2gen3_2scripted` beats scripted (`Δrew = +0.0391, t = +5.58`), `gen3` gets highest kills (`27.48`) & `38.3%` win rate, while post-fix 44-D `gen2` achieves `41.7%` win rate (`+10.0%` vs scripted `31.7%`). *Honest caveats:* 4-bot `gen3` trails `gen2` on reward (`-0.0105 ± 0.0064, t = -1.64`) and regresses on `hazard_exposure` (`0.1677` vs `0.1137`, `+0.0540, t = +4.07`; `+0.0581, t = +3.81` vs scripted) due to `47.2%` `A7 PEEL_LOW_ALLY`. |
| **Stage 8C Interactive Lab All-6-AI Controls & Portable Bundle (`winter_coop_viewer_portable.zip`)** | Interactive Lab now controls all 6 AI systems (`Horde Gen-1/2/3`, `Heroes Gen-1/2/3`, `Director v2`, `Mirror v2`, `Greevil v2`, `Economy v1`); Arena View displays live `ai_stack` chips; portable ZIP (`2.04 MB`, `11.94 MB` JS) bundles 7 traces + 10 metrics dashboards offline. |
| **Stage 9A `PudgeJuniorAI` CMA-ES & `BossAI` Hybrid PPO (`pudge_junior_opt_report.json`, `boss_tactics_report.json`)** | `PudgeJuniorAI` sep-CMA-ES (`14` real Utility AI params, `max_abs_diff=0.0`, `0` errors): unseen **`Δfitness = +0.0329 ± 0.0105 (t = +3.15)`**, `11/16` wins, `5/5` scenarios positive (`son_kills +1.50, t=+3.29`; trade-off: lower mean HP `t=-5.45`, `0` deaths). `BossAI` Hybrid PPO (`0` telegraph/stat violations, `py==lua 0.0`, `0` errors): improves `ogre_duo` (`+0.0267`) & target entropy (`+0.121`), trails overall (`-0.0123, t=-1.17`) without per-boss encoding. |
| **Stage 9B 25-Seed All-5-Preset Continuity Sweep (`continuity_sweep_25ep.json`, `CONTINUITY_SWEEP_REPORT.md`)** | `25` full Act I–III campaigns (`5 presets × 5 seeds`, 18/18 heroes, all 6 ML systems, `0` runtime errors, `0` ghost `h_-1`): surfaced **CRITICAL Main-Game Finding #5** (`Chen wc_tame` taming Final Boss `mirror_copies` on `v4_control_burst` seed `7104`) and **Finding #6** (`AIDirector` override suppressing `EVAC`; fixed in `sim_runner.lua` -> `v2_core 7101` flipped `TIMEOUT` -> `VICTORY`). |

---

## 4. Key Documentation

- [docs/ARCHITECTURE_AND_FEASIBILITY.md](docs/ARCHITECTURE_AND_FEASIBILITY.md) — Codebase reusability audit, RL/MARL ecosystem analysis, hybrid architecture, Stage 4–6 roadmap.
- [docs/RL_CONTRACT.md](docs/RL_CONTRACT.md) — Stage 1–3 HordeAI RL contract (`OBS_DIM=28`, `ACT_DIM=9`).
- [docs/STAGE4_CONTRACT.md](docs/STAGE4_CONTRACT.md) — Stage 4 frozen contract (7 heroes, 3×3 Gift Draft, Hero MARL `44->10` with legality mask, multi-seed `step_sync` parity).
- [docs/STAGE5_CONTRACT.md](docs/STAGE5_CONTRACT.md) — Stage 5 contract (Full Release-Rules Economy/Shop/Snowflakes/NPCs + All 9 Encounters, 7 Bosses, Evacuation, Duels, Mirror Copies).
- [docs/CONFORMANCE_AND_GAPS.md](docs/CONFORMANCE_AND_GAPS.md) — 6-status Conformance Registry, Release Rules vs Test Mode audit, and live RL Reward-Hacking case studies.
- [docs/CONFIRMED_GAME_FINDINGS.md](docs/CONFIRMED_GAME_FINDINGS.md) — Real main-game bugs surfaced by Simulation Lab (reported honestly with `L2_MOCK_LUA` confidence; zero edits to `winter/`).
- [HANDOFF.md](HANDOFF.md) — Simulation Lab context handoff journal & Stage 5 continuation plan.
