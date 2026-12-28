# Winter Coop Simulation Lab — Master Lab Context Handoff (§14)

> **Scope & Isolation:** Isolated experimental branch `experiment/wc-simulation` in worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`. Separate from the main team's root `HANDOFF.md`. Zero credentials, tokens, or secrets stored anywhere in this document.
> **Regulation:** [`simulation/docs/LAB_HANDOFF_REGULATION.md`](docs/LAB_HANDOFF_REGULATION.md)

---

## 1. Repository State, Synced Base & Control-Group Freeze

| Field | Value |
| :--- | :--- |
| **Worktree** | `E:\Projects\tempdoner\.worktrees\wc-simulation` |
| **Active Branch** | `experiment/wc-simulation` |
| **Synced Package 9 Main-Game Base** | `origin/dev/r7-pkg9-dec28` @ `d58e54fd551673092050b484c015ebe914bcceda` (reviewed game commit `40f4d4be6e7242888fafab662f392169ef041efc`) |
| **Frozen Package 8c Control-Group Tag** | `sim-lab/pkg8c-baseline-stage9` → `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8` (SHA-256 manifest of `58` files in [`artifacts/baseline_pkg8c_manifest.json`](artifacts/baseline_pkg8c_manifest.json); zero frozen models overwritten!) |
| **Untouched Root & Main Branches** | `E:\Projects\tempdoner` root checkout, `main`, `dev/r7-trunk`, `dev/r7-pkg8-l3fixes`, `dev/r7-pkg9-dec28`, `feat/autonomous-dota-testing` |
| **Shared Fixes Staged for Main Team** | 3 game files + 3 updated L2 tests in [`patches/pkg9_boss_cc_and_chen_tame_fix.patch`](patches/pkg9_boss_cc_and_chen_tame_fix.patch) (reverse-check verified) |
| **Current Runtimes** | LuaJIT 2.1 (`C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe`), Python `.venv` (`simulation\.venv\Scripts\python.exe`), PowerShell 5.1 |

### 4-Tier Verification Status (Never Conflate Levels)
- **`L1_STATIC`:** **PASS** via `tools/run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation` (`0 FAIL, 1 pre-existing WARN, 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`).
- **`L2_MOCK_LUA`:** **PASS** (`98 PASS, 1 pre-existing WARN, 0 FAIL` in `tools/run_validators.ps1` after updating the 3 legacy main-team tests included in `pkg9_boss_cc_and_chen_tame_fix.patch`) + **20/20** `test_sim_lab.py` QA tests + `check_boss_cc_and_chen_tame.lua` (`7/7 PASS`) + `audit_18_heroes_actions.lua` (`18/18 PASS`) + `bench_policies_pkg9.lua` (16/16 pure-Lua with self-checked purity regex & GC-paused delta, `0.00 B/call`).
- **`L3_ENGINE_TECH`:** **NOT_RUN** (no Dota 2 / Steam launch; awaiting owner-approved `WcDotaBridge` queue — see [`docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`](docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md)).
- **`L4_AUTHOR_PLAYTEST`:** **NOT_RUN** (owner-only in-game acceptance).

---

## 2. Phase 2 Progress Summary (Waves 1, 2 & 3)

- **Baseline Freeze (Stage 9 Control Group):** Tagged `sim-lab/pkg8c-baseline-stage9` (`c349f5f`), wrote [`docs/BASELINE_FREEZE_PKG8C.md`](docs/BASELINE_FREEZE_PKG8C.md) and [`artifacts/baseline_pkg8c_manifest.json`](artifacts/baseline_pkg8c_manifest.json) (`58` frozen files).
- **Wave 1 — Package 9 Sync, Boss CC/Slow Immunity (§§3–3.1), Mirror Copy CC (§4), Chen Fail-Closed Allowlist (§5.1), Density & 18-Hero Audit:**
  - Enforced full CC + slow immunity on all 7 raid bosses (8 unit defs) with exactly 2 source-verified exceptions (`modifier_wc_ogre_duo_stun`, `modifier_wc_razor_overload_stun`); Mirror Copies keep hero CC (`INCLUDE_MIRROR_COPIES=false`); Chen `wc_tame` uses 67/67 fail-closed `UNIT_TAME_CATEGORY` allowlist (`small`/`medium` only).
  - Synced `winter/encounters/density_cfg.lua` (`Act I 80 / Act II 100 / Act III 120`, `overlappingWaves=true`, `maxPendingSpawns=96`), fixed `DOTA_ABILITY_BEHAVIOR_*` bit overlap in `s2_adapter.lua`, added 15 active/consumable items, Puck `wc_orb → wc_jaunt` tactical control + `[SIM_SHIM_FOR_WINTER_BUG]`, Brewmaster cyclic R, Earth Spirit `stone_caller`, Drow G3 live aim, Chen/Lycan summon micro (`audit_18_heroes_actions.lua`: `18/18` heroes, `9/9` encounters, `8/8` bosses, `0` errors).
  - Built [`python/compare_sim_vs_bridge.py`](python/compare_sim_vs_bridge.py) (`--self-test` PASS), [`docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`](docs/WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md), and [`docs/MECHANICS_FIDELITY_MATRIX.md`](docs/MECHANICS_FIDELITY_MATRIX.md).
- **Wave 2 — Zero-Shot Benchmark, Continuous Act I Demos, §10 Inspector Viewer & Portable Bundle:**
  - Ran **728 paired zero-shot episodes** of frozen Package 8c models on Package 9 ([`artifacts/pkg9_zeroshot_benchmark.json`](artifacts/pkg9_zeroshot_benchmark.json), [`docs/PKG9_ZEROSHOT_BENCHMARK.md`](docs/PKG9_ZEROSHOT_BENCHMARK.md)): `0` runtime errors, `0` boss CC leaks (`11,245` blocked), `0` illegal Chen tames (`250` blocked), `0` Mirror Copy CC blocks (`552` received).
  - Recorded **3 continuous Act I demos** (`Draft 1 -> wolf -> evac -> rest -> ghost -> evac -> rest -> trolls -> evac -> rest -> ogre_duo`, `0` errors, `0` `"h_-1"`, `peak_live >= 67`):
    - `demo_act1_v1_classic_puck.json` (`LEGITIMATE_WIPE`, `303.2s`, `peak=67`, `puck_orb=17`, `puck_jaunt=12`, `435` frames)
    - `demo_act1_v2_core_pkg9.json` (`VICTORY`, `443.1s`, `peak=74`, `555` frames)
    - `demo_act1_v4_control_pkg9.json` *(custom roster `[chen, batrider, earth_spirit, lich]`, distinct from `v4_control_burst`)* (`VICTORY`, `436.8s`, `peak=70`, `chen_tamed_ok=5, bad=0`, `399` frames)
  - Upgraded [`viewer/index.html`](viewer/index.html) (§10 Density HUD, category shapes, projectile/orb rendering, Stage Ribbon, Unit/Director/Economy tabs) and rebuilt [`dist/winter_coop_viewer_portable.zip`](dist/winter_coop_viewer_portable.zip) (`2.42 MiB` / `2,540,813 B`, `portable_data.js = 10.82 MiB`, `0` `http(s)://`, all 3 Act I demos at **`stride: 1`**).
