# Package 9 Zero-Shot Control-Group Benchmark (`PKG9_ZEROSHOT_BENCHMARK.md`)

- **Track:** P2-D (Owner Mandate §8 Priority 6 — Evaluate Frozen Package 8c Control Group on Package 9 **Before** Any Retraining)
- **Branch / Evaluated Commit SHA:** `experiment/wc-simulation` @ `100700cc98f3bd664758d5d030633f3b92b591fc`
- **Frozen Control Group Tag:** `sim-lab/pkg8c-baseline-stage9` (`c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`, **58 SHA-256 frozen files — zero models overwritten or retrained**)
- **Artifacts:**
  - Batch Lua Evaluator: [`simulation/lua/eval_pkg9_zeroshot.lua`](../lua/eval_pkg9_zeroshot.lua)
  - Orchestrator & Stats: [`simulation/python/benchmark_pkg8c_on_pkg9.py`](../python/benchmark_pkg8c_on_pkg9.py)
  - Strict Finite JSON Report: [`simulation/artifacts/pkg9_zeroshot_benchmark.json`](../artifacts/pkg9_zeroshot_benchmark.json)
- **Execution Profile:** `728` paired deterministic episodes | `10` persistent LuaJIT workers | `547.94s` wall time (`9m 08s`) | **`0` runtime errors**
- **Verification Tiers:** `L1_STATIC = NOT_RETESTED_HERE`, `L2_MOCK_LUA = PASS (728/728, 0 runtime errors)`, `L3_ENGINE_TECH = NOT_RUN`, `L4_AUTHOR_PLAYTEST = NOT_RUN`. Passing L2 NEVER implies L3 or L4 acceptance.

---

## 1. Executive Summary & Go/No-Go Matrix

| System | Frozen Pkg8c Models | Zero-Shot Verdict on Pkg9 | Headline Paired Finding (95% CI) | Action for Wave 3 |
| :--- | :--- | :---: | :--- | :--- |
| **HordeAI** | Gen-1, Gen-2, Gen-3 | **DEGRADED + COLLAPSED** | `pkg9 - legacy` (5 enc): **`-0.189` to `-0.212` reward (`t=-6.48..-7.33`)**, clumping `2.1×–2.5×`, hero deaths `3.1–3.3`. Gen-1/Gen-2 **collapsed** (`86.3% / 82.6% ENGAGE`, `H=0.213 / 0.259`); Gen-3 homogeneous (`67.9% HOLD_STRIKE`, `JSD=0.0462`). | **Retrain (High Priority)** — high-density curriculum, obs rescaling, diversity/entropy regularization. |
| **Allied Heroes** | Gen-1 (44-D), Gen-2 (44-D), Gen-3 (55-D) | **HELD RELATIVE LEAD / HIGH LETHALITY** | vs `scripted` in `pkg9`: Gen-3 **`+12,704 dmg` (`t=+5.52`)**, `-0.25 deaths`; Gen-1/2 `+10.0–10.7k dmg`, `-0.52 deaths`. **But** wipe rate jumped `0.0%` → **`20.8%–33.3%`** (`v1_classic`: `44–50%` wipes!). | **Retrain (Medium-High)** — `pkg9` density survivability + kiting + Chen tame target filter. |
| **AI Director** | `v2` (dwell-gated PPO) | **HELD EDGE / BRIDGE BUG** | `v2 - baseline`: **`+0.1110` (`t=+6.50`)** in `pkg9` vs `+0.1150` in `legacy`. Anti-strobing held (`4.00` switches, `max 6 ≤ 8`, `7.75s` dwell). **Bug:** `cap_violations = 233/164` due to hardcoded `cap=64` in `director_policy_bridge.lua:219`. | **Fix bridge cap first, then fine-tune** on `pkg9` pacing/tension distribution. |
| **BossAI Tactics** | Hybrid PPO (16-D) | **BROKEN ON ENIGMA/RAZOR (`v2_core`)** | On `v2_core`: `ogre_duo` **`+0.0222` (`t=+3.15`)**, `enigma` **`-0.0493` (`t=-2.08`)**, `razor` **`-0.0514` (`t=-7.08`)**. Reverses on `v4_control_burst` (`+0.0871 / +0.0675`), proving severe brittleness without boss-ID / mechanic-phase / team-comp obs. | **Architecturally Redesign & Retrain (High Priority)** — boss-ID + phase obs + boss-safe actuation. |
| **MirrorCopies** | `v2` (32-D imitation) | **HELD** | `v2 - baseline` (`n=6`): TVD **`-0.2566` (`[-0.3345, -0.1788]`, `t=-8.47`, 6/6 wins)**, cos **`+0.2530` (`t=+17.16`)**, `552` hero CC received, `0` blocked, `0` illegal Chen tames. | **Keep frozen** (optional minor refresh after Hero Gen-4). |
| **GreevilAI** | `v2` (MAPPO pack) | **NEUTRAL / SLIGHT REGRESSION** | `v2 - baseline` (`n=6` fresh seeds): reward **`-0.0086` (`[-0.0471, +0.0299]`, `t=-0.57`)**. Kept intercept (`+0.111, t=+5.17`) & rescuer (`+0.057, t=+2.80`), **lost spread (`-0.154, t=-4.45`)** from flank collapse. | **Targeted Retrain (Low-Medium)** — restore bilateral flank spread (`FLANK_LEFT`/`FLANK_RIGHT`). |

