# WcDotaBridge Comparative Sim-vs-Source2 Protocol

**Status:** Draft Specification (`P2-C`, Priority 8 / §11) — **NOT YET EXECUTED against live Dota 2 (`L3_ENGINE_TECH` pending)**  
**Branch / Scope:** `experiment/wc-simulation` (read-only design & CLI spec; **zero modifications** to `files-mentioned-by-the-user-dota/`, `tools/dota_bridge/`, or `winter/autotest_bridge.lua`)  
**Pinned Frozen Pkg8c Control Base:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (tag `sim-lab/pkg8c-baseline-stage9` -> `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`)  
**Synced Package 9 Main-Game Base:** `origin/dev/r7-pkg9-dec28` (`d58e54fd551673092050b484c015ebe914bcceda`, reviewed `40f4d4be6e7242888fafab662f392169ef041efc`) — **synced into `experiment/wc-simulation`** (with §§3–5.1 patch staged in `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`; `CMP-14` CPU reference updated to `simulation/artifacts/policy_inference_benchmark_pkg9.json`)

> **Epistemic Notice:** Nothing in this protocol launches Dota 2 or Steam, creates a competing remote-control bridge, or treats simulation metrics as `L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST` proof. All live captures execute exclusively through the main team's existing `WcDotaBridge` FIFO queue once approved and scheduled.

---

## 1. Integration With the Main Team's Existing `WcDotaBridge`

### 1.1 Existing Architecture Reused Verbatim (No Competing Bridge)
Grounded in [`docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md`](../../../docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md), [`docs/PROJECT_STATE.md`](../../../docs/PROJECT_STATE.md), [`docs/handoffs/test_infra.md`](../../../docs/handoffs/test_infra.md), `tools/dota_bridge/remote_client.ps1`, `tools/dota_bridge/src/DotaControl.cs`, and `winter/autotest_bridge.lua`:

| Component | Real Main-Team Behavior (Verified 28.12.2026 on Dota 2 build 7052) | Protocol Constraint |
| :--- | :--- | :--- |
| **Visual Capture** | Native WinRT `Windows.Graphics.Capture` (`WGC`) at `1280×720` (`GET /capture`, `GET /capture/burst` + JPEG contact sheet). Console `jpeg` returns `Unknown command: jpeg` in build 7052. | Use `WGC` only (`CaptureMode = "auto"` / `"wgc"`); never depend on `dota_jpeg`. |
| **Console Channel** | TCP `29000` ignores plaintext Netcon in build 7052; uses binary **VConsole2 `AINF 00 D4 / CMND`** with ACK verified against new `[WC][...]` markers in `console.log` (`504 missing_vscript_ack` on missing marker). | Always wait for `[WC][PROBE]` / `[WC][AUTOTEST]` ACK markers; never parse raw VConsole output. |
| **Network & Auth** | `TcpListener` bound strictly to `127.0.0.1` or Tailscale `100.64.0.0/10` (direct `17890` timed out; **SSH-over-Tailscale loopback tunnel** works). 256-bit ephemeral Bearer token in `%LOCALAPPDATA%\WinterCoopBridge\session.token`. | Never put tokens/URLs in Git or JSON reports; keep `Assert-SafeBridgeBaseUrl` untouched. |
| **Safety & Kill-Switch** | 3-level kill-switch (`Ctrl+Alt+Pause`, `Ctrl+Alt+F12`, physical mouse `>80px`, `SetWinEventHook` focus-loss pause -> `423 Locked`), policy modes `vconsole_pilot | strict_capture | full`. | Abort comparative run cleanly on `423` / `503`; never retry OS input inside `vconsole_pilot`. |
| **FIFO Session Queue** | Exclusive lease endpoints: `POST /lease/acquire`, `/lease/heartbeat`, `/lease/release`, `GET /lease/status` via `remote_client.ps1` with secret `ticket_id`. | Simulation calibration runs use `-AgentId "sim-calibrator"` and obey FIFO strictly. |
| **Artifact Bundle** | `DotaControl.cs:965-1190` writes `manifest.json`, `console.log` (up to `4 × 262 KB` = **max `1 MB` slice**!), `probes.jsonl` (lines `{"raw": "...", "data": {...}}`), and `frames/*.jpg`. | Throttle probe frequency per scenario to stay well below the `1 MB` `console.log` capture cap. |

