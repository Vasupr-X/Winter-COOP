# Independent Red-Team & Source 2 Review Summary — Cumulative Playtest Package 4 + 5 + 6

- **Request ID:** `r7-pkg4-pkg5-pkg6-cumulative`
- **Branch:** `dev/r7-trunk` (base `875925c` = installed Package 3)
- **Immutable `reviewed_commit_sha`:** `42d1e747ad5516d8532e4caf1b1641ca1ac98808`
- **Immutable `reviewed_tree_sha`:** `cb6d7da79857deea7568fe39399d48e5efb0a62e`
- **Final Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** **`SAME_FAMILY_FALLBACK`** *(honest disclosure: primary cross-family `claude-opus-5-5-high` and fallback `claude-sonnet-5-5-high` both returned `RESOURCE_EXHAUSTED (429): Third-party quota reached, Resets in 157h50m8s`; Packages 4+5 inside this cumulative bundle already passed `CROSS_FAMILY_CLAUDE` (`claude-opus-5-5-high`) at `49e3f07`, and the Package 6 delta `8ecd62f..42d1e74` underwent TWO independent read-only specialist audits — `wc-reviewer` Rounds 1–2 and `wc-source2` Rounds 1–2).*

---

## 1. Defects Caught in Round 1 & Verified Fixed in `42d1e74`

| # | Severity | Reviewer | Location | Defect Caught | Verification in `42d1e74` |
|---|---|---|---|---|---|
| 1 | `MAJOR` | `wc-reviewer` | `winter/modifier_wc_brew_cyclic.lua` | Storm Tornado landing checked `me:IsInvulnerable()` synchronously right after `self:Destroy()` (risk of 0 landing damage if Source 2 clears state at end-of-tick) | **FIXED:** `applyLandingDamageSafe` defers `0.01s` whenever `me:IsInvulnerable()` is true on both normal `t>=1` landing and external expiry |
| 2 | `MAJOR` | `wc-reviewer` | `winter/modifier_wc_brew_cyclic.lua` | Deferred `SetContextThink` captured `local modRef = self` (destroyed `CDOTA_Buff`) | **FIXED:** Captures plain locals (`me, caster, ab, dmg, dealt`) before `self:Destroy()` / `OnDestroy()`, zero `CDOTA_Buff` deref |
| 3 | `MAJOR` | `wc-reviewer` | `winter/brewmaster_cyclic.lua`, `addon_game_mode.lua` | `m.brewCycleCdUntil` desynced with `freezeRest` and overrode Refresher Orb `EndCooldown()` | **FIXED:** Live `GetCooldownTimeRemaining()` inspection clears stale `brewCycleCdUntil` on Refresher Orb, trusts `prevAb` CD on Scepter-drop swap, shifts `brewCycleCdUntil` in `freezeRest`; moved `LinkLuaModifier` to top-level for Client VM & aligned `invoker_tornado` texture |
| 4 | `MAJOR` | `wc-reviewer` | `addon_game_mode.lua` | `OldYear.ensureSpawned` / `OldYear.tick` sat after early `return 0.1` exits for `lobby`, `test_idle`, `duels`, `testBoss` | **FIXED:** Extracted `tickOldYear(t)` and wired before ALL early returns in `tick()` |
| 5 | `BLOCKING` | `wc-source2` | `winter/old_year.lua:430-432` | `nz = cz + (north.z or 36)` with `A.center.z = -128` computed `nz = -92`, burying Old Year `110u` underground beneath the north dais (`z = +36`) | **FIXED:** `local nz = north.z or 36` matching `hall.lua` & `evacuation.lua`; regression asserted in `check_pkg6_oldyear_kringle.lua` using real `center.z = -128` |
| 6 | `MINOR` | `wc-reviewer` + `wc-source2` | `support.lua`, `gifts.lua`, `ancient_apparition.lua`, `titan_spirit.lua`, `modifier_wc_brew_cyclic.lua`, `npc_units_custom.txt`, docs | Batrider `savedCd` fallback (`GetEffectiveCooldown`/`GetCooldown`); BH `open=0` allowed during pause + `0.02s` throttle; AA post-damage `isAlive`; ET stale stomp state reset; grounded `brewmaster_cyclone.vpcf` (`PATTACH_WORLDORIGIN`); `Furion_Treant` SoundSet; copy/doc accuracy | **FIXED** & verified in `42d1e74` |

---

## 2. Automated Verification Summary on Immutable Commit `42d1e74`

- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 197 Lua files, 5 NPC KV files; `L1_MODIFIER_API_CONTRACT: PASS` across 122 modifier declarations / 243 entries; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 87 PASS`, 226 `WinterTestTools` actions, all 29 linked modifier files clean on strict Client VM, **8 new Package 6 behavioral test suites** + all 79 Package 1–5 suites).
- **Tooling Harnesses:** `test_validators.ps1` `13/13 PASS`, `test_installer.ps1` `14/14 PASS`, `test_catalog_exporter.ps1` `14/14 PASS`.
- **`L3_ENGINE_TECH`:** `PENDING` (single local Codex pass below).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only manual playtest per `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§8).

---

## 3. Single-Pass Local Codex L3 Verification Checklist (`UNVERIFIED_L3`)

1. **Map Generation & Hammer Compile (`enlarged_9000`, preserves exact `aaa4666` snow-nav-backing `mat===rim?snow:mat`):**
   - Run in order inside `files-mentioned-by-the-user-dota/winter_coop/map-generator`:
     1. `node frost.cjs --profile=enlarged_9000`
     2. `node overview.cjs --profile=enlarged_9000` (updates `resource/overviews/winter_coliseum.txt` to `pos_x -7800`, `pos_y 7800`, `scale 15.234375`)
     3. `node build.cjs --profile=enlarged_9000` (builds `9000×9000` court, `world_bounds ±7800`, `7×7 × 1216u` `et_tile_-3_-3..et_tile_3_3`, `244u` rim, abyss shaft `±4256..±4320`, `uvSpan 16384`)
   - Compile `winter_coliseum.vmap` → `winter_coliseum.vpk` + `court.tga/vmat` + `overviews/winter_coliseum.tga/vmat` in Hammer / `resourcecompiler.exe`; verify valid GNV/VHCG walkable gridnav across `244u` rim + tiles and zero black-material errors.
   - Compile Panorama (`winter.xml`, `winter.js`, `winter.css`) via `resourcecompiler.exe` with 0 errors.
2. **Runtime Profile Auto-Detect:** Confirm server console logs `[Winter] ArenaCfg profile=enlarged_9000` in `Activate()` (verifying `Entities:FindByName(nil, "et_tile_3_3")` finds the compiled 7×7 brush).
3. **Old Year (`wraith_king_arcana.vmdl` + King Kringle + Throne):**
   - Inspect `wraith_king_arcana.vmdl` via `resourceinfo.exe` (inside Dota `game/` context) to record the exact sitting/throne sequence/activity name for `OldYear.CFG.thronePose.sitSequence` (currently `ACT_DOTA_TAUNT = 1536` fallback), rising activity, and attachment bone names for `frostivus_wraith_king_ambient.vpcf`.
   - Confirm VPK presence & bone-merge of `wk_arc_throne_model.vmdl` and all 6 King Kringle `.vmdl`s (`armor_refit`, `arms_refit`, `back`, `head`, `shoulder`, `sword`).
   - Extract exact King Kringle & WK Arcana `ItemDef` IDs from local `items_game.txt` (currently intentionally `itemDefs = nil` — zero guessed IDs).
4. **Brewmaster Cyclic R VPK / CP / Sound Checks:**
   - Verify VPK existence and CP layouts for all 10 particles in `winter/brewmaster_cyclic.lua` (priority: `brewmaster_drunken_stance_fire_ground_ring.vpcf`, `brewmaster_void_pulse.vpcf`, `brewmaster_void_pulse_ground_dark.vpcf`, `brewmaster_void_astral_pull_effect.vpcf`) and 5 soundevents (`Hero_Brewmaster.Void.Pulse`, `Hero_Invoker.Tornado.Cast`, etc.), plus `brewmaster_void_astral_pull` texture.
   - Verify `OnProjectileHit` firing after `SwapAbilities` hides `wc_brew_earth_boulder` / `wc_brew_storm_tornado` and `DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION` ordering on `wc_brew_void_pull`.
5. **Treant Living Ents (`treant_cis.vmdl`), Batrider Lasso, BH Wheel & Boss VFX:**
   - Run `resourceinfo.exe` on `models/items/furion/treant/treant_cis/treant_cis.vmdl` to verify melee attack sequence / `AttackAnimationPoint = 0.4` compatibility + check `furion_sprout_treant_spawn.vpcf` / `natures_prophet_treant_ambient.vpcf` CPs.
   - Verify `batrider_flaming_lasso` `"damage"` special key (DPS vs total) and `GetCooldownTimeRemaining()` timing inside `OnAbilityExecuted`.
   - Verify Panorama `BH_KEYCODE_MAP` non-`W` binds and `Quickcast on Key Down` frame-0 behavior (documented honestly in `winter.js` and `PLAYTHROUGH_GUIDE_R7.md`).
   - Verify remaining boss particle CPs (ET 1216u square stomp markers, AA/Enigma 3750u gravity/Ghosts Calling 3000u).
6. **Atomic Install:** Run `powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestPath handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json` (verifies all 4 hard guards & SHA-256).
