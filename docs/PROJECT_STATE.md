# Winter Coop — Сводный документ состояния проекта (`PROJECT_STATE.md`)

**Последнее обновление:** 2026-12-29 19:45 MSK (подготовка к переносу команды с `piano` на VPS)  
**Точка входа:** Этот документ — главный сводный снимок состояния всего проекта (регламент: [docs/QUALITY_PROCESS.md](QUALITY_PROCESS.md) §11). Чек-лист переезда: [docs/VPS_MIGRATION_CHECKLIST.md](VPS_MIGRATION_CHECKLIST.md). Индивидуальные резюме агентов хранятся в `docs/handoffs/`.

---

## 1. Структура команды и распределение ответственности

| Роль (в `.agents/agents/`) | Зона ответственности | Статус |
|---|---|---|
| **Coordinator** (main agent) | Интеграция, контракты, worktree, приёмка резюме, `PROJECT_STATE.md`, `HANDOFF.md`, связь с владельцем и локальным Codex | Активен |
| **`wc-test-infra`** (NEW, выделен 29.12.2026) | Обслуживание `WcDotaBridge`, протокол VConsole2 (`AINF`/`CMND`), `winter/autotest_bridge.lua`, FIFO-очередь сессий, артефакты прогонов (кадры, burst-листы, логи), телеметрия, аудит ложноположительных тестов, переносимость на сервер. **Не является единственным тестировщиком** — все разработчики сами проверяют свои правки в Dota 2 | Активен |
| **`wc-implementer`** (`pro`) | Вертикальные срезы героев, боссов, стычек и инструментов в изолированных worktree + L1/L2 + живая проверка в Dota 2 | Активен |
| **`wc-qa`** (`pro`) | Независимые black-box поведенческие тесты | По запросу |
| **`wc-source2`** (`pro`, read-only) | Аудит нативных ресурсов Source 2 (VPCF, CP, VMDL, анимации, звуки) | По запросу |
| **`wc-reviewer`** (`pro`, read-only) | Независимое Red-Team ревью кода, безопасности и реальных игровых доказательств | Активен |
| **`wc-researcher`** (`flash`, read-only) | Точечный аудит KB, кода и каталогов | По запросу |
| **Local Codex** (ПК владельца) | Техническое взаимодействие с ПК владельца (сборка/компиляция карты/Panorama, установка, открытие защищённых сессий моста). **Не выполняет игровое тестирование и анализ кадров за удалённых агентов** | Подключён через SSH/Tailscale + inbox |

---

## 2. Актуальные ветки, сборки и worktree

| Ветка | Актуальный SHA | Назначение и статус |
|---|---|---|
| **`fix/piano-drow-baseline-977079b`** | `cc4af3c64ee1ab7d2267d847c6924d763007c2d5` | **АКТИВНАЯ ВЕТКА ПИЛОТА 5 (опубликована на `origin`!).** Поверх `977079b`: изоляция партнёров (`pilot2`/`pilot3`) + фикс сплошной 23-сегментной П-стены Drow G2 (`ice_spike_lrg.vmdl`, `iceWallZ=-140±8`, 2-pass `GridNav`, `L1/L2 PASS` `99/0/1`). Ждёт деплоя Codex и живого прогона `pilot5` с VPS |
| **`feat/autonomous-dota-testing`** | Обновляется (проверенный код `e6e01b6` + фикс Linux `pwsh` валидаторов + VPS handoff) | Базовая ветка автономного моста (`WcDotaBridge`, VConsole2 `AINF 00 D4 / CMND`, `vconsole_pilot`, `ArmForTargetFocus`, `/capture/burst`, `wc-test-infra`, §10–§11 регламента). `test_bridge.ps1` **147/147 PASS**, `L1/L2=PASS`, Red-Team `APPROVE_WITH_MINOR` |
| `local/bridge-focus-20446ae` | `bb816b527f33aac0e347d6bc1126e4e7e61bf3e5` | Историческая ветка локального Codex (правки перенесены и прошли ревью в `e6e01b6`) |
| **`dev/r7-pkg9-dec28`** | `d58e54fd551673092050b484c015ebe914bcceda` (reviewed `40f4d4b`) | Накопительный Package 9 (дизайн-дельта 28.12: 7 боссов + ET 2.4с/спред/Cleave, Drow G1–G4 + хуки героев, 9 стычек + чисто-Lua `density_cfg.lua`). **Ждёт живой проверки через мост после Пилота 5** |
| **`dev/r7-pkg8-l3fixes`** | `29bd6548809e66d6029b63fdc79cd37a4d785fb4` (reviewed `0f86449`) | Package 8c (`inner_3840`, 3 торговца + 7 NPC, Lich 15%/25% current, wearables). **Заморожен нетронутым для отдельной проверки 8c** |
| `dev/r7-trunk` | `05a049a496121e74591aab890a3c8f8877753c14` | Базовая установленная сборка Package 7 |
| `experiment/wc-simulation` | `333c30b70752a817b8848a0b47f4208403cb674d` (Phase 2 Final, опубликован на `origin`) | Отдельное направление Simulation Lab (**не сливать целиком!**). После Пилота 5 — выборочно проверить `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch` и `MAIN_TEAM_HANDOFF_PKG9_FIXES.md` в отдельном срезе с ревью |
| `main` | `f38d2b796445f9e38dc33f10aef3b407de8aa69d` | Защищена (без изменений до одобрения владельца) |

---

## 3. Состояние `WcDotaBridge` и доступность игрового окружения

