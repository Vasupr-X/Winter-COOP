# Deep 18-Hero Action-Space Audit & Package 9 Density/Adapter Sync (`HERO_ACTION_SPACE_AUDIT.md`)

- **Track:** P2-B (Priorities 4 & 5 — Package 9 Runtime/Density Adapter Sync + 18-Hero Action-Space Audit)
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Audit Script:** [`simulation/lua/audit_18_heroes_actions.lua`](../lua/audit_18_heroes_actions.lua)
- **Machine-Readable Artifact:** [`simulation/artifacts/hero_action_audit_18.json`](../artifacts/hero_action_audit_18.json)
- **Run Command:**
  ```powershell
  C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\audit_18_heroes_actions.lua
  ```
- **Observed Result:** `PASS | heroes=18/18 | runtime_errors=0 | failures=0`

---

## 1. Root Causes Discovered & Fixed

### 1.1 `DOTA_ABILITY_BEHAVIOR_*` Bit Overlap (`s2_adapter.lua`)
- **Root cause:** Previously `dotaEnums` auto-assigned `1000 + idx` to every missing enum, including `DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE`, `VECTOR_TARGETING`, `DIRECTIONAL`, `IMMEDIATE`, `AURA`, `ATTACK`, etc. Values like `1000 + idx` overlapped low behavior bits (`2 = PASSIVE`, `4 = NO_TARGET`, `16 = POINT`, `512 = TOGGLE`), breaking `wc_reverse_hook:IsPassive()` and ability categorization.
- **Fix:** Assigned explicit non-overlapping power-of-2 bit constants (`1024`..`16777216`, with `DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE = 16777216 = 2^24`).
- **Verification:** `behavior_enum_check: PASS (enums=21, overlaps=0, ALT_CASTABLE=16777216, wc_reverse_hook:IsPassive=false)`.

### 1.2 Puck Illusory Orb -> Ethereal Jaunt (`winter/mages.lua` + `s2_adapter.lua` + `hero_policy_bridge.lua`)
- **Three independent root causes found:**
  1. **Winter Coop source bug (flagged for Track P2-A / main team — NOT edited in `winter/`):** `winter/mages.lua:204-242,536` only calls `wc_jaunt:SetActivated(m.orb ~= nil)` inside `P.sync()`, never when `wc_orb` launches `m.orb` or when `m.orb` ends/expires. Because `P.sync()` runs before casting, `wc_jaunt` remained deactivated (`IsActivated() == false`) and uncastable during orb flight.
  2. **Missing native proxy:** `s2_adapter.lua` had no `NATIVE_ABILITY_PROXIES` for `puck_illusory_orb` or `puck_ethereal_jaunt`.
  3. **Bridge shadowing & blind recast:** `hero_policy_bridge.lua` checked `wc_phase` unconditionally before `wc_jaunt`, only invoked `_castUtilityDefense` in scripted mode below `65%` HP, and had no hazard check on the orb's landing position.
- **Fixes applied:**
  - `s2_adapter.lua`: Added native `puck_illusory_orb` + `puck_ethereal_jaunt` proxies (linear projectile, flying orb tick, AoE damage, `FindClearSpaceForUnit` displacement, `ProjectileDodge`, activation sync) and explicitly labeled `[SIM_SHIM_FOR_WINTER_BUG]` syncing `wc_jaunt:SetActivated(...)` with live `m.orb`.
  - `hero_policy_bridge.lua`: Added `Bridge:evaluatePuckJaunt(runtime, pid, h, meta)` with **hard hostile-hazard guard (`hazard_at_orb`)**, tactical triggers (`escape_hazard`, `escape_burst`, `kite_reposition`, `flank_reposition`, `safe_end_of_flight`), and `0.9s` ping-pong hysteresis throttle.
- **Dedicated Scenario Suite Results (measured via `ExecuteOrderFromTable`):**
  | Case | Mode | Orb / Jaunt | Activated During Flight | Should Jaunt | Reason | Displacement | Result |
  | :--- | :--- | :--- | :---: | :---: | :--- | :---: | :---: |
  | A (safe escape) | `all4` | `wc_orb` / `wc_jaunt` | `true` | `true` | `escape_hazard` | `520.0u` | **PASS** |
  | B (hazard at orb) | `all4` | `wc_orb` / `wc_jaunt` | `true` | `false` | `hazard_at_orb` | `0.0u` | **PASS** |
  | A (safe escape) | `draft` | `puck_illusory_orb` / `puck_ethereal_jaunt` | `true` | `true` | `escape_hazard` | `520.0u` | **PASS** |
  | B (hazard at orb) | `draft` | `puck_illusory_orb` / `puck_ethereal_jaunt` | `true` | `false` | `hazard_at_orb` | `0.0u` | **PASS** |

