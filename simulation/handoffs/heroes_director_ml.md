# Simulation Lab Individual Handoff — Allied Heroes & AI Director Package 9 Retraining (`heroes_director_ml.md`)

*(Formatted strictly per `simulation/docs/LAB_HANDOFF_REGULATION.md` §3 — 15 mandatory sections. Zero secrets/tokens.)*

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Track P2-F3 — Allied Heroes & AI Director Package 9 Retraining Engineer (`heroes_director_ml`).
- **Задача:** Дообучить в среде Package 9 (`densityMode="pkg9"`, `liveCap = 80/100/120`, `overlappingWaves=true`, `maxPendingSpawns=96`) две новые версионные модели без перезаписи замороженных файлов Package 8c:
  - **Part A:** `exported_hero_policy_pkg9_v1.lua` (55-D, 10-D actions, 12-D `pickGift`, warm-start от `heroes_gen3_18hero_id_best.pt`).
  - **Part B:** `exported_director_policy_pkg9_v1.lua` (24-D, 6-D masked actions, warm-start от `director_policy_checkpoint.pt`, на исправленном `director_policy_bridge.lua:219`).
- **Критерии завершения:**
  - [x] `simulation/python/train_heroes_pkg9.py` + `heroes_pkg9_v1.pt` + `exported_hero_policy_pkg9_v1.lua` + `hero_pkg9_report.json` (48 ep × 5 режимов = 240 unseen ep).
  - [x] `simulation/python/train_director_pkg9.py` + `director_pkg9_v1.pt` + `exported_director_policy_pkg9_v1.lua` + `director_pkg9_report.json` (24 ep × 3 политики + py closed-loop check).
  - [x] Численный паритет PyTorch vs LuaJIT (`< 1e-5`, `200/200` argmax) + запрещённые токены/sandbox + `step_sync 0.0` (Heroes) + closed-loop `0.000000` (Director).
  - [x] Регрессионные тесты `test_stage6a_specialized_ai_exports_and_reports` и `test_stage8_determinism_fullstack_and_gen3_heroes` PASS.
  - [x] Настоящее резюме `simulation/handoffs/heroes_director_ml.md`.
  - [x] Строго соблюдён allowlist (9 новых файлов; 0 правок в мостах, воркерах, main game и замороженных моделях Pkg8c).

## 2. Использованные документы базы знаний
- `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md` (разделы по Allied Heroes и AI Director, предписания Wave 3 §8).
- `simulation/docs/LAB_HANDOFF_REGULATION.md` / образец `simulation/handoffs/ml_training.md`.
- Исходные скрипты (read-only): `simulation/python/train_heroes_gen3.py`, `simulation/python/train_director_ppo.py`, `simulation/lua/hero_policy_bridge.lua`, `simulation/lua/director_policy_bridge.lua`, `simulation/lua/eval_pkg9_zeroshot.lua`, `simulation/lua/rl_worker.lua`, `simulation/lua/director_rl_worker.lua`, `winter/encounters/density_cfg.lua`, `winter/boss_immunity.lua:547-562`.

## 3. Выполненная и незавершённая работа
- **Выполнено:**
  - Диагностика провала замороженного Gen-3 Heroes в `pkg9` (обнаружен коллапс в `A0+A7=80–90%`, `A5 KITE=0%`, отсутствие center-pull у `KITE_SAFE_SPACE` в `hero_policy_bridge.lua:2940-2945`, а также нюанс тайминга аудитора Chen в `eval_pkg9_zeroshot.lua:304-330` относительно `boss_immunity.lua:550-553`).
  - **Part B (AI Director Pkg9 v1):** warm-start fine-tune 24 updates × 3 workers × 66 steps на Act I–III (`wolf`, `ghost`, `trolls`, `bears`, `mechanical`, `winged`) + unseen eval на 6 энкаунтерах (включая unseen `stone`) × 4 seed (`16001..16004`).
  - **Part A (Allied Heroes Pkg9 v1):** 3 ограниченные итерации warm-start fine-tune (55-D, Act I + Act II `bears`, все 5 пресетов / 18 героев, оппоненты `baseline` + `exported_horde_policy_gen3.lua`, без награды за сырые касты). Выбран лучший честный результат — Iteration 3 (`best@12`).
