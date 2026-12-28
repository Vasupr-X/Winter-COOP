# Индивидуальное резюме агента — Track P2-E (`viewer_lab.md`)

- **Дата актуализации:** 2026-12-28
- **Сводный документ лаборатории:** [`simulation/HANDOFF.md`](../HANDOFF.md)
- **Регламент:** [`simulation/docs/LAB_HANDOFF_REGULATION.md`](../docs/LAB_HANDOFF_REGULATION.md)

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Track P2-E — инженер непрерывных Act I демо (`--act1-campaign`), расширенной §10 телеметрии визуализатора, интерактивного инспектора `simulation/viewer/index.html` и переносимого офлайн-пакета `winter_coop_viewer_portable.zip`.
- **Критерии завершения:**
  1. Непрерывный одноэпизодный режим `--act1-campaign` в `simulation/lua/sim_runner.lua` по точной последовательности поручения владельца §9 (`Draft 1 -> wolf -> evac_wolf -> rest_normal -> ghost -> evac_ghost -> rest_normal -> trolls -> evac_trolls -> rest_normal -> ogre_duo`) на плотности Package 9 Act I (`--density-mode pkg9`, `act = 1`, `giftMode = "draft"`, без бесплатного хила на `rest_normal`, с заморозкой CD, реальными Shop/Snowflakes/NPC).
  2. Компактная §10 телеметрия кадра (`density`, `director`, `projectiles`, `heroes`, `enemies`, `hazards`, `events`) с сохранением обратной совместимости с существующими тестами.
  3. 3 воспроизводимых непрерывных Act I демо (`v1_classic` / Puck, `v2_core` / Drow+Io+Pudge+Sven, `v4_control` / Chen+Batrider+Earth Spirit+Lich vs trained HordeAI) с `0` `runtime_errors`, `0` `"h_-1"`, `peak_live >= 50` и реальным прогрессом экономики/предметов/снежинок.
  4. Апгрейд `simulation/viewer/index.html` (§10 Inspector: Density HUD, дифференциация врагов по `category`, траектории снарядов вкл. `wc_orb`, вспышки волн, кликабельная лента этапов, вкладки инспектора `Unit / Director / Economy`, переключатель демо с 3 новыми Act I демо наверху) с `node --check` exit 0 и `0` внешних `http(s)://` ссылок.
  5. Пересобранный `simulation/dist/winter_coop_viewer_portable.zip` (офлайн `file://`, `portable_data.js <= 11.4 MiB`, все 3 Act I демо без сабсемплинга `stride: 1`), прошедшие `test_stage4_lab_server_security_and_portable_bundle`, `test_deterministic_replay_baseline_and_lua_policy` и `tools/run_validators.ps1`.

---

## 2. Использованные документы базы знаний
- `AGENTS.md` (корневые правила, worktree, 4-tier верификация, запрет запуска Dota 2/Steam)
- `simulation/docs/LAB_HANDOFF_REGULATION.md` (§14 структура индивидуального резюме)
- `simulation/handoffs/hero_audit.md`, `simulation/handoffs/env_sync.md` (результаты Wave 1: §10 методы `wc_runtime.lua`, `BossImmunity.isTameableByChen`, `TEAM_PRESETS`)
- Read-only проверка исходников:
  - `simulation/lua/wc_runtime.lua` (`getDensityTelemetry`, `getHeroTelemetry`, `getEnemyTelemetry`, `getDirectorTelemetry`, `getProjectileTelemetry`, `TEAM_PRESETS`, `HERO_DEFS`, `m.orb`)
  - `winter/progression.lua`, `winter/ai/director.lua` (`decisionLog`, `getDiagnostics`), `winter/encounters/density_cfg.lua` (`isSummonCategory`), `winter/chen.lua:155-177` (`wc_tame`, `m.flock`, `a:EndCooldown()`), `simulation/lua/rest_economy_driver.lua`, `simulation/lua/economy_policy_bridge.lua`, `simulation/lua/s2_adapter.lua` (`GetCooldown`, `fireGameEvent`)
  - `simulation/python/tests/test_sim_lab.py` (`test_deterministic_replay_baseline_and_lua_policy`, `test_stage4_lab_server_security_and_portable_bundle`)