### 1.3 Chen Tame Guard (`BossImmunity.isTameableByChen` fail-closed)
- `s2_adapter.lua` (`chen_holy_persuasion`) and `hero_policy_bridge.lua` (`isChenTameableEnemy`) now check `BossImmunity.isTameableByChen` with a fail-closed fallback rejecting bosses, captains, heroes, mirror copies, and unknown unit classes, refunding cooldown/mana on illegal explicit targets and never spawning free fallback creeps.
- **Result:** `chen_guard_check: PASS` — 8/8 illegal target attempts rejected (`boss`, `captain`, `mirror`, `hero` on both `chen_holy_persuasion` and `wc_tame`), ordinary `npc_winter_wolf` tamed (`true`).

### 1.4 Active & Consumable Item Execution (15/15 PASS)
Added full `ITEM_DATA` metadata, real modifiers, cooldowns, mana costs, charges, consumption/removal, Magic Wand charge gain, blink damage lock (`3.0s`), and flask/clarity break on hero/boss damage in `s2_adapter.lua`, wired tactically into `HeroPolicyBridge:tryUseTacticalItem` (strictly situational; zero raw-cast reward):
- `item_black_king_bar`, `item_force_staff`, `item_blink`, `item_shivas_guard`, `item_orchid`, `item_rod_of_atos`, `item_glimmer_cape`, `item_mekansm`, `item_ghost`, `item_magic_wand`, `item_flask`, `item_clarity`, `item_phase_boots`, `item_dark_carnival_health_potion`, `item_dark_carnival_mana_potion`.
- **Boss immunity alignment observed:** Track P2-A's `winter/boss_immunity.lua` blocks movement/attack slows (including `modifier_shivas_guard_blast`), Orchid silence, and Atos root on raid bosses while Shiva's AoE magical damage still hits both creeps and bosses and slows creeps.

### 1.5 Additional Fixes Found During Audit
- `s2_adapter.lua`: Added `SetOwner`, `_playerId`, and `h._lycanWolves` tracking in `lycan_summon_wolves` proxy so summoned wolves are controllable and match `winter/second_lycan.lua:17`.
- `s2_adapter.lua`: Added `u:SetParent`, `u:GetMoveParent`, and `u:SetLocalOrigin` stubs fixing `winter/pack_beast.lua:121` cleanup error on Primal Beast.
- `s2_adapter.lua`: Added native proxies for `wisp_spirits`/`wisp_spirits_in`/`wisp_spirits_out`, `brewmaster_drunken_brawler` stance cycling, and `earth_spirit_stone_caller` remnant spawning.
- `hero_policy_bridge.lua`: Added `isPassive()` + `isActivated()` checks in `findAbilityReady`; live Drow G3 `h.wcDrowAim.targetPos` tracking on `modifier_wc_drow_slide`; `earth_spirit_stone_caller` (`2.0s` throttle); Brewmaster Package 6 cyclic R (`wc_brew_earth_boulder` / `fire_fury` / `storm_tornado` / `void_pull`) + stance cycling; Batrider `wc_lasso_release`; Wisp spirits in/out toggling; Chen & Lycan summon micro-orders (`Bridge:microSummons`).

---

## 2. Backwards Compatibility (`OBS_DIM` / `OBS_DIM_V3` / `ACT_DIM`)
- `OBS_DIM = 44` (Gen-1/Gen-2): **PASS** (`built_v1_len = 44`)
- `OBS_DIM_V3 = 55` (Gen-3 lossless 18-hero identity): **PASS** (`built_v3_len = 55`)
- `ACT_DIM = 10`: **PASS**

---

## 3. 18/18 Hero Full Action-Space Audit Matrix (Focus Heroes Highlighted)

All 18 heroes passed with `runtime_errors = 0`, valid CD rejection (`cd_reject_ok = true`), and valid OOM rejection (`oom_reject_ok = true`) under `mode = "scripted", useBridgeScripted = true` (6.0s combat, 3x 12000 HP foes, `item_shivas_guard` equipped, `all4` gifts).