- **Не выполнено / вынесено в Wave 4:**
  - Изменение `hero_policy_bridge.lua` (`KITE_SAFE_SPACE` center-pull/wall-avoidance, фильтр не-tameable целей Chen) и `director_policy_bridge.lua` (добавление `live_cap`/плотности в `obs[20]`) — вне allowlist трека P2-F3.
  - Полноценное переобучение Heroes с нуля (`--fresh`) в `pkg9` после фикса `KITE_SAFE_SPACE` и добавления `live_enemies/live_cap` в obs.

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **Базовый HEAD:** `ca0fed4` (включает фикс `director_policy_bridge.lua:219-226` под `activeState.liveCap`/`world.liveCap`)
- **Замороженные исходные чекпоинты (НЕ изменялись):**
  - `simulation/artifacts/generations/heroes_gen3_18hero_id_best.pt` (фактическое имя в репо; в брифе было `heroes_gen3_18hero_best.pt`)
  - `simulation/artifacts/director_policy_checkpoint.pt` (фактическое имя в репо; в брифе было `director_ppo_checkpoint_best.pt`)
- **Коммит НЕ делался** (по указанию Координатора).

## 5. Изменённые файлы и назначение (строго allowlist, 9 новых файлов)
1. `simulation/python/train_heroes_pkg9.py` — MAPPO warm-start trainer 55-D + ephemeral Act I–III worker + reward shaping + verification + 240-ep eval.
2. `simulation/lua/exported_hero_policy_pkg9_v1.lua` — pure-Lua 5.1/LuaJIT экспорт (55-D, 10-D, 12-D `pickGift`, 0 forbidden deps).
3. `simulation/artifacts/generations/heroes_pkg9_v1.pt` — PyTorch чекпоинт (`best@12` Iteration 3).
4. `simulation/artifacts/hero_pkg9_report.json` — полный finite отчёт, CIs, Puck/Chen/BossCC телеметрия, паритет.
5. `simulation/python/train_director_pkg9.py` — PPO warm-start trainer 24-D + ephemeral Act I–III worker + parity + 24-ep eval.
6. `simulation/lua/exported_director_policy_pkg9_v1.lua` — pure-Lua 5.1/LuaJIT экспорт (24-D, 6-D masked, 0 forbidden deps).
7. `simulation/artifacts/generations/director_pkg9_v1.pt` — PyTorch чекпоинт (`best@8`).
8. `simulation/artifacts/director_pkg9_report.json` — полный finite отчёт, CIs, by-scenario, паритет.
9. `simulation/handoffs/heroes_director_ml.md` — настоящее резюме §14.

## 6. Принятые технические решения и обоснование
- **Эфемерные temp-dir LuaJIT воркеры для обучения Act I–III:** `rl_worker.lua` и `director_rl_worker.lua` не пробрасывают `req.act` (всегда `act=1`), поэтому оба новых скрипта создают временный Lua-воркер в `tempfile.TemporaryDirectory()` с `ensureDensityLimits(rt, act, "pkg9")` (идентично `eval_pkg9_zeroshot.lua:144-161`) без редактирования tracked воркеров.
- **Проверка паритета Heroes через НЕМОДИФИЦИРОВАННЫЙ `rl_worker.lua`:** `obs55_equivalence_and_legacy_compat` и `step_sync_parity` гоняются против реального продакшен-воркера (`0.0` diff).
- **Учёт реального `liveCap = 80/100/120` в Director:** `director_policy_bridge.lua:217-226` уже использует `activeState.liveCap -> world.liveCap -> def.cap -> runCfg.cap -> 64`, что подтверждено `cap_violations = 0` на всех эпизодах обучения, валидации и теста.
- **Constrained checkpoint selection (Director):** кандидат принимается как `best` только при `cap_violations==0`, `runtime_errors==0`, `illegal_action_fallbacks==0`, `motif_switches<=8.0`, с максимизацией `drama - 0.12*wipe - max(0, 6.0-dwell)*0.04`.
- **Честная анти-читерская функция награды (Heroes):** `raw_ability_cast_count_reward = 0.0` (учитывается только `r_ability_usage` — реально приземлившийся урон/хил/контроль), бонусы за фактическое увеличение дистанции в толпе (`live_enemies >= 20`, низкое HP или ranged), сохранение HP и помощь лоу-HP союзнику; `update=0` (`gen3`) сохранён как нижняя граница отбора.

