# Codex L3 Compact Runbook (Quota-Saving, Zero-GUI Protocol)

> **Purpose:** Execute ALL pending `L3_ENGINE_TECH` verification for the cumulative **`dev/r7-pkg8-l3fixes`** package (**Package 8c**) in **ONE** compile, **ONE** atomic install *(only after explicit owner approval)*, and **ONE** automated console/VScript probe outputting **ONE** compact report file.  
> **Target Frozen Code Commit:** `reviewed_commit_sha = 0f86449facb97147d4b541f99b045f4103750938` (`reviewed_tree_sha = 4a572757e9b4283e170d09c6a50bcee2f0886636`) on branch **`dev/r7-pkg8-l3fixes`**. *(Gameplay/map/materials/KV/Panorama unchanged since `1783ae7159c4e0f5fa004522020270e65413eebe`; `fc524e3` and `0f86449` fix `tools/` Valve `resourceinfo.exe -all` RERL parsing [including verbatim `->` separator], binary RERL cross-check, and safe quarantine/resume. Docs/handoff commit on top adds zero changes under `files-mentioned-by-the-user-dota/` or `tools/`.)*  
> **Handoff Request / Review ID:** `ReqId = r7-pkg8c-final` (`handoff/requests/r7-pkg8c-final.json`, `handoff/reviews/r7-pkg8c-final.json`).  
> **Currently Installed Owner Build (Keep Backup!):** Package 7 on `dev/r7-trunk` (`05a049a496121e74591aab890a3c8f8877753c14`).  
> **Strict Quota & Safety Rules:**
> - **NO** manual GUI clicking tours, **NO** screenshot galleries, **NO** exploratory gameplay edits inside the L3 session.
> - **NO** agent plays Dota 2 for `L4_AUTHOR_PLAYTEST` (visual DX11 cyan-glare, portrait framing, and HUD feel belong strictly to the owner).
> - Stop immediately on the first fail-closed guard error and return the verbatim log excerpt.

---

## Step 1 — Single Compile & Real RERL Sample (`tools/build_local_artifacts.ps1`)

