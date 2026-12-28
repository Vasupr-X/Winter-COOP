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