## 7. Особенности и ограничения движка Source 2 / LuaJIT
- Runtimes: `C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe` (LuaJIT 2.1.1785598229), `simulation\.venv\Scripts\python.exe` (PyTorch `2.16.0+cpu`, 12 CPU, concurrency <= 3 LuaJIT workers).
- Windows PowerShell 5.1 (без `&&`/`||`).
- Реальное поведение `hero_policy_bridge.lua`:
  - `actionId == 5` (`KITE_SAFE_SPACE`, строки `2940-2945`) отходит строго от центроида врагов без `center-pull`, упираясь в стенки арены.
  - `actionId == 6` (`EVADE_HAZARD`, строки `2955-2960`) при `nearEnemyDist <= 420` выполняет круговой кайт с `center-pull + tangent`.
  - `actionId == 7` (`PEEL_LOW_ALLY`, строки `2982-3020`) атакует врага, бьющего самого раненого союзника, обеспечивая фокус-DPS.
- **Нюанс тайминга аудитора Chen (`boss_immunity.lua:550-553` vs `eval_pkg9_zeroshot.lua:304-330`):** синхронный `origExecOrder(order)` применяет `wc_tame` мгновенно (ставит `unit.wcTamed = true` и переводит в команду союзников), поэтому пост-проверка `isTameableByChen(tgt, unit)` возвращает `false` для уже успешно приручённых легальных крипов. Авторитетным критерием безопасности является `chen_tame_illegal_succeeded = 0` (проверка флипа команды относительно `tameableAtSpawn`).
- **Непроверенные допущения движка Source 2:** поведение pathfinding/NavMesh и hull-радиусов при `80–120` живых врагах и 4 героях в L3 не проверялось.

## 8. Неудачные эксперименты, дефекты и находки
1. **Director updates 16–24 (degradation after peak):** при `lr=5e-4 -> 5e-5` после пика на `upd=8` (`VAL drama=+0.3074, wipe=0.00`) к `upd=16..24` `kl` упал до `0.0000` и политика схлопнулась в долгие удержания (`dwell=16.65..17.29s, mSw=2.0..2.33, VAL drama=+0.0708..0.0894`). Ограниченный отбор корректно сохранил `best@8`.
2. **Heroes Pkg9 Iteration 1 (`lr=3e-4`, `r_surv=1.95`, `r_combat=0.70`, `ent=0.040`, 6-ep val):** `hazard_exposure` упал `-0.0495 (t=-6.66)`, но `kl` упал до `0.0000` к `upd=16`, `A7 (PEEL)` выродился в `0.3%` -> урон упал с `43,216` до `34,855 (t=-4.45)`, `ghost` wipe вырос `75% -> 91.7%`.
3. **Heroes Pkg9 Iteration 2 (`lr=8e-4`, `minibatch=128`, `ent=0.050->0.010`, 9-ep val):** энтропия выросла (`1.175 -> 1.531`), проснулись `A1 FOCUS_PRIORITY (0% -> 22.7%)`, `A2 CAST_PRIMARY (8.3% -> 10.3%)`, `A5 KITE (0% -> 1.0%)`, **но** `A6 (EVADE)` обвалился до `1.6%–4.9%`, и ни один чекпоинт `upd 7..28` не побил `gen3` (`best@0=0.4910`). Защита честно оставила `gen3`.
4. **Heroes Pkg9 Iteration 3 (`lr=2.5e-4` с decay 70%, `clip=0.15`, `epochs=3`, `ent=0.025->0.004`, `r_combat=0.90, r_surv=1.65, r_team=1.40, r_abil=1.60`):** `best@12` улучшил 9-ep val (`wipe 44.4% -> 22.2%`, `dmg 57.3k -> 58.9k`, `score 0.4910 -> 0.6268`). Но на 48 unseen ep `A5 (KITE)`/`A1 (FOCUS)`/`A8 (REGROUP)`/`A9 (FLANK)` остались `0.0%` — причина: warm-start из Gen-3 + отсутствие `center-pull` у `KITE_SAFE_SPACE`.

