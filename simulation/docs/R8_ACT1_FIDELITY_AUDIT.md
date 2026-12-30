# Winter Coop R8-T1 — Аудит достоверности полного Акта I и эвакуации

- **Дата:** 2026-12-30
- **Ветка Lab:** `experiment/wc-simulation` (база `b562f61`)
- **Источник требований:** последние подтверждённые решения Dec29 (`origin/chore/design-dec29:docs/design/Winter_Coop_R7_Design_Delta_2026-12-29.md` @ `22823d5`). Отдельная модульная база знаний R8 в текущем репозитории пока не опубликована (`git log --all --grep=R8` — пусто); работа продолжается без блокировки на базе Dec29.
- **Область:** полный первый акт (выбор героев → 3 стычки `wolf` / `ghost` / `trolls` → эвакуации → торговые передышки → развитие билдов → `Ogre Duo`).
- **Граница ответственности:** производственный игровой код (`winter/`) не изменяется; баги/дельта игры фиксируются для передачи основной команде, а в `simulation/lua/` устраняются только лабораторные расхождения симулятора.

---

## 1. Статус проверки достоверности (4-Tier Separation)

- `L1_STATIC`: статическая сверка исходников симулятора (`wc_runtime.lua`, `sim_runner.lua`, `rest_economy_driver.lua`, `s2_adapter.lua`) и игровых модулей (`winter/evacuation.lua`, `winter/bosses/ogre_duo.lua`, `winter/chen.lua`).
- `L2_MOCK_LUA`: опирается на 3 демо Акта I (`demo_act1_*.json`, `0` runtime errors, `peak_live >= 67`, `stride: 1`), `test_trace_directory.py` (`1 passed`) и новый поведенческий тест `test_r8_evacuation.py` (проверка `r8_live` vs `legacy` и сброса состояния).
- `L3_ENGINE_TECH`: **NOT_RUN** (не выдаём результаты симуляции за подтверждение в реальной Dota 2).
- `L4_AUTHOR_PLAYTEST`: **NOT_RUN** (исключительно владелец).

---

## 2. Критические лабораторные расхождения (статус устранения в `simulation/lua/`)

| ID | Компонент Акта I | Файл и строки | Статус | Фактическое поведение / План |
| :--- | :--- | :--- | :--- | :--- |
| **`ACT1-SIM-01`** | **Эвакуация: враги и спавн** | `simulation/lua/wc_runtime.lua:1536-1760` (`startEvacuation`, `tickEvacuation`) | **PARTIAL (Runtime готов; `sim_runner.lua` далее)** | В `wc_runtime.lua` добавлен режим `startEvacuation({ liveEnemies = true })` с активным `Combat.tick` / `manager:update` / `stepEnemies`, очисткой состояния на `reset`/ошибках и сохранением `legacy`-режима. Далее: подключить в `sim_runner.lua` `--act1-campaign` до вызова `manager:finish`. |
| **`ACT1-SIM-02`** | **Эвакуация: управление героями и способности** | `simulation/lua/wc_runtime.lua:1610-1700` | **PARTIAL (маршрут/peel готовы; способности/ML далее)** | Добавлено масштабируемое по плотности и зажатое в `nav:clampWalkable` уклонение от врагов и безопасный melee/ranged peel гряволов. Подключение `HeroPolicyBridge` (способности, предметы, Hook, прикрытие) — следующий срез `R8-T3`. |
| **`ACT1-SIM-03`** | **Телеметрия достоверности эвакуации** | `simulation/lua/wc_runtime.lua:1566-1584, 1730-1755` | **PARTIAL (Runtime готов; Хроника в `sim_runner.lua` далее)** | Добавлен `getEvacuationStats()` с честными счётчиками (`combatSteps`, `liveEnemyTicks`, `peakLiveEnemies`, `spawnsDuringEvac`, `damageDealtDuringEvac`, `oldYearDeliveries`, `latchTicks`, независимая проверка `allSafeDetached` по модификатору + `getLatchedCount` + `greevils` + `roomRadius`). |

*Примечание по проверке `safeRoom.pos`:* проверено в `winter/evacuation.lua` (`Evac.start` заполняет `Evac.state.safeRoom.pos`, а `isInsideAnySafeRoom` на строке 212 его читает) — расхождение не подтвердилось.

---

## 3. Расхождения базы `Pkg9-Dec28` vs дельта `29.12` (зона основной команды — НЕ форкать молча)

Эти пункты относятся к производственной игровой логике (`winter/`). По правилам R8 Simulation Lab **не редактирует** производственную ветку; при появлении обновлённой базы от основной команды симулятор синхронизируется с ней:

1. **Chen (Dec29 Delta):**
   - Текущая база `Pkg9-Dec28` + патч `pkg9_boss_cc_and_chen_tame_fix.patch` используют 67-юнитовый allowlist (`small`/`medium`).
   - Дельта 29.12 требует: ровно **13 разрешённых целей**, повторный cast при 5/10, освобождение слота, пороги `0/1/80/81` личных last hit, смерть Chen, переход при Старом Годе, запрет атак гряволов, запрет лечения/КД в передышке.
2. **Экономика, звёзды, смерти и возрождение (Dec29 Delta):**
   - Неполные звёзды, общий XP живых/мёртвых, один погибший лишает всех `+15%`, смерть на стадии эвакуации, посттаймерный доход и отсутствие лишней звезды, обычное возрождение vs `0` сердец, первый/второй вайп.
   - Требуется сверка `rest_economy_driver.lua` после обновления `winter/economy.lua` и `winter/run.lua` основной командой.
3. **Уже переданные дефекты основной команды (открыты до слияния):**
   - `winter/mages.lua:204-242,536` (Puck `wc_jaunt:SetActivated`, временно закрыто `[SIM_SHIM_FOR_WINTER_BUG]` в `s2_adapter.lua`).
   - `winter/encounters/meepo.lua:221` (обход `liveCap = 120`).
   - `winter/evacuation.lua:76-83` (`Evac.setHooks` игнорирует `nil`).

---

## 4. Ограничения достоверности (честная фиксация)

- Все прогоны Акта I выполняются в headless LuaJIT (`s2_adapter.lua` + `map_nav.lua`), без C++ NavMesh, 3D-физики, реальных VPK KV (таблицы Patch-7052 вручную), частиц/моделей/звуков и Panorama UI (`MECHANICS_FIDELITY_MATRIX.md` §§4–5).
- `brewmaster_primal_split` и `batrider_flaming_lasso` остаются `SIMPL_PLACEHOLDER` в `s2_adapter.lua`.
- Прохождение `L1_STATIC`/`L2_MOCK_LUA` в симуляторе **не** подтверждает работу в реальном движке Source 2 (`L3`/`L4`).

---

## 5. Следующие шаги (последовательность выполнения)

1. **Завершить `R8-T1` (Lab-часть):** реализовать и верифицировать в `simulation/lua/` достоверную эвакуацию (`ACT1-SIM-01`, `ACT1-SIM-02`, `ACT1-SIM-03`) с сохранением обратной совместимости контрольных прогонов и независимым ревью.
2. **`R8-T2`:** профилировать оставшиеся ~87% CPU `Stage5 seed10` (`212–215 с` vs лимит `120 с`, эталонный хэш `d41a0756df7b9fb2`).
3. **`R8-T3`:** провести отдельное исследование и сравнительные прогоны поведения героев в достоверной эвакуации (без упрощения механик).
4. **`R8-T4`:** обновить просмотрщик (послематчевая статистика, анализ ИИ, хроника интересных происшествий) и подготовить итоговый отчёт R8.
