# Winter Coop Simulation Lab — Architecture, Feasibility & ML Stack Study

- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Experimental Branch:** `experiment/wc-simulation`
- **Base Commit SHA (Package 8c):** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (HEAD of `dev/r7-pkg8-l3fixes`, containing frozen reviewed game code `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **Isolation Guarantee:** Zero modifications to `files-mentioned-by-the-user-dota/`, main branches, `handoff/`, global agent settings, or mandatory main-game validators.

---

## 1. Winter Coop Codebase Reusability Assessment

Audit of the live Package 8c Lua codebase (`files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/`) classifies every subsystem into three execution tiers:

### Tier 1 — Runs in LuaJIT As-Is (Pure Lua Logic)
- `winter/rng.lua`: Park-Miller deterministic PRNG streams (`MOD = 2^31 - 1`).
- `winter/arena_cfg.lua`: `inner_3840` (`8×8×480`, court `±1920`, playable clamp `±1720`, curb `±2160`, cardinal rooms) math & profile definitions.
- `winter/spatial.lua`: Swept segment-circle, cubic Bezier, leash geometry.
- `winter/run.lua`, `winter/progression.lua`, `winter/economy.lua`, `winter/snowflakes.lua`, `winter/snowflakes_data.lua`: Campaign DAG, hearts/wipes/revive rules, shop economy, snowflake rules.
- `winter/encounters/events.lua`, `director_api.lua`, `registry.lua`, `boss_phase.lua`, `objects.lua`, `world_state.lua`: Event bus, encounter contracts, boss phase FSM, hazards, snapshots.
- `winter/ai/observer.lua`, `director.lua`, `horde_ai.lua`, `boss_ai.lua`, `player_profiler.lua`, `utility_ai.lua`: Core Winter Coop AI stack.

### Tier 2 — Runs in LuaJIT via Source 2 Lua API Adapter (`s2_adapter.lua`)
- **Encounter & Arena Runtime:** `winter/encounters/manager.lua`, `common.lua`, `winter/arena.lua`, `winter/bosses/cast_driver.lua`.
- **All 7 R6/R7 Normal Encounters** (`trolls`, `bears`, `stone`, `winged`, `forest`, `meepo`, `mechanical`): zero native C++ creature abilities in `npc_units_custom.txt` — all enemy abilities are Lua-driven via `SetContextThink`, `ApplyDamage`, `FindUnitsInRadius`, `AddNewModifier`, `GridNav`.
- **All 7 R6/R7 Regular Bosses** (`ogre_duo`, `enigma`, `razor`, `jakiro`, `ancient_apparition`, `treant`, `elder_titan`): zero native C++ abilities in `npc_units_custom.txt`; driven by `cast_driver.lua` + `BossPhase` + `BossAI` + Lua motion modifiers (`modifier_wc_ogre_motion.lua`, etc.).
- **Custom Hero `wc_*` Abilities:** `swordsman.lua` (`wc_dash`, `wc_dance`, `wc_steps`), `mages.lua` (`wc_orb`, `wc_jaunt`, `wc_phase`, `wc_anchor`), `hunter.lua` (`wc_toss`, `wc_track`, `modifier_wc_bh_poisons`), `pack_sven.lua` (`wc_sven_storm_bolt`), `brewmaster_cyclic.lua`, `second_lich.lua`, `pack_tech.lua`, `pack_beast.lua`.
- **Evacuation & Companions:** `evacuation.lua` + `greevil_ai.lua`, `pudge_junior_ai.lua`.

### Tier 3 — Heavily Engine-Dependent (Excluded or Proxied)
- **Native Valve C++ Abilities** (not overridden by `wc_*`): e.g. `gnoll_assassin_envenomed_weapon`, `bloodseeker_bloodrage`, `death_prophet_spirit_siphon`, `sven_warcry`, `pudge_rot`, `bounty_hunter_wind_walk`. Emulated only where strictly required via minimal KV/modifier proxies, never treated as 100% engine-identical.
- **`winter/ai/mirror_copies.lua`:** Maps `wc_*` back to native Valve spells and relies on C++ cast filters/items (planned for Phase 2 once native spell proxies exist).
- **Source 2 Visual/UI/Audio:** `wardrobe.lua`, `hall.lua` props, `old_year.lua` sequences, Panorama JS/CSS, `ParticleManager` CPs, `EmitSoundOn`, `StartGesture`. Stubbed cleanly as no-ops/counters in headless mode.

---

## 2. Why Existing `tools/smoke_mock_dota.lua` Is Insufficient for Continuous RL Simulation

`tools/smoke_mock_dota.lua` was built for unit/smoke assertions, not continuous simulation:
1. `ApplyDamage()` clamps HP to `math.max(1, hp - dmg)` (units can never die!).
2. `MoveToPosition`, `MoveToTargetToAttack`, `PerformAttack`, and `ExecuteOrderFromTable` are empty no-ops.
3. `advanceTime(dt)` only ticks `unit._thinks` and skips `modeEntity:SetContextThink` (where encounter/boss timers live).
4. `AddNewModifier` does not instantiate linked Lua modifier classes (`OnCreated`, `OnIntervalThink`, `OnDestroy`, `UpdateHorizontalMotion`, `CheckState`, `DeclareFunctions`).
5. `ProjectileManager` never flies projectiles or triggers `OnProjectileHit*` / `OnProjectileThink*`.
6. `GridNav` returns unconditional `true` everywhere, ignoring `inner_3840` geometry and obstacles.

`simulation/lua/s2_adapter.lua` + `simulation/lua/map_nav.lua` replace these stubs with a real deterministic discrete-time simulation kernel (`dt = 0.05s` sub-steps) while keeping `tools/smoke_mock_dota.lua` completely untouched.

---

## 3. Simulation & RL/MARL Ecosystem Evaluation (Winter Coop Specific)

| Candidate | Strengths | Weaknesses / Fit for Winter Coop | Decision |
| :--- | :--- | :--- | :--- |
| **LuaJIT 2.1 + Persistent Worker Pool** | Executes **real** Winter Coop Lua (`HordeAI`, `AIDirector`, `BossAI`, `trolls.lua`, `ogre_duo.lua`, `wc_*`) at native JIT speed; 1 worker process per CPU core bypasses Python GIL & isolates Lua singletons (`Encounters`, `Arena`, `GameRules`). | Requires IPC framing (solved cleanly with compact single-line JSON/CSV over stdio once per RL decision step = `0.2s–0.8s` sim time). | **ADOPTED** (Core Sim Engine) |
| **Gymnasium** | Universal single-agent RL contract (`reset(seed)`, `step(action)`, `spaces`). Enables drop-in use of SB3/CleanRL for single-agent systems (`AIDirector`, `BossAI`, Squad Commander). | Does not natively represent dynamic birth/death of `4..30` heterogeneous Horde units without fixed-slot padding. | **ADOPTED** (Wrapper Interface) |
| **PettingZoo (`ParallelEnv`)** | Clean multi-agent standard for simultaneous dynamic-population agents (`agents`, per-agent `obs`/`act`/`rew`). Ideal contract for `HordeAI` and `GreevilAI`. | Needs a compatible MARL learner (SB3 doesn't consume dynamic-population `ParallelEnv` directly). | **ADOPTED** (MARL Env Interface) |
| **PyTorch (CPU) Custom CTDE MAPPO** | CleanRL-style ~250-line MAPPO handles variable alive-unit populations natively, supports role-conditioned shared actor + centralized critic (CTDE), exact per-unit GAE, action masking, and trivial pure-Lua weight export. Zero heavyweight runtime overhead on 12-core CPU. | Requires writing & unit-testing the PPO loop ourselves (fast, transparent, auditable). | **ADOPTED** (Primary MARL Learner) |
| **Stable-Baselines3 (SB3)** | Rock-solid single-agent PPO/SAC for future `AIDirector` / `BossAI` training via our `Gymnasium` wrapper. | Poor fit for dynamic-population MARL (`HordeAI` spawns/kills units every wave). | **DEFERRED** (Phase 2 for Director/BossAI via Gymnasium env) |
| **Ray RLlib** | Scales to multi-node clusters and heterogeneous MARL. | Heavyweight daemon/memory overhead and Windows non-admin instability; unnecessary for single-workstation 12-core LuaJIT workers. | **REJECTED** for Workstation Lab |
| **ONNX Runtime + LuaJIT FFI** | Fast C++ inference in standalone engines. | **Blocked in real Dota 2 Source 2 VScript** (sandbox forbids `ffi`, DLL loading, and external processes). | **REJECTED** for Deployment |
| **Pure-Lua Weight Export (`exported_horde_policy.lua`)** | Zero dependencies, `< 0.02 ms/unit` in LuaJIT, runs directly inside Source 2 Dota 2 VScript sandbox, deterministic, trivially audited. | Practical up to ~20k–50k float parameters (more than enough for 2-layer `64×64` tactical actors). | **ADOPTED** (Deployment Target) |

---

## 4. Hybrid AI Architecture & Strict Information Isolation

Winter Coop enforces the *Alien: Isolation* architectural boundary (`docs/AI_ARCHITECTURE.md`):
- Macro systems (`AIDirector`, `Observer`) see global team telemetry (`intensity`, `teamReserve`, `crisisHeroId`).
- Individual Horde units **must only perceive local surroundings** via `Observer.localPerception(world, unit, radius=1350)`.

Our Hybrid Learned `HordeAI` respects this boundary strictly:
1. **Decentralized Actor (Execution):** Each alive enemy unit observes a 28-float vector built **exclusively** from its own state + `Observer.localPerception` (nearby heroes, nearby allies, angular crowding, wounded allies, nearby hazards, token availability) — zero global cheating.
2. **Centralized Critic (Training Only — CTDE):** During PyTorch MAPPO training, the value network receives `[local_obs (28) || global_context (8)]` (alive ratio, hero avg HP, Director intensity, token load, elapsed time) to stabilize multi-agent credit assignment, and is **discarded at export time**.
3. **Deterministic Safety Layer:** The actor selects among 9 discrete tactical intents (`ENGAGE_PRIMARY_DIRECT`, `FLANK_LEFT`, `FLANK_RIGHT`, `SWITCH_ALT_HERO`, `STANDOFF_KITE_SMART`, `ORBIT_PRESSURE`, `SUPPORT_CLUSTER`, `EVADE_HAZARD_SAFE`, `COORDINATED_HOLD_STRIKE`), which are translated into legal `HordeAI` commands clamped by `ArenaCfg.clampPointToCourt`, checked by `GridNav:IsTraversable`, gated by `HordeAI` attack tokens, and bypassed when `u.wcBusy` / stunned / rooted.

---

## 5. Known Discrepancies & Sim-to-Real Analysis

| Aspect | Headless Simulation (v1) | Real Source 2 Dota 2 | Sim-to-Real Mitigation |
| :--- | :--- | :--- | :--- |
| **Order Cadence** | Configurable `dt_decision` (`0.2s` nominal) | `addon_game_mode.lua:365` calls `shouldOrder` every `0.8s` (`1.25 Hz`) while `WorldState` caches at `0.2s` | **Domain Randomization:** randomize decision hold `0.2s–0.8s` during training + dedicated `0.8s` stress eval |
| **Unit Kinematics** | 2D velocity + configurable turn-rate angular limit + soft unit-separation push | C++ Source 2 navmesh steering, turn rates, acceleration, `DOTA_HULL_SIZE_*` body-blocking | Include turn-rate, hull separation, and speed jitter (`±15%`) in DR; keep actions macro-tactical, never micro frame-perfect dodges |
| **Attack & Cast Windups** | Modeled `AttackAnimationPoint` (`0.30–0.45s`) + `wcBusy` lock | Native animation events, cast points, backswings, cancelable orders | Enforce `wcBusy` & windup lockouts + randomize windup jitter (`±20%`) |
| **Pathfinding / Terrain Z** | Exact `inner_3840` bounds (`±1920`, curb `±2160`, outer `±4880`, cardinal rooms, dynamic obstacles) + 2D grid/slide | Full 3D navmesh with sloped ramps (`courtZ=-128..0`) and dynamic tree/cog/tile carving | All destinations go through `GridNav:IsTraversable` + `ArenaCfg.clampPointToCourt`; avoid razor-thin corridor maneuvers |
| **Hero Complexity** | 4 real `wc_*` hero kits (`swordsman`, `mages`, `hunter`, `pack_sven`) driven by 4 distinct bot playstyles | Human 4-player co-op with 18 heroes, gifts, snowflakes, items, voice comms | Train across **4 diverse bot team strategies** (`balanced`, `deathball`, `kiting_split`, `aggressive_focus`) + evaluate on held-out seeds & unseen mix |
| **Vision / Fog** | `localPerception(radius=1350)` + far-zone fallback (`>1350u` advance) | `SetFogOfWarDisabled(true)` globally, `VisionDaytimeRange=3000` | Policy uses only `localPerception` (`1350u`) with deterministic far-zone fallback, invariant to global fog changes |

---

## 6. Roadmap: Trainable Allied Heroes, Release-Rules Playthroughs & Multi-System AI (Stages 4–6)

### Stage 4 (Next Milestone — Stage E): Trainable Allied Hero Bots + 3×3 Gift Draft + Co-Evolution
1. **Shared Foundation Policy + Per-Hero Specialization (Avoid 18 Siloed Brains):**
   - **Common Tactical Core:** A shared hero encoder/policy taking canonical ego-centric observations (own HP/mana/position/status, 4-slot ability readiness + **active gift/transformation flags**, nearby allies' HP/distance/Greevil-latch state, nearby enemies/bosses/hazards, and optional **human teammate command vector** `[follow, hold, retreat, focus_target, assist_ally]`).
   - **Per-Hero Adapters / Conditioning:** Hero ID embedding + dynamic ability-mask vector updated automatically when a transforming gift mutates a spell (so the policy adapts immediately when a gift changes an ability's role/targeting).
   - **Hierarchical Decision Split:**
     - *Low-level Combat Policy (5 Hz):* movement, positioning, target selection, ability/item casting, telegraph dodging, ally saving/Greevil detaching.
     - *High-level Build & Draft Policy (Event-driven):* choosing **1 of 3 offered gifts** (before Fight 1, after Boss 1, after Boss 2 — max 2 personal gifts, prioritizing transforming gifts per KB §1.2/§1.4), choosing shop items/components/snowflakes (weighing positive effects vs defects), and deciding when to buy extra hearts.
2. **Hero Adapter Expansion (`{Sven, Drow, Io, Pudge}` -> Full 18-Hero Pool):**
   - Add targeted LuaJIT adapter hooks for `Drow Ranger` (`h.wcDrowAim.targetPos` cursor-aim action channel + Ice Shards), `Io` (`wisp_tether` link/heal-transfer proxy), and `Pudge` (`pudge_rot`/`pudge_meat_hook` + `PudgeJuniorAI`), while preserving `{Juggernaut, Puck, Bounty Hunter, Sven}` as regression fixtures.
3. **Co-Evolution & Anti-Overfitting Self-Play League:**
   - Maintain a **Policy Pool of Saved Generations** (`gen_0` scripted bots, `gen_1..K` trained heroes; `gen_0` baseline `HordeAI`, `gen_1..K` trained `HordeAI`).
   - Train heroes against mixed enemy generations AND mixed teammate compositions (**1–3 scripted/human-proxy teammates + 1–3 learned bots**) so bots cooperate naturally with human players and never overfit to a single co-trained partner.
   - **Strict Fairness Constraint:** Hero bots observe ONLY information legally available to human players (no future RNG, no hidden safe-room ID, no invisible cooldown cheats).

### Stage 5 (Stage F): Full 3-Act Release-Rules Playthrough & Continuity Harness
- Wire all remaining normal encounters (`bears`, `stone`, `winged`, `forest`, `meepo`, `mechanical`, `wolf`, `ghost`) and all 7 regular bosses (`enigma`, `razor`, `jakiro`, `ancient_apparition`, `treant`, `elder_titan` with `et_tile_*` GridNav bridge).
- Strictly enforce **release rules** (zero test-mode relaxations): Level 1 start, normal starting gold, 3×3 gift drafts (max 2 personal), component-only shop, snowflakes + defects, normal Scepter/Shard acquisition, no post-normal-fight auto-heal/frozen CDs, individual hearts (`max 3`, `4s` revive without CD reset, 1st wipe emergency rescue vs 2nd wipe defeat), 7 Rest NPCs, Evacuation + 16 Greevils (`GreevilAI`), 6-pair Duel Tournament (`duels.lua`), and Final Boss (`MirrorCopies`).
- Save reproducible bug packets (`seed`, `team`, `hero_state`, `code_sha`, `model_version`, `events`, `trace.json`) for every confirmed softlock/economy/progression bug; separate confirmed issues from Source 2 discrepancies before reporting to the main team.

### Stage 6 (Stages G–H): Multi-System AI Expansion & Controlled Source 2 Transfer
- **Mirror Copies (`mirror_copies.lua`):** Imitation Learning (Behavioral Cloning / GAIL / style-fidelity RL) trained on `PlayerProfiler` & learned-hero trajectories (optimizing behavioral fidelity, never superhuman winrate).
- **AI Director (`director.lua`):** Single-agent Gymnasium + PPO/SB3 optimizing pacing curve adherence, motif diversity, tension-recovery arcs, and fairness guards.
- **BossAI, GreevilAI & PudgeJuniorAI:** Hybrid tactical training preserving boss telegraphs/identity and Greevil rules.
- **Source 2 Transfer (Only After Owner Approval):** Pure-Lua exported policies (`exported_*_policy.lua`, zero Python/FFI/external services, `< 0.05 ms/unit`, automatic safe fallback to algorithmic AI) behind a feature flag for owner-led `L3_ENGINE_TECH` and `L4_AUTHOR_PLAYTEST` verification.