- **Wave 3 — Targeted Package 9 Retraining (4 New `*_pkg9_v1.lua` Models), 16-Policy CPU Benchmark & Integration Proposals:**
  - Trained & exported 4 new versioned models without touching frozen Pkg8c controls: `exported_boss_tactics_pkg9_v1.lua` (28-D Group-DRO), `exported_horde_policy_pkg9_v1.lua` (32-D anti-collapse MAPPO), `exported_director_policy_pkg9_v1.lua` (24-D dwell-gated PPO), `exported_hero_policy_pkg9_v1.lua` (55-D 18-hero identity MAPPO).
  - Benchmarked **all 16/16 pure-Lua exports** in both JIT-ON and interpreter (`jit.off(); jit.flush()`) modes across `N = 80 / 100 / 120` concurrent enemies ([`lua/bench_policies_pkg9.lua`](lua/bench_policies_pkg9.lua) → [`artifacts/policy_inference_benchmark_pkg9.json`](artifacts/policy_inference_benchmark_pkg9.json)): `16/16 pure_lua_verified = true`, `0.00 B/call` GC.
  - Authored [`docs/MODEL_INTEGRATION_PROPOSALS.md`](docs/MODEL_INTEGRATION_PROPOSALS.md) (Owner Mandate §12), registered `horde_pkg9_v1`, `hero_pkg9_v1`, `director_pkg9_v1` in [`python/lab_server.py`](python/lab_server.py) (plus `boss_policies` as **catalog-discovery-only**, not yet wired into `/api/run_experiment` or `sim_runner.lua`, and `demo_act1_*.json` in Saved Traces), and added Phase 2 QA Tests #19 & #20 in [`python/tests/test_sim_lab.py`](python/tests/test_sim_lab.py).
  - **Independent Red-Team Audit (`wc-reviewer`, [`handoffs/reviewer.md`](handoffs/reviewer.md)):** Caught 5 `MAJOR` findings — all remediated before final push (`modifier_wc_gas` moved to `BLOCKED_MODIFIERS`, `bench_policies_pkg9.lua` purity regex fixed & self-checked, `boss_policies` accurately scoped as catalog-only + `demo_act1_*.json` discovered, and `BossAI pkg9_v1` & `HordeAI pkg9_v1` downgraded to shadow-pilot verdicts with full disclosure of `recentHitEvents` metric conflation, `curAct` shaping, and per-encounter collapses).

