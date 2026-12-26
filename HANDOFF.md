# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Единый накопительный проверенный игровой пакет (`Playtest Package 4 + Package 5 + Package 6 + Package 6.1`, `reviewed_commit_sha`):** `af65ad1771fa8e1f8fae05673e99a5573d625d31` (`af65ad1`, tree `75f29f16c245f2bdabaa8c696698bab7f9320a92`) — закрывает `BLOCKED_VALIDATOR_EXCEPTION` (`Set-StrictMode`), добавляет честное повторное использование уже скомпилированных артефактов (`-ReuseManifest` / `reused_from`) и устраняет выявленные в L3 дефекты ресурсов Старого Года и Brewmaster **без изменения ни одного входа компиляции карты/текстур/Panorama** относительно `080b7db`. Одобрен двумя независимыми read-only Red-Team аудиторами (**`APPROVE_FOR_PLAYTEST`**, 0 `CRITICAL`, 0 `MAJOR`).
  - **Честная маркировка семейства ревью:** `review_family = SAME_FAMILY_FALLBACK` для дельты Package 6 + 6.1 (`claude-opus-5-5-high` и `claude-sonnet-5-5-high` вернули `RESOURCE_EXHAUSTED (429): Third-party quota reached`, сброс ~157 ч); базовая часть `Package 4 + Package 5` (`49e3f07`) внутри этого же накопительного пакета ранее прошла межмодельное ревью **`CROSS_FAMILY_CLAUDE` (`claude-opus-5-5-high`)**.
  - **ВАЖНО (сохранение уже скомпилированных артефактов Codex):** реальная компиляция на `080b7db` уже успешно выполнена (`ProbeOnly PASS`, карта 67 ресурсов, `winter_coliseum.vpk` SHA-256 `8C2480FB8C9B0975A8C9103BD681C3E436C841658A4CBDEAD5BEC6BA67EFAEAF`, материалы/текстуры `PASS`, Panorama `4/4`, 9 артефактов). Между `080b7db` и `af65ad1` **0 изменений** в карте, текстурах, `map-generator/` и Panorama — **повторная компиляция `resourcecompiler.exe` НЕ требуется**, используется `-ReuseManifest`!
  - Отчёт ревью: [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
  - Единый батчевый запрос для Codex: [handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json)
  - Нормативные решения Package 6 / 6.1: [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (**§17.10–§17.11**)
  - Полный чек-лист авторской приёмки L4 (Package 5 + 6 + 6.1): [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md) (**§7–§9**)

## Сводка верификации накопительного пакета `af65ad1` (строгое разделение уровней)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 200 Lua, 5 KV, `L1_MODIFIER_API_CONTRACT`: 122/243; теперь с явным `Set-StrictMode -Version Latest`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 88 PASS`, 226 действий `WinterTestTools`, 30 Client-VM модификаторов).
- **Инфраструктурные и интегрированные наборы:**
  - `tools/verify_vmap_geometry.ps1 -ExpectedProfile enlarged_9000`: **`PASS`** (49 плит `1216×1216`, `±7800`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`).
  - `tools/test_validators.ps1`: **`0 FAIL, 14 PASS`** (включая `strictmode_empty_single_multi_selections` на 0/1/2+ FAIL под унаследованным `Set-StrictMode -Version Latest`).
  - `tools/test_installer.ps1`: **`0 FAIL, 39 PASS`** (включая сквозной E2E-тест `proto_reg9_integrated_real_validator_via_process_handoff` с реальными `run_validators.ps1` + `validate_kv_and_static.ps1` через `process_handoff.ps1` до `COMMITTED`, `proto_reg10_reuse_manifest_honest_provenance_and_guards` и AST CLI-сканер `violations=0`).
  - `tools/test_catalog_exporter.ps1`: **`0 FAIL, 14 PASS`**.
- **`L3_ENGINE_TECH`:** `PARTIAL_COMPILE_PASS_PENDING_INSTALL` (реальная компиляция карты 67 ресурсов + Panorama 4/4 уже выполнена Codex на `080b7db`; осталось перепривязать 9 артефактов через `-ReuseManifest` и завершить атомарную установку `process_handoff.ps1`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца по `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§9).

---

## Финальные исправления (`cef3138..af65ad1`)

1. **`BLOCKED_VALIDATOR_EXCEPTION` и аудит цепочки установки (`tools/validate_kv_and_static.ps1`, `tools/run_validators.ps1`):**
   - Явно включён `Set-StrictMode -Version Latest`; все выборки перед `.Count` обёрнуты в `@(...)` (строки 259, 261, 265, 280, 305–306, 313, 320, 484, 529, 612–614, 642, 747–749); проверены `install_local.ps1`, `process_handoff.ps1`, `local_build_contract.ps1`, `build_local_artifacts.ps1`, `verify_vmap_geometry.ps1`.
2. **Честное повторное использование скомпилированных артефактов (`tools/local_build_contract.ps1`, `tools/build_local_artifacts.ps1` `-ReuseManifest`):**
   - Проверяет предка (`080b7db`), дерево, **нулевой `git diff`** по всем 20 входам компиляции, точный SHA-256 всех 20 исходников и 9 артефактов на диске, перепрогоняет `verify_vmap_geometry.ps1` и выпускает новый манифест с записью `reused_from` (без подделки SHA, без ослабления Guard 2, без цепочечного reuse).
3. **Косметика и поза Старого Года (`winter/old_year.lua`, `check_pkg6_oldyear_kringle.lua`, `check_pkg5_oldyear.lua`):**
   - Все 6 путей King Kringle исправлены на реальный каталог Valve `models/items/wraith_king/frostivus_wraith_king/` (`armor_refit`, `arms_refit`, `back`, `head`, `shoulder`, `sword`); записаны подтверждённые `ItemDef` (`24202/24229/24230/24231/24282/24300`, бандл `24317`); включена подтверждённая игровая последовательность `sitSequence = "wk_taunt_throne"` (с `ResetSequence` и фолбэком `ACT_DOTA_TAUNT`); частица `frostivus_wraith_king_ambient.vpcf` привязана к `attach_weapon` через `SetParticleControlEnt`.
4. **Ресурсы Brewmaster (`npc_abilities_custom.txt`, `winter/brewmaster_cyclic.lua`, `winter/modifier_wc_brew_cyclic.lua`, `check_pkg6_brewmaster_r.lua`):**
   - Заменена отсутствующая иконка `brewmaster_void_astral_pull` → подтверждённая `brewmaster_void_astral_pulse` во всех 3 местах (Panorama-исходники не менялись); неподтверждённый звук `Hero_Brewmaster.Void.Pulse` заменён на подтверждённый нативный `Hero_Brewmaster.Brawler.Cast` (`resource_references.csv:6108`). Все 10 подтверждённых VPCF и механики циклического `R` не менялись.

---

## Точная последовательность действий для Codex (продолжение установки с сохранёнными артефактами)

> **Повторно запускать `node frost/overview/build` и `resourcecompiler.exe` НЕ нужно:** между `080b7db` и `af65ad1` 0 изменений во входах карты/текстур/Panorama; все 9 уже скомпилированных артефактов на диске Codex (включая `winter_coliseum.vpk` SHA-256 `8C2480FB8C9B0975A8C9103BD681C3E436C841658A4CBDEAD5BEC6BA67EFAEAF`) безопасно перепривязываются через `-ReuseManifest`.

1. **Подтянуть опубликованные коммиты (9 скомпилированных артефактов и исходный `handoff/builds/*.build.json` на диске останутся нетронутыми):**
   ```powershell
   git fetch origin dev/r7-trunk
   git checkout dev/r7-trunk
   git pull --ff-only origin dev/r7-trunk
   ```
2. **Выпустить проверенный манифест повторного использования (сохраняя исходный манифест `080b7db` нетронутым):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId r7-pkg4-pkg5-pkg6-pkg61-cumulative -GeometryProfile enlarged_9000 -ReuseManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.build.json -OutManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.reused.build.json
   ```
3. **Выполнить полную атомарную установку через `process_handoff.ps1` (без `-AllowSyntheticManifestForTest`):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestFile handoff/requests/r7-pkg4-pkg5-pkg6-pkg61-cumulative.json -BuildManifest handoff/builds/r7-pkg4-pkg5-pkg6-pkg61-cumulative.reused.build.json -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
   ```
   Ожидаемый результат: `run_validators.ps1` под унаследованным `Set-StrictMode -Version Latest` → `PASS`, Guard 2 (`reused_from` + `winter_coliseum.vpk` SHA-256 `8C2480FB...`) → `PASS`, `install_local.ps1` → `[STATUS] COMMITTED`, запись `handoff/results/r7-pkg4-pkg5-pkg6-pkg61-cumulative.result.json`.

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (§17.9–§17.11) | [handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-pkg61-cumulative.md)
