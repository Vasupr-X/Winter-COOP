# Codex L3 Compact Runbook (Quota-Saving, Zero-GUI Protocol)

> **Purpose:** Execute ALL pending `L3_ENGINE_TECH` verification for the cumulative **`dev/r7-pkg8-l3fixes`** package in **ONE** compile, **ONE** atomic install (only after owner approval), and **ONE** automated console/VScript probe outputting **ONE** compact report file.  
> **Strict Quota Rules:**
> - **NO** manual GUI clicking tours, **NO** 16-screenshot galleries, **NO** exploratory gameplay edits inside the L3 session.
> - **NO** agent plays Dota 2 for `L4_AUTHOR_PLAYTEST` (visual DX11 cyan-glare check & HUD aesthetics belong to the owner).
> - Stop immediately on the first fail-closed guard error and return the verbatim log excerpt.

---

## Step 1 — Single Compile & Real RERL Sample (`tools/build_local_artifacts.ps1`)

Run from the clean, review-approved checkout (replace `<ReqId>`, `<RepoRoot>`, `<DotaRoot>`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\build_local_artifacts.ps1" `
  -ReqId "<ReqId>" `
  -RepoRoot "<RepoRoot>" `
  -DotaRoot "<DotaRoot>" `
  -GeometryProfile "inner_5280" `
  -CompileTargets "map,panorama"
```

**Verify & record (exact stdout only):**
1. Exit code `0` and manifest written at `handoff\builds\<ReqId>.build.json`.
2. `court_vmat_g_tspecular_<8hex>.vtex_c` exists in `output_hashes` (and any superseded old hash is listed in `deleted_obsolete_outputs`).
3. `RERL check PASS` printed for both `materials/wc_frost/court.vmat_c` and `materials/overviews/winter_coliseum.vmat_c`.
4. **Save ONE verbatim `resourceinfo.exe -all` RERL excerpt** for `court.vmat_c` (block header + texture dependency lines) into the final report so future parser tests match Valve's exact output format.

*(Do NOT pass `-RunMapGen` unless `winter_coliseum.vmap` / `court.vmat` / `winter_coliseum.vmat` changed — it is already pre-generated in the commit.)*

---

## Step 2 — Single Atomic Install *(ONLY After Explicit Owner Approval)*

Keep the Package 7 (`05a049a`) backup intact by pointing `-BackupDir` at the dedicated external backup folder (do NOT delete older backups):

```powershell
# Optional dry-run first:
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\process_handoff.ps1" `
  -ReqId "<ReqId>" -RepoRoot "<RepoRoot>" -DotaRoot "<DotaRoot>" -BackupDir "<BackupDir>" `
  -BuildManifest "<RepoRoot>\handoff\builds\<ReqId>.build.json" -WhatIf

# Real atomic install:
powershell -NoProfile -ExecutionPolicy Bypass -File "<RepoRoot>\tools\process_handoff.ps1" `
  -ReqId "<ReqId>" -RepoRoot "<RepoRoot>" -DotaRoot "<DotaRoot>" -BackupDir "<BackupDir>" `
  -BuildManifest "<RepoRoot>\handoff\builds\<ReqId>.build.json"
```

**Verify:** exit `0`, `handoff\results\<ReqId>.result.json` has `install_status: "COMMITTED"`, `validators_exit: 0`, and `backup_dir` populated (preserving Package 7 backup).

---

## Step 3 — Single Automated Console/VScript Probe (`l3_probe_report.json`)

Execute **one** non-interactive Source 2 launch / Tools console probe run and write **all** checks below into **ONE** compact artifact (`l3_probe_report.json` or `engine_probe.txt`, ≤ ~200 lines). *No clicking, no screenshot tours.*

### Required Probe Sections
1. **Boot & Log Hygiene (`engine.txt` scan):**
   - `client_vm_ability_errors`: count of `GetManaCost` / `GetCastRange` / `GetCooldown` Lua errors on Client VM (expected `0`).
   - `attach_attack1_errors`: count of `Missing Attachment attach_attack1` on `tiny_empty.vmdl` (expected `0`).
   - `env_cubemap_errors`: count of `env_cubemap` `ERROR_FILEOPEN` lines (expected `0`).
   - `wardrobe_spawn_line`: verbatim `WARDROBE_SPAWN` line (`req`, `actual`, `fallback`, `model`) from Mirror Copy spawn.
   - `razor_tower_attach`: attachment lookup result on `radiant_tower001.vmdl` (`attach_hitloc` index / `fallbackZ`).
   - `shop_universal_init`: confirm `universalShop` auto-initializes in `test` mode and `rerollCost == 100`.
2. **GridNav Connectivity (`hall.lua:517-525`):**
   - Capture all **12** `[Winter] nav ... path=true|false` lines; report `passed / 12` (expected `12/12 path=true` after universal `snowBacking`).
3. **Lich Vital Mana Engine Contract Probe (for KB §17.12):**
   - `override_ability_manacost`: test `MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL("AbilityManaCost")` + `_VALUE` on a native Lich ability (does `GetManaCost` / UI tooltip / cast cost update?).
   - `negative_health_bonus`: test negative `MODIFIER_PROPERTY_HEALTH_BONUS` (and whether STR HP/regen can be cancelled without breaking `SetHealth` / death).
   - `disable_healing`: confirm `MODIFIER_PROPERTY_DISABLE_HEALING` return behavior on Lich.
   - `healing_filter`: confirm whether `SetHealingFilter` exists/fires on: (a) HP heal (`Mekansm` / `Heal`), (b) mana restore (`Arcane Boots` / `GiveMana`), (c) combined item (`Guardian Greaves` / `Bottle`).
   - `set_health_behavior`: confirm `SetHealth(v)` clamping & death behavior when `v <= 0` vs `v == 1`.
4. **Snowflakes 5-Case `OVERRIDE_ABILITY_SPECIAL` Probe (unlocks remaining 37 L3-pending keys):**
   - Passive: `sven_great_cleave` (`cleave_distance`) / `drow_ranger_marksmanship` (`chance`, `bonus_damage`).
   - Innate passive: `templar_assassin_inner_peace` (`max_hp_regen`, `max_mana_regen`) / `drow_ranger_trueshot` (`trueshot_agi_bonus`) / `primal_beast_colossal`.
   - Channel KV header: `pudge_dismember` (`AbilityChannelTime`) / `primal_beast_pulverize` (`channel_time`) / `lich_sinister_gaze` (`AbilityChannelTime`, `channel_duration`).
   - Charge restore KV header: `techies_land_mines` (`AbilityChargeRestoreTime`).
   - Spawned ward/mine NPC: `techies_land_mines` (`radius`, `damage`) / `templar_assassin_psionic_trap` (`trap_bonus_damage`, `movement_speed_min`, `movement_speed_max`).
5. **Patch-7052 Modifier & KV Name Dump (`FindAllModifiers()` + `GetAbilityName()` + `GetSpecialValueFor`):**
   - `pudge_meat_shield` vs `pudge_flesh_heap` active buff modifier name.
   - `primal_beast_onslaught` stun debuff modifier name (`ft.ability`: `onslaught` vs `_release`) & `primal_beast_uproar` roared self-buff modifier name.
   - `lycan_howl` enemy debuff modifier name, `lycan_shapeshift` in `SetModifierGainedFilter`, & `npc_spawned` wolf unit names.
   - `sven_warcry` & `sven_gods_strength` in `SetModifierGainedFilter`.
   - `templar_assassin_refraction_damage` vs `_absorb`, `templar_assassin_meld` armor debuff modifier name, Psionic Trap slow modifier name, & 9 shield special-value keys (Gift 1).
   - `techies_reactive_tazer` buff modifier name & `brewmaster_drunken_brawler` stance / `brewed_up` modifier names.
   - `lich_frost_shield` (`interval` KV key + attacker attribution) & `chen_hand_of_god` (`hot_duration` KV key).

---

## Step 4 — Return Contract (Single Reply)

Return only:
1. Build exit code, manifest path, `court_vmat_g_tspecular_*.vtex_c` filename, and verbatim `resourceinfo.exe -all` RERL excerpt.
2. Install exit code, `install_status`, and `backup_dir` (if Step 2 was authorized).
3. Path to `l3_probe_report.json` (or `engine_probe.txt`) with one compact summary table of PASS/FAIL/VALUE per probe item.
4. Any unexpected engine errors verbatim — **do NOT patch addon Lua/JS inside this L3 run.**