## 9. Версии моделей, seed splits и гиперпараметры
- **Director Pkg9 v1 (`director_pkg9_v1.pt` / `exported_director_policy_pkg9_v1.lua`):**
  - Warm-start: `director_policy_checkpoint.pt` (v2, `best_val=0.262008`).
  - Seed: `1207` | Train: `12000..14999` (`wolf, ghost, trolls, bears, mechanical, winged`, `v1_classic` 70% / `v2_core` 15% / `v4_control_burst` 15%) | Val: `15000..15005` (6 ep) | Unseen test: `16001..16004` × 6 enc (`wolf, ghost, trolls, bears, stone [unseen], mechanical`) = **24 ep/policy**.
  - Hyperparams: `updates=24`, `workers=3`, `steps_per_update=66`, `best_update=8`, `total_env_steps=4,752`, `lr=5e-4->5e-5`, `ent=0.025->0.004`, `clip=0.18`, `gamma=0.96`, `gae_lambda=0.95`.
- **Allied Heroes Pkg9 v1 (`heroes_pkg9_v1.pt` / `exported_hero_policy_pkg9_v1.lua`):**
  - Warm-start: `heroes_gen3_18hero_id_best.pt` (55-D, 18 heroes).
  - Seed: `2027` | Train: `17000+` (`wolf`×3, `ghost`×3, `trolls`×2, `ogre_duo`×1, `bears`×2 [Act II]; presets `v1`×3, `v2`×2, `v4`×2, `v3`×1, `v5`×1; opponents `baseline`/`gen3` 50/50; `all4`/`draft` 50/50) | Val: `18501..18509` (9 ep) | Unseen test: `19101..19104` × 3 presets × 4 enc = **48 ep/mode (240 ep total)**.
  - Hyperparams (Iter 3): `updates=24`, `workers=3`, `steps_per_update=64`, `best_update=12`, `total_env_steps=4,608`, `total_agent_transitions=13,800+`, `lr=2.5e-4->7.5e-5`, `ent=0.025->0.004`, `clip=0.15`, `ppo_epochs=3`, `minibatch=128`, `gamma=0.96`.

## 10. Результаты экспериментов и честная интерпретация

### Part B — AI Director Pkg9 v1 (24 unseen paired episodes/policy)
| Policy | `drama_score` | `rArc` | `rResp` | `rMot` | `mSw` (max) | `dwell` | `resp` | `wipe` | `deaths` | `cap` / `fb` / `err` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `baseline` | `+0.0531 ± 0.0211` | `+0.354` | `-0.267` | `+0.053` | 4.04 (6) | 7.39s | 0.062 | 83.3% | 3.83 | 0 / 0 / 0 |
| `director_v2_pkg8c` | `+0.1979 ± 0.0183` | `+0.162` | `+0.326` | `+0.288` | 3.88 (7) | 8.30s | 0.406 | 66.7% | 3.29 | 0 / 0 / 0 |
| **`director_pkg9_v1`** | **`+0.2246 ± 0.0229`** | **`+0.202`** | `+0.301` | **`+0.314`** | 4.42 (8) | 7.80s | 0.387 | **45.8%** | **2.79** | **0 / 0 / 0** |

- **Paired `pkg9_v1 - baseline` (95% CI):** `drama +0.17150 [+0.11832, +0.22468] (t=+6.67)`, `hero_deaths -1.04167 [-1.67030, -0.41303] (t=-3.43)`, `rResp +0.56745 (t=+11.68)`, `rMot +0.26094 (t=+16.37)`, **`motif_variety_share_of_delta = 38.0% < 50%`**.
- **Paired `pkg9_v1 - v2` (95% CI):** `drama +0.02669 [-0.01753, +0.07090] (t=+1.25)`, `rArc +0.03998 [-0.06619, +0.14616] (t=+0.78)`, `hero_deaths -0.50000 [-1.02838, +0.02838] (t=-1.96)`. *Честная интерпретация:* сильный тренд улучшения (`wipe 66.7% -> 45.8%`, unseen `stone`: `drama +0.210 -> +0.324`, `wipe 75% -> 25%`, `rArc +0.30 -> +0.55`; `ghost`: `wipe 100% -> 50%`), однако на `n=24` 95% ДИ дельты над `v2` пока пересекает 0.
- **Паритет:** numerical `max_abs_diff = 5.245e-06 < 1e-5` (`200/200` argmax, `sandbox=True`), closed-loop `py_vs_lua_max_episode_drama_diff = 0.000000`.

