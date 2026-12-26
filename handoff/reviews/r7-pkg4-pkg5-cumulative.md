# Independent & Cross-Family Review — Cumulative Playtest Package 4 + Package 5 (`r7-pkg4-pkg5-cumulative`)

- **Branch:** `dev/r7-trunk`
- **Cumulative Base (installed Package 3):** `875925c8aad092afcc78777296a43de56dbe686e` (Package 4 HEAD `740416d8e9fb20c8b27a60978a67326a299477a8` fully preserved)
- **Immutable Reviewed Commit:** `49e3f07dd89a3605f13158b5c1d637f7b80bc389`
- **Immutable Reviewed Tree:** `ba4fe0a3aed811e00228b525fb8e6f642bb9acf2`
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** **`CROSS_FAMILY_CLAUDE`** (`claude-opus-5-5-high` Round 1 Slices 2 & 3 + Round 2 fixes signoff + independent read-only `wc-reviewer` Rounds 1 & 2 full-diff signoff)

## 1. Automated Verification on Immutable Commit `49e3f07` (4 Tiers Strictly Separated)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; 186 Lua files syntax-clean; `L1_MODIFIER_API_CONTRACT: PASS` across 119 modifier declarations / 239 `MODIFIER_PROPERTY/EVENT` entries; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 79 PASS` — including all 12 new Package 5 behavioral/regression test suites, all 28 linked Lua modifier files Client-VM clean with 0 core server module pulls, 226 TestTools actions verified; `test_validators.ps1: 13/13 PASS`, `test_installer.ps1: 14/14 PASS`, `test_catalog_exporter.ps1: 14/14 PASS`).
- **`L3_ENGINE_TECH`:** `PENDING` (accumulated into `handoff/requests/r7-pkg4-pkg5-cumulative.json` for a single batched Codex pass: `build.cjs` sync from `19da7ab6`, Panorama compile, VPK/CP/soundevent & Client-VM engine-log check, atomic install).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only playtest using `docs/PLAYTHROUGH_GUIDE_R7.md` §7).

## 2. Round 1 Findings Closed Before Approval (487969f -> 49e3f07)

