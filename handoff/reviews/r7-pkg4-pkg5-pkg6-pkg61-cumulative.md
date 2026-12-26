# Independent Red-Team Review — Playtest Package 4 + 5 + 6 + 6.1 Cumulative (`r7-pkg4-pkg5-pkg6-pkg61-cumulative`)

- **Reviewed Commit SHA (`reviewed_commit_sha`):** `080b7db39e48dd4359524e33ed7bcb4c82b17ca3` *(surgical `BLOCKED_BUILD` tooling fix over `bc31dc5805a71e7f94a93231191f48d92f578f99`; zero changes under `files-mentioned-by-the-user-dota/`)*
- **Reviewed Tree SHA (`reviewed_tree_sha`):** `c22bf80cacdbc629fa9448126d26938ad10f542d`
- **Branch:** `dev/r7-trunk` (`main` untouched at `f38d2b796445f9e38dc33f10aef3b407de8aa69d`)
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** `SAME_FAMILY_FALLBACK` (honest disclosure: `claude-opus-5-5-high` and `claude-sonnet-5-5-high` returned HTTP `429 RESOURCE_EXHAUSTED: Third-party quota reached`, reset ~157h; Packages 4+5 baseline `49e3f07` inside this cumulative package previously passed `CROSS_FAMILY_CLAUDE` `claude-opus-5-5-high`; Package 6.1 was audited by independent read-only `wc-reviewer` + `wc-source2` specialists).

---

## 1. Automated Verification Results (Strictly Separated Levels)

> **Epistemic boundary:** Mock-stub installer tests verify protocol architecture, Guard 2 invariants, CLI syntax, and compiler argument construction — they do **NOT** prove real Source 2 `resourcecompiler.exe` compilation (`L3_ENGINE_TECH`).

