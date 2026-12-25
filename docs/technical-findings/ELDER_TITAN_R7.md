# Elder Titan · интеграция Multi-Spirit + Hammer Floor (`integration/elder-titan-r7`)

**Активная ветка:** `integration/elder-titan-r7`  
**Объединённые ветки:** `feat/elder-titan-multi-spirit-update` (`48c131b`, код `e700866`) + `origin/fix/et-hammer-floor-r7` (`708fa05`, код `7858463`) поверх `origin/feat/elder-titan-r7-slice` (`3ce7a3a`)  
**Нормативный источник:** `Winter_Coop_Knowledge_Base.md` **§17.8** (решение владельца от 25 декабря 2026; строго переопределяет противоречащие положения §2.4.3) и [ELDER_TITAN_FLOOR_R7.md](ELDER_TITAN_FLOOR_R7.md) (контракт Hammer `func_brush` пола).

## 1. Обновлённые механики и обработка крайних случаев

- **`[У]` ~6 независимых астральных духов (`ET.planSpirits`, `titan_spirit.lua`):**
  - Создаётся `math.max(ET.CFG.spiritCount, #livingHeroes)` духов (по умолчанию `6`): по одному преследующему духу (`mode = "pursue"`) на каждого живого героя + оставшиеся опорные духи (`mode = "anchor"`) по приоритетным кандидатам (середины отрезков между соседними героями → центры целых разрушаемых плит, кроме плиты босса → компасное кольцо внутри арены) с соблюдением `minSpiritSeparation = 380`.
  - Каждый дух проходит независимый жизненный цикл `seek` → `stomp` → `return` → `dispose` без ожидания других духов или Титана. Для `pursue`-духов действуют `spiritMinSeekTime = 0.45`, `spiritMaxChaseTime = 3.2`, `spiritStompTriggerRange = 240` и антикластеризация одновременных топотов `minSpiritStompSeparation = 260`; для `anchor`-духов — ступенчатая задержка `spiritAnchorStagger = 0.25`.
  - Пролётное касание (`touchRadius = 275`, `touchDamage = 50`) наносит только проходной магический урон и **никогда не добавляет стаки** `stompHits` / `bonusStacks`.
  - Топот духа (`Spirit.startStomp` / `Spirit.finishStomp`) проигрывает оригинальные анимацию/VFX/звук, наносит `echoStompDamage = 240` магического урона, накладывает `modifier_wc_et_sleep` (`echoStompSleep = 2.6` с) и разрушает плиты в области `echoStompRadius = 380` через `Floor.tilesInArea` + `Floor.drop`.
- **`[У]` Накопление бонуса строго на физическом возврате (`elder_titan.lua`, `titan_modifiers.lua`):**
  - В момент Echo Stomp дух фиксирует множество уникальных поражённых героев `sp.stompHits[hero] = true` (без повторного подсчёта при пролётном касании + топот) и метку цикла `sp.stompCycleId = st.floorCycle`, но стаки на Титане ещё **не увеличиваются**.
  - Только когда дух физически возвращается к Титану (`sp.state == "return"` завершается в `frame`), при совпадении цикла `sp.stompCycleId == st.floorCycle` и `hitCount > 0` к `st.bonusStacks` добавляется `Spirit.countStompHits(sp)`, обновляется `modifier_wc_et_return` (`GetModifierPreAttack_BonusDamage = bonusDamagePerHero * stacks`) и воспроизводится `Hero_ElderTitan.AncestralSpirit.Buff`.
