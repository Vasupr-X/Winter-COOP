# Резюме контекста — Управляющий агент (Coordinator)

**Дата актуализации:** 2026-12-29 00:35 MSK  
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
- **Выполнено:**
  - Package 9 (`dev/r7-pkg9-dec28` @ `d58e54f`, reviewed `40f4d4b`): все 7 боссов + ET (`2.4s` windup, 1/2/4-hero спред, Cleave), Зеркальные копии, единый `ExecuteOrderFilter`, Drow G1–G4, все 9 обычных стычек + чисто-Lua `density_cfg.lua`, `L1=PASS (12/0/1)`, `L2=PASS (98/0/1)`, 2-поточное Red-Team `APPROVE_WITH_MINOR`, синк для Simulation Lab ([docs/SIMULATION_LAB_SYNC_PKG9.md](../SIMULATION_LAB_SYNC_PKG9.md)).
  - Первая версия моста (`feat/autonomous-dota-testing` @ `20446ae`): C# `WcDotaBridge.exe`, VScript `autotest_bridge.lua`, 88/88 тестов моста, Red-Team Security `APPROVE_WITH_MINOR`.
  - Создана роль `.agents/agents/wc-test-infra.md` (`69dc4ab`).
  - Внедрён постоянный регламент передачи контекста (§11 `QUALITY_PROCESS.md`) и `docs/PROJECT_STATE.md`.
  - Проанализированы живые материалы от Codex в `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\` (`REPORT.txt`, `HANDOFF.txt`, `pilot.log`, `vconsole.patch`, `bb816b5`, 6 реальных WGC-кадров).
- **В процессе (2 параллельных worktree от `69dc4ab`):**
  - `track/bridge-vconsole-sec` (`.worktrees/bridge-vconsole-sec`): адаптация `bb816b5` (фокус/пауза/отказ от focus-steal), `--pilot-policy vconsole_pilot`, бинарный VConsole2 `AINF 00 D4 / CMND` + маркерный ACK без утечки сырой консоли, `GET /capture/burst` + компактный contact sheet, step-aligned `remote_client.ps1`.
  - `track/bridge-vscript-fix` (`.worktrees/bridge-vscript-fix`): фикс ложноположительного `drow_g2` (выход из `lobby` в `test_idle` + открытие ворот `H.open=true`, стабилизация позиции после `hero.switch`, `SetCameraTarget`, мобильный волк + 3-фазная проверка до/во время/после стены, опрос появления `wallBlocks > 0`, удаление неподдерживаемого `jpeg`).
- **Не начато (следующие этапы):**
  - Независимое Red-Team ревью обновлённой `feat/autonomous-dota-testing`, публикация на `origin`, запись `READY.txt` в инбокс Codex.
  - Самостоятельное подключение к новой сессии Codex, повторный Пилот 1 (`drow_g2`), проверка 5 архетипов, раздельная проверка Package 8c и Package 9.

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
