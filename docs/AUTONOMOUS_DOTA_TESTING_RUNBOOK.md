# Winter Coop — Автономное тестирование в реальной Dota 2 (Runbook развёртывания и пилота)

**Дата:** 28.12.2026  
**Ветка:** `feat/autonomous-dota-testing` (сохраняет `dev/r7-pkg8-l3fixes` и `dev/r7-pkg9-dec28` без изменений для раздельной проверки 8c и 9).

---

## 1. Архитектура решения (Нулевые внешние зависимости на ПК владельца)

Выбранная наиболее надёжная комбинация: **собственный нативный Windows-мост `WcDotaBridge.exe`** (`tools/dota_bridge/src/*.cs`), собираемый за ~1 секунду встроенным компилятором Windows `.NET Framework 4.8` (`C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe` + системные `Windows.Graphics.winmd` / `Windows.Foundation.winmd`). **Не требует установки Python, Node.js, pip, npm или Visual Studio на компьютере владельца.**

### Компоненты системы
1. **Локальный мост на ПК владельца (`tools/dota_bridge/`):**
   - **3-уровневый захват строго окна `dota2.exe` (`Capture.cs`):**
     1. `wgc` — нативный WinRT **Windows.Graphics.Capture** (`IGraphicsCaptureItemInterop::CreateForWindow` + D3D11 staging texture);
     2. `printwindow` — Win32 `PrintWindow(hwnd, hdc, PW_RENDERFULLCONTENT)`;
     3. `dota_jpeg` — нативный консольный `jpeg` Dota 2 из `game/dota/screenshots/`.
     *Запрещено захватывать рабочий стол (`GetDC(0)`) или любые окна кроме `dota2.exe`.*
   - **Строгий ввод (`Input.cs`):** `SendInput` (move/click/key/hold) с проверкой `GetForegroundWindow() == dotaHwnd`, клампом координат строго внутрь клиентской области `dota2.exe` и жёсткой блокировкой (`403`) системных сочетаний (`Win`, `Alt+Tab`, `Alt+F4`, `Ctrl+Alt+Del`, `Ctrl+Shift+Esc`, `PrintScreen`).
   - **3-уровневый аппаратный Kill-Switch (`KillSwitch.cs`):**
     - Глобальные горячие клавиши (`WH_KEYBOARD_LL`): **`Ctrl + Alt + Pause`** и **`Ctrl + Alt + F12`** — мгновенно обрывают удалённое управление (`503`) даже при активном окне Dota 2.
     - Перехват живой мыши владельца (`WH_MOUSE_LL`): игнорирует синтетический ввод моста (`LLMHF_INJECTED`); движение физической мыши владельца `> 80px` немедленно ставит ввод на паузу (`423 Locked`).
     - Таймаут сессии (`--ttl-minutes 30` по умолчанию), `Ctrl+C` / `Q` в окне моста и `POST /kill`.
   - **Сеть и аутентификация (`Security.cs`, `HttpServer.cs`):**
     - Zero-admin `TcpListener` (**не требует прав администратора и `netsh urlacl`**).
     - Жёсткий биндинг **только** на `127.0.0.1` или локальный Tailscale IPv4 (`100.64.0.0/10`); отказ от `0.0.0.0`, LAN и публичных IP.
     - Проверка каждого входящего TCP-подключения на принадлежность к `127.0.0.1` или `100.64.0.0/10` (работает одинаково и с ноутбука Донялы, и с будущего сервера в том же Tailscale без перенастройки ПК владельца!).
     - Одноразовый сеансовый 256-битный Bearer-токен (`%LOCALAPPDATA%\WinterCoopBridge\session.token` с NTFS ACL только для текущего пользователя; сравнение за постоянное время).
   - **FIFO-очередь сессий (`LeaseQueue.cs`):** эксклюзивная аренда (`/lease/acquire`, `/lease/heartbeat`, `/lease/release`, `/lease/status`) с секретным `ticket_id` — несколько агентов не могут одновременно мешать друг другу в одной Dota 2.
   - **Программное управление и логи (`DotaControl.cs`):** безопасный запуск `-insecure -console -condebug -windowed -noborder -netconport 29000 +dota_launch_custom_game`, клиент Netcon TCP, инкрементальное чтение `game/dota/console.log` с разбором `Script Runtime Error` / `ERROR_FILEOPEN` / `[WC][PROBE]`, сохранение артефактов прогона (`manifest.json`, `frames/*.jpg`, `console.log`, `probes.jsonl`) для независимого ревью.
2. **Игровой VScript-мост (`winter/autotest_bridge.lua`):**
   - Подключён в `addon_game_mode.lua` строго через `pcall` (не может сломать загрузку игры), серверный-only.
   - Регистрирует консольные команды: `wc_tt <actionId> [k=v]`, `wc_cmd <devCmd>`, `wc_probe [scope]`, `wc_autotest <case|stop>` и ConVar `+wc_autotest_case <case>` + `+wc_autotest_quit 1` (гарантированный запасной канал даже если Valve отключил `-netconport`).
   - Встроенные 6 сценариев: `drow_g2` (Пилот 1), `drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`.

---

## 2. Пошаговое развёртывание на ПК владельца (Codex + минимальные действия владельца)

### Шаг A — Команда для Codex на ПК владельца (сборка моста + проверка окружения, без запуска Dota 2)
```powershell
git fetch origin feat/autonomous-dota-testing; git checkout feat/autonomous-dota-testing; git pull --ff-only origin feat/autonomous-dota-testing; powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/setup_bridge.ps1 -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
```
Ожидаемый результат:
- Собран `%LOCALAPPDATA%\WinterCoopBridge\WcDotaBridge.exe` (0 ошибок).
- Определён локальный Tailscale IPv4 ПК владельца (`100.x.y.z`).
- Проверена папка `dota2.exe` и статус правила Windows Firewall для TCP `17890` (только в пределах `100.64.0.0/10`, без публичного интернета).

