# Winter Coop Simulation Lab

Autonomous headless simulation, multi-agent reinforcement learning (MARL), and interactive 2D observation environment for **Winter Coop** (Dota 2 Source 2 PvE custom game).

- **Branch:** `experiment/wc-simulation` (worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`)
- **Synced Package 9 Base:** `origin/dev/r7-pkg9-dec28` (`d58e54f`, reviewed game code `40f4d4b`) + staged §§3–5.1 fix patch ([`patches/pkg9_boss_cc_and_chen_tame_fix.patch`](patches/pkg9_boss_cc_and_chen_tame_fix.patch))
- **Frozen Package 8c Control Group:** Tag `sim-lab/pkg8c-baseline-stage9` (`c349f5f`, 58-file SHA-256 manifest in [`artifacts/baseline_pkg8c_manifest.json`](artifacts/baseline_pkg8c_manifest.json))
- **Verification Separation:** `L1_STATIC` / `L2_MOCK_LUA` automated here; **`L3_ENGINE_TECH`** (`WcDotaBridge`) and **`L4_AUTHOR_PLAYTEST`** (owner-only) remain **`NOT_RUN`** for learned policies.

---

## 1. Prerequisites & Environment

1. **LuaJIT 2.1 (`luajit-cli.exe`):** Expected at `C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe` (override with `LUAJIT_EXE`).
2. **Project-Local Python `.venv`:** `simulation\.venv\Scripts\python.exe` (PyTorch CPU, NumPy, Gymnasium, PettingZoo — no GPU, Steam, or Dota 2 required).
3. **PowerShell 5.1:** Use `;` and check `$LASTEXITCODE` (never `&&`/`||`).

---

## 2. Phase 2 (Package 9) Quickstart Commands

All commands assume working directory `E:\Projects\tempdoner\.worktrees\wc-simulation`:

```powershell
$lj = "C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe"
$py = "simulation\.venv\Scripts\python.exe"

# Run full 20-test black-box QA suite (includes Phase 2 Tests #19 & #20)
& $py simulation\python\tests\test_sim_lab.py -v

# Run §§3-5.1 Boss CC/slow immunity + Chen allowlist regression & 18-hero action audit
& $lj simulation\lua\check_boss_cc_and_chen_tame.lua
& $lj simulation\lua\audit_18_heroes_actions.lua

# Run 16-policy JIT-ON & interpreter (-joff equivalent via jit.off()) CPU benchmark (N=80/100/120)
& $lj simulation\lua\bench_policies_pkg9.lua --out "$env:TEMP\_b_jit.json"
& $lj simulation\lua\bench_policies_pkg9.lua --no-jit --out "$env:TEMP\_b_joff.json"
& $lj simulation\lua\bench_policies_pkg9.lua --merge "$env:TEMP\_b_jit.json" "$env:TEMP\_b_joff.json" --out simulation\artifacts\policy_inference_benchmark_pkg9.json

# Run WcDotaBridge comparator self-test (no Dota 2 launch)
& $py simulation\python\compare_sim_vs_bridge.py --self-test

# Launch Interactive Lab server (exposes all 16 pure-Lua models incl. 4 *_pkg9_v1.lua)
& $py simulation\python\lab_server.py --host 127.0.0.1 --port 8765
# Open http://127.0.0.1:8765/viewer/index.html

# Rebuild portable offline author viewer ZIP (zero Python/LuaJIT/CORS)
& $py simulation\python\build_portable_viewer.py --out simulation\dist\winter_coop_viewer_portable.zip

# Run unified repo validator (L1_STATIC + L2_MOCK_LUA)
powershell -ExecutionPolicy Bypass -File tools\run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation
```

---

## 3. Continuous Act I Demos & Offline Viewer (`stride: 1`)

Unzip [`dist/winter_coop_viewer_portable.zip`](dist/winter_coop_viewer_portable.zip) (`2.42 MiB`, `portable_data.js = 10.82 MiB`, zero `http(s)://`) and double-click `index.html`. Includes the §10 Inspector (Density HUD, enemy category shapes, projectile/orb trails, Stage Ribbon, `Unit / Director / Economy` tabs) and all 3 unsubsampled (`stride: 1`) continuous Act I demos (`Draft 1 -> wolf -> evac -> rest -> ghost -> evac -> rest -> trolls -> evac -> rest -> ogre_duo`):

| Demo Trace | Team / Policies | Outcome | `dur` | `peak_live` | Highlights (`0` errors, `0` `"h_-1"`) |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `demo_act1_v1_classic_puck.json` | `v1_classic` (trained Lua) | `LEGITIMATE_WIPE` | `303.2s` | `67` | `puck_orb=17`, `puck_jaunt=12`, `435` frames |
| `demo_act1_v2_core_pkg9.json` | `v2_core` (trained Lua) | `VICTORY` | `443.1s` | `74` | `kills=230`, `555` frames |
| `demo_act1_v4_control_pkg9.json` | `chen, batrider, es, lich` (scripted vs trained Horde) | `VICTORY` | `436.8s` | `70` | `chen_tamed_ok=5`, `chen_tamed_bad=0`, `399` frames |

Plus 7 preserved Stage 1–8 traces (incl. `demo_stage5_full_campaign.json`, `demo_stage7_18hero_campaign.json`, and `demo_stage8_fullstack_all6_ai.json`).

---

## 4. 16-Model Pure-Lua Registry (12 Frozen Pkg8c Controls + 4 Pkg9 v1)

All 16 exports pass purity verification and allocate `0.00 B/call` GC (full 3-trial median timings in [`artifacts/policy_inference_benchmark_pkg9.json`](artifacts/policy_inference_benchmark_pkg9.json), proposals & guardrails in [`docs/MODEL_INTEGRATION_PROPOSALS.md`](docs/MODEL_INTEGRATION_PROPOSALS.md)):

| AI System | Active Candidate / Pkg9 v1 | Frozen Pkg8c Controls | Verdict |
| :--- | :--- | :--- | :--- |
| **BossAI** | `exported_boss_tactics_pkg9_v1.lua` (28-D, `6/6` cells CI>0) | `exported_boss_tactics_policy.lua` (16-D) | **`READY_FOR_L3_PILOT`** |
| **AI Director** | `exported_director_policy_pkg9_v1.lua` (24-D, `+0.1715, t=+6.67`) | `exported_director_policy.lua` (24-D v2) | **`READY_FOR_L3_PILOT`** |
| **HordeAI** | `exported_horde_policy_pkg9_v1.lua` (32-D, `10/10` gates, `JSD=0.397`) | `exported_horde_policy{,_gen2,_gen3}.lua` | **`READY_FOR_L3_PILOT_WITH_CAVEATS`** |
| **MirrorCopies** | `exported_mirror_policy.lua` (32-D v2, TVD `0.721→0.465`, `0` CC blk) | *(same frozen Pkg8c v2)* | **`READY_FOR_L3_PILOT`** |
| **PudgeJuniorAI** | `exported_pudge_junior_weights.lua` (`14` weights, `0.0 us`) | *(same frozen Pkg8c)* | **`READY_FOR_L3_PILOT`** |
| **Economy RL** | `exported_economy_policy.lua` (18-D, rest-only) | *(same frozen Pkg8c)* | **`READY_FOR_SHADOW_PILOT`** |
| **Allied Heroes** | `exported_hero_policy_pkg9_v1.lua` (55-D; wipe `33.3% vs 22.9%`) | `exported_hero_policy{,_gen2,_gen3}.lua` | **`NEEDS_TUNING`** |
| **GreevilAI** | `exported_greevil_policy.lua` (22-D v2; `-0.0086`, `FLANK_L=0%`) | *(same frozen Pkg8c v2)* | **`NEEDS_TUNING`** |

---

## 5. Key Documentation Index

- [`HANDOFF.md`](HANDOFF.md) — Master §14 Lab Context Document (start here after restart/compaction)
- [`docs/MODEL_INTEGRATION_PROPOSALS.md`](docs/MODEL_INTEGRATION_PROPOSALS.md) — Owner Mandate §12 per-model proposals, 80–120 enemy budgets & `WinterAIConfig` guardrails
- [`docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`](docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md) — §§3–5.1 patch, 67-unit Chen table & owner questions
- [`docs/PKG9_ZEROSHOT_BENCHMARK.md`](docs/PKG9_ZEROSHOT_BENCHMARK.md) — 728-episode frozen Pkg8c control-group benchmark on Package 9
- [`docs/HERO_ACTION_SPACE_AUDIT.md`](docs/HERO_ACTION_SPACE_AUDIT.md) — 18/18 hero action space audit & Puck `wc_orb → wc_jaunt` report
- [`docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`](docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md) & [`docs/MECHANICS_FIDELITY_MATRIX.md`](docs/MECHANICS_FIDELITY_MATRIX.md) — Future L3 `WcDotaBridge` comparison protocol
- [`docs/CONFIRMED_GAME_FINDINGS.md`](docs/CONFIRMED_GAME_FINDINGS.md) & [`docs/SOURCE2_TRANSFER_BLUEPRINT.md`](docs/SOURCE2_TRANSFER_BLUEPRINT.md) — Historical main-game findings & transfer blueprint
- [`docs/LAB_HANDOFF_REGULATION.md`](docs/LAB_HANDOFF_REGULATION.md) & [`handoffs/`](handoffs/) — §14 regulation and all 8 individual agent resumes
