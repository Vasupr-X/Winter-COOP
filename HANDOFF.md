# Elder Titan Multi-Spirit & Restorative Stomp Update (`feat/elder-titan-multi-spirit-update`)

- **Активная ветка:** `feat/elder-titan-multi-spirit-update`
- **База:** `origin/feat/elder-titan-r7-slice` (`3ce7a3a`, базовый игровой коммит `b00879cfe39283ef6a33128fb9ef04038541d816`)
- **Commit SHA (реализация, тесты, KB/SPEC/findings):** `e70086682a8d15744f2cc99876310d5a9e12218f` (не объединено с `main` и `integration/r7-local`)
- **Подробная сводка, таблица `[П]`, контракт пола и чек-листы:** [docs/technical-findings/ELDER_TITAN_R7.md](docs/technical-findings/ELDER_TITAN_R7.md) | [Winter_Coop_Knowledge_Base.md §17.8](Winter_Coop_Knowledge_Base.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md)

## Что изменено (по утверждённому решению владельца от 25.12.2026, §17.8)
- **~6 независимых астральных духов (`ET.planSpirits`, `titan_spirit.lua`):** по 1 преследователю на живого героя + разнесённые опорные точки без слипания (`minSpiritSeparation = 380`, `minSpiritStompSeparation = 260`); независимый жизненный цикл `seek → stomp → return → dispose` без общей синхронизации.
- **Строгий возвратный бафф (`elder_titan.lua`, `titan_modifiers.lua`):** пролётное касание (`touchDamage = 50`) не начисляет стаки; бонус к урону (`modifier_wc_et_return`, `+35` `[П]` за стак) начисляется **строго на физическом возврате духа** за каждого уникального героя, поражённого его Echo Stomp (без двойного подсчёта).
- **Постоянное разрушение пола и строгий порог `> 50%` (`titan_floor.lua`):** отменены 8-секундный таймер авто-восстановления и сброс плит при смене HP-фазы; `Floor.drop` идемпотентен (повторный удар по разрушенной плите не увеличивает счётчик и не дублирует `part.pit`); ref-counted подсветка предупреждений `tile.warnCount`; строгий порог `destroyed * 2 > total` (`12/24` = false, `13/24` = true).
- **Восстановительный Echo Stomp Титана (`ET.castRestorativeStomp`):** приоритетно запускается при `> 50%` разрушенной поверхности; радиус `850` `[П]`, физический урон `320` `[П]` + истинное оглушение `modifier_wc_et_stun` (`2.0` с `[П]`, `ACT_DOTA_DISABLED`), плиты не разрушает, восстанавливает все плиты (`Floor.restoreAll`), сбрасывает `bonusStacks = 0` и переводит счётчик `floorCycle` (защита от запоздавших духов предыдущего цикла); при прерывании контролем (stun/hex) не сбрасывает пол/стаки и повторяет попытку через `1.5` с `[П]`.
- **Natural Order и 3 узора Earth Splitter (`cross_split`, `single_line`, `radial_fissure`):** сохранены; Earth Splitter никогда не разрушает пол.
- **TestTools (`ai_r6_test_tools.lua`):** `boss.extra.et_spirits`, `boss.extra.et_restorative_stomp`, `boss.extra.et_floor_status`, `boss.extra.et_splitter`.

## Затронутые файлы (0 правок в карте/материалах/моделях — без конфликтов с Codex)
- Код и тесты (7): `winter/bosses/elder_titan.lua`, `winter/bosses/titan_floor.lua`, `winter/bosses/titan_spirit.lua`, `winter/bosses/titan_modifiers.lua`, `winter/bosses/titan_splitter.lua`, `winter/ai_r6_test_tools.lua`, `tools/smoke_mock_dota.lua`.
- Документация (4): `Winter_Coop_Knowledge_Base.md`, `docs/technical-findings/ELDER_TITAN_R7.md`, `docs/SPEC_MATRIX_R7.md`, `HANDOFF.md`.
- **Явная гарантия отсутствия коллизий с Codex:** внесено **0 правок** в `.vmap`, `.vmat`, `.vmdl` и `models/wc_et/*`; `titan_spirit.lua` не обращается к `tile.parts`; контракт `titan_floor.lua` (`F.mount`, `F.drop`, `F.restore`, `F.restoreAll`, `F.setWarning`, `F.tilesInArea`, `F.getDestructionStats`, `F.support`, `F.tick`, `F.clear`) стабилен и задокументирован.