| Hero | Status | Categories Present | Casts | Damage | Max Disp | Key Observed Mechanics / Casts |
| :--- | :---: | :--- | :---: | :---: | :---: | :--- |
| **puck** | PASS | active_item, attack, gift_mechanic, no_target, point, recast | 10 | 8621 | 1620.5u | `wc_orb:1`, `wc_jaunt:2`, `wc_anchor:1`, `item_shivas_guard:1` |
| **drow_ranger** | PASS | active_item, attack, autocast, gift_mechanic, passive, point, unit | 29 | 9750 | 248.0u | `drow_ranger_frost_arrows:14`, `drow_ranger_wave_of_silence:1`, `wc_drow_slide_multishot:1`, `drow_slide_aim_ok=true` |
| **earth_spirit** | PASS | active_item, attack, charge, gift_mechanic, no_target, point, unit | 25 | 12610 | 597.8u | `earth_spirit_stone_caller:3`, `wc_rolling:2`, `wc_gripstone:1`, `earth_spirit_boulder_smash:1`, `earth_spirit_magnetize:1` |
| **chen** | PASS | active_item, attack, gift_mechanic, no_target, summon_micro, unit | 21 | 6925 | 334.8u | `wc_pen:1`, `wc_tame:1`, `wc_favor:1`, `chen_hand_of_god:1`, `summon_micro_ok=true` |
| **lycan** | PASS | active_item, attack, autocast, gift_mechanic, no_target, passive, summon_micro, unit | 16 | 8619 | 1055.1u | `lycan_summon_wolves:1`, `lycan_howl:1`, `wc_lycan_pounce:1`, `summon_micro_ok=true` |
| **wisp** | PASS | active_item, attack, gift_mechanic, no_target, point, toggle, unit | 18 | 8628 | 458.5u | `wc_link:2`, `wc_rotate:1`, `wisp_overcharge:1` |
| **brewmaster** | PASS | active_item, attack, gift_mechanic, no_target, point, unit | 16 | 9818 | 762.3u | `wc_clap:1`, `brewmaster_cinder_brew:1`, `wc_brew_earth_boulder:1` (Pkg 6 cyclic R) |
| **batrider** | PASS | active_item, attack, gift_mechanic, no_target, point, toggle, unit | 16 | 8867 | 0.0u | `batrider_sticky_napalm:1`, `wc_airraid:1`, `wc_fire:1` |
| **techies** | PASS | active_item, attack, gift_mechanic, no_target, passive, point, unit | 12 | 10442 | 2312.5u | `techies_land_mines:1`, `wc_techies_reactive_tazer:1`, `wc_techies_suicide:1` |
| sven | PASS | active_item, attack, gift_mechanic, no_target, passive, unit | 19 | 7802 | 1172.0u | `wc_sven_storm_bolt`, `sven_warcry` |
| pudge | PASS | active_item, alt_cast, attack, gift_mechanic, no_target, point, toggle, unit | 12 | 6538 | 1036.0u | `wc_reverse_hook` (`IsPassive=false`), `pudge_rot` |
| juggernaut | PASS | active_item, attack, gift_mechanic, no_target, passive, point, unit | 19 | 10774 | 944.0u | `wc_dash`, `wc_steps` |
| bounty_hunter | PASS | active_item, attack, autocast, gift_mechanic, no_target, passive, unit | 27 | 11600 | 797.0u | `wc_toss`, `bounty_hunter_jinada`, `bounty_hunter_wind_walk` |
| lich | PASS | active_item, attack, gift_mechanic, unit, vector | 17 | 9234 | 1627.0u | `wc_snow`, `wc_orbit`, `wc_jump` |
| templar_assassin | PASS | active_item, attack, no_target, passive, point | 21 | 10246 | 212.0u | `templar_assassin_meld`, `templar_assassin_psionic_trap`, `templar_assassin_refraction` |
| faceless_void | PASS | active_item, attack, gift_mechanic, no_target, passive, point | 16 | 7436 | 1329.0u | `faceless_void_time_walk`, `wc_zone` |
| primal_beast | PASS | active_item, attack, gift_mechanic, no_target, passive, point, unit | 14 | 8236 | 757.0u | `primal_beast_uproar`, `wc_primal_beast_trample`, `wc_primal_beast_rock_throw` |
| silencer | PASS | active_item, attack, autocast, gift_mechanic, no_target, point, toggle, unit | 16 | 13373 | 278.0u | `silencer_curse_of_the_silent`, `silencer_last_word`, `silencer_global_silence` |

