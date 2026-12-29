# Резюме контекста — Инженер тестовой инфраструктуры (`wc-test-infra`)

**Дата актуализации:** 2026-12-29 07:15 MSK  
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
- **Диагностика провала `pilot2` (прогон `20261229_040047_2c41`, `drow_g2` baseline, ветка `fix/piano-drow-baseline-977079b`):**
  - **Фактические доказательства (`pilot2/console.log`, `pilot2/probes.jsonl`, `pilot2/frames/01_baseline_move_3418ms.jpg`):**
    - Герой `npc_dota_hero_drow_ranger` стабильно стоял в `[0, 0, -129]` (`HERO_STABILITY ok=true drift=0.0`), `phase=test_idle`, `lua_err=0`, `fileopen_err=0`, WGC-кадр `frames/01_baseline_move_3418ms.jpg` чистый (`non_black_ratio=0.9908`).
    - Мобильный волк `npc_winter_wolf` (`speed=310.0`, `hasMoveCap=true`) стартовал в `(620.0, 0)`, но через `0.8s` оказался в `endX=523.9` с `disp=237.7` (`baselineMoveOk=false`, `CASE_DONE ok=false baseline_unit_did_not_move`).
    - Точная векторная проверка: в тестовом режиме `winter/partners.lua` держит 4 союзных героев-партнёров (`offset=430` из `second_cfg.lua`): `lina` в `(+430, -430)` и `shadow_shaman` в `(+430, +430)` находятся на расстоянии `470.1u` от `(620, 0)` (и видны на `01_baseline_move_3418ms.jpg`, где Lina развёрнута в сторону волка — её дальность атаки `670u >= 470.1u`, причём `partners.tick` атакует любого `v.winterFoe` даже в `test_idle`). Смещение на `disp=237.7` строго по прямой от `(620, 0)` к `(430, ±430)` даёт `620 - 237.7 * (190 / 470.1) = 523.93` — совпадение с `endX=523.9` до `0.03u`. Волк с первого тика пошёл на агр к партнёру, а не к `corridorGoal=(960, 0)`.
    - **Первопричины в тест-харнесе (`winter/autotest_bridge.lua`):**
      1. `spawnMobileTestUnit` выставлял только `wcAiPaused=true` (пауза Lua-ИИ), но не отключал нативный C++ auto-acquire (`SetIdleAcquire(false)`, `SetAcquisitionRange(0)`), а `partners.lua` оставался активен и провоцировал агр/атаки по тестовому волку.
      2. `moveUnitTo` вызывал `ExecuteOrderFromTable` первым и при `ok=true` (без исключения) **никогда не вызывал** прямой `unit:MoveToPosition(pos)`, причём команда шла на том же серверном тике, что `CreateUnitByName` + `Stop` + `FindClearSpaceForUnit`.
      3. В фазах 3 и 5 дополнительно закрыты два смежных риска харнеса: ожидание завершения нативного нокбэка Gust (`IsCurrentlyHorizontalMotionControlled` / `modifier_drow_ranger_wave_of_silence_knockback`) перед замером блокировки стеной и пауза `0.15s` после `isClean` на обновление GridNav перед фазой 5.
  - **Внесённый минимальный harness-only фикс (0 игровых правок, физические ассерты не ослаблены):**
    - `winter/autotest_bridge.lua`: `disableUnitAutoAcquire` (`SetIdleAcquire(false)`, `SetAcquisitionRange(0)`), приоритет прямого `unit:MoveToPosition(pos)` в `moveUnitTo`, временная пауза `winter.partners` в `runDrowG2` с гарантированным восстановлением в `addCleanup`, `0.06s` settle после спавна перед Phase 1, ожидание окончания Gust knockback в Phase 3, `0.15s` GridNav settle перед Phase 5, расширенная диагностика `startY/endY/atkTarget` в логах `BASELINE_MOVE`/`POST_CLEANUP_MOVE`.
    - `winter/check_autotest_bridge.lua`: регрессионные проверки `SetIdleAcquire(false)`/`SetAcquisitionRange(0)`, прямого вызова `MoveToPosition` (`_directMoveCalls >= 3`), восстановления `partners.enabled`, а также негативный кейс `6c-iii` на увод с коридора (`endX=523.9`, `disp=237.7` → `ok=false`).
  - **План верификации и перезапуска (выполняется Codex и координатором):**
    1. Codex проверяет diff в `fix/piano-drow-baseline-977079b` (только `winter/autotest_bridge.lua`, `winter/check_autotest_bridge.lua`, `docs/handoffs/test_infra.md`), прогоняет `tools/run_validators.ps1` (`L1_STATIC` + `L2_MOCK_LUA`, включая `check_autotest_bridge.lua`) и выкатывает только валидированную дельту тест-харнеса.
    2. Координатор перезапускает `pilot_drow_g2` (`vconsole_pilot`, без изменения игрового кода) и проверяет: `BASELINE_MOVE endX > 780, disp >= 100, baselineMoveOk=true`, формирование стены `02_wall_active` (`wallBlocks > 0`, `wallModels > 0`), блокировку `03_blocked_path` (`wallBlockedOk=true`), чистую очистку `04_cleanup` (`cleanEnd=true`), повторный проход `05_post_cleanup_move` (`postCleanupMoveOk=true`, `endX > 780`), `CASE_DONE ok=true`, 0 Lua/FileOpen ошибок и все 6 WGC-кадров.
- **Следующие шаги после открытия следующей сессии Codex:**
  1. Прогнать реальный повторный `pilot_drow_g2` + `/capture/burst` contact sheet через loopback SSH-туннель, проверить визуально стену `Ice Shards` (WGC) и 3-фазное прохождение мобильного волка.
  2. При обнаружении реальных игровых дефектов Drow G2 — исправить игровой код, прогнать `L1/L2`, переустановить и перепроверить непосредственно в Dota 2.
  3. Проверить 5 архетипов (`drow_full`, `et_spirits`, `ogre_duo`, `mass_encounter`, `complex_input`), затем раздельно Package 8c и Package 9.
  4. Подготовить кроссплатформенный клиент для переезда на CPU-сервер (`pwsh` 7 / curl).