### Part A — Allied Heroes Pkg9 v1 (48 unseen paired episodes/mode, `all4`, baseline Horde)
| Mode | `wipe%` | `deaths` | `dmg` | `kills` | `rew` | `haz` | Puck orb/jaunt/disp | Chen bad | Boss CC blk/leak | `err` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `scripted_heroes` | **22.9%** | 2.06 | 37,428 | 29.8 | 0.1872 | **0.0810** | 3.63 / 9.69 / 12,837u | **0** | 635 / **0** | 0 |
| `gen2_pkg8c` | 29.2% | **1.96** | 42,222 | **41.5** | 0.1981 | 0.0988 | 3.38 / 8.56 / 11,417u | **0** | 672 / **0** | 0 |
| `gen3_pkg8c` | 35.4% | 2.15 | 43,216 | 38.1 | 0.2081 | 0.1360 | 3.31 / 9.25 / 12,242u | **0** | 854 / **0** | 0 |
| **`pkg9_v1`** | 33.3% | 2.23 | **45,727** | 37.3 | 0.2036 | 0.1449 | 3.44 / 9.75 / 12,543u | **0** | 846 / **0** | **0** |
| **`mixed_2pkg9_2scripted`** | **29.2%** | 2.04 | 37,730 | 33.1 | **0.2282** | 0.1009 | 3.50 / 9.81 / 12,785u | **0** | 817 / **0** | **0** |

- **Paired `pkg9_v1 - scripted` (95% CI):** `damage_dealt +8,298.58 [+3,854.39, +12,742.77] (t=+3.75)`, `kills +7.54 (t=+2.44)`, `rew +0.01645 (t=+2.20)`, `wiped +0.10417 [-0.00350, +0.21183] (t=+1.94)`, `haz +0.06392 (t=+7.42)`.
- **Paired `pkg9_v1 - gen3` (95% CI):** `wiped -0.02083 [-0.09384, +0.05217] (t=-0.57)`, `damage_dealt +2,510.76 [-35.42, +5,056.95] (t=+1.98)`, `hero_deaths +0.08333 [-0.13095, +0.29762] (t=+0.78)`, `haz +0.00893 (t=+2.87)`, `rew -0.00449 (t=-2.52)`.
- **Paired `mixed_2pkg9_2scripted - scripted` (95% CI):** `rew +0.04109 [+0.02865, +0.05352] (t=+6.64)`, `deaths -0.02083 (t=-0.15)`, `wiped +0.06250 (t=+1.14)`.
- **По пресетам/боям (`pkg9_v1` vs `gen3`):** `v1_classic` wipe `56.2% -> 50.0%`, `v2_core` dmg `47.5k -> 53.3k`, `trolls` wipe `8.3% -> 0.0%` / dmg `68.9k -> 79.0k`, `ogre_duo` wipe `0.0%`.
- **Честная оценка Heroes:** `pkg9_v1` умеренно превзошёл `gen3_pkg8c` по валу (`0.491 -> 0.627`), урону (`+2,511`), `v1_classic` и `trolls` wipe, а режим `mixed_2pkg9_2scripted` дал лучший `mean_reward` (`0.2282`) и `29.2%` wipe (`-6.2pp` к `gen3`). Однако цель снизить wipe `v1_classic` до `< 15%` и побить `scripted_heroes` (`22.9%`) по выживаемости **НЕ достигнута** — `ghost` (`75%`) и `wolf` (`58%`) остаются слишком летальными при `all4` и `liveCap=80` без предметов, а `A5 KITE` / `A1 FOCUS` / `A8 REGROUP` / `A9 FLANK` остаются `0%`.
- **Паритет:** `actor_diff = 1.229e-06 (200/200)`, `draft_diff = 3.553e-08 (200/200)`, `obs55_diff = 0.0` (18/18 heroes), `step_sync = 0.0` на всех 4 кейсах, `sandbox_ok = True`, `seed14 = wipe (65.3s, err=0, no softlock)`.

