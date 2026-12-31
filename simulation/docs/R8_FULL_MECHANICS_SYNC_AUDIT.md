# Winter Coop R8 — Полная сверка симулируемых механик с базой `6b69b84`

- **Дата:** 2026-12-31
- **Ветка Lab:** `experiment/wc-simulation` (HEAD `ed9c462`, игровая база внутри ветки: `Pkg9-Dec28` `d58e54fd` + патч §§3–5.1)
- **Актуальная игровая ветка основной команды:** `origin/feat/autonomous-dota-testing` @ **`6b69b84`** (`fix R8 audit findings`)
- **Ключевое ограничение синхронизации:** `wc-run` не предоставляет `git merge`, а тест изоляции `isolation_no_main_game_edits` запрещает ручное редактирование `winter/` вне белого списка; для переноса `winter/encounters/walrus.lua` и 30 обновлённых файлов `6b69b84` в `experiment/wc-simulation` требуется авторизованный `git merge 6b69b84` в ветку лаборатории (без слияния обратно в игровую ветку).

---

## 1. Разделение дефектов: Симулятор vs Игровая реализация vs Обученные политики

| Категория | Область | Конкретные факты и доказательства | Статус / Действие |
| :--- | :--- | :--- | :--- |
| **Дефекты симулятора** | `wc_runtime.lua`, `sim_runner.lua`, `s2_adapter.lua` | 1) Заморозка врагов и отсутствие способностей в эвакуации (`ACT1-SIM-01/02/03`) — **ИСПРАВЛЕНО** (`--r8-evac`, 3 раунда ревью `PASS`).<br>2) `item_blade_mail` без `active/cooldown/behavior` в `s2_adapter.lua:1533` — **ИСПРАВЛЕНО** (`a5a3235`, 7/7 активных предметов работают).<br>3) Краш `inferRole` в `sim_runner.lua:499` в Актах II–III — **ИСПРАВЛЕНО** (`bcbaedb`).<br>4) `brewmaster_primal_split` и `batrider_flaming_lasso` остаются `SIMPL_PLACEHOLDER` в `s2_adapter.lua` (не скрыто). | Устранено 3 критических дефекта; 2 прокси честно помечены в матрице достоверности. |
| **Дефекты / изменения игровой реализации (`6b69b84`)** | `winter/` (30 файлов в `6b69b84`) | 1) **Замена Meepo моржограми:** добавлен `winter/encounters/walrus.lua`, обновлён `pack_all.lua` и `check_all_encounters.lua`.<br>2) **Неподвижность Enigma и фиксы боссов:** обновлены `enigma.lua`, `ancient_apparition.lua`, `elder_titan.lua`, `jakiro.lua`, `ogre_duo.lua`, `razor.lua`, `treant.lua`, `titan_modifiers.lua`, `titan_spirit.lua`.<br>3) **Зеркальные копии и финальный босс:** `mirror_copies.lua` (`ae6bce0`), запрет emergency-wipe rescue на финальном боссе (`80cc7bb`), фикс retry (`980c2f9`).<br>4) **Герои и Chen:** `chen.lua`, `faceless_void.lua`, `mages.lua`, `assassin.lua`, `hunter.lua`, `support.lua`, `second_lich.lua`, `second_lycan.lua`, `earth_spirit.lua`, `drow` G3 (`15b1b1f`).<br>5) **Плотность, NPC, зелья:** `density_cfg.lua`, `forest.lua`, `trolls.lua`, `npcs.lua`, `potions.lua`, `waves.lua`. | **Зона основной команды (не правим `winter/` вручную).** Требуется `git merge 6b69b84` в `experiment/wc-simulation` для активации `walrus.lua` и всех фиксов R8 в симуляторе, после чего — повторная сверка `17/17` сценариев. |
| **Недостатки обученных политик** | `exported_hero_policy_*.lua` | 1) `gen2_lua`: коллапс в `EVADE` (45% тиков) на `Ogre Duo` (`r8_ogre_duo_timeout_diagnosis.json`).<br>2) `r8_boss_v1_upd85`: побеждает на Акте I (`v1_classic`), но слаба на соло-боссах Актов II–III без экипировки.<br>3) `r8_multi_v2_upd90`: **`2/2 VICTORY`** на Акте I `--r8-evac` (`v1_classic`, `v4_control_burst`), `+33%` спасений союзников. | **Обучение новых моделей приостановлено** до полного слияния `6b69b84` и подтверждения достоверности обновлённой среды (включая `walrus.lua`). |

---

## 2. Покрытие механик по ключевым направлениям R8

1. **9 семейств противников:** `wolf`, `ghost`, `trolls`, `forest`, `bears`, `mechanical`, `stone`, `winged` + `meepo` (в `6b69b84` заменяется на `walrus.lua` — моржогры). Индивидуальные демо-реплеи всех 9 семейств генерируются в `simulation/artifacts/demos_r8_17/demo_r8_family_*.json`.
2. **8 боссов:** `ogre_duo`, `treant`, `enigma`, `razor`, `jakiro`, `aa`, `et`, `mirror_copies`. Индивидуальные демо-реплеи всех 8 боссов генерируются в `simulation/artifacts/demos_r8_17/demo_r8_boss_*.json`.
3. **Эвакуация (`--r8-evac`):** живые враги и спавн, `nav:clampWalkable` обход плотности, достижимый melee/ranged peel, способности и активные предметы (вкл. `Blade Mail`, `Phase Boots`, `Blink`, `Force Staff`, `Glimmer`, `BKB`, `Shiva`, `Pudge Hook`), тройная проверка `allSafeDetached`.
4. **Экономика, подарки, снежинки и полные 3-актовые забеги:** проверены на двух полных 33-стадийных забегах (`v2_core` и `v1_classic`, 9 живых эвакуаций, `0` ошибок, `VICTORY`).
5. **Ограничения достоверности (`L1`/`L2` ≠ `L3`/`L4`):** результаты LuaJIT-симуляции не подтверждают поведение в реальном движке Source 2; `L3_ENGINE_TECH` и `L4_AUTHOR_PLAYTEST` не запускались.
