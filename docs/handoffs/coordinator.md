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

---

## 6. VPS Checkpoint (2026-12-30 — `wc-main` Coordinator)

- **Актуальные ветки и SHA:**
  - `feat/autonomous-dota-testing` (`~/wc/development`): **`9e2bbd75db80b34a28e01e135f8ad702b2749ec9`** (`AGENTS.md`, `GEMINI.md`, `docs/DESIGN_PROPOSALS.md`; `L1_STATIC=PASS 11/0/1`, `L2_MOCK_LUA=PASS 99/0/1`).
  - `fix/piano-drow-baseline-977079b` (`~/wc/pilot5`): **`cc4af3c64ee1ab7d2267d847c6924d763007c2d5`** (`9 files, +415/-233` поверх `977079b`).
  - Авторитетный источник дизайна: `origin/chore/design-dec29:docs/design/Winter_Coop_R7_Design_Delta_2026-12-29.md` (`22823d5`) + приоритет последних решений владельца.
- **Синхронизация с Simulation Lab:**
  - Lab опубликовала `823cb3e` (только инструкции); Stage5 seed10 (`d41a0756df7b9fb2`) — экспериментальный прогон, **не** дизайн.
  - Подтверждено Lab: общее кэширование модификаторов небезопасно; Windows-команда `sim_runner.lua:571` требует отдельного фикса на стороне Lab.
- **Точные критерии технической приёмки `Pilot5` (`pilot_drow_g2` @ `cc4af3c`, за гейтом моста и владельца):**
  1. **Pre-flight:** сверены и закрыты расхождения по 3 локальным файлам на ПК владельца; установленный аддон точно соответствует `cc4af3c`; `sshd` (`PermitListen 127.0.0.1:17891` для `agy`) активен; сессия `WcDotaBridge` (`vconsole_pilot`) открыта владельцем.
  2. **Поведенческий цикл (0 ложных PASS):** `heroStableOk=true` (без телепорта в лобби), `baselineMoveOk=true` (мобильный `npc_winter_wolf` проходит коридор до стены), `castOk=true` + `wallSeen=true` (`peakModels=23` / сплошная П-стена `ice_spike_lrg.vmdl`, `iceWallZ=-140±8`), `wallBlockedOk=true` (`preWallBlocks > 0` и `midWallBlocks > 0`, волк реально остановлен), `cleanEnd=true` (`0` утечек моделей/блоков/FX/obstructions), `postCleanupMoveOk=true` (коридор снова проходим).
  3. **Визуальные и лог-доказательства:** WGC-кадры всех 5 шагов + burst/contact sheet подтверждают 0 щелей и 0 торчащего тёмного обломка; `0` `Script Runtime Error` / `ERROR_FILEOPEN` в `console.log`; повторный запуск чистый.
- **Оффлайн-триаж регрессий R7 (по дельте 29.12 @ `22823d5`, без новых механик и без пуша до ревью):**
  1. `wc-test-infra`: Linux-разделитель пути в `tools/dota_bridge/remote_client.ps1` и ожидание стены `pollG2Wall` в `drow_full` (`winter/autotest_bridge.lua`).
  2. Регрессионный аудит соответствия кода дельте 29.12: 13 разрешённых / запрещённых целей Chen, контракты боссов (вкл. Elder Titan: пол повреждает только стомп Astral Spirit, Earth Splitter — никогда; Ogre/Razor/AA/Enigma; геройский CC и запрет приручения у зеркал), эвакуация/экономика.
- **Ограничения и блокеры:** без новых механик, без правок `main`, без `git push` до ревью, без доступа к игре/мосту/ПК владельца; ждём `sshd` (`agy-forwarding.sh`), согласование локального `user.email`, сверку 3 локальных файлов и разрешение владельца на `pilot5`.

---

## 7. Итоги повторного делегирования `Pilot5` (2026-12-30 — второй тайминг-прогон и слепой тест)

- **Независимые ID делегирования (`cc4af3c`):**
  - `wc-test-infra` (`pilot5`): `id = ae6f0c1b-caf1-49cf-a770-693fba55a374` (`reviewOf = null`).
  - `wc-reviewer` (`pilot5`): `id = 24e7802f-d1b6-43ee-a704-b78f09153ae2` (`reviewOf = ae6f0c1b-caf1-49cf-a770-693fba55a374`).
