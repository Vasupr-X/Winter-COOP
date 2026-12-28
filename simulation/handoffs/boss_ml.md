# Индивидуальное резюме агента — Track P2-F1 (`boss_ml.md`)

- **Роль:** Per-Boss BossAI Package 9 Retraining Engineer (Track P2-F1)
- **Дата:** 2026-12-28
- **Статус:** Завершено (ожидает интеграции и коммита Координатором; коммит НЕ выполнялся)

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Задача:** Устранить деградацию гибридной тактической политики BossAI на `enigma` (`-0.0493`) и `razor` (`-0.0514, t=-7.08`) на `v2_core`, выявленную в Stage 9 и Package 9 zero-shot benchmark, путём:
  1. Обратно-совместимого расширения [`simulation/lua/boss_tactics_bridge.lua`](../lua/boss_tactics_bridge.lua) до **28-D `obsV2`** с сохранением 100% совместимости с замороженной 16-D v1 политикой (`exported_boss_tactics_policy.lua`).
  2. Устранения слепого 1 Hz `MoveToTargetToAttack`-перехвата на `enigma`/`razor` (строго в режиме `obsVersion == 2`, без изменения поведения v1 legacy для Stage 9 QA) и защиты фаз/кастов/каналов/recovery/Static Link/Black Hole.
  3. Обучения 28-D политики на **всех 3 боссах (`ogre_duo`, `enigma`, `razor`) × обоих пресетах (`v2_core`, `v4_control_burst`)** под правилами Package 9 (§3/§3.1 иммунитет боссов к CC и замедлениям) с minimax/non-regression отбором чекпойнта.
  4. Экспорта pure-Lua политики `exported_boss_tactics_pkg9_v1.lua` (0 запрещённых зависимостей), проверки паритета PyTorch ↔ LuaJIT (`<1e-5`, 100% argmax) и closed-loop паритета (`0.0`).
  5. Непересекающейся парной оценки на невидимых сидах (`9601..9608`, 48 эпизодов/политику × 3 политики = 144 эпизода) и проверки прохождения `test_stage9_pudge_junior_boss_tactics_and_continuity_sweep`.
- **Критерии завершения:** Все выполнены на уровне `L2_MOCK_LUA`. `L3`/`L4` не запускались.

## 2. Использованные документы базы знаний (с точными путями и версиями)
- `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md` (commit `ca0fed4457ce618a1d5a9a496fb282deda1ea335`, §6 Suite 4 — корневая причина деградации `enigma` и `razor`).
- `simulation/docs/LAB_HANDOFF_REGULATION.md` (§14 — структура индивидуального резюме).
- `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/enigma.lua` (`encState.enigmaState`: `eidolons`, `merging`, `activeHoles`).
- `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/razor.lua` (`encState.razorState`: `generators`, `recoveryActive`, `activeLinks`, `plasmaCasts`).
- `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/ogre_duo.lua` (`state.ogreCtx`: `bruteEnraged`, `mageSolo`, `healBeam`).
- `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/boss_immunity.lua` (слои 1–3 CC-иммунитета).
- `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/ai/boss_ai.lua` (контракт `BossAI:selectAttack`).
- `simulation/lua/wc_runtime.lua` (пресеты `v2_core`, `v4_control_burst`, `densityMode="pkg9"`).
- `simulation/python/train_boss_tactics_ppo.py` (эталон Stage 9 v1, НЕ изменялся).