- **Подтверждённые факты на реальном ПК владельца (28.12.2026, Dota 2 build 7052):**
  - **WGC (`Windows.Graphics.Capture`) работает** и отдаёт чёткие `1280×720` JPEG (`before.jpg`, `second-4.jpg`, `second-8.jpg`, `second-14.jpg`, `second-36.jpg`, `pilot-view.jpg` проверены мультимодальной моделью в контексте Antigravity).
  - **Сетевой канал:** прямой входящий `17890` дал таймаут; **защищённый loopback-туннель через SSH over Tailscale отработал стабильно** (временный туннель закрыт после сеанса).
  - **VConsole build 7052:** Dota 2 слушает TCP `29000` (даже без `-netconport`), но игнорирует plaintext; работает бинарный протокол **`AINF 00 D4 / CMND`** + подтверждение по новым маркерам VScript в `console.log`.
  - **Консольная команда `jpeg`:** не поддерживается в билде 7052 (`Unknown command: jpeg`) — визуальный захват идёт только через WGC.
  - **Ложноположительный Пилот 1 (`drow_g2`, 28.12.2026 — FAIL / НЕ ПРИНЯТ):**
    1. В фазе `lobby` (`hall.lua:908`) герой с `y > gateGuardY` телепортировался назад в `[0, -4120, 4]`.
    2. Камера оставалась в стартовой комнате (не вызывался `SetCameraTarget`).
    3. Тестовый манекен имел `DOTA_UNIT_CAP_MOVE_NONE` (ордер 31 отклонён), поэтому `blockedOk` был ложноположительным.
    4. Шаг `02_wall_active` на `+0.4 с` сработал до появления стены (`wallModels=0`, тогда как на `t=165.7` уже `16/16`).
- **Текущий статус доступа:** сеанс закрыт до завершения наших исправлений, ревью, публикации ветки и записи `READY.txt` (без секретов) в `C:\Users\RemoteWork\WinterCoop-Inbox-bridge-bb816b5\`.

---

## 4. Очередь живого игрового тестирования Dota 2 (после переезда на VPS)

1. **Пилот 5 (ЗАКРЫТИЕ ПИЛОТА 1 `drow_g2`):** Codex деплоит `fix/piano-drow-baseline-977079b` (`cc4af3c`) и открывает обратный SSH-туннель на `127.0.0.1:17891` на VPS → агент с VPS прогоняет `pilot_drow_g2` и визуально подтверждает сплошную 23-сегментную П-стену (`ice_spike_lrg.vmdl`, 0 щелей, 0 торчащего тёмного обломка, 3-фазный проход волка).
2. **Проверка 5 архетипов механик:** `drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input` (с burst/contact-sheet последовательностями кадров).
3. **Выборочный аудит и перенос находок Simulation Lab (`experiment/wc-simulation @ 333c30b`):** в отдельном срезе с ревью проверить `simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`, `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch` (иммунитет боссов с сохранением урона/не-CC, приручение Chen, телепортация Puck, лимит Meepo), `WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`, `MECHANICS_FIDELITY_MATRIX.md` (без слияния экспериментальной ветки и без интеграции моделей).
4. **Раздельная живая проверка Package 8c (`dev/r7-pkg8-l3fixes` @ `29bd654`).**
5. **Раздельная живая проверка Package 9 (`dev/r7-pkg9-dec28` + `autotest_bridge.lua`):** все 18 героев (начиная с Drow Ranger), 7 боссов, зеркальные копии, 9 обычных стычек, плотность Актов I–III, Director + HordeAI.

---

## 5. Перенос на VPS (3.8 GiB RAM, 0 GPU) — статус и ограничения

- **Готово на VPS:** Antigravity работает, авторизация активна, Hub доступен, восстановление контекста проверено.
- **Текущие инфраструктурные задачи на VPS (выполняет Codex / оператор VPS, см. [docs/VPS_MIGRATION_CHECKLIST.md](VPS_MIGRATION_CHECKLIST.md)):**
  1. **SSH Reverse Forwarding для пользователя `agy`:** разрешить `Match User agy` с `AllowTcpForwarding all`, `GatewayPorts no`, `PermitListen 127.0.0.1:17891` (сохраняет `-L` для Hub и запрещает публичные порты).
  2. **Зависимости на VPS:** `git`, `luajit`, `pwsh` (PowerShell 7 для `run_validators.ps1` и `remote_client.ps1`; скрипты `run_validators.ps1` и `validate_kv_and_static.ps1` исправлены для Linux `[System.IO.Path]::GetTempPath()`), `nodejs`, `curl`.
  3. **Ограничение RAM для Simulation Lab (3.8 GiB RAM, 0 GPU):** LuaJIT-симуляция, реплеи и бенчмарки работают легко (`<300 MiB RAM`), а тяжёлое обучение PyTorch CPU требует 2–4 GiB swap-файла + жёсткого ограничения потоков (`OMP_NUM_THREADS=1..2`, `MKL_NUM_THREADS=1..2`, по одному воркеру, никогда параллельно с активным Antigravity/валидаторами).
- **Реестр индивидуальных резюме агентов (`docs/handoffs/`):**
  - [docs/handoffs/coordinator.md](handoffs/coordinator.md) — резюме управляющего агента.
  - [docs/handoffs/test_infra.md](handoffs/test_infra.md) — резюме `wc-test-infra`.
  - [docs/VPS_MIGRATION_CHECKLIST.md](VPS_MIGRATION_CHECKLIST.md) — пошаговый чек-лист переезда и восстановления на VPS.
