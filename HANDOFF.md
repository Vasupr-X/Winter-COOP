# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Последний проверенный комплексный игровой пакет (Playtest Package 3, `reviewed_commit_sha`):** `a112c5a384e39ddee2107e9069d46826c45c65e0` (`a112c5a`, tree `6b60c88ec6a5630899120a71b65b38216ec8e19b`) — одобрен независимым read-only ревью `wc-reviewer` (`APPROVE_FOR_PLAYTEST`, `SAME_FAMILY_FALLBACK` из-за 5-часового лимита `claude-opus-5-5-high` / `claude-sonnet-5-5-high` `HTTP 429 RESOURCE_EXHAUSTED`; 0 оставшихся блокирующих `CRITICAL`/`MAJOR` дефектов после 3 раундов ревью и закрытия всех 9 замечаний).
  - Отчёт ревью: [handoff/reviews/r7-comprehensive-content-pkg3.json](handoff/reviews/r7-comprehensive-content-pkg3.json) | [handoff/reviews/r7-comprehensive-content-pkg3.md](handoff/reviews/r7-comprehensive-content-pkg3.md)
  - Единый батчевый запрос для Codex (включает всё накопленное из Package 2 + Package 3): [handoff/requests/r7-comprehensive-content-pkg3.json](handoff/requests/r7-comprehensive-content-pkg3.json)
- **Сводка верификации `a112c5a` (4 раздельных уровня):**
  - **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN, 10 PASS`, 156 Lua-файлов; `L1_MODIFIER_API_CONTRACT: PASS` по 108 модификаторам / 211 записям).
  - **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN, 60 PASS`, 226 действий `WinterTestTools`, 15 новых регрессионных наборов `check_*_r7.lua` + `L2_PKG2_ET_COSMETICS_PILOT` + `L2_PKG2_HERO_BLACKBOX_QA` + `L2_WAVE2_IO_BREW_DAMAGE_FILTER`; инфраструктурные стенды без регрессий: `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`).
  - **`L3_ENGINE_TECH`:** `PENDING` (накоплено в едином батче для разового подключения Codex).
  - **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца; ни один агент не запускал Dota 2 / Steam).

## Состав единого комплексного пакета (Package 2 + Package 3, `5c2649f..a112c5a`)

### 1. Elder Titan (заморожен до L4, переносится из Package 2 без изменений)
- **Визуальное завершение (`5c2649f`, одобрен `claude-opus-5-5-high` `CROSS_FAMILY_CLAUDE`):** Part A (3-стадийное разрушение плит, дымка пропасти, падение с фактической высоты, радиальная волна подъёма, звуки) + удалённая Part B (`map-generator/build.cjs`: удалён пол `-832`, тёмная скала `mod_dire_rockwall_000`, глубокая чёрная шахта `materials/models/solids/black.vmat` до `-2048`).
- **Пилот нативной косметики + портрета (`4d31305`, ТОЛЬКО `npc_winter_elder_titan_boss`):** `Creature.AttachWearables` (`26892, 26893, 26894, 26896, 26897`), `useNativeWearables = true`, 0 `et_equipment` `prop_dynamic`, без `portraits.txt` в итерации 1. На остальных героев/боссов пилот **не распространялся**.