## 3. Выполненная и незавершённая работа
### Выполнено
- Расширен `simulation/lua/boss_tactics_bridge.lua` (`OBS_DIM=16`, `OBS_DIM_V2=28`, автовыбор `obsVersion=2` при `policy.OBS_DIM == 28` или `opts.obsVersion == 2`, откат к `v1` для 16-D).
- Добавлен stack-safe наблюдатель `BossImmunity.filterModifierGained` + `Bridge:checkBossCcLeaks()` (не ломает внешнюю обёртку `eval_pkg9_zeroshot.lua`).
- Реализован `simulation/python/train_boss_tactics_pkg9.py` (3 итерации диагностики/обучения; финальная модель — Iteration 3 Group-DRO Paired-Counterfactual Policy Optimization).
- Экспортирована чистая Lua-политика `simulation/lua/exported_boss_tactics_pkg9_v1.lua`, сохранён чекпойнт `simulation/artifacts/generations/boss_tactics_pkg9_v1.pt` и отчёт `simulation/artifacts/boss_tactics_pkg9_report.json`.
- Подтверждён проход Stage 9 регрессии (`test_stage9_pudge_junior_boss_tactics_and_continuity_sweep`, OK).
### Не завершено / вне allowlist
- Расширение на остальных 4 регулярных боссов (`treant`, `elder_titan`, `ancient_apparition`, `jakiro`) — сейчас поддерживаются через `other` one-hot (`obs[20]=1.0`), обучение велось строго на `ogre_duo`, `enigma`, `razor`.
- Повторная проверка в `eval_pkg9_zeroshot.lua` с новой политикой (файл вне allowlist) и интеграционный коммит (владеет Координатор).
- `L3_ENGINE_TECH` и `L4_AUTHOR_PLAYTEST` не запускались.

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **Base HEAD SHA:** `ca0fed4457ce618a1d5a9a496fb282deda1ea335` (`ca0fed4`)
- **Замороженный тег контроля:** `sim-lab/pkg8c-baseline-stage9` (файлы `exported_boss_tactics_policy.lua`, `boss_tactics_report.json` НЕ изменялись).

## 5. Изменённые файлы и назначение изменений; незафиксированные изменения
Все изменения строго в allowlist Track P2-F1 (не закоммичены, ждут Координатора):
1. `simulation/lua/boss_tactics_bridge.lua` — `OBS_DIM_V2=28`, автопереключение v1/v2, mechanic-safe v2 актуация (без слепого 1 Hz `MoveToTargetToAttack` на `enigma`/`razor`, cooldown-ограничения на `MoveToPosition` для `ogre_duo` и `selectTarget`/`selectUnitBehavior`), stack-safe трекер `ccBlockedRecent` и `checkBossCcLeaks()`, расширение опций `runWorker()` (`act`, `density_mode`, `order_cadence`, `use_bridge_scripted`, `obs_version`).
2. `simulation/python/train_boss_tactics_pkg9.py` — новый тренер/экспортёр/оценщик (paired counterfactual collection + Group-DRO 28-D Tanh MLP + minimax selection + parity + inference benchmark + 144-ep unseen eval).
3. `simulation/lua/exported_boss_tactics_pkg9_v1.lua` — новая pure-Lua 5.1/LuaJIT политика (`M.OBS_DIM=28`, `M.OBS_VERSION=2`, `M.ACT_DIM=5`, `M.HIDDEN={64,64}`).
4. `simulation/artifacts/generations/boss_tactics_pkg9_v1.pt` — PyTorch чекпойнт финальной модели.
5. `simulation/artifacts/boss_tactics_pkg9_report.json` — полный JSON-отчёт (проверен на strict finiteness).
6. `simulation/handoffs/boss_ml.md` — данное резюме.

## 6. Принятые технические решения и их обоснование
- **28-D вектор наблюдений (`obsV2`):**
  - `1..16`: точные прежние 16-D признаки (0 изменений формул).
  - `17..20`: one-hot босса (`ogre_duo`, `enigma`, `razor`, `other`).
  - `21`: `partner_alive_hp` (мин. HP пары при `aliveBosses >= 2` в `ogre_duo`, иначе `0.0`).
  - `22`: `live_generators_norm` (`liveGens / 7.0`, clamp `[0.0, 1.2]`).
  - `23`: `live_eidolons_norm` (`liveEidolons / 12.0`, clamp `[0.0, 1.2]`).
  - `24`: `boss_phase_or_recovery` (`1.0` при Razor recovery/links/plasma, Enigma merge/BH, Ogre enrage/solo/healBeam).
  - `25`: `boss_busy_or_channeling` (`1.0` при `isBossBusyOrCasting`).
  - `26`: `team_ranged_ratio` (`rangedAlive / aliveHeroes`).
  - `27`: `team_melee_count_norm` (`(aliveHeroes - rangedAlive) / 4.0`).
  - `28`: `hero_cc_blocked_recent_norm` (`#ccBlockedInLast1.5s / 5.0`, clamp `[0.0, 1.0]`).
- **Mechanic-safe v2 актуация (строго при `obsVersion == 2`):**
  - Полностью убран слепой 1 Hz `MoveToTargetToAttack` на не-`wcDuo` боссах (`enigma`, `razor`); управление идёт только через безопасные хуки `bossAI.selectAttack` и `dir.selectTarget` (с 1.0s кэшем цели) и `dir.selectUnitBehavior` (2.0s cooldown), заблокированные при `_isBossMechanicSafe == false`.
  - Для `ogre_duo` (`wcDuo`) сохранён `MoveToPosition` с 1.5s cooldown и блокировкой во время `healBeam` (`ogre_frostmage`) и `isBossBusyOrCasting`.
