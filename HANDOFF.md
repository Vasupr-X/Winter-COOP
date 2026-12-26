# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Единый накопительный проверенный игровой пакет (`Playtest Package 4 + Package 5 + Package 6 + Package 6.1`, `reviewed_commit_sha`):** `080b7db39e48dd4359524e33ed7bcb4c82b17ca3` (`080b7db`, tree `c22bf80cacdbc629fa9448126d26938ad10f542d`) — включает точечное исправление `BLOCKED_BUILD` в `tools/build_local_artifacts.ps1` поверх неизменённого игрового коммита `bc31dc5` (0 изменений в игровом коде, ассетах, карте, текстурах и Panorama) и одобрен независимыми read-only аудиторами (`wc-reviewer` + `wc-source2`, **`APPROVE_FOR_PLAYTEST`**).
  - **Честная маркировка семейства ревью:** `review_family = SAME_FAMILY_FALLBACK` для дельты Package 6 + 6.1 (`claude-opus-5-5-high` и `claude-sonnet-5-5-high` вернули `RESOURCE_EXHAUSTED (429): Third-party quota reached`, сброс ~157 ч); базовая часть `Package 4 + Package 5` (`49e3f07`) внутри этого же накопительного пакета ранее прошла межмодельное ревью **`CROSS_FAMILY_CLAUDE` (`claude-opus-5-5-high`)**.
  - **ВАЖНО:** промежуточные пакеты (4, 5, 6) отдельно НЕ устанавливаются — передаётся **ОДИН единый накопительный пакет `Package 4 + 5 + 6 + 6.1`** с **уже сгенерированной удалённо 49-плитной картой `enlarged_9000`** (`winter_coliseum.vmap`, `court.tga`, `overviews/winter_coliseum.{tga,txt}`) и строгим протоколом provenance для локально компилируемых производных артефактов (`Guard 2` и `RequireVerified` полностью сохранены).
  - Отчёт ревью: [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
  - Единый батчевый запрос для Codex: [handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json)
  - Нормативные решения Package 6 / 6.1: [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (**§17.10–§17.11**)
  - Полный чек-лист авторской приёмки L4 (Package 5 + 6 + 6.1): [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md) (**§7–§9**)

## Сводка верификации накопительного пакета `080b7db` (строгое разделение уровней)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 200 Lua-файлов, 5 KV-файлов; `L1_MODIFIER_API_CONTRACT: PASS` по 122 модификаторам / 243 записям; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS`, 226 действий `WinterTestTools`, все 30 Client-VM модификаторов с 0 серверных `require`, включая `modifier_wc_boss_cc_immune.lua` и полную регрессию `check_pkg61_boss_cc_immunity.lua`).
- **Инфраструктурные и геометрические сьюты (проверяют архитектуру протокола и аргументы CLI, но НЕ заменяют реальную компиляцию Source 2):**
  - `tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`: **`PASS`** (49 плит `1216×1216`, `world_bounds ±7800`, `dota_nav_walkable [-4256..4256]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, overview `-7800 / 7800 / 15.234375`).
  - `tools/test_installer.ps1`: **`0 FAIL, 37 PASS`** (включая preflight `gameinfo.gi`, изоляцию эфемерного аддона `wc_build_<12hex>`, порядок «материалы → VMAP» с `-f -noassetbuild`, неразрушающий `-ProbeOnly`, разбор `-CompileTargets map,panorama` через `powershell.exe -File` и AST-проверку CLI-флагов по всему репозиторию `violations=0`).
  - `tools/test_validators.ps1`: **`0 FAIL, 13 PASS`**.
  - `tools/test_catalog_exporter.ps1`: **`0 FAIL, 14 PASS`**.
- **`L3_ENGINE_TECH`:** `PENDING` (локальный Codex: сначала быстрая неразрушающая проба `-ProbeOnly`, затем полная сборка `tools/build_local_artifacts.ps1` и атомарная установка `tools/process_handoff.ps1`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца по `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## Состав Package 6.1 (`08f1884..080b7db`, поверх Package 4 + 5 + 6)

1. **Централизованный 3-уровневый иммунитет боссов к контролю (`24b3826`, `28ed8e0`, `bc31dc5`):**
   - `winter/boss_immunity.lua` + Client-VM-безопасный `winter/modifier_wc_boss_cc_immune.lua` (`IsHidden=false`, `IsPurgable=false`, без `MAGIC_IMMUNE`/`DEBUFF_IMMUNE`/`UNSLOWABLE`).
   - Все **7 рейдовых боссов (8 юнитов)**: `npc_winter_ogre_brute`, `npc_winter_ogre_frostmage`, `npc_winter_treant_boss`, `npc_winter_elder_titan_boss`, `npc_winter_aa_boss`, `npc_winter_jakiro_boss`, `npc_winter_enigma_boss`, `npc_winter_razor_boss`.
   - 3 уровня защиты (`SetModifierGainedFilter` Pass 1 в `addon_game_mode.lua` до Эмпатии Io + 20 Гц `sweepHostileCC` с `pcall` + `BossImmunity.isBoss` в `pack_common.lua` и 18 hero/gift/item-модулях). Сохранены весь урон/DoT, срез брони/MR, замедления, антихил, метки, Silencer Scepter Arcane Curse и зеркальное `Flaming Lasso` Batrider; не затрагиваются крипы, призывы боссов, Гряволы, Старый Год, PvP-дуэлянты, `wcSparringBot`. Зеркальные копии выделены флагом `BossImmunity.INCLUDE_MIRROR_COPIES = false`.
2. **Удалённая генерация и верификация карты `enlarged_9000` (`57321e3`):**
   - Зафиксированы в репозитории (повторный запуск `node frost.cjs / overview.cjs / build.cjs` НЕ нужен): `winter_coliseum.vmap` (49 плит `1216×1216`, `±7800`, подложка `aaa4666`, 5 граней бездны `black.vmat`), `court.tga`, `overviews/winter_coliseum.tga`, `overviews/winter_coliseum.txt`.
3. **Строгий provenance-протокол Guard 2 и точечный фикс `BLOCKED_BUILD` (`ea256fb`, `1933f13`, `080b7db`):**
   - `tools/local_build_contract.ps1`, `tools/verify_vmap_geometry.ps1`, `tools/build_local_artifacts.ps1`, усиленные `tools/process_handoff.ps1`, `tools/install_local.ps1`, `tools/gen_handoff.ps1`, `tools/test_installer.ps1`, `docs/QUALITY_PROCESS.md`.
   - **`BLOCKED_BUILD` фикс (`080b7db`):** восстановлена проверенная по `COLISEUM.md:49-50` и `ELDER_TITAN_FLOOR_R7.md:25` форма `-game "<DotaRoot>\game\dota" -addon wc_build_<12hex> -i "<scratchContent>\<rel>" -f` (материалы первыми, затем `winter_coliseum.vmap` с `-f -noassetbuild`, `WorkingDirectory = <DotaRoot>`), добавлена preflight-проверка `gameinfo.gi`/`pak01_dir.vpk`/симлинков до компиляции, полная изоляция живого `winter_coop` с очисткой scratch-каталогов в `finally`, неразрушающий режим `-ProbeOnly` и поддержка `-CompileTargets` по умолчанию (`map, panorama`) и через запятую.

*(Полностью сохранены все результаты Package 4, Package 5 и Package 6.)*

---

## Единый батч локальных операций для Codex (ОДНО подключение)

Запрос: [handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json) (`vmap_changed: true`, `geometry_profile: "enlarged_9000"`, `include_content: true`)

> **Важно:** `winter_coliseum.vmap`, `court.tga`, `overviews/winter_coliseum.tga` и `overviews/winter_coliseum.txt` для `enlarged_9000` **уже сгенерированы, проверены и зафиксированы в `080b7db`** — заново запускать `node frost.cjs / overview.cjs / build.cjs` НЕ нужно. Параметр `-CompileTargets` указывать НЕ нужно (штатное значение по умолчанию включает `map` и `panorama`).

1. **Быстрая неразрушающая диагностическая проба `resourcecompiler.exe` (проверяет `gameinfo.gi`, `-addon wc_build_<12hex>` и компиляцию `winter.css` без изменения репозитория и установленного Package 3):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId r7-pkg4-pkg5-pkg6-pkg61-cumulative -GeometryProfile enlarged_9000 -DotaRoot "<DotaRoot>" -ProbeOnly
   ```
2. **Контролируемая локальная компиляция карты и Panorama + выпуск provenance-манифеста (использует штатное значение по умолчанию `map, panorama`):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId r7-pkg4-pkg5-pkg6-pkg61-cumulative -GeometryProfile enlarged_9000 -DotaRoot "<DotaRoot>"
   ```
   Скрипт проверит `080b7db`, `gameinfo.gi`, `pak01_dir.vpk` и геометрию `enlarged_9000`, скомпилирует в изолированном scratch-аддоне `wc_build_<12hex>` `court.vmat` → `overviews/winter_coliseum.vmat` → `winter_coliseum.vmap` (`-f -noassetbuild`) + Panorama (`winter.{css,js,xml}`, `custom_ui_manifest.xml`), скопирует строго разрешённые производные файлы в репозиторий, удалит scratch-аддон и выпустит `handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.build.json`.
3. **Атомарная установка через усиленный Guard 2 с проверкой provenance-манифеста:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestFile handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json -BuildManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.build.json
   ```
4. **Точечные L3-проверки (без запуска Dota 2 / Steam):**
   - Подтвердить по итогам `-ProbeOnly` и полной сборки: (а) живой `winter_coop` не изменялся до `process_handoff.ps1`, (б) в `winter_coliseum.vpk` валидные освещение и GNV/VHCG по 49 плитам `1216×1216` + обод `244u` + подложка `aaa4666` и нет ссылок на `wc_build_`, (в) ровно по одному 8-hex `.vtex_c` в группах `court` и `overview`, (г) все 4 скомпилированных файла Panorama валидны.
   - **Package 6.1 (`UNVERIFIED_L3`):** сверить точные имена модификаторов патча 7052 (`modifier_item_*` vs короткие имена, `modifier_silencer_*`, `modifier_puck_coiled` vs `modifier_puck_dream_coil`) и иконку `"roshan_spell_block"`.
   - **Package 6 (`UNVERIFIED_L3`):** `wraith_king_arcana.vmdl` (sequence посадки на трон + кости `frostivus_wraith_king_ambient.vpcf` + `ItemDef` King Kringle из `items_game.txt`), `treant_cis.vmdl` (melee-анимация атаки), ресурсы Brewmaster Cyclic R, ключ `"damage"` у `batrider_flaming_lasso`.
   - Зафиксировать результат в `handoff/results/r7-pkg4-pkg5-pkg6-pkg61-cumulative.result.json`.

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (§17.9–§17.11) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