### Safety & Package 9 Invariant Audit (Across All 728 Episodes)

| Invariant | Observed Total | Status |
| :--- | :---: | :---: |
| Runtime errors (Lua / adapter / bridge) | **`0` / 728** | PASS |
| Illegal Chen tame successes (§5.1 fail-closed allowlist) | **`0`** (`250` illegal attempts blocked in Hero suite: `127` legacy + `123` pkg9) | PASS |
| Boss hostile CC / slow leaks (§3 / §3.1 immunity) | **`0`** (`11,245` blocked: `5,202` Boss `v2_core` + `450` Boss `v4_control_burst` + `2,758` Hero `pkg9` + `2,835` Hero `legacy`) | PASS |
| Mirror Copy hero CC blocked (§4 must take normal CC) | **`0`** (`552` CC applications received normally: `243` baseline + `309` v2) | PASS |
| Boss telegraph / stat mutations | **`0` / `0`** | PASS |
| Director illegal action fallbacks | **`0`** | PASS |
| Greevil hard-rule invariant violations | **`0`** | PASS |

---

## 2. Methodology & Known Harness Notes

1. **Seed Hygiene:** All evaluation seeds are strictly disjoint from Pkg8c training/validation/test splits: Horde `9001..9003`, Heroes `9101..9104`, Director `9201..9204`, Boss `9301..9306`, Mirror `9401..9406`, Greevil `9501..9506`.
2. **Act Density Stratification:** `winter/progression.lua` shuffles the 9 normal encounters and 7 regular bosses across Acts I–III at runtime. To test all three `winter/encounters/density_cfg.lua` tiers deterministically, this benchmark assigns: **Act I** (`liveCap=80`, `waveSizeTarget=60`) → `wolf`, `ghost`, `trolls`, `ogre_duo`; **Act II** (`liveCap=100`, `waveSizeTarget=80`) → `bears`, `stone`, `winged`, `enigma`, `razor`; **Act III** (`liveCap=120`, `waveSizeTarget=100`) → `mechanical`, `meepo`, `forest`, `mirror_copies`.
3. **Hero Preset Naming Note:** `wc_runtime.lua:247` defines `v4_control_burst = { chen, earth_spirit, templar_assassin, faceless_void }` (there is no `v4_control` preset with `batrider`/`lich`; `lich` is in `v3_magic_summon` and `batrider` is in `v5_skirmish`).
4. **Episode Horizons & Clear Rate:** Horde and Hero episodes ran `35.0s` (`decision_dt=0.5s`, `sub_dt=0.1s`) — sufficient to trigger waves 0–3+ under `density_cfg.lua` (`10s` overlap cadence), but shorter than required to kill `250` Act I primary enemies (`clear_rate = 0.0%` reflects the `35s` cap). Director ran `22 × 2.0s = 44s`; Boss `45 × 1.0s = 45s`; Mirror `14s` warmup + `22s` eval; Greevil `35.0s`.
5. **Active Items Note:** Default `wc_runtime.lua` heroes spawn with `600g` and `0` equipped active items; therefore `active_item_casts = 0.00` reflects default match spawns rather than a failure of `HeroPolicyBridge:tryUseTacticalItem` (verified separately 15/15 in `HERO_ACTION_SPACE_AUDIT.md`).
6. **Puck `wc_jaunt > wc_orb` Authenticity:** Confirmed directly in `winter/mages.lua:246-262` (R7 §17.3.12): `wc_jaunt` swaps Puck with the orb, reverses `s.dir = -s.dir`, clears `s.seen`, and refreshes full orb duration on the first swap — multiple jaunts per orb cast are intentional real game behavior.

---

## 3. Suite 1 — HordeAI: 2×2 Density Matrix & 9-Encounter Individuality Audit

Opponent: scripted `v1_classic` (`useBridgeScripted=true`, `giftMode=all4`, `35.0s`).

### 3.1 Overall 9-Encounter `pkg9` Performance (`n=27` episodes/policy)

