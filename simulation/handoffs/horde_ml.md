# Simulation Lab Individual Handoff — HordeAI Package 9 Retraining & 9-Encounter Individuality (`horde_ml.md`)

*(Formatted strictly per `simulation/docs/LAB_HANDOFF_REGULATION.md` §3 — 15 mandatory sections. Zero secrets/tokens.)*

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Track P2-F2 — HordeAI Package 9 Retraining & 9-Encounter Individuality Engineer (`horde_ml`).
- **Задача:** Устранить насыщение наблюдений (`obs[20]`), вырождение действий и потерю межэнкаунтерной индивидуальности замороженных моделей Package 8c (`gen1/gen2/gen3`) в плотности Package 9 (`50–110+` юнитов, акты I–III), **не ломая** обратную совместимость legacy 28-D и **не перезаписывая** замороженные артефакты Package 8c.
- **Критерии завершения:**
  - [x] Обратно-совместимый 32-D `obsV2` + масштабированная награда `rewardVersion=2` в `simulation/lua/horde_policy_bridge.lua` (legacy 28-D bit-exact).
  - [x] Выделенный worker `simulation/lua/horde_pkg9_worker.lua` (`rl_worker.lua` не тронут).
  - [x] MAPPO trainer + анти-коллапс регуляризация + pure-Lua 32-D exporter + paired eval `simulation/python/train_horde_pkg9.py`.
  - [x] Обученный чекпоинт `simulation/artifacts/generations/horde_pkg9_v1.pt` и pure-Lua модуль `simulation/lua/exported_horde_policy_pkg9_v1.lua` (`M.OBS_DIM = 32`, `M.ACT_DIM = 9`, zero forbidden deps).
  - [x] Численный паритет (`max_abs_diff = 1.161e-06 < 1e-5`, `200/200` argmax) и точный `step_sync` паритет (`3/3` кейса, `hash_match=true`, `reward_diff=0.0`).
  - [x] Слепой парный бенчмарк (`13001..13003`, 5 политик × 9 энкаунтеров × 3 seed = `135` эпизодов, `0` runtime errors) в `simulation/artifacts/horde_pkg9_report.json` — **10/10 unseen gates**.
  - [x] Все 3 legacy-теста (`test_lua_policy_export_parity_and_execution`, `test_stage7_gen3_economy_blueprint_and_showcase`, `test_deterministic_replay_baseline_and_lua_policy`) пройдены (`3/3 ok`).
  - [x] Данное индивидуальное резюме `simulation/handoffs/horde_ml.md`.