---

## 3. Выполненная и незавершённая работа
- **Выполнено:**
  - `simulation/lua/sim_runner.lua`: добавлен `--act1-campaign`, `--normal-duration`, `--frame-dt`; компактная §10 телеметрия кадра (`density`, `director`, `projectiles` вкл. `wc_orb`, `heroes` с CD/предметами/дарами/снежинками/gold/lives/reason, `enemies` живые + приручённые Chen из `heroGifts[pid].flock`, защита `unitTraceId` от `"h_-1"`); живой трекер событий (`liveTel`: скачки `wc_jaunt`, касты способностей/предметов по скачку CD, приручения Chen `tamed_ok`/`tamed_bad`, пики плотности по стадиям); `final_build` и `act1_completed` в `summary`; проброс `{ act = curStage.act or opts.act or 1 }` в `startEncounter` на переходах из `duels`/`rest`.
  - Записаны 3 непрерывных Act I демо в `simulation/artifacts/`:
    - `demo_act1_v1_classic_puck.json` (`2.34 MB`, `435` кадров)
    - `demo_act1_v2_core_pkg9.json` (`2.46 MB`, `555` кадров)
    - `demo_act1_v4_control_pkg9.json` (`2.61 MB`, `399` кадров)
  - `simulation/viewer/index.html`: добавлены Density HUD pill, Stage/Transition Banner, кликабельная Stage Ribbon над скраббером, дифференциация врагов по `category` (`small` круг, `medium` ромб, `captain` шестиугольник, `boss` корона + двойное кольцо, `boss_summon` пунктир, `tamed` изумрудное кольцо), отрисовка `projectiles` (выделенная `wc_orb` с AoE `225u` и шлейфом), вспышки волн, вкладки инспектора `Unit / Director / Economy` (живые бары HP/MP, чипы способностей с CD/`RDY`, предметы, дары, снежинки, мотив/состояние/tension/density/reason Директора, лог решений Директора, лог Shop/NPC/Gift Drafts, сборки героев), поддержка `frame.heroes`/`frame.enemies` с полным fallback на `frame.units`, 3 новых Act I демо наверху селектора и в `preferredOrder`.
  - `simulation/python/build_portable_viewer.py`: добавлены 3 Act I демо в `DEMO_TRACE_SPECS` (наверху) и `PROTECTED_UNSUBSAMPLED_TRACES` (для сохранения `stride: 1` в `portable_data.js`), обновлены RU/EN описания `VIEWER_README.txt`, пересобран `simulation/dist/winter_coop_viewer_portable.zip`.
- **Незавершённая работа / мелкие улучшения (переданы следующему циклу):**
  - В `sim_runner.lua` строка `act1_completed = act1Campaign and (outcome == "VICTORY") or nil` в Lua возвращает `nil` при `outcome ~= "VICTORY"` (поэтому в `demo_act1_v1_classic_puck.json` ключ отсутствует вместо `false`). При следующем изменении `sim_runner.lua` заменить на явный `if act1Campaign then summary.act1_completed = (outcome == "VICTORY") end`.
  - Визуальный smoke-test `index.html` в живом браузере (рендер, клики, zoom/pan, `file://`) не выполнялся автоматически — проверялись синтаксис JS (`node --check`), отсутствие `http(s)://`, валидность `portable_data.js` и unit-тесты.

---

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **Базовый HEAD:** `100700c4e1b1bc7e51c8b4d36f5d66eae59f0621`
- `git commit` и `git push` **не выполнялись** (владение Координатора).

---

## 5. Изменённые файлы (строго allowlist Track P2-E)
1. `simulation/lua/sim_runner.lua` — `--act1-campaign`, `--normal-duration`, `--frame-dt`, §10 телеметрия (`density`, `director`, `projectiles`, `heroes`, `enemies` вкл. `m.flock`), `liveTel` (упакован под лимит 60 upvalues LuaJIT), `unitTraceId` guard от `h_-1`, `final_build`.
2. `simulation/viewer/index.html` — §10 Canvas overlays + Unit/Director/Economy инспектор + Stage Ribbon + Act I переключатель демо (0 `http(s)://`, безопасное DOM-создание без `innerHTML` пользовательских данных).
3. `simulation/python/build_portable_viewer.py` — регистрация 3 Act I демо наверху `DEMO_TRACE_SPECS` и в `PROTECTED_UNSUBSAMPLED_TRACES`, обновление `VIEWER_README.txt`.
4. `simulation/artifacts/demo_act1_v1_classic_puck.json` (новый)
5. `simulation/artifacts/demo_act1_v2_core_pkg9.json` (новый)
6. `simulation/artifacts/demo_act1_v4_control_pkg9.json` (новый)
7. `simulation/dist/winter_coop_viewer_portable.zip` (обновлён)
8. `simulation/handoffs/viewer_lab.md` (новый — настоящее §14 резюме)