- **Инварианты геймдизайна сохранены:** статы, HP, урон, КД, телеграфы и окна контригры боссов не изменяются; награда остаётся исходной `0.35 / 0.25 / 0.25 / 0.15`.
- **Выбор алгоритма (Iteration 3):** Group-DRO оптимизация по точным парным контрфактуальным преимуществам `A(s_t, a) = G(a) - G(DEFER_BOSS_AI)` с консервативным порогом `defer_margin=0.010` (выбран на val-сидах `8201..8204`), что обеспечило чистое разделение пресетов (`v2_core` vs `v4_control_burst`) и автоматический `DEFER` на `razor/v2_core` (`97.8%`).

## 7. Особенности и ограничения движка Source 2 / LuaJIT
- `BossImmunity.filterModifierGained` оборачивается stack-safe: при `detach()` восстановление выполняется только если `BI.filterModifierGained == self._wrappedFilterMod`, что предотвращает конфликт с `eval_pkg9_zeroshot.lua`.
- В `wc_runtime.lua` для `v4_control_burst` (`chen`, `earth_spirit`, `templar_assassin`, `faceless_void`) `isRangedHero()` опирается на `Script_GetAttackRange() >= 300`, что давало `team_ranged_ratio = 0.75` в smoke-тесте (причина — текущий mock range юнитов в `s2_adapter.lua`, не менялся).
- Экспортированный файл `exported_boss_tactics_pkg9_v1.lua` не содержит `ffi`, `io`, `os`, `debug`, `package`, `require`, `load*`, `getfenv`, `setfenv`, `coroutine`, `popen` и использует переиспользуемые scratch-таблицы (`0` динамических аллокаций на вызов). Скорость: **`12.72 µs/вызов`** на LuaJIT.

## 8. Неудачные / промежуточные эксперименты и причины; дефекты
- **Диагностический тест константных действий (144 эп., сиды `9301..9304`):** доказал, что одно лишь отключение 1 Hz `MoveToTargetToAttack` переворачивает `enigma/v2_core` с `-0.0781` (`o=46`) на `+0.0274` (`a1`, `o=0`) и `razor/v2_core` с `-0.0613` (`o=24`) на `+0.0082` (`a0`, `o=0`).
- **Iteration 1 (1s PPO, `seed=909`, 36 updates, selected `upd=8`):** энтропия застряла на `1.40–1.59` (из-за `ent_coef=0.020->0.003` и 1 Hz случайных переключений в 12s окне энтропии). На unseen `9601..9608`: `pkg9=0.6530` (`+0.0279` vs base, `36/48` побед; `+0.0112` vs `pkg8c`), но `razor/v2_core` остался `-0.0069` и `enigma/v4_control_burst` лишь `+0.0310` (`-0.0592` vs `pkg8c`). Кроме того, упала финальная строка `print` (`KeyError: 'n'`, исправлено).
- **Iteration 2 (Macro-step `k=5` PPO, `seed=912`, 24 updates, selected `upd=4`):** слишком высокий `lr=4e-3` преждевременно обрушил энтропию (`1.60 -> 0.74`) и защёлкнул одинаковые действия для обоих пресетов (`SPLIT_TEAM_ZONE` на обоих `enigma`, `LOW_HP_SAFE` на обоих `razor`, `DEFER 93%` на обоих `ogre_duo`). На unseen `9601..9608`: `pkg9=0.6403` (`+0.0163` vs base, `-0.0032` vs `pkg8c`; регрессии `enigma/v2_core -0.0517`, `razor/v2_core -0.0218`). Отклонён.
- **Iteration 3 (принятая модель — Group-DRO Paired-CF, `seed=915`):** полностью устранила шум кредита и коллапс пресетов.
- **Замечание по честности отбора:** даже у принятой модели на 4 val-сидах `8201..8204` флаг `strict feasible` (`worst_cell >= -0.002`) был `False` из-за `ogre_duo/v2_core = -0.0139` на 4 сидах (`selection_mode = BEST_MINIMAX_OBJECTIVE_NO_STRICT_FEASIBLE`), но на 8 независимых unseen-сидах `9601..9608` **все 6/6 ячеек показали строго положительный 95% CI > 0 vs baseline (`47/48` побед)**.
- **Замечание по `Group-DRO` весам и мёртвым действиям:** на последнем шаге оптимизации `razor/v2_core` получил вес `0.9761` (что и обеспечило `97.8% DEFER` на этой ячейке). Действия `SPLIT_TEAM_ZONE` и `PRESSURE_LOW_HP_SAFE` получили долю `0.0%` в итоговом unseen прогоне (строго доминировались `FOCUS_BACKLINE_RANGED 53.1%`, `DEFER_BOSS_AI 37.5%`, `PRESSURE_NEAREST 9.3%`).
- **Побочное наблюдение по `boss_cc_blocked`:** в JSON `summarize_metrics` поле `boss_cc_blocked` на уровне сводки перезаписывает словарь `{mean,std,se}` суммарным `int` по группе; значения точны, но это стоит помнить при парсинге.