- **Вердикты:**
  - **Ревьюер (`wc-reviewer`):** **`PASS`** (отчёт `wc-test-infra` корректен, факты отделены от прогнозов).
  - **Функциональный `L3_ENGINE_TECH`:** **`PASS`** — логами подтверждены мобильный baseline (`620.0→888.7`, `disp=268.7`, `speed=310.0`), коллизия стены (`BEFORE_CAST wallBlocks=0` во 2-м прогоне; `preWallBlocks=23`; `blockEndX=687.0` и обход `560.2,-229.9`, `wallBlockedOk=true`), полная очистка (`endWalls/Blocks/Models/Fx=0`, `obs 82→82`) и повторное открытие пути (`POST_CLEANUP_MOVE 620.0→888.7`).
  - **Тайминг съёмки (stock vs diagnostic):** в stock-прогоне зафиксирован **дефект тайминга захвата** (`01_precast` снят уже после каста); диагностический прогон с задержкой **`+2.8с`** локализовал проблему и подтвердил чистоту механики (независимый слепой тест различил кадры `E/F/D`).
  - **Визуальный / игровой `L4_AUTHOR_PLAYTEST`:** **`OPEN`** — визуальные зазоры кристаллов на `03_blocked_path` и игровое качество оценивает исключительно владелец.
- **Известный Lua-дефект (зафиксирован отдельно):** `common.lua:164` self-test `SetParticleControl got table`.
- **Статус R7:** **Owner hold for R7** — никаких новых реализаций и развёртывания R7 до явного решения владельца. Ожидание дальнейших указаний.

---

## 8. Итоги автономного прогона R8 Акт I (2026-12-31 — `wc-main` Coordinator)

