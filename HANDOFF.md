# R7 — актуальная точка передачи (Playtest Package 1 готов к Codex L3 → Owner L4)

- **Актуальная ветка пакета:** `origin/feat/pkg1-boss-quality-and-process` (от `origin/integration/r7-local` `4d3aaa75ffc2ec6901f974fa3a665c11db846679`; `main` не менялся).
- **Модель работы:** закреплена в `AGENTS.md` (§4, правила 16–20) и `docs/QUALITY_PROCESS.md` (§9). `RemoteWork` — основной координатор (субагенты `wc-implementer` + независимый read-only `wc-reviewer`, `L1`+`L2`); Codex вызывается **один раз на готовый пакет** для `L3_ENGINE_TECH` (проверка VPK/CP/звуков + компиляция + установка через `tools/install_local.ps1`); владелец выполняет `L4_AUTHOR_PLAYTEST`.
- **Пакет 1 (восстановление качества боссов + безопасный установщик):** см. [docs/PLAYTEST_PACKAGE_1_BOSSES.md](docs/PLAYTEST_PACKAGE_1_BOSSES.md) — включает `Ogre Duo`, `Treant`, `Ancient Apparition`, `Enigma`, `Razor` (строго без Eye of the Storm), безопасный установщик `tools/install_local.ps1` и 5 новых постоянных L2 регрессионных проверок. **`elder_titan.lua` не изменялся**, чтобы не конфликтовать с работой Codex.
- **Верификация Пакета 1:**
  - `L1_STATIC`: `0 FAIL` в файлах пакета (`2 FAIL` по репо вне пакета: `hookParallelOffset` и `elder_titan.lua`).
  - `L2_MOCK_LUA`: **`22 PASS / 0 FAIL / 0 WARN`** + `tests/boss_dispatch.lua` (`PASS`).
  - Независимое Red-Team ревью (`wc-reviewer`): **`APPROVE_FOR_PLAYTEST`** (после 1 цикла исправления 5 найденных блокеров).
  - `L3_ENGINE_TECH`: единый пакетный запрос для Codex оформлен в `docs/PLAYTEST_PACKAGE_1_BOSSES.md` §3 (ответы сохранить в `docs/technical-findings/`).
  - `L4_AUTHOR_PLAYTEST`: карточка проверки владельца — в `docs/PLAYTEST_PACKAGE_1_BOSSES.md` §4.

## Запись предыдущей интеграции Codex (`4d3aaa7`)
# R7 — техническая интеграция 24.12.2026

Рабочая ветка `origin/integration/r7-local`. Игровой SHA `1330e605f43ec5c11edd9a2f282876a26572b308`. Документация следует отдельным коммитом. Получать HEAD ветки через git fetch и сверять git ls-remote. Main не менялся.