Run from the clean, review-approved checkout (replace `<RepoRoot>`, `<DotaRoot>`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\build_local_artifacts.ps1" `
  -ReqId "r7-pkg8c-final" `
  -RepoRoot "<RepoRoot>" `
  -DotaRoot "<DotaRoot>" `
  -GeometryProfile "inner_3840" `
  -CompileTargets "map,panorama"
```

**Verify & record (exact stdout only):**
1. Exit code `0` and manifest written at `handoff\builds\r7-pkg8c-final.build.json` with `geometry_profile: "inner_3840"`.
2. `court_vmat_g_tspecular_<8hex>.vtex_c` exists in `output_hashes` (any superseded hash listed in `deleted_obsolete_outputs`).
3. `RERL check PASS` printed for both `materials/wc_frost/court.vmat_c` and `materials/overviews/winter_coliseum.vmat_c`.
4. **Save ONE verbatim `resourceinfo.exe -all` RERL excerpt** for `court.vmat_c` (block header + texture dependency lines) into the final report.
5. Confirm `winter_coliseum.vpk` / `winter_coliseum.txt` overview (`-6144, 6144, scale=12.0`) and Panorama (`winter.js`, `winter.css`, `winter.xml`) compiled cleanly with `0` errors.

*(Do NOT pass `-RunMapGen` — `inner_3840` `winter_coliseum.vmap` [64 tiles `et_tile_0_0..7_7`], `court.vmat`, and `overviews/winter_coliseum.*` are already pre-generated in `1783ae7`.)*

---

## Step 2 — Single Atomic Install *(ONLY After Explicit Owner Approval)*

Keep the installed **Package 7 (`05a049a`)** backup intact via a dedicated external `-BackupDir` (do NOT overwrite or delete older backups):

```powershell
# Optional dry-run first:
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\process_handoff.ps1" `
  -ReqId "r7-pkg8c-final" -RepoRoot "<RepoRoot>" -DotaRoot "<DotaRoot>" -BackupDir "<BackupDir>" `
  -BuildManifest "<RepoRoot>\handoff\builds\r7-pkg8c-final.build.json" -WhatIf

# Real atomic install (owner-approved only):
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\process_handoff.ps1" `
  -ReqId "r7-pkg8c-final" -RepoRoot "<RepoRoot>" -DotaRoot "<DotaRoot>" -BackupDir "<BackupDir>" `
  -BuildManifest "<RepoRoot>\handoff\builds\r7-pkg8c-final.build.json"
```

**Verify:** exit `0`, `handoff\results\r7-pkg8c-final.result.json` has `install_status: "COMMITTED"`, `validators_exit: 0`, and `backup_dir` populated (preserving Package 7 `05a049a`).

---

## Step 3 — Single Automated Console/VScript Probe (`l3_probe_report.json`)

Execute **one** non-interactive Source 2 Tools console probe run and write **all** checks below into **ONE** compact artifact (`l3_probe_report.json` or `engine_probe.txt`, ≤ ~220 lines). *No clicking, no screenshot tours, no gameplay acceptance.*

### Required Probe Sections
1. **Boot & Log Hygiene (`engine.txt` scan):**
   - `client_vm_ability_errors`: count of `GetManaCost` / `GetCastRange` / `GetCooldown` Lua errors on Client VM (expected `0`).
   - `attach_attack1_errors`: count of `Missing Attachment attach_attack1` on `tiny_empty.vmdl` (expected `0`).
   - `env_cubemap_errors`: count of `env_cubemap` `ERROR_FILEOPEN` lines (expected `0`).
   - `razor_tower_attach`: attachment lookup result on `radiant_tower001.vmdl` (`attach_hitloc` index / `fallbackZ`).
   - `shop_universal_init`: confirm `universalShop` auto-initializes in `test` mode with `rerollCost == 100`.
2. **`inner_3840` `8×8` GridNav & Profile Auto-Detection (`hall.lua`, `arena_cfg.lua`):**
   - Confirm `ArenaCfg.detectFromMap()` detects `et_tile_7_7` → `profile=inner_3840` (`64` tiles `et_tile_0_0..et_tile_7_7`, walkable curb `±2040`, outer colosseum `±4880`, `world_bounds ±6144`).
   - Capture all **12** `[Winter] nav ... path=true|false` lines; report `passed / 12` (expected `12/12 path=true`).
3. **Native Hero Wearables & Portraits (`npc_heroes_custom.txt`, `wardrobe.lua`, `hall.lua`):**
   - `WARDROBE_STRIP_count`: confirm **`0`** destructive `dota_item_wearable` deletions (`WARDROBE_STRIP=0`; hiding uses `EF_NODRAW = 32` only).
   - `wardrobe_spawn_line`: verbatim `WARDROBE_SPAWN` line (`req`, `actual`, `fallback`, `model`) from Mirror Copy spawn.
   - Confirm hero default wearables render intact (zero chopped-up "огрызки"), `89` `Creature.AttachWearables` entries load without missing-model errors, and `Mephistopheles` 7 `FollowEntity` default Doom `.vmdl`s attach cleanly (`hall.lua:40-48`).
   - Confirm `MegaMeepo` KV swap / `portraits_custom.txt` load cleanly with no missing portrait texture spam.
4. **Drow Ranger Vertical Overhaul (`second_drow.lua`, `winter.js:3304-3337`):**
   - Confirm `frostivus_snowman.vmdl` spawns at expected scale/offset & cleans up cleanly.
   - Confirm `Ice Shards` wall (`tusk_ice_shards_*` CPs + `point_simple_obstruction` disable/remove) blocks pathing and emits zero entity-slot errors.
   - Confirm sliding `Multishot` (`modifier_wc_drow_slide`, `drow_multishot_proj_*`) and Panorama `GameUI.GetScreenWorldPosition` cursor-to-world conversion (`winter.js:3304-3337`) return valid coordinates without JS errors.
5. **Lich Current Vital Mana (`15% / 25%`) Engine Contract Probe (KB §17.12–§17.13):**
   - `override_ability_manacost`: test `MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL("AbilityManaCost")` + `_VALUE` on a native Lich ability — verify live cast cost & tooltip update along **`2000 → 1700 (300) → 1445 (255) → 1084 (361)`** and `CustomTransmitterData` sync cadence.
   - `negative_health_bonus`: test negative `MODIFIER_PROPERTY_HEALTH_BONUS` (STR HP/regen cancelled without breaking `SetHealth` / death).
   - `disable_healing`: confirm `MODIFIER_PROPERTY_DISABLE_HEALING` return behavior on Lich.
   - `healing_filter`: confirm `SetHealingFilter` exists/fires on: (a) HP heal (`Mekansm` / `Heal`), (b) mana restore (`Arcane Boots` / `GiveMana`), (c) combined item (`Guardian Greaves` / `Bottle`).
   - `set_health_behavior`: confirm `SetHealth(v)` clamping & death behavior when `v <= 0` vs `v == 1`.
6. **Physical Trade Merchants, 7 NPCs & Combat Filter Probes (`hall.lua`, `npcs.lua`, `npc_modifiers.lua`, `support.lua`):**
   - Verify 3 physical merchants spawn in West/East/Bottom (`merchant_west`, `merchant_east`, `merchant_bottom` + `shopkeeper_store001.vmdl`).
   - Verify all **7** test-mode NPCs spawn simultaneously (`master`, `oracle`, `mephistopheles`, `yaykin`, `timber`, `ogre_magi`, `phoenix`) + Old Year on North throne (`y = 5040`, `wk_taunt_throne`, 6 King Kringle wearables + `attach_weapon` ambient FX).
   - `report_max_callback`: verify exact engine `params.report_max` value (`0` vs `1` vs `nil`) passed into `GetModifierIncomingDamageConstant` for Oracle Tower barrier (`npc_modifiers.lua:422-427`).
   - `entindex_inflictor`: verify `e.entindex_inflictor_const` resolves to valid ability handle in `SetDamageFilter` (`support.lua:1229` & Ogre/boss attribution).
7. **Io & Batrider Engine Probes (`support.lua`, `modifier_wc_lasso_reverse.lua`):**
   - `io_portal_refresh`: verify `portalFxA` periodic refresh (`support.lua:1497-1502`) produces zero leaks/flicker errors, and verify **Storm Hammer Empathy** damage-filter split behavior (no double split / clean CC interaction).
   - `batrider_flaming_lasso`: verify real HMC / `modifier_batrider_flaming_lasso` & `_self` removal on boss reverse-lasso (`modifier_wc_lasso_reverse.lua:42-48`), plus `CP0/CP1 attach_hitloc` visual attachment (`support.lua:1862`) and `damage` KV meaning (DPS vs total, `support.lua:2192`).
8. **`second.lua` `Vector` Userdata Probe (`second.lua:149-167`):**
   - Execute a real `ExecuteOrderFilter` order and confirm `toXY(p)` reads real Source 2 `Vector` userdata (`p.x`, `p.y`) and forwards non-nil telemetry to `PlayerProfiler.recordMatchAction` without errors.
9. **Snowflakes 5-Case `OVERRIDE_ABILITY_SPECIAL` + Remaining 37 L3 Probes + `item_relic` vs `item_sacred_relic`:**
   - **5-case `OVERRIDE_ABILITY_SPECIAL`:**
     - Passive: `sven_great_cleave` (`cleave_distance`) / `drow_ranger_marksmanship` (`chance`, `bonus_damage`).
     - Innate passive: `templar_assassin_inner_peace` (`max_hp_regen`, `max_mana_regen`) / `drow_ranger_trueshot` (`trueshot_agi_bonus`) / **`primal_beast_colossal`** *(already wired via `primal_beast_18` in `momentum.lua:91` — verify passive refresh without re-adding!)*.
     - Channel KV header: `pudge_dismember` (`AbilityChannelTime`) / `primal_beast_pulverize` (`channel_time`) / `lich_sinister_gaze` (`AbilityChannelTime`, `channel_duration`).
     - Charge restore KV header: `techies_land_mines` (`AbilityChargeRestoreTime`).
     - Spawned ward/mine NPC: `techies_land_mines` (`radius`, `damage`) / `templar_assassin_psionic_trap` (`trap_bonus_damage`, `movement_speed_min`, `movement_speed_max`).
   - **Patch-7052 Modifier & KV Name Dump (`FindAllModifiers()` + `GetAbilityName()` + `GetSpecialValueFor`):**
     - `pudge_meat_shield` vs `pudge_flesh_heap` active buff modifier name.
     - `primal_beast_onslaught` stun debuff modifier name (`ft.ability`: `onslaught` vs `_release`, unlocks `primal_beast_2` check) & `primal_beast_uproar` roared self-buff modifier name.
     - `lycan_howl` enemy debuff modifier name, `lycan_shapeshift` in `SetModifierGainedFilter`, & `npc_spawned` wolf unit names.
     - `sven_warcry` & `sven_gods_strength` in `SetModifierGainedFilter`.
     - `templar_assassin_refraction_damage` vs `_absorb`, `templar_assassin_meld` armor debuff modifier name, Psionic Trap slow modifier name, & 9 shield special-value keys (Gift 1).
     - `techies_reactive_tazer` buff modifier name & `brewmaster_drunken_brawler` stance / `brewed_up` modifier names.
     - `lich_frost_shield` (`interval` KV key + attacker attribution), `chen_hand_of_god` (`hot_duration` KV key), `earth_spirit_magnetize` (`damage_interval` key), and `wisp_relocate`/`wisp_equilibrium` keys when G4/G3 are OFF (`wisp_12`, `wisp_13`).
   - **Item KV Name Check:** confirm whether live engine/d2vpkr creates `item_relic` or `item_sacred_relic` (`snowflakes.lua:111-113` currently aliases both to `attack_damage = 55`).

---

## Step 4 — Return Contract (Single Reply)

Return only:
1. Build exit code, manifest path, `geometry_profile`, `court_vmat_g_tspecular_*.vtex_c` filename, and verbatim `resourceinfo.exe -all` RERL excerpt.
2. Install exit code, `install_status`, and `backup_dir` *(if Step 2 was owner-authorized)*.
3. Path to `l3_probe_report.json` (or `engine_probe.txt`) with one compact summary table of `PASS / FAIL / VALUE` per probe item (sections 1–9).
4. Any unexpected engine errors verbatim — **do NOT patch addon Lua/JS/KV inside this L3 run.**
