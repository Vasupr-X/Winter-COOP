# Индивидуальное резюме агента — Координатор Simulation Lab (`coordinator.md`)

- **Дата актуализации:** 2026-12-29 00:40 MSK
- **Сводный документ лаборатории:** [`simulation/HANDOFF.md`](../HANDOFF.md)
- **Регламент:** [`simulation/docs/LAB_HANDOFF_REGULATION.md`](../docs/LAB_HANDOFF_REGULATION.md)

---

## 1. Назначение, задача и критерии завершения
- **Роль:** Координатор и интегратор изолированного направления Winter Coop Simulation Lab (`experiment/wc-simulation`, worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`).
- **Текущая задача (Фаза 2 — ТЗ от 29.12.2026, §§1–15):**
  1. Заморозить базу Package 8c (Stages 1–9) как контрольную группу (тег + SHA-256 манифест + регламент §14).
  2. Синхронизировать `experiment/wc-simulation` с актуальной согласованной веткой Package 9 (`origin/dev/r7-pkg9-dec28` @ `d58e54f`, проверенный игровой коммит `40f4d4b`, документ синхронизации `docs/SIMULATION_LAB_SYNC_PKG9.md`).
  3. Реализовать и верифицировать единые правила: иммунитет 7 основных боссов к контролю + 2 утверждённых исключения (Ogre smash -> Frostmage stun; Razor generator break -> stun), обычный геройский контроль на Mirror Copies, полная защита от приручения боссов и Mirror Copies Ченом (с регрессионными тестами и патч-предложением для основной команды).
  4. Подключить актуальную плотность противников (`winter/encounters/density_cfg.lua`: Акт I 200–300/50–70/80, Акт II 300–450/70–90/100, Акт III 450–600/90–110/120).
  5. Провести глубокий аудит полноты управления 18 героями (вкл. Puck `wc_orb`/`wc_jaunt`, Earth Spirit, Chen, Lycan, Io, Brewmaster, Batrider, Techies, Drow Ranger, активные/расходуемые предметы, саммоны, подарки) и закрыть выявленные пробелы пространства действий.
  6. Прогнать **существующие контрольные модели Package 8c** в обновлённой среде Package 9 (до любого дообучения!) и зафиксировать фактическую деградацию/устойчивость.
  7. Записать полноценные непрерывные демонстрации **Акта I** (`Волки -> Духи -> Тролли -> Ogre Duo` с реальными промежуточными фазами, экономикой, драфтом подарков и переносом состояния) и расширить инспектор визуализатора (способности/предметы/подарки/снежинки/причины решений героев, врагов и Director) + обновить переносимый ZIP.
  8. Подготовить согласованную процедуру сравнительного тестирования симулятора и реальной Dota 2 через `WcDotaBridge` основной команды (`docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md`) + классификацию соответствия механик.
  9. Выполнить целенаправленное дообучение моделей под Package 9 / новую плотность / боссов и подготовить обоснованные предложения по интеграции каждой модели.

## 2. Использованные документы базы знаний
- `docs/SIMULATION_LAB_SYNC_PKG9.md` (прямой синк-документ основной команды для Simulation Lab)
- `docs/design/Winter_Coop_R7_Design_Delta_2026-12-28.md` (актуальная дизайн-дельта R7)
- `docs/design/Winter_Coop_R7_Bosses_2026-12-28.md` & `docs/design/Winter_Coop_Checkpoint_2026-12-28.md`
- `docs/PROJECT_STATE.md`, `docs/handoffs/coordinator.md`, `HANDOFF.md`
- `docs/AUTONOMOUS_DOTA_TESTING_RUNBOOK.md` (`WcDotaBridge` + `winter/autotest_bridge.lua`)
- `simulation/docs/{CONFORMANCE_AND_GAPS,CONFIRMED_GAME_FINDINGS,SOURCE2_TRANSFER_BLUEPRINT,CONTINUITY_SWEEP_REPORT}.md`

## 3. Актуальные ветки, теги, коммиты и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation` (`experiment/wc-simulation`)
- **Замороженный тег базы Package 8c:** `sim-lab/pkg8c-baseline-stage9` -> `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8` (на `origin`)
- **Целевая ветка синхронизации Package 9:** `origin/dev/r7-pkg9-dec28` -> `d58e54fd551673092050b484c015ebe914bcceda` (игровой код `40f4d4be6e7242888fafab662f392169ef041efc`)
- **Нетронутые ветки основной команды:** `main`, `dev/r7-trunk`, `dev/r7-pkg8-l3fixes`, `dev/r7-pkg9-dec28`, `feat/autonomous-dota-testing`.

## 4. Выполненная и незавершённая работа
- **Выполнено:** Этапы 1–9 на базе Package 8c (`c349f5f`, 17/17 QA PASS); заморозка тега `sim-lab/pkg8c-baseline-stage9` + SHA-256 манифест `58` артефактов (`baseline_pkg8c_manifest.json`); внедрён регламент §14 (`LAB_HANDOFF_REGULATION.md`).
- **В процессе:** Слияние `origin/dev/r7-pkg9-dec28` в `experiment/wc-simulation` и аудит актуального кода Package 9.
- **Далее (в строгом порядке §15):** Приоритеты 3 → 4 → 5 → 6 → 7 → 8 → 9 → 10.

## 5. Раздельный статус верификации (на базе `c349f5f`)
- `L1_STATIC`: PASS (`12/0/1`, `L1_MODIFIER_API_CONTRACT: PASS`)
- `L2_MOCK_LUA`: PASS (`96/0/1` + `17/17` `test_sim_lab.py`)
- `L3_ENGINE_TECH`: NOT RUN (ждёт согласованную очередь `WcDotaBridge` после Пилота 1 основной команды)
- `L4_AUTHOR_PLAYTEST`: NOT RUN (исключительно владелец)

## 6. Риски, блокеры и открытые вопросы для владельца
1. **Неконтролирующие дебаффы на 7 боссах (§3):** предварительное направление — сохранить снижение брони/магрезиста/исходящего урона/восстановления HP; спорные пограничные дебаффы выносятся в отдельный список без самовольного решения.
2. **`WcDotaBridge` сессия (§11):** по `docs/PROJECT_STATE.md`, живая сессия моста закрыта до завершения повторного Пилота 1 (`drow_g2`) основной командой — готовим полный протокол сравнительных сценариев заранее, не создавая конкурирующий мост и не запуская Dota 2.
3. **Package 9 не прошёл L3/L4:** все расхождения между кодом Package 9 и дизайн-дельтой 28.12 фиксируются и передаются основной команде (не форкаются тайно внутри симулятора).