| Policy | `peak_live` | `mean_reward` | `ang_spread` | `clumping` | `role_fid` | `pressure_bal` | `hazard_exp` | `stall` | `hero_deaths` | `kills` | Δ Reward vs `baseline` [95% CI] |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | 96.8 | +0.0612 | 0.496 | 0.591 | 0.566 | 0.694 | 0.037 | 0.043 | 3.15 | 51.3 | — |
| `gen1` | 96.2 | **+0.0917** | 0.514 | 0.600 | 0.606 | 0.746 | 0.030 | 0.053 | 3.11 | 45.6 | **`+0.0304`** `[+0.0063, +0.0546]`, `t=+2.59` |
| `gen2` | 99.8 | +0.0753 | 0.510 | 0.622 | 0.588 | 0.740 | 0.025 | 0.059 | 3.15 | 40.6 | `+0.0141` `[-0.0048, +0.0330]`, `t=+1.53` |
| `gen3` | 98.4 | **+0.0888** | 0.513 | 0.600 | 0.613 | 0.699 | 0.029 | 0.061 | 3.04 | 48.3 | **`+0.0275`** `[+0.0032, +0.0519]`, `t=+2.32` |

### 3.2 Paired Density Shock (`legacy` vs `pkg9`, 5 encounters: `wolf`, `ghost`, `trolls`, `bears`, `mechanical`; `n=15` pairs/policy)

| Policy | Density | `peak_live` | `mean_reward` | `ang_spread` | `clumping` | `role_fid` | `hero_deaths` | Δ Reward (`pkg9 - legacy`) [95% CI] |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | `legacy` / `pkg9` | 38.6 → 86.1 | +0.2508 → +0.0622 | 0.676 → 0.503 | 0.294 → **0.612** | 0.584 → 0.526 | 0.93 → **3.33** | **`-0.1887`** `[-0.2511, -0.1263]`, `t=-6.48` |
| `gen1` | `legacy` / `pkg9` | 34.5 → 84.6 | +0.2826 → +0.0927 | 0.717 → 0.520 | 0.263 → **0.604** | 0.611 → 0.572 | 0.67 → **3.13** | **`-0.1899`** `[-0.2526, -0.1272]`, `t=-6.50` |
| `gen2` | `legacy` / `pkg9` | 37.9 → 86.7 | +0.2972 → +0.0849 | 0.741 → 0.527 | 0.243 → **0.616** | 0.599 → 0.551 | 0.80 → **3.13** | **`-0.2124`** `[-0.2754, -0.1493]`, `t=-7.22` |
| `gen3` | `legacy` / `pkg9` | 35.1 → 86.7 | +0.2892 → +0.0876 | 0.709 → 0.531 | 0.261 → **0.606** | 0.608 → 0.568 | 0.67 → **3.13** | **`-0.2016`** `[-0.2607, -0.1426]`, `t=-7.33` |

*(For reference, in frozen Pkg8c nominal `horde_gen3_report.json`: `baseline=0.3561`, `gen1=0.3977`, `gen2=0.4121`, `gen3=0.3623` — lower even in `legacy` here because `v1_classic` now executes live Puck `wc_orb->wc_jaunt` + shorter 35s burst window.)*

### 3.3 Action Distribution, Entropy & Cross-Encounter Individuality Audit (`pkg9`, all 9 encounters)

| Policy | `A0 ENG` | `A1 FLK_L` | `A2 FLK_R` | `A3 SW_ALT` | `A4 KITE` | `A5 ORBIT` | `A6 CLUST` | `A7 EVADE` | `A8 HOLD` | `H_norm` | Collapse? | Mean JSD (bits) [min, max] | Mean L1 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `gen1` | **86.34%** | 0.00% | 0.12% | 0.10% | 1.66% | 0.00% | **0.00%** | 0.13% | 11.65% | **0.213** | **YES** | 0.0941 `[0.0002, 0.3370]` | 0.3941 |
| `gen2` | **82.59%** | 0.00% | 2.14% | 0.38% | 0.38% | 0.00% | **0.00%** | 0.11% | 14.39% | **0.259** | **YES** | 0.0815 `[0.0004, 0.3010]` | 0.3911 |
| `gen3` | 17.83% | 0.00% | 0.01% | 11.51% | 0.62% | 1.87% | **0.00%** | 0.24% | **67.92%** | 0.428 | Borderline* | **0.0462** `[0.0022, 0.1303]` | **0.2892** |