### 1.2 Respecting Main-Team Live Queue Priority
Simulation Lab comparative runs **MUST NOT preempt** the main team's blocking queue from `docs/PROJECT_STATE.md` §4:

1. **Priority 1 (Blocking):** Pilot 1 re-run — `drow_g2` (3-phase mobile `npc_winter_wolf` pass → blocked → restore + visual audit).
2. **Priority 2:** 5 archetypes — `drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input` (with burst/contact sheets).
3. **Priority 3:** Separate live check of **Package 8c** (`dev/r7-pkg8-l3fixes` @ `29bd654`).
4. **Priority 4:** Separate live check of **Package 9** (`dev/r7-pkg9-dec28` @ `d58e54fd`, reviewed `40f4d4b`).
5. **Priority 5 (This Protocol):** Paired Sim-vs-Source2 calibration runs (`cmp_*`), executed **only after** the target addon SHA is installed and Priorities 1–4 release the lease.

### 1.3 SHA-Pinning & Anti-False-Positive Rules
Lessons from the rejected 28.12.2026 `drow_g2` pilot (`docs/PROJECT_STATE.md` §3):
- **Pin matching builds:** Never compare a Package 8c Simulation Lab trace (`bcc3313`) against a Package 9 live addon build (`d58e54fd`) without recording `sha_mismatch: true` and isolating every Package-9-delta metric.
- **No lobby-gate trap:** Every comparative scenario must transition out of `lobby` (`hall.lua:908` teleports `y > gateGuardY` heroes to `[0, -4120, 4]`), call `prepareArenaForTest(run)` (`phase = "test_idle"`, `H.open = true`), and verify `HERO_STABILITY ok=true (drift < 120)`.
- **No immobile dummy for movement/nav tests:** `npc_winter_dummy` carries `DOTA_UNIT_CAP_MOVE_NONE` — movement, obstacle, hull, and knockback checks must use mobile units (`npc_winter_wolf`, `HasMovementCapability() == true`, `GetIdealSpeed() > 0`).
- **Frame the action:** Call `snapCamera(0, focusEntity)` (`PlayerResource:SetCameraTarget`) before `WGC` captures.
- **Poll real state before sampling:** Wait for explicit entity/modifier formation (`wallBlocks > 0 && wallModels > 0`, `spiritCount > 0`, `foeCount >= target`) instead of hard-coding `+0.4s` sleeps.
- **Zero-tolerance on silent error masking:** Any `lua_error_count > 0`, `Script Runtime Error`, or `ERROR_FILEOPEN` flags the paired comparison as `runtime_integrity = FAIL` regardless of numerical deltas.

---

## 2. Paired Execution & Alignment Contract

### 2.1 Artifact Layout
Each comparative run `CMP-XX` produces a matched pair stored outside Git secrets (e.g., `handoff/live_runs/cmp_XX_<sha7>/` and `simulation/runs/cmp_XX_<sha7>/`):

```text
bridge_run/
  manifest.json      # DotaControl.cs schema: run_id, status, test_case, outcome, lua_error_count, fileopen_error_count, probe_count, frames[], files[]
  probes.jsonl       # One JSON object per line: {"raw": "[WC][PROBE] {...}", "data": {...}}
  console.log        # Slice from start_log_offset..end_log_offset (max 1 MB)
  frames/*.jpg       # WGC 1280x720 captures / burst contact sheets
sim_trace.json       # sim_runner.lua --demo JSON: {meta, frames[], summary} (+ optional cmp_probes[])
```