- **Источник дизайна:** `origin/chore/design-r8-dec30` (`1b71cd8`, модульная база `docs/design/Winter_Coop_R8/`).
- **Выполненные и проверенные срезы (ветка `feat/autonomous-dota-testing`):**
  1. **Коммит `b939aa2` (`r8-act1-nodeath-bonus-and-normal-scaling`):**
     - **Срез 1 (`02_PROGRESSION.md §2.4 [У]`):** учёт смертей команды за бой/эвакуацию (`winter/run.lua`: `fightHeroDeaths`, `resetFightDeaths`, `isNoDeathFight`), `+15%` бонус от реально заработанной базовой награды (`winter/economy.lua`: `noDeathBonusPct = 0.15`), сквозная интеграция в `winter/progression.lua` (отдельное событие `NO_DEATH_BONUS` в `Trace.log`) и `addon_game_mode.lua` (`advanceCampaign` + сброс на старте боя).
     - **Срез 2 (`02_PROGRESSION.md §1.2 [У]`):** чисто-Lua настраиваемое масштабирование max HP и базовых атак обычных врагов по номеру стычки (`winter/encounters/density_cfg.lua`: `[Э]` +10/+15/+17% с клампом `1..9`, `NaN`-защитой, `spellMult = 1.0`), подключённое через общий идемпотентный `Manager:applyNormalEnemyScale` в `winter/encounters/manager.lua` и `winter/arena.lua` (покрывает и `spawnUnit`, и `A.queue -> A.update -> A.spawn`; боссы и босс-фазы исключены).
     - **Ревью (`wc-reviewer` `3b69d084...`):** после закрытия всех 4 блокеров — **`APPROVE_WITH_MINOR`**.
     - **Валидаторы (`wc-run validators`):** `L1_STATIC=PASS (11/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`.
  2. **Аудит и критические runtime-фиксы `Ogre Duo` (`winter/bosses/ogre_duo.lua`, `wc-reviewer` `d767b4b4...`):**
     - Исправлен **CRITICAL** forward-reference баг `damageHeroesInCircle` (ранее все камни от прыжка и яростного удара наносили `0` урона и `0` стана из-за тихого `pcall` в `runTimer`), добавлено логирование ошибок `finish` в `runTimer`.
     - Исправлен **MAJOR** баг Cold Embrace (`tryCheckColdEmbrace`): точный float HP% вместо усечения `GetHealthPercent()` до `0` при `<1% HP`, убран безусловный реарм в `_wcOnDestroy` (исключён бесконечный цикл Cold Embrace).
     - Исправлен **MAJOR** баг ярости Громилы (`+60 AS`): масштабирование `smash` `windup`/`cooldown` и `globalAttackGap` при `ctx.bruteEnraged = true`.
     - Исправлен **MINOR-MAJOR** баг `boss_died`: прерывание `frost_shield` через `interruptBossAttack` при смерти Громилы (Чародей больше не зависает на ~4.1с).
     - **Валидаторы (`wc-run validators`):** `L1_STATIC=PASS (11/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`.
  3. **Вертикальный срез Моржогров (`04_ENCOUNTERS/07_walrus.md`, `walrus.lua`, `npc_units_custom.txt`, `pack_all.lua`, `progression.lua`):**
     - 2 типа юнитов (`npc_winter_walrus_small` — малый приручаемый без активных способностей; `npc_winter_walrus_large` — 6–8 больших прыгунов, 4.0с дуга, предсказуемая зона приземления без самонаведения, атакуемые в ближнем бою на всей дуге, не приручаются, без автоатак).
     - Заменили `meepo` в `Progression.NORMAL_POOL` (модули и регистрация `meepo` сохранены как отложенные в `deferredEncounterIds`).
     - Зарегистрированы в `Registry` и `WinterTestTools` (`247` действий, `L1_STATIC=PASS 11/0/1`, `L2_MOCK_LUA=PASS 99/0/1`).
  4. **Независимое ревью `wc-reviewer` (`8e2e9755...`) по `6d0053b` и закрытие всех блокеров:**
     - В `walrus.lua`: исправлены API `common.lua` (`E.clearSession`, `E.cancelBucket`, `E.scheduleTimer`), `mgr:queueGroup` (`unitKind`/`pool`), `setReinforcementPolicy` (`useActDensity=true`), `wcJumpReadyAt` stagger guard, сдвиг `j.startTime` на паузе, `u.wcBusy=true`, `E.groundPos`, `FindClearSpaceForUnit`, `TestTools` `label`/`ctx.tools:execute`/`onSpawn`.
     - В `pack_common.lua`: `X.ordinary(u)` теперь отклоняет `u.wcUntameable` (Chen не может приручить `walrus_large`, `walrus_small` остаётся приручаемым).
     - В `ogre_duo.lua`: исправлен `ipairs` по строковой карте `ctx.bruteBoss.patterns` → прямое масштабирование `ctx.bruteBoss.patterns.smash.cooldown = 2.8 * speedScale`.
     - В `check_all_encounters.lua`: добавлен поведенческий L2-тест `-- 13. Walrus` (`onStart` + `mockArena.queue`, `X.ordinary`, `pickNextLanding`, `startJump -> cancelJump -> cleanup`).
     - **Итог ревью:** **`APPROVE_WITH_MINOR`**; `L1_STATIC=PASS (11/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`.
  5. **Волна 1 героев (Drow Ranger, Sven, Juggernaut, Pudge, Primal Beast) + Mirror Copies (`ae6bce0`, `980c2f9`, `c62b728` + текущий коммит):**
     - **Drow Ranger (`second_drow.lua`, `modifier_wc_drow_slide.lua`):** защита от невидимых стаков поверх снеговика (`modifier_wc_bite_ice`), `IsServer()`/`X.valid` в DoT, исключение `npc_wc_gust_ice` из unstuck, `StartGesture(ACT_DOTA_CHANNEL_ABILITY_3)` и прерывание `IsSilenced()`/`IsHexed()` в G3, исключение Break/invuln/attack-immune в G4.
     - **Mirror Copies (`mirror_copies.lua`, `addon_game_mode.lua`):** `isComplete` с проверкой `pendingSpawns`, `FIND_UNITS_EVERYWHERE` + `MAGIC_IMMUNE`/`OUT_OF_WORLD` в `collectMirrorSummons`, `copy.wcUntameable = true`, маршрутизация 1-retry финала в `addon_game_mode.lua` независимо от ранних вайпов кампании.
     - **Sven (`pack_sven.lua`):** Break-проверка в G2, `isMotionControlled(h)` в Warcry G3, `Trace.particleDestroy(slash)`.
     - **Juggernaut (`swordsman.lua`):** восстановление `o:SetActivated(true)` при выключении G2, защита `ward()` от `m.reply` и невалидной цели.
     - **Primal Beast (`momentum.lua`, `pack_beast.lua`):** `IsHexed()` в Onslaught, `PassivesDisabled()` и `X.live(h)` в `P.slam`.
     - **Pudge (`second_pudge.lua`, `pudge_junior_ai.lua`):** `hold_dismember_channel` в `pudge_junior_ai.lua` (устранено самопрерывание Dismember через 0.22с), `PassivesDisabled()` в `syncInnateStr`.
     - **Проверки:** `L1_STATIC=PASS (11/0/1)`, `L2_MOCK_LUA=PASS (99/0/1)`.