### 2. Направление A — Герои R7
- **Package 2 (`4d31305`, без регрессий):** Techies G4 (`check_techies_pinball.lua`), Earth Spirit G1 (`check_earth_spirit_r7.lua`), Drow Ranger G2/G3 + удаление `#Gift5` в `winter.js` (`check_drow_r7.lua`), Chen L0 Divine Favor + G3/G4 (`check_chen_ta_r7.lua`), Templar Assassin G3+G4 призмы (`check_chen_ta_r7.lua`).
- **Batch A1a (`4ea860f`, фиксы `f7590e1`):**
  - **Sven (`896cca4`, `check_sven_r7.lua`):** G1 Storm Hammer якорь при смерти цели (`npc_dota_thinker` + `modifier_wc_sven_anchor`, `speed >= 1`), G3 Warcry плавный толчок крипов (`<= 15u/tick`), G4 врождённая конверсия броня↔атака без рекурсии (`sven_wrath_of_god`).
  - **Juggernaut (`b2542c9`, `check_juggernaut_r7.lua`):** G3 Healing Ward ключ `healing_ward_heal_amount`, Innate `modifier_wc_series` видимость/transmitter, G1 Blade Fury ограниченный возврат (`<= 1200`), `GetGroundPosition`, G4 честный пул 4 зарядов (`20s [П]`, `Z.swap` не затирает КД `wc_steps`, `RefundManaCost` при 0 зарядах, `J.cleanup`).
  - **Pudge и Младший (`a6b7a24`, `check_pudge_r7.lua`):** Innate `+50%` STR (`modifier_wc_pudge_innate`), G2 Rot единый радиус (`c.r`), пассивный Rot VFX/SFX + `modifier_wc_rot_self` (`HEAL_AMPLIFY` + `HP_REGEN_AMPLIFY`), мгновенная проверка тоггла + защита `pudge_dismember` (`not channeling`, `a:StartCooldown(13.0)`), G3 Devour без прерывания, Младший (фланговый→прямой хук, синхронизация КД, `wcForceHookUntil` 0.8s TTL, угроза боссов, подражание отцу, `P.cleanup`).
  - **Lycan (`d56a83c`, `check_lycan_r7.lua`):** R7 Innate Вампирская метка (`modifier_wc_vampiric_mark`, `10% / 1.5s [П]`), удалён незаконный `MinHealth = 1` на Howl и гейт Shapeshift, короткий звук прыжка G4 `"Hero_Lycan.PreAttack"` (`UNVERIFIED_VPK`), `L.cleanup`.
  - **Io (`3a24b23`, `check_io_r7.lua`):** G3 Эмпатия пред-уроновый `SetDamageFilter` + автономная работа через нативный `wisp_tether`, строгий `SetModifierGainedFilter` (фильтр AoE/self-state/consumable/knockback/non-unit-target, без обрезания длительности), G1 `wc_link` фильтры/КД/мана/Tether MS/2-сегментная линия Shard через портал, G2 `wc_rotate`, G4 `wc_move` персистентный `dome` FX + 12с КД + 20 Гц thinker без само-ТП `bigspirit` + `I.cleanup`.
- **Wave 2 — Batch A1b + Batch A2 (`f7590e1`, 2-pass фильтр `995e48d`):**
  - **Brewmaster (`0b79c26`, `check_brewmaster_r7.lua`):** G4 последовательные Духовные Оболочки (`earth 75% -> fire 50% -> storm 25% -> Scepter void 5% HP/50% evasion/-75% DR`, один таймер, нативный `brewmaster_primal_split` сохранён), Innate отсрочка урона (`30%/50%` Shard по §17.3.16, `pcall`-защищённый таймер тиков), G1 `wc_clap` `NO_TARGET` + VFX/урон, G3 боковой дрифт без перехвата приказов, исключение 6 устаревших R6 снежинок, `B.cleanup`.
  - **Детерминированный 2-pass `SetDamageFilter` (`addon_game_mode.lua` + `L2_WAVE2_IO_BREW_DAMAGE_FILTER`):** Pass 1 Brewmaster (защита от повторного стаггера + немедленный `return false` при срабатывании Оболочки) → Pass 2 Io Эмпатия только если `not isBrewStagger`.
  - **Puck и Silencer (`ae69e0e`, `check_puck_silencer_r7.lua`):** Puck G3 Phase Shift Shard атаки от возвращаемого врага (`Source = v`) + `Hero_Puck.Phase_Shift` + `P.cleanup`; Silencer `wc_vow:GetManaCost`, KV-масштабируемое лечение `S.healCurseAlly` (подключено в `gifts.lua`), G4 длительность `silencer_global_silence` по KV и гейт `self:has(S,4)`, `S.cleanup`.
  - **Primal Beast (`5376dc2`, `check_primal_beast_r7.lua`):** G2 плавный пошаговый толчок Trample (`<= 28u/tick`), удалён мёртвый R6 `feast`, добавлены shockwave FX и дедуп `ScreenShake`, `P.cleanup` подключён в `pack.lua`.
  - **Faceless Void и Lich (`a93fe64`, `check_void_lich_r7.lua`):** Void `M.precache(ctx)` (`npc_dota_hero_monkey_king`) + защита отменённого G2 + `M.cleanup`; Lich немедленная очистка `modifier_wc_blue` в `I.sync`/`I.cleanup`, `X.valid(e.unit)` в `I.hurt`, блокировка обхода босса через прямой `wc_snow:OnSpellStart()` без эксплойта лечения.
  - **Batrider (отложенный, тех. фиксы `ad01730`, `check_batrider_r7.lua`):** пропуск сжигания HP `wc_fire` в `modifier_wc_air` + `NON_LETHAL + HPLOSS`, границы `X.safe` + `FindClearSpaceForUnit` в Lasso, лимит 7 персистентных `oilFire` FX на лужу + `F.cleanup`.

