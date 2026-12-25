# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b7`).
- **Последний проверенный коммит (`reviewed_commit_sha`):** `5c2649f7c3fe651c6592e70261cfe49544fc0b12` — одобрен живым кросс-семейным ревью `claude-opus-5-5-high` (`CROSS_FAMILY_CLAUDE`, `APPROVE_FOR_PLAYTEST`, попытка 2/3, см. [et-visual-polish-r7.json](handoff/reviews/et-visual-polish-r7.json), [et-visual-polish-r7.md](handoff/reviews/et-visual-polish-r7.md) и запрос [handoff/requests/et-visual-polish-r7.json](handoff/requests/et-visual-polish-r7.json)).
- **Готовый пакет визуального завершения Elder Titan (`5c2649f`, Part A + удалённая Part B):**
  - **Part A (Lua/VFX/SFX):** `elder_titan_cfg.lua`, `titan_floor.lua`, `elder_titan.lua`, `titan_spirit.lua` — 3-стадийное разрушение плит (трещины, тряска, проседание `-24u`, пыль, локальный `ScreenShake`), дымка кромки пропасти (`spawnAbyssMist`), падение на `820u` с фактической высоты, радиальная волна подъёма (`0.80 с`, `overshoot = 24`, мгновенная опора `F.support`), троттленные звуки `Hero_ElderTitan.EarthSplitter.Cast`/`Destroy`, сохранённая косметика `gear` и 100% замороженных боевых инвариантов.
  - **Независимый black-box QA:** `L2_ET_VISUAL_POLISH_PART_A` (тесты A–F + E3 mid-collapse) в `tools/smoke_mock_dota.lua` → `38/38 PASS`.
  - **Part B (`map-generator/build.cjs`):** удалён светлый пол `-832`, белые снежные стенки провала заменены на тёмную скалу `mod_dire_rockwall_000` (`-128..-288`), добавлена глубокая чёрная шахта `materials/models/solids/black.vmat` до `z = -2048` (`1920u` ниже пола, снаружи `±1200`, переопределение `WC_ABYSS_MAT`).
- **Локальные задачи Codex (`L3_ENGINE_TECH`) для передачи сборки владельцу на L4:**
  1. Собрать `winter_coliseum.vmap` → `winter_coliseum.vpk` (`node files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs` + `resourcecompiler -f -noassetbuild`), **обязательно побайтно сверить `GNV/VHCG/TRM`** (проверить, что `mod_dire_rockwall_000` на внешнем кольце не меняет gridnav; иначе оставить `support`-подложку на `snow`).
  2. Проверить в `resourcecompiler`/`ResourceInfo`: 25 `et_tile_*`, отсутствие плиты `-832`, глубина шахты `>= 1900u`, отсутствие ошибок/бликов на `materials/models/solids/black.vmat` (при необходимости `WC_ABYSS_MAT=materials/wc_frost/abyss.vmat`).
  3. Доэкспортировать недостающие категории каталога (`powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 -DotaRoot "<dota 2 beta>" -OutDir "<auto>" -ResumeMissingOnly`) и проверить `non-looping` / CP 4 новых VPCF (`dust_impact`, `dust_impact_large`, `winter_effects_snow_kickup`, `aghanim_self_frost_mist`).
  4. Установить итоговую сборку с пересобранным VPK локально для игровой приёмки владельца (`L4_AUTHOR_PLAYTEST`).
- **Предыдущий проверенный коммит экспортёра каталога (`b350eea`):** одобрен `claude-opus-5-5-high` ([catalog-exporter-7052-fix.json](handoff/reviews/catalog-exporter-7052-fix.json), [catalog-exporter-7052-fix.md](handoff/reviews/catalog-exporter-7052-fix.md)).
- **Исправление экспортёра каталога по итогам первого L3-прогона патча 7052 (`b350eea`):**
  - Исправлен вызов `resourceinfo.exe` (`-game "<DotaRoot>\game\dota" -i "<tmpBin.*_c>" -all`, `WorkingDirectory = <DotaRoot>\game\bin\win64`, `System.Diagnostics.Process` с `ReadToEndAsync` и таймаутом, circuit breaker при ошибке `gameinfo.gi`).
  - Разделены классы ошибок: `missing_tool`, `MISSING_IN_VPK`, `GAME_CONTEXT_ERROR`, `TOOL_ERROR`, `PARSED_RERL_ONLY`, `PARTIAL_EMPTY`, `PARSE_FAILED`.
  - Добавлены режимы `-ResumeMissingOnly` и `-Categories` с per-category provenance и защитой от смешивания патчей/фильтров + стенд `tools/test_catalog_exporter.ps1` (`14/14 PASS`).
  - Устранены оба отсутствующих пути частиц (удалён regex-артефакт `particles/crownfall_palace_brazier_fire.vpcf` из `filter_manifest.json`; в `ancient_apparition.lua:37` и `filter_manifest.json` исправлен путь на подтверждённый `ancient_ice_vortex.vpcf`).
  - В `tools/schemas/dota_modifier_api.json` зафиксировано частичное L3-подтверждение (`L3_BINARY_SYMBOL_PRESENT`) для 13 записей `needsL3Verification` по `server.dll`/`client.dll` патча 7052 (проверка сигнатур и поведения Lua остаётся открытой).
