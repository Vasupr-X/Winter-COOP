# Резюме контекста — Управляющий агент (Coordinator)

**Дата актуализации:** 2026-12-29 19:45 MSK (финальный снимок перед переносом с `piano` на VPS)  
**Сводный документ проекта:** [docs/PROJECT_STATE.md](../PROJECT_STATE.md) | **Чек-лист VPS:** [docs/VPS_MIGRATION_CHECKLIST.md](../VPS_MIGRATION_CHECKLIST.md)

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
  - **Спасена и опубликована утренняя работа `pilot2`–`pilot4` и фикс для `pilot5` (`fix/piano-drow-baseline-977079b` @ `cc4af3c64ee1ab7d2267d847c6924d763007c2d5`):**
    - `pilot2` (`20261229_040047_2c41`): найден и исправлен дефект изоляции партнёров в `autotest_bridge.lua`.
    - `pilot3` (`20261229_041850_1c4f`): харнес **VALID**, 3-фазная коллизия+очистка **PASS**, визуал `models/particle/ice_shards.vmdl` **FAIL** (слишком мелкие 8.4×9.1×16u).
    - `pilot4` (`20261229_043426_8949`): харнес **VALID**, коллизия+очистка **PASS** (`620→888.7`, обход `(455.1,-269.9)`, `82→98→82`, 0 ошибок), но `crystal_maiden_ice.vmdl` давал 16/23 сегментов из-за самоблокировки `GridNav 64u` + узкий профиль + тёмный обломок в центре.
    - В `cc4af3c` реализован и проверен (`L1/L2 PASS 99/0/1`) фикс сплошной 23-сегментной П-стены (`models/props_winter/ice_spike_lrg.vmdl`, `iceWallZ=-140±8`, 2-pass `GridNav` против самоблокировки, заглубление `shard` по `CP1 -48`).
  - Скрипты `tools/run_validators.ps1` и `tools/validate_kv_and_static.ps1` исправлены для Linux `pwsh` (`[System.IO.Path]::GetTempPath()`, защита `$env:USERPROFILE`).
  - Подготовлен [docs/VPS_MIGRATION_CHECKLIST.md](../VPS_MIGRATION_CHECKLIST.md) (конфиг `Match User agy` для `127.0.0.1:17891`, зависимости Linux VPS, ограничения 3.8 GiB RAM для Simulation Lab, полный список веток без потерь).
- **Точка продолжения на VPS (выполняет новый координатор сразу после клонирования и настройки SSH reverse tunnel):**
  1. Дождаться деплоя `fix/piano-drow-baseline-977079b` (`cc4af3c`) от Codex и обратного туннеля на `http://127.0.0.1:17891` (`vconsole_pilot`).
  2. Самостоятельно прогнать **`pilot5` (`pilot_drow_g2`)** с VPS, проверить 23-сегментную П-стену на WGC-кадрах (+ burst contact sheet) и закрыть Пилот 1.
  3. Проверить оставшиеся 4 архетипа (`drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`).
  4. Выборочно проверить и перенести с ревью находки `experiment/wc-simulation @ 333c30b` (`MAIN_TEAM_HANDOFF_PKG9_FIXES.md`, `pkg9_boss_cc_and_chen_tame_fix.patch` — иммунитет боссов, приручение Chen, Puck teleport, лимит Meepo; без слияния ветки и без моделей).
  5. Провести раздельную живую проверку Package 8c (`dev/r7-pkg8-l3fixes` @ `29bd654`) и Package 9 (`dev/r7-pkg9-dec28`).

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
- **Первый живой прогон Пилота 1 (`drow_g2`, `20446ae` + `bb816b5`, 28.12.2026):** **L3 FAIL (ложноположительный тест)** — зафиксировано в `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\drow-evidence\REPORT.txt` и `pilot.log`; игровой код не менялся, исправляется тест-харнесс.

---

## 5. Следующие действия
1. Дождаться завершения `track/bridge-vconsole-sec` и `track/bridge-vscript-fix`, слить в `feat/autonomous-dota-testing`, прогнать `test_bridge.ps1` и `run_validators.ps1`.
2. Провести независимое Red-Team ревью (`wc-reviewer`) объединённого коммита (особенно перенос `bb816b5` и `vconsole.patch`).
3. Опубликовать `feat/autonomous-dota-testing` в `origin`, записать `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\READY.txt` (без секретов!) для локального Codex.
4. После открытия новой защищённой сессии Codex — самостоятельно выполнить повторный Пилот 1 (`drow_g2`) с реальным визуальным анализом Ice Shards (включая burst/contact sheet), затем 5 архетипов и раздельную проверку Package 8c / Package 9.