- **Следующая очередь R8 (точка продолжения):**
  1. Оставшиеся находки `Ogre Duo` (`d767b4b4...`): реальное ускорение scripted `smash` при ярости (`+60 AS`), проверка stun/freeze на windup и `ice_projectile` в `dev.lua`/TestTools + `L3` проверка VFX.
  2. Вертикальный срез **Моржогров** (`04_ENCOUNTERS/07_walrus.md`, замена `meepo` в активной девятке с сохранением модулей Meepo как отложенных).
  3. Выравнивание белого списка 13 целей **Chen** (`03_HEROES/chen.md`) и параллельные треки 18 героев / остальных боссов / зеркального финала.

---

## 9. Полный R8-аудит и P0/P1 исправления (2026-12-31 — все 18 героев, 7 боссов, 9 стычек, игровые системы)

- **Базовый опубликованный HEAD:** `15b1b1f8368cbfc9186bcd5607b3779b11d1357c` (`feat/autonomous-dota-testing`, включая фикс `80cc7bb` — экстренное спасение 1/забег не действует в Mirror Copies финале, и `15b1b1f` — убрано необоснованное прерывание Drow G3 по Silence).
- **Блокер публикации (headless permission):**
  - Команда `/home/agy/wc/access/wc-run git commit -m "..."` отклоняется `permission check failed for unsandboxed ...: user denied permission to run command`.
  - Предложено владельцу точечное расширение `permissions.allow` в `settings.json`: `"Bash(/home/agy/wc/access/wc-run git commit -m *)"`.