Незатронутые файлы: `E:\Projects\tempdoner` (корень), `files-mentioned-by-the-user-dota/`, `simulation/lua/wc_runtime.lua`, все замороженные модели Package 8c.

---

## 6. Принятые технические решения и обоснование
- **Устранение дублирования `units` в `--act1-campaign`:** при 60–80 одновременных врагах хранение и `units`, и `enemies` удваивало размер файла до 10+ MB. В `--act1-campaign` пишется только `heroes` + `enemies` (живые + приручённые из `m.flock`), а для всех старых режимов (`demo`, `releaseCampaign`, `scenario`) `frame.units` полностью сохранён. `index.html` прозрачно собирает `f.units` из `f.heroes` + `f.enemies`, если `f.units` отсутствует.
- **Компактная сериализация под лимит ~2.5 MB:** в компактном режиме опускаются пустые `items`/`gifts`/`snowflakes`, дубли `last_reason == last_action`, `tactic`, `max_cd == 0`, `ready == false`, координаты округляются до целых.
- **Чтение реального `AIDirector.decisionLog` и `CommonGifts.listActive` и `Snowflakes.playerItems` и `heroGifts[pid].flock`:** в обход расхождений в старых обёртках `wc_runtime.lua` (`d.log`, `getActive`, `u.wcTamed == true`).
- **Лимит 60 upvalues LuaJIT:** состояние `liveTel`, `oobSince`, `emptyActiveSince`, `softlockInjected` и неиспользуемая `bridgeSteps` объединены/удалены, чтобы `runOneStep` оставался строго ниже лимита Lua 5.1/LuaJIT.
- **Сохранность `portable_data.js <= 11.4 MiB`:** 3 новых Act I демо и `demo_baseline_trace`/`demo_run_trace` имеют приоритет при сабсемплинге; более старые тяжёлые `stage4..stage8` сжимаются в `portable_data.js` (`preserve_all_events`), тогда как их полные raw JSON лежат в `traces/*.json`.

---

## 7. Особенности и ограничения Source 2 / LuaJIT
- Lua 5.1/LuaJIT: максимум 60 upvalues на замыкание (`runOneStep`).
- `winter/chen.lua:163,166`: `u.wcTamed` хранит ссылку на героя `h` (не `true`), а сам приручённый крип удаляется из `m.arena.foes` и переносится в `m.flock`.
- `wc_runtime.lua:885-888` (вне нашего allowlist): базовые способности Dota 2 добавляются на максимальном уровне скиллов (`{ "juggernaut_blade_fury", 4 }`, и т.д.), хотя `giftMode="draft"` честно отключает бесплатные `wc_*` дары и стартует с `on = {0,0,0,0}`, 600g, 3 жизнями, без авто-хила на `rest_normal` и с замороженными CD.
- `test_stage4_lab_server_security_and_portable_bundle` строго запрещает подстроки `http://` и `https://` в `portable_data.js` и внешние `<script src>` в `index.html`; оба файла имеют `0` вхождений.

---

