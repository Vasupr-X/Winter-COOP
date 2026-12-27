# Independent Red-Team Review Summary — `r7-pkg8c-final`

- **Request ID:** `r7-pkg8c-final`
- **Branch:** `dev/r7-pkg8-l3fixes`
- **Base Ref:** `05a049a` *(frozen installed Package 7 baseline on `dev/r7-trunk`)*
- **Reviewed Commit SHA:** `0f86449facb97147d4b541f99b045f4103750938` *(gameplay/map/materials/KV/Panorama unchanged since `1783ae7159c4e0f5fa004522020270e65413eebe`; `fc524e3` and `0f86449` update `tools/` only)*
- **Reviewed Tree SHA:** `4a572757e9b4283e170d09c6a50bcee2f0886636`
- **Verdict:** `APPROVE_FOR_PLAYTEST`
- **Review Family:** `SAME_FAMILY_FALLBACK` *(third-party Claude Opus quota unavailable; independent read-only `wc-reviewer` Red-Team audits conducted across all waves with multi-round fix verification)*

## Actual Completed Review Rounds Leading to `1783ae7159c4e0f5fa004522020270e65413eebe`

1. **Pre-Package 8c Foundation (`d2a99d5`, reviewed previously):**
   - Two-stream `wc-reviewer` Red-Team audits (`APPROVE`, `0 CRITICAL, 0 MAJOR`) covering L3 Package 7 fixes (`court.vmat` specular + RERL fail-closed checks, Client-VM safety, Elder Titan graph-connected floor destruction, Lich Reverse-Huskar & mana-only recovery, 208/253 snowflakes, Ogre/Jakiro/Razor/Mirror polish).
2. **Wave 1 Red-Team Audits (`b09311c`, `1f707ee`, `d4c7260`, `91715eb` -> fixed in `5f92aab`):**
   - **Part 1 (Native Hero Wearables & Drow Ranger Vertical Overhaul):** Audited `"DisableWearables" "0"`, non-destructive `EF_NODRAW = 32` in `wardrobe.lua`, `MegaMeepo` KV swap, `L1_HERO_DISABLE_WEARABLES` / `L1_UNIT_WEARABLE_ITEMDEF` (`89/89`), and all 4 Drow gifts (`frostivus_snowman.vmdl`, `Ice Shards`, sliding `Multishot`, Marksmanship marks, `modifier_wc_drow_hypothermia`).
   - **Part 2 (`inner_3840` 8×8 Option A & Lich `15%/25%` Current Vital Mana):** Audited `64` tiles `480×480` (`±1920`), `32/64` inclusive threshold, `world_bounds ±6144`, `aaa4666` backing, and `second_lich.lua` / `modifier_wc_blue.lua` (`2000 → 1700 → 1445 → 1084`).
   - **Resolution (`5f92aab`):** All 5 `MAJOR` findings and minor findings resolved (Lich orbit, Lycan shapeshift, Meepo swap, Drow hypothermia Client-VM, Marksmanship).
3. **Wave 2 & Wave 3 Red-Team Audits (`a10fbf1`..`5cc23fa` -> fixed in `bc7d9f3`/`d64a4ab`/`7413c7a`/`1783ae7`):**
   - **Part 1 (3 Physical Trade Merchants, 7 Approved NPCs, Economy, Snowflakes, Progression):** Initial audit found `5 CRITICAL` and `9 MAJOR` defects (NPC authorization, sell/escrow anti-dupe, Phoenix one-time & Client-VM safety, Oracle `report_max == 0` truthiness, Master destroy/claim, Timber multi-tick, panic MS, trial timers, `pendingBuy` rollback, Panorama/Phoenix hygiene).
   - **Part 2 (16 Hero Fixes, Bosses, Encounters, AI, Evac):** Initial audit found `4 MAJOR` defects (`second.lua` `Vector` userdata in `toXY`, Batrider `F.spin` grace, overlapping Juggernaut wards, `Evac.state.contextThinkDrivenAt`) + Treant leash guard.
   - **Re-Review Part 2 (`d64a4ab`):** Confirmed all 4 `MAJOR` defects and Treant guard fixed — **`APPROVE`** (`0 CRITICAL, 0 MAJOR`).
   - **Re-Review Part 1 (`d64a4ab` -> `7413c7a` -> `1783ae7`):** First re-review confirmed C1–C5 and most MAJORs, leaving 3 remaining MAJORs fixed in `7413c7a`; final re-review at `7413c7a` confirmed those 3 MAJORs fixed and noted 2 final edge items (Timbersaw `activeTrees` sparse-array cleanup and `rollbackPendingBuy` hero stat re-apply / inherited flakes), both resolved directly in `1783ae7` (along with rest-NPC restore & `masterEscrow` payout on wipe-save and Ogre inflictor check).