- **`[У]` Постоянное накопление разрушений, строгий порог `> 50%` и одновременные топоты (`titan_floor.lua`, Hammer `func_brush`):**
  - Автоматический таймер восстановления плит (прежние 8 с) и сброс плит при переходе `phase_1 → phase_2` полностью удалены; геометрия плит работает на 25 подвижных Hammer `func_brush` (`et_tile_<gx>_<gy>`, верх `-128`, дно `-832`, бесшовный `court.vmat`) из `7858463`.
  - `Floor.drop` идемпотентен: повторный удар по уже обрушенной, неразрушаемой или занятой телом Титана плите возвращает `false`, не увеличивает счётчик разрушений и не дублирует эффекты.
  - Перекрывающиеся замахи духов используют нативные `Floor.warn(t, record.id)` / `Floor.cancel(t, record.id)` с таблицей активных источников `t.warnings`, общим оттенком `(255,136,68)` и единой частицей `elder_titan_echo_stomp_cracks.vpcf`.
  - Порог проверяется в `Floor.getDestructionStats(st)` поверх `Floor.stats(st)` строго как `open * 2 > total` при `threshold == 0.50` (на полной арене `total == 25`: `12/25` → `false`, `13/25` → `true`; при 24 разрушаемых плитах: `12/24` = ровно 50% → `false`, `13/24` → `true`).
- **`[У]` Восстановительный Echo Stomp Титана (`ET.castRestorativeStomp`, `finishRestorative`, `interruptRestorative`):**
  - Когда `stats.exceedsThreshold == true`, `onTick` приоритетно запускает `ET.castRestorativeStomp(mgr, st, false)` (оригинальная анимация/звук каста Echo Stomp + крупный круг предупреждения `restorativeStompRadius = 850`).
  - По завершении (`finishRestorative`): физический урон `restorativeStompDamage = 320` + полноценное оглушение `modifier_wc_et_stun` (`restorativeStompStun = 2.0` с, `MODIFIER_STATE_STUNNED = true`, `ACT_DOTA_DISABLED`, не снимается уроном), плиты **не разрушаются**, вызывается `Floor.restoreAll(st.manager, st)`, увеличивается `st.floorCycle`, вызывается `Spirit.cancelStaleStomps(st)`, сбрасываются `st.bonusStacks = 0` и `modifier_wc_et_return`.
  - **Крайний случай — прерывание контролем:** если Титан получает stun или hex во время замаха, `interruptRestorative` очищает частицы/звук/hazard, снимает `modifier_wc_et_cast_lock` и `wcBusy`, **не восстанавливает** пол и **не сбрасывает** `bonusStacks`, назначая повторную попытку через `restorativeRetryDelay = 1.5` с.
  - **Крайний случай — запоздавший или замахивающийся дух предыдущего цикла:** `Spirit.cancelStaleStomps(st)` немедленно отменяет замахи духов предыдущего `floorCycle` и переводит их в `return` с 0 попаданий (чтобы они не обрушили только что восстановленные Hammer-кисти без трещин); для уже возвращающегося духа проверка `sp.stompCycleId == st.floorCycle` отбрасывает устаревшие стаки без утечек.
- **`[У]` Client-VM изоляция, исправленный Natural Order и зимний комплект (`elder_titan_cfg.lua`, `titan_modifiers.lua`, `elder_titan.lua`):**
  - Чистая таблица параметров `winter/bosses/elder_titan_cfg.lua` (0 `require`, 0 серверных глобалов, без устаревших `slab`/`pit`) позволяет `titan_modifiers.lua` безопасно загружаться на клиентской VM без загрузки серверных модулей и без загрязнения `_G.modifier_wc_trace`.
  - В `modifier_wc_et_order_body` заменён нерабочий callback `GetModifierPhysicalArmorBase` на реальный Valve API **`GetModifierPhysicalArmorBase_Percentage`** с возвратом `math.max(0, 100 - (cfg.orderPct or 100))` (`0` при `orderPct = 100` ⇒ -100% базовой брони); `modifier_wc_et_order_spirit` (`GetModifierMagicalResistanceBaseReduction -> 100`) и все 3 узора Earth Splitter (`cross_split`, `single_line`, `radial_fissure`; никогда не разрушают плиты) сохранены.
  - Экипирован подтверждённый Codex комплект **Frostivus 2018 Blades of the Terraforge** (`weapon`, `back`, `arm`, `head`, `shoulder`).

