# Independent Red-Team Review — Playtest Package 4 + 5 + 6 + 6.1 Cumulative (`r7-pkg4-pkg5-pkg6-pkg61-cumulative`)

- **Reviewed Commit SHA (`reviewed_commit_sha`):** `bc31dc5805a71e7f94a93231191f48d92f578f99`
- **Reviewed Tree SHA (`reviewed_tree_sha`):** `f7590d9a7cc9538d681641773f1effa9b01fa527`
- **Branch:** `dev/r7-trunk` (`main` untouched at `f38d2b796445f9e38dc33f10aef3b407de8aa69d`)
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** `SAME_FAMILY_FALLBACK` (honest disclosure: both `claude-opus-5-5-high` and `claude-sonnet-5-5-high` returned HTTP `429 RESOURCE_EXHAUSTED: Third-party quota reached`, reset ~157h; Packages 4+5 baseline `49e3f07` inside this cumulative package previously passed `CROSS_FAMILY_CLAUDE` `claude-opus-5-5-high`, and Package 6.1 was audited by two separate independent read-only `wc-reviewer` red-team auditors covering Gameplay and Security/Protocol).

---

## 1. Automated Verification Results (4-Tier Separation)

- **`L1_STATIC` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS` (200 Lua files, 5 KV files, `L1_MODIFIER_API_CONTRACT` 122 modifier declarations / 243 entries, `L1_AUTHOR_RULING_ET` PASS).
- **`L2_MOCK_LUA` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS` (226 `WinterTestTools` actions across 12 categories, all 30 linked Client-VM modifier files clean including `modifier_wc_boss_cc_immune.lua`, full `check_pkg61_boss_cc_immunity.lua` suite + all 87 prior suites).
- **VMAP Geometry (`tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`):** `PASS` — `et_tiles=49 (1216x1216, half=608x608, originZ=-168)`, `world_bounds=-7800 -7800 0 .. 7800 7800 0`, `dota_nav_walkable=[-4256..4256]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5 (4 walls + 1 floor, A=4256, W=4320)`, `overview=(-7800, 7800, scale=15.234375)`.
- **Security & Protocol Harness (`tools/test_installer.ps1`):** `PASS` — `0 FAIL, 35 PASS` (14 base installer/rollback + 14 Package 6.1 Guard 2 provenance & VMAP geometry tests + 6 Red-Team review regression tests + AST CLI flag repo check with `0` violations).
- **Validator Mutation Harness (`tools/test_validators.ps1`):** `PASS` — `0 FAIL, 13 PASS`.
- **Catalog Exporter Harness (`tools/test_catalog_exporter.ps1`):** `PASS` — `0 FAIL, 14 PASS`.
- **`L3_ENGINE_TECH`:** `PENDING` (local Workshop Tools map & Panorama compilation via `tools/build_local_artifacts.ps1` + verified atomic install via `tools/process_handoff.ps1 -RequestFile ... -BuildManifest ...` + targeted VPK/DLL checks).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only in-game playtest per `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## 2. Independent Red-Team Findings Caught & Verified Fixed

### Track 6.1-C — Gameplay Red-Team Audit (Boss CC Immunity, 3 Rounds)
1. **MAJOR #1 (FIXED in `28ed8e0`):** `nil` / `-1` / destroyed caster in Layer 1 (`SetModifierGainedFilter`) & Layer 2 (`sweepHostileCC`) previously failed open. Fixed with explicit `BOSS_SELF_STATE_MODIFIERS` allowlist, strict `isValid(caster)` guard on self/same-team bypass, and `pcall`-wrapped `mod:Destroy()`.
2. **MAJOR #2 (FIXED in `28ed8e0`):** Bare `"silence"` substring matched non-CC `modifier_silencer_*` debuffs (`int_steal`, `brain_drain`, `glaives_of_wisdom_debuff`, `last_word`, `curse_of_the_silent`, `arcane_curse`). Fixed with explicit allowlist + bounded `_silence` / `silenced` token matching while keeping `modifier_silence`, `modifier_silencer_global_silence`, and `modifier_silencer_last_word_disarm` blocked.
3. **MAJOR #3 (FIXED in `28ed8e0`):** Added 11 `modifier_item_*` CC variants, 41 major native Dota 2 disables/displacements, and `modifier_wc_rage`.
4. **MAJOR #4 (FIXED in `28ed8e0`):** Removed overbroad `SAFE_NON_CC_TOKENS` override in `isBlockedByPattern` that could allow `_aura`/`_damage`/`_slow` suffixes to mask hostile CC.
5. **MAJOR #5 — Test Integrity (FIXED in `bc31dc5`):** Replaced vacuous `ipairs({ nil, -1 })` loop in `check_pkg61_boss_cc_immunity.lua:718` (which executed 0 iterations in Lua 5.1) with structured `badCasterCases` + explicit `assert(badCasterChecked == 2)`.
6. **Minors #1, #2, #3, #5 (FIXED in `28ed8e0`):** Guarded `momentum.lua:107`, `synthesis.lua:280`, and `test_tools.lua:764`; wrapped `mod:Destroy()` in `pcall`.
7. **Carryover Non-Blocking Notes for Owner L4:**
   - `second_drow.lua:107-135` still spawns cosmetic 3-sphere snowman props on a boss's 3rd Frost Arrow stack while skipping the freeze modifier.
   - `mages.lua:147` skips Rubick Fade Bolt echo on bosses (confirm if intended during L4).
   - Final Mirror Copies remain classified separately (`BossImmunity.INCLUDE_MIRROR_COPIES = false`, 1-line switch if owner later wants them included).

### Track 6.1-B — Security & Protocol Red-Team Audit (Guard 2 Provenance, 2 Rounds)
1. **MAJOR #1 (FIXED in `1933f13`):** Bound `geometry_profile` in `handoff/requests/*.json` (`gen_handoff.ps1 -GeometryProfile`, default `"enlarged_9000"` when `vmap_changed == true`) and forwarded `-ExpectedProfile` through `process_handoff.ps1` and `install_local.ps1` to block `enlarged_9000 -> current_6000` downgrade attacks.
2. **MAJOR #2 (FIXED in `1933f13`):** Blocked synthetic manifests (`tool_versions.*.synthetic == true`) in production unless explicit CLI switch `-AllowSyntheticManifestForTest` is provided (never read from JSON).
3. **MAJOR #3 (FIXED in `1933f13`):** Enforced integer `schema_version`, strict `verification_results` keyset, non-empty `compile_exit_codes` with all integer `0`, non-empty string array `commands`, and single-read `build_manifest_sha256`.
4. **MAJOR #4 (FIXED in `1933f13`):** Fixed Guard 4 idempotency in `install_local.ps1` to compare BOTH `existing_fingerprint` and `source_fingerprint` against the ledger (plus `build_manifest_sha256` and `geometry_profile`), ensuring rebuilt derived outputs for the same `req_id|reviewed_commit_sha` always reinstall.
5. **MAJOR #5 (FIXED in `1933f13`):** Strengthened `verify_vmap_geometry.ps1` to verify `scales == "1 1 1"`, `angles == "0 0 0"`, child `CMapMesh` world XY bounds, `0.2` Z tolerance on `aaa4666` snow-nav-backing, and all 5 `materials/models/solids/black.vmat` abyss shaft slabs (`A=4256, W=4320`).
6. **MAJOR #6 (FIXED in `1933f13`):** Fixed `build_local_artifacts.ps1` to pass `<RepoRoot>\files-mentioned-by-the-user-dota\winter_coop\game\dota_addons\winter_coop` as `-game` (never live `DotaRoot`), validate `-CompileTargets`/`-ReviewFile`/`-OutManifest` before deleting stale manifests, and clear `WC_ABYSS_MAT`/`WC_MAP_PROFILE` in child Node env; fixed `$global:LASTEXITCODE = 1` reset and `ExpectedVpkSha256` forwarding in `process_handoff.ps1`; expanded AST CLI flag scan across `HANDOFF.md`, `handoff/reviews`, `docs`, and `tools`.

---

## 3. Honest `UNVERIFIED_L3` Disclosure (For Codex Local L3)

1. `resourcecompiler.exe -game <repo>/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop` behavior with local Workshop Tools (whether `winter_coliseum.vpk` and Panorama `*.vxml_c`/`*.vjs_c`/`*.vcss_c` compile cleanly under that `-game` path with valid GNV/VHCG navigation on the 49-tile `enlarged_9000` map).
2. Exact patch 7052 VPK modifier names (`modifier_item_*` vs bare names, `modifier_silencer_*`, `modifier_puck_coiled` vs `modifier_puck_dream_coil`) and actual `SetModifierGainedFilter` `entindex_caster_const` values for aura/thinker/item CC.
3. Whether blocking native displacement modifiers (`modifier_pudge_meat_hook`, `modifier_tiny_toss`, `modifier_force_staff_active`, `modifier_item_hurricane_pike_active`, `modifier_earth_spirit_boulder_smash`, `modifier_earth_spirit_geomagnetic_grip`, `modifier_tusk_walrus_punch_air_time`, `modifier_faceless_void_chronosphere_freeze`, `modifier_enigma_black_hole_pull`) cancels native engine motion or only the modifier itself.
4. Client texture verification for `modifier_wc_boss_cc_immune:GetTexture()` returning `"roshan_spell_block"`.
5. Carryover Package 6 L3 checks (`wraith_king_arcana.vmdl` sit sequence + King Kringle `ItemDef`s, `treant_cis.vmdl` melee attack animation, Brewmaster Cyclic R particles/sounds/icons, Batrider `batrider_flaming_lasso` KV `"damage"` key, `[Winter] ArenaCfg profile=enlarged_9000` in engine log).
