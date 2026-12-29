# Резюме контекста — Управляющий агент (Coordinator)

**Дата актуализации:** 2026-12-29 07:45 MSK  
**Сводный документ проекта:** [docs/PROJECT_STATE.md](../PROJECT_STATE.md)

---

## 1. Идентификация задачи
- **Роль и зона ответственности:** Главный координатор и интегратор Winter Coop (`E:\Projects\tempdoner`). Отвечает за архитектуру, контракты, изоляцию worktree, слияние веток, координацию с локальным Codex, приёмку резюме агентов и соблюдение [docs/QUALITY_PROCESS.md](../QUALITY_PROCESS.md).
- **Текущая первоочередная задача (приказ владельца от 28–29.12.2026):**
  1. Развернуть, защитить и практически подтвердить систему автономного тестирования Winter Coop в реальной Dota 2 (WGC + VConsole2 + `autotest_bridge.lua` + burst-кадры + FIFO-очередь).
  2. Выделить ответственного за тестовую инфраструктуру (`wc-test-infra`) без масштабной реорганизации команды.
  3. Исправить ложноположительный Пилот 1 (`drow_g2`), самостоятельно подключиться к новой сессии Codex, проанализировать реальные кадры, при дефекте исправить и перепроверить в Dota 2.
  4. Подтвердить систему на 5 архетипах механик, затем раздельно проверить Package 8c и Package 9 в реальной Dota 2.
  5. Внедрить постоянный 10-шаговый цикл разработки (§10) и обязательную передачу контекста (§11) до переезда на сервер.
- **Критерии успеха:** доказанный замкнутый цикл (запуск/управление → визуальный+телеметрический анализ → исправление → повторная проверка в реальной Dota 2) без ручного участия владельца.
- **Ключевые документы:** [Winter_Coop_Knowledge_Base.md](../../Winter_Coop_Knowledge_Base.md), [docs/design/Winter_Coop_R7_Design_Delta_2026-12-28.md](../design/Winter_Coop_R7_Design_Delta_2026-12-28.md), [docs/design/Winter_Coop_R7_Bosses_2026-12-28.md](../design/Winter_Coop_R7_Bosses_2026-12-28.md), [docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md](../AUTONOMOUS_DOTA_TESTING_RUNBOOK.md), [docs/QUALITY_PROCESS.md](../QUALITY_PROCESS.md).

---