## 2. Интегрированный контракт `titan_floor.lua` (Hammer `func_brush`)

Модуль `winter/bosses/titan_floor.lua` инкапсулирует всю геометрию и жизненный цикл 25 подвижных Hammer `func_brush` секций:

| Функция | Назначение / гарантия контракта |
|---|---|
| `F.precache(ctx)` | Прекеширует `elder_titan_echo_stomp_cracks.vpcf` и `elder_titan_echo_stomp_debris_large.vpcf`. |
| `F.isDestructible(tile)` | Возвращает `true`, если `tile` связан с валидной кистью `tile.brush` и не помечен `destructible == false`. |
| `F.mount(tile, cfg)` | Привязывает Hammer `func_brush` `et_tile_<gx>_<gy>` в `home = (480*gx, 480*gy, -168)`, верх `center = home + (0,0,40)`, включает (`Enable`), не удаляет сущности карты. |
| `F.warn(tile, key)` | Добавляет источник `tile.warnings[key] = true`, выставляет оттенок `(255,136,68)` и единую частицу `tile.crack` (`echo_stomp_cracks`). |
| `F.cancel(tile, key)` | Снимает источник `key`; при опустошении `tile.warnings` уничтожает/освобождает `tile.crack` и возвращает `(255,255,255)` и `state = "solid"`. |
| `F.drop(mgr, st, tile)` | Идемпотентное обрушение: отклоняет неразрушаемую, уже обрушенную или занятую телом босса плиту; снимает предупреждение, спавнит `echo_stomp_debris_large`, регистрирует `unavailableZone` и `et_chasm` hazard. |
| `F.restoreAll(mgr, st)` | Восстанавливает все обрушенные кисти в `tile.home` + `Enable` в одном тике, снимает предупреждения, зоны и hazards, возвращает число восстановленных плит. |
| `F.stats(st)` | Возвращает `{ total, open, fraction }` по `F.isDestructible(t)` (на полной Hammer-арене `total == 25`). |
| `F.getDestructionStats(st)` | Строится поверх `F.stats(st)`, возвращает `{ destroyed, open, total, ratio, fraction, threshold, exceedsThreshold }` со строгим сравнением `> 50%`. |
| `F.tilesInArea(st, pos, radius)` | Возвращает детерминированно отсортированный список разрушаемых плит с центром в радиусе `radius`. |
| `F.support(st, pos)` | Логическая проверка опоры (`footRadius = 56`, высота `> 140` защищает от падения). |
| `F.tick(mgr, st)` | Опускает `tile.brush` на `768*k*k` и вызывает `Disable`, ведёт падение героев (`modifier_wc_et_fall`, безопасный `refuge` с защитой от `nil`-босса, `ForceKill(false)`). Авто-восстановления по таймеру нет. |
| `F.clear(mgr, st)` | Вызывает `F.restoreAll` и освобождает падающих героев; **никогда не удаляет** map-owned кисти Hammer. |

**Сохранение артефактов Codex (`7858463`):** `winter_coliseum.vmap`, `winter_coliseum.vpk`, `map-generator/build.cjs` и `docs/technical-findings/ELDER_TITAN_FLOOR_R7.md` сохранены **100% байт-в-байт**.

## 3. Таблица предварительных параметров `[П]` из `ET.CFG`

> Единственный утверждённый числовой порог в `ET.CFG`: `restorativeThreshold = 0.50` (**`[У]`**, строго `> 50%` разрушаемой поверхности). Все остальные параметры ниже имеют статус **`[П]`**:

