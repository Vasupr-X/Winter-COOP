# Independent Design-First Red-Team Review — Playtest Package 7 Forensic Recovery (`r7-pkg7-forensic-recovery`)

- **Reviewed Commit SHA (`reviewed_commit_sha`):** `d45ae2a2f8901edbe37ea3da04f5a568f9cae112`
- **Reviewed Tree SHA (`reviewed_tree_sha`):** `9fee89f7c610e872bc4cb6911aed72cff0eb76a3`
- **Base Ref:** `af65ad1` (`dev/r7-trunk`; `main` untouched at `f38d2b796445f9e38dc33f10aef3b407de8aa69d`)
- **Verdict:** **`APPROVE_FOR_PLAYTEST`** (0 `CRITICAL`, 0 `MAJOR` after Round 2 re-verification of all 10 caught MAJOR findings)
- **Review Family:** `SAME_FAMILY_FALLBACK` (two independent strictly read-only `wc-reviewer` Red-Team auditors: Stream A — Arena/Bosses/Ghosts/Models; Stream B — Heroes/Native References/Panorama HUD; third-party Claude quota exhausted).

---

## 1. Automated Verification Results (4-Tier Separation)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** `PASS` — `121` tiles (`11×11×480`, `half=240`, `originZ=-168`), `world_bounds ±6144`, `dota_nav_walkable [-2640..2640]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5` (`A=2640, W=2704`), `overview=(-6144, 6144, scale=12.0)`.
- **`L1_STATIC` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS` (204 Lua files, 5 KV files, `L1_MODIFIER_API_CONTRACT`: 124 modifier declarations / 246 entries, `L1_AUTHOR_RULING_ET` PASS).
- **`L2_MOCK_LUA` (`tools/run_validators.ps1`):** `PASS` — `0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 89 PASS` (all 32 linked Client-VM modifier files PASS, 226 `WinterTestTools` actions, updated behavioral tests replacing all 5 harmful legacy assertions).
- **Catalog Exporter Harness (`tools/test_catalog_exporter.ps1`):** `PASS` — `0 FAIL, 15 PASS` (including `enemy_hero_refs_parsed_into_items_subset`).
- **Validator Mutation Harness (`tools/test_validators.ps1`):** `PASS` — `0 FAIL, 14 PASS`.
- **Installer & Provenance Harness (`tools/test_installer.ps1`):** `PASS` — verified clean on `d45ae2a`.
- **`L3_ENGINE_TECH`:** `PENDING` — Full VMAP (`inner_5280`) + Panorama + material compile via `tools/build_local_artifacts.ps1 -GeometryProfile inner_5280` (cannot reuse `enlarged_9000` artifacts!), atomic install via `tools/process_handoff.ps1`, optional 1-command `export_dota2_catalog.ps1` re-export, and targeted L3 Particle Editor / live console checks below.
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` — Exclusively owner in-game verification; **no visual or gameplay defect is declared resolved until L4 passes.**

---

## 2. All 10 Red-Team MAJOR Findings Caught in Round 1 and Verified Fixed in `d45ae2a`

### Stream A (Arena, Bosses, Ghosts, Models)
1. **A-M1 (`titan_splitter.lua:27-45`):** `radial_fissure` outer square sides (`3600u`) exceeded `splitterLength` (`2400u`) and detonated `610u` before `CP1` arrived → subdivided every side into chunks `<= c.splitterLength` (`2400 + 1200`).
2. **A-M2 (`enigma.lua:95-97,457-505`):** Scepter pull ring (`2440u`) diverged from pull radius (`3750u`) → unified `effectivePullRadius(mgr) = math.min(scepterPullRadius, arenaLimit(mgr))` across `ringsFx`, `fieldFx`, `perimeterFx`, `syncScepterPull()`, and modifier `radius`.
3. **A-M3 (`enigma.lua:739-812`):** Stationary `npc_dota_thinker` hazard if Source 2 ignores HMC on thinkers → detects zero displacement after `0.2s` / 2 stuck checks, removes mover modifier, logs warning, and drives manual `SetAbsOrigin` + `CP0`/`CP2`.
4. **A-M4 (`treant.lua:907-1055`):** Duplicate untracked tree spawn if `CreateTempTreeWithModel` returns `nil` before frame-0 GridNav indexing → restricts `CreateTempTree` fallback strictly to `not ok` / nil API and adds a single 1-tick (`0.05s`) deferred `pendingGridBind` scan.
5. **Minors Fixed:** `titan_splitter.lua:130-137` + `titan_modifiers.lua:101-119,159-200` (`modifier_wc_et_fall` skip + `canSettleSplitterPull` guard); `filter_manifest.json` (`treant_cis.vmdl`, removed `ice_blast_initial.vpcf`, added 11 missing active VPCFs).

