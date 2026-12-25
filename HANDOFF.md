# Elder Titan R7 · Интеграция Multi-Spirit + Hammer Floor (`integration/elder-titan-r7`)

- **Активная интеграционная ветка:** `integration/elder-titan-r7`
- **Объединённые ветки:** `feat/elder-titan-multi-spirit-update` (`48c131b`, игровой коммит `e700866`) + `origin/fix/et-hammer-floor-r7` (`708fa05`, игровой коммит `7858463`) поверх `origin/feat/elder-titan-r7-slice` (`3ce7a3a`)
- **Commit SHA (интеграция, фиксы Client-VM/Natural Order, L2-регрессии):** `6e1c22dba33a7c2adb601ad170d06adc989103d1` (не объединено с `main` и `integration/r7-local`)
- **Подробная сводка, таблица `[П]`, контракт Hammer-пола и чек-листы:** [docs/technical-findings/ELDER_TITAN_R7.md](docs/technical-findings/ELDER_TITAN_R7.md) | [docs/technical-findings/ELDER_TITAN_FLOOR_R7.md](docs/technical-findings/ELDER_TITAN_FLOOR_R7.md) | [Winter_Coop_Knowledge_Base.md §17.8](Winter_Coop_Knowledge_Base.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md)

## Что объединено и исправлено в `integration/elder-titan-r7`
- **Движимый Hammer-пол `func_brush` (`7858463`, сохранён 100% байт-в-байт):** 25 именованных кистей `et_tile_<gx>_<gy>` с бесшовным `court.vmat`, видимым дном `-832`, `F.mount`/`F.warn`/`F.cancel`/`F.drop`/`F.tick`/`F.restoreAll`/`F.stats`/`F.clear`, прекешем `elder_titan_echo_stomp_cracks.vpcf` и `elder_titan_echo_stomp_debris_large.vpcf`, без авто-восстановления и без удаления сущностей карты; `winter_coliseum.vmap`, `winter_coliseum.vpk`, `map-generator/build.cjs` и `ELDER_TITAN_FLOOR_R7.md` не менялись.
- **~6 независимых астральных духов + возвратный бафф + восстановительный Echo Stomp (`§17.8`):** `ET.planSpirits` (1 преследователь на живого героя + разнесённые опорные точки), независимый цикл `seek → stomp → return → dispose` поверх нативных `F.warn`/`F.cancel`, пролётное касание = 0 стаков, бонус урона (`modifier_wc_et_return`, `+35` `[П]` за уникального героя под Echo Stomp) строго на физическом возврате, строгий порог `> 50%` (`F.stats` + `F.getDestructionStats`), восстановительный Echo Stomp Титана (`850` `[П]`, физ. урон + `modifier_wc_et_stun`, сброс стаков и `Floor.restoreAll`), отмена устаревших замахов духов в момент восстановления (`Spirit.cancelStaleStomps`, чтобы не ломать только что восстановленные кисти без трещин), комплект **Frostivus 2018 Blades of the Terraforge** и 3 узора Earth Splitter без разрушения пола.
- **Фикс безопасности Client VM (`winter/bosses/elder_titan_cfg.lua` + `titan_modifiers.lua`):** вынесена чистая таблица данных `elder_titan_cfg.lua` (0 `require`, 0 серверных глобалов, без устаревших `slab`/`pit`); `titan_modifiers.lua:1` больше не подтягивает 7 серверных модулей и не загрязняет `_G.modifier_wc_trace` на клиенте.
- **Фикс callback Natural Order (`titan_modifiers.lua`):** `modifier_wc_et_order_body` переведён с несуществующего `GetModifierPhysicalArmorBase` на реальный callback Valve **`GetModifierPhysicalArmorBase_Percentage`** с возвратом оставшегося процента базовой брони `math.max(0, 100 - (cfg.orderPct or 100))` (`0` при `orderPct = 100` ⇒ -100% базовой брони).