## 9. Версия обученной модели, конфигурация, награды, сиды
- **Файл модели:** `simulation/artifacts/generations/boss_tactics_pkg9_v1.pt` + `simulation/lua/exported_boss_tactics_pkg9_v1.lua`
- **Base Game SHA:** `ca0fed4457ce618a1d5a9a496fb282deda1ea335`
- **Алгоритм:** `GROUP_DRO_PAIRED_CF_BOSS_TACTICS_PKG9` (`28 -> 64 [Tanh] -> 64 [Tanh] -> 5`, AdamW `lr=4e-3`, `wd=1e-4`, 500 epochs, `defer_margin=0.010`, выбран среди `[0.000, 0.005, 0.010]`)
- **Параметры среды:** `density_mode="pkg9"`, `act=1` (`ogre_duo`) / `act=2` (`enigma`, `razor`), `gift_mode="all4"`, `order_cadence=0.2`, `use_bridge_scripted=True`, `hero_strategy="balanced"`, `max_steps=45`, `decision_dt=1.0`.
- **Функция наград:** без изменений (`target_pressure_spread=0.35`, `telegraph_engagement_quality=0.25`, `sustained_combat_tempo=0.25`, `fair_danger_close_call=0.15`).
- **Разделение сидов (строго непересекающиеся):**
  - Train: `2001..2008` (8 × 3 × 2 × 5 = `240` эпизодов, `10,764` 28-D сэмплов)
  - Val: `8201..8204` (4 × 3 × 2 = `24` эпизода)
  - Unseen Test: `9601..9608` (8 × 3 × 2 × 3 политики = `144` эпизода)
  - (Stage 9 использовал `7050..7114`, Pkg9 zero-shot — `9301..9306`.)

## 10. Результаты экспериментов и честная интерпретация (unseen `9601..9608`, `n=48`/политику)

### Сводка по всем 48 парным эпизодам
- `baseline`: `0.6244` | `pkg8c_hybrid_16d`: `0.6409` | **`pkg9_hybrid_28d`: `0.6679`**
- `pkg9 - baseline`: **`+0.0436 [+0.0351, +0.0521]` (`t=+10.31`, `47/48` побед)**
- `pkg9 - pkg8c`: **`+0.0271 [+0.0154, +0.0387]` (`t=+4.68`, `34/48` побед)**
- `target_pressure_spread`: `0.5667` → `0.6629` | `hero_deaths`: `0.3125` → `0.2500` | `telegraph_Q`: `0.4105` → `0.4521` | `boss_hp_rem`: `0.4708` → `0.3874`.
- Исходы: `baseline` (`1` heroes_win / `47` horizon), `pkg8c` (`0 / 48`), `pkg9` (`2 / 46`).