## 2. Состояние разработки
- **Выполнено (проверенный код `e6e01b6dfb64c38498af77b45b8949d0de780e2f`):**
  - Package 9 (`dev/r7-pkg9-dec28` @ `d58e54f`, reviewed `40f4d4b`): все 7 боссов + ET (`2.4s` windup, 1/2/4-hero спред, Cleave), Зеркальные копии, единый `ExecuteOrderFilter`, Drow G1–G4, все 9 обычных стычек + чисто-Lua `density_cfg.lua`, `L1=PASS (12/0/1)`, `L2=PASS (98/0/1)`, 2-поточное Red-Team `APPROVE_WITH_MINOR`, синк для Simulation Lab ([docs/SIMULATION_LAB_SYNC_PKG9.md](../SIMULATION_LAB_SYNC_PKG9.md)).
  - Создана роль `.agents/agents/wc-test-infra.md` (`69dc4ab`), постоянный регламент передачи контекста (§11 `QUALITY_PROCESS.md`) и `docs/PROJECT_STATE.md`.
  - Проанализированы живые материалы от Codex в `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\` (`REPORT.txt`, `HANDOFF.txt`, `pilot.log`, `vconsole.patch`, `bb816b5`, 6 реальных WGC-кадров).
  - Слиты и проверены оба трека (`e6e01b6`): адаптация `bb816b5` (`SetWinEventHook`, одноразовое окно `ArmForTargetFocus` с поддержкой Alt-Tab/click-to-focus, отказ от `SetForegroundWindow`, политика по умолчанию `--pilot-policy vconsole_pilot`), бинарный VConsole2 `AINF 00 D4 / CMND` + маркерный ACK по `console.log` (0 утечки сырого вывода, `504 missing_vscript_ack`), `GET /capture/burst` + компактный JPEG contact sheet, step-aligned `remote_client.ps1`, исправление всех 5 дефектов `drow_g2` (выход из `lobby` в `test_idle` + `H.open=true`, `stabilizeHeroAt`, `SetCameraTarget`, мобильный `npc_winter_wolf` с 3-фазной проверкой до/во время/после стены `> 780`, опрос `wallBlocks > 0`, удаление `jpeg`, 0 правок геймплея).
  - Верификация `e6e01b6`: `test_bridge.ps1` **147 PASS / 0 FAIL**, `L1_STATIC=PASS (12/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`, независимое Red-Team Security & Code Review — **`APPROVE_WITH_MINOR`** (закрыты C1, M1, M2 и миноры).
  - Ветка `feat/autonomous-dota-testing` опубликована на `origin`, записан `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\READY.txt` (без секретов).
- **Следующие этапы (активный worktree `infra-977079b`, ветка `fix/piano-drow-baseline-977079b`):**
  - **Выполнены живые пилоты `pilot2` и `pilot3`:**
    - `pilot2` (`20261229_040047_2c41`): выявил дефект харнеса (`npc_winter_wolf` сагрился на союзных партнёров в `(430, ±430)` → `endX=523.9`); `wc-test-infra` исправил изоляцию в `infra-977079b`, Codex задеплоил на `d92e380` (`L1/L2 PASS`).
    - `pilot3` (`20261229_041850_1c4f`, `vconsole_pilot`, `focus_lost=false`, `lua_err=0`, `fileopen_err=0`, 6 чистых WGC-кадров `non_black=0.9908..0.9917`): **харнес валиден, коллизия/очистка/восстановление прохода прошли** (`BASELINE_MOVE 620.0→888.7 disp=268.7`, `BLOCK_CHECK 560.8→(608.5,-266.2) disp=291.6 wallBlocks=16 obs 82→98`, `CLEANUP obs=82 wallFx=0`, `POST_CLEANUP_MOVE 620.0→888.7 disp=268.7`, `foeCount=0`, партнёры восстановлены).
    - **Визуальное ревью `pilot4` (`20261229_043426_8949`, деплой `9df4152`, `L1/L2 PASS`):**
      - Харнес **VALID**, механика/коллизия/очистка/восстановление **PASS** (`BASELINE 620.0→888.7 disp=268.7`, `BLOCK 560.8→(455.1,-269.9) disp=310.0 wallBlocks=16 obs 82→98`, `CLEANUP obs=82`, `POST 620.0→888.7 disp=268.7`, `foeCount=0`, партнёры восстановлены, 0 Lua/FileOpen ошибок).
      - Визуально `crystal_maiden_ice.vmdl` улучшил читаемость (видны 16 ярких голубых шипов), **но стена оставалась «дырявым забором» (FAIL по KB §17.3.9):** (1) самоблокировка `canSpawnWallCell` в однопроходном цикле (`spacing=60u < GridNav 64u`) отбрасывала 7 из 23 сегментов (включая центр `(760,0)`); (2) узкая сужающаяся форма `crystal_maiden_ice.vmdl` (`40.4×37.3u` при `1.0×` → `59.8×55.2u` при `1.48×`) не давала сплошного перекрытия; (3) в центре торчал дублирующийся тёмно-серый обломок `tusk_ice_shards_model.vpcf`.
    - **Реализованный точечный фикс сплошной П-стены в `infra-977079b` (только разрешённые 6 файлов, без правок баланса/размеров/таймингов, фикс харнеса `wc-test-infra` сохранён):**
      1. `npc_units_custom.txt` (`npc_wc_gust_ice`) + `second_drow.lua` (`X.models.shard`): переход на проверенную по `vmdl_meta.json` (patch 7052) непрозрачную модель `models/props_winter/ice_spike_lrg.vmdl` (`101.3×90.7×220.1u`, `minZ=-12.0`, `maxZ=208.1`, `ice_spike_color.vmat`; precache через `hall.lua:113`, `pack_common.lua:23` и `PrecacheUnitByNameSync("npc_wc_gust_ice")` в `second.lua:46`).
      2. `second_cfg.lua`: `iceWallZ=-140`, `iceWallZJitter=8` при сохранённом `iceWallScale=1.48`, `iceWallScaleJitter=0.08` (совместимо с `check_pkg5_drow_lich.lua:854`): основание заглублено на `~150–167u` в пол (0 парения), вершина выступает на `143–193u` (~1.3–1.7× роста героя, без перекрытия камеры), сечение на уровне пола перекрывает шаг `spacing=60u` без щелей.
      3. `second_drow.lua`: двухпроходная оценка `validCells` против исходного `GridNav` **до** спавна моделей и `point_simple_obstruction` — полностью устраняет самоблокировку `16/23 → 23/23` при сохранении обхода реальных препятствий карты и повторных кастов; дублирующий `shard` (`tusk_ice_shards_model.vpcf`, требуемый неизменяемым `check_pkg5_drow_lich.lua:882`) заглублён по `CP1` (`center + Vector(0,0,-48)`) внутрь центрального ледяного столба; добавлен мягкий ледяной оттенок `SetRenderColor(210,240,255)`.
      4. `check_drow_vertical_r7.lua` + `encounters/check_all_encounters.lua`: выровнены точные проверки модели/Z/precache `ice_spike_lrg.vmdl`, усилен мок `isCellBlocked` до реального радиуса `64u` (ловит самоблокировку при однопроходном цикле) и добавлен тест реального статического препятствия (`22/23`).
  - **Честное ограничение области правок:** `check_pkg5_drow_lich.lua` вне разрешённого списка правок и жёстко требует `1 shardBase + 1 shard` (`lines 882–884`) и `scale ∈ [1.40, 1.56]` (`line 854`); если в `pilot5` из центрального столба всё ещё будет выглядывать край тёмного обломка от `shardBase`, потребуется разрешение на правку `check_pkg5_drow_lich.lua` для удаления `shardBase`/`shard` и/или разбор `CP21` в `tusk_ice_shards_model.vpcf`.
  - **Немедленный следующий шаг:** Codex прогоняет `tools/run_validators.ps1` (`L1/L2`), деплоит `infra-977079b` и открывает сессию для независимого `pilot5` (`pilot_drow_g2`) с визуальной проверкой сплошной 23-сегментной П-стены.

---

## 3. Накопленные знания (Source 2 / Dota 2 / Инфраструктура)
- **Source 2 Build 7052 (эмпирически подтверждено на ПК владельца):**
  - `dota2.exe` слушает TCP `29000` (на `0.0.0.0` даже без `-netconport`), принимает **бинарный протокол VConsole2**: 10-байтовый заголовок `AINF` (`00 D4`) → пакет `CMND` (12-байтовый заголовок, big-endian длина, ASCII команда + `0x00`). Plaintext команды молча игнорируются.
  - `jpeg` не существует в билде 7052 (`Unknown command: jpeg`).
  - **WGC (`Windows.Graphics.Capture`)** в интерактивной сессии Windows 10/11 работает отлично (чёткие `1280×720` JPEG ~170 КБ); в неинтерактивной Session 0 (SSH-сеанс на `piano`) WGC возвращает `Out of memory` и `PrintWindow` даёт чёрный кадр — это ограничение Session 0, не баг кода.
  - Прямой входящий порт `17890` по Tailscale таймаутился (Firewall); **SSH loopback tunnel over Tailscale** отработал чисто и безопасно.
- **Логика карты Winter Coop (`hall.lua:908`, `addon_game_mode.lua:322`, `test_tools.lua:797`):**
  - В `s.phase == "lobby"` (`H.open == false`) `H.tick` каждые `0.1 с` телепортирует любого героя с `y > gateGuardY` в `[0, -4120, 4]`, а `hero.switch` вызывает `H.spawn` в `-5350`. Для автотестов на арене обязательно переводить `s.phase = "test_idle"` и `H.open = true` + убирать `H.blocks`.
  - `npc_dota_hero_target_dummy` / `npc_winter_dummy` имеет `DOTA_UNIT_CAP_MOVE_NONE` — ордер 31 отклоняется движком. Для тестов блокировки пути нужен реальный мобильный юнит (`npc_winter_wolf` с отключённым ИИ врагов).
  - В `pilot-view.jpg` замечено мелкое визуальное наложение полосы статуса Chen `"Паства 0 · Дальность +0"` на нижние баффы (добавить в список живой ревизии 18 героев).
- **Сетевые реквизиты (без секретов):** хост `DESKTOP-O0UNE1O` (`piano`), Tailscale IPv4 `100.127.63.111`. Сеансовые токены и ключи НИКОГДА не сохраняются в Git или файлах резюме — запрашиваются одноразово на каждую сессию у владельца/Codex.

---

## 4. Состояние тестирования
- **Package 9 (`40f4d4b`):** `L1_STATIC=PASS (12/0/1)`, `L2_MOCK_LUA=PASS (98/0/1)`, polish 100%, Red-Team `APPROVE_WITH_MINOR`; `L3`/`L4` не выполнены.
- **Bridge v1 (`20446ae`):** `test_bridge.ps1` `88 PASS / 0 FAIL`, `L1_STATIC=PASS (12/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`, Red-Team Security `APPROVE_WITH_MINOR`.
- **Первый живой прогон Пилота 1 (`drow_g2`, `20446ae` + `bb816b5`, 28.12.2026):** **L3 FAIL (ложноположительный тест)** — зафиксировано в `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\drow-evidence\REPORT.txt` и `pilot.log`.
- **Живой прогон `pilot2` (`20261229_040047_2c41`, 29.12.2026):** **L3 FAIL (дефект харнеса)** — волк сагрился на союзных партнёров; исправлено `wc-test-infra` в `infra-977079b` (`d92e380`).
- **Живой прогон `pilot3` (`20261229_041850_1c4f`, 29.12.2026):** **Харнес VALID / коллизия+очистка PASS / визуал Drow G2 FAIL** (`models/particle/ice_shards.vmdl` = 8.4×9.1×16.0u точки).
- **Живой прогон `pilot4` (`20261229_043426_8949`, `9df4152`, 29.12.2026):** **Харнес VALID / коллизия+очистка PASS / визуал PARTIAL FAIL** (видны 16 голубых кристаллов `crystal_maiden_ice`, но 7/23 сегментов выбиты самоблокировкой `GridNav 64u` + узкий профиль + тёмный обломок в центре). Внесён сплошной фикс (`ice_spike_lrg.vmdl` + `iceWallZ=-140±8` + двухпроходная проверка `GridNav`), ожидает `L1/L2` и деплоя для `pilot5`.

---

## 5. Следующие действия
1. Codex валидирует `infra-977079b` (`tools/run_validators.ps1` — `L1_STATIC` + `L2_MOCK_LUA`), деплоит обновлённую 23-сегментную сплошную П-стену (`ice_spike_lrg.vmdl`, `iceWallZ=-140±8`, 2-pass `GridNav`) и открывает сессию для `pilot5`.
2. Координатор самостоятельно прогоняет `pilot_drow_g2` (`pilot5`) и визуально проверяет сплошность 23 сегментов, заземление, высоту, отсутствие просветов и отсутствие заметного тёмного обломка на всех 6 кадрах WGC.
3. При подтверждении визуала — закрыть Пилот 1 и перейти к оставшимся 4 архетипам (`drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`), затем раздельной проверке Package 8c / Package 9.