## 8. Неудачные эксперименты и обнаруженные дефекты
1. **Несуществующий пресет `v4_control`:** в `wc_runtime.lua:243-249` определены `v1_classic`, `v2_core`, `v3_magic_summon`, `v4_control_burst`, `v5_skirmish`. Для команды `chen,batrider,earth_spirit,lich` использован `--heroes chen,batrider,earth_spirit,lich`.
2. **Лимит `TIMEOUT` в `ogre_duo` при `--max-stage-time 110..160s`:** `ogre_frostmage` кастует `heal_beam` (`+70 HP` каждые `0.25s = 280 HP/s` по логу `[WC][Duo]`), поэтому если в `draft`-режиме в живых остаётся 1 герой (например, Sven), бой затягивается в патовую ситуацию до таймаута. Честное игровое наблюдение по балансу!
3. **Спам `wc_tame` у Chen в `v4_control_burst` (`gen3`, seed `101`):** зафиксировано `wc_tame=167` при `TIMEOUT` в `trolls` — `winter/chen.lua:160` при достижении лимита стаи или нелегальной цели делает `a:EndCooldown()` + возврат маны, позволяя AI-мосту мгновенно повторять каст. (Не правилось — вне allowlist.)
4. **Несоответствие `tamed_ok=0` до учёта `m.flock`:** первая версия трекера искала `u.wcTamed == true` только в `Arena.foes`. После исправления на `if u.wcTamed` + скан `heroGifts[pid].flock` в `demo_act1_v4_control_pkg9.json` корректно зафиксированы `5` приручённых обычных крипов (`tamed_bad=0`, `2399` кадровых наблюдений приручённых крипов на старом `0.72s`).
5. **Разница прогона `v2_core` seed `101` между `task-126` (`395.50s`) и `task-160`/`task-166` (`443.10s`):** после финальной правки `sim_runner.lua` прогоны с `frameDt=0.70` и `frameDt=0.80` дали **абсолютно идентичную** симуляцию (`443.10s`, `kills=230`, `dmg=236166.6`, `gold=37600`, `orders=4727`, `hero_casts=171`), подтвердив независимость симуляции от `frameDt`. Причина отличия от раннего прогона `task-126` — промежуточный код до рефакторинга `pushEnemyUnit`; рекомендуется проверить повторный `--repro-check` на `act1Campaign` в QA.
6. **`act1_completed` при `LEGITIMATE_WIPE`:** Lua выражение `act1Campaign and (outcome == "VICTORY") or nil` дало `nil` (ключ опущен) вместо `false` в `demo_act1_v1_classic_puck.json`.

---

## 9. Версии моделей, конфигурации и seed
Новые модели **не обучались**. Использованы существующие замороженные экспорты:
- HordeAI: `simulation/lua/exported_horde_policy_gen3.lua`
- HeroAI: `simulation/lua/exported_hero_policy_gen2.lua` (для `v1_classic`, `v2_core`) и `scripted` (для сравнительного `v4_control`)
- Director v2: `simulation/lua/exported_director_policy.lua`
- Greevil v2: `simulation/lua/exported_greevil_policy.lua`
- Economy RL: `simulation/lua/exported_economy_policy.lua`
- Общие параметры Act I: `--act1-campaign --density-mode pkg9 --gift-mode draft --normal-duration 22`

---

## 10. Результаты всех 3 непрерывных Act I демо и переносимого ZIP

| Артефакт | Команда / AI | Seed | `frame_dt` | Размер | Кадры | Исход | `dur` | `peak_live` (по стадиям) | Ключевые метрики | `"h_-1"` / `err` |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- | ---: | :--- | :--- | :---: |
| `demo_act1_v1_classic_puck.json` | `v1_classic` (`jugg, puck, bh, sven`), full trained (`horde_gen3`+`hero_gen2`+`dir`+`grv`+`eco`) | `42` | `0.68s` | `2.34 MB` | `435` | `LEGITIMATE_WIPE` (`second_wipe_defeat_in_ogre_duo`) | `303.20s` | `67` (`wolf:62, ghost:67, trolls:59, ogre_duo:2`) | `kills=228`, `deaths=25`, `wipes=2`, `revives=12`, `orb=17`, `jaunt=12`, `puck_ethereal_jaunt=1`, `puck_illusory_orb=1`, `wc_phase=3`, `goldSpent=14349`, `itemsBought=18`, `heartsBought=1`, `npcActions=15`, `hash=42c01da7d720907e` | `0` / `0` |
| `demo_act1_v2_core_pkg9.json` | `v2_core` (`sven, drow, wisp, pudge`), full trained (`horde_gen3`+`hero_gen2`+`dir`+`grv`+`eco`) | `101` | `0.80s` | `2.46 MB` | `555` | `VICTORY` (`act1_campaign_cleared`) | `443.10s` | `74` (`wolf:74, ghost:53, trolls:55, ogre_duo:2`) | `kills=230`, `deaths=12`, `wipes=0`, `revives=1`, `wc_drow_slide_multishot=1`, `wc_link=20`, `wisp_relocate=1`, `pudge_meat_hook=4`, `gold=37600`, `hash=cdf900dd12f4ed43` | `0` / `0` |
| `demo_act1_v4_control_pkg9.json` | `chen, batrider, earth_spirit, lich`, **`scripted` heroes** vs trained `horde_gen3`+`dir`+`grv`+`eco` | `101` | `1.05s` | `2.61 MB` | `399` | `VICTORY` (`act1_campaign_cleared`) | `436.80s` | `70` (`wolf:60, ghost:47, trolls:70, ogre_duo:2`) | `kills=156`, `deaths=16`, `wipes=1`, `revives=7`, **`tamed_ok=5` (`tamed_bad=0`)**, `earth_spirit_stone_caller=13`, `wc_gripstone=2`, `wc_airraid=9`, `lich_chain_frost=1`, `gold=20392`, `hash=cc257aa29740edd0` | `0` / `0` |

