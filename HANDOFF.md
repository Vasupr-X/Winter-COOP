# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Единый накопительный проверенный игровой пакет (`Playtest Package 4 + Package 5 + Package 6 + Package 6.1`, `reviewed_commit_sha`):** `bc31dc5805a71e7f94a93231191f48d92f578f99` (`bc31dc5`, tree `f7590d9a7cc9538d681641773f1effa9b01fa527`) — одобрен двумя независимыми read-only Red-Team аудиторами (**`APPROVE_FOR_PLAYTEST`** по игровой части `Boss CC Immunity` и по протоколу/безопасности `Guard 2`; в ходе аудита пойманы и закрыты с регрессиями 5 `MAJOR` игровой части и 6 `MAJOR` протокола/безопасности).
  - **Честная маркировка семейства ревью:** `review_family = SAME_FAMILY_FALLBACK` для дельты Package 6 + 6.1 (`claude-opus-5-5-high` и `claude-sonnet-5-5-high` вернули `RESOURCE_EXHAUSTED (429): Third-party quota reached`, сброс ~157 ч); базовая часть `Package 4 + Package 5` (`49e3f07`) внутри этого же накопительного пакета ранее прошла межмодельное ревью **`CROSS_FAMILY_CLAUDE` (`claude-opus-5-5-high`)**.
  - **ВАЖНО:** промежуточные пакеты (4, 5, 6) отдельно НЕ устанавливаются — передаётся **ОДИН единый накопительный пакет `Package 4 + 5 + 6 + 6.1`** с **уже сгенерированной удалённо 49-плитной картой `enlarged_9000`** (`winter_coliseum.vmap`, `court.tga`, `overviews/winter_coliseum.{tga,txt}`) и строгим протоколом provenance для локально компилируемых производных артефактов (`Guard 2` без ослабления и без обходов `RequireVerified`).
  - Отчёт ревью: [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
  - Единый батчевый запрос для Codex: [handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json)
  - Нормативные решения Package 6 / 6.1: [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (**§17.10–§17.11**)
  - Полный чек-лист авторской приёмки L4 (Package 5 + 6 + 6.1): [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md) (**§7–§9**)

## Сводка верификации накопительного пакета `bc31dc5` (4 раздельных уровня)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 200 Lua-файлов, 5 KV-файлов; `L1_MODIFIER_API_CONTRACT: PASS` по 122 модификаторам / 243 записям; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS`, 226 действий `WinterTestTools`, все 30 Client-VM модификаторов с 0 серверных `require`, включая новый `modifier_wc_boss_cc_immune.lua` и полную регрессию `check_pkg61_boss_cc_immunity.lua`).
- **Инфраструктурные и геометрические сьюты:**
  - `tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`: **`PASS`** (49 плит `1216×1216`, `world_bounds ±7800`, `dota_nav_walkable [-4256..4256]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, overview `-7800 / 7800 / 15.234375`).
  - `tools/test_installer.ps1`: **`0 FAIL, 35 PASS`** (включая все 13+ обязательных тестов протокола Guard 2, 6 Red-Team регрессий и AST-проверку CLI-флагов по всему репозиторию `violations=0`).
  - `tools/test_validators.ps1`: **`0 FAIL, 13 PASS`**.
  - `tools/test_catalog_exporter.ps1`: **`0 FAIL, 14 PASS`**.
- **`L3_ENGINE_TECH`:** `PENDING` (разовый локальный проход Codex по `r7-pkg4-pkg5-pkg6-pkg61-cumulative.json`: локальная компиляция `winter_coliseum.vmap` и Panorama через `tools/build_local_artifacts.ps1`, проверка производного манифеста и атомарная установка через `tools/process_handoff.ps1`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца по `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## Состав Package 6.1 (`08f1884..bc31dc5`, поверх Package 4 + 5 + 6)

1. **Централизованный 3-уровневый иммунитет боссов к контролю (`24b3826`, `28ed8e0`, `bc31dc5`):**
   - Новый модуль `winter/boss_immunity.lua` + Client-VM-безопасный маркер и 20 Гц runtime safety net `winter/modifier_wc_boss_cc_immune.lua` (`IsHidden=false`, `IsPurgable=false`, без `MAGIC_IMMUNE`/`DEBUFF_IMMUNE`/`UNSLOWABLE`).
   - Охватывает все **7 рейдовых боссов (8 юнитов)**: `npc_winter_ogre_brute`, `npc_winter_ogre_frostmage`, `npc_winter_treant_boss`, `npc_winter_elder_titan_boss`, `npc_winter_aa_boss`, `npc_winter_jakiro_boss`, `npc_winter_enigma_boss`, `npc_winter_razor_boss` (подключено во всех 7 файлах боссов, `arena.lua`, `manager.lua`, `test_tools.lua`).
   - **3 уровня защиты:**
     - Уровень 1: `SetModifierGainedFilter` Pass 1 в `addon_game_mode.lua` (`BossImmunity.filterModifierGained`) строго до Эмпатии Io; закрывает `nil`/`-1`/уничтоженного кастера без fail-open, разрешая только `BOSS_SELF_STATE_MODIFIERS` и `ALLOWED_NON_CC_MODIFIERS`.
     - Уровень 2: 20 Гц `BossImmunity.sweepHostileCC` с `pcall`-изоляцией `mod:Destroy()` для аура-контролей (Chronosphere, Black Hole и др.).
     - Уровень 3: единый `BossImmunity.isBoss(u)` в `pack_common.lua` и во всех 18 hero/gift/item-модулях — босс сохраняет весь входящий урон, DoT, срез брони/MR, замедления, антихил, метки, **Silencer Scepter Arcane Curse** и **зеркальное `Flaming Lasso` Batrider**, но не получает оглушение, сон, безмолвие, обезоруживание, корни, hex, страх/провокацию, циклон, отброс/притягивание/подбрасывание.
   - **Исключения (иммунитет НЕ выдаётся):** обычные крипы, призывы боссов (`BOSS_SUMMON_UNIT_NAMES`), Гряволы, Старый Год, PvP-дуэлянты, `wcSparringBot`. Финальные Зеркальные копии (`u.wc == "mirror_copy"`) выделены отдельно (`BossImmunity.INCLUDE_MIRROR_COPIES = false` по умолчанию, переключается одним флагом при желании владельца).
2. **Удалённая генерация и верификация карты `enlarged_9000` (`57321e3`):**
   - Генераторы `frost.cjs`, `overview.cjs`, `build.cjs` (`--profile=enlarged_9000`) выполнены удалённо ДО фиксации `reviewed_commit_sha`.
   - Зафиксированы в `bc31dc5`:
     - `content/dota_addons/winter_coop/maps/winter_coliseum.vmap` (`5 784 418` байт, SHA-256 `9458d670ad55492e3e421cb381df2cd7f5f1a4bb0bd55e2901a6be9aae9647b5`) — 49 плит `1216×1216`, `±7800`, точная подложка `aaa4666`, 5 граней бездны `black.vmat`.
     - `content/dota_addons/winter_coop/materials/wc_frost/court.tga` (`4096×4096`, SHA-256 `d5d899060ff1b197da746826eab25f42ad1efe932aad394b7783a242a125b973`).
     - `content/dota_addons/winter_coop/materials/overviews/winter_coliseum.tga` (`512×512`, SHA-256 `5afd9272bcc65f288d8ef329ff9742d9ced1268f0a62f2c96a9b515eedff1d87`).
     - `game/dota_addons/winter_coop/resource/overviews/winter_coliseum.txt` (`-7800 / 7800 / 15.234375`, SHA-256 `5199f482624b2ed5eeee1c80785f0efb9fe5bf7d5f48b59c33ae0a22b017a345`).
3. **Архитектурное устранение блокера Guard 2 (строгий provenance производных артефактов, `ea256fb`, `1933f13`):**
   - Новые инструменты: `tools/local_build_contract.ps1`, `tools/verify_vmap_geometry.ps1`, `tools/build_local_artifacts.ps1`; обновлены `tools/process_handoff.ps1`, `tools/install_local.ps1`, `tools/gen_handoff.ps1`, `tools/test_installer.ps1`, `docs/QUALITY_PROCESS.md`.
   - Разделены **Reviewed Sources** (строго неизменяемы относительно `reviewed_commit_sha` / `reviewed_tree_sha`) и **Whitelisted Derived Artifacts** (строгий белый список путей + источник + инструмент + SHA-256 в `handoff/builds/<req_id>.build.json`).
   - `RequireVerified` полностью сохранён; блокируются любые правки `.lua`/`.txt`/`.xml`/`.js`/`.css`/`build.cjs`, любые незадекларированные артефакты, подмена после сборки, downgrade профиля `enlarged_9000 -> current_6000`, синтетические манифесты без тестового флага; Guard 4 переустанавливает сборку при обновлении производных артефактов.
   - Устранены все неверные CLI-флаги в документации и ревью; добавлен AST-тест соответствия CLI-флагов `process_handoff.ps1` по всему репозиторию.

*(Полностью сохранены все результаты Package 4, Package 5 и Package 6: арена `9000×9000` + `aaa4666` + 49-плитный пол и 8 Духов Elder Titan, Treant `232` дерева + ожившие зимние ели `treant_cis.vmdl`, AA Mini Ice Blast, Enigma `3750u` Scepter pull, Духи `The Calling` `340→3000 / 18`, Io Эмпатия, Brewmaster циклический `R` + Матрёшка, Batrider зеркальное `Flaming Lasso` + ранний `R` + landing Flamebreak, BH удержание `W`, Старый Год King Kringle Arcana на троне `z=+36`, UI магазина, Кредит Faceless Void, Снежинки R7, `#VitalManaBar`, Гряволы `440/440`, 9 обычных столкновений и все 18 героев.)*

---

## Единый батч локальных операций для Codex (ОДНО подключение)

Запрос: [handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json) (`vmap_changed: true`, `geometry_profile: "enlarged_9000"`, `include_content: true`)

> **Важно:** `winter_coliseum.vmap`, `court.tga`, `overviews/winter_coliseum.tga` и `overviews/winter_coliseum.txt` для `enlarged_9000` **уже сгенерированы, проверены и зафиксированы в `bc31dc5`** — заново запускать `node frost.cjs / overview.cjs / build.cjs` НЕ нужно!

1. **Контролируемая локальная компиляция карты и Panorama + генерация provenance-манифеста:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId r7-pkg4-pkg5-pkg6-pkg61-cumulative -GeometryProfile enlarged_9000 -DotaRoot "<DotaRoot>" -CompileTargets map,panorama
   ```
   Скрипт проверит чистоту `bc31dc5` и геометрию `enlarged_9000`, скомпилирует `winter_coliseum.vmap` → `winter_coliseum.vpk` + текстуры `court`/`overview` + Panorama (`winter.{xml,js,css}`) через `resourcecompiler.exe -game <RepoRoot>\...\game\dota_addons\winter_coop`, проверит валидную навигацию (GNV/VHCG) и выпустит `handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.build.json`.
2. **Атомарная установка через усиленный Guard 2 с проверкой provenance-манифеста:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestFile handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json -BuildManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.build.json
   ```
3. **Точечные L3-проверки `resourceinfo.exe` / `items_game.txt` / VPK (без запуска игры):**
   - Проверить поведение `resourcecompiler.exe -game <RepoRoot>\...\game\dota_addons\winter_coop` (валидные `winter_coliseum.vpk`, GNV/VHCG по ободу `244u` и 49 плитам, скомпилированная Panorama).
   - **Package 6.1 Boss CC Immunity (`UNVERIFIED_L3`):** сверить точные имена модификаторов патча 7052 (`modifier_item_*` vs bare names, `modifier_silencer_*`, `modifier_puck_coiled` vs `modifier_puck_dream_coil`) и иконку `"roshan_spell_block"`.
   - **Package 6 (`UNVERIFIED_L3`):** `wraith_king_arcana.vmdl` (имя sequence посадки на трон + кости `frostivus_wraith_king_ambient.vpcf` + `ItemDef` King Kringle из `items_game.txt`), `treant_cis.vmdl` (melee-анимация атаки), частицы/звуки/иконка Brewmaster Cyclic R, ключ `"damage"` у `batrider_flaming_lasso`.
   - Зафиксировать результат в `handoff/results/r7-pkg4-pkg5-pkg6-pkg61-cumulative.result.json`.

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (§17.9–§17.11) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