- **Разовая задача Codex (`L3_ENGINE_TECH`) после пулла `dev/r7-trunk`:**
  - Доэкспортировать недостающие категории (сохранив `vpk_paths.txt`, и при смене `filter_manifest.json` обновив зависимые категории):
    `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 -DotaRoot "<путь к dota 2 beta>" -OutDir "<существующая папка auto>" -ResumeMissingOnly`
  - (Или только 3 недостающие категории: `-Categories vmdl_meta,vpcf_raw_meta,soundevents_index`, учитывая что `-CheckFreshnessOnly` честно отметит `items_subset`/`portraits_base` как `STALE` из-за правки `filter_manifest.json`.)
- **Предыдущий базовый инфраструктурный коммит (`00f2b0b`):** одобрен `claude-opus-5-5-high` ([infra-r7-phases012.json](handoff/reviews/infra-r7-phases012.json), [infra-r7-phases012.md](handoff/reviews/infra-r7-phases012.md)).
- **Выполненные фазы на `dev/r7-trunk`:**
  - **Фаза 0:** единая база `dev/r7-trunk`, починен `hookParallelOffset` (`L1_STATIC = 0 FAIL`), роли `.agents/agents/{wc-researcher,wc-implementer,wc-qa,wc-reviewer,wc-source2}.md`, зафиксирована приёмка Elder Titan `4c47c1c` (19/20).
  - **Фаза 1:** `tools/schemas/dota_modifier_api.json` + `tools/validate_modifier_api.lua`, строгий Client-VM гейт всех 17 `LinkLuaModifier` файлов + 12 прямых `check_*.lua`, починенные fail-closed правила L1, мутационный стенд `tools/test_validators.ps1` (`13/13 PASS`), нециклический `handoff/` + 4-guard атомарный `tools/install_local.ps1` + `tools/process_handoff.ps1` + `tools/test_installer.ps1` (`14/14 PASS`), обёртка кросс-семейного ревью `tools/run_cross_family_review.ps1`.
  - **Фаза 2 (готова к разовому запуску Codex L3):** `tools/export_dota2_catalog.ps1` + `tools/export_vmap_manifest.ps1` + `docs/reference/dota2/catalog/filter_manifest.json` + `docs/reference/dota2/catalog/annotated/*`.
  - **Дизайн следующего игрового пакета (Source 2 Expert):** [ELDER_TITAN_VISUAL_POLISH_DESIGN.md](docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md) и [COSMETICS_AND_PORTRAITS_PLAN.md](docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md).
- **Разовая задача Codex (`L3_ENGINE_TECH`):** выполнить `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 -DotaRoot "<путь к dota 2 beta>"` и передать сводку извлечённого `auto/`-слоя (или проверить список `needsL3Verification` в `tools/schemas/dota_modifier_api.json`).
- **Примечание для L4:** единственное изменение в игровом коде в этом пакете — client-side stub в `modifier_wc_trace.lua` (скрытый модификатор трассировки больше не тянет `winter.trace` на Client VM).
- **Объединённые базы:** `integration/elder-titan-r7` (`4c47c1c`, включая Hammer-пол `708fa05`/`7858463` и мульти-духов `48c131b`) + `feat/pkg1-boss-quality-and-process` (`66e86a7`, включая фиксы `Ogre Duo`, `Treant`, `AA`, `Enigma`, `Razor`, `.agents/agents/*` и `tools/install_local.ps1`).
- **Приёмка Elder Titan (`4c47c1c`, `L4_AUTHOR_PLAYTEST`):** владелец подтвердил **19 из 20 пунктов чек-листа**, все проверенные боевые механики приняты. Портрет остаётся `UNVERIFIED`. 3 визуальных замечания (предупреждение плит, видимость помещения вместо пропасти, анимация подъёма плит при восстановительном топоте) вынесены в **следующий игровой пакет визуального завершения ET** (боевую логику не перерабатывать).
- **Очередь передачи задач и результатов (без циклических SHA-коммитов):**
  - Запросы: `handoff/requests/<req_id>.json`
  - Независимые отчёты ревью: `handoff/reviews/<req_id>.json` (привязаны к неизменяемому `reviewed_commit_sha`)
  - Результаты локальной установки/L3: `handoff/results/<req_id>.result.json`
- **Ключевые документы:**
  - [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md)
  - [docs/technical-findings/ELDER_TITAN_R7.md](docs/technical-findings/ELDER_TITAN_R7.md) | [docs/technical-findings/ELDER_TITAN_FLOOR_R7.md](docs/technical-findings/ELDER_TITAN_FLOOR_R7.md)
  - [docs/PLAYTEST_PACKAGE_1_BOSSES.md](docs/PLAYTEST_PACKAGE_1_BOSSES.md)
  - [docs/reference/dota2/catalog/README.md](docs/reference/dota2/catalog/README.md) (разовый экспорт каталога ресурсов Dota 2 через `tools/export_dota2_catalog.ps1`)