Процесс Донялы ec70d6d интегрирован fast-forward. [Результаты, ограничения и сценарии](docs/SPEC_MATRIX_R7.md#r7-tech). L1 остаётся красным (2 FAIL, 2 WARN), L2 17 PASS. На установке сверены 15/15 изменённых файлов. Не запускали Dota. Независимая проверка текущего diff и авторская приёмка впереди. Не ставить PASS всему герою по результатам mock.

Следующий отдельный срез — Elder Titan (§17 и последнее решение автора). Затем параллельный Hook Младшего. Не переносить разрушение поверхности на Earth Splitter. Исторический план и SHA ниже относятся к началу интеграции.

## Архив передачи до технических исправлений

## Актуальный статус (процесс и валидаторы внедрены поверх `origin/integration/r7-local`)
- **Базовая ветка интеграции Codex:** `origin/integration/r7-local` (`bf88e8476fb2d1ced018fc4085ba7515af7ea3e3`, игровой код `d8152fcfba33caaee9584fe546b39291df08d667`).
- **Инфраструктурная ветка процесса и валидаторов:** `chore/quality-process-and-validators` (игровой код не менялся).
- **Обязательные документы перед началом любой задачи:**
  1. `AGENTS.md` (правила среды + универсальные правила для всех агентов).
  2. `docs/QUALITY_PROCESS.md` (единый регламент качества, независимого ревью и пакетной приёмки владельца).
  3. `docs/SPEC_MATRIX_R7.md` (матрица готовности с разделением `L1_STATIC` / `L2_MOCK_LUA` / `L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST`).
  4. `docs/R7_AUDIT_RECONCILIATION.md` (сверка дефектов и приоритетное решение автора по Elder Titan).
- **Единая команда валидации (L1 + L2, без запуска Dota 2):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1
  ```
- **Эталонный прогон валидаторов (`docs/VALIDATOR_BENCHMARK_R7.md`):**
  - Старая R7 (`ea64a2a`): `L1_STATIC = 20 FAIL, 5 WARN, 2 PASS`; `L2_MOCK_LUA = 12 FAIL, 0 WARN, 3 PASS`.
  - Актуальная `integration/r7-local` (`bf88e84`): `L1_STATIC = 16 FAIL, 5 WARN, 2 PASS`; `L2_MOCK_LUA = 5 FAIL, 0 WARN, 12 PASS`.
- **Ключевое ограничение:** **ни Codex, ни удалённые агенты не играют в Dota 2** — игровую приёмку (`L4_AUTHOR_PLAYTEST`) выполняет исключительно владелец компактными пакетами.

## Запись передачи Codex (`bf88e84`)
Использовать вершину origin/integration/r7-local. Игровая база d8152fcfba33caaee9584fe546b39291df08d667. Найти коммит передачи по git log -1 -- docs/R7_AUDIT_RECONCILIATION.md. В этом проходе изменены только документы. Исходная ревизия docs/R7_QUALITY_AUDIT.md из 8df7cc1 исследует ea64a2a. Перед работой читать [актуальные статусы, доказательства и план](docs/R7_AUDIT_RECONCILIATION.md).

Автор подтвердил применение способностей всеми пятью новыми боссами. Качество не принято. Приоритетное уточнение автора для Elder Titan отменяет противоречащие описания в старых материалах. Только Echo Stomp астральных духов временно разрушает физическую поверхность. Earth Splitter — отдельная линия без разрушения пола. Сейчас код вызывает collapseTile внутри Splitter. Первый предложенный срез — жизненный цикл эффекта и духа, затем топот одного духа и одна восстанавливаемая плитка. Не начинать до решения автора. Игровую приёмку проводит владелец, Dota не запускать.

## Предыдущие записи
# Winter Coop — Handoff State (R7 Iteration)

- **Active Development Branch:** `feat/r7-reworks-and-polish`
- **Base Commit:** `1388629158b5d0c3a44eccba0668f537d4b05e16` (`origin/chore/knowledge-base-r7`, built on `35b7697` + R7 KB + CIA Research)
- **Repository:** `https://github.com/Vasupr-X/Winter-COOP.git`
- **Scope:** Fixing every critical §17.2 playtest defect, adding shared spatial/physics primitives (`winter/spatial.lua`), completing all approved R7 hero reworks (§17.3.1–§17.3.17 including confirmed Io 18:53 MSK), applying the §17.6 snowflake conflict map, updating Panorama cards & test tools, and adding pure-Lua R7 regression self-tests.

## Key Commits on `feat/r7-reworks-and-polish`
1. `32a55e2` — **Stage R7-1 (§17.2 Critical Integration Fixes)**: fixed reversed `onTick(mgr, encState, dt, world)` on all 5 new bosses (`elder_titan`, `ancient_apparition`, `jakiro`, `enigma`, `razor`) and `mirror_copies`; wired live PvE `PlayerProfiler` ingestion in `trace.lua`; wired `Progression`, `Economy`, `NPCs`, `CommonGifts`, `Duels`, and `Run.handleWipe` into `addon_game_mode.lua`.
2. `9325c8e` — **Stage R7-2 (Shared Spatial Primitives)**: created `winter/spatial.lua` (analytical swept segment-circle hit detection, portal-aware `effectiveDistance`/`residualRadii`, `hasFloorSupport`, `cubicBezier`); upgraded `mechanical.lua` Tinker rockets against tunneling and `elder_titan.lua` with visible chasm FX, `point_simple_obstruction` blockers, all-line collapse, and cleanup restore.
3. `c190c4b` — **Stage R7-3 (Heroes Pack A)**: Sven 4-bounce zero-mana Storm Hammer from previous impact, Primal Beast 3× Trample jump landing push & extended 2nd Rock Throw bounce, Juggernaut per-ally 3rd-hit Ward + detached curving/returning Blade Fury ring + 4-charge Omnislash, Techies Gift 4 Mine Pinball knockback, Chen visible Penitence VFX & widened loose formation.
4. `1142ae5` — **Stages R7-4 & R7-5 (Heroes Pack B & C)**: Pudge Rot passive aura + active gas push/6s stationary cloud, Pudge Junior exact father level & learned-only abilities, Lycan Frenzy on Howl + 600r normal-wolf sacrifice + FI Pounce bonus, Drow 3-sphere Snowman + «П» Gust wall + Backwards Sliding Multishot (never triggers Marksmanship), TA spill-only Psi Blades wall + 4s CD, Lich visible orb + dead-target orbit, Earth Spirit roll damage + 15%→44% stone decay, Faceless Void MK-soldier copies + Reverse Time Walk + Pulse removed, Silencer Last Word 100/50/25% cap 200% + Silent Army movement ext cap +1.5s, Puck 1st-swap-only Orb refresh + Coil origin pull, Brewmaster Walrus-Punch Clap + 10% DR/Drunken Stagger/7 sounds + sequential shells + 30%/50% Delayed Damage innate.
5. `1e97286` — **Stage R7-6 (Io Confirmed R7 Spec 18:53 MSK)**: `winter/io_r7.lua` + `winter/support.lua` implementing controllable Multi-Tether (150% split equally), Big Orbital Spirit W, Innate Equilibrium "Эмпатия" (exact 70/30 damage & fractional individual duration split, zero recursion), and Portal Pair R Relocate using shared `winter/spatial.lua` (`300+400=700` Tether through portals, dual-segment visuals, exit lockout, Greevil safety guard).
6. Stage R7-7 & R7-8 — R7 §17.6 snowflake exclusions (`Snowflakes.R7_EXCLUDED`), truthful R7 Panorama card texts (`winter.js`), R7 diagnostic actions (`ai_r6_test_tools.lua`), pure-Lua regression suite (`winter/check_r7_reworks.lua`), `docs/SPEC_MATRIX_R7.md`, and full static verification.

## Open Questions Awaiting Owner Design Decision (NOT Invented)
- **Faceless Void Gift 2 replacement (§17.3.10):** Pulse is cleanly removed; no unapproved replacement was added.
- **Io Portal open rules (§17.3.17):** Whether heroes with latched Greevils, enemies, or native projectiles may pass through portals (`IoR7.CFG.allowHeroWithGreevilsThroughPortal = false` `[П]` safe default).
- **Bounty Hunter & Batrider (§17.3.6, §17.3.18):** Preserved at R6 per instruction until owner reviews them.
- **Snowflake final catalog count (§17.6):** Historical 267 R6 IDs preserved; R7 cancelled entries filtered via `Snowflakes.R7_EXCLUDED` until new replacement equivalents are approved.

## Verification Status (Honest Separation)
- **Static checks (`S`):** Passed on all Lua/KV/XML/JS/CSS files (0 errors).
- **Pure-Lua self-tests (`U`):** Prepared & wired into `Activate()` (`check_ai_systems.lua`, `check_r6_systems.lua`, `check_r7_reworks.lua`); Lua interpreter is not installed on this remote workstation, so they run automatically on Dota 2 launch.
- **Real Dota 2 gameplay (`T`):** Pending local Workshop Tools installation & owner playtest. Do NOT merge into `main` until local Dota 2 verification passes!

## Local R7 integration
Branch integration/r7-local, runtime commit 55570d75afd1ecec891426aecd4cfab43a22299e, parents 85dd2a1 and ea64a2a. Local install verified by SHA-256. No Dota client launch. See docs/SPEC_MATRIX_R7.md, final section, for offline results and limitations. Resume with owner logs, Io lethal damage handling, mirror targeting, campaign and the remaining per-hero audit.
