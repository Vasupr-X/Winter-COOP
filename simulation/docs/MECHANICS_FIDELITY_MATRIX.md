# Winter Coop Mechanics Fidelity Matrix (§11)

**Last Updated:** 2026-12-29  
**Frozen Pkg8c Control Baseline:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (tag `sim-lab/pkg8c-baseline-stage9` -> `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`)  
**Synced Package 9 Main-Game Base:** `origin/dev/r7-pkg9-dec28` (`d58e54fd551673092050b484c015ebe914bcceda`, reviewed `40f4d4be6e7242888fafab662f392169ef041efc`) — **synced into `experiment/wc-simulation`** (Finding #5 Chen Mirror tame fixed in `experiment/wc-simulation` and staged in `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`, pending main-team merge; CPU reference `simulation/artifacts/policy_inference_benchmark_pkg9.json`)  
**Paired Comparative Protocol:** [`WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`](WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md)  
**Detailed Sim Registry & Bugs:** [`CONFORMANCE_AND_GAPS.md`](CONFORMANCE_AND_GAPS.md), [`CONFIRMED_GAME_FINDINGS.md`](CONFIRMED_GAME_FINDINGS.md)

> **Strict Epistemic Honesty Rule:** Passing headless LuaJIT (`L2_MOCK_LUA`), passing 17/17 QA tests, or matching PyTorch tensors (`< 1e-5`) **NEVER** counts as `Подтверждённое соответствие реальной игре`. That bucket is reserved strictly for facts **actually observed in live Source 2 Dota 2 (`L3_ENGINE_TECH`)** and verified against the corresponding paired test. Currently, **zero** simulation-vs-Source2 gameplay parity claims are promoted to that bucket because **zero paired `WcDotaBridge` comparative runs (`CMP-01`..`CMP-14`) have executed yet**.

---

## 1. Summary Distribution (Exact 5 Categories Mandated by §11)

| Category | Meaning | Current Count (Rows Below) | Promotion Requirement |
| :--- | :--- | ---: | :--- |
| **`Подтверждённое соответствие реальной игре`** | Directly observed & proven in real Source 2 Dota 2 build 7052 (`L3_ENGINE_TECH`) | **6** *(bridge/engine facts ONLY; 0 sim-vs-engine gameplay pairs yet)* | Completed paired `CMP-XX` run via `WcDotaBridge`, `lua_errors=0`, `fileopen_errors=0`, SHA-pinned, `WGC` frames inspected where spatial/visual. |
| **`Достаточно точное приближение`** | Pure-Lua shared modules executed verbatim or near-verbatim in LuaJIT (`ORIG`) with negligible engine-layer dependency | **20** | Execute relevant `CMP-XX` sanity check after Package 9 sync to confirm live VM parity. |
| **`Существенное приближение`** | Real Winter Coop logic executed through `s2_adapter.lua` / `map_nav.lua` / native ability proxies where C++ Source 2 physics, KVs, or timers differ materially | **27** | Quantify delta via `compare_sim_vs_bridge.py` (`CMP-01..14`) and calibrate adapter parameters before promoting. |
| **`Отсутствующая механика`** | Not simulated in headless Lab (simplified away or engine-only presentation/asset layer) | **11** | Either implement adapter support OR mark permanently `L3_ONLY` / owner `L4`. |
| **`Известное расхождение`** | Confirmed behavioral, timing, data, or real-code divergence already identified in audit/testing | **16** | Fix in `s2_adapter.lua` (if sim bug) or main-team `winter/` (if confirmed game bug) + re-run `CMP-XX`. |

*(Total classified entries: 80 rows. Every row explicitly notes whether it reflects Pkg 8c baseline vs pending Pkg 9 delta.)*

---

## 2. Category 1 — `Подтверждённое соответствие реальной игре`

> **Note:** As of 2026-12-28, ONLY low-level engine/bridge facts measured on the owner's PC (`docs/PROJECT_STATE.md` §3, Dota 2 build 7052) qualify. **No** Winter Coop combat/AI/hero mechanic has completed a paired Sim-vs-Source2 `WcDotaBridge` comparison yet.

| ID | Fact / Behavior | Source / Date | Evidence (`L3_ENGINE_TECH`) | Scope Caveat |
| :--- | :--- | :--- | :--- | :--- |
| `CF-01` | `WGC` (`Windows.Graphics.Capture`) captures crisp `1280×720` JPEGs of `dota2.exe` | 28.12.2026, build 7052 | `before.jpg`, `second-4.jpg`, `second-8.jpg`, `second-14.jpg`, `second-36.jpg`, `pilot-view.jpg` inspected visually | Capture layer only; gameplay pilot `drow_g2` itself was `FAIL` (false positive). |
| `CF-02` | VConsole2 TCP `29000` uses binary `AINF 00 D4 / CMND` (plaintext ignored) with ACK in `console.log` | 28.12.2026, build 7052 | Verified via SSH-over-Tailscale loopback tunnel (`docs/PROJECT_STATE.md` §3) | Direct incoming TCP `17890` timed out; loopback SSH tunnel required. |
| `CF-03` | Console command `jpeg` is unsupported in Dota 2 build 7052 | 28.12.2026, build 7052 | Engine returned `Unknown command: jpeg` | Do not use `dota_jpeg` capture tier. |
| `CF-04` | `hall.lua:908` lobby gate guard teleports heroes with `y > gateGuardY` back to `[0, -4120, 4]` | 28.12.2026, build 7052 | Confirmed during Pilot 1 (`drow_g2`) failure triage | Test scenarios must switch to `phase = "test_idle"` & `H.open = true`. |
| `CF-05` | `npc_winter_dummy` carries `DOTA_UNIT_CAP_MOVE_NONE` (order 31 move rejected) | 28.12.2026, build 7052 | Confirmed during Pilot 1 (`drow_g2`) failure triage | Never use dummy for path-blocking checks; use mobile `npc_winter_wolf`. |
| `CF-06` | `drow_g2` Ice Shards wall created `16/16` wall models by `t = 165.7s` (after failing `+0.4s` early poll) | 28.12.2026, build 7052 | `wallModels=0` at `+0.4s`, `16/16` at `t=165.7` | Spawn confirmed only; path blocking & visual quality **NOT yet accepted** (Pilot 1 re-run blocking). |

---

## 3. Category 2 — `Достаточно точное приближение`

Pure-Lua shared Winter Coop modules reused verbatim (`ORIG`, zero code edits) or with pure mathematical contracts. Low engine-API coupling; still awaiting first paired `CMP-XX` confirmation on build 7052.

| ID | System / Module | File(s) | Sim Status | Planned `CMP` Verification |
| :--- | :--- | :--- | :--- | :--- |
| `AP-01` | Seeded PRNG | `winter/rng.lua` | `ORIG` (exact pure Lua) | `CMP-11` (note L3 uses engine RNG paths where scripts omit `RNG`) |
| `AP-02` | Arena dimensions & curb profile (`inner_3840`) | `winter/arena_cfg.lua` | `ORIG` (`±1920`, curb `±2160`, limit `±1720`, 8×8 `480u` tiles) | `CMP-02` |
| `AP-03` | Spatial geometry helpers | `winter/spatial.lua` | `ORIG` (pure Lua 2D vector/grid math) | `CMP-02` |
| `AP-04` | Wave density & Act I–III budgets (`density_cfg.lua`) | `winter/encounters/density_cfg.lua` *(Pkg 9 only — pending import!)* | Zero-engine-API pure Lua verified in `setfenv(fn, {})` on `dev/r7-pkg9-dec28`; **not yet imported into `wc-simulation`** | `CMP-13` (post-Pkg 9 sync) |
| `AP-05` | Boss immunity predicates | `winter/boss_immunity.lua` | `ORIG` (all 7 regular bosses immune; note Finding #5 on `INCLUDE_MIRROR_COPIES=false` in Category 5!) | `CMP-09` |
| `AP-06` | Economy formulas, recipes & 20 `COMPONENTS` | `winter/economy.lua`, `winter/progression.lua` | `ORIG + ADAPT` (15-slot inventory & auto-combines wired in `s2_adapter.lua`) | `CMP-08` (indirect stats check) |
| `AP-07` | Snowflakes pool, defects & passive amp | `winter/snowflakes.lua`, `winter/snowflakes_data.lua`, `winter/modifier_wc_snowflakes.lua` | `ORIG + ADAPT` | `CMP-08` / economy sanity |
| `AP-08` | Personal & common gift registries + 3×3 draft rules | `winter/gifts.lua`, `winter/common_gifts.lua`, `simulation/lua/gift_draft.lua` | `ORIG + ADAPT` (max 2 personal / 3 total, transforming priority) | `CMP-05` (hero gifts) |
| `AP-09` | Run state, hearts (`3`), 4s revive & 2-wipe defeat | `winter/run.lua` | `ORIG` (enforced in `--release-campaign` / `--full-campaign`) | Deferred (campaign L3) |
| `AP-10` | Rest NPCs (Oracle, Mephistopheles, Yaykin, Master) | `winter/npcs.lua`, `winter/npc_modifiers.lua` | `ORIG + ADAPT` (`rest_economy_driver.lua`) | Deferred (campaign L3) |
| `AP-11` | `WorldState`, `Observer`, `Director` logic | `winter/encounters/world_state.lua`, `winter/ai/observer.lua`, `winter/ai/director.lua` | `ORIG + ADAPT` (caveat: Finding #6 override precedence in Cat 5) | `CMP-11`, `CMP-13` |
| `AP-12` | `HordeAI` role/flanking logic | `winter/ai/horde_ai.lua` | `ORIG + ADAPT` (caveats: `0.2s` vs `0.8s` cadence & Finding #2 in Cat 5) | `CMP-11` |
| `AP-13` | `BossAI` & `PlayerProfiler` | `winter/ai/boss_ai.lua`, `winter/ai/player_profiler.lua` | `ORIG + ADAPT` | `CMP-11` |
| `AP-14` | `MirrorCopies` orchestration & anti-exploit logic | `winter/ai/mirror_copies.lua` | `ORIG` (Pkg 8c pinned; Pkg 9 stash/dropped-item scan pending sync; Finding #5 in Cat 5!) | `CMP-09`, `CMP-11` |
| `AP-15` | `GreevilAI`, `OldYear`, `Evacuation` logic | `winter/ai/greevil_ai.lua`, `winter/old_year.lua`, `winter/evacuation.lua` | `ORIG + ADAPT` (caveat: Finding #4 `Evac.setHooks` in Cat 5) | `CMP-11` |
| `AP-16` | `PudgeJuniorAI` utility decision logic | `winter/ai/pudge_junior_ai.lua` | `ORIG` (optimized CMA-ES weights live only in `exported_pudge_junior_weights.lua`, not main addon) | `CMP-10` |
| `AP-17` | Act II 3-round Duel Tournament (`1v2+3v4`, etc.) | `winter/duels.lua` | `ORIG` (lethal kills & rounds execute end-to-end) | Deferred (campaign L3) |
| `AP-18` | Encounter Manager, Events, Objects, Registry, BossPhase | `winter/encounters/{manager,events,objects,registry,boss_phase,common}.lua` | `ORIG + ADAPT` (`find` filters wired in `s2_adapter.lua`) | `CMP-11`, `CMP-13` |
| `AP-19` | Pure-Lua exported ML policies (10 modules) | `simulation/lua/exported_*_policy*.lua` | Verified `< 1e-5` vs PyTorch, `200/200` argmax, `0` forbidden tokens, `0.00 B/call` GC (`jit.off()`) — **NOT enabled in main addon** | `CMP-14` (owner-gated only) |
| `AP-20` | Diagnostic tracing ledger | `winter/trace.lua` | `ORIG` (entity/particle tracking) | `CMP-02` (`leaks`) |

---

## 4. Category 3 — `Существенное приближение`

Executed live in LuaJIT via `s2_adapter.lua` / `map_nav.lua`, but materially simplified relative to C++ Source 2 Dota 2. All items require `CMP-XX` calibration.

| ID | Subsystem / Mechanic | Current Sim Implementation | Key Approximation vs Real Source 2 | Planned `CMP` |
| :--- | :--- | :--- | :--- | :--- |
| `SA-01` | 2D navigation vs 3D Source 2 NavMesh | `simulation/lua/map_nav.lua` (coarse BFS + wall slide) | Linear ramp Z (`-128..0`), no full C++ navmesh polygon triangulation or edge-case cornering | `CMP-02` |
| `SA-02` | Unit movement, acceleration & turn-rate | `s2_adapter.lua:4129-4134, 4782` (`0.05s` sub-tick) | Constant linear move + clamped angular step; no C++ acceleration/deceleration curve or server tick jitter | `CMP-01` |
| `SA-03` | Unit collisions & body-blocking | `s2_adapter.lua:1329-1335, 4924` (`stepHullSeparation`) | Soft radial push separation instead of C++ `DOTA_HULL_SIZE_*` solid body-blocking & path rerouting around units | `CMP-03` |
| `SA-04` | Auto-attack FSM, projectiles & damage pipeline | `s2_adapter.lua` (`AttackRate`, `TrackingProjectile`, armor/MR/pure, `SetDamageFilter`) | Simplified attack backswing/buffer; manual Patch-7052 armor/MR/hero stat constants (`UNVERIFIED_L3`) | `CMP-04`, `CMP-06`, `CMP-08` |
| `SA-05` | Lua modifier lifecycle, auras & motion controllers | `s2_adapter.lua` (`OnCreated`/`OnIntervalThink`/`OnDestroy`, `LUA_MODIFIER_MOTION_*`) | Auras polled in Lua think ticks; native C++ Valve buff/debuff modifiers (`sven_warcry`, `bounty_hunter_wind_walk`, etc.) minimal stubs | `CMP-07`, `CMP-09` |
| `SA-06` | Active shop items (BKB, Force Staff, Shiva's, etc.) | `s2_adapter.lua` + `rest_economy_driver.lua` | Stats/recipes accurate; exact C++ active-item cast semantics simplified (`SIMPL`) | `CMP-08` |
| `SA-07` | Upgraded native ability Lua proxies (non-placeholder) | `s2_adapter.lua` (`lich_chain_frost`, `earth_spirit_rolling_boulder`, `faceless_void_chronosphere`, `techies_land_mines`, `templar_assassin_psionic_trap`, `chen_holy_persuasion`, `primal_beast_uproar`) | Hand-authored Lua approximations instead of Valve C++ spell code (damage timing, bounce radius, trap arm delay, aura ticks) | `CMP-05`, `CMP-06`, `CMP-07`, `CMP-10` |
| `SA-08` | Encounter: **Wolf Pack** (`wolf`) | `winter/combat.lua` (`ORIG + ADAPT`, Pkg 8c) | Pending Pkg 9 sync (always-on Alpha melee aura, Vhoul `550` / kite `250->350`, reusable Bloodrage, Blood Rite anti-stack) | `CMP-04`, `CMP-11`, `CMP-13` |
| `SA-09` | Encounter: **Winter Ghosts** (`ghost`) | `winter/combat.lua` (`ORIG + ADAPT`, Pkg 8c) | Pending Pkg 9 sync (Ghost `450` / Wraith `520` ranged, Calling `500->2000` smooth `+150/s`, `4->14` spirits, `3–10s`) | `CMP-03`, `CMP-04`, `CMP-07`, `CMP-13` |
| `SA-10` | Encounter: **Trolls** (`trolls`) | `winter/encounters/trolls.lua` (`ORIG + ADAPT`, Pkg 8c) | Pending Pkg 9 sync (net survives caster death, Thief `≥5` ally cover, Healer injured cluster movement) | `CMP-06`, `CMP-11`, `CMP-13` |
| `SA-11` | Encounter: **Stone Giants** (`stone`) | `winter/encounters/stone.lua` (`ORIG + ADAPT`, Pkg 8c) | Physics knockback/wall-hit approximated in 2D; pending Pkg 9 Grow `100/75/50/25%`, Granite `×0.5` `[Э]`, non-recursive Tiny Slam | `CMP-12` |
| `SA-12` | Encounter: **Winged Flock** (`winged`) | `winter/encounters/winged.lua` (`ORIG + ADAPT`, Pkg 8c) | Flying unit height/pathing simplified to 2D; Radigull `[Э]` flag off by default | `CMP-02`, `CMP-05` |
| `SA-13` | Encounter: **Bear Den** (`bears`) | `winter/encounters/bears.lua` (`ORIG + ADAPT`, Pkg 8c) | Pending Pkg 9 sync (Clap wakes sleepers up to sleep regen cap) | `CMP-07`, `CMP-11` |
| `SA-14` | Encounter: **Meepo** (`meepo`, experimental) | `winter/encounters/meepo.lua` (`ORIG + ADAPT`, Pkg 8c) | Prototype status per Design Delta §2.7; burrow mobility & juggling not finalized in approved design | `CMP-10`, `CMP-12` |
| `SA-15` | Encounter: **Mechanical** (`mechanical`) | `winter/encounters/mechanical.lua` (`ORIG + ADAPT`, Pkg 8c) | Pending Pkg 9 sync (Cog `1500` / Rocket `1850` ranges, model scale changes) | `CMP-04`, `CMP-06`, `CMP-12` |
| `SA-16` | Encounter: **New Year Forest** (`forest`) | `winter/encounters/forest.lua` (`ORIG + ADAPT`, Pkg 8c) | Real GridNav tree stubbed as 2D circle; pending Pkg 9 sync (Pinecone `0.55s` non-homing bounce-until-first-miss, mushroom mist removed, Hoodwink real tree) | `CMP-02`, `CMP-06`, `CMP-12` |
| `SA-17` | Boss: **Ogre Duo** (`ogre_duo`) | `winter/bosses/{ogre_duo,cast_driver,modifier_wc_ogre_motion}.lua` | Motion controller & Fissure `point_simple_obstruction` approximated in 2D; pending Pkg 9 sync (permanent shield strip on partner death, Brute enrage +60 AS + 2 rocks, slow frost orb, Frost Push pushes Brute, solo `2.5s` pulse, `<5%` Cold Embrace `3s`/25% phys block) | `CMP-05`, `CMP-06`, `CMP-07`, `CMP-12` |
| `SA-18` | Boss: **Treant Protector** (`treant`) | `winter/bosses/treant.lua` | Temp-tree GridNav & `tree_cut` event emulated in 2D; pending Pkg 9 sync (Sprout non-enchantable ring -> `1` ent on cut/expire, moving Leech Seed radius) | `CMP-02`, `CMP-10`, `CMP-12` |
| `SA-19` | Boss: **Elder Titan** (`elder_titan`) | `winter/bosses/elder_titan.lua` | 64 `et_tile_0_0..7_7` `func_brush` emulated in 2D (no 3D abyss drop animation); pending Pkg 9 sync (`echoStompWindup=2.4s`, spirit separation `720`, Cleave `45%` `[TRIAL_PARAM]`) | `CMP-02`, `CMP-05`, `CMP-08`, `CMP-09` |
| `SA-20` | Boss: **Ancient Apparition** (`ancient_apparition`) | `winter/bosses/ancient_apparition.lua` | 6-hit Snowman emulated; pending Pkg 9 sync (range `1200`, Crystal Nova on snowman death, AA flies inside Big Ice Blast, `boneChillColdFeetEnabled=false`) | `CMP-04`, `CMP-06`, `CMP-07` |
| `SA-21` | Boss: **Jakiro** (`jakiro`) | `winter/bosses/jakiro.lua` | Sweeping Dual Breath & Macropyre/Ice Wall footprints emulated in 2D; pending Pkg 9 sync (`2.0s` alternating heads, `1.5s` trails, `10s` ring + `5s` pause + `360°` central sweep) | `CMP-05`, `CMP-07` |
| `SA-22` | Boss: **Enigma** (`enigma`) | `winter/bosses/{enigma,modifier_wc_enigma_motion}.lua` | Black Hole / outward pull motion approximated; pending Pkg 9 sync (outward merge push `r=2500`, `150 u/s`, Malefice `450` / `1.20s`, split rules) | `CMP-06`, `CMP-07`, `CMP-10` |
| `SA-23` | Boss: **Razor** (`razor`) | `winter/bosses/razor.lua` | 8 generator nodes & Plasma rings emulated in 2D; pending Pkg 9 sync (Arc Lightning repair-only, 3-hop Ball Lightning `6/8/10%` recovery + 7 locked nodes + stun on break, `8->0` attack chain) | `CMP-06`, `CMP-08`, `CMP-09` |
| `SA-24` | Hero Engine Bridge: **Drow Ranger** (`G1–G4`) | `winter/second_drow.lua`, `modifier_wc_drow_{slide,hypothermia}.lua` | Panorama `wc_cursor` replaced by `h.wcDrowAim.targetPos`; pending Pkg 9 sync (G1 3-ball snowman + Frost DoT, G2 Tusk `ice_shards`, G3 non-channel `1.75s` 3-wave cursor multishot, G4 atomic Marksmanship) | `CMP-02`, `CMP-05`, `CMP-07` |
| `SA-25` | Hero Engine Bridge: **Io (Wisp)** | `winter/io_r7.lua`, `s2_adapter.lua` | Native C++ `wisp_tether`, `SetHealingFilter`, and `wisp_spirits` emulated in Lua; fast `0.03s` tick is Pkg 9 | `CMP-08` |
| `SA-26` | Hero Engine Bridge: **Pudge** | `winter/second_pudge.lua`, `s2_adapter.lua` | Native C++ `pudge_rot`, `pudge_dismember` channel, and `pudge_meat_hook` approximated; `wc_reverse_hook` calls proxy | `CMP-05`, `CMP-06`, `CMP-10` |
| `SA-27` | Remaining 15 active beta heroes (`sven, jugg, puck, bh, lich, lycan, techies, chen, es, ta, fv, pb, silencer` + partial `brew, bat`) | `winter/{roster,mages,support,companions,momentum,second,third,swordsman,hunter,pack,pack_sven}.lua` | All execute `wc_*` logic live in LuaJIT (`0` runtime errors across 240 unseen episodes), while underlying Valve C++ native skills use `s2_adapter.lua` proxies | `CMP-04..10` |

---

## 5. Category 4 — `Отсутствующая механика`

Either replaced with an explicit `SIMPL_PLACEHOLDER` proxy or outside the headless simulation domain altogether (requiring `L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST`).

| ID | Missing Mechanic / Layer | Current State | Impact & Required Verification |
| :--- | :--- | :--- | :--- |
| `MS-01` | **`brewmaster_primal_split` (3 brewlings)** | `s2_adapter.lua:2572-2583` (`SIMPL_PLACEHOLDER`: heals 25% HP + 200 AoE dmg) | Does **not** spawn Earth/Storm/Fire brewlings, remove caster, or handle brewling abilities/deaths. Must verify in `L3` (`complex_input` / Brewmaster test). |
| `MS-02` | **`batrider_flaming_lasso` (drag tether)** | `s2_adapter.lua:3091-3099` (`SIMPL_PLACEHOLDER`: `2.5s` stun + 120 dmg) | Does **not** physically drag target, tether movement, break on distance, or apply ally/Scepter tether rules. Must verify in `L3`. |
| `MS-03` | **Visual particles (`VPCF`), Control Points & attachment points** | Stubbed no-op IDs in `s2_adapter.lua` | Sim cannot prove telegraphs are readable, oriented correctly, or cleaned up visually. Strictly `L3` (`WGC` burst/contact sheet) + `L4`. |
| `MS-04` | **3D models (`VMDL`), wearables, animations, gestures & portraits** | Not loaded in LuaJIT | Cosmetic bugs, T-poses, missing `StartGesture` / scale changes (Pkg 9 Galvanite/Clockwerk) invisible to Sim Lab. Strictly `L3` + `L4` (`wc-source2`). |
| `MS-05` | **Audio / sound events & looping-sound cleanup** | Stubbed no-op in `s2_adapter.lua` | Cannot verify sound existence, volume, or leaked looping sounds on abort/death. Strictly `L3` + `L4`. |
| `MS-06` | **Full 3D cliff vision, high-ground miss chance & Fog-of-War raycasting** | Flat 2D patrol/visibility proxy | Ramp vision blocking, uphill miss chance, and tree-line sight breaks are absent. `CMP-02` / `L3`. |
| `MS-07` | **Live Panorama UI / Custom HUD / Shop / TestTools panel / `wc_cursor` mouse stream** | Bypassed directly in Lua (`h.wcDrowAim.targetPos`, `rest_economy_driver.lua`) | HUD overlaps (e.g., Chen `"Паства 0 · Дальность +0"` spotted in `pilot-view.jpg` 28.12!) and real mouse latency only visible in `L3`/`L4`. |
| `MS-08` | **Real Valve VPK `npc_heroes.txt` / `npc_abilities.txt` / `npc_items.txt` parsing** | Not loaded (no VPK parser in Sim Lab) | Manual Patch-7052 KV table used instead (see `KD-02`). |
| `MS-09` | **Real Dota 2 server networking, packet tick jitter & client prediction** | Instant local `0.05s` deterministic stepping | Latency, turn/cast input queue feel, and visual snap/desync only exist in `L3`/`L4`. |
| `MS-10` | **Post-beta deferred heroes (`rubick`, `bane`)** | Excluded from active 18-hero beta roster (`mode_cfg.lua`) | Out of scope until owner enables post-beta. |
| `MS-11` | **Meepo burrow travel & cross-Mega juggling `[Э]`** | Not finalized in Design Delta §2.7 (`О` open questions) | Deferred until owner resolves burrow/juggling spec. |

---

## 6. Category 5 — `Известное расхождение`

Confirmed discrepancies, bugs, or simulator-vs-engine mismatches already documented with exact `file:line` evidence.

| ID | Discrepancy / Bug | Exact Location | Severity | Owner / Status |
| :--- | :--- | :--- | :---: | :--- |
| `KD-01` | **Tick cadence mismatch: `0.2s` sim vs `0.8s` live game** | `sim_runner.lua:1781` (`0.2s` default) vs `addon_game_mode.lua:365` (`nextOrder = t + 0.8`, `1.25 Hz`) | **HIGH** | Always pass `--order-cadence 0.8` for paired `CMP-XX` runs! Note Gen-3 `HordeAI` outperforms Gen-2 at `0.8s` (`0.4005` vs `0.3866`) but trails at `0.2s`. |
| `KD-02` | **Manually tabulated Patch-7052 hero/ability KVs** | `simulation/lua/s2_adapter.lua` | **HIGH** | `UNVERIFIED_L3` against Dota 2 build-7052 VPKs. Audit via `CMP-04` (ranges) & `CMP-08` (damage/armor/MR). |
| `KD-03` | **`modifier_wc_orbit` invulnerability + passive `wc_jump`/`wc_exit` behavior flags** | `winter/second_lich.lua:288,486-505` + `simulation/lua/hero_policy_bridge.lua:2781-2801` | **MEDIUM** | Intentional R7 §17.3.13 invulnerability left Lich idling around dead target; fixed bot escape in Stage 8B, live C++ flag semantics still require `L3` check. |
| `KD-04` | **Bare `CreateIllusions` stub** | `simulation/lua/s2_adapter.lua:5552-5575` | **MEDIUM** | Creates unit marked `IsIllusion()=true` with `modifier_kill`, but does **not** copy hero items, abilities, stats, outgoing/incoming damage %, or cosmetics. |
| `KD-05` | **`ALT_CASTABLE` enum bit overlap** | `simulation/lua/s2_adapter.lua:5383` | **LOW–MED** | Surfaced during Stage 9A `wc_reverse_hook` audit; affects ability behavior bitmask checks in Sim Lab. |
| `KD-06` | **CRITICAL Main-Game Bug — Finding #5: Ally Chen `wc_tame` can tame Final Boss `MirrorCopies`!** | `winter/boss_immunity.lua:15,351,363-368` (`INCLUDE_MIRROR_COPIES=false`) + `winter/pack_common.lua:28` (`X.ordinary(u)`) + `winter/chen.lua:158-167` | **CRITICAL** | Reproduced in 25-seed sweep (`v4_control_burst`, `seed=7104`, `SOFTLOCK_HANG`). **Unfixed in Pkg 8c**; verify `IsRealHero()` on build 7052 in `CMP-09` & harden `X.ordinary(u)`. |
| `KD-07` | **MAJOR Main-Game Bug — Finding #6: `AIDirector.overrides.pacingState` overrides `evacuationOpen`** | `winter/ai/director.lua:336-350, 554-569` | **MAJOR** | Caused 10/15 timeouts in 25-seed sweep when overrides stayed active post-`cancelReinforcements()`. Mitigated in `sim_runner.lua:1431-1441`; verify on live `winter/` if ML Director is ever enabled. |
| `KD-08` | **Main-Game Bug — Finding #1: Infinite pending-enemy spawn deferral** | `winter/arena.lua:103-115` (`forest`, `stone`, `bears`) | **HIGH** | When hero occupies spawn point, `q.at = t + 0.5` retries forever with no cap/relocation (`forest` seed 42, `stone` seed 33, `bears` seed 22). Unfixed in Pkg 8c. |
| `KD-09` | **Main-Game Bug — Finding #2: Non-deterministic `findNearestHazardEscape`** | `winter/ai/horde_ai.lua:470-474` | **MEDIUM** | Returns first overlapping `pairs()` hazard rather than true nearest with `hz.id` tie-break. Mitigated by snapshot sorting in `wc_runtime.lua`. |
| `KD-10` | **Main-Game Bug — Finding #3: Non-deterministic `pairs(m.flock)` slot order in Chen** | `winter/chen.lua:290-306` | **MEDIUM** | Heap-address `pairs()` flips flock formation slots across runs. Mitigated in `wc_runtime.lua` via `entindex()` sort wrapper. |
| `KD-11` | **Main-Game Bug — Finding #4: `Evac.setHooks` ignores `nil` hook removals** | `winter/evacuation.lua:76-83` | **MEDIUM** | Re-attaching hooks chained `onHeroLatched` recursively (`45 -> 420,405`). Mitigated in `sim_runner.lua`; fix in `winter/` before attaching wrappers. |
| `KD-12` | **Non-deterministic `pairs()` jitter in Stone Giants** | `winter/encounters/stone.lua:413` | **LOW** | Caused `15/16` parity (`seed 6809`) in Economy RL eval; unsorted `pairs()` iteration. |
| `KD-13` | **Pinned Sim Base vs Package 9 Delta Skew** | Sim Lab at `bcc3313` (Pkg 8c) vs `dev/r7-pkg9-dec28` (`d58e54fd` / `40f4d4b`) | **HIGH** | Pkg 9 changed `density_cfg.lua`, ET `2.4s`/separation/Cleave, Drow G1–G4, `ExecuteOrderFilter`, `0.03s` tick (`drow,wisp,silencer`), and all 9 encounters/7 bosses. Re-sync Sim Lab before comparing against Pkg 9! |
| `KD-14` | **LuaJIT `JIT-ON` vs Source 2 interpreter (`jit.off()`) speed gap** | `policy_inference_benchmark.json` vs `policy_inference_benchmark_nojit.json` | **MEDIUM** | `5.65–24.40 µs/call` (JIT-ON) vs `138.50–447.75 µs/call` (`jit.off()`, ~15–26× slower!). Design Source 2 frame budgets for `jit.off()` until `CMP-14` measures real VScript VM. |
| `KD-15` | **Economy RL shaping polarity vs progression & active items** | `simulation/docs/CONFORMANCE_AND_GAPS.md` §1 (`economy_policy`) | **LOW–MED** | Sim Economy RL achieves `+0.521` return vs heuristic but clears slightly fewer stages (`2.75` vs `3.0`) due to terminal shaping terms (`+0.538` combinedItem); not yet in main addon. |
| `KD-16` | **Unverified HUD / Minor Visual Defect in Build 7052 (`pilot-view.jpg`)** | Chen HUD label `"Паства 0 · Дальность +0"` | **LOW** | Overlaps bottom buffs in `pilot-view.jpg` (28.12.2026); logged in `docs/PROJECT_STATE.md` §5 for 18-hero live pass. |

---

## 7. Open Game-Design Items That Affect Fidelity (Do Not Invent)

Tracked from `CONFORMANCE_AND_GAPS.md` §4 and `Winter_Coop_R7_Design_Delta_2026-12-28.md` §6:
1. Exact personal vs common Gift Draft weights and full "transforming gift" list beyond Bane/Lich/Rubick.
2. Act II Duel Tournament rewards/timers/hearts policy and relation to 2nd mini-game.
3. 0-heart debt floor and 1st emergency wipe reward policy.
4. Act I–III encounter/boss pool scheduling & repeat rules.
5. `density_cfg.lua` `[Э]` counts (`50–70/70–90/90–110`, caps `80/100/120`, overlap params) and ET Cleave `45%` `[TRIAL_PARAM]` — provisional test ranges, not finalized balance.
6. Razor exact recovery heal steps & chain-bounce numbering; AA threshold Cold Feet conflict (`boneChillColdFeetEnabled=false` pending ruling); Jakiro rotation duration/center; Mirror atomic snapshot policy.