| Ключ `ET.CFG` | Значение | Назначение |
|---|---:|---|
| `tileSize` / `gridHalf` | `480` / `2` | Сетка 5×5 разрушаемых плит по 480 ед. |
| `spiritCount` | `6` | Целевое число духов (~6: по 1 на живого героя + опорные точки) |
| `minSpiritSeparation` | `380` | Минимальная дистанция между стартовыми точками назначения духов |
| `minSpiritStompSeparation` | `260` | Антикластеризация одновременно топающих духов |
| `spiritMinSeekTime` | `0.45` с | Минимальное время преследования до разрешения топота |
| `spiritMaxChaseTime` | `3.2` с | Предел погони `pursue`-духа (защита от бесконечного кайта) |
| `spiritStompTriggerRange` | `240` | Дистанция до героя для старта топота `pursue`-духа |
| `spiritAnchorStagger` | `0.25` с | Независимый сдвиг старта топота между опорными духами |
| `spiritCastInterval` | `14` с | Перезарядка паттерна `astral_spirits` |
| `speed` | `900` | Скорость полёта духов |
| `touchRadius` / `touchDamage` | `275` / `50` | Пролётное касание духа (маг. урон; стаки усиления не даёт) |
| `auraRadius` / `orderPct` | `375` / `100` | Радиус и процент снижения базовой защиты Natural Order |
| `bonusDamagePerHero` (`bonusDamage`) | `35` | Бонус к урону атаки за уникального поражённого Echo Stomp героя |
| `bonusArmorPerHero` (`bonusArmor`) | `0` | Бонус к броне за уникального поражённого Echo Stomp героя |
| `dropTime` / `dropDepth` / `footRadius` | `0.42` с / `320` / `56` | Длительность/глубина падения и радиус опоры ног |
| `echoStompWindup` / `echoStompRadius` | `1.6` с / `380` | Подготовка и радиус Echo Stomp духа |
| `echoStompDamage` / `echoStompSleep` | `240` / `2.6` с | Магический урон и длительность сна Echo Stomp духа |
| `restorativeStompWindup` / `restorativeStompRadius` | `2.2` с / `850` | Подготовка и крупный радиус восстановительного Echo Stomp Титана |
| `restorativeStompDamage` / `restorativeStompStun` | `320` / `2.0` с | Физический урон и длительность истинного стана восстановительного топота |
| `restorativeRetryDelay` | `1.5` с | Пауза до повторной попытки после прерывания восстановительного топота |
| `splitterWindup` / `splitterLength` / `splitterWidth` | `2.4` с / `1900` / `280` | Задержка, длина сегмента и ширина линий Earth Splitter |
| `splitterDamage` / `splitSpeed` / `castPoint` | `380` / `1100` / `0.4` с | Суммарный урон (50/50 физ./маг.), скорость трещины, замах |
| `slow` / `slowDuration` | `50`% / `5` с | Замедление после попадания Earth Splitter |
| `north` / `laneSpacing` | `4000` / `960` | Северная граница и шаг 4 вертикальных линий `single_line` |
| `squareRadii` / `layerGap` | `{ 950, 420 }` / `0.55` с | Радиусы вложенных квадратов `radial_fissure` и сдвиг слоёв |

## 4. Идентификаторы TestTools (`winter/ai_r6_test_tools.lua`)

- `boss.extra.et_spirits` — «Elder Titan: призыв духов (Astral Spirit)»
- `boss.extra.et_restorative_stomp` — «Elder Titan: восстановительный топот (Restorative Stomp)» (принудительный каст для проверки)
- `boss.extra.et_floor_status` — «Elder Titan: состояние пола и стаков» (вывод `Пол: X/Y (Z%) | стаки=N | духи=M | цикл=C`)
- `boss.extra.et_splitter` — «Elder Titan: Earth Splitter (3 паттерна)» (`pattern`: `single_line`, `cross_split`, `radial_fissure`)

## 5. 4-уровневый статус верификации (`integration/elder-titan-r7`)

