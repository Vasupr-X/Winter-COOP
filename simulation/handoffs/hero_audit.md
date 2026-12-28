# Индивидуальное резюме агента — Track P2-B (`hero_audit.md`)

- **Дата актуализации:** 2026-12-29
- **Сводный документ лаборатории:** [`simulation/HANDOFF.md`](../HANDOFF.md)
- **Регламент:** [`simulation/docs/LAB_HANDOFF_REGULATION.md`](../docs/LAB_HANDOFF_REGULATION.md)
- **Подробный отчёт аудита:** [`simulation/docs/HERO_ACTION_SPACE_AUDIT.md`](../docs/HERO_ACTION_SPACE_AUDIT.md)

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Scoped Implementer, Track P2-B (Priorities 4 & 5: Package 9 Density/Adapter Sync + Deep 18-Hero Full Action-Space Audit).
- **Критерии завершения:**
  1. Исправлено перекрытие битов `DOTA_ABILITY_BEHAVIOR_*` (вкл. `ALT_CASTABLE`) в `s2_adapter.lua` (`wc_reverse_hook:IsPassive() == false`).
  2. `chen_holy_persuasion` и `hero_policy_bridge.lua` защищены fail-closed проверкой `BossImmunity.isTameableByChen`.
  3. Добавлена поддержка 15 активных/расходуемых предметов (вкл. зелья Winter Coop) с реальными кулдаунами/маной/зарядами/модификаторами.
  4. Прямой импорт `winter.encounters.density_cfg` в `wc_runtime.lua`, проброс `act = 1/2/3`, режим `densityMode = "pkg9" | "legacy"` и §10 viewer telemetry helpers.
  5. Расследован и исправлен баг Puck `wc_orb`/`wc_jaunt` (плюс нативные `puck_illusory_orb`/`puck_ethereal_jaunt`) — Case A (`disp > 300u`) и Case B (удержание при hazard в орбе) PASS.
  6. Пройден чёрноящичный аудит `18/18` героев, `9/9` обычных энкаунтеров, `7/7` боссов + `boss_mirror_copies` с `0` runtime errors и сохранена совместимость `OBS_DIM = 44`, `OBS_DIM_V3 = 55`, `ACT_DIM = 10`.

## 2. Использованные документы базы знаний
- `docs/SIMULATION_LAB_SYNC_PKG9.md`
- `simulation/docs/LAB_HANDOFF_REGULATION.md`
- `simulation/handoffs/coordinator.md`
- Read-only анализ исходников: `winter/mages.lua`, `winter/encounters/density_cfg.lua`, `winter/encounters/world_state.lua`, `winter/encounters/manager.lua`, `winter/ai/director.lua`, `winter/boss_immunity.lua`, `winter/chen.lua`, `winter/second_drow.lua`, `winter/second_lycan.lua`, `winter/earth_spirit.lua`, `winter/brewmaster_cyclic.lua`, `winter/potions.lua`, `winter/pack_beast.lua`, `winter/roster.lua`, `winter/support.lua`, `npc_abilities_custom.txt`.

## 3. Выполненная и незавершённая работа
- **Выполнено:**
  - `s2_adapter.lua`: power-of-2 биты `DOTA_ABILITY_BEHAVIOR_*` (`ALT_CASTABLE = 16777216`), `isChenTameable`, 15 `ITEM_PROXIES` + `ITEM_DATA` + модификаторы + Magic Wand charges + Blink 3s lock, нативные прокси Puck Orb/Jaunt + `[SIM_SHIM_FOR_WINTER_BUG]` синхронизация `wc_jaunt`, прокси `wisp_spirits*`, `brewmaster_drunken_brawler`, `earth_spirit_stone_caller`, фикс `lycan_summon_wolves` (`SetOwner` / `_playerId` / `_lycanWolves`), стабы `SetParent`/`GetMoveParent`/`SetLocalOrigin`.
  - `wc_runtime.lua`: `M.DensityCfg`, `densityMode = "pkg9" | "legacy"`, `act` проброс в `runState.act` и `world:setAct`, `peakLiveEnemies`, `earth_spirit_stone_caller` в `HERO_DEFS`, §10 viewer telemetry helpers (`getDensityTelemetry`, `getHeroTelemetry`, `getEnemyTelemetry`, `getDirectorTelemetry`, `getProjectileTelemetry`, `getViewerFrameTelemetry`).
  - `hero_policy_bridge.lua`: `evaluatePuckJaunt` (с hazard guard и `0.9s` гистерезисом), `tryUseTacticalItem`, `microSummons` (Chen/Lycan), Drow G3 live `wcDrowAim.targetPos`, Earth Spirit `stone_caller` (`2.0s` throttle), Brewmaster Pkg 6 cyclic R + brawler stance, Batrider `wc_lasso_release`, Wisp spirits in/out, `findAbilityReady` проверяет `IsPassive()` и `IsActivated()`, `useBridgeScripted` флаг (100% обратная совместимость).
  - `audit_18_heroes_actions.lua` + `hero_action_audit_18.json` + `HERO_ACTION_SPACE_AUDIT.md`.