## Верификация (честное 4-уровневое разделение)
- **`L1_STATIC`:** 0 новых падений (`1 FAIL, 1 WARN, 9 PASS` через `powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1`; 136 Lua, 5 KV; `L1_AUTHOR_RULING_ET PASS`; pre-existing FAIL — Pudge Junior `hookParallelOffset`; pre-existing WARN — глобальный `tick()` 5 Гц).
- **`L2_MOCK_LUA`:** **`23 PASS, 0 FAIL`** (`L2_TEST_TOOLS_CONTRACT` 217/12, `L2_BOSS_RUNTIME_ELDER_TITAN`, `L2_ET_SINGLE`, `L2_ET_FULL`, `L2_ET_MULTI_SPIRIT_DISTRIBUTION`, `L2_ET_INDEPENDENT_STOMP_AND_BUFF`, `L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD`, `L2_ET_EDGE_CASES_AND_CLEANUP`).
- **`L3_ENGINE_TECH`:** **`PENDING_CODEX`** (см. чек-лист ниже; Dota 2 не запускалась).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING_OWNER`**.

## Единый чек-лист Codex L3 (Unified Codex L3 Action List)
1. Починить чёрный материал плит (`models/wc_et/slab.vmdl`) и обеспечить видимую геометрию/материалы провала (`models/wc_et/pit.vmdl`, `.vmat`/освещение) поверх сохранённого API `titan_floor.lua`.
2. Проверить локальный `pak01_dir.vpk` на зимний косметический сет Elder Titan вместо дефолтного `gear` (+ прекеш).
3. Проверить `ACT_DOTA_DISABLED` (`modifier_wc_et_stun`) на моделях героев игроков (без T-pose/зависания).
4. Проверить масштабирование CP1 частиц при радиусе `850` (`elder_titan_echo_stomp_physical.vpcf` и `darkmoon_generic_aoe.vpcf`, плюс `380` для духов).
5. Проверить все звуки Elder Titan по `game_sounds_elder_titan.vsndevts_c`.
6. Проверить callback-методы Natural Order (`titan_modifiers.lua:36-41`, pre-existing из `3ce7a3a`): убедиться в Workshop Tools / инспекторе клиента, что `modifier_wc_et_order_body` (`MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE`, сейчас `GetModifierPhysicalArmorBase() -> -100` вместо `GetModifierPhysicalArmorBase_Percentage()`) реально снижает базовую броню героев, и проверить `modifier_wc_et_order_spirit` (`GetModifierMagicalResistanceBaseReduction`).
7. Проверить загрузку `titan_modifiers.lua:1` на клиентской VM (`client` VM): убедиться в консоли Dota 2, что `require("winter.bosses.elder_titan").CFG` не даёт клиентских Lua-ошибок, `modifier_wc_et_return` отображает `+35 * stacks` бонусного урона в HUD-тултипе Elder Titan, а `modifier_wc_et_stun` рендерит `particles/generic_gameplay/generic_stunned.vpcf` над головой.
8. Выполнить сборку ассетов в Source 2 Workshop Tools и безопасную локальную установку через `tools/install_local.ps1` с проверкой SHA-256.

---

## Предыдущая передача (`feat/elder-titan-r7-slice`)

# Elder Titan R7 · передача на независимое ревью

Ветка `origin/feat/elder-titan-r7-slice`, игровой SHA `b00879cfe39283ef6a33128fb9ef04038541d816`, основание `4d3aaa75ffc2ec6901f974fa3a665c11db846679`. Следующий коммит только документация. Не объединено с main и integration/r7-local.

[Пакет, решения, ограничения и приёмка](docs/technical-findings/ELDER_TITAN_R7.md). L1 остаётся красным по Младшему, L2 19 PASS, L3 частично, L4 ожидается. Установлено 10/10. Для ревью проверить отдельно навигацию и опору поверх статической арены, отключение motion, действительное влияние Natural Order, перекрытия ударов, шкалу Fundamental Fury и рендер. Не считать QA завершённым до независимой проверки и приёмки автора.

## Предыдущая передача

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