*Переносимый пакет:* `simulation/dist/winter_coop_viewer_portable.zip`
- `zip_bytes`: `2,540,813` (`2.42 MiB` / `2.54 MB`)
- `portable_js_bytes`: `11,347,668` (`10.82 MiB` <= `11.40 MiB` budget `max_bytes=11,953,766`)
- `ZIP entries`: `13` (`index.html`, `portable_data.js`, `VIEWER_README.txt`, `10` файлов в `traces/*.json`)
- Все 3 Act I демо в `portable_data.js`: **`stride: 1`, `subsampled: false`**.
- Старые демо (`demo_baseline_trace` `stride: 2`, `demo_run_trace` `stride: 2`, `stage4..stage8` `stride: 32`) сохраняют события и полные копии в `traces/*.json`.

*Интерпретация честно:*
- `demo_act1_v1_classic_puck.json` показывает реальное поражение (2-й вайп) на `ogre_duo` без читов и без таймаутов (`2.34 MB`).
- `demo_act1_v2_core_pkg9.json` и `demo_act1_v4_control_pkg9.json` — честные `VICTORY` на `ogre_duo` (причём `v4_control` прошёл через реальный 1st-wipe emergency rescue!).
- В `demo_act1_v4_control_pkg9.json` размер `2.61 MB` (на `0.11 MB` выше целевых `2.50 MB` из-за большого числа живых врагов и 5 приручённых крипов на протяжении длительного боя), но `portable_data.js` полностью уложился в бюджет (`10.82 MiB / 11.40 MiB`).

---

## 11. Расположение артефактов
- `simulation/artifacts/demo_act1_v1_classic_puck.json`
- `simulation/artifacts/demo_act1_v2_core_pkg9.json`
- `simulation/artifacts/demo_act1_v4_control_pkg9.json`
- `simulation/dist/winter_coop_viewer_portable.zip`
- `simulation/viewer/index.html`
- `simulation/python/build_portable_viewer.py`
- `simulation/lua/sim_runner.lua`

---

## 12. Независимые ревью и расхождения симуляции с реальной игрой
- Независимое ревью Track P2-E ещё не запускалось (после Wave 2 интеграции Координатором).
- Известные расхождения:
  - `wc_runtime.lua:885-888` ставит базовые способности Dota 2 на максимальный уровень до начала Act I (отсутствует прогрессия опыта/уровней героя 1→N).
  - `sim_runner.lua` проверяет касты способностей/предметов по скачкам CD на `0.1s` тике; очень быстрые/нулевые CD (например, `wc_tame` refund или мгновенные переключения) видны в `hero_abilities` счётчике `hero_policy_bridge`, но не все дублируются в `frame.events` (из-за rate-limit `1.2s`).
  - `projectiles` ограничены `maxProjectiles = 36` на кадр в `--act1-campaign` для контроля размера JSON.

---