- **Незавершённая работа (передано следующим трекам):**
  - Патч исходника `winter/mages.lua:204-242,536` (основная команда / Track P2-A).
  - Прогон замороженных моделей Package 8c в обновлённой среде Package 9 и дообучение (Track ML / Priority 6+).
  - Подключение новых viewer telemetry helpers в HTML/JSON визуализатор (§10).

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation` (`experiment/wc-simulation`).
- Git commit/push **не выполнялись** (зона ответственности Координатора).

## 5. Изменённые файлы и назначение (строго внутри `simulation/`)
1. `simulation/lua/s2_adapter.lua` — enum bit fix, Chen tame guard, Puck Orb/Jaunt proxies + shim, 15 active/consumable items, Wisp/Brew/ES proxies, Lycan wolf ownership, `SetParent` stubs.
2. `simulation/lua/wc_runtime.lua` — `density_cfg.lua` integration, `densityMode="pkg9"|"legacy"`, `act` propagation, `earth_spirit_stone_caller` loadout, §10 viewer telemetry API.
3. `simulation/lua/hero_policy_bridge.lua` — Puck tactical Jaunt + hazard guard + hysteresis, Drow G3 live aim, Chen strict tame filter, Chen/Lycan `microSummons`, Brew cyclic R + stance, Wisp spirits in/out, Batrider `wc_lasso_release`, `tryUseTacticalItem`, `OBS_DIM=44`/`OBS_DIM_V3=55`/`ACT_DIM=10` preserved.
4. `simulation/lua/audit_18_heroes_actions.lua` (новый) — детерминированный аудит 18 героев, Puck Case A/B, Chen guard, 15 items, 9 encounters, 8 bosses, Act I–III A/B density.
5. `simulation/artifacts/hero_action_audit_18.json` (новый) — полный JSON-отчёт прогона.
6. `simulation/docs/HERO_ACTION_SPACE_AUDIT.md` (новый) — сводный отчёт аудита.
7. `simulation/handoffs/hero_audit.md` (новый) — настоящее §14 резюме.

## 6. Принятые технические решения и обоснование
- Ни один файл в `winter/` не изменён (строгая изоляция с Track P2-A).
- `winter/boss_immunity.lua` (включая новый §3 блок замедлений на рейд-боссах и allowlist `UNIT_TAME_CATEGORY`) соблюдается полностью без обходов.
- Для бага активации `wc_jaunt` в `winter/mages.lua` применён явно промаркированный `[SIM_SHIM_FOR_WINTER_BUG]` в `s2_adapter.lua`, чтобы честно тестировать механику и передать точный патч основной команде.
- Для сохранения детерминизма и исключения кросс-адаптерных ссылок `audit_18_heroes_actions.lua` переиспользует один `Runtime` через `resetRT(...)`.

## 7. Особенности и ограничения Source 2 / LuaJIT
- `DOTA_ABILITY_BEHAVIOR_*` должны быть непересекающимися степенями двойки `< 2^31` для корректной работы `bit.band` в LuaJIT 32-bit.
- В Lua выражение `x and false or nil` даёт `nil` — проверки булевых методов `IsPassive()` пишутся через явный `if`.
- `s2_adapter.lua` использует `GetModifierTotal_ConstantBlock` (не `GetModifierIncomingDamageConstant`), поэтому барьер `modifier_item_glimmer_cape_fade` реализован через `GetModifierTotal_ConstantBlock`.

## 8. Неудачные эксперименты и обнаруженные дефекты
1. **`winter/mages.lua:204-242,536` (реальный баг игры):** `wc_orb` не активирует `wc_jaunt` (`SetActivated(true)`) и не деактивирует по истечении.
2. **`winter/pack_beast.lua:121` (пробел мока):** отсутствовал `SetParent` в `s2_adapter.lua` (исправлен стабом).
3. **`hero_policy_bridge.lua` (исправлен анти-спам):** до добавления гистерезиса Puck делал 5–8 ping-pong `wc_jaunt` за 6с, Earth Spirit ставил 6 камней за 6с; после троттлинга (`0.9s` / `2.0s`) — 2–3 жанта и 3 камня.
4. **Первый запуск `audit_18_heroes_actions.lua`:** пересоздание `Runtime.create` внутри одного процесса приводило к устаревшим `entindex` в `Arena.foes` (`s2_adapter.lua:4767`); исправлено переиспользованием одного `Runtime` через `reset()`.

## 9. Версии обученных моделей и совместимость
- Новые модели в данном треке не обучались.
- Проверена 100% совместимость с базовыми моделями Package 8c: `OBS_DIM = 44` (`built_v1_len=44`), `OBS_DIM_V3 = 55` (`built_v3_len=55`), `ACT_DIM = 10`.

## 10. Результаты экспериментов (verbatim из `audit_18_heroes_actions.lua`)
- `behavior_enum_check`: `PASS (enums=21, overlaps=0, ALT_CASTABLE=16777216, wc_reverse_hook:IsPassive=false)`
- `obs_compat`: `PASS (v1=44, v3=55, act=10)`
- `puck_wc_orb_case_A_safe_escape`: `PASS (activated=true, should=true, reason=escape_hazard, disp=520.0u)`
- `puck_wc_orb_case_B_hazard_at_orb`: `PASS (activated=true, should=false, reason=hazard_at_orb, disp=0.0u)`
- `puck_native_orb_case_A_safe_escape`: `PASS (activated=true, should=true, reason=escape_hazard, disp=520.0u)`
- `puck_native_orb_case_B_hazard_at_orb`: `PASS (activated=true, should=false, reason=hazard_at_orb, disp=0.0u)`
- `chen_guard_check`: `PASS (ordinary_creep_tamed=true)` (все 8 нелегальных целей отклонены)
- `active_items_check`: `PASS (15 items)` (Shiva slow на рейд-боссе заблокирован по §3, урон нанесён)
- **Герои:** `18/18 PASS`, `runtime_errors = 0`, `failures = 0` (`drow_slide_aim_ok=true`, `chen` & `lycan` `summon_micro_ok=true`)
- **Энкаунтеры Act I (`pkg9`, `cap=80`):** 9/9 PASS (`wolf=75`, `ghost=91`, `trolls=73`, `forest=91`, `bears=81`, `mechanical=91`, `stone=61+4sum`, `winged=88`, `meepo=78`, все `errs=0`)
- **Боссы Act II (`pkg9`):** 8/8 PASS (`ogre_duo`, `treant`, `boss_elder_titan`, `boss_ancient_apparition`, `boss_jakiro`, `boss_enigma`, `boss_razor`, `boss_mirror_copies`, все `errs=0`)
- **Paired-seed A/B (`trolls`, seed 777):**
  - `act1_legacy`: `cap=64 pend=32 overlap=false prim=77 peak=60 errs=0`
  - `act1_pkg9`: `cap=80 pend=96 overlap=true prim=88 peak=76 errs=0`
  - `act2_pkg9`: `cap=100 pend=96 overlap=true prim=130 peak=94 errs=0`
  - `act3_pkg9`: `cap=120 pend=96 overlap=true prim=128 peak=100 errs=0`

## 11. Расположение артефактов
- `simulation/artifacts/hero_action_audit_18.json`
- `simulation/docs/HERO_ACTION_SPACE_AUDIT.md`
- `simulation/lua/audit_18_heroes_actions.lua`

## 12. Независимые ревью и известные расхождения
- Независимое ревью ещё не запускалось (после интеграции Координатором).
- Аппроксимация активных предметов в `ITEM_PROXIES` (мгновенный Force Staff, упрощённый барьер Glimmer) и `[SIM_SHIM_FOR_WINTER_BUG]` явно задокументированы.

## 13. Раздельный статус верификации
- `L1_STATIC`: **PASS** (`tools/run_validators.ps1`: `0 FAIL, 1 WARN, 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`).
- `L2_MOCK_LUA`: **PARTIAL** — наш аудит `audit_18_heroes_actions.lua`: **PASS** (`18/18`, `runtime_errors=0`, `failures=0`); общий `tools/run_validators.ps1`: `FAIL(1)` (`95 PASS, 1 WARN, 3 FAIL` — все 3 сбоя относятся исключительно к параллельным незавершённым/контрактным изменениям Track P2-A в `winter/`: `check_drow_vertical_r7.lua:1092`, `check_chen_ta_r7.lua:662`, `check_pkg9_bosses_b.lua:720`).
- `L3_ENGINE_TECH`: **NOT RUN** (не запускалось; Dota 2 / Steam не запускались).
- `L4_AUTHOR_PLAYTEST`: **NOT RUN** (исключительно владелец).

## 14. Точка продолжения и команды воспроизведения
```powershell
Set-Location E:\Projects\tempdoner\.worktrees\wc-simulation
C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\audit_18_heroes_actions.lua
powershell -ExecutionPolicy Bypass -File .\tools\run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation
```
Следующие шаги: (1) Координатор интегрирует и коммитит Track P2-A + P2-B, (2) прогон контрольных моделей Package 8c на среде Package 9 (Priority 6), (3) запись Act I непрерывных демо с расширенной §10 телеметрией.

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Обязательный патч основной команде:** исправить `winter/mages.lua:204-242,536` (`wc_jaunt:SetActivated(true/false)` на запуске и завершении орбы).
- **L3 проверка `ITEM_PROXIES` и `wc_drow_slide_multishot`:** требуется сверка в живой Dota 2 через `WcDotaBridge` после разблокировки Пилота 1.
- Секреты/токены в файлах отсутствуют.