## Верификация (честное 4-уровневое разделение)
- **`L1_STATIC`:** 0 новых падений (`1 FAIL, 1 WARN, 9 PASS` через `powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1`; 137 Lua, 5 KV; `L1_AUTHOR_RULING_ET PASS`; pre-existing FAIL — Pudge Junior `hookParallelOffset`; pre-existing WARN — глобальный `tick()` 5 Гц).
- **`L2_MOCK_LUA`:** **`24 PASS, 0 FAIL`** (`L2_TEST_TOOLS_CONTRACT` 217/12, `L2_BOSS_RUNTIME_ELDER_TITAN`, `L2_ET_SINGLE`, `L2_ET_FULL`, `L2_ET_MULTI_SPIRIT_DISTRIBUTION`, `L2_ET_INDEPENDENT_STOMP_AND_BUFF`, `L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD`, `L2_ET_EDGE_CASES_AND_CLEANUP` с проверкой `Spirit.cancelStaleStomps`, а также новый **`L2_ET_CLIENT_VM_AND_NATURAL_ORDER`**).
- **`L3_ENGINE_TECH`:** **`PARTIAL`** (карта, VPK и зимний сет уже подтверждены Codex в `7858463`/`708fa05`; остаток — установка объединённых скриптов + быстрая проверка 4 клиентских/ресурсных деталей ниже; Dota 2 агентами не запускалась).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING_OWNER`**.

## Дедуплицированный статус L3 и минимальный остаток для локального Codex

### Уже выполнено Codex (`7858463` / `708fa05` — повторно делать НЕ нужно)
- 25 подвижных Hammer `func_brush` секций пола с бесшовным `court.vmat` и видимым дном `-832`;
- Скомпилированный `winter_coliseum.vpk` (SHA-256 `D023A99998F94B031C4D8C5556422505781D63008F158DE05F71775492F42E10`, байт-в-байт сохранён в `integration/elder-titan-r7`);
- Подтверждённый в `pak01_dir` зимний комплект **Frostivus 2018 Blades of the Terraforge** (`arm`, `back`, `head`, `shoulder`, `weapon`);
- Подтверждённые в `pak01_dir` частицы `elder_titan_echo_stomp_cracks.vpcf` и `elder_titan_echo_stomp_debris_large.vpcf`.

### Уже исправлено и проверено локально в `integration/elder-titan-r7` (L1 + L2)
- Реальный callback Natural Order `GetModifierPhysicalArmorBase_Percentage() -> 0` (старый `GetModifierPhysicalArmorBase` удалён);
- Полная изоляция клиентской VM через чистую таблицу `winter/bosses/elder_titan_cfg.lua` (проверено строгим тестом `L2_ET_CLIENT_VM_AND_NATURAL_ORDER`);
- Отмена устаревших замахов духов при завершении Restorative Echo Stomp (`Spirit.cancelStaleStomps`).

### Минимальные оставшиеся действия локального Codex (без запуска Dota 2)
1. **Локальная установка без перекомпиляции карты:** развернуть обновлённые Lua-скрипты (`elder_titan_cfg.lua`, `elder_titan.lua`, `titan_floor.lua`, `titan_spirit.lua`, `titan_modifiers.lua`, `titan_splitter.lua`, `ai_r6_test_tools.lua`) и проверить, что уже установленные `winter_coliseum.vmap`/`winter_coliseum.vpk` совпадают по SHA-256 с `integration/elder-titan-r7` (пересборка VMAP **не требуется** — `winter_coliseum.vmap` и `winter_coliseum.vpk` байт-в-байт идентичны `7858463`).
2. **Офлайн-проверка ресурсов по `pak01_dir.vpk` / `ResourceInfo` (только непокрытый остаток):**
   - Наличие `particles/generic_gameplay/generic_stunned.vpcf` в `pak01_dir.vpk`;
   - CP1-контракт частиц `elder_titan_echo_stomp_physical.vpcf` и `darkmoon_generic_aoe.vpcf` для радиуса `850` (и `380` для Echo Stomp духов);
   - Наличие всех используемых ключей `Hero_ElderTitan.*` в `game_sounds_elder_titan.vsndevts_c` (включая `EchoStomp.Channel`, `AncestralSpirit.{Cast,Spawn,Loop,Return,Buff,Damage}`).

*(Живые проверки в клиенте — реальная дельта брони/маг. сопротивления от Natural Order в HUD, визуальный размер CP1 на 850, следование Frostivus-сета `FollowEntity`, работа `Enable`/`Disable` кистей и анимация `ACT_DOTA_DISABLED` на героях — строго относятся к ручной приёмке автора `L4_AUTHOR_PLAYTEST`.)*

---

## Архив: Elder Titan · Hammer R7 (`fix/et-hammer-floor-r7`)
Ветка `fix/et-hammer-floor-r7`, игровой коммит `785846305592a66fcbe93a7d23c2714e9d262207`, документация `708fa05`. Интегрирована в `integration/elder-titan-r7`. [Контракт и доказательства L3](docs/technical-findings/ELDER_TITAN_FLOOR_R7.md).

## Архив: предыдущая передача (`feat/elder-titan-r7-slice`)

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