## 11. Расположение артефактов
- `simulation/python/train_heroes_pkg9.py`
- `simulation/lua/exported_hero_policy_pkg9_v1.lua`
- `simulation/artifacts/generations/heroes_pkg9_v1.pt`
- `simulation/artifacts/hero_pkg9_report.json`
- `simulation/python/train_director_pkg9.py`
- `simulation/lua/exported_director_policy_pkg9_v1.lua`
- `simulation/artifacts/generations/director_pkg9_v1.pt`
- `simulation/artifacts/director_pkg9_report.json`
- `simulation/handoffs/heroes_director_ml.md`

## 12. Независимые ревью и расхождения с реальной игрой
- Независимое ревью (Red-Team / Coordinator) запланировано после сбора всех Wave 3 треков.
- Расхождения с реальной игрой: горизонт `35s` (нет полной зачистки 250 врагов Act I), старт героев без активных предметов (`600g`), приближения `s2_adapter.lua`, а также пост-ордер тайминг проверки `chen_tame_illegal_attempts` в `eval_pkg9_zeroshot.lua`.

## 13. Раздельные результаты L1 / L2 / L3 / L4
- **`L1_STATIC`:** будет приложен точный вывод `tools/run_validators.ps1` в отчёте Координатору.
- **`L2_MOCK_LUA`:** **PASS** (`director_pkg9_v1`: 24×4=96 unseen ep, 0 errors/caps/fallbacks, closed-loop diff `0.000000`; `hero_pkg9_v1`: 48×5=240 unseen ep, 0 errors, `0` illegal Chen tames, `0` boss CC leaks, `obs55_diff=0.0`, `step_sync=0.0`; `test_stage6a` + `test_stage8` OK).
- **`L3_ENGINE_TECH`:** **NOT_RUN**.
- **`L4_AUTHOR_PLAYTEST`:** **NOT_RUN**.

## 14. Точка продолжения, следующие действия (Wave 4) и команды воспроизведения
1. **Director Pkg9 v1 готов к промоушену как кандидат на дефолт для `pkg9`** (уверенный `+0.1715` к baseline, `-1.04` deaths, `cap=0`, `mSw max=8`). Для статистического отделения от `v2` (`+0.0267, t=+1.25`) можно расширить тест до `n=60` эпизодов и проверить на `pkg9_v1` Heroes вместо scripted.
2. **Allied Heroes Wave 4 (чтобы реально пробить `22.9%` scripted wipe):**
   - Добавить `center-pull + tangent` в `KITE_SAFE_SPACE` (`hero_policy_bridge.lua:2940-2945`).
   - Отфильтровать иммунных капитанов в `wc_tame` до вызова `ExecuteOrderFromTable` и перенести `isTameableByChen` до `origExecOrder` в `eval_pkg9_zeroshot.lua:304-330`.
   - Запустить обучение `--fresh` (не warm-start из Gen-3) на `pkg9` с добавленным признаком локальной плотности (`live_enemies / live_cap`) и curriculum `all4` + стартовые активные предметы.
3. **Команды воспроизведения:**
   ```powershell
   cd E:\Projects\tempdoner\.worktrees\wc-simulation
   simulation\.venv\Scripts\python.exe -u simulation\python\train_director_pkg9.py --num-workers 3 --updates 24 --steps-per-update 66 --eval-every 4
   simulation\.venv\Scripts\python.exe -u simulation\python\train_heroes_pkg9.py --num-workers 3 --updates 24 --steps-per-update 64 --eval-every 4 --lr 2.5e-4 --clip-eps 0.15 --ppo-epochs 3 --minibatch-size 128 --ent-start 0.025 --ent-end 0.004
   ```

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Блокер для значимого снижения wipe-rate Heroes в `pkg9`:** `KITE_SAFE_SPACE` wall-pinning + отсутствие признака плотности в 55-D `obs`.
- **Вопрос владельцу:** Является ли текущая летальность Act I `ghost` (`33–75%` wipe за 35s) и `wolf` (`42–58%` wipe) при `all4` и старте без предметов целевой для Package 9 (`density_cfg.lua` `[TRIAL_PARAM]`), или планируется пересмотр `overlapTimeSec` / `waveSizeTarget`?