### 2.2 Timestamp Alignment & Drift Rules
- Bridge `data.t` uses `GameRules:GetGameTime()` (seconds, `round(t, 3)`); `sim_runner.lua` starts at `10.0s` (`s2_adapter.lua:1372`) with `0.05s` physics sub-ticks and `0.2s` viewer frames.
- **Primary alignment (`auto`):** Subtract each stream's scenario start time (`t_rel = t - t0`), anchored on `[WC][AUTOTEST] CASE_START` / first matching `scope` probe on the bridge side and first frame of the matching `stage` (or `frames[0].t`) on the sim side.
- **Max pairing skew:** Default `--max-align-dt 1.0` second (`0.25s` recommended for fast micro-tests `CMP-01`, `CMP-05`, `CMP-06`). Unmatched probes are reported as `unmatched_probes` instead of silently interpolated across phase boundaries.
- **Timescale rule:** Prefer `host_timescale 1.0` for all timing, trajectory, and performance tests (`CMP-01`, `CMP-05`, `CMP-06`, `CMP-07`, `CMP-13`, `CMP-14`). Whenever `0.5` is used for visual framing (e.g. `drow_g2`), `data.timescale` is already emitted by `autotest_bridge.lua:680` and comparisons must stay strictly in **game-time seconds** (`GameRules:GetGameTime()`).

### 2.3 Standard FIFO Execution Sequence (`remote_client.ps1`)
```powershell
# 1. Verify bridge health & policy (must be full or vconsole_pilot; no secrets logged)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/remote_client.ps1 `
  -BaseUrl "http://127.0.0.1:17890" -TokenFile "$env:LOCALAPPDATA\WinterCoopBridge\session.token" `
  -Action health

# 2. Acquire exclusive FIFO lease (waits if main team holds Dota 2)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/remote_client.ps1 `
  -BaseUrl "http://127.0.0.1:17890" -TokenFile "$env:LOCALAPPDATA\WinterCoopBridge\session.token" `
  -AgentId "sim-calibrator" -Purpose "cmp_suite" -TtlSec 300 -WaitSec 120 -Action lease_acquire

# 3. Run paired scenario (example: start -> trigger wc_autotest -> poll logs -> finish -> download)
#    (Uses exact existing run_start / console / logs / capture / burst / run_finish / run_download actions.)
# 4. Always release lease in finally block (`-Action lease_release`).
# 5. Run local sim trace with matching seed, roster, gift_mode, and encounter (NO Dota 2 launch):
luajit-cli.exe simulation/lua/sim_runner.lua --demo --scenario <enc> --team-preset <preset> `
  --gift-mode <all4|draft> --order-cadence 0.8 --seed <seed> --out simulation/runs/cmp_XX_sim.json

# 6. Compare quantitatively:
simulation\.venv\Scripts\python.exe simulation\python\compare_sim_vs_bridge.py `
  --bridge-dir handoff\live_runs\cmp_XX_bridge `
  --sim-trace simulation\runs\cmp_XX_sim.json `
  --perf-ref simulation\artifacts\policy_inference_benchmark_nojit.json `
  --out-json simulation\runs\cmp_XX_diff.json `
  --out-md simulation\runs\cmp_XX_diff.md
```

*(Note: Passing `--order-cadence 0.8` matches live `addon_game_mode.lua:365` `nextOrder = t + 0.8`! Run an additional `0.2` trace only when measuring the cadence-divergence delta itself.)*

---

## 3. Executable 14-Dimension Comparative Test Suite (§11)

All thresholds marked `[TRIAL_THRESHOLD]` are starting engineering tolerances to be refined after the first real `L3` calibration pass — **not** approved gameplay constants.

