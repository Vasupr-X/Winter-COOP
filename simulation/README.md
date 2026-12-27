# Winter Coop Simulation Lab

Autonomous headless simulation, multi-agent reinforcement learning (MARL), and interactive 2D observation environment for **Winter Coop** (Dota 2 Source 2 PvE custom game).

- **Branch:** `experiment/wc-simulation`
- **Pinned Base Commit (Package 8c):** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (HEAD of `dev/r7-pkg8-l3fixes`, containing frozen reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Strict Isolation:** Zero modifications to `files-mentioned-by-the-user-dota/`, main branches, `tools/`, `handoff/`, or global agent settings. Reuses **38 real Winter Coop Lua modules** directly via LuaJIT.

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

### C. Interactive 2D Observation Viewer (Works Locally Without Python/LuaJIT!)
- **Option 1 (Direct Local File — Zero Setup on Author's Laptop):**
  Open `simulation/viewer/index.html` directly in any modern browser and drag-and-drop any saved JSON artifact (`simulation/artifacts/demo_run_trace.json`, `demo_baseline_trace.json`, `training_metrics.json`, `evaluation_report.json`).
- **Option 2 (Local HTTP for One-Click Preset Switching):**
  ```powershell
  simulation\.venv\Scripts\python.exe -m http.server 8765 --directory simulation
  # Open http://localhost:8765/viewer/index.html
  ```
  Use the top bar to switch between **Demo: Trained Lua** and **Demo: Baseline HordeAI**, or click the **Training & Eval** tab to inspect learning curves, action distributions (`A0..A8`), Sim-to-Real retention, and parallel throughput scaling.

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

## 4. Key Documentation

- [docs/ARCHITECTURE_AND_FEASIBILITY.md](docs/ARCHITECTURE_AND_FEASIBILITY.md) — Codebase reusability audit, RL/MARL ecosystem analysis, hybrid architecture, Stage 4–6 roadmap (Trainable Allied Heroes, 3×3 Gift Draft, Release-Rules Playthrough).
- [docs/RL_CONTRACT.md](docs/RL_CONTRACT.md) — Frozen 28-dim localPerception obs, 9-action hybrid tactical space, 5-component design-aligned reward, IPC & Lua export contracts.
- [docs/CONFORMANCE_AND_GAPS.md](docs/CONFORMANCE_AND_GAPS.md) — 6-status Conformance Registry (`Реестр соответствия`), Release Rules vs Test Mode audit, hero roster justification, unresolved game-design questions, and real Reward-Hacking case study.
- [HANDOFF.md](HANDOFF.md) — Simulation Lab context handoff journal (model versions, exact continuation plan for Stage 4 & Stage 5).
