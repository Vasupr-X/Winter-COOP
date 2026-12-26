# Independent Red-Team Review — Playtest Package 4 + 5 + 6 + 6.1 Cumulative (`r7-pkg4-pkg5-pkg6-pkg61-cumulative`)

- **Reviewed Commit SHA (`reviewed_commit_sha`):** `af65ad1771fa8e1f8fae05673e99a5573d625d31` *(includes `BLOCKED_VALIDATOR_EXCEPTION` StrictMode fix, verified `-ReuseManifest` provenance, Old Year King Kringle paths/pose/`attach_weapon` fix, and Brewmaster Void icon/sound fix; ZERO changes to any map/texture/overview/Panorama compile inputs since `080b7db`)*
- **Reviewed Tree SHA (`reviewed_tree_sha`):** `75f29f16c245f2bdabaa8c696698bab7f9320a92`
- **Branch:** `dev/r7-trunk` (`main` untouched at `f38d2b796445f9e38dc33f10aef3b407de8aa69d`)
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** `SAME_FAMILY_FALLBACK` (honest disclosure: `claude-opus-5-5-high` and `claude-sonnet-5-5-high` returned HTTP `429 RESOURCE_EXHAUSTED: Third-party quota reached`, reset ~157h; Packages 4+5 baseline `49e3f07` inside this cumulative package previously passed `CROSS_FAMILY_CLAUDE` `claude-opus-5-5-high`; Package 6.1 and this L3/StrictMode pass were audited by two separate independent read-only `wc-reviewer` Red-Team auditors + `wc-source2`).

---

## 1. Automated Verification Results (Strictly Separated Levels)

- **`L1_STATIC` (`tools/run_validators.ps1` with explicit `Set-StrictMode -Version Latest`):** `PASS` — `0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS` (200 Lua files, 5 KV files, `L1_MODIFIER_API_CONTRACT` 122 modifier declarations / 243 entries, `L1_AUTHOR_RULING_ET` PASS).
- **`L2_MOCK_LUA` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS` (226 `WinterTestTools` actions across 12 categories, all 30 linked Client-VM modifier files clean, updated `check_pkg6_oldyear_kringle.lua`, `check_pkg5_oldyear.lua`, `check_pkg6_brewmaster_r.lua`, and `check_pkg61_boss_cc_immunity.lua`).
- **VMAP Geometry (`tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`):** `PASS` — 49 tiles `1216x1216`, `world_bounds ±7800`, `dota_nav_walkable [-4256..4256]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-7800, 7800, scale=15.234375)`.
- **Validator Mutation & StrictMode Harness (`tools/test_validators.ps1`):** `PASS` — `0 FAIL, 14 PASS` (including `strictmode_empty_single_multi_selections` verifying 0, 1, and 2+ FAILs under inherited `Set-StrictMode -Version Latest`).
- **Installer, Integrated E2E & Provenance Harness (`tools/test_installer.ps1`):** `PASS` — `0 FAIL, 39 PASS` (including `proto_reg9_integrated_real_validator_via_process_handoff` executing REAL `run_validators.ps1` + REAL `validate_kv_and_static.ps1` through `process_handoff.ps1` to atomic `COMMITTED`, `proto_reg10_reuse_manifest_honest_provenance_and_guards` verifying honest reuse + tampered/changed-input/chained rejection, and `doc_cli_flags_match_process_handoff_params: violations=0`).
- **Catalog Exporter Harness (`tools/test_catalog_exporter.ps1`):** `PASS` — `0 FAIL, 14 PASS`.
- **`L3_ENGINE_TECH`:** `PARTIAL_PASSED_COMPILE_PENDING_INSTALL` — Codex already confirmed real Source 2 compilation on `080b7db`: `ProbeOnly PASS`, 67 map resources (`winter_coliseum.vpk` SHA-256 `8C2480FB8C9B0975A8C9103BD681C3E436C841658A4CBDEAD5BEC6BA67EFAEAF`), materials/textures `PASS`, Panorama `4/4`, provenance `20` sources / `9` artifacts, Guard 2 `PASS`, scratch cleanup `PASS`, 188/188 live Package 3 files untouched. Remaining L3 step: reuse those 9 verified artifacts via `-ReuseManifest` (zero compile-input diff between `080b7db` and `af65ad1`) and complete atomic `process_handoff.ps1` install.
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only in-game playtest per `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## 2. Independent Red-Team Audit of Final `af65ad1` Fixes (0 `CRITICAL`, 0 `MAJOR`)