- **`L1_STATIC`:** 0 новых падений (`1 FAIL, 1 WARN, 9 PASS` через `powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1`; **137 Lua**, 5 KV; `L1_AUTHOR_RULING_ET PASS`; единственный оставшийся FAIL — несвязанный до-существующий `hookParallelOffset` у Pudge Junior; единственный WARN — глобальный `tick()` 5 Гц).
- **`L2_MOCK_LUA`:** **`24 PASS, 0 FAIL`** (включая `L2_TEST_TOOLS_CONTRACT` по 217 действиям / 12 категориям, `L2_BOSS_RUNTIME_ELDER_TITAN`, обновлённые Hammer `func_brush` тесты `L2_ET_SINGLE` и `L2_ET_FULL`, а также 5 регрессионных тестов §17.8:
  - `L2_ET_MULTI_SPIRIT_DISTRIBUTION` — 1 и 4 героя на реальных координатах Hammer (`z = -128`), ровно 6 духов, соблюдение `minSpiritSeparation`;
  - `L2_ET_INDEPENDENT_STOMP_AND_BUFF` — разнесённый по времени старт топотов, `pass-through = 0` стаков, строгое начисление на возврате `2 → 5 → 6`, отсутствие двойного учёта касание+топот;
  - `L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD` — проверка `F.stats(st).total == 25`, отсутствие авто-восстановления (кисть скрыта и `z < -832`) и сброса по смене HP-фазы, идемпотентность `Floor.drop`, ровно `50%` (`12/24`) = `false` vs `> 50%` (`13/24`) = `true`, авто-запуск Restorative Echo Stomp, `modifier_wc_et_stun` + `ACT_DOTA_DISABLED`, возврат Hammer-кистей в `z == -168`, сброс стаков и цикл 2;
  - `L2_ET_EDGE_CASES_AND_CLEANUP` — прерывание восстановительного топота станом без сброса пола/стаков + повтор через `restorativeRetryDelay`, отбрасывание устаревших стаков запоздавшего духа из цикла 1, отмена замахивающегося духа через `Spirit.cancelStaleStomps` без повторного обрушения свежевосстановленных кистей, чистый `abort`/смерть во всех промежуточных состояниях и 0 двойных освобождений частиц;
  - `L2_ET_CLIENT_VM_AND_NATURAL_ORDER` — строгая симуляция Client VM (`IsServer=false`, `IsClient=true`, без серверных глобалов): `titan_modifiers.lua` грузит только `elder_titan_cfg.lua`, 0 серверных модулей, `_G.modifier_wc_trace == nil`, `modifier_wc_et_return` даёт `175` при 5 стаках, `modifier_wc_et_order_body:GetModifierPhysicalArmorBase_Percentage() == 0` (и старый `GetModifierPhysicalArmorBase == nil`), `modifier_wc_et_order_spirit == 100`, `modifier_wc_et_stun` возвращает `generic_stunned.vpcf` и `ACT_DOTA_DISABLED`).
