# Independent Red-Team Review Summary — `r7-pkg9-dec28`

- **Branch:** `dev/r7-pkg9-dec28` (branched cleanly off untouched Package 8c `dev/r7-pkg8-l3fixes` @ `29bd6548809e66d6029b63fdc79cd37a4d785fb4`)
- **Reviewed Commit SHA:** `40f4d4be6e7242888fafab662f392169ef041efc`
- **Reviewed Tree SHA:** `f1ed6e63897e5ce33cbd1543108e6dde0099905f`
- **Review Family:** `SAME_FAMILY_FALLBACK` (two strictly read-only independent `wc-reviewer` streams, Round 1 -> Bounded Fix Round -> Round 2 Re-Review)
- **Final Verdict:** **`APPROVE_WITH_MINOR`** (both streams) -> mapped to Guard 2 schema `APPROVE_FOR_PLAYTEST` (pending Codex L3 VPK path lookup & owner L4 acceptance; Package 8c remains untouched for separate testing)

## Verification Summary (Observed at `40f4d4b`)

| Tier | Suite | Observed Result |
|---|---|---|
| `L1_STATIC` | `tools/run_validators.ps1` | **PASS** (`12 PASS / 0 FAIL / 1 WARN` pre-existing `L1_TICK_RATE_5HZ`) |
| `L1_MODIFIER_API_CONTRACT` | `tools/run_validators.ps1` | **PASS** (`215` Lua files, `154` modifier declarations, `317` `MODIFIER_PROPERTY/EVENT` entries) |
| `L2_MOCK_LUA` | `tools/run_validators.ps1` | **PASS** (`98 PASS / 0 FAIL / 1 WARN` pre-existing 7 legacy wrappers; includes new `check_pkg9_bosses_b` & `check_pkg9_heroes_hooks`) |
| `L2_POLISH` | `tools/check_ogre_polish.lua` | **PASS** (`10 PASS / 0 FAIL`) |
| `L2_POLISH` | `tools/check_jakiro_razor_polish.lua` | **PASS** (`10 PASS / 0 FAIL`) |
| `L2_POLISH` | `tools/check_mirror_copies_polish.lua` | **PASS** (`17 PASS / 0 FAIL`) |
| `L1_GEOMETRY` | `tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_3840` | **PASS** (`et_tiles=64`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`) |
| `L3_ENGINE_TECH` | Codex local VPK / Source 2 | **PENDING** (not executed on remote workstation) |
| `L4_AUTHOR_PLAYTEST` | Owner manual in-game playtest | **PENDING** (owner-only) |

## Round-1 Findings Caught & Verified Fixed in Round-2 (`40f4d4b`)

### Stream 1 — All 7 Bosses + Mirror Copies + `link_modifiers.lua`
- **C1 (Razor Ball Lightning softlock on callback error):** FIXED (`cast_driver.lua` `onError`, `razor.lua` `pcall` + finite refreshed safety duration, `modifier_wc_razor_ball_flight:OnDestroy` `RemoveNoDraw`, regression test in `check_pkg9_bosses_b.lua`).
- **M1 (AA Big Ice Blast `AddNoDraw` softlock):** FIXED (`local st`, `pcall` + `onError` + `onInterrupt`, `modifier_wc_aa_ice_blast_flight:OnDestroy` `RemoveNoDraw`, regression test).
- **M2 (Ogre Duo Frost Push mid-`leap_rocks` strands `action_lock`/`activeAttack`):** FIXED (`ogre_duo.lua:776-786` releases lock & calls `finishAttack`).
- **M3 (Hardcoded `dt=0.05` projectile drift in Ogre Duo & Enigma):** FIXED (deterministic elapsed-time 30 Hz integration + CP sync).
- **M4 (Ogre Duo Cold Embrace fails to re-arm after direct burst `>=10% -> <5%`):** FIXED (`_wcOnDestroy` callback + tick re-arm; direct `29% -> 3%` test without fake intermediate hit).
- **M5 (Mirror Copies `[Э]` anti-exploit range & 6-Iron-Branch bypasses):** FIXED (map-wide ground scan, cost-prioritized active slot promotion, neutral item routing; regression tests in `check_mirror_copies_polish.lua`).
- **M6 (5 missing Valve VPCF paths in remote manifest):** HONESTLY DEFERRED TO CODEX L3 (`[UNVERIFIED_L3]`, verified fallbacks in place; no guessed paths).
- **Minors:** Unified `ogre_duo_modifiers` link path, `chooseShieldRecipient` dead-partner guard before hint, 7 self-state modifiers in `boss_immunity.lua`, Treant dead-boss guard + Sprout Ent headroom, Jakiro dive `pcall`/`onError`, AA Crystal Nova `kv.as_slow`.

### Stream 2 — Hero Engine Hooks, Drow Ranger G1–G4, P0/P1 Heroes, All 9 Encounters & Pure-Lua Density
- **C1 (Drow G1 Snowman shared `parts` table deleted within `0.05s` by superseded timer):** FIXED (`second_drow.lua:493,517`; `check_drow_vertical_r7.lua` now advances ticks after stacks 1, 2, and 3).
- **M1 (Act I/II/III pure-Lua density grid hard-capped at `64` / `48–56` in runtime):** FIXED (`director.lua` `resolveLiveCap` + `waveSizeMin..Max` + `ctx.state.wave` increment, `manager.lua` `useActDensity` precedence + `actualQueued`, `arena.lua` `queuedCount`, all 9 encounters `useActDensity = true`, Act II/III `Manager+AIDirector` integration test >64).
- **M2 (Drow G1 `pendingArrows` FIFO desync on `OnAttackFail`/cancelled windup):** FIXED (single `pendingArrow` cleared on `OnAttackFail`, 4-case test in `check_drow_vertical_r7.lua`).
- **M3 (Silencer `0.03s` fast-tick broke Silent Army movement at `<=166 MS` + 33 Hz `FIND_UNITS_EVERYWHERE`):** FIXED (`globalLastPos` displacement retention + `0.2s` scan throttle + `thinkDt=0` guard, tested at 150 MS in `check_pkg9_heroes_hooks.lua`).
- **M4 (Forest Pinecone missing telegraphed windup per §2.9):** FIXED (`windup=0.55s` + telegraph VFX + death/stun/clear cancel with 0 leaks).
- **Minors:** `EndChannel` guard (`second_drow.lua:629`), honest Ghost/Winged print string, real end-to-end `earth_spirit.intercept` test.

## Items Explicitly Requiring Codex `L3_ENGINE_TECH` Verification
1. Exact patch-7052 VPK paths & Control Points for: `ancient_apparition_chilling_touch.vpcf`, `maiden_crystal_nova.vpcf`, `invoker_ice_wall.vpcf`, `phoenix_icarus_dive.vpcf`, `stormspirit_ball_lightning.vpcf`, `hoodwink_bushwhack.vpcf`, plus directional vs circular CP semantics of `darkmoon_generic_aoe.vpcf` (Pinecone windup), `tusk_ice_shards_*`, `lich_chain_frost_frostbound_marker.vpcf`, `winter_effects_snow_kickup.vpcf`.
2. Patch-7052 soundevent resolution: `Hero_Crystal.CrystalNova`, `Hero_Zuus.ArcLightning.Cast`, `Hero_Furion.Sprout`, `Hero_Treant.LeechSeed.Cast`, `Hero_Hoodwink.Bushwhack.*`, `Hero_DrowRanger.Marksmanship.Target`.
3. Live Source 2 API behavior: `SetTrackingProjectileFilter` field names, `Drow` non-channelled `wc_drow_slide_multishot` right-click steering feel, `CreateTempTreeWithModel` collision/unstuck, `IsNeutralDrop()`/`GetItemCost()` in `mirror_copies.lua`.