### Cross-Family `claude-opus-5-5-high` Findings Resolved
1. **`CRITICAL` (Opus S3 C1) — Enigma Scepter pull resistibility:** Converted `modifier_wc_enigma_scepter_pull` from `LUA_MODIFIER_MOTION_HORIZONTAL` (which overrides hero walking in Source 2) to `LUA_MODIFIER_MOTION_NONE` + 30 Hz `OnIntervalThink(0.03)` additive `SetAbsOrigin` drift (skipping ticks under external motion controllers / Hook / Black Hole; inward-only step if outside court; 0 damage; 0 disables).
2. **`CRITICAL` (Opus S2 C1) — Elder Titan pit-edge melee auto-attack immunity:** Added melee-reach early-exit in `ET.steerBehavior` (when Titan's own feet are safe) + final-waypoint melee-reach exit so standing within `pitMargin=56` of a pit edge never blocks Titan melee attacks.
3. **`MAJOR` (Opus S2 M1) — Elder Titan pit steering disabled during `st.split`:** Removed `st.split` from `steerBehavior` early-exit guard (`wcBusy` already guards cast lock), keeping `castEarthSplitter` untouched.
4. **`MAJOR` (Opus S2 M2) — Stranded moat hero froze Elder Titan AI:** Added deterministic retargeting to the nearest reachable live hero when the closest hero has no safe tile path; rim hold triggers only when zero heroes are reachable.
5. **`MAJOR` (Opus S3 M1) — Enigma motion priorities & Malefice vs Black Hole:** Declared `GetMotionPriority()` (`bh_victim` HIGHEST, `malefice_push` HIGH, `bh_mover` LOW), skipped `malefice_push` while target is inside Black Hole, added final-tick `Destroy()` on `malefice_debuff`, and logged `pcall(wcOnBoundary)` errors.
6. **`MAJOR` (Opus S3 M2) — Greevil drag retaining motion controller while suspended by Pudge Hook:** Declared `LOW` motion priority on `modifier_wc_greevil_drag` & `modifier_wc_greevil_latched`, released horizontal motion controller immediately when Hook/flight is active (re-acquiring cleanly via 0.05s `OnIntervalThink`), removed forced hero facing so dragged heroes can turn to self-rescue, and added diagnostic warning on missing hit handler.

### Independent `wc-reviewer` Findings Resolved
1. **`MAJOR` (M1) — Duplicate `npc_winter_old_year` spawn & `opts` double-wrap:** `Evac.start()` now adopts `opts.oldYear` or `GameRules.WinterOldYear.ensureSpawned(center)` (`oldYearOwned = false`), `Evac.cleanup()` removes only self-owned fallback units, and `addon_game_mode.lua` forwards `opts` directly to `OldYear.onEvacuationEnd(opts)`.
2. **`MAJOR` (M2) — Lycan Gift 4 double Feral Impulse aura:** `modifier_wc_lycan_feral_pounce` now rejects hidden/deactivated `wc_lycan_pounce`; `second.lua` saves `m.feralSavedLevel`, zeroes `lycan_feral_impulse` while swapped ON, and restores it cleanly when toggled OFF.
3. **`MAJOR` (M3) — Batrider Boss Reverse-Spin Lasso native debuff:** `support.lua` (`F.spin`) and `modifier_wc_lasso_reverse_orbit` (`OnCreated`/`OnIntervalThink`/`UpdateHorizontalMotion`) strip `modifier_batrider_flaming_lasso` from boss targets so non-debuff-immune bosses are never dragged/stunned.
4. **`MAJOR` (M4) — Unsafe `FindClearSpaceForUnit` on dead or externally interrupted units:** Added `_interrupted` tracking, self-controller release prior to check, and `canClearSpace` guards across all 9 hero/boss/encounter/Greevil motion controllers and `evacuation.lua` safe-room eject.
5. **`MAJOR` (M5) — Lich Vital Mana `Second Wind` & HUD pill leak:** `companions.lua` (`I.cast`) now honors `isSecondWindFree(pid)` for active spells (0 HP deducted + starts 60s CD via `Commons.spent`), and `I.computeAbilityCosts` filters out hidden abilities, `wc_exit`, and passives.

## 3. Round 2 Signoff
- **`claude-opus-5-5-high` (`CROSS_FAMILY_CLAUDE`):** Verified all Round 2 fixes on `49e3f07` (`VERDICT: APPROVE_FOR_PLAYTEST`).
- **`wc-reviewer` (`pro`):** Verified all 5 `MAJOR` findings and Opus S2/S3 fixes directly from disk on `49e3f07` (`VERDICT: APPROVE_FOR_PLAYTEST`).

## 4. Non-Blocking Watchlist for L3 / L4
- Verify Control Points / attachment points / soundevents in live engine (`L3_ENGINE_TECH` & `L4_AUTHOR_PLAYTEST`): `tusk_ice_shards_*`, `lich_chain_frost_frostbound_*`, `ringmaster_innate_whoopee_cushion_*`, `wisp_relocate_marker_ti7*`, `batrider_oil_pool` / `flamebreak_debuff` / `flaming_lasso`, `bounty_hunter_suriken_*` / `track_*`, `ancient_apparition_ice_blast_*` / `ancient_ice_vortex` / `tusk_frostmage_snowball`, `treant_eyesintheforest` / `naturesguise_*` / `CreateTempTreeWithModel` + `GetAllTreesAroundPoint`, `enigma_*` / `ogre_bruiser_smash_telegraph_*` / `earthshaker_fissure`, `muerta_calling_aoe_indicator` / `death_prophet_spiritsiphon` / `troll_warlord_net_projectile` / `tiny_avalanche_projectile` / `tornado_ambient` / `pine_cone_seed_shot_tracking`, `greevil.vmdl` (`ACT_DOTA_RUN`/`ACT_DOTA_DISABLED`), `wk_arc_throne_model.vmdl` scale & facing.
- Verify Lycan `lycan_feral_impulse:SetLevel(0)` -> `SetLevel(restoreLvl)` skill-point UI behavior in live engine, and check ET pit-retarget order throttling under high hero count in L4.
- Arena enlargement (`enlarged_9000` / `7x7 × 512u` ET grid) remains parameterized behind `ArenaCfg.ACTIVE_PROFILE = "current_6000"` until local `map-generator/build.cjs` from `build/r7-pkg3-875925c` (`19da7ab6`) is synced and owner approves the open `[В]` geometry decisions in `docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md`.