### 3. Направление B — Боссы (`4554e5d`, `0b32497`, `0ea507c`)
- **Mirror Copies (`check_mirror_copies_r7.lua`):** флаги `wcDuo`/`wcAiPaused` против перезаписи приказов `arena.step`, ограниченный дедуп/очистка `teamBoard`, реальные проверки КД/маны/контроля/безмолвия/каста, снимок нейтралок/Scepter/Shard/giftFlags, `MC.precache`, 4 паттерна `BossPhase`, безопасный `Profiler.recordMatchAction`.
- **Jakiro, Enigma, Razor, AA, Ogre Duo (`check_bosses_r7.lua`):**
  - Jakiro: учёт `trailFx` + очистка при смерти босса, телеграфы замаха, двойной поток огня/льда Dual Breath, повороты/жесты.
  - Enigma: подтверждённый `enigma_base_attack.vpcf`, повторное слияние Greater Eidolon (`maxMergeTier = 2`), зажим Black Hole по арене+GridNav, жесты.
  - Razor: очистка `razor_plasma_*` при ранней смерти, проверка живого генератора при детонации, обновление длительности Static Link.
  - AA: ступенчатые 1→5 Mini Ice Blasts, различие фаз, жесты.
  - Ogre Duo: прерывание Four Fissures жёстким контролем (стан/хекс).
  - Зарегистрировано 9 новых действий `boss.extra.*` в `WinterTestTools` (итого `226`).