### Stream B (Heroes, Native References, Panorama HUD)
6. **B-M1 (`winter.js:196,1470-1539`):** Duplicate 60 FPS `$.Schedule(0, lichHudTick)` loops on Gift 4 toggle → monotonic `lichHudGen` generation guard rejects stale callbacks.
7. **B-M2 (`winter.js:984-1009,1059-1094,1166-1292`):** Slot-index `#ManaCost` cache stamped Frost Shield `"100"` onto `wc_exit` and reverted leveled Q → `abName`-keyed slot tracking + live `Abilities.GetManaCost(abIdx)` restore.
8. **B-M3 & B-M4 (`second.lua:57-102,133`):** Wrong `text=` key in `wc_ui_feedback`, missed `VECTOR_TARGET_POSITION` (`wc_snow`), blocked `CAST_TOGGLE_AUTO`, and un-scoped summons → unified `isBlockedLichVitalOrder(e)` covering all 5 cast orders, excluding `CAST_TOGGLE_AUTO`, verifying Lich ownership, and emitting `category="vital_mana"` + `message="Недостаточно жизненной маны"`.
9. **B-M5 (`winter.js:202-208,904-982,1099-1275,1440-1468`):** Uncached 60 FPS `FindChildTraverse` & missing `IsValid()` → `lichHudPanelCache` + `isPanelValid(p)` guards.
10. **B-M6 (`support.lua:15-17,82-161`):** Silent loss of native Thunder Clap damage/slow if hidden C++ `o:OnSpellStart()` is nil/fails → explicit fallback applies native `damage`, `modifier_brewmaster_thunder_clap`, and `Hero_Brewmaster.ThunderClap`; module-load `X.fx.walrusPunch`/`walrusKick`.
11. **Minors Fixed:** `modifier_wc_bh_poisons.lua` (`PATTACH_POINT_FOLLOW` on `"attach_hitloc"` + `-15 AS` comment); `second_drow.lua:241` (`EndChannel(false)` on natural completion).

---

## 3. Explicit `UNVERIFIED_L3` Watch Items for Local Codex / Owner L4

1. **Map & Panorama compile (`inner_5280`):** Full `resourcecompiler.exe` compile (`winter_coliseum.vmap`, `court.tga`, `winter_coliseum.tga`, `winter.{xml,css,js}`), plus GridNav check along `±2640` / `±2672` half-cell seam.
2. **Hero Portraits (`wardrobe.lua`):** Verify whether `SpawnEntityFromTableSynchronous("dota_item_wearable", {model=m})` + `FollowEntity(h, true)` renders inside Dota's native animated portrait without `CEconItem` data (and check `AttachWearables` on all 6 bosses/Old Year + 6 modular enemies).
3. **Lich Native HUD (`winter.js`):** Verify native `#health_mana` child IDs (`ManaContainer`, `HealthContainer`, `HealthProgress_Left/Right`, `HealthLabel`, `HealthRegenLabel`), `#Ability0..5` (`ManaCost`, `AbilityImage`), `Abilities.GetManaCost` behavior under `MANACOST_PERCENTAGE_STACKING=100`, and `#LichOverheadBar` DPI/offset alignment.
4. **Live Console / Particle Editor checks (batched):**
   - `Treant`: verify `[WC][Treant] forest spawned ...` counters (`createdModel`, `gridFound`, `failed`).
   - `Brewmaster`: verify `wc_clap` launches creeps + kicks Brewmaster (`ApplyVerticalMotionController`/`ApplyHorizontalMotionController` + whether `o:OnSpellStart()` ran or fallback triggered).
   - Binary `.vpcf_c` CPs for: `lich_chain_frost.vpcf`, `lich_chain_frost_frostbound_marker.vpcf`, `tusk_ice_shards_{projectile,model,base,crystal,ground_burst}.vpcf`, `drow_multishot_proj_linear_proj.vpcf`, `tusk_walruspunch_tgt.vpcf`, `tusk_walruskick_tgt.vpcf`, `enigma_blackhole.vpcf`, `enigma_gravity_effect*.vpcf`, `death_prophet_spiritsiphon.vpcf`, `muerta_calling_*.vpcf`, `wisp_relocate_marker_ti7[_endpoint].vpcf`, `batrider_oil_pool[_color].vpcf`, `batrider_flamebreak.vpcf`, `gyro_calldown_marker.vpcf`, `venomancer_poison_debuff.vpcf`, `lich_slowed_cold.vpcf`, `bane_enfeeble.vpcf`, `elder_titan_earth_splitter.vpcf`.
