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
- **Проверенный коммит `e6e01b6dfb64c38498af77b45b8949d0de780e2f` (`feat/autonomous-dota-testing`):**
  - `tools/dota_bridge/test_bridge.ps1`: **147 PASS / 0 FAIL** (включая бинарный mock VConsole2 `AINF 00 D4 / CMND`, `504 missing_vscript_ack`, `vconsole_pilot` и `strict_capture`, `/capture/burst` + `1280×966` contact sheet, in-process тесты `KillSwitch` `M2-1..M2-7` включая `ArmForTargetFocus` + Alt-Tab/click-to-focus + `WM_LBUTTONUP` + `Ctrl+Alt+F12`).
  - `tools/run_validators.ps1`: **`L1_STATIC=PASS (12/0/1)`**, **`L2_MOCK_LUA=PASS (99/0/1)`** (0 правок игрового кода).
  - Независимое Red-Team Security & Code Review: **`APPROVE_WITH_MINOR`**.
- **Актуальная ветка Пилота 5:** `fix/piano-drow-baseline-977079b` @ `cc4af3c64ee1ab7d2267d847c6924d763007c2d5` (опубликована на `origin`, `L1/L2 PASS 99/0/1`: изоляция партнёров в `autotest_bridge.lua` + 23-сегментная П-стена `ice_spike_lrg.vmdl` + 2-pass `GridNav`).
- **Перенос на Linux VPS (3.8 GiB RAM, 0 GPU):**
  - `WcDotaBridge.exe` остаётся строго на Windows ПК владельца; на VPS запускается только клиент (`pwsh tools/dota_bridge/remote_client.ps1 -BaseUrl "http://127.0.0.1:17891" ...` или `curl`) через обратный SSH-туннель `127.0.0.1:17891` (требуется `Match User agy` с `PermitListen 127.0.0.1:17891` на VPS).
  - `tools/run_validators.ps1` и `tools/validate_kv_and_static.ps1` обновлены для Linux `pwsh` (`[System.IO.Path]::GetTempPath()`, защита `$env:USERPROFILE`).
- **Следующие шаги на VPS:**
  1. Проверить подключение к `http://127.0.0.1:17891/health` после открытия обратного туннеля Codex и прогнать `pilot5` (`pilot_drow_g2`) + `/capture/burst` contact sheet.
  2. Закрыть Пилот 1 после визуального подтверждения сплошной 23-сегментной П-стены (если в центре всё ещё виден край `shardBase`, согласовать правку `check_pkg5_drow_lich.lua`).
  3. Проверить 5 архетипов (`drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`), затем раздельно Package 8c и Package 9.