*(Note: `casts` in each team run includes allied hero casts across the 4-hero squad spawned with that hero; full per-hero ability lists & masks are saved in `simulation/artifacts/hero_action_audit_18.json`.)*

---

## 4. Package 9 Density Integration (`density_cfg.lua`), 9 Encounters & 8 Bosses

`wc_runtime.lua` directly requires `winter.encounters.density_cfg`, propagates `act = 1 | 2 | 3` into `runState.act` and `manager.world:setAct(...)`, exposes `densityMode = "pkg9" | "legacy"` (default `"pkg9"`) for paired-seed A/B experiments, and exports viewer telemetry helpers (`getDensityTelemetry`, `getHeroTelemetry`, `getEnemyTelemetry`, `getDirectorTelemetry`, `getProjectileTelemetry`, `getViewerFrameTelemetry`).

### 4.1 Normal Encounters (Act I, `densityMode = "pkg9"`, `liveCap = 80`, `errs = 0`)
| Encounter | `primarySpawned` | `summonedSpawned` | `peakLiveEnemies` | `liveCap` | `runtime_errors` |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `wolf` | 75 | 0 | 62 | 80 | 0 |
| `ghost` | 91 | 0 | 64 | 80 | 0 |
| `trolls` | 73 | 0 | 61 | 80 | 0 |
| `forest` | 91 | 0 | 71 | 80 | 0 |
| `bears` | 81 | 0 | 74 | 80 | 0 |
| `mechanical` | 91 | 0 | 73 | 80 | 0 |
| `stone` | 61 | 4 | 53 | 80 | 0 |
| `winged` | 88 | 0 | 77 | 80 | 0 |
| `meepo` | 78 | 0 | 72 | 80 | 0 |

### 4.2 Boss Encounters (Act II, `densityMode = "pkg9"`, `errs = 0`)
All 7 regular bosses (`ogre_duo`, `treant`, `boss_elder_titan`, `boss_ancient_apparition`, `boss_jakiro`, `boss_enigma`, `boss_razor`) plus `boss_mirror_copies` ran with **0 runtime errors**.

### 4.3 Paired-Seed Density A/B (`trolls`, seed `777`, 25s window)
| Profile | `densityMode` | `liveCap` | `maxPendingSpawns` | `overlappingWaves` | `primarySpawned` | `peakLiveEnemies` | `errs` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `act1_legacy` | `legacy` | 64 | 32 | `false` | 77 | 60 | 0 |
| `act1_pkg9` | `pkg9` | 80 | 96 | `true` | 88 | 76 | 0 |
| `act2_pkg9` | `pkg9` | 100 | 96 | `true` | 130 | 94 | 0 |
| `act3_pkg9` | `pkg9` | 120 | 96 | `true` | 128 | 100 | 0 |

---

## 5. Known Gaps / Unverified Items Flagged for Main Team & L3
1. **`winter/mages.lua:204-242,536` (BUG — Source Patch Recommended):** `wc_orb` never calls `wc_jaunt:SetActivated(true)` on orb launch, nor `SetActivated(false)` on orb end. Simulator uses an explicit `[SIM_SHIM_FOR_WINTER_BUG]` until main team patches `winter/mages.lua`.
2. **Engine-level item fidelity (`L3_ENGINE_TECH`):** `s2_adapter.lua` item proxies (`ITEM_PROXIES`) approximate Dota 2 C++ item timings/values (e.g. instant clamped Force Staff push instead of 0.5s motion controller, simplified Glimmer barrier). Live Dota 2 parity requires `WcDotaBridge` / L3 validation.
3. **Hero-specific remaining edge mechanics:** `techies_sticky_bomb` (`wc_techies_sticky_bomb` is passive auto-attack replacement), `wc_lasso_release` timing optimization (currently releases immediately if ready), and `brewmaster_cyclic` multi-step cycling (Earth -> Fire -> Storm -> Void) were verified on first step (`wc_brew_earth_boulder`); full 4-step sequence under live cooldowns can be expanded in Stage 10+ QA.
4. **Tier status:** `L1_STATIC`/`L2_MOCK_LUA` verified via `audit_18_heroes_actions.lua` and `tools/run_validators.ps1`; `L3_ENGINE_TECH` and `L4_AUTHOR_PLAYTEST` remain `NOT RUN`.