*\*Gen-3 passes the global 70% threshold (`67.92%`) but **collapses individually** on `wolf` (`71.2%`), `mechanical` (`75.4%`), and `forest` (`77.6%`).*
- **Dead Actions Across ALL Generations:** `SUPPORT_CLUSTER (A6) = 0.00%` everywhere; `FLANK_LEFT (A1) ≈ 0.00%`; `EVADE_HAZARD_SAFE (A7) = 0.11%–0.24%`.
- **Lost Individuality:** Gen-3 has **half** the cross-encounter divergence (`JSD = 0.0462`, `L1 = 0.2892`) of Gen-1/Gen-2, treating `mechanical` and `forest` almost identically (`JSD = 0.0022`).
- **Density-Induced Behavioral Flip (`obs[20]` Saturation Hypothesis):** In `legacy` density, Gen-2 chose `FLANK_RIGHT_PRIMARY` on `wolf` (`52.0%`) and `ghost` (`46.7%`). Under `pkg9` density, Gen-2 **snapped to `ENGAGE_PRIMARY_DIRECT`** (`80.3%` on `wolf`, `JSD=0.328, L1=1.116`; `92.6%` on `ghost`, `JSD=0.370, L1=1.309`). Likely cause: `horde_policy_bridge.lua:626` encodes `obs[20] = clamp(#nearbyAllies900 / 10.0, 0.0, 1.0)`, which saturates at `1.0` across almost every unit once `liveCap` jumps to `80–120`.

### 3.4 Per-Encounter `pkg9` Breakdown (HordeAI)

| Encounter (Tier) | `baseline` rew / pk / clp | `gen1` rew / dom% | `gen2` rew / dom% | `gen3` rew / pk / clp / dom% / `H_norm` |
| :--- | :---: | :---: | :---: | :---: |
| `wolf` (A1, cap 80) | +0.116 / 76 / 0.58 | +0.138 / A0 `89.8%` | +0.184 / A0 `80.3%` | +0.155 / 75 / 0.63 / A8 `71.2%` / 0.395 |
| `ghost` (A1, cap 80) | -0.041 / 75 / 0.57 | -0.036 / A0 `96.8%` | -0.048 / A0 `92.6%` | -0.030 / 75 / 0.56 / A8 `69.1%` / 0.334 |
| `trolls` (A1, cap 80) | +0.139 / 74 / 0.47 | +0.174 / A0 `44.8%` | +0.177 / A8 `49.7%` | +0.156 / 74 / 0.46 / A8 `63.9%` / 0.527 |
| `bears` (A2, cap 100) | +0.029 / 94 / 0.74 | +0.105 / A0 `99.5%` | +0.020 / A0 `95.0%` | +0.096 / 97 / 0.61 / A8 `65.9%` / 0.396 |
| `stone` (A2, cap 100) | +0.058 / 98 / 0.74 | +0.050 / A0 `98.7%` | +0.038 / A0 `95.0%` | +0.067 / 93 / 0.74 / A8 `59.4%` / 0.408 |
| `winged` (A2, cap 100) | +0.053 / 90 / 0.56 | +0.159 / A0 `66.7%` | +0.104 / A0 `65.3%` | +0.179 / 87 / 0.58 / A8 `61.5%` / 0.491 |
| `mechanical` (A3, cap 120) | +0.067 / 111 / 0.71 | +0.083 / A0 `99.5%` | +0.091 / A0 `96.9%` | +0.061 / 112 / 0.76 / A8 `75.4%` / 0.324 |
| **`meepo` (A3, cap 120)** | +0.088 / **138** / 0.39 | +0.104 / A0 `85.7%` | +0.066 / A0 `84.5%` | +0.063 / **157** / 0.49 / A8 `63.7%` / 0.377 |
| `forest` (A3, cap 120) | +0.041 / 116 / 0.56 | +0.048 / A0 `99.3%` | +0.045 / A0 `96.4%` | +0.053 / 114 / 0.55 / A8 `77.6%` / 0.311 |