| ID | §11 Dimension | Bridge Scenario (`autotest_bridge.lua`) | Paired Sim Command / Driver | Key Metrics Compared | Initial Pass Threshold `[TRIAL_THRESHOLD]` | Build Scope & Notes |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`CMP-01`** | **Movement & turn-rate** (`moveSpeed`, acceleration, path curvature) | *Proposed:* `cmp_move` (hero `drow_ranger` + mobile `npc_winter_wolf`; straight 800u sprint + 180° reversal + 90° corner turn at `timescale=1.0`, probe every `0.15s`) | Micro-driver or `sim_runner.lua` with `MoveToPosition` on matching hero/wolf & `turnRateScale=1.0`, `moveSpeedScale=1.0` | Time to travel 800u, final 2D pos error, effective speed `u/s`, 180° turn delay, arc chord deviation | Pos error `≤ 60u` mean / `≤ 120u` max; effective speed delta `≤ 8%`; turn delay `≤ 0.15s` | Pkg 8c & 9. Captures C++ acceleration & turn-rate curve missing in `s2_adapter.lua:4782`. |
| **`CMP-02`** | **Navigation & obstacles** (`inner_3840` curbs, Ice Shards `point_simple_obstruction`, Treant trees, ET fallen tiles) | Reuse **`drow_g2`** (3-phase mobile wolf vs Ice Shards) + *proposed:* `cmp_nav` (`inner_3840` wall at `±1720`/`±1920`, curb `±2160`; Treant `Sprout` tree ring; ET fallen-tile gap) | Paired `drow_g2`-equivalent in `wc_runtime` + `sim_runner.lua --scenario treant` / `--scenario et` | 3-phase pass/block/restore booleans, detour path length, stuck/clamp count, `wallBlocks`/`wallModels`, `collapsedTiles` | `baselineMoveOk == wallBlockedOk == cleanEnd == postCleanupMoveOk`; detour length delta `≤ 15%`; `0` OOB escapes | `drow_g2` ready on `feat/autonomous-dota-testing`; Treant/ET share `inner_3840` profile. Visual `WGC` check mandatory on Ice Shards. |
| **`CMP-03`** | **Collisions & hull separation** (`DOTA_HULL_SIZE_*` body-blocking vs soft hull separation) | *Proposed:* `cmp_hull` (narrow 120u gap blocked by 2/3 `npc_winter_wolf`; 16 ghosts clustering to verify no point-stacking) | `wc_runtime` with `hullSeparation=true` (`s2_adapter.lua:1365,4924`), matching unit count & spawn ring | Minimum pairwise unit distance, gap pass/block boolean, time to cross vs body-blocked hero, visual overlap ratio | Min center-to-center `≥ 0.85 × (h1+h2)`; block/pass boolean agrees; max stack density delta `≤ 20%` | Pkg 8c & 9. Directly tests §2.2 ghost non-stacking & `DOTA_HULL_SIZE_REGULAR=24` / `SMALL=16` / `HUGE=48`. |
| **`CMP-04`** | **Attack & cast ranges** (`550` Vhoul, `1200` AA, melee reach, cast range bonuses) | *Proposed:* `cmp_ranges` (spawn stationary target with `SetMoveCapability` unchecked or hold-pos wolf; step hero/enemy inward from `range+150` until first attack/cast fires) | `wc_runtime` range sweep for Vhoul (`550`), Ghost (`450`), Wraith (`520`), AA (`1200`), Sven/Wolf melee, + cast-range item bonus | Exact max firing distance `d_attack`, `d_cast`, bonus delta (e.g. Aether Lens / neutral / Snowflake) | Range delta `≤ 25u` (accounting for hull radius + `attack_range_buffer`); zero firing beyond `range + hull_sum + buffer` | Ghost `450` / Wraith `520` ranged switch is **Pkg 9** (`dev/r7-pkg9-dec28`); Vhoul `550` & AA `1200` apply to both. |
| **`CMP-05`** | **Ability cast times, windups & channels** (Ogre leap/smash, ET `2.4s` echo stomp, Drow G3 `1.75s` multishot, Puck orb/jaunt) | Reuse **`et_spirits`**, **`ogre_duo`**, **`drow_full`** + *proposed:* `cmp_cast_timing` (`puck` orb → jaunt recast window, `drow_g3` cursor sweep) | `sim_runner.lua --scenario et / ogre_duo / trolls --team-preset v1_classic / v2_core` | Cast-start → impact elapsed `s`, `echoStompWindup`, `drow_g3` duration & wave count (`3`), Puck orb travel & jaunt delta | Windup/channel delta `≤ 0.12s` or `≤ 8%`; ET `echoStompWindup == 2.4s` (**Pkg 9**); Drow G3 `1.75s` non-channel, 3 waves (**Pkg 9**) | Tag Pkg 8c vs Pkg 9 explicitly! `drow_g3` requires Panorama/cursor aim (`wc_cursor` vs `h.wcDrowAim.targetPos`). |
| **`CMP-06`** | **Projectile flight speeds & trajectories** (Pinecone non-homing bounce, Ogre Frostmage slow orb, Enigma Malefice, Lich Chain Frost) | Reuse **`ogre_duo`** (`ice_projectile`) + *proposed:* `cmp_proj` (`forest` Pinecone linear dodge + bounce, `enigma` Malefice, `lich` Chain Frost) | `sim_runner.lua --scenario ogre_duo / forest / enigma / trolls` (`v3_magic_summon` for Lich) | Speed `u/s`, flight time to 600u/900u, homing flag (does endpoint track moved hero?), bounce count & miss termination | Speed delta `≤ 10%`; homing boolean exact match; Pinecone terminates on **first miss** (Pkg 9); Enigma Malefice `450` / `1.20s` (Pkg 9) | Burst capture (`interval_ms=200`, 6–8 frames) to visually confirm linear non-homing paths & bounce visibility. |
| **`CMP-07`** | **Effect & modifier durations** (Frostbite `2s`, Cold Embrace `3s`, Calling `3–10s`, Bone Chill, AA Ice Blast `5s` heal block) | *Proposed:* `cmp_durations` (trigger each debuff/zone once on isolated hero/target; poll `modifiers[].rem` every `0.15s` until removal) | `wc_runtime` modifier lifecycle traces (`OnCreated`/`OnDestroy`) | Observed active duration `s`, stack count peak, heal-block window (`5.0s`), Calling empty `3s` vs occupied `10s` (1 vs 2 heroes) | Duration delta `≤ 0.15s` (or `≤ 5%`); Calling max `10s` independent of hero count; Bone Chill DoT does not self-stack | Calling `500 -> 2000` (`+150/s` smooth, `4 -> 14` spirits) is **Pkg 9**; verify AA Ice Blast `5s` & Cold Embrace `3s`. |
| **`CMP-08`** | **Damage calculation & mitigation** (armor, MR, pure, cleave, `SetDamageFilter`, Io Empathy split) | *Proposed:* `cmp_damage` (controlled single hit of Physical / Magical / Pure against fixed armor & MR; Sven/ET Cleave; Io Tether/Empathy damage split) | `wc_runtime` `ApplyDamage` + `SetDamageFilter` unit probe | Raw vs post-mitigation HP delta, armor/MR reduction %, cleave ratio, Io redirected damage & heal share | Post-mitigation delta `≤ 2%` (or `≤ 5 HP`); Pure bypasses armor/MR; ET Cleave `45%` `[TRIAL_PARAM]` (Pkg 9) | Checks manual Patch-7052 hero KVs in `s2_adapter.lua` against real Dota 2 build-7052 armor/MR constants. |
| **`CMP-09`** | **CC & immunity behavior** (§3 all 7 bosses immune incl. slows + Ogre/Razor exceptions; §4 Mirror Copies normal CC; §5.1 Chen tame categories) | *Proposed:* `cmp_cc` (apply stun, root, silence, slow, and Chen `wc_tame` across: all 7 bosses, `ogre_frostmage` during Brute smash, occupied `razor` node, `mirror_1`, normal creep, summon) | `wc_runtime` CC + `BossImmunity.isBoss` + `pack_common.X.ordinary` probe | Exact boolean pass/fail matrix (`stunApplied`, `slowApplied`, `tameAllowed`) per target category | **100% exact boolean agreement** (0 mismatches allowed on boss immunity, Mirror normal CC, or Chen tame legality!) | **CRITICAL:** Re-test **Finding #5** (`mirror_1` tamed by Chen `wc_tame` — `winter/boss_immunity.lua:15`, `winter/pack_common.lua:28`) live on build 7052 (`IsRealHero()` check!). |
| **`CMP-10`** | **Summon behavior** (Chen flock, Lycan wolves, Enigma eidolons, Treant ents, Pudge Junior) | *Proposed:* `cmp_summons` (cast each summon ability; track count, cap, team, lifespan, Enigma attack-split vs merged no-split, Treant Sprout ent-on-cut/expire, Pudge Junior hook) | `sim_runner.lua` with `v3_magic_summon` (`chen`, `lycan`), `v2_core` (`pudge`), `enigma`, `treant` | Alive summon count, cap enforcement, slot determinism, split count, ent spawn count (`1`/tree, `0` on boss death), `PudgeJuniorAI` hook range/CD | Count/cap exact match (`0` excess); `0` ents after Treant death cleanup; merged eidolons `split==0`; Pudge Junior leash respected | Flags **Finding #3** (`winter/chen.lua:290-306` `pairs(m.flock)` slot jitter) and checks native `CreateIllusions` / `brewmaster_primal_split` gap. |
| **`CMP-11`** | **AI system decisions** (`AIDirector` pacing/waves, `HordeAI` roles/flanking, `BossAI`, `MirrorCopies`, `GreevilAI`) | Reuse **`mass_encounter`**, **`ogre_duo`**, **`et_spirits`** + *proposed:* `cmp_ai` (12–20s wolf/troll/ghost snapshot logging Director state/motif/wave, Horde role mix, Boss pattern choice) | `sim_runner.lua --order-cadence 0.8` with matching seed, `policy=baseline` (and later `lua_policy` after owner pilot approval) | Decision cadence (`0.8s`), Director state transition sequence & dwell `s`, Horde role distribution, `EVAC` transition after wave end, Mirror action mix | Cadence delta `≤ 0.05s`; `EVAC` stops spawns (**0** post-cancel waves — Finding #6); role/state distribution TVD `≤ 0.25` (stochastic tolerance) | Also tests **Finding #2** (`horde_ai.lua:470-474` hazard escape order) and **Finding #6** (`director.lua:336-350` override precedence). |
| **`CMP-12`** | **Obstacle interactions** (Pinecone / Earth Spirit / Ogre rocks / Fissure / Ice Shards) | Reuse **`drow_g2`** & **`ogre_duo`** + *proposed:* `cmp_obstacles` (ES Boulder Smash kicking golem/rock, Tiny Slam tossing Grow 3/2/1/0 golems, Ogre Fissure blocking hero, Ice Shards blocking wolf) | `wc_runtime` + `sim_runner.lua --scenario stone / ogre_duo / forest` | Post-impact rock count (`2 × aliveHeroes` after leap impact, **0** during windup), knockback distance by Grow stage (`100/75/50/25%`, Granite `×0.5` `[Э]`), collision dmg, cleanup residual `0` | Rock timing exact (`post_impact_only`); knockback delta `≤ 15%`; **0** recursive golem-chain knockback; cleanup residuals `== 0` | Tiny Slam / Granite `×0.5` `[Э]` & non-recursive rule are **Pkg 9**. Verify `point_simple_obstruction` / Fissure cleanup with `WGC` + `obstructionEnts`. |
| **`CMP-13`** | **Mass combat under Act I–III density** (`50–70` / `70–90` / `90–110` concurrent, caps `80/100/120`, wave overlap) | Extend **`mass_encounter`** with `act=1|2|3` (`wolf`, `ghost`, `trolls`) over 35–45s; **throttle probes to `1.0s` + end summary** to stay `< 1 MB` `console.log` cap! | `sim_runner.lua --scenario wolf / ghost / trolls --order-cadence 0.8` (once `density_cfg.lua` is synced into Sim Lab) | Peak & mean alive `foeCount`, `liveCap` rejections, `primarySpawned` vs `summonedSpawned`, wave overlap gap (`minOverlapGapSec=4.5`), `maxPendingSpawns=96`, orphan count at cleanup | Live count never exceeds `liveCap` (`80/100/120`); primary vs summon split tracked; mean alive delta `≤ 15%`; `0` orphans post-clear; `0` `Finding #1` deferred-spawn hangs | Requires **Pkg 9** `density_cfg.lua` (`[Э]` grid from Design Delta §1). Log `console.log` bytes vs `1 MB` cap! |
| **`CMP-14`** | **Server tick performance & Lua policy inference latency** (`jit.off()` vs live Source 2 VScript VM) | *Proposed:* `cmp_perf` (run `GetTickCount`/`os.clock` micro-bench inside `autotest_bridge` during `CMP-13` Act III `90–110` enemies; optional pure-Lua policy dry-run **only when owner-approved**) | `luajit-cli.exe simulation/lua/bench_policy_inference.lua --no-jit` (`policy_inference_benchmark_nojit.json`) + `sim_runner.lua` peak tick stats | VScript `tick_ms` (`p50/p95/max` vs `33.33 ms` 30 Hz budget), Lua `policy_us_per_call`, `collectgarbage("count")` delta (`B/call`), frame drops | Server `tick_ms_p95 < 25 ms`, `tick_ms_max < 33.33 ms`; ML AI stagger budget `< 5%` (`1.67 ms/tick`); GC delta `≤ 16 B/call` (sim baseline `0.00 B/call`) | Measures **real Source 2 JIT/interpreter overhead** vs standalone LuaJIT 2.1 `jit.off()` (`138.5–447.75 µs/call` in `policy_inference_benchmark_nojit.json`). |

---

## 4. Proposed `[WC][PROBE]` JSONL Telemetry Extension (For `wc-test-infra`)

### 4.1 Design Principles (Zero Breaking Changes)
- **Do NOT alter** existing `BuildProbe(scope)` fields (`t`, `scope`, `mode`, `phase`, `round`, `timescale`, `hero`, `arena`, `leaks`) in `winter/autotest_bridge.lua:674-684` or `DotaControl.cs:1136-1152`.
- Add an **optional** `cmp` sub-object populated **only** when `scope` starts with `"cmp_"` (so `drow_g2`, `drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, and `complex_input` output stays 100% identical and tiny).
- **1 MB `console.log` Cap Guard (`DotaControl.cs:1108`):** `FinishRun` captures at most `4 × 262,144` bytes (`1,048,576 B`). Therefore:
  - Keep each `[WC][PROBE]` line `< 2.5 KB` (`≤ 400` lines max per run).
  - Default cadence: `0.15s` for short `≤ 10s` micro-tests (`CMP-01`, `CMP-05`, `CMP-06`, `CMP-07`); `1.0s` for `CMP-13` mass combat (`35–45` lines total ≈ `< 90 KB`).
  - Omit `hero.abilities` / unmodified `hero.modifiers` lists on `cmp_mass` / `cmp_perf` scopes.

### 4.2 Exact Optional `data.cmp` Schema
```json
{
  "t": 42.150,
  "scope": "cmp_move",
  "mode": "test",
  "phase": "test_idle",
  "round": 1,
  "timescale": 1.0,
  "hero": { "name": "npc_dota_hero_drow_ranger", "pos": [620.0, 0.0, -128.0], "fwd": [1.0, 0.0, 0.0], "hp": 1800, "maxHp": 1800, "modifiers": [] },
  "arena": { "foeCount": 1, "activeEncounter": null, "activeBoss": null, "drow": null, "bossState": null },
  "leaks": { "trackedEnts": 1, "trackedFx": 0 },
  "cmp": {
    "schema_ver": 1,
    "case_id": "CMP-01",
    "addon_sha": "d58e54f",
    "seed": 42,
    "order_cadence_s": 0.8,
    "units": [
      { "id": "wolf_1", "kind": "wolf", "team": 3, "alive": true, "pos": [812.4, 0.0, -128.0], "fwd": [1.0, 0.0, 0.0], "ms": 350, "hp": 5000, "maxHp": 5000, "hull": 24, "mods": [{ "name": "modifier_stunned", "rem": 1.45, "stacks": 0 }] }
    ],
    "events": [
      { "kind": "damage", "src": "h_0", "dst": "wolf_1", "ability": "attack", "dmg_type": "physical", "raw": 120.0, "post": 96.2, "armor": 4.0, "mr": 25.0 },
      { "kind": "proj", "id": "p_1", "ability": "pinecone", "pos": [410.0, 12.0, -128.0], "speed": 650.0, "homing": false, "bounces": 2, "miss_end": false },
      { "kind": "duration", "unit": "h_0", "mod": "modifier_wc_ogre_cold_embrace", "started_t": 40.0, "ended_t": 43.0, "dur_s": 3.0 }
    ],
    "cc_checks": [
      { "id": "boss_et_stun", "target_cat": "boss", "target": "elder_titan", "cc": "stun", "expected_blocked": true, "actual_blocked": true },
      { "id": "mirror_chen_tame", "target_cat": "mirror_copy", "target": "mirror_1", "cc": "wc_tame", "expected_blocked": true, "actual_blocked": false }
    ],
    "density": {
      "act": 2,
      "live_cap": 100,
      "primary_spawned": 142,
      "summoned_spawned": 18,
      "pending_spawns": 24,
      "spawn_rejections": 3,
      "overlap_active": true,
      "wave_index": 3,
      "deferred_retries_max": 0
    },
    "ai": {
      "director_state": "RISE",
      "director_motif": "flank_pinch",
      "director_override_active": false,
      "horde_roles": { "melee": 38, "ranged": 22, "caster": 6, "captain": 2 },
      "summon_counts": { "chen_flock": 3, "eidolons": 8, "merged_eidolons": 2, "ents": 4 }
    },
    "perf": {
      "tick_ms_p50": 4.2,
      "tick_ms_p95": 11.8,
      "tick_ms_max": 16.4,
      "vscript_step_ms": 2.1,
      "policy_id": "none",
      "policy_us_per_call": 0.0,
      "gc_bytes_per_call": 0.0
    }
  }
}
```

### 4.3 Fields Already Emitted Today vs Requested Additions
| Field Group | Already in `autotest_bridge.lua`? | Action Needed by `wc-test-infra` |
| :--- | :---: | :--- |
| `t`, `scope`, `mode`, `phase`, `round`, `timescale`, `hero.{pos,fwd,hp,maxHp,modifiers,abilities}`, `arena.{foeCount,foeRoles,activeEncounter,activeBoss,drow,bossState.{et,ogre}}`, `leaks` | **YES** (lines `360-684`) | None — `compare_sim_vs_bridge.py` consumes all of these immediately! |
| `BLOCK_CHECK`, `BASELINE_MOVE`, `POST_CLEANUP_MOVE`, `HERO_STABILITY`, `CASE_DONE` console markers | **YES** (lines `835-1248`) | None — parsed automatically from `console.log` by `compare_sim_vs_bridge.py`. |
| `cmp.units`, `cmp.events`, `cmp.cc_checks`, `cmp.density`, `cmp.ai`, `cmp.perf` | **NO** (proposed) | Optional additive extension under `scope:sub(1,4) == "cmp_"`. Safe to roll out incrementally alongside Scenarios `cmp_move`..`cmp_perf`. |
| `manifest.json` `addon_sha` | **NO** (optional) | Helpful to emit in `run_start` `note` field right now (no C# edit needed!). |

---

## 5. Discrepancy Triage & Feedback Loop

When `compare_sim_vs_bridge.py` outputs a `WARN` or `FAIL`:

1. **Check `runtime_integrity` & `sha_mismatch` first:** Discard numerical comparison if `lua_error_count > 0`, `fileopen_error_count > 0`, `focus_lost == true`, or builds differ without delta annotation.
2. **Classify the root cause into one of 4 buckets:**
   - **`SIM_ADAPTER_GAP`** (e.g., manual Patch-7052 KV in `s2_adapter.lua`, turn-rate/hull model mismatch, missing native ability proxy) → calibrate `simulation/lua/s2_adapter.lua` or `map_nav.lua`, re-run `L2` + QA suite, log delta in `MECHANICS_FIDELITY_MATRIX.md`.
   - **`MAIN_GAME_DEFECT`** (e.g., Finding #5 Chen taming `mirror_1`, Finding #1 infinite spawn deferral, Finding #6 Director override suppressing `EVAC`) → escalate to Coordinator / `wc-implementer` with reproducible probe & frames; **do not** mask inside `s2_adapter.lua`.
   - **`ENGINE_VISUAL_OR_3D_ONLY`** (e.g., VPCF particle timing, CPs, VMDL animation, 3D cliff vision) → mark `L3_ONLY`, verify via `WGC` burst/contact sheet and `wc-source2`.
   - **`TEST_HARNESS_FALSE_POSITIVE`** (e.g., immobile unit, camera drift, early polling) → fix `autotest_bridge.lua` scenario and re-run through `WcDotaBridge` FIFO queue.
3. **Promotion Gate:** A mechanic in `MECHANICS_FIDELITY_MATRIX.md` may only move to `Подтверждённое соответствие реальной игре` when its paired `CMP-XX` run finishes with `runtime_integrity = PASS`, exact SHA pin recorded, quantitative metric within threshold, and (for visual/spatial cases) `WGC` frames inspected and archived.
