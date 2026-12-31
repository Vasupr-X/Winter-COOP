# Индивидуальное резюме агента — Координатор Simulation Lab (`coordinator.md`)

- **Дата актуализации:** 2026-12-29
- **Сводный документ лаборатории:** [`simulation/HANDOFF.md`](../HANDOFF.md)
- **Регламент:** [`simulation/docs/LAB_HANDOFF_REGULATION.md`](../docs/LAB_HANDOFF_REGULATION.md)

---

## 1. Назначение, задача и критерии завершения
- **Роль:** Координатор и интегратор изолированного направления Winter Coop Simulation Lab (`experiment/wc-simulation`, worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`).
- **Текущая фаза (Phase 2 — ТЗ от 29.12.2026, §§1–15):** Волны 1, 2 и 3 выполнены на уровне `L1_STATIC`/`L2_MOCK_LUA`; ожидается финальное Red-Team ревью, коммит/пуш Координатором и согласование владельца на `L3_ENGINE_TECH` пилоты (`WcDotaBridge`).

## 2. Использованные документы базы знаний
- `docs/SIMULATION_LAB_SYNC_PKG9.md`, `docs/design/Winter_Coop_R7_Design_Delta_2026-12-28.md`, `docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md`
- `simulation/docs/{LAB_HANDOFF_REGULATION,BASELINE_FREEZE_PKG8C,MAIN_TEAM_HANDOFF_PKG9_FIXES,HERO_ACTION_SPACE_AUDIT,PKG9_ZEROSHOT_BENCHMARK,MODEL_INTEGRATION_PROPOSALS,WCDOTABRIDGE_COMPARATIVE_PROTOCOL,MECHANICS_FIDELITY_MATRIX}.md`

## 3. Выполненная и незавершённая работа
### Выполнено
- **Freeze (Control Group):** Тег `sim-lab/pkg8c-baseline-stage9` → `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`, SHA-256 манифест `58` файлов (`baseline_pkg8c_manifest.json`). Ни одна модель Package 8c не перезаписана.
- **Wave 1 (`env_sync`, `hero_audit`, `WcDotaBridge`):**
  - §§3–5.1: полный иммунитет 7 рейдовых боссов (8 unit defs) к CC и замедлениям, 2 проверенных исключения (`ogre_duo_stun`, `razor_overload_stun`), обычный контроль на Mirror Copies, fail-closed белый список Chen `wc_tame` (67/67 юнитов), патч [`patches/pkg9_boss_cc_and_chen_tame_fix.patch`](../patches/pkg9_boss_cc_and_chen_tame_fix.patch) (`check_boss_cc_and_chen_tame.lua` `7/7 PASS`).
  - Синхронизация `density_cfg.lua` (`80/100/120`, `overlappingWaves=true`, `maxPendingSpawns=96`), фикс enum-битов `s2_adapter.lua`, 15 активных/расходуемых предметов, Puck `wc_orb → wc_jaunt` + `[SIM_SHIM_FOR_WINTER_BUG]`, аудит `18/18` героев (`audit_18_heroes_actions.lua`).
  - Компаратор `compare_sim_vs_bridge.py` (`--self-test` PASS) и протокол `WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md`.
- **Wave 2 (`ml_training`, `viewer_lab`):**
  - `728`-эпизодный zero-shot бенчмарк замороженных моделей Pkg8c в среде Pkg9 (`pkg9_zeroshot_benchmark.json`, `0` ошибок, `0` утечек CC, `0` нелегальных приручений Chen, `0` блоков CC на Mirror Copies).
  - 3 непрерывных демо Акта I (`demo_act1_v1_classic_puck.json`, `demo_act1_v2_core_pkg9.json`, `demo_act1_v4_control_pkg9.json`), §10 инспектор в `viewer/index.html`, пересобранный `winter_coop_viewer_portable.zip` (`2.42 MiB`, `0` `http(s)://`, `stride: 1` для всех 3 Act I демо).
- **Wave 3 (`boss_ml`, `horde_ml`, `heroes_director_ml`, Track P2-G):**
  - Обучены и экспортированы 4 новые чистые Lua-модели: `exported_boss_tactics_pkg9_v1.lua` (28-D Group-DRO), `exported_horde_policy_pkg9_v1.lua` (32-D anti-collapse MAPPO), `exported_director_policy_pkg9_v1.lua` (24-D dwell-gated PPO), `exported_hero_policy_pkg9_v1.lua` (55-D 18-hero identity MAPPO).
  - Замерены **все 16/16** политик в режимах JIT-ON и interpreter (`jit.off(); jit.flush()`) на `N = 80 / 100 / 120` врагов (`policy_inference_benchmark_pkg9.json`, `16/16` pure-Lua, `0.00 B/call` GC).
  - Подготовлены предложения [`docs/MODEL_INTEGRATION_PROPOSALS.md`](../docs/MODEL_INTEGRATION_PROPOSALS.md), обновлены `lab_server.py` (все 4 `*_pkg9_v1.lua` + `demo_act1_*.json` в Saved Traces; `boss_policies` помечен как catalog-discovery-only, пока не подключён к `/api/run_experiment`/`sim_runner.lua`), `test_sim_lab.py` (тесты #19 и #20), `HANDOFF.md`, `README.md`.
  - Проведено независимое Red-Team ревью (`wc-reviewer`, [`handoffs/reviewer.md`](reviewer.md)) и устранены все 5 `MAJOR` замечаний (`modifier_wc_gas` перенесён в `BLOCKED_MODIFIERS`, исправлен regex чистоты и GC-замер в `bench_policies_pkg9.lua`, честно понижены вердикты `BossAI pkg9_v1` и `HordeAI pkg9_v1` до shadow-pilot с раскрытием conflation/shaping/per-encounter collapse, скорректировано описание `boss_policies` в `lab_server.py`).

### Остаётся / далее (Wave 4 & L3)
1. Независимое Red-Team ревью Wave 3 и интеграционный коммит/пуш Координатором в `origin/experiment/wc-simulation`.
2. Перенос основной командой патча §§3–5.1, фикса Puck `winter/mages.lua:204-242,536` и фикса лимита `winter/encounters/meepo.lua:221`.
3. Wave 4 (симулятор): исправление `A5 KITE_SAFE_SPACE` wall-avoidance в `hero_policy_bridge.lua:2940-2945`, фильтр не-приручаемых целей Chen, добавление `live_enemies/live_cap` в obs героев и переобучение `--fresh` (`Allied Heroes`, `GreevilAI` с симметрией `FLANK_L/R`, `HordeAI pkg9_v2` после фикса `meepo.lua:221`).
4. Очередь `L3_ENGINE_TECH` пилотов через `WcDotaBridge` после одобрения владельца.

## 4. Актуальные ветки, теги, коммиты и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation` (`experiment/wc-simulation`, HEAD до коммита P2-G: `ce8f075`).
- **Тег заморозки контроля Pkg8c:** `sim-lab/pkg8c-baseline-stage9` → `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`.
- **Синхронизированная база Pkg9:** `origin/dev/r7-pkg9-dec28` → `d58e54fd551673092050b484c015ebe914bcceda` (проверенный игровой код `40f4d4be6e7242888fafab662f392169ef041efc`).
- **Нетронутые ветки:** `main`, `dev/r7-trunk`, `dev/r7-pkg8-l3fixes`, `dev/r7-pkg9-dec28`, `feat/autonomous-dota-testing`.

## 5. Изменённые файлы Track P2-G (не закоммичены; ждут ревью Координатора)
- `simulation/lua/bench_policies_pkg9.lua` (новый)
- `simulation/artifacts/policy_inference_benchmark_pkg9.json` (новый)
- `simulation/docs/MODEL_INTEGRATION_PROPOSALS.md` (новый)
- `simulation/python/lab_server.py` (регистрация `*_pkg9_v1.lua` + `boss_policies`)
- `simulation/python/tests/test_sim_lab.py` (добавлены тесты #19 и #20)
- `simulation/HANDOFF.md`, `simulation/handoffs/coordinator.md`, `simulation/README.md`

## 6. Раздельный статус верификации
- `L1_STATIC`: проверить финальным прогоном `tools/run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation` (не смешивать с L3/L4).
- `L2_MOCK_LUA`: `20` тестов `test_sim_lab.py` (включая #19 и #20), `16/16` бенчмарк pure-Lua.
- `L3_ENGINE_TECH`: **NOT_RUN** (ожидает очередь `WcDotaBridge`).
- `L4_AUTHOR_PLAYTEST`: **NOT_RUN** (исключительно владелец).

## 7. Вердикты готовности моделей (сводка после Red-Team ревью §13)
- **`READY_FOR_L3_PILOT`:** `AI Director pkg9_v1` (`CREST=0%`, `min dwell=5.12s`), `MirrorCopies v2` (с §5.1), `PudgeJuniorAI CMA-ES`.
- **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`:** `BossAI pkg9_v1` (нужно разделить `recentHitEvents` vs `targetSelectionEvents` и выполнить абляцию `v2_safety_gate + always_DEFER`).
- **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`:** `HordeAI pkg9_v1` (нужен фикс `meepo.lua:221`, удаление прямых `curAct` бонусов в `rewardVersion=2`, `>=3` val seeds, stagger `1.25–2 Hz` при `N=120` в `joff`, L4 проверка сложности `dmg -24.6%`).
- **`READY_FOR_SHADOW_PILOT`:** `Economy RL v1` (rest-only, только логирование рекомендаций).
- **`NEEDS_TUNING` (не интегрировать):** `Allied Heroes pkg9_v1` (wipe `33.3% vs 22.9%`, `haz 0.145`), `GreevilAI v2` (`-0.0086` n.s., `FLANK_LEFT=0%`).

## 8. Риски, блокеры и открытые вопросы владельцу
См. полный список в [`simulation/HANDOFF.md`](../HANDOFF.md) §6 и [`simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`](../docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md) §4 (11 пограничных дебаффов на 7 боссах вкл. `modifier_wc_gas`, 4 `medium` юнита Chen, `pack_common.X.ordinary(u)`, порядок L3-пилотов, проверка ощущаемой сложности HordeAI).

## 9. Точка продолжения и команды
См. [`simulation/HANDOFF.md`](../HANDOFF.md) §7 (`test_sim_lab.py -v`, `bench_policies_pkg9.lua`, `tools/run_validators.ps1`, `lab_server.py`).

---

## 10. VPS Checkpoint (2026-12-30) — Stage5 `seed10` & Linux-портируемость `sim_runner.lua:571`
- **Актуальный SHA ветки `experiment/wc-simulation`:** `823cb3e9443b4a00970a95543b2ac9de2dc010bf` (`docs-owner-authority-and-proposals`; база `development` @ `9e2bbd7`, дельта дизайна Dec29 `origin/chore/design-dec29:docs/design/Winter_Coop_R7_Design_Delta_2026-12-29.md` @ `22823d5`; основная команда подтверждает отдельные live-гейты до любого переноса Package 9).
- **Фактические данные по `Stage5 seed10`:**
  - Два контролируемых прогона завершились **`VICTORY`**, ровно **`4440` кадров**, время **`212–215 с`** (99% одного ядра CPU) при лимите тестового набора `120 с`.
  - **Эталонный хэш паритета:** **`d41a0756df7b9fb2`** (обязателен к точному сохранению при любых оптимизациях).
  - Профиль Lua: `hasDeclared` (`simulation/lua/s2_adapter.lua:2110-2118`) ~5%, `buildUnitObs` ~4%, `isFiniteNum` ~4% (плоский профиль; риски кэширования `DeclareFunctions` и возможные JIT-аборты `pcall` зафиксированы).
  - **Дефект Linux-портируемости (`simulation/lua/sim_runner.lua:567-573`, строка `571`):** функция `ensureParentDir(filePath)` жёстко использует синтаксис Windows `cmd.exe` (`os.execute('if not exist "' .. dir .. '" mkdir "' .. dir .. '" >nul 2>nul')` с заменой `/` на `\`), что вызывает ошибку `/bin/sh` на Linux VPS. Исправления ещё **не вносились**.
- **Текущие ограничения:**
  - Не менять таймаут `120 с` и пороги тестов; не менять геймплей, баланс и механики (дизайн утверждает только владелец); не обучать модели на устаревших механиках.
  - Сохранять исходные датасеты, прогоны, модели и тесты; не выполнять `git push` до независимого ревью; без доступа к игре и `WcDotaBridge`.
- **Отклонённая команда (зафиксировано без обхода):**
  - `/home/agy/wc/access/wc-run qa luajit -e "local r = os.execute('if not exist \"a\" mkdir \"a\"'); print('rc='..tostring(r))"` — отклонена проверкой разрешений (inline-выполнение `luajit -e` с кавычками/подкомандой).
- **Следующее безопасное воспроизведение и шаг:**
  - Воспроизвести ошибку `ensureParentDir` (`sim_runner.lua:571`) в `~/wc/qa` через изолированный файловый регрессионный тест (`pytest` / отдельный Lua-скрипт без inline `luajit -e` и без записи в исходные `simulation/runs/`), затем подготовить минимальный кроссплатформенный фикс `ensureParentDir` (POSIX `mkdir -p` при `package.config:sub(1,1) ~= "\\"`) и передать на независимое ревью с проверкой хэш-паритета `d41a0756df7b9fb2`.
- **Выполнено (2026-12-30, локальный коммит без пуша):**
  - Делегирован и принят минимальный POSIX-фикс `ensureParentDir` в `simulation/lua/sim_runner.lua:567-582` (`env_sync linuxfix` `id=d63af2a7-10aa-4601-ba5e-151be38fb510`; независимое ревью `reviewer linuxfix` `id=e205ed44-1d14-4297-a62f-a2c5502f6f2f` — **`PASS`**).
  - Проверен локальный тест `pytest -q simulation/python/tests/test_trace_directory.py` (`1 passed in 0.28s`, `L2_MOCK_LUA`) и `git diff --check` (`exit=0`, `L1_STATIC`).
  - Закоммичены **только** `simulation/lua/sim_runner.lua` и `simulation/python/tests/test_trace_directory.py` в ветку `experiment/wc-simulation`: коммит **`68a1488`** (`fix-linux-trace-directory`, `2 files changed, 42 insertions(+), 4 deletions(-)`).
  - `simulation/handoffs/coordinator.md` оставлен незакоммиченным (unstaged); `git push` не выполнялся. Далее: ожидание указаний на публикацию и профилирование оставшихся ~87% CPU `Stage5 seed10` (эталонный хэш `d41a0756df7b9fb2`).

---

## 11. Поручение Winter Coop R8 — План координатора Simulation Lab (2026-12-30)
- **Ветка и HEAD:** `experiment/wc-simulation` @ `b562f61` (синхронизировано с `origin/experiment/wc-simulation`; база дизайн-дельты Dec29: `origin/chore/design-dec29` @ `22823d5`).
- **Ключевой принцип R8:** **Приоритет достоверности среды выше приоритета обучения**; ближайшая комплексная контрольная точка — **достоверная симуляция полного первого акта** (выбор героев → 3 стычки → эвакуации → торговые передышки → развитие билдов → Ogre Duo).
- **Границы ответственности:** изолированная лабораторная ветка `experiment/wc-simulation`, без доработки производственного игрового кода (баги реальной игры — воспроизводимым отчётом основной команде), без слияния с игровой веткой, без удаления прежних моделей/результатов, без повторного глобального аудита, без расширения инфраструктуры без нужды, без Codex без существенной тех. необходимости, без выдачи симуляции за L3/L4.
- **Очередь треков R8 (по приоритету):**
  1. **`R8-T1` (Достоверность среды — Акт I, `env_sync` + `hero_audit`):** сверка симуляции Акта I с дельтой Dec29 / модульной БЗ R8 (эвакуация с 1–4 гряволами/освобождением/Старым Годом/единственной открытой зоной, экономика/звёзды/смерти/возрождение, 13 разрешённых целей Chen, Ogre Duo, отсутствие скрытых заглушек).
  2. **`R8-T2` (Производительность и стабильность QA, `env_sync`):** профилирование оставшихся ~87% CPU `Stage5 seed10` (`212–215 с` vs лимит `120 с`, эталонный хэш `d41a0756df7b9fb2`) без изменения таймаутов и геймплея.
  3. **`R8-T3` (Эвакуация и герои/противники, `heroes_director_ml` + `horde_ml` + `boss_ml`):** отдельное исследование и улучшение поведения героев при эвакуации (освобождение от гряволов, безопасный маршрут, помощь отстающим, прикрытие, высокая плотность) без упрощения механик; далее — обучение героев/семейств/боссов/режиссёра только после подтверждения достоверности среды.
  4. **`R8-T4` (Аналитика и визуализатор, `viewer_lab`):** развитие просмотрщика (послематчевая статистика, анализ поведения ИИ, техническая лаборатория, хроника интересных происшествий с точной привязкой к событиям/реплею).
- **Формат итогового отчёта R8:** сравнительные результаты, реплеи, интересные происшествия, выявленные проблемы, конкретные улучшения поведения ИИ, а также отдельные разделы с **ограничениями достоверности** и **предложениями для дальнейших исследований**.
- **Выполнено в `R8-T1` (Раунд 1 `FAIL` → исправления → Раунд 2 `PASS` от `wc-reviewer` `12c2002f-ad95-47f8-b61e-61eb17e72fe1`):**
  - Оформлен аудит достоверности Акта I: `simulation/docs/R8_ACT1_FIDELITY_AUDIT.md`.
  - В `simulation/lua/wc_runtime.lua` реализован runtime-срез достоверной эвакуации (`startEvacuation({ liveEnemies = true })`, `getEvacuationStats()`, активный бой/спавн, density-scaled nav-clamped обход врагов, достижимый melee/ranged peel, сброс `h.deathPlace`, тройная независимая проверка `allSafeDetached`, полный rollback/cleanup при `reset`/ошибках, 100% обратная совместимость `legacy`).
  - Добавлен и пройден поведенческий тест `simulation/python/tests/test_r8_evacuation.py` (`1 passed in 4.59s`), `test_trace_directory.py` (`1 passed`), `isolation_no_main_game_edits` (`1 passed`), `git diff --check` (`exit 0`), локальный коммит `r8-t1-live-evacuation-runtime` (без пуша).
  - **Обновлённые главные приоритеты владельца (2026-12-30):**
    1. Достоверность симуляции игровых механик (**`R8-T1b` ЗАВЕРШЁН**: `sim_runner.lua` `--act1-campaign --r8-evac` до `manager:finish()`, `wc-reviewer` Раунд 2 `PASS`, `2 passed in 44.24s`, локальный коммит `r8-t1b-act1-live-evacuation-runner`).
    2. Полноценное управление героями, способностями и предметами (**`R8-T1c` / `ACT1-SIM-02` ЗАВЕРШЁН (базовый срез)**: `tryEvacAbilityOrItem` + `execGuardedCast` + `clampPosNav` в `wc_runtime.lua`, `evac_ability_casts`/`evac_item_casts` в `sim_runner.lua`, `wc-reviewer` Раунд 2 `PASS`, `2 passed in 43.53s`, локальный коммит `r8-t1c-evacuation-abilities-and-items`).
    3. Командное взаимодействие и поведение при эвакуации (**`R8-T3` парный сравнительный прогон Акта I ЗАВЕРШЁН**, коммит `r8-t3-act1-evac-comparison-and-chronicle`, `0` ошибок, 1 vCPU):
       - `v1_classic` (`seed=901`): `legacy=VICTORY(21d)` vs `r8_evac=VICTORY(18d, peak=80, casts=18+0)`.
       - `v2_core` (`seed=902`): `legacy=TIMEOUT(23d)` vs `r8_evac=TIMEOUT(17d, peak=68, casts=4+0)`.
       - `v4_control_burst` (`seed=903`): `legacy=TIMEOUT(17d)` vs `r8_evac=VICTORY(13d, peak=67, casts=18+0)`.
       - Артефакты: `r8_act1_evac_comparison.json`, `r8_act1_chronicle.json` (11 записей), реплей `demo_r8_act1_v2_core_live_evac.json`.
       - Выявлено: `evac_item_casts=0` (в Акте I экономика не закупает `Phase Boots`/`Blink`/`Force Staff`, поэтому активные предметы побега не задействуются).
    4. Просмотрщик и каталог (`R8-T4`, коммит `r8-t4-catalog-r8-replays-and-artifacts-test`): `lab_server.py` теперь автоматически публикует `demo_r8_*.json` в Saved Traces (`test_r8_artifacts_and_catalog_discovery` `1 passed in 0.11s`). Codex не привлекался.
    5. Сравнительное исследование полного стека ИИ на достоверном Акте I (`R8-T5`, коммит `r8-t5-act1-fullstack-ai-comparison-and-replay`, `9/9` прогонов, `0` ошибок, `1 vCPU`):
       - `baseline_scripted`: `3/3 VICTORY`, `0` wipes, `mean_deaths=16.67`, `mean_dmg=122164`, `evac_ally_rescues=246.7`.
       - `fullstack_gen2_heroes`: `1/3 VICTORY` (`2 TIMEOUT` на `ogre_duo`), `0` wipes, `mean_deaths=12.0` (-28%), `evac_ally_rescues=376.0` (+52%).
       - `fullstack_pkg9v1_heroes`: `0/3 VICTORY` (`3 TIMEOUT` на `ogre_duo`), `0` wipes, `mean_deaths=13.33` (-20%), `evac_ally_rescues=387.3` (+57%).
       - Вывод: обученные политики героев лучше выживают и активнее спасают союзников при эвакуации, но слишком консервативно кайтят на `Ogre Duo` вместо фокуса DPS (на `v2_core` `pkg9v1` нанёс `139 664` урона > базовых `121 034`, но не продавил щит/лечение за 180 с). Артефакты: `r8_act1_ai_stack_comparison.json`, реплей `demo_r8_act1_fullstack_ai_live_evac.json`.
       - Отрицательный A/B-эксперимент (`A5 KITE_SAFE_SPACE` center-pull при `dist > 1100`): откачен, т.к. ухудшил `v4_control_burst` (`VICTORY` → `TIMEOUT` на `fullstack_gen2_heroes`). Подтверждено: причина таймаутов на `Ogre Duo` — не зажим в углах, а распределение действий/фокус-DPS весов политики на боссе (нужно дообучение героев с босс-сценариями).
       - Диагностика `Ogre Duo` (`d7edb3b`, `r8_ogre_duo_timeout_diagnosis.json`): `gen2_lua` залипает в `EVADE` (`2760` тиков ≈ 45% всех тиков → `TIMEOUT`, `Brute=12796`, `Mage=608`). Первый прогон дообучения (`task-671`, `25` апдейтов, `2 vCPU`, `ogre_duo,treant,enigma,trolls`) сохранил дообученные веса в `heroes_r8_boss_v1.pt` (upd 85).
       - Экспорт и парный бенчмарк `exported_hero_policy_r8_boss_v1.lua` (`upd 85`, паритет `actor_diff=2.639e-07`, `200/200` argmax, `r8_boss_v1_upd85_eval.json`, `0` ошибок):
         - `v1_classic` (`seed=921`, Act I `--r8-evac`): `gen2_lua` `TIMEOUT` (`allyRescues=375`) → **`r8_boss_v1_upd85` `VICTORY`** (`allyRescues=437`, +16.5%).
         - `v4_control_burst` (`seed=922`, Act I `--r8-evac`): `gen2_lua` `TIMEOUT` (`allyRescues=248`) → `r8_boss_v1_upd85` `TIMEOUT` (`allyRescues=291`, +17.3%).
         - Вывод: целевое дообучение на боссах перевело `v1_classic` в `VICTORY` и сохранило/усилило спасение союзников при эвакуации; прежние модели сохранены.
    6. Аудит активных предметов в живой эвакуации (`R8-T8`/`R8-T9`, `audit_r8_active_items.py` → `r8_active_items_audit.json`, `0` ошибок):
       - **7/7 подтверждены с реальным кастом и КД:** `item_phase_boots` (`9`), `item_blink` (`8`), `item_glimmer_cape` (`5`), `item_blade_mail` (`4` — исправлено в `s2_adapter.lua:1533`, добавлены `active/cooldown/manaCost/behavior`), `item_force_staff` (`4`), `item_black_king_bar` (`4`), `item_shivas_guard` (`1`).
    7. Полный 3-актовый забег с живой эвакуацией (`R8-T10`, `eval_r8_full_campaign_acts123.py`, `1 vCPU`, `0` ошибок):
       - Пойман и исправлен реальный краш симулятора в `sim_runner.lua:499` (`inferRole` → `HordeAI.inferRole` в `inferEnemyCategory`).
       - `baseline_scripted` (`--full-campaign --r8-evac`, `seed=941`): **`VICTORY`** по всем **33 стадиям** (Акты I–III, **9** живых эвакуаций, **`9` способностей + `24` каста активных предметов**, `12` уникальных предметов, `0` ошибок); сохранён полный 3-актовый реплей `demo_r8_full_campaign_acts123_live_evac.json`.
       - `fullstack_r8_boss_v1`: `TIMEOUT` на `ogre_duo` (`17` смертей, `3` эвакуации, `5+4` кастов, `11` предметов, `0` ошибок).
    8. Сбалансированная 18-геройная модель `exported_hero_policy_r8_multi_v2.lua` (`upd 90`, паритет `2.994e-07`, `200/200`) и 3-актовый `v1_classic` (`R8-T11`, `0` ошибок):
       - Обучена на всех 5 пресетах (18/18 героев) × 6 смешанных сценариях (`ogre_duo, treant, enigma, trolls, wolf, ghost`, `<= 2 vCPU`).
       - Акт I `--r8-evac`: **`2/2 VICTORY`** (`v1_classic` `12d`, `v4_control_burst` `13d`, `330` спасений союзников, **+33% к `gen2_lua`**) против `0/2` у `gen2_lua` и `1/2` у `r8_boss_v1`.
       - Полный 3-актовый забег `v1_classic` (`seed=942`, `--full-campaign --r8-evac`): **`VICTORY`** (33 стадии, 9 эвакуаций, `48+6` кастов, `0` ошибок), реплей `demo_r8_full_campaign_v1_classic_acts123.json`, Хроника `r8_full_campaign_chronicle.json`.
       - В `wc_runtime.lua` добавлены Pudge Hook ally rescue, защита `wisp_tether` от Старого Года и нормализация `fwd` для Force Staff; `r8_multi_v2` добавлена в `lab_server.py`.
    9. Полная сверка механик с `6b69b84` и 17 индивидуальных демо-реплеев (`R8-T13`, `0` ошибок, `0` нелегальных приручений Chen):
       - Оформлена сверка `simulation/docs/R8_FULL_MECHANICS_SYNC_AUDIT.md` (разделение дефектов симулятора, игровой реализации `6b69b84` и обученных политик; отмечена необходимость `git merge 6b69b84` для `walrus.lua`).
       - Сгенерированы все 17 индивидуальных демо-реплеев (`simulation/artifacts/demos_r8_17/demo_r8_{family,boss}_*.json`) + отчёт `r8_all_17_mechanics_report.json` (9 семейств + 8 боссов, `0` ошибок).
       - Пересобран портативный просмотрщик `simulation/dist/winter_coop_viewer_portable.zip` со всеми R8-реплеями, 3-актовыми забегами, хроникой и отчётом `r8_all_17_mechanics_report.json`.
    10. Синхронизация ссылок (`wc-run doctor` PASS, `wc-run git sync` PASS):
       - Подтверждён доступ к полной модульной БЗ R8 (`origin/chore/design-r8-dec30:docs/design/Winter_Coop_R8/`, вкл. `09_SIMULATION_LAB.md`) и актуальной игровой ветке `origin/feat/autonomous-dota-testing` @ **`a81123c`** (`docs/R8_COMPLIANCE_MATRIX.md`, `walrus.lua`, `modifier_wc_rescue.lua`).
       - Обновлён `R8_FULL_MECHANICS_SYNC_AUDIT.md`; новое обучение приостановлено; слияние `a81123c` в `experiment/wc-simulation` ожидает отдельной задачи по регламенту.
    11. Синхронизация симуляции после слияния `c7e4d6c` (`389e226`, `walrus.lua` активен):
       - Подключён `winter.encounters.walrus` в `wc_runtime.lua`, `sim_runner.lua`, `lab_server.py`, `generate_r8_all_17_demos.py` (`meepo` сохранён как отложенный).
       - Перегенерированы все 17 индивидуальных демонстраций на `c7e4d6c` (`0` ошибок, `0` нелегальных приручений Chen): **Walrus (моржогры)** `VICTORY` (`71 с`, `356` кадров, пик `64`, `101` каст), **Enigma** (`75 с`, пик `13` Эйдолонов, `50` кастов), **Mirror Copies** `VICTORY` (`53 с`, `4` копии, `52` каста).
       - Перегенерирован 3-актовый забег `eval_r8_full_campaign_acts123.py` на `c7e4d6c` (`0` ошибок), запущена сборка портативного просмотрщика через `wc-run artifact-start`.
    4. Индивидуальное поведение боссов и противников.
    5. Сравнительные эксперименты и обучение моделей.
    - *`R8-T2` (производительность `Stage5 seed10`) переведена во второстепенные: заниматься только если реально тормозит эксперименты, не тратить ресурсы ради формального лимита `120 с`.*
    - *Лимит ресурсов VPS (2026-12-30):* учитывать параллельную работу основной команды; запускать **не более одного тяжёлого вычислительного эксперимента одновременно**, первоначально ограничивая **2 vCPU**, контролировать память и нагрузку.