---

## 3. Complete 16-Model Registry (Frozen Pkg8c Controls + Phase 2 Pkg9 v1)

All 16 files live in `simulation/lua/`, pass strict purity (zero `ffi`/`io`/`os`/`debug`/`require`/`load*`), and allocate `0.00 B/call` GC. Timings below are 3-trial medians from [`artifacts/policy_inference_benchmark_pkg9.json`](artifacts/policy_inference_benchmark_pkg9.json).

| # | Policy File | Gen | Arch | `jit` / `joff` µs/call | Key Evidence / Status | Integration Verdict |
| :---: | :--- | :---: | :--- | :---: | :--- | :--- |
| 1 | `exported_horde_policy.lua` | Pkg8c | `28->64->64->9` | `11.53` / `220.00` | Control (Gen-1 DR; `A0` collapse in pkg9) | Control Only |
| 2 | `exported_horde_policy_gen2.lua` | Pkg8c | `28->64->64->9` | `11.67` / `105.50` | Control (Gen-2 co-evolved; `obs[20]` saturation in pkg9) | Control Only |
| 3 | `exported_horde_policy_gen3.lua` | Pkg8c | `28->64->64->9` | `11.53` / `243.00` | Control (Gen-3 all-9; `A8` collapse, `JSD=0.0466`) | Control Only |
| 4 | `exported_hero_policy.lua` | Pkg8c | `44->64->64->10` + `pickGift` | `11.73` / `201.50` | Control (Gen-1, 7 heroes) | Control Only |
| 5 | `exported_hero_policy_gen2.lua` | Pkg8c | `44->64->64->10` + `pickGift` | `12.73` / `230.00` | Control (Gen-2, 18 heroes; post-fix `41.7%` win) | Control Only |
| 6 | `exported_hero_policy_gen3.lua` | Pkg8c | `55->96->96->10` + `pickGift` | `20.33` / `523.50` | Control (Gen-3, 55-D; `35.4%` wipe in pkg9) | Control Only |
| 7 | `exported_director_policy.lua` | Pkg8c | `24->64->64->6` (masked) | `9.07` / `240.50` | Control (v2 dwell-gated; `drama +0.1979` on pkg9) | Control Only |
| 8 | `exported_boss_tactics_policy.lua` | Pkg8c | `16->48->48->5` | `5.27` / `76.50` | Control (v1 16-D; degraded on Razor/Enigma `v2_core`) | Control Only |
| 9 | `exported_mirror_policy.lua` | Pkg8c | `32->64->64->8` (`act_sample`) | `10.53` / `284.00` | Pkg9 ZS: TVD `0.721→0.465`, `6/6` wins, `0` CC blk, `0` Chen | **`READY_FOR_L3_PILOT`** |
| 10 | `exported_greevil_policy.lua` | Pkg8c | `22->48->48->5` | `5.73` / `125.50` | Pkg9 ZS: `-0.0086` n.s., `FLANK_LEFT=0%` collapse | **`NEEDS_TUNING`** |
| 11 | `exported_economy_policy.lua` | Pkg8c | `18->48->48->7` (masked) | `5.60` / `166.00` | `+1.571` vs heur `+1.050`; shaping caveats, rest-only | **`READY_FOR_SHADOW_PILOT`** |
| 12 | `exported_pudge_junior_weights.lua` | Pkg8c | `14` table weights | `0.00` / `0.00` | `Δfitness=+0.0329 (t=+3.15)`, `0` runtime overhead | **`READY_FOR_L3_PILOT`** |
| 13 | **`exported_horde_policy_pkg9_v1.lua`** | **Pkg9** | `32->64->64->9` | `10.00` / `214.00` | `10/10` gates, `H=0.819`, `JSD=0.3971`; **caveat:** `curAct` shaping, `ghost=96.9% KITE`, `dmg -24.6%` | **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`** |
| 14 | **`exported_boss_tactics_pkg9_v1.lua`** | **Pkg9** | `28->64->64->5` | `10.27` / `177.00` | `6/6` cells CI>0 vs base (`+0.0436`), `0` viol; **caveat:** `recentHitEvents` conflation, `feasible=false`, `DEFER+gate` ablation pending | **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`** |
| 15 | **`exported_director_policy_pkg9_v1.lua`** | **Pkg9** | `24->64->64->6` (masked) | `9.33` / `163.50` | `+0.1715 (t=+6.67)` vs base, wipe `83→46%`, `0` cap viol (`CREST=0%`, `min dwell=5.12s`) | **`READY_FOR_L3_PILOT`** |
| 16 | **`exported_hero_policy_pkg9_v1.lua`** | **Pkg9** | `55->96->96->10` + `pickGift` | `24.73` / `479.00` | `dmg +8,299 (t=+3.75)`, **BUT wipe `33.3%` vs `22.9%`**, `haz 0.145` | **`NEEDS_TUNING`** |