1. **`BLOCKED_VALIDATOR_EXCEPTION` (`tools/validate_kv_and_static.ps1`, `tools/run_validators.ps1`):**
   - Added explicit `Set-StrictMode -Version Latest` to both scripts; wrapped all `.Count`-sensitive selections (`259, 261, 265, 280, 305-306, 313, 320, 484, 529, 612-614, 642, 747-749`) in `@(...)`; audited `install_local.ps1`, `process_handoff.ps1`, `local_build_contract.ps1`, `build_local_artifacts.ps1`, and `verify_vmap_geometry.ps1` (zero unwrapped `.Count` hazards).
   - Verified via `strictmode_empty_single_multi_selections` (0/1/2+ FAILs) and `proto_reg9_integrated_real_validator_via_process_handoff` (real `run_validators.ps1` + `validate_kv_and_static.ps1` through `process_handoff.ps1` -> atomic `COMMITTED`).
2. **Verified Artifact Reuse (`tools/local_build_contract.ps1`, `tools/build_local_artifacts.ps1` `-ReuseManifest`):**
   - Honest `reused_from` provenance record (`prior_req_id`, `prior_reviewed_commit_sha`, `prior_reviewed_tree_sha`, `prior_manifest_sha256`, `prior_created_utc`), no manual SHA forgery, no Guard 2 weakening, no synthetic laundering, chained reuse disallowed.
   - Verifies ancestor + tree + zero `git diff` across all compile inputs between `080b7db` and `af65ad1`, exact SHA-256 of every source and compiled artifact on disk, live `verify_vmap_geometry.ps1`, and zero unauthorized dirty files.
3. **Old Year Cosmetics & Throne Pose (`winter/old_year.lua`, `check_pkg6_oldyear_kringle.lua`, `check_pkg5_oldyear.lua`):**
   - Fixed all 6 King Kringle model paths to exact verified VPK directory `models/items/wraith_king/frostivus_wraith_king/` (re-verified line-by-line against `local_vpk_cache/auto-7052/auto/vpk_paths.txt:16772-16779`).
   - Recorded L3-confirmed `ItemDef`s (`24202, 24229, 24230, 24231, 24282, 24300, bundle=24317`), wired `sitSequence = "wk_taunt_throne"` (preserving `ResetSequence` + `ACT_DOTA_TAUNT` fallback + 5-step FSM), and bound `frostivus_wraith_king_ambient.vpcf` CP0 to `attach_weapon` via `SetParticleControlEnt`.
4. **Brewmaster Void Resources (`npc_abilities_custom.txt:297`, `winter/brewmaster_cyclic.lua`, `winter/modifier_wc_brew_cyclic.lua`, `check_pkg6_brewmaster_r.lua`):**
   - Replaced missing `brewmaster_void_astral_pull` icon with confirmed `brewmaster_void_astral_pulse` everywhere (zero Panorama source files modified; `STALE_VOID_ICON_COUNT=0`).
   - Replaced unconfirmed `Hero_Brewmaster.Void.Pulse` with Valve-referenced native `Hero_Brewmaster.Brawler.Cast` (`resource_references.csv:6108`, `game_sounds_brewmaster.vsndevts`); all 10 confirmed VPCFs and cyclic R mechanics untouched.

---

## 3. Remaining `L3` / `L4` Verification Notes

- **Codex L3 completion:** Run `-ReuseManifest` -> `-OutManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.reused.build.json` (preserving original `080b7db` manifest intact), then run `tools/process_handoff.ps1 -RequestFile ... -BuildManifest ...` to confirm real full-repo `run_validators.ps1` under `Set-StrictMode -Version Latest`, Guard 2 `reused_from` check without `-AllowSyntheticManifestForTest`, and atomic `COMMITTED` installation.
- **Owner L4 visual/audio acceptance:** `SetSequence("wk_taunt_throne")` hold/reset on `npc_dota_creature`, throne alignment (`wk_arc_throne_model.vmdl` + `seatOffsetY=-18, seatOffsetZ=18`), `attach_weapon` ambient FX visual placement, and `Hero_Brewmaster.Brawler.Cast` audio fit on Void cast.