> **[DEFECT #1 — `meepo` Live-Cap Bypass Found]** Across all 12 `meepo` episodes (`cap=120`), `peak_live_enemies` reached **`145–173`** (`summoned_spawned = 0`, `primary_spawned = 153–182`). Root cause verified in [`winter/encounters/meepo.lua:221`](../../files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/encounters/meepo.lua#L221): hole spawns pass `{category="ordinary", role="meepo_from_hole"}` directly to `EM:spawnUnit`, both bypassing `liveCap` and inflating primary counts instead of summon/split accounting.

---

## 4. Suite 2 — Allied Heroes: 2×2 Density Matrix Across 3 Team Presets

Fights: Act I `wolf`, `ghost`, `trolls`, `ogre_duo` (`4` seeds each × `3` presets = `48` episodes per `(policy, density)` cell).

### 4.1 Overall Performance (`legacy` vs `pkg9`)

| Policy (Obs) | Density | Wipe Rate | Deaths | Kills | Damage Dealt | Casts | `peak_live` | Δ vs `scripted` (Dmg, Deaths) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `scripted` | `legacy` / `pkg9` | 0.0% → **33.3%** | 0.19 → 2.31 | 20.3 → 28.8 | 21,242 → 32,257 | 41.2 → 39.0 | 22.1 → 56.1 | — |
| `gen1` (44-D) | `legacy` / `pkg9` | 0.0% → **20.8%** | 0.08 → 1.79 | 22.4 → 40.5 | 24,459 → 43,003 | 61.8 → 59.4 | 22.4 → 56.4 | `pkg9`: **`+10,745`** (`t=+4.61`), **`-0.52`** (`[-0.80,-0.24]`) |
| `gen2` (44-D) | `legacy` / `pkg9` | 0.0% → **27.1%** | 0.00 → 1.79 | 22.2 → 38.9 | 23,592 → 42,288 | 62.0 → 58.8 | 21.0 → 57.4 | `pkg9`: **`+10,031`** (`t=+4.06`), **`-0.52`** (`[-0.84,-0.20]`) |
| `gen3` (55-D) | `legacy` / `pkg9` | 0.0% → **25.0%** | 0.06 → 2.06 | 22.7 → 40.7 | 25,006 → **44,961** | 61.8 → 60.7 | 22.2 → 56.1 | `pkg9`: **`+12,704`** (`t=+5.52`), **`-0.25`** (`[-0.46,-0.04]`) |

### 4.2 Focus Telemetry in `pkg9` (Puck `wc_orb->wc_jaunt` & Chen Allowlist)

- **`v1_classic` (Puck, `n=16`/policy):** `scripted` `orb=3.31, jaunt=8.44, max_disp=2,548u, total_disp=11,363u, wipe=50.0%`; `gen1` `3.56 / 8.88 / 2,275u / 10,950u / 43.8%`; `gen2` `3.50 / 8.94 / 2,464u / 12,260u / 50.0%`; `gen3` **`3.44 / 10.12 / 2,259u / 12,599u / 50.0%`**.
- **`v2_core` (`n=16`/policy):** Lowest wipe rate (`12.5%–18.8%` learned vs `25.0%` scripted), highest DPS (`48.8–50.7k` learned vs `39.2k` scripted).
- **`v4_control_burst` (Chen, `n=16`/policy):** `chen_tame_legal_succeeded = 1.62–2.06/ep`; **illegal tame attempts = `26–33` per policy (`123` total in `pkg9`, `127` in `legacy`, all in `wolf`/`ghost`/`trolls` — likely captains), `0` succeeded!** *(Wave 3 cleanup: filter untameable targets inside `hero_policy_bridge.lua` so Chen stops spending cast attempts on immune captains.)*
- **By Fight (`pkg9`, pooled):** `ghost` is the deadliest (`58%–75%` wipes, `3.3–3.7` deaths), followed by `wolf` (`25%–75%` wipes, `2.8–3.8` deaths), `trolls` (`0%` wipes, learned policies nearly **double** DPS: `37.8k → 69.3–73.1k`!), and `ogre_duo` (`0%` wipes, `18.2–20.6k` dmg).

---

## 5. Suite 3 — AI Director (`baseline` vs `v2` under `legacy` vs `pkg9`)

5 encounters (`wolf`, `ghost`, `trolls`, `bears`, `mechanical`) × 4 paired seeds (`n=20`/cell), `22 × 2.0s`.

| Policy | Density | `drama_score` | `r_tension` | `r_respite` | `r_motif` | `motif_sw` (max) | `avg_dwell` | `respite_share` | `peak_live` | `cap_viol` | `fallbacks` | `deaths` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | `legacy` | +0.1480 | +0.387 | -0.089 | +0.078 | 2.95 (5) | 8.97s | 13.0% | 39.7 | 0 | 0 | 1.65 |
| `v2` | `legacy` | **+0.2629** | +0.365 | +0.183 | +0.271 | 5.00 (7) | 7.78s | 26.6% | 30.8 | 0 | 0 | 1.00 |
| `baseline` | `pkg9` | +0.0731 | +0.402 | -0.251 | +0.061 | 3.95 (5) | 7.27s | 7.0% | 85.7 | **233** | 0 | 3.65 |
| `v2` | `pkg9` | **+0.1841** | **+0.152** | +0.292 | +0.298 | 4.00 (6) | 7.75s | **37.7%** | 76.0 | **164** | 0 | 3.55 |

- **Relative advantage holds cleanly:** `v2 - baseline` = **`+0.1150`** (`[+0.0648, +0.1651]`, `t=+4.80`) in `legacy` and **`+0.1110`** (`[+0.0753, +0.1467]`, `t=+6.50`) in `pkg9`.
- **Anti-strobing intact:** `motif_switches max = 6 <= 8` across all 40 `v2` episodes. All 7 episodes with `avg_dwell_s < 6.0s` (`4.02s–5.73s`) were early team wipes (`22s–38s`), truncating the episode duration numerator.
- **Density degradation:** `pkg9 - legacy` drops `v2` `drama_score` by **`-0.0789`** (`[-0.1311, -0.0266]`, `t=-3.16`), slashes `r_tension` (`+0.365 → +0.152`), and pushes `respite_share` to `37.7%` because sustained overlapping waves trigger danger/emergency pacing states (`deaths 1.00 → 3.55`).

> **[DEFECT #2 — `director_policy_bridge.lua:219` Hardcoded Cap=64 Bug]**
> `local cap = math.max(1, finiteOr(tonumber((def and def.cap) or (runCfg and runCfg.cap)), 64))`
> It ignores `world.liveCap` / `state.liveCap` (`80/100/120` from `density_cfg.lua`), generating **`397` phantom `cap_violations`** in `pkg9` (`0` in `legacy`). Fix this before retraining Director v3.

---

## 6. Suite 4 — Per-Boss BossAI Tactics & Stage 9 Degradation Root-Cause Analysis

Evaluated **separately** on `ogre_duo` (Act 1), `enigma` (Act 2), and `razor` (Act 2), `6` paired seeds (`9301..9306`), `45 × 1.0s`, under new §3/§3.1 Boss CC & slow immunity (`0` CC leaks across `5,652` blocked CC/slow applications!).

### 6.1 Primary Preset: `v2_core` (Matches Stage 9 Training — Replicates Degradation!)

| Boss | `base` | `hybrid` | Δ [95% CI] (`t`) | Spread `b→h` | `hpRem` `b→h` | `deaths` `b→h` | `DEFER%` | `LOW_HP%` | `hints/def/nc` | `cc_blk / leak` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`ogre_duo`** | 0.6839 | **0.7061** | **`+0.0222`** `[+0.0041, +0.0403]` (`+3.15`) | 0.613→0.670 | 0.23→0.35 | 0.00→0.00 | **74.8%** | 10.4% | 20.8 / 15.0 / **5.8** | 1,987 / **0** |
| **`enigma`** | 0.6857 | **0.6364** | **`-0.0493`** `[-0.1104, +0.0117]` (`-2.08`) | 0.699→0.598 | 0.15→0.37 | 0.50→0.67 | **3.7%** | **53.7%** | 12.0 / 0.5 / **45.3** | 1,631 / **0** |
| **`razor`** | 0.7172 | **0.6658** | **`-0.0514`** `[-0.0701, -0.0328]` (**`-7.08`**) | 0.799→0.672 | 0.49→0.43 | 0.50→**1.83** | **6.3%** | **61.9%** | 7.5 / 0.2 / **24.2** | 1,584 / **0** |
| *Overall* | *0.6956* | *0.6694* | **`-0.0262`** `[-0.0506, -0.0017]` (`-2.26`) | — | — | — | — | — | — | *5,202 / 0* |

### 6.2 Secondary Preset: `v4_control_burst` (Unseen Team-Comp + CC Stress Test)

| Boss | `base` | `hybrid` | Δ [95% CI] (`t`) | Spread `b→h` | `deaths` `b→h` | `DEFER%` | Dominant Act | `cc_blk / leak` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `ogre_duo` | 0.5969 | 0.5903 | `-0.0065` `[-0.0223, +0.0093]` (`-1.07`) | 0.564→0.528 | 0.00→0.00 | 73.0% | `DEFER_BOSS_AI (73.0%)` | 193 / **0** |
| `enigma` | 0.5058 | **0.5930** | **`+0.0871`** `[+0.0721, +0.1022]` (`+14.89`) | 0.356→0.562 | 1.17→0.00 | 13.7% | `FOCUS_BACKLINE (36.7%)` | 131 / **0** |
| `razor` | 0.5653 | **0.6328** | **`+0.0675`** `[+0.0525, +0.0826]` (`+11.53`) | 0.431→0.648 | 0.00→0.00 | 33.3% | `DEFER_BOSS_AI (33.3%)` | 126 / **0** |

### 6.3 Exact Code-Verified Root Cause of Stage 9 `enigma` & `razor` Degradation

1. **Zero Boss-ID or Mechanic-Phase Observations (`boss_tactics_bridge.lua:639-745`):** The 16-D vector encodes only generic HP/distance/telegraph/ranged/entropy scalars. It carries **NO** boss identity one-hot, **NO** `wcDuo` flag, **NO** live Razor generator count (`st.generators`), **NO** live Enigma Eidolon count / merge-readiness (`st.eidolons`), and **NO** phase/signature-cooldown indicator.
2. **Extreme Asymmetric Over-Intervention (`74.8% DEFER` vs `3.7%–6.3% DEFER`):** On `v2_core`, the policy effectively learned to leave `ogre_duo` alone (`74.8% DEFER`, only `5.8` move orders/ep), while **hijacking `enigma` (`96.3%` active, `45.3` `MoveToTargetToAttack` orders/ep — 1/sec!) and `razor` (`93.7%` active, `24.2` orders/ep)** with `PRESSURE_LOW_HP_SAFE` (`53.7% / 61.9%`) and `FOCUS_BACKLINE_RANGED` (`34.1%` on Enigma).
3. **Asymmetric Actuation (`boss_tactics_bridge.lua:609-631`):** For `wcDuo` (`ogre_duo`), the bridge preserves `origHint.targetBoss` and uses guarded `MoveToPosition`. For non-`wcDuo` bosses (`enigma`, `razor`), lines `624-630` fire raw `u:MoveToTargetToAttack(pick.entity)` every `1.0s`, ripping Enigma off Midnight Pulse / merge spacing (`hpRem 0.15 → 0.37`) and ripping Razor off its perimeter generator/Static Link posture (`hero_deaths 0.50 → 1.83`, `spread 0.799 → 0.672`).
4. **Team-Comp Simpson's Paradox (`v4_control_burst`):** Because `obs[14]` (`rangedAlive/aliveHeroes`) changes from `0.50` (`v2_core`) to `0.25` (`v4_control_burst`), the policy switches behavior on Razor (`LOW_HP_SAFE 61.9% → 14.8%`, `DEFER 6.3% → 33.3%`), accidentally beating a weaker `v4_control_burst` baseline (`0.506–0.565`). This confirms the 16-D policy is dangerously fragile to both boss identity and team composition.

---

## 7. Suite 5 — MirrorCopies & GreevilAI Regression Checks (`n=6` paired seeds each)

### 7.1 MirrorCopies (`v4_control_burst` / `v1_classic` / `v2_core` cycle, `act=3`, `pkg9`)

| Policy | `action_tvd` [95% CI] | `action_cosine_sim` | `range_mae` | `mirror_cc_rx / blk` | `chen_illegal_ok` | `errs` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | 0.7212 `[0.6826, 0.7598]` | 0.4712 | 191.8 | 243 / **0** | **0** | 0 |
| `v2` (`T=0.85`) | **0.4646** `[0.4024, 0.5268]` | **0.7242** | 190.5 | 309 / **0** | **0** | 0 |
| **Δ (`v2 - base`)** | **`-0.2566`** `[-0.3345, -0.1788]`, **`t=-8.47`** (6/6 wins) | **`+0.2530`**, **`t=+17.16`** (6/6 wins) | `-1.3` (`t=-0.11`) | §4 PASS | §5.1 PASS | PASS |

### 7.2 GreevilAI Evacuation (`left/right/bottom`, `v1_classic/v2_core`, `35.0s`)

| Policy | `mean_step_reward` | `latches` | `rescues` | `deliv` | `delay_s` | `intercept` | `spread` | `r_int / r_spr / r_res` | `inv_viol` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | **0.2366** | 39.67 | 34.33 | 4.00 | 18.97 | 0.338 | **0.578** | 0.379 / **0.291** / 0.318 | 0 |
| `v2` | 0.2280 | 40.83 | 34.33 | 4.00 | 18.86 | **0.449** | 0.424 | **0.450** / 0.104 / **0.375** | 0 |
| **Δ (`v2 - base`)** | `-0.0086` `[-0.0471, +0.0299]`, `t=-0.57` | `+1.17` | `0.00` | `0.00` | `-0.11` | **`+0.111`** (`t=+5.17`) | **`-0.154`** (`t=-4.45`) | `+0.072 / -0.188 / +0.057` | PASS |

**Honest Interpretation:** GreevilAI `v2` preserved its Stage 6 intercept (`+0.111`) and rescuer-disruption (`+0.057`) gains with `0` errors and `0` invariant violations, **but** its known `FLANK_LEFT = 0.0%` collapse caused a `-0.154` loss in angular spread (`r_pack_spread -0.188`), resulting in a statistically neutral/slightly negative net step reward (`-0.0086`, `t=-0.57`) on these 6 fresh seeds.

---

## 8. Wave 3 Targeted Retraining & Bugfix Prescription

*(Always save retrained models under NEW versioned names, e.g., `*_pkg9_v1.lua` — never overwrite frozen Pkg8c files!)*

### P0 — Environment & Bridge Bugfixes (Do BEFORE Wave 3 Retraining)
1. **Fix `director_policy_bridge.lua:219`:** Replace hardcoded fallback `cap = 64` with `world.liveCap` / `state.liveCap` (sourced from `density_cfg.lua`: `80 / 100 / 120`) so `cap_violations` reflect real caps instead of `397` phantom flags.
2. **Fix `winter/encounters/meepo.lua:221` (main-team patch + sim audit):** Route `meepo_from_hole` through summon/split accounting (`category="split"` or cap check) so `meepo` cannot bypass `liveCap=120` up to `peak=173`.
3. **Clean `hero_policy_bridge.lua` Chen target filter:** Gate `wc_tame` candidate selection with `BossImmunity.isTameableByChen` so Chen bots stop wasting `250` cast attempts on immune captains (`wolf`/`ghost`/`trolls`).

### P1 — Retrain Targets (Ordered by Impact)
1. **BossAI Hybrid Tactics → `boss_tactics_pkg9_v1.lua` (Architectural Fix Required):**
   - **Obs (16-D → 28-D+):** Add 7-boss identity one-hot (or 8 incl. `mirror_copies`), `wcDuo` flag, normalized live `generators/8` (Razor), live `eidolons/14` + `merge_ready` (Enigma), active phase / signature-CD timer, and hero melee/ranged/support composition.
   - **Actuation:** Remove blind 1 Hz `MoveToTargetToAttack` overrides for ranged/mechanic-anchored bosses (or restrict to non-mechanic neutral windows + require explicit movement budget).
   - **Training:** Per-boss stratified batches across ALL 5 team presets (not just `v2_core`!) under §3/§3.1 Boss CC & slow immunity, selecting checkpoints by **worst-boss paired delta** (preventing `ogre_duo` gains from masking `enigma`/`razor` regressions).
2. **HordeAI → `horde_pkg9_v1.lua` (High-Density Curriculum + Anti-Collapse):**
   - **Obs Rescaling:** Fix `obs[20]` saturation (`#nearbyAllies900 / 10.0` → `/ 32.0` or log-scaled `log(1 + n) / log(41)`) and add normalized local density / wave-overlap indicator.
   - **Reward & Entropy:** Re-tune `clumping_rate` / encirclement scaling for `80–120` live units (avoid unavoidable -0.25 saturation where melee units have no physical circumference around 4 heroes), add slight encounter-balanced sampling across all 9 encounters, and enforce an entropy floor / action-collapse check (`dominant_share < 0.65`, `H_norm > 0.50`, `SUPPORT_CLUSTER > 0%` when wounded allies present) on checkpoint selection.
   - **Training:** Train on `pkg9` density tiers `A1/A2/A3` (plus `20%` `legacy` for retention), including `meepo` AFTER P0 cap fix.
3. **Allied Heroes → `hero_pkg9_v1.lua` (Survivability & High-Density AoE):**
   - **Training:** Train Gen-4 (55-D, all 18 heroes) directly inside `pkg9` density (`A1–A3`, mixing `ghost`/`wolf` high-lethality fights and `ogre_duo`/`enigma`/`razor` under §3 CC immunity). Emphasize kiting/AoE wave-clear survivability to bring `v1_classic` wipe rate down from `44–50%` → `< 15%`. Keep `puck_orb->jaunt` multi-swap and `active_item` usage (add an optional item-equipped curriculum slice!).

### P2 — Refresh / Hold Decisions
4. **AI Director → `director_pkg9_v1.lua`:** After P0 #1 (`cap=80/100/120`), run a short warm-start fine-tune from `v2` under `pkg9` overlapping waves so `r_tension` recovers from `+0.152` without losing the `+0.111` edge or exceeding `8` motif switches.
5. **GreevilAI → `greevil_pkg9_v1.lua`:** Short warm-start fine-tune with higher `r_pack_spread` weight or bilateral flank symmetry augmentation (fixing `FLANK_LEFT = 0.0%`) to recover the `-0.154` spread drop while keeping `+0.111` intercept alignment.
6. **MirrorCopies `v2`:** **HOLD / DO NOT RETRAIN NOW** — TVD `-0.2566` (`t=-8.47`, 6/6 wins) and §4/§5.1 compliance are rock-solid. Refresh only after Hero Gen-4 finishes.

---

## 9. Limitations & Unverified Items
- All results are **L2 Mock Lua (`s2_adapter.lua`)**; real Source 2 pathing/hull radii at `80–120` live units (`L3_ENGINE_TECH` FPS, NavMesh congestion, knockback) and human fun/pacing (`L4_AUTHOR_PLAYTEST`) are **NOT RUN**.
- `horde` and `hero` runs used `35.0s` horizons (so `clear_rate = 0.0%` reflects time budget vs `250` Act I enemies); full-length Act I–III campaign runs belong to Wave 3 post-retraining validation.
- Default `wc_runtime.lua` spawns heroes without active items (`active_item_casts = 0`); item-equipped combat benchmarks should be added once starting-item/shop progression is wired into the batch evaluator.