### 4. Направление C — Каталог косметики патча 7052 (read-only)
- [docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md](docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md) — полные данные по 18 активным + 2 отложенным героям, 2 вражеским капитанам и 7 боссам, включая выявленные несовместимости/пробелы (`npc_winter_blood` конфликт с *Harvest's Hound*, у `lycan` 5 VPK-моделей без `ItemDef` в `items_subset.json`, двойные `ItemDef` Silencer, 2 стиля Primal Beast, 80 vmod у Io Arcana, отсутствие `chen`/`faceless_void`/`earth_spirit` в `npc_heroes_custom.txt` и `portraits_base.json`). Код косметики вне Elder Titan **не изменялся**.

### 5. Направление D — Сквозные игровые системы (`c5f9cb3`, `92b0937`, `3944149`, `0ea507c`, `a112c5a`)
- **Эвакуация и гряволы (`check_evacuation_r7.lua`):** внутренний thinker 20 Гц (с защитой поколений и идемпотентностью с 5 Гц `Evac.tick`), GridNav-проверки стен/обрывов/LOS, иммунитет к захвату в безопасной комнате, ненулевой вектор выброса, `attach_hitloc` на `latchFx`, отцепление при смерти героя.
- **Дуэли (`check_duels_r7.lua`):** `NIL_SENTINEL` для сохранения/восстановления `.winterFoe`, корректное разрешение одновременного PvP KO, `refreshHeroForDuel`, настоящий одиночный `sparring_bot` (спавн и очистка Mirror Copy), хук `Duels.recordEvent`.
- **Экономика, NPC, Общие подарки, Прогрессия (`check_economy_npcs_r7.lua`):**
  - Общие подарки: `heritage` повышает редкость снежинок после боссов (`common -> rare -> epic -> legendary`), очистка `guardian_golem` (`onFightEnd` + вайп `clearCombatEffects`), `panic_attack`/`rune_stash`/`roomy_backpack`.
  - Магазин и BH: скидка Bounty Hunter (до 25%) + реальная покупка `Economy.purchaseShopSlot` (возврат золота при `false` и `nil` из `AddItemByName`, реальные `Snowflakes.applyPassiveAmplifier` и `Snowflakes.removeDefect` по `rec.sockets`).
  - NPC: расчёт Яйкина только после боссов + подключение `NPCs.yaykinOnHeroDeath` при смерти героя в бою; применение всех 5 эффектов карт Оракула.
  - Прогрессия: `Progression.validateRegistryPool` на старте + защита 1-го вайпа на финальном боссе (`advanceStage(..., failed)` не завершает забег досрочно) + расчёт `s.killRatio`.

## Единый батч локальных задач Codex (`L3_ENGINE_TECH`) перед L4 владельца

Все задачи собраны в [handoff/requests/r7-comprehensive-content-pkg3.json](handoff/requests/r7-comprehensive-content-pkg3.json) для **одного** запуска Codex:
1. **Карта ET Part B:** выполнить `node files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs` и скомпилировать `winter_coliseum.vmap` → `winter_coliseum.vpk` (`resourcecompiler -f -noassetbuild`), побайтно сверить `GNV/VHCG/TRM`, 25 `et_tile_*`, отсутствие пола `-832`, глубину шахты `>= 1900u` и чистую компиляцию `materials/models/solids/black.vmat` (fallback: `WC_ABYSS_MAT=materials/wc_frost/abyss.vmat`).
2. **Panorama (`include_content: true`):** скомпилировать `panorama/scripts/custom_game/winter.js` в Workshop Tools без ошибок JS/XML.
3. **Доэкспорт каталога патча `7052`:** выполнить `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 -DotaRoot "<dota 2 beta>" -OutDir "<auto>" -ResumeMissingOnly` и проверить:
   - non-looping & CP для 4 ET Part A VPCF (`dust_impact`, `dust_impact_large`, `winter_effects_snow_kickup`, `aghanim_self_frost_mist`);
   - наличие звуков `"Hero_Lycan.PreAttack"`, `"Hero_Puck.Phase_Shift"`, `"Hero_Pudge.Rot"` и VFX `arc_warden_magnetic.vpcf`, `enigma_base_attack.vpcf`, `sven_wrath_of_god` texture;
   - наличие и поведение новой константы `MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE` в `server.dll`/`client.dll` (добавлена в `tools/schemas/dota_modifier_api.json` под `needsL3Verification`).
4. **Проверка консольных логов (без игры в Dota 2):**
   - `npc_winter_elder_titan_boss` (`useNativeWearables = true`): 0 ошибок `Creature.AttachWearables`/`ItemDef`/missing model, 0 `et_equipment` `prop_dynamic`, 0 осиротевших `dota_item_wearable` после `-wc boss restart/stop`;
   - 0 Client-VM ошибок по всем 17 `LinkLuaModifier`-файлам (`wc_roster`/`wc_second`/`wc_pack` и др.) и 0 missing-texture ошибок (`sven_wrath_of_god`, `chen_hand_of_god`, `chen_divine_favor`);
   - live-поведение 2-pass `SetDamageFilter` (Brewmaster + Io) и `AddItemByName` при полном инвентаре.
5. **Разовая локальная установка для L4 владельца:** после фиксации скомпилированной карты/Panorama применить сборку через `tools/process_handoff.ps1 -ReqId r7-comprehensive-content-pkg3` (или `tools/install_local.ps1 -IncludeContent`, с SHA-256 и резервной копией).

## Очередь межмодельного ревью (`claude-opus-5-5-high` после сброса 5ч лимита)
1. 2-pass `SetDamageFilter` / `SetModifierGainedFilter` (`addon_game_mode.lua`, `winter/wisp.lua`, `winter/brewmaster.lua`) — включая `ability == nil` AoE-дебаффы и распределение `895/105` vs `850/150`.
2. `winter/economy.lua` + `winter/npcs.lua` + `winter/progression.lua` — сквозной цикл покупок, вайпа/ретрая и эффектов NPC.
3. `winter/pudge.lua` (Innate + Rot), `winter/sven.lua` (G4 броня↔атака), `winter/lycan.lua` (Вампирская метка + `wcGhost`).

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md)
- [docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md](docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md)
- [docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md](docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md) | [docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md](docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md)
- [docs/PLAYTEST_PACKAGE_1_BOSSES.md](docs/PLAYTEST_PACKAGE_1_BOSSES.md)