- **`L3_ENGINE_TECH`:** **`PARTIAL`** — Hammer-пол, `winter_coliseum.vpk`, комплект Frostivus 2018 и частицы трещин/обломков уже подтверждены Codex в `7858463`/`708fa05` (см. [ELDER_TITAN_FLOOR_R7.md](ELDER_TITAN_FLOOR_R7.md)); остаётся локальная установка обновлённых скриптов и точечная проверка 4 деталей ниже.
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING_OWNER`** (Dota 2 агентами не запускалась).

## 6. Дедуплицированный статус L3 и остаток для локального Codex

### Уже выполнено Codex в `7858463` / `708fa05` (повторно НЕ требуется)
- 25 подвижных Hammer `func_brush` секций пола с бесшовным `court.vmat` и видимым дном `-832`;
- Собранный `winter_coliseum.vpk` (SHA-256 `D023A99998F94B031C4D8C5556422505781D63008F158DE05F71775492F42E10`, байт-в-байт сохранён в ветке);
- Подтверждённый в `pak01_dir` зимний комплект **Frostivus 2018 Blades of the Terraforge** (`weapon`, `back`, `arm`, `head`, `shoulder`);
- Подтверждённые в `pak01_dir` частицы `elder_titan_echo_stomp_cracks.vpcf` и `elder_titan_echo_stomp_debris_large.vpcf`.

### Уже исправлено и проверено локально в `integration/elder-titan-r7`
- Callback Natural Order исправлен на `GetModifierPhysicalArmorBase_Percentage() -> math.max(0, 100 - (cfg.orderPct or 100))` (`0` при `orderPct = 100`);
- Клиентская VM полностью изолирована через чистую таблицу данных `winter/bosses/elder_titan_cfg.lua` (`L2_ET_CLIENT_VM_AND_NATURAL_ORDER PASS`);
- Добавлена отмена устаревших замахов духов `Spirit.cancelStaleStomps` в `finishRestorative`.

### Минимальный остаток для локального Codex (офлайн L3, без запуска Dota 2)
1. **Локальная установка без перекомпиляции VMAP:** установить обновлённые Lua-скрипты (`elder_titan_cfg.lua`, `elder_titan.lua`, `titan_floor.lua`, `titan_spirit.lua`, `titan_modifiers.lua`, `titan_splitter.lua`, `ai_r6_test_tools.lua`) и сверить SHA-256 уже собранных `winter_coliseum.vmap`/`winter_coliseum.vpk` в локальной папке аддона Dota 2 с резервной копией (пересборка VMAP не нужна — файлы карты байт-в-байт совпадают с `7858463`).
2. **Офлайн-проверка непокрытого остатка по `pak01_dir.vpk` / `ResourceInfo`:**
   - Наличие `particles/generic_gameplay/generic_stunned.vpcf` в `pak01_dir.vpk`;
   - CP1-определения `elder_titan_echo_stomp_physical.vpcf` и `darkmoon_generic_aoe.vpcf` для масштабирования радиуса `850` / `380`;
   - Наличие всех используемых событий `Hero_ElderTitan.*` в `game_sounds_elder_titan.vsndevts_c`.

## 7. Чек-лист авторской приёмки (`L4_AUTHOR_PLAYTEST`)

1. Запустить `dota_launch_custom_game winter_coop winter_coliseum`. Включить `-wc bossdiag on`, запустить `boss_elder_titan` (`-wc boss boss_elder_titan`), поставить ИИ на паузу (`-wc ai off`) для пошаговой проверки.
2. **~6 независимых духов и распределение:** нажать «Elder Titan: призыв духов (Astral Spirit)» (`boss.extra.et_spirits`) в соло и в группе (4 героя). Проверить, что выходит 6 духов (по 1 на героя + разнесённые точки без слипания), духи останавливаются и топают **независимо**, воспроизводят оригинальный Echo Stomp (анимация/VFX/звук), усыпляют (`modifier_wc_et_sleep`) и обрушают плиты (плита под Титаном цела).
3. **Урон на пролёте vs стаки на возврате:** поймать пролётное касание духа и увернуться от его Echo Stomp — убедиться через `boss.extra.et_floor_status`, что `стаки=0` после возврата. Затем попасть под Echo Stomp духа и проследить, что бафф урона (`modifier_wc_et_return`) появляется на Титане **строго в момент возврата духа**, а не в момент топота; при касании + топот того же героя даётся ровно `+1` стак.
4. **Постоянство разрушений и порог `> 50%`:** подождать >10–15 с после обрушения плит и опустить HP Титана ниже 55% (смена `phase_1 → phase_2`) — убедиться, что плиты **не восстанавливаются** сами. Повторно ударить по уже разрушенной плите — счётчик в `boss.extra.et_floor_status` не растёт. Довести разрушения до 50% (не должно срабатывать) и перешагнуть `> 50%` — при `-wc ai on` (или через `boss.extra.et_restorative_stomp`) убедиться, что Титан запускает крупный восстановительный Echo Stomp (радиус `850`, физический урон, настоящий стан без пробуждения от удара, пол полностью восстановлен, стаки сброшены в `0`, новый цикл работает). Проверить прерывание восстановительного топота станом (пол/стаки сохраняются, после выхода из стана Титан повторяет каст).
5. **Natural Order, визуал Frostivus/Hammer и падение в провал:** проверить в HUD реальную дельту снижения базовой брони от тела (`GetModifierPhysicalArmorBase_Percentage -> 0`) и маг. сопротивления рядом с духом (без 6x стакания), корректное следование носимых частей Frostivus (`FollowEntity`), визуальный масштаб кольца/удара на радиусе `850`, анимацию `ACT_DOTA_DISABLED` + звёздочки `generic_stunned.vpcf`, отсутствие ошибок клиентской VM в консоли и списание ровно 1 личного сердца при падении в провал с возрождением на целой плите.
6. **Все 3 узора Earth Splitter:** через `boss.extra.et_splitter` последовательно проверить `cross_split` (плюс), `single_line` (4 вертикали) и **3-й узор `radial_fissure` (2 вложенных квадрата со сдвигом слоёв)** — проверить направление, момент урона, смещение к оси, замедление и **отсутствие обрушения плит**.
7. **Очистка:** проверить `-wc boss restart` во время активных духов/восстановительного топота/разлома и `-wc boss stop` при открытых плитах — нет остаточных моделей, провалов, дебаффов и зацикленных звуков. Завершить `-wc bossdiag off`.

---

## 8. Базовые свидетельства ветки `feat/elder-titan-r7-slice` (`b00879c` — историческая база L3)

Ветка `feat/elder-titan-r7-slice`, игровой коммит `b00879cfe39283ef6a33128fb9ef04038541d816`, база `4d3aaa75ffc2ec6901f974fa3a665c11db846679`. Ниже сохранены исходные технические свидетельства Codex L3 для базового среза `b00879c` (механические пункты `b00879c`, противоречащие §17.8 — синхронный замах, таймер 8 с, сброс на фазе, бонус за контакт — заменены в `feat/elder-titan-multi-spirit-update`).

- **[База `b00879c` · L3 частично]:** ResourceCompiler собрал `models/wc_et/slab.vmdl` и `models/wc_et/pit.vmdl` из OBJ/VMDL. ResourceInfo показал границы `[-240,-240,-48]…[240,240,0]`. Для обоих актёров подтверждена `ACT_DOTA_CAST_ABILITY_1` (63 и 73 кадра при 30 FPS), для Титана также `ACT_DOTA_ANCESTRAL_SPIRIT` и `ACT_DOTA_CAST_ABILITY_5`. В Earth Splitter длительность задана `CP3.y`. Базовые звуки проверены по `game_sounds_elder_titan.vsndevts_c`. Для `b00879c` были установлены и сверены SHA-256 восьми скриптов и двух моделей; Dota не запускалась.
- **[База `b00879c` · КОД CIA]:** [Исследование §4](../research/Crumbling_Island_Arena_Technical_Research.md) по ревизии `2bc3199`, `level.lua`, `Hero:TestFalling`, `DynamicEntity:Update`. В `titan_floor.lua` у клетки есть исходные трансформы, части и логическая опора; круг ног `56`, высота `> 140` исключает падение; при потере опоры `modifier_wc_et_fall` ведёт героя вниз с ускорением, затем `ForceKill(false)` (личное сердце списывает `Run.down`, `deathPlace` выбирается на ближайшей проходимой целой плите).
- **[База `b00879c` · Ограничение геометрии]:** сетка 5×5 по 480 в центральной области; это движущаяся поверхность поверх постоянного VMAP (вырезания исходного меша и динамической перепрокладки пути для NPC нет). Требуется проверка материалов/ступеней/мерцания в рамках Codex L3 (§6 выше).