- **`L1_STATIC` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS` (200 Lua files, 5 KV files, `L1_MODIFIER_API_CONTRACT` 122 modifier declarations / 243 entries, `L1_AUTHOR_RULING_ET` PASS).
- **`L2_MOCK_LUA` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS` (226 `WinterTestTools` actions across 12 categories, all 30 linked Client-VM modifier files clean including `modifier_wc_boss_cc_immune.lua`, full `check_pkg61_boss_cc_immunity.lua` suite + all 87 prior suites).
- **VMAP Geometry (`tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`):** `PASS` — `et_tiles=49 (1216x1216, half=608x608, originZ=-168)`, `world_bounds=-7800 -7800 0 .. 7800 7800 0`, `dota_nav_walkable=[-4256..4256]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5 (4 walls + 1 floor, A=4256, W=4320)`, `overview=(-7800, 7800, scale=15.234375)`.
- **Security, Protocol & Compiler-Args Harness (`tools/test_installer.ps1`):** `PASS` — `0 FAIL, 37 PASS` (14 base installer/rollback + 14 Package 6.1 Guard 2 provenance & VMAP geometry + 8 Red-Team regression tests including `gameinfo.gi` preflight, ephemeral `wc_build_<12hex>` scratch isolation, compile ordering, comma-separated `-CompileTargets` via real `powershell.exe -File`, and non-destructive `-ProbeOnly` + AST CLI flag repo check with `0` violations).
- **Validator Mutation Harness (`tools/test_validators.ps1`):** `PASS` — `0 FAIL, 13 PASS`.
- **Catalog Exporter Harness (`tools/test_catalog_exporter.ps1`):** `PASS` — `0 FAIL, 14 PASS`.
- **`L3_ENGINE_TECH`:** `PENDING` (local Codex starts with fast non-destructive `-ProbeOnly`, then runs controlled `tools/build_local_artifacts.ps1` and verified atomic `tools/process_handoff.ps1 -RequestFile ... -BuildManifest ...`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only in-game playtest per `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## 2. Surgical `BLOCKED_BUILD` Fix (`080b7db`) — `wc-source2` + Red-Team Audit

- **Root cause confirmed in L3:** `tools/build_local_artifacts.ps1` previously passed `-game <RepoRoot>\...\game\dota_addons\winter_coop` (which has no `gameinfo.gi`), causing real `resourcecompiler.exe` to exit `1` with `FATAL ERROR: Application unable to load gameinfo.gi`.
- **Proven Source 2 invocation restored from repo history (`COLISEUM.md:49-50`, `ELDER_TITAN_FLOOR_R7.md:25`):**
  - `-game "<DotaRoot>\game\dota" -addon wc_build_<12hex> -i "<scratchContent>\<rel>" -f` (with `-noassetbuild` strictly on `winter_coliseum.vmap`, materials compiled FIRST before the VMAP, `WorkingDirectory = <DotaRoot>`).
- **Live Package 3 isolation preserved:** Preflight verifies `<DotaRoot>\game\dota\gameinfo.gi`, `<DotaRoot>\game\dota\pak01_dir.vpk` (for real compiler), `resourcecompiler.exe`, and non-reparse-point `dota_addons` directories BEFORE creating scratch dirs. Compilation stages ONLY reviewed `<RepoRoot>` inputs into ephemeral `wc_build_<12hex>`, copies ONLY whitelisted derived outputs back to `<RepoRoot>` (all-or-nothing after all exits == 0), and deletes both scratch dirs in `finally`. Live `<DotaRoot>\game\dota_addons\winter_coop` and `<DotaRoot>\content\dota_addons\winter_coop` are never modified until `process_handoff.ps1` atomic swap.
- **CLI ergonomics & diagnostics:** `-CompileTargets` now supports both arrays and comma-separated strings (`map,panorama`) and defaults cleanly to `@("map","panorama")` (so published commands omit `-CompileTargets`); `-ProbeOnly` performs a ~2s non-destructive preflight + single-file `winter.css` compile test without modifying `<RepoRoot>`, live `winter_coop`, or `-OutManifest`.
- **Red-Team Audit (`wc-reviewer`, 0 CRITICAL, 0 MAJOR, 4 non-blocking Minors noted):** `APPROVE_FOR_PLAYTEST`.

*(All 5 Gameplay Red-Team MAJORs from `bc31dc5` and 6 Guard 2 Security Red-Team MAJORs from `1933f13` remain verified fixed with zero regressions.)*

---

## 3. Honest Epistemic Separation: Proven vs `UNVERIFIED_L3`

### Proven in Repo Logs (`COLISEUM.md:49-50`, `ELDER_TITAN_FLOOR_R7.md:25`, `court.vmat.log`, `coliseum-compile.log`)
- Real `resourcecompiler.exe` uses `-game "<DotaRoot>\game\dota" -addon <addon> -i "<content>\<rel>" -f` (and `-f -noassetbuild` for `winter_coliseum.vmap` with lighting enabled, after compiling `court.vmat`).
- All staged content inputs (`court.vmat`, `overviews/winter_coliseum.vmat`, `winter_coliseum.vmap`, and all 4 Panorama files) use addon-relative paths; `winter_coliseum.vpk` embeds zero `winter_coop` strings (`court.vmat_c` and `custom_ui_manifest.vxml_c` store `dota_addons/<addon>` only in `RED2` `InputDependencies.m_SearchPath`).

### `UNVERIFIED_L3` (Must Be Verified by Local Codex — Start With `-ProbeOnly`)
1. **Ephemeral `-addon wc_build_<12hex>` on real patch-7052 `resourcecompiler.exe`:** Verify via `-ProbeOnly` first that `-game "<DotaRoot>\game\dota" -addon wc_build_<12hex> -i ... -f` compiles `winter.vcss_c` into `game\dota_addons\wc_build_<12hex>` without `gameinfo.gi` errors and with zero writes/timestamp changes to live `winter_coop`.
2. **Full `map` + `panorama` compilation inside `wc_build_<12hex>`:** Verify `court.vmat` → `winter_coliseum.vmat` → `winter_coliseum.vmap` (`-f -noassetbuild`) + all 4 Panorama files produce valid `winter_coliseum.vpk` (with lighting + GNV/VHCG nav on 49×`1216u` tiles, `244u` rim, `aaa4666` backing), exactly one 8-hex `.vtex_c` per group, and clean `Remove-ScratchDirSafely` cleanup without brief file-lock issues; verify `RED2 m_SearchPath` causes no engine issues.
3. **Package 6.1 Boss CC Immunity (`UNVERIFIED_L3`):** Patch-7052 VPK modifier names (`modifier_item_*` vs bare names, `modifier_silencer_*`, `modifier_puck_coiled` vs `modifier_puck_dream_coil`), actual `SetModifierGainedFilter` `entindex_caster_const` values, whether blocking native displacement modifiers cancels native motion, and `"roshan_spell_block"` icon texture.
4. **Carryover Package 6 (`UNVERIFIED_L3`):** `wraith_king_arcana.vmdl` sit sequence + King Kringle `ItemDef`s in `items_game.txt`, `treant_cis.vmdl` melee attack animation, Brewmaster Cyclic R particles/sounds/icon, Batrider `batrider_flaming_lasso` KV `"damage"` key, and `[Winter] ArenaCfg profile=enlarged_9000` in engine log.
