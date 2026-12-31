# Winter Coop R8 — Итоговый отчёт Simulation Lab

- **Дата:** 2026-12-31
- **Изолированная ветка:** `experiment/wc-simulation` (нулевые правки производственного кода `winter/`, без слияния с игровой веткой, без привлечения Codex, все прежние модели и артефакты сохранены).
- **Источник требований:** поручение R8 + последние подтверждённые решения Dec29 (`origin/chore/design-dec29` @ `22823d5`). *(Примечание: ветка `origin/chore/design-r8-dec30` @ `1b71cd8` на момент отчёта не загружена в локальные клоны `lab`/`qa`, а `wc-run` не предоставляет `git fetch`; работа выполнена без блокировки на базе `22823d5`.)*
- **Вычислительный бюджет:** строго не более `1` тяжёлой задачи одновременно и `<= 2 vCPU`.

---

## 1. Сравнительные результаты

### 1.1 Полный Акт I: `legacy` (замороженные враги) vs `--r8-evac` (живые враги + способности/маршрут)
Источник: `simulation/artifacts/r8_act1_evac_comparison.json` (`0` runtime errors).

| Пресет | Seed | `legacy` | `--r8-evac` | Пик врагов в эвакуации | Касты в эвакуации (спос. + предм.) |
| :--- | :---: | :--- | :--- | :---: | :---: |
| `v1_classic` | `901` | `VICTORY` (`21` смертей) | **`VICTORY`** (`18` смертей) | **`80`** | `18 + 0` |
| `v2_core` | `902` | `TIMEOUT` (`23` смерти) | `TIMEOUT` (`17` смертей) | **`68`** | `4 + 0` |
| `v4_control_burst` | `903` | `TIMEOUT` (`17` смертей) | **`VICTORY`** (`13` смертей) | **`67`** | `18 + 0` |

### 1.2 Полный стек ИИ vs `baseline_scripted` на достоверном Акте I (`--r8-evac`)
Источник: `simulation/artifacts/r8_act1_ai_stack_comparison.json` (`9/9` прогонов, `0` runtime errors).

| Стек ИИ | Победы | Вайпы | Ср. смертей | Ср. урон | Ср. спасений союзников |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `baseline_scripted` | **3/3** | 0 | `16.67` | `122 164` | `246.7` |
| `fullstack_gen2_heroes` | **1/3** | 0 | **`12.00`** (-28%) | `105 572` | **`376.0`** (+52%) |
| `fullstack_pkg9v1_heroes` | **0/3** | 0 | **`13.33`** (-20%) | `110 751` | **`387.3`** (+57%) |

### 1.3 Целевое дообучение `exported_hero_policy_r8_boss_v1.lua` (`upd 85`, паритет `2.639e-07`, `200/200` argmax)
Источники: `simulation/artifacts/r8_boss_v1_upd85_eval.json` (Акт I `--r8-evac`) и `simulation/artifacts/r8_multi_boss_comparison.json` (24 соло-прогона на 4 боссах, `0` ошибок).

- **Акт I (`--r8-evac`):**
  - `v1_classic` (`seed=921`): `gen2_lua` `TIMEOUT` (`allyRescues=375`) → **`r8_boss_v1_upd85` `VICTORY`** (`allyRescues=437`, **+16.5%**).
  - `v4_control_burst` (`seed=922`): `gen2_lua` `TIMEOUT` (`allyRescues=248`) → `r8_boss_v1_upd85` `TIMEOUT` (`allyRescues=291`, **+17.3%**).
- **Мультибосс-сравнение (`ogre_duo, treant, enigma, razor` × `v1_classic, v2_core`, Draft-1 без экипировки Актов II–III):**
  - `gen2_lua`: `1/8 VICTORY`, `mean_deaths=3.00`, `mean_dmg=30 877`.
  - `pkg9v1_lua`: `1/8 VICTORY`, `mean_deaths=3.38`, `mean_dmg=28 583`.
  - `r8_boss_v1_upd85`: `0/8 VICTORY` (без экипировки), `mean_deaths=3.88`, `mean_dmg=29 364`.
- **Вердикт по модели:** `r8_boss_v1_upd85` сохраняется в статусе **`EXPERIMENTAL`** (без замены `gen2_lua`/`pkg9v1_lua`) до дообучения с реалистичной экипировкой Актов II–III.

---

## 2. Реплеи (все видны в каталоге `lab_server.py`)

1. `simulation/artifacts/demo_r8_act1_v2_core_live_evac.json` — полный Акт I (`v2_core`) с живой эвакуацией под плотностью до `68` врагов.
2. `simulation/artifacts/demo_r8_act1_fullstack_ai_live_evac.json` — полный Акт I со стеком из 5 обученных политик ИИ и живой эвакуацией.
3. `simulation/artifacts/demo_r8_act1_v1_classic_boss_v1_victory.json` — победный (`VICTORY`, `0` ошибок) полный Акт I для дообученной `r8_boss_v1_upd85`.

---

## 3. Хроника интересных происшествий