### По пресетам (`n=24`/ячейку)
| Пресет | `base` | `pkg8c_16d` | `pkg9_28d` | `pkg9 - base` [95% CI] (`t`) | `pkg9 - pkg8c` [95% CI] (`t`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **`v2_core`** | 0.6884 | 0.6655 | **0.7230** | **`+0.0346`** `[+0.0233, +0.0459]` (`+6.35`) | **`+0.0575`** `[+0.0453, +0.0697]` (`+9.75`) |
| **`v4_control_burst`** | 0.5603 | **0.6162** | 0.6129 | **`+0.0525`** `[+0.0401, +0.0650]` (`+8.71`) | `-0.0034` `[-0.0129, +0.0062]` (`-0.73`) |

### По боссам (`n=16`/босса)
| Босс | `base` | `pkg8c_16d` | `pkg9_28d` | `pkg9 - base` [95% CI] (`t`, wins) | `pkg9 - pkg8c` [95% CI] (`t`) | Вердикт |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`ogre_duo`** | 0.6494 | 0.6479 | **0.6771** | **`+0.0277`** `[+0.0213, +0.0341]` (`+9.23`, `16/16`) | **`+0.0292`** `[+0.0191, +0.0394]` (`+6.13`) | `IMPROVED_OVER_BASELINE` |
| **`enigma`** | 0.5857 | 0.6269 | **0.6479** | **`+0.0622`** `[+0.0438, +0.0806]` (`+7.20`, `15/16`) | `+0.0209` `[-0.0065, +0.0484]` (`+1.63`) | `IMPROVED_OVER_BASELINE` |
| **`razor`** | 0.6380 | 0.6479 | **0.6788** | **`+0.0408`** `[+0.0267, +0.0550]` (`+6.15`, `16/16`) | **`+0.0310`** `[+0.0075, +0.0545]` (`+2.81`) | `IMPROVED_OVER_BASELINE` |

### По всем 6 ячейкам `(босс, пресет)` (`n=8`/ячейку)
| Ячейка | `base` | `pkg8c` | `pkg9` | `pkg9-base` [95% CI] | `pkg9-pkg8c` | `ord 8c→9` | `sw` | `mblk` | `dth b→8c→9` | Действия `pkg9` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `ogre_duo/v2_core` | 0.6974 | 0.6918 | **0.7294** | `+0.0320` `[+0.0194,+0.0445]` | `+0.0376` | `5.4→4.2` | 0.0 | 18.8 | `0.00→0.00→0.00` | `DEFER 71.1%`, `BACKLINE 28.9%` |
| `ogre_duo/v4_control_burst` | 0.6014 | 0.6039 | **0.6248** | `+0.0235` `[+0.0179,+0.0290]` | `+0.0209` | `7.0→10.8` | 0.0 | 74.2 | `0.00→0.00→0.00` | `BACKLINE 100.0%` |
| `enigma/v2_core` | 0.6574 | 0.6496 | **0.7129** | `+0.0555` `[+0.0268,+0.0842]` | `+0.0633` | `44.6→0.0` | 7.9 | 101.1 | `0.50→1.12→1.38` | `NEAR 56.6%`, `BACKLINE 24.8%`, `DEFER 18.6%` |
| `enigma/v4_control_burst` | 0.5140 | **0.6043** | 0.5829 | `+0.0688` `[+0.0390,+0.0987]` | `-0.0214` | `46.1→0.0` | 13.8 | 138.2 | `1.12→0.00→0.00` | `BACKLINE 100.0%` |
| `razor/v2_core` | 0.7105 | 0.6552 | **0.7268** | `+0.0163` `[+0.0106,+0.0221]` | `+0.0716` | `26.1→0.0` | 1.0 | 0.0 | `0.25→1.50→0.12` | **`DEFER 97.8%`**, `BACKLINE 2.2%` |
| `razor/v4_control_burst` | 0.5656 | **0.6405** | 0.6309 | `+0.0653` `[+0.0572,+0.0734]` | `-0.0096` | `23.9→0.0` | 2.4 | 37.1 | `0.00→0.00→0.00` | `BACKLINE 62.5%`, `DEFER 37.5%` |

### Честная интерпретация компромиссов
- На **`v2_core`**, где `pkg8c` ломал `enigma` и `razor`, новая политика полностью устранила регрессии, довела `non_cast_orders` на `enigma`/`razor` до **`0.0`**, снизила смертность на `razor/v2_core` с **`1.50` → `0.12`** (ниже baseline `0.25`!) и дала **`+0.0575` (`t=+9.75`)** относительно `pkg8c`.
- На **`enigma/v4_control_burst` (`-0.0214` vs `pkg8c`)** и **`razor/v4_control_burst` (`-0.0096` vs `pkg8c`)** старая `pkg8c` чуть выше исключительно за счёт агрессивного слепого 1 Hz `MoveToTargetToAttack` (`46.1 / 23.9` приказов/эп.), который нарушает безопасность механик. Без единого слепого приказа `pkg9` всё равно даёт `+0.0688` и `+0.0653` над baseline.
- На **`enigma/v2_core`** средняя смертность героев выросла (`0.50` base → `1.12` pkg8c → `1.38` pkg9), при этом средний HP босса упал (`0.16 → 0.06`, бой стал динамичнее и ближе к развязке). На уровне `L4` владелец должен оценить субъективную честность давления Enigma.

### Строгие инварианты (все 144 unseen эпизода + train/val)
- `boss_hp_damage_cd_telegraph_modified = false`
- `telegraph_violations_total = 0`
- `mutated_boss_stats_total = 0`
- `boss_cc_blocked = 3877` (base) / `3313` (pkg8c) / `4031` (pkg9), **`boss_cc_leaks_total = 0`**
- `runtime_errors_total = 0`

## 11. Расположение моделей, логов и артефактов
- Чекпойнт PyTorch: `simulation/artifacts/generations/boss_tactics_pkg9_v1.pt`
- Pure-Lua модуль: `simulation/lua/exported_boss_tactics_pkg9_v1.lua`
- JSON-отчёт: `simulation/artifacts/boss_tactics_pkg9_report.json`
- Скрипт обучения/оценки: `simulation/python/train_boss_tactics_pkg9.py`
- Мост: `simulation/lua/boss_tactics_bridge.lua`
- Логи фоновых запусков (локально на машине): Iteration 1 (`task-71.log`), Iteration 2 (`task-85.log`), Iteration 3 (`task-91.log`).

## 12. Результаты независимых ревью и расхождения симуляция ↔ игра
- Независимое ревью (`wc-reviewer` / cross-family) для `pkg9_v1` **ещё не запускалось**.
- Известные расхождения `L2` vs `L3/L4`: в `s2_adapter.lua` нет реального Source 2 pathfinding/hull-радиусов, а также `v4_control_burst` даёт `ranged_ratio = 0.75` в текущем адаптере (требуется перепроверка на реальном движке). Горизонт 45s недостаточен для полного убийства босса в большинстве эпизодов (`horizon = 46/48` у `pkg9`).

## 13. Раздельные результаты L1 / L2 / L3 / L4
- **`L1_STATIC`:** запускается через `tools/run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation` (см. финальное сообщение Координатору).
- **`L2_MOCK_LUA`:** **PASS** — smoke-тест v1/v2 `boss_tactics_bridge.lua`, export parity (`300/300`, `max_abs_diff = 1.4305e-06`, `0` forbidden tokens, `12.72 µs/call`), closed-loop parity по всем 3 боссам (`0.0` diff, exact trace match), `144/144` unseen парных эпизодов (`0` ошибок/нарушений/CC-утечек), `test_stage9_pudge_junior_boss_tactics_and_continuity_sweep` (`OK`, `0.076s`).
- **`L3_ENGINE_TECH`:** **NOT_RUN** (не проверены реальные CP/анимации/NavMesh/поведение `boss_tactics_bridge` в Source 2).
- **`L4_AUTHOR_PLAYTEST`:** **NOT_RUN** (оценка владельца в живой игре не проводилась).

## 14. Конкретная точка продолжения и команды воспроизведения
1. Координатор: закоммитить 6 файлов allowlist, запустить независимое ревью и включить `exported_boss_tactics_pkg9_v1.lua` в общий Package 9 benchmark (против `v1_classic`, `v3_magic_summon`, `v5_skirmish`!).
2. Воспроизведение обучения и оценки:
   ```powershell
   cd E:\Projects\tempdoner\.worktrees\wc-simulation
   & 'simulation\.venv\Scripts\python.exe' simulation\python\train_boss_tactics_pkg9.py --seed 915 --envs 4
   ```
3. Проверка Stage 9 регрессии:
   ```powershell
   & 'simulation\.venv\Scripts\python.exe' -m unittest discover -s simulation/python/tests -p "test_sim_lab.py" -k test_stage9_pudge_junior_boss_tactics_and_continuity_sweep -v
   ```
4. Следующий шаг (Wave 4, при необходимости): расширить `obsV2` / обучение на оставшихся 4 боссов (`treant`, `elder_titan`, `aa`, `jakiro`) и на все 5 пресетов героев (`v1..v5`) + обученный Hero Gen-4.

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Блокеров нет.**
- **Риски:** (1) политика обучалась на `v2_core` и `v4_control_burst` против `balanced` scripted-героев — генерализация на `v1/v3/v5` и обученный `hero_pkg9_v1.lua` требует отдельного прогона перед переносом в игру; (2) на `enigma/v2_core` смертность героев `1.38` vs `0.50` у baseline (проверить субъективную честность в L4); (3) для переноса в основной аддон потребуется отдельный порт `boss_tactics_bridge` без dev-зависимостей (решение владельца, сейчас не входит в игру).