**30 Hz Frame Budget (`N = 120` enemies, `joff` worst-case):** Unstaggered 5 Hz pkg9+heroes = `4.608 ms/tick` (`13.8%`, spike `27.94 ms / 84%`!). Pilot-ready stack without heroes staggered to `2.0 Hz` = `1.721 ms/tick` (`5.2%`), or live `1.25 Hz` = `1.079 ms/tick` (`3.2%`). See [`docs/MODEL_INTEGRATION_PROPOSALS.md`](docs/MODEL_INTEGRATION_PROPOSALS.md).

---

## 4. Confirmed Main-Game Defects Handed Off (Do Not Fork Silently)

Full patch & 67-unit table: [`docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`](docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md) + historical log [`docs/CONFIRMED_GAME_FINDINGS.md`](docs/CONFIRMED_GAME_FINDINGS.md).

1. **§§3–5.1 Boss CC/Slow Immunity & Chen Fail-Closed Allowlist (`patches/pkg9_boss_cc_and_chen_tame_fix.patch`):** Moves 12+10 slow modifiers **plus `modifier_wc_gas` (verified pure MS slow in `winter/combat.lua:124-129`)** to `BLOCKED_MODIFIERS`, adds `"slow"`/`"leash"` tokens, locks `ogre_duo_stun`/`razor_overload_stun` to exact `(parent, caster)`, preserves `INCLUDE_MIRROR_COPIES=false`, enforces 67/67 `UNIT_TAME_CATEGORY` allowlist in `boss_immunity.lua`, `pack_common.lua`, `chen.lua` (fixes Finding #5 Final Boss `mirror_1` tame softlock).
2. **`winter/mages.lua:204-242,536` (Puck `wc_jaunt:SetActivated`):** `wc_orb` does not call `SetActivated(true)` on `wc_jaunt` upon cast or deactivate on expiry (currently mitigated by clearly marked `[SIM_SHIM_FOR_WINTER_BUG]` in `s2_adapter.lua`).
3. **`winter/encounters/meepo.lua:221` (Density Cap Bypass):** Spawns `meepo_from_hole` with `{category="ordinary"}` directly via `EM:spawnUnit`, bypassing `liveCap = 120` (observed peaks up to `176`).
4. **Earlier Confirmed Findings (#1–#4, #6):** `forest`/`stone`/`bears` edge cases, `winter/chen.lua:290-306` `pairs(m.flock)` determinism, `winter/evacuation.lua` `Evac.setHooks` `nil` skip, `winter/ai/director.lua:336-350` `overrides.pacingState` checked before `evacuationOpen`, plus `winter/combat.lua:124-129` `modifier_wc_gas` implementing only `MOVESPEED_BONUS_PERCENTAGE`.
5. **Known Sim-Side Defect (for Wave 4):** `simulation/lua/hero_policy_bridge.lua:2940-2945` `A5 KITE_SAFE_SPACE` lacks center-pull/wall-avoidance; Chen `wc_tame` spam when `EndCooldown()` refunds illegal casts.

---

## 5. Individual Agent Handoff Index (`simulation/handoffs/`)

| Resume File | Track / Role | Coverage |
| :--- | :--- | :--- |
| [`handoffs/coordinator.md`](handoffs/coordinator.md) | Coordinator | Branches, tags, wave status, blockers, resume point |
| [`handoffs/env_sync.md`](handoffs/env_sync.md) | Track P2-A (`env_sync`) | §§3–5.1 Boss CC/slow immunity, Chen 67-unit allowlist, patch & main-team handoff |
| [`handoffs/hero_audit.md`](handoffs/hero_audit.md) | Track P2-B (`hero_audit`) | Package 9 `density_cfg.lua`, `s2_adapter` enum/item fixes, Puck Jaunt, 18/18 hero audit |
| [`handoffs/ml_training.md`](handoffs/ml_training.md) | Track P2-D (`ml_training`) | 728-episode zero-shot control-group benchmark of frozen Pkg8c models on Package 9 |
| [`handoffs/viewer_lab.md`](handoffs/viewer_lab.md) | Track P2-E (`viewer_lab`) | `--act1-campaign`, 3 continuous Act I demos, §10 inspector UI, portable ZIP (`stride: 1`) |
| [`handoffs/boss_ml.md`](handoffs/boss_ml.md) | Track P2-F1 (`boss_ml`) | 28-D `obsV2` Group-DRO `BossAI` Pkg9 v1 (`144` unseen eps, `6/6` cells CI > 0) |
| [`handoffs/horde_ml.md`](handoffs/horde_ml.md) | Track P2-F2 (`horde_ml`) | 32-D `obsV2` anti-collapse `HordeAI` Pkg9 v1 (`10/10` gates, `JSD=0.3971`) |
| [`handoffs/heroes_director_ml.md`](handoffs/heroes_director_ml.md) | Track P2-F3 (`heroes_director_ml`) | `AI Director` Pkg9 v1 (`24` eps) & `Allied Heroes` Pkg9 v1 (`240` eps, root-cause diagnosis) |
| [`handoffs/reviewer.md`](handoffs/reviewer.md) | Independent Reviewer (`wc-reviewer`) | Phase 2 Red-Team Audit (5 `MAJOR` + 7 `MINOR` findings) & Coordinator remediation log |

---

## 6. Open Owner Decisions

1. **11 Mixed/Borderline Debuffs on 7 Raid Bosses (`MAIN_TEAM_HANDOFF_PKG9_FIXES.md` §4A):** Confirm block vs split for `frost_arrows_slow`, `rot_slow`, `skadi_slow`, `shivas_guard_blast`, `chen_penitence`, `sticky_napalm`, `wc_dilate`, `curse_of_the_silent`, `arcane_curse`, `last_word`, and pure-MS-slow `modifier_wc_gas`.
2. **4 Borderline `medium` Units for Chen `wc_tame` (`MAIN_TEAM_HANDOFF_PKG9_FIXES.md` §4B):** `wildwing_ripper` (Tornado), `troll_healer` (Voodoo Restoration), `troll_net` (AoE root), `golem_granite` (splits into 2).
3. **`pack_common.X.ordinary(u)` Strictness (§4C):** Approve switching to strict `X.canTame(u)` after updating legacy mocks in `check_pack.lua` / `check_pkg61_boss_cc_immunity.lua`.
4. **L3 Pilot Approval & `WcDotaBridge` Queue:** Confirm pilot order (`BossAI` / `Director` / `HordeAI` staggered / `MirrorCopies` / `PudgeJunior` / `Economy` shadow) once main team merges `pkg9_boss_cc_and_chen_tame_fix.patch`, `mages.lua`, and `meepo.lua:221`.
5. **HordeAI Feel Check (`hero_deaths 3.37 → 2.11`):** Confirm in L4 whether active flanking/evasion improves combat readability and difficulty.

---

## 7. Exact Reproduction Commands

All commands from `E:\Projects\tempdoner\.worktrees\wc-simulation` (PowerShell 5.1):
```powershell
$lj = "C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe"
$py = "simulation\.venv\Scripts\python.exe"

# 1. Full 20-test black-box QA suite (includes Phase 2 Tests #19 & #20)
& $py simulation\python\tests\test_sim_lab.py -v

# 2. Re-run 16-policy JIT-ON & interpreter (-joff equivalent) benchmark
& $lj simulation\lua\bench_policies_pkg9.lua --out "$env:TEMP\_b_jit.json"
& $lj simulation\lua\bench_policies_pkg9.lua --no-jit --out "$env:TEMP\_b_joff.json"
& $lj simulation\lua\bench_policies_pkg9.lua --merge "$env:TEMP\_b_jit.json" "$env:TEMP\_b_joff.json" --out simulation\artifacts\policy_inference_benchmark_pkg9.json

# 3. Unified repo validator (L1_STATIC + L2_MOCK_LUA)
powershell -ExecutionPolicy Bypass -File tools\run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation

# 4. Interactive Lab server (exposes all 16 policies incl. 4 *_pkg9_v1.lua)
& $py simulation\python\lab_server.py --host 127.0.0.1 --port 8765
```