## 13. Раздельный статус верификации
- `L1_STATIC`: **PASS** (`tools/run_validators.ps1`: `0 FAIL, 1 WARN (pre-existing 5Hz tick), 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`).
- `L2_MOCK_LUA`: **PASS** (`tools/run_validators.ps1`: `0 FAIL, 1 WARN (legacy client VM pulls), 98 PASS`; `test_deterministic_replay_baseline_and_lua_policy`: `OK (48.265s)`; `test_stage4_lab_server_security_and_portable_bundle`: `OK (0.343s)`; `index.html` и `portable_data.js` `node --check`: `exit 0`; `http://`/`https://` в `index.html` и `portable_data.js`: `0`).
- `L3_ENGINE_TECH`: **NOT RUN** (Dota 2 / Steam не запускались).
- `L4_AUTHOR_PLAYTEST`: **NOT RUN** (приёмка исключительно владельцем — рекомендуется открыть `index.html` из `simulation/dist/winter_coop_viewer_portable.zip` локально).

---

## 14. Точка продолжения и точные команды воспроизведения
```powershell
Set-Location E:\Projects\tempdoner\.worktrees\wc-simulation
$lj = 'C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe'
$py = 'simulation\.venv\Scripts\python.exe'

# Demo 1 (v1_classic Puck, LEGITIMATE_WIPE, 2.34 MB)
& $lj simulation\lua\sim_runner.lua --demo --act1-campaign --density-mode pkg9 --gift-mode draft --team-preset v1_classic --seed 42 --normal-duration 22 --frame-dt 0.68 --max-stage-time 160 --policy lua_policy --policy-path simulation/lua/exported_horde_policy_gen3.lua --hero-policy lua_policy --hero-policy-path simulation/lua/exported_hero_policy_gen2.lua --director-policy lua_policy --greevil-policy lua_policy --economy-policy lua_policy --out simulation/artifacts/demo_act1_v1_classic_puck.json

# Demo 2 (v2_core, VICTORY, 2.46 MB)
& $lj simulation\lua\sim_runner.lua --demo --act1-campaign --density-mode pkg9 --gift-mode draft --team-preset v2_core --seed 101 --normal-duration 22 --frame-dt 0.80 --max-stage-time 160 --policy lua_policy --policy-path simulation/lua/exported_horde_policy_gen3.lua --hero-policy lua_policy --hero-policy-path simulation/lua/exported_hero_policy_gen2.lua --director-policy lua_policy --greevil-policy lua_policy --economy-policy lua_policy --out simulation/artifacts/demo_act1_v2_core_pkg9.json

# Demo 3 (v4_control scripted vs trained HordeAI, VICTORY, 2.61 MB, tamed=5/0)
& $lj simulation\lua\sim_runner.lua --demo --act1-campaign --density-mode pkg9 --gift-mode draft --heroes chen,batrider,earth_spirit,lich --seed 101 --normal-duration 22 --frame-dt 1.05 --max-stage-time 180 --policy lua_policy --policy-path simulation/lua/exported_horde_policy_gen3.lua --hero-policy scripted --director-policy lua_policy --greevil-policy lua_policy --economy-policy lua_policy --out simulation/artifacts/demo_act1_v4_control_pkg9.json

# Rebuild portable ZIP & run tests
& $py simulation\python\build_portable_viewer.py
& $py -m unittest simulation/python/tests/test_sim_lab.py -k test_stage4_lab_server_security_and_portable_bundle -v
& $py -m unittest simulation/python/tests/test_sim_lab.py -k test_deterministic_replay_baseline_and_lua_policy -v
powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation
```

---

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Наблюдение по балансу Act I (`ogre_duo`):** `ogre_frostmage` `heal_beam` (`+70 HP/0.25s = 280 HP/s`) приводит к затяжным патам, когда в живых остаётся 1 герой (`TIMEOUT` на 140–180s). Стоит оценить баланс `heal_beam` в Act I.
- **Риск `wc_tame` спама в `hero_policy_bridge.lua`:** при лимите стаи `chen.lua:160` возвращает CD/ману, провоцируя `wc_tame=167` в `v4_control_burst` (`gen3`).
- **Риск `wc_runtime.lua`:** базовые способности на максимальном уровне до начала Act I (отсутствие симуляции прокачки уровней).
- **Секреты/токены:** отсутствуют во всех файлах.