- **Завершённые независимые аудиты (`wc-reviewer`) и применённые P0/P1 фиксы в рабочем дереве:**
  1. **Wave 2 героев (Lycan, Earth Spirit, Bounty Hunter, Templar Assassin — проверено `task-1017`: `L1=PASS 11/0/1`, `L2=PASS 99/0/1`):**
     - `second_lycan.lua`: `X.valid(currentTarget)` в `selectRageTarget`, `ability:EndCooldown()` при `lock_failed`.
     - `earth_spirit.lua`: защита от двойного `X.cut` в `clearMagnet`/таймере, `local started=X.arc(...)` против утечки `pullFx`, `wc_sven_storm_bolt` + `magnets[magnet]==field` в `R.intercept`, `rock_distance<=0` fallback.
     - `hunter.lua`: `record=e.record` в `B.start`, `PassivesDisabled()` guard в `B.landed` (Break на Jinada), `IsInvulnerable()`/`IsOutOfGame()` и nil-guard `o` в `impact()`.
     - `assassin.lua`: `pcall` на `OnSpellStart`, `IsStunned`/`IsHexed`/`IsSilenced`/`IsDisarmed` guards в `meld`/`A.attack`, `(not m.on or m.on[...]==1)` в таймерах `A.cast`/`A.attack`.
  2. **Wave 3 героев (Faceless Void, Silencer, Puck, Lich — проверено `task-1055`/`task-1063`: `L1=PASS 11/0/1`, `L2=PASS 99/0/1`):**
     - `faceless_void.lua`: null-caster guard и `IsDebuff()` в `modifier_wc_dilate`, team-check в `wc_dilate` (фикс self-damage в дуэлях), `u.wcWalkToken` против конфликта Reverse Time Walk с активным таймером, пропуск `modifier_wc_*` и аур в Time Zone, nil-guard `scar` и `run.setHearts` в `R.settle`.
     - `modes.lua` + `mages.lua`: сброс `m.vow=false` в `v:OnDestroy()` и `S.sync`, nil-guard `R.buff("suppress")` в `S.tick`, проверка `exMod` перед `AddNoDraw`/`ProjectileDodge` в `wc_phase`, `cleanupCoil` перед перекастом Dream Coil.
     - `second_lich.lua`: nil-guards `o`/`u` и `slot.replacement`, защита от повторного `motionMod:Destroy()`, `L.finish(h,"recast")` при перекасте `wc_orbit`.
  3. **Wave 4 героев (Techies, Brewmaster, Io, Batrider, Chen):**
     - `waves.lua` + `pack_tech.lua`: сохранение `wcMineChainHops` (не сбрасывать на каждом приземлении), `IsMagicImmune()` на врагах для Proximity Mines, `IsNull`/`IsHidden`/`IsHexed` guards в `B.jump`. *(Примечание: удаление сброса `wcMineChainHops=0` в `waves.lua:389` вызывает 1 FAIL в `tools/mock_dota_smoke.lua` — не подгоняем игровую логику под мок-тест, требуется проверка/обновление самого теста).*
     - `support.lua` + `potions.lua` + `mirror_copies.lua`: nil-guard `R.buff("drunk")` в `B.tick`, сброс `m.mistake=nil` в `B.start`, `pcall` вокруг `m.double`, пропуск `IsOutOfGame`/`IsInvulnerable` для зелий и `stepPortals`, разрыв Io Tether при смене команды, `tonumber(dealt) or 0` в Shard-луче, Shard `unlimited_stacks` + `7s` fallback в масляной луже Batrider, `IsInvulnerable`/`IsOutOfGame` guard на `flightfire` stacks, маппинг 4 `wc_brew_*` и исключение `wc_jaunt`/`wc_lasso_release` в `mirror_copies.lua`.
     - `pack_common.lua` + `chen.lua`: безопасные `X.valid`/`X.live` для объектов без `IsNull`/`IsAlive`, `X.live(u)` в `X.ordinary`, очистка `m.bless` при смерти Chen, nil-guard `R.buff("flock")` и `M.status`.
  4. **Боссы (Treant Protector, Ancient Apparition, Elder Titan, Enigma, Jakiro, Razor):**
     - `link_modifiers.lua`: Client-VM регистрация всех 6 модификаторов Treant.
     - `ancient_apparition.lua`: `sm.wcUntameable=true` для снеговика, CP1 радиуса Ice Vortex, отслеживание/очистка `crystalNovaFx`.
     - `titan_spirit.lua` + `titan_modifiers.lua`: `live(h)` перед `h:GetAbsOrigin()` в `Spirit.finishStomp`, `IsServer()`/null/alive guards в `modifier_wc_et_fall`.
     - `enigma.lua`: `e.wcUntameable=true` для Эйдолонов.
     - `jakiro.lua`: `st.diveActive` guard в `castSweepingDualBreath`, сброс `wcBusy` при неуспешном переходе, nil-guard `CreateUnitByName`.
     - `razor.lua`: `g.wcUntameable=true` для генераторов, `cleanupEntity=false` в `objects:registerObject`, `st.recoveryActive` guard в `castArcLightning`.
  5. **Обычные стычки и игровые системы:**
     - `encounters/common.lua` + `encounters/trolls.lua`: фильтр `IsInvulnerable`/`IsOutOfGame` в `findOpposingHeroes`, отмена Voodoo при `healer.wcTamed`.
     - `addon_game_mode.lua` + `npcs.lua`: `IsNull()` guards в `tick()`, сброс `h.deathPlace=nil` при респавнах, ограничение `R.wipe` фазой `s.phase=="fight"`, заморозка `bm.brewAt` в `freezeRest`, очистка триалов/NPC перед дуэлями, запрет `extract` негативных сокетов, удаление сброса `ogreSwapUsed` в `startOgreTrial`.
- **Верификация текущего рабочего дерева (`task-1254`):**
  - `L1_STATIC`: **PASS** (`11 PASS, 0 FAIL, 1 WARN`, `L1_MODIFIER_API_CONTRACT PASS` на 218 Lua-файлах).
  - `L2_MOCK_LUA`: **PASS** (`99 PASS, 0 FAIL, 1 WARN`) — закрыты оба блокера финального Red-Team ревью (`af633790...`): исправлена сигнатура `Driver.think` в `ancient_apparition.lua`, добавлен откат `wcMineHopResetAt` в `waves.lua` и обновлён `check_techies_pinball.lua` под проверку 4.0s окна сброса.
  - `L3_ENGINE_TECH`: **NOT RUN** для нового батча (требует живой Dota 2 / VPK).
  - `L4_AUTHOR_PLAYTEST`: **OPEN** (личная приёмка владельца).
