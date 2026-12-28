# Резюме контекста — Инженер тестовой инфраструктуры (`wc-test-infra`)

**Дата актуализации:** 2026-12-29 00:35 MSK  
**Сводный документ проекта:** [docs/PROJECT_STATE.md](../PROJECT_STATE.md)

---

## 1. Идентификация задачи
- **Роль:** `wc-test-infra` (`.agents/agents/wc-test-infra.md`) — ответственный за развитие и обслуживание системы автономного тестирования Dota 2 (`tools/dota_bridge/`, `winter/autotest_bridge.lua`, FIFO-очередь, телеметрия, burst/contact-sheet захват, аудит ложноположительных тестов, переносимость на сервер).
- **Ключевое ограничение:** не является единственным тестировщиком; строит удобный и безопасный инструментарий, через который каждый разработчик (`wc-implementer`) и ревьюер (`wc-reviewer`) самостоятельно проверяет свои изменения в реальной Dota 2.

---

## 2. Состояние разработки
- **Владение файлами:**
  - Нативный C# мост: `tools/dota_bridge/src/{Security,LeaseQueue,KillSwitch,Capture,Input,DotaControl,HttpServer,Program}.cs`
  - PowerShell-инструментарий: `tools/dota_bridge/{build_bridge,setup_bridge,start_bridge,remote_client,test_bridge}.ps1`
  - Игровой VScript-мост: `winter/autotest_bridge.lua`, `winter/check_autotest_bridge.lua`
- **Текущая волна доработок (ветка `feat/autonomous-dota-testing`):**
  1. Адаптация `bb816b5` (`SetWinEventHook` на смену фокуса, пауза по нажатию клавиши/клика владельца, удаление `SetForegroundWindow`, pre/post-capture `LiveDotaForeground()`, политика `--pilot-policy vconsole_pilot | strict_capture | full`).
  2. Интеграция и харденинг `vconsole.patch` (бинарный протокол VConsole2 `AINF 00 D4 / CMND` с 16-битной big-endian длиной + проверка ACK по новым маркерам VScript в `console.log` + `504 missing_vscript_ack`, 0 утечки сырого вывода консоли).
  3. Добавление `GET /capture/burst` (серия кадров с реальными `t_ms` + опциональный JPEG contact sheet для экономии vision-токенов).
  4. Устранение ложноположительного `drow_g2` (выход из `lobby` → `test_idle` + `H.open=true`, `SetCameraTarget`, стабилизация позиции после `hero.switch`, реальный мобильный `npc_winter_wolf` с 3-фазной проверкой прохода до/во время/после стены, опрос `wallBlocks > 0`, удаление `jpeg`).

---

## 3. Накопленные знания и ограничения движка
- Windows Built-in `csc.exe` (`.NET 4.8`) + `Windows.Graphics.winmd` собирают `WcDotaBridge.exe` (~120 КБ) за 1 с без установки Python/Node на ПК владельца.
- `TcpListener` (вместо `HttpListener`) биндится на Tailscale/loopback без прав администратора и без `netsh urlacl`.
- В Dota 2 build 7052:
  - TCP `29000` использует бинарный VConsole2 `AINF 00 D4 / CMND`, а не plaintext Netcon.
  - `jpeg` не поддерживается (`Unknown command: jpeg`), WGC работает чисто.
  - `npc_winter_dummy` имеет `DOTA_UNIT_CAP_MOVE_NONE` — нельзя использовать для проверки блокировки перемещения.
- **Безопасность:** в `vconsole_pilot` жёстко запрещены `/input/*`, `/dota/launch`, сырой вывод VConsole и `dota_jpeg`; любые секреты/токены живут только в памяти сессии и user-private `session.token` (никогда в Git или `READY.txt`).

---

## 4. Состояние тестирования и следующие действия
- Базовый прогон `20446ae`: `test_bridge.ps1` `88/88 PASS`, `L1_STATIC=PASS`, `L2_MOCK_LUA=PASS (99/0/1)`.
- **Следующие шаги после завершения текущей волны:**
  1. Подтвердить расширенный `test_bridge.ps1` (включая бинарный mock VConsole2, `504 missing_vscript_ack`, `vconsole_pilot` блоки и `/capture/burst` + contact sheet) и `run_validators.ps1`.
  2. После открытия следующей сессии Codex прогнать реальный `pilot_drow_g2` + `burst` contact sheet и проверить визуальное соответствие Drow G2.
  3. Расширить аналогичные 3-фазные без-ложноположительных сценарии и burst-профили на 5 архетипов (`drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`), затем подготовить шаблоны сценариев для всех 18 героев, 7 боссов и 9 стычек.
  4. Подготовить скрипт переносимого клиента для CPU-сервера (PowerShell 7 / Linux `pwsh` или эквивалент curl/bash для подключения через SSH loopback tunnel / Tailscale при переезде с ноутбука Донялы).