## 2. Использованные документы базы знаний
- `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md` (§3 — HordeAI 2×2 density shock, collapse audit, `obs[20]` saturation diagnosis, `meepo.lua:221` Defect #1).
- `simulation/handoffs/ml_training.md` (шаблон §14, методология act-стратификации и seed-гигиены).
- `simulation/python/train_horde_mappo.py`, `simulation/python/train_horde_gen3.py`, `simulation/python/export_policy_lua.py`, `simulation/python/benchmark_pkg8c_on_pkg9.py` (read-only).
- Исходники (read-only): `winter/ai/horde_ai.lua` (`inferRole`), `winter/encounters/density_cfg.lua`, `winter/encounters/world_state.lua`, `winter/encounters/registry.lua`, `simulation/lua/wc_runtime.lua`, `simulation/lua/eval_pkg9_zeroshot.lua`.

## 3. Выполненная и незавершённая работа
- **Выполнено:**
  - Проведён probe-аудит 9 энкаунтеров в плотности Package 9: `nearbyAllies900` достигал `29–119` (среднее `16.3–51.9`), `alliesWithin220` — `2.8–11.9` (пик `58`), доля кадров в радиусе геройских хазардов — `2.0%–53.2%` (`bears=53.2%`, `meepo=44.4%`, `winged=32.4%`, `trolls=24.7%`), `ranged_caster` фракция: `ghost=0.99`, `wolf=0.39`, `winged=0.32`, `trolls=0.31`, остальные `0.00`.
  - Реализован `obsV2` (32-D) с автодетектом `pol.OBS_DIM == 32` в `horde_policy_bridge.lua`:
    - `obs[20]`: `clamp(log(1 + nearbyAllies900) / log(1 + max(40, liveCap)), 0, 1)`.
    - `obs[14]`, `obs[19]` (`attackersByHero`): делитель `max(6, liveCap * 0.25)` в v2.
    - `obs[23]` (`woundedCount`): делитель `max(6, liveCap * 0.20)` в v2.
    - `global_obs[3]` (`aliveEnemies`): делитель `max(16, liveCap)` в v2.
    - `obs[1..5]`: роль `ranged_stand` (`ghost`/`wraith`) в v2 отображается в `ranged` (idx 2) вместо fallback `melee` (idx 1), и `ROLE_BAND_V2.ranged_stand = {280, 440, 600}`.
    - `obs[29]`: `live_density_ratio = clamp(liveEnemies / max(1, liveCap), 0, 1.5)`.
    - `obs[30]`: `encounter_archetype_swarm` (`1.0`: `wolf/meepo/forest`; `0.5`: `ghost/trolls`; `0.0`: `bears/stone/winged/mechanical`).
    - `obs[31]`: `encounter_archetype_ranged_caster` (доля `ranged`/`ranged_stand`/`caster` в живой волне).
    - `obs[32]`: `local_congestion_ratio = clamp(alliesWithin220 / 8.0, 0, 1.0)`.
  - Добавлена плотностно-масштабированная награда `rewardVersion = 2` (плавный штраф `localCongestion` + стек `<65u`, бонус `FLANK_L/R` при скученности, `idealPerHero = max(4, liveEnemies / aliveHeroes)`, явный бонус/штраф `EVADE_HAZARD_SAFE` при `hazardProx >= 0.30` vs `<0.05`, бонус `SUPPORT_CLUSTER` для `support`/раненых союзников), причём метрики `mean_reward_v1` и `mean_reward_v2` всегда считаются **одинаково для всех политик** для честного apples-to-apples сравнения.
  - Создан `horde_pkg9_worker.lua` (без изменений `rl_worker.lua`).
  - Обучена и экспортирована политика `exported_horde_policy_pkg9_v1.lua` (24 обновления × 9 энкаунтеров, CTDE MAPPO `32->64->64->9`, адаптивная энтропия `0.028..0.055`, `marg_ent_coef=0.08`, штраф `p_marg > 0.38`, `lr_sym_coef=0.45`, hinge-capped `enc_jsd` `max=0.20 nats, coef=0.06`).
- **Не выполнено / вне allowlist (передаётся в следующие треки):**
  - Исправление `winter/encounters/meepo.lua:221` (обход `liveCap=120`, фактический пик `176`).
  - Дообучение `pkg9_v2` после фикса `meepo.lua:221` (с особым вниманием к `meepo`, `trolls` и балансу `clumping_rate` / `hero_deaths`).

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **Базовый HEAD:** `ca0fed4`
- **Коммит НЕ выполнялся** (по инструкции Координатора).

## 5. Изменённые файлы и назначение (строго 7/7 из allowlist)
1. `simulation/lua/horde_policy_bridge.lua` — обратно-совместимый `obsV2` (32-D), `rewardVersion=2`, автодетект `OBS_DIM`, сохранение legacy 28-D bit-exact, двойной учёт `mean_reward_v1` / `mean_reward_v2` и `hazard_evade_act_rate`.
2. `simulation/lua/horde_pkg9_worker.lua` — новый выделенный stdio JSON-line worker для обучения/оценки Pkg9 HordeAI (`rl_worker.lua` не тронут).
3. `simulation/python/train_horde_pkg9.py` — новый CTDE MAPPO trainer, hinge-capped anti-collapse регуляризация, pure-Lua 32-D exporter, purity/sandbox/parity/step_sync верификатор и 135-эпизодный слепой парный бенчмарк.
4. `simulation/lua/exported_horde_policy_pkg9_v1.lua` — новый pure-Lua 5.1/LuaJIT модуль (`M.OBS_DIM = 32`, `M.OBS_VERSION = 2`, `M.ACT_DIM = 9`, zero GC, zero forbidden deps).
5. `simulation/artifacts/generations/horde_pkg9_v1.pt` — новый PyTorch чекпоинт (`best@24`).
6. `simulation/artifacts/horde_pkg9_report.json` — полный строго finite JSON-отчёт (`135` raw-эпизодов, парные дельты, 95% Student-t ДИ, матрицы A0..A8, JSD/L1, parity).
7. `simulation/handoffs/horde_ml.md` — данное резюме.

*(Ни один файл из замороженного набора Package 8c, `rl_worker.lua`, `boss_tactics_bridge.lua`, `hero_policy_bridge.lua`, `director_policy_bridge.lua` или `files-mentioned-by-the-user-dota/` не изменён.)*

## 6. Принятые технические решения и обоснование
- **Hinge-capped `enc_jsd` (`clamp(raw_jsd, max=0.20 nats)`):** промежуточный прогон `task-81` с неограниченным `enc_jsd_coef = 0.35` показал перекос: `VAL@04` дал `r1=+0.1677 / r2=+0.3444`, но к `upd 18` неограниченный JSD улетел в `0.946 nats`, просадив `r1` до `+0.1131`. Ограничение сверху (`0.20 nats ≈ 0.29 bits`, `coef=0.06`) отключает градиент дивергенции после достижения осмысленного разделения энкаунтеров и возвращает оптимизацию к боевой награде.
- **Оценка checkpoint строго по greedy `argmax` (`M.act`) через LuaJIT:** ловит коллапс жадной политики, невидимый по стохастической энтропии.
- **Раздельный учёт `mean_reward_v1` и `mean_reward_v2`:** все 5 политик (`baseline`, `gen1..gen3`, `pkg9_v1`) в финальном eval прогнаны с `reward_version=1` при одновременном вычислении `mean_reward_v2` — исключает apples-to-oranges сравнение.
- **Свежие LuaJIT workers в финальном eval и `step_sync` parity:** исключают утечку состояния между эпизодами (включая `meepo`).
- **Соблюдение бюджета CPU:** `workers=3` на обучении, `eval_workers=4` на оценке, `torch.set_num_threads(2)`.

## 7. Особенности и ограничения движка Source 2 / LuaJIT
- `HordeAI.inferRole` в `winter/ai/horde_ai.lua:167` возвращает `"ranged_stand"` для `ghost`/`wraith` и `"melee"` для `forest` `pinecone` (поэтому `obs[31]` у `forest` равен `0.00`, а разделение `forest` обеспечивается через `obs[30] = 1.0` и `local_congestion_ratio`).
- В `meepo` (`cap=120`) фактический `peak_live_enemies` достиг `176` из-за `winter/encounters/meepo.lua:221`. `obs[29]` имеет верхнюю границу `1.5`, поэтому не насыщается (`176/120 = 1.47`).
- LuaJIT CLI не принимает `-` для stdin; использованы временные скрипты в scratch-папке. PowerShell 5.1 требует piping (`$py | python -`) для многострочных Python-однострочников.

## 8. Неудачные эксперименты, дефекты и находки
1. **Прогон `task-81` (отменён на `upd 18/40`):** `enc_jsd_coef=0.35` без потолка + `max_share_pen > 0.28` перерегулировали политику (`jsd → 0.946 nats`, `r1: +0.1677 → +0.1131`). Заменён на hinge-capped `enc_jsd` (`max=0.20 nats, coef=0.06`), `max_share_pen > 0.38`.
2. **Smoke-тест (`task-67`):** поймал `HeroPolicyBridge:setMode invalid controlledBackend: scripted` в `horde_pkg9_worker.lua:267` (исправлено на `"external"`/`"lua_policy"`).
3. **Честные слабые стороны `pkg9_v1`:**
   - `clumping_rate`: `0.641` vs `baseline 0.632` (`+0.0088 [-0.0297, +0.0472]`, `t=+0.47`, **n.s.**) и vs `gen2 0.607` (`+0.0337`, n.s.). `local_congestion` чуть ниже `baseline` (`0.646` vs `0.656`, n.s.).
   - `meepo` (`pk=176`): `r1 = -0.003` vs `baseline +0.041` / `gen3 +0.065` — переизбыток `SUPPORT_CLUSTER=41.1%` при обходе капа `meepo`.
   - `trolls`: `r1 = +0.141` vs `baseline +0.164` / `gen3 +0.210`.
   - `hero_deaths = 2.11` (против `baseline 3.37`, `gen3 2.70`) и `enemy_kills = 61.6` (против `46.1`/`44.8`): активный фланг/уклонение/кластер снижают смертность героев и ускоряют их размены по врагам (проверить ощущаемую сложность на L4!).
   - `COORDINATED_HOLD_STRIKE (A8)` опустился до `0.01%` (зеркальная противоположность `gen3 = 68.40%`).

## 9. Версии моделей, seed и гиперпараметры
- **Модель:** `exported_horde_policy_pkg9_v1.lua` / `horde_pkg9_v1.pt` (`best@24`, `seed=20261228`, `updates=24`, `train_time=24.0s`, `val_time=32.0s`, `eval_time=35.0s`).
- **Гиперпараметры:** `actor 32->64->64->9 Tanh`, `critic 40->64->64->1 Tanh`, `lr 5e-4 -> 1.5e-4`, `gamma=0.90`, `gae_lambda=0.95`, `clip_eps=0.20`, `vf_coef=0.50`, `ppo_epochs=4`, `minibatch=512`, `ent 0.042 (clamp 0.028..0.055, target H=0.68)`, `marg_ent_coef=0.08`, `lr_sym_coef=0.45`, `enc_jsd_coef=0.06 (hinge 0.20 nats)`, `max_share_pen=1.0 (>0.38)`, `max_grad_norm=0.50`.
- **Диверсификация обучения:** 9 энкаунтеров (`A1: wolf/ghost/trolls`, `A2: bears/stone/winged`, `A3: mechanical/meepo/forest`), 5 пресетов (`v1_classic..v5_skirmish`), 4 стратегии, `gift_mode` 50/50 `all4`/`draft`, 85% `pkg9` / 15% `legacy`, оппоненты: `scripted` + `gen2` Lua + `gen3` Lua (full/mixed), `domain_rand=true`.
- **Разделённые seed:** обучение `10000..10215`, валидация `12001`, слепой финальный eval **`13001, 13002, 13003`**, `step_sync` parity `13101..13103`. (Полностью не пересекаются с Pkg8c `5000..6999` и Pkg9 zero-shot `9001..9506`.)

## 10. Результаты экспериментов и честная интерпретация (`n=27` эпизодов/политику, `pkg9`, `v1_classic`, `35.0s`)

### 10.1 Сводка по 5 политикам
| Политика | `r_v1` | `r_v2` | `spr` | `clp` | `cong` | `rol` | `prs` | `hzE` | `hzA` | `stl` | `dth` | `kills` | `H_norm` | Доминанта | `JSD` (bits) | `L1` | `errs` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | +0.0616 | +0.1454 | 0.487 | 0.632 | 0.656 | 0.578 | 0.718 | 0.033 | 0.000 | 0.034 | 3.37 | 46.1 | — | — | — | — | 0 |
| `gen1_pkg8c` | +0.0777 | +0.1655 | 0.498 | 0.631 | 0.652 | 0.597 | 0.733 | 0.028 | 0.006 | 0.045 | 2.93 | 42.3 | 0.196 | A0 `87.69%` | 0.0857 | 0.3622 | 0 |
| `gen2_pkg8c` | +0.0794 | +0.1636 | 0.520 | **0.607** | **0.624** | 0.591 | 0.739 | 0.029 | 0.005 | 0.059 | 2.85 | 46.9 | 0.275 | A0 `80.68%` | 0.0952 | 0.4375 | 0 |
| `gen3_pkg8c` | +0.0854 | +0.1764 | 0.502 | 0.628 | 0.642 | 0.615 | **0.743** | **0.027** | 0.024 | 0.049 | 2.70 | 44.8 | 0.404 | A8 `68.40%` | 0.0466 | 0.3099 | 0 |
| **`pkg9_v1`** | **+0.0993** | **+0.2093** | **0.537** | 0.641 | 0.646 | **0.617** | 0.741 | 0.028 | **0.231** | **0.024** | **2.11** | **61.6** | **0.819** | A1 **`26.36%`** | **0.3971** | **1.1344** | **0** |

### 10.2 Парные дельты (`n=27`, 95% Student-t ДИ)
- **`pkg9_v1 - baseline`:** `r_v1 +0.0377 [+0.0073, +0.0681] (t=+2.55, 17/10)`, `r_v2 +0.0639 [+0.0192, +0.1087] (t=+2.94)`, `spread +0.0508 [+0.0002, +0.1014] (t=+2.07)`, `role_fid +0.0393 [+0.0130, +0.0655] (t=+3.07)`, `stall -0.0106 [-0.0212, +0.0000] (t=-2.05)`, `clump +0.0088 [-0.0297, +0.0472] (t=+0.47, n.s.)`, `hero_deaths -1.2593 [-1.9583, -0.5602] (t=-3.70)`, `enemy_kills +15.52 [+4.04, +27.00] (t=+2.78)`.
- **`pkg9_v1 - gen3_pkg8c`:** `r_v1 +0.0139 [-0.0210, +0.0488] (t=+0.82, 14/13, n.s.)`, `r_v2 +0.0330 [-0.0203, +0.0862] (t=+1.27, n.s.)`, `stall -0.0247 [-0.0389, -0.0104] (t=-3.55, 21/6)`, `hero_deaths -0.5926 [-1.2973, +0.1121] (t=-1.73, n.s.)`, `enemy_kills +16.78 [+7.86, +25.70] (t=+3.87)`.
- **Полное распределение действий `pkg9_v1`:** `A0 ENGAGE=10.00%`, `A1 FLANK_L=26.36%`, `A2 FLANK_R=16.58%`, `A3 SWITCH_ALT=16.07%`, `A4 KITE=21.06%`, `A5 ORBIT=0.94%`, `A6 CLUSTER=7.71%`, `A7 EVADE=1.27%` (`23.1% = 855/3699` при `hazardProx >= 0.30`!), `A8 HOLD_STR=0.01%`.
- **Межэнкаунтерная индивидуальность (36 пар):** `mean_jsd_bits = 0.3971` (min `0.0355` `stone`↔`mechanical`, max `0.9696` `ghost`↔`mechanical`), `mean_l1 = 1.1344` — **8.5× выше Gen-3** (`0.0466` bits).
- **Честный вывод:** `pkg9_v1` полностью устранил коллапс и потерю индивидуальности Package 8c (`H 0.404 → 0.819`, `JSD 0.0466 → 0.3971`, `hzA 0.024 → 0.231`, `FLANK_L/R` двусторонние, `CLUSTER 0 → 7.71%`), статистически значимо побил `baseline` по `r_v1`, `r_v2`, `spread`, `role_fidelity` и `stall`. Над `gen3_pkg8c` преимущество по `r_v1`/`r_v2` положительное, но на `n=27` статистически не значимое (`t=+0.82/+1.27`), а `clumping_rate` остался на уровне `0.641` — это честная зона для `pkg9_v2` после фикса `meepo.lua:221`.

## 11. Расположение артефактов
- `simulation/lua/horde_policy_bridge.lua`
- `simulation/lua/horde_pkg9_worker.lua`
- `simulation/python/train_horde_pkg9.py`
- `simulation/lua/exported_horde_policy_pkg9_v1.lua`
- `simulation/artifacts/generations/horde_pkg9_v1.pt`
- `simulation/artifacts/horde_pkg9_report.json`
- `simulation/handoffs/horde_ml.md`

## 12. Независимые ревью и расхождения с реальной игрой
- Независимое Red-Team ревью на `pkg9_v1` ещё не проводилось.
- **Расхождение / не проверено в реальном Source 2:** поведение 80–120 юнитов с активным `FLANK_LEFT/RIGHT` и `SUPPORT_CLUSTER` на реальном NavMesh, реальный `hull radius`, `turn rate`, FPS, визуальная читаемость и ощущаемая сложность (`hero_deaths 2.11` vs `3.37`).

## 13. Раздельные результаты L1 / L2 / L3 / L4
- **`L1_STATIC`:** будет прогнан валидатором `tools/run_validators.ps1` (результат сообщён Координатору).
- **`L2_MOCK_LUA`:** **PASS** — `3/3` legacy-теста (`test_lua_policy_export_parity_and_execution`, `test_stage7_gen3_economy_blueprint_and_showcase`, `test_deterministic_replay_baseline_and_lua_policy`), `purity_and_sandbox=PASS`, `numerical_parity=PASS (1.161e-06, 200/200)`, `step_sync_trajectory_parity=PASS (3/3, hash_match=true, diff=0.0)`, `135/135` eval-эпизодов с `0` runtime errors, **`10/10` unseen gates**.
- **`L3_ENGINE_TECH`:** **NOT_RUN** (не проверено на реальном движке Source 2).
- **`L4_AUTHOR_PLAYTEST`:** **NOT_RUN**.

## 14. Точка продолжения, следующие действия и команды воспроизведения
1. После фикса `winter/encounters/meepo.lua:221` переобучить `horde_pkg9_v2` (warm-start или с нуля) с усиленной регуляризацией против `SUPPORT_CLUSTER`-перекоса на `meepo`, проверкой более высокого `enc_jsd` без потери `trolls`/`meepo` и кросс-пресетного eval (`v2_core`, `v4_control_burst`).
2. Интегрировать `obsV2` / `exported_horde_policy_pkg9_v1.lua` в реальный рантайм Winter Coop только после независимого ревью и L3/L4-приёмки владельца.
3. **Команды воспроизведения:**
   ```powershell
   cd E:\Projects\tempdoner\.worktrees\wc-simulation
   simulation\.venv\Scripts\python.exe simulation\python\train_horde_pkg9.py --updates 24 --workers 3 --eval-workers 4 --train-time 24.0 --val-time 32.0 --eval-time 35.0 --val-every 3
   simulation\.venv\Scripts\python.exe -m unittest simulation.python.tests.test_sim_lab.TestWinterCoopSimLab.test_lua_policy_export_parity_and_execution simulation.python.tests.test_sim_lab.TestWinterCoopSimLab.test_stage7_gen3_economy_blueprint_and_showcase simulation.python.tests.test_sim_lab.TestWinterCoopSimLab.test_deterministic_replay_baseline_and_lua_policy -v
   ```

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Блокер для `pkg9_v2` на `meepo`:** `winter/encounters/meepo.lua:221` (обход `liveCap=120`, фактический пик `176`).
- **Риск:** снижение `hero_deaths` (`3.37 → 2.11`) при росте `enemy_kills` (`46.1 → 61.6`) вызвано переходом от «тупого зерга» к флангам/уклонению/кластерам — при переносе в основную игру требуется L4-оценка владельца, не стала ли волна ощущаться мягче.
- **Вопрос владельцу:** допустимо ли в Package 9 поведение, где `ghost` (`96.9% KITE`) и тяжёлые волны (`stone`/`mechanical`: `FLANK_L+R 75–88%`, `meepo`: `CLUSTER 41% + SWITCH 28%`, `forest`: `SWITCH 59.5%`) столь резко отличаются по паттерну, и нужно ли поднять вес `r_engagement_cap` / снизить `r_encircle` бонус за фланги, если бои ощущаются легче базовой орды?