Источник: `simulation/artifacts/r8_act1_chronicle.json` (**11 записей**):
- Успешные эвакуации под пиковой плотностью **`67–80` живых врагов** (`evac_wolf`, `evac_ghost`, `evac_trolls`) с сотнями приказов спасения союзников (`145–196` за эвакуацию) и `all_safe_detached=True`.
- Фиксация доставок Старому Году (`3–4` за эвакуацию) с последующим возрождением и полным выходом команды.
- Тактические перемещения Puck (`wc_orb -> wc_jaunt`) и чистый аудит приручения Chen (`0` нелегальных приручений).

---

## 4. Выявленные проблемы

### 4.1 Лабораторный симулятор (устранены / зафиксированы в Lab)
1. **Заморозка врагов и отсутствие способностей в эвакуации (`wc_runtime.lua`, `sim_runner.lua`) — УСТРАНЕНО (`--r8-evac`, 3 раунда ревью `wc-reviewer`: `PASS`).**
2. **Точная причина таймаутов `Ogre Duo` у `gen2_lua` (`r8_ogre_duo_timeout_diagnosis.json`):** коллапс в `EVADE` (`2 760` тиков ≈ 45% всех тиков → `Brute=12 796 HP`, `Mage=608 HP`, маг продолжает лечить/щитовать). Отрицательный A/B-эксперимент с `center-pull` в `A5 KITE_SAFE_SPACE` доказал, что дело не в зажиме в углах (правка откачена).
3. **`evac_item_casts = 0` в Акте I:** экономический драйвер `rest_economy_driver.lua` закупает статовые компоненты вместо `Phase Boots` / `Blink` / `Force Staff`, из-за чего активные предметы побега почти не появляются в инвентаре Акта I.
4. **Экспорт при `--resume-from` в `train_heroes_mappo.py`:** перенос `best_eval_score` с лёгких орд (`0.1018`) блокирует автоматический экспорт новых весов на более тяжёлых босс-сценариях (обход выполнен через `export_and_eval_r8_boss_v1.py`).
5. **Соло-бенчмарк боссов Актов II–III (`treant, enigma, razor`):** без экипировки Актов II–III все 3 политики закономерно вайпаются; требуется спавн с реалистичным билдом соответствующего акта.

### 4.2 Реальный игровой код (зона основной команды — без правок со стороны Lab)
- Открытые расхождения с дельтой Dec29 (13 разрешённых целей Chen, правила экономики/звёзд/смертей) и ранее переданные баги (`winter/mages.lua:204-242,536`, `winter/encounters/meepo.lua:221`, `winter/evacuation.lua:76-83`) зафиксированы в `simulation/docs/R8_ACT1_FIDELITY_AUDIT.md`.

---

## 5. Конкретные улучшения поведения ИИ

1. **Живая эвакуация (`wc_runtime.lua`, `sim_runner.lua`):** активный бой и спавн обычных врагов, масштабируемый по плотности обход врагов (`nav:clampWalkable`), достижимый melee/ranged peel гряволов, осмысленные касты способностей и активных предметов (`execGuardedCast`, троттлинг `>= 1.0 с`), тройная независимая проверка `allSafeDetached`.
2. **Дообучение `r8_boss_v1_upd85`:** перевело `v1_classic` Акта I из `TIMEOUT` в `VICTORY` и увеличило `allyRescues` в эвакуации на `+16.5% / +17.3%`.

---

## 6. Ограничения достоверности (честное разделение уровней)

- **`L1_STATIC` / `L2_MOCK_LUA`:** PASS (`test_r8_evacuation.py` `3 passed`, `test_trace_directory.py` `1 passed`, `isolation_no_main_game_edits` `1 passed`, `git diff --check` `exit 0`, `0` runtime errors во всех R8-экспериментах).
- **`L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST`:** **NOT_RUN**. Результаты LuaJIT-симуляции **не** заменяют проверку в реальном движке Source 2 (отсутствуют C++ NavMesh, реальные VPK KV, частицы/модели/звуки, Panorama UI; `brewmaster_primal_split` и `batrider_flaming_lasso` остаются `SIMPL_PLACEHOLDER`).
- Модульная база R8 (`origin/chore/design-r8-dec30` @ `1b71cd8`) ещё не загружена в локальные клоны `lab`/`qa`.

---

## 7. Предложения для дальнейших исследований

1. После `git fetch` ветки `origin/chore/design-r8-dec30` (`1b71cd8`) — провести дельта-сверку Акта I и эвакуации против новых модульных спецификаций R8.
2. Добавить в `rest_economy_driver.lua` целевые покупки активных предметов мобильности/выживания (`Phase Boots`, `Force Staff`, `Blink`) и сравнить влияние на выживаемость в эвакуации.
3. Обучить `r8_boss_v2` с реалистичной экипировкой Актов I–III (по профилям актов) и сбросом `best_eval_score` при смене eval-сценариев.
4. Подключить `pudge_meat_hook` / `wc_reverse_hook` для спасения прицепленных союзников в `tryEvacAbilityOrItem` (`ACT1-SIM-02`).