### Шаг B — Что требуется непосредственно от владельца (3 конкретных действия)
1. **Один раз (если Windows Defender Firewall блокирует входящий порт `17890` внутри Tailscale):** разрешить правило **строго для подсети Tailscale `100.64.0.0/10`** (запустить в PowerShell от администратора один раз):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/setup_bridge.ps1 -ConfigureFirewall -Port 17890 -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
   ```
   *(Альтернатива без админ-прав и без открытия порта вообще: запускать мост с `-BindMode Localhost` и подключаться через Tailscale SSH port-forward.)*
2. **Перед тестовой сессией — запустить мост в своей интерактивной сессии Windows:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/start_bridge.ps1 -BindMode Tailscale -Port 17890 -TtlMinutes 45 -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
   ```
   Мост выведет:
   - `Bridge URL: http://100.x.y.z:17890`
   - Одноразовый `Session Token` (64 hex-символа, живёт только до закрытия окна или истечения TTL).
   - Напоминание Kill-Switch: **`Ctrl+Alt+Pause`** / **`Ctrl+Alt+F12`** / движение мыши `>80px` / **`Ctrl+C`**.
3. **Передать удалённому агенту (в чате сессии, НЕ в Git!)** `Bridge URL` и одноразовый `Session Token` на текущую сессию — а также подтвердить, какую ветку установить в `dota_addons/winter_coop` для первого пилота (`feat/autonomous-dota-testing`, т.к. она содержит `winter/autotest_bridge.lua` поверх Package 9; Package 8c `dev/r7-pkg8-l3fixes` при желании можно проверить отдельно с бэкапом).

---

## 3. Первый пилот (`drow_g2`) и проверка 5 архетипов механик

После получения `Bridge URL` и временного токена удалённый агент полностью самостоятельно выполняет через `tools/dota_bridge/remote_client.ps1`:

```powershell
# 1. Проверка связи и захват эксклюзивной аренды сессии (FIFO)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dota_bridge/remote_client.ps1 `
  -BaseUrl "http://<TAILSCALE_IP>:17890" -Token "<SESSION_TOKEN>" -AgentId "remote-pilot-1" `
  -Action pilot_drow_g2 -OutDir "handoff/live_runs/pilot_drow_g2"
```

Что делает `pilot_drow_g2` полностью автономно (без ручного участия владельца):
1. Берёт эксклюзивную аренду (`POST /lease/acquire`), стартует прогон (`POST /run/start`).
2. Запускает `dota2.exe -insecure -console -condebug -windowed -noborder -w 1280 -h 720 -netconport 29000 +dota_launch_custom_game winter_coop winter_coliseum +wc_autotest_case drow_g2`.
3. Опрашивает `/health` (проверяя, работает ли Netcon в патче 7058; при отключённом Netcon сценарий всё равно автоматически запускается через `+wc_autotest_case drow_g2`!).
4. Отслеживает `[WC][AUTOTEST] STEP ...` и `[WC][PROBE] ...` в `console.log`, снимает кадры `01_precast`, `02_wall_active`, `03_blocked_path`, `04_cleanup` через `/capture` (`WGC → PrintWindow → dota_jpeg`).
5. Скачивает `manifest.json`, `console.log`, `probes.jsonl` и все `frames/*.jpg` на машину агента, останавливает `dota2.exe` и освобождает аренду (`/lease/release`).
6. Агент открывает кадры мультимодальной моделью (`read_file`), проверяет визуал стены Ice Shards, модели, частицы, блокировку пути и очистку + ошибки в `console.log`. При дефекте — исправляет код, прогоняет `L1/L2`, обновляет сборку и **повторно прогоняет `pilot_drow_g2` до подтверждённого исправления**.

### Матрица проверки 5 принципиально разных архетипов после пилота
1. `drow_full` — модели и все 4 подарка Drow Ranger (`G1–G4`).
2. `et_spirits` — перемещение 8 духов Elder Titan, разрушение плит, связность и `echoStompWindup=2.4s`.
3. `ogre_duo` — взаимодействие двух боссов Ogre Duo (Frost Push → Brute, ледяной снаряд, ярость, Cold Embrace).
4. `mass_encounter` — массовое появление противников в обычной стычке (`wolf` / `ghost` / `trolls`) и новая плотность Актов I–III.
5. `complex_input` — способности со сложным управлением/повторным применением (`Bounty Hunter` удержание `W` + ведение курсора через `/input/hold`, `Drow G3` курсорный `Multishot`, циклический `R` Brewmaster).

---

## 4. Раздельная проверка Package 8c и Package 9

После подтверждения работы моста на пилоте и 5 архетипах:
- **Package 8c (`dev/r7-pkg8-l3fixes` @ `29bd654`):** проверяется в отдельной серии `handoff/live_runs/pkg8c_*` (с чистой переустановкой из `dev/r7-pkg8-l3fixes` и откатом бэкапа; без смешивания артефактов с Package 9).
- **Package 9 (`dev/r7-pkg9-dec28` + `winter/autotest_bridge.lua`):** проверяется в отдельной серии `handoff/live_runs/pkg9_*` по всем 18 героям (начиная с Drow Ranger), 7 боссам, зеркальным копиям, 9 обычным стычкам и новой численности волн.
- Ни одна механика не переносится дальше без сохранённых кадров, `probes.jsonl`, логов и повторного прогона после исправления дефектов.