4. **`tools/` Real Valve `resourceinfo.exe -all` RERL Parser, Binary `RERL` Cross-Check & Quarantine/Resume (`fc524e3`):**
   - **Root cause reproduced:** `Get-ResourceInfoRerlVtexDeps` and `Split-ResourceInfoBlocks` failed on real Dota 2 `resourceinfo.exe -all` output (`--- Resource External Refs: ---`, `-- Block 0: RERL Size: ...`, `--- RERL Block (ResourceExtRefList_t) ---`, `ResourceRefInfoList (N):`, `<16hex> - "<path>"`, `--- RED2 Block (CResourceEditInfo) ---`) for both `court.vmat_c` and `winter_coliseum.vmat_c`.
   - **Fix & Red-Team audit (`wc-reviewer`, `pro`):** Updated `Get-ResourceInfoRerlVtexDeps` (strict count & cross-section consistency, zero `RED2`/`DATA`/`INSG` bleed, fail-fast on corrupt/usage/empty output), added pure-PowerShell Source 2 binary `RERL` cross-check (`Get-CompiledResourceBinaryRerlVtexDeps`), updated `Split-ResourceInfoBlocks`, and added safe unverified quarantine + `-ResumeFromQuarantine` in `tools/build_local_artifacts.ps1`. Round 1 flagged `3 MAJOR` security/provenance gaps (`mapgen` smuggling in quarantine, unsafe `-QuarantineDir` / leaf-only reparse-point check, incomplete per-target `compile_exit_codes` / duplicate canonical keys); all 3 MAJORs fixed and verified in Round 2 -> **`APPROVE_FOR_PLAYTEST`** (`0 CRITICAL, 0 MAJOR`).

5. **`tools/` Real Valve `RERL` `->` Separator Fix (`0f86449`):**
   - **Root cause:** Real Valve `resourceinfo.exe -all` prints `->` between the 16-hex ID and quoted path (`097D150E77772737 -> "materials/wc_frost/court_tga_d97bc73d.vtex"`), whereas the CLI chat transport previously stripped `>` so earlier fixtures saw `-`.
   - **Fix & Review (`wc-reviewer`, `pro`):** Updated `$quotedRefEntryPattern` (`tools/local_build_contract.ps1:343`) to accept `->` (while retaining `-` compatibility and rejecting `--`/corrupt separators), updated verbatim `->` fixtures in `tools/test_installer.ps1` and `tools/test_catalog_exporter.ps1`, confirmed `-ResumeFromQuarantine` from `fc524e3` safely resumes all 10 quarantined artifacts with 0 recompilations -> **`APPROVE_FOR_PLAYTEST`** (`0 CRITICAL, 0 MAJOR`).

## Observed Automated Verification on `0f86449facb97147d4b541f99b045f4103750938`

- `tools/run_validators.ps1`:
  - **`L1_STATIC`: PASS** (`12 PASS, 0 FAIL, 1 WARN` pre-existing `L1_TICK_RATE_5HZ`; `L1_HERO_DISABLE_WEARABLES=PASS`, `L1_UNIT_WEARABLE_ITEMDEF=PASS (89/89)`, `L1_MODIFIER_API_CONTRACT=PASS (212 Lua / 148 modifiers / 311 entries)`).
  - **`L2_MOCK_LUA`: PASS** (`96 PASS, 0 FAIL, 1 WARN` pre-existing `7` legacy wrappers; `246` TestTools actions; `52 wc_*` classes under Client-VM; `L2_PANORAMA_JS_HYGIENE=PASS`; ET `inner_3840` pacing `39.1s..43.6s`).
- `tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_3840`: **PASS** (`et_tiles=64`, `480×480`, `±1920`, `world_bounds ±6144`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- `tools/test_installer.ps1`: **PASS** (`47 PASS, 0 FAIL` — includes real Valve RERL parser & negative cases, real `.vmat_c` binary RERL reader, quarantine/resume E2E, and MAJOR #1–#3 security guards).
- `tools/test_catalog_exporter.ps1`: **PASS** (`28 PASS, 0 FAIL` — includes `T19_valve_named_block_header_rerl_red2_isolation`).
- `tools/check_hall_dressing.lua`: **PASS** (`8 PASS, 0 FAIL`).
- `tools/check_mirror_copies_polish.lua`: **PASS** (`16 PASS, 0 FAIL`); `tools/check_ogre_polish.lua`: **PASS** (`9 PASS, 0 FAIL`); `tools/check_jakiro_razor_polish.lua`: **PASS** (`10 PASS, 0 FAIL`); `node --check winter.js`: **PASS** (`exit 0`).
- `L3_ENGINE_TECH` & `L4_AUTHOR_PLAYTEST`: Pending Codex local compile/probe (`docs/CODEX_L3_COMPACT_RUNBOOK.md`) and owner manual acceptance.
