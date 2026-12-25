# Elder Titan · обновление механики (`feat/elder-titan-multi-spirit-update`)

**Активная ветка:** `feat/elder-titan-multi-spirit-update`  
**База:** `origin/feat/elder-titan-r7-slice` (`3ce7a3a`, игровой базовый коммит `b00879cfe39283ef6a33128fb9ef04038541d816`)  
**Нормативный источник:** `Winter_Coop_Knowledge_Base.md` **§17.8** (решение владельца от 25 декабря 2026 по итогам игровой приёмки; строго переопределяет противоречащие положения §2.4.3).

## 1. Обновлённые механики и обработка крайних случаев

- **`[У]` ~6 независимых астральных духов (`ET.planSpirits`, `titan_spirit.lua`):**
  - Создаётся `math.max(ET.CFG.spiritCount, #livingHeroes)` духов (по умолчанию `6`): по одному преследующему духу (`mode = "pursue"`) на каждого живого героя + оставшиеся опорные духи (`mode = "anchor"`) по приоритетным кандидатам (середины отрезков между соседними героями → центры целых разрушаемых плит, кроме плиты босса → компасное кольцо внутри арены) с соблюдением `minSpiritSeparation = 380`.
  - Каждый дух проходит независимый жизненный цикл `seek` → `stomp` → `return` → `dispose` без ожидания других духов или Титана. Для `pursue`-духов действуют `spiritMinSeekTime = 0.45`, `spiritMaxChaseTime = 3.2`, `spiritStompTriggerRange = 240` и антикластеризация одновременных топотов `minSpiritStompSeparation = 260`; для `anchor`-духов — ступенчатая задержка `spiritAnchorStagger = 0.25`.
  - Пролётное касание (`touchRadius = 275`, `touchDamage = 50`) наносит только проходной магический урон и **никогда не добавляет стаки** `stompHits` / `bonusStacks`.
  - Топот духа (`Spirit.startStomp` / `Spirit.finishStomp`) проигрывает оригинальные анимацию/VFX/звук, наносит `echoStompDamage = 240` магического урона, накладывает `modifier_wc_et_sleep` (`echoStompSleep = 2.6` с) и разрушает плиты в области `echoStompRadius = 380` через `Floor.tilesInArea` + `Floor.drop`.
- **`[У]` Накопление бонуса строго на физическом возврате (`elder_titan.lua`, `titan_modifiers.lua`):**
  - В момент Echo Stomp дух фиксирует множество уникальных поражённых героев `sp.stompHits[hero] = true` (без повторного подсчёта при пролётном касании + топот) и метку цикла `sp.stompCycleId = st.floorCycle`, но стаки на Титане ещё **не увеличиваются**.
  - Только когда дух физически возвращается к Титану (`sp.state == "return"` завершается в `frame`), при совпадении цикла `sp.stompCycleId == st.floorCycle` и `hitCount > 0` к `st.bonusStacks` добавляется `Spirit.countStompHits(sp)`, обновляется `modifier_wc_et_return` (`GetModifierPreAttack_BonusDamage = bonusDamagePerHero * stacks`) и воспроизводится `Hero_ElderTitan.AncestralSpirit.Buff`.
- **`[У]` Постоянное накопление разрушений, строгий порог `> 50%` и одновременные топоты (`titan_floor.lua`):**
  - Автоматический таймер восстановления плит (прежние 8 с) и сброс плит при переходе `phase_1 → phase_2` полностью удалены.
  - `Floor.drop` идемпотентен: повторный удар по уже обрушенной, неразрушаемой или занятой телом Титана плите возвращает `false`, не увеличивает счётчик разрушений и не дублирует `part.pit`.
  - Подсветка предупреждения плит (`Floor.setWarning`) ведёт счётчик ссылок `tile.warnCount`, поэтому перекрывающиеся топоты нескольких духов не сбрасывают преждевременно подсветку и не оставляют «залипший» оттенок.
  - Порог проверяется в `Floor.getDestructionStats(st)` строго как `destroyed * 2 > total` при `threshold == 0.50` (для 24 разрушаемых плит: `12/24` = ровно 50% → `exceedsThreshold = false`; `13/24` → `exceedsThreshold = true`; для 25 плит: `12/25` → `false`, `13/25` → `true`).
- **`[У]` Восстановительный Echo Stomp Титана (`ET.castRestorativeStomp`, `finishRestorative`, `interruptRestorative`):**
  - Когда `stats.exceedsThreshold == true`, `onTick` приоритетно запускает `ET.castRestorativeStomp(mgr, st, false)` (оригинальная анимация/звук каста Echo Stomp + крупный круг предупреждения `restorativeStompRadius = 850`).
  - По завершении (`finishRestorative`): физический урон `restorativeStompDamage = 320` + полноценное оглушение `modifier_wc_et_stun` (`restorativeStompStun = 2.0` с, `MODIFIER_STATE_STUNNED = true`, `ACT_DOTA_DISABLED`, не снимается уроном), плиты **не разрушаются**, вызывается `Floor.restoreAll(st.manager, st)`, увеличивается `st.floorCycle`, сбрасываются `st.bonusStacks = 0` и `modifier_wc_et_return`.
  - **Крайний случай — прерывание контролем:** если Титан получает stun или hex во время замаха, `interruptRestorative` очищает частицы/звук/hazard, снимает `modifier_wc_et_cast_lock` и `wcBusy`, **не восстанавливает** пол и **не сбрасывает** `bonusStacks`, назначая повторную попытку через `restorativeRetryDelay = 1.5` с.
  - **Крайний случай — запоздавший дух предыдущего цикла:** если дух успел топнуть в цикле `N`, а Титан завершил Restorative Echo Stomp (`floorCycle = N + 1`) до физического возврата этого духа, проверка `sp.stompCycleId == st.floorCycle` отбрасывает устаревшие стаки без утечки сущностей/частиц.
- **`[У]` Сохранено без регрессий:** Natural Order (`modifier_wc_et_order_body` / `modifier_wc_et_order_spirit`, по 1 дебаффу на канал) и все 3 узора Earth Splitter (`cross_split`, `single_line`, `radial_fissure`; никогда не разрушают плиты).

## 2. Контракт интеграции `titan_floor.lua` для Codex

Модуль `winter/bosses/titan_floor.lua` инкапсулирует всю геометрию и визуал плит/провалов:

| Функция | Назначение / гарантия контракта |
|---|---|
| `F.isDestructible(tile)` | Возвращает `true`, если плита не помечена `destructible == false`. |
| `F.mount(tile, cfg)` | Спавнит `prop_dynamic` плит (`cfg.slab`), при перепаде высот > 8 разбивает на 4×4; обнуляет `tile.warnCount`. |
| `F.drop(mgr, st, tile)` | Идемпотентное обрушение: отклоняет неразрушаемую, уже обрушенную или занятую телом босса плиту; спавнит `part.pit` только если отсутствует; регистрирует `unavailableZone` и `et_chasm` hazard. |
| `F.restore(mgr, st, id)` | Сбрасывает `warnCount`, цвет/масштаб/позицию `part.slab`, удаляет `part.pit`, снимает `unavailableZone` и hazard. |
| `F.restoreAll(mgr, st)` | Восстанавливает все обрушенные плиты и возвращает их количество. |
| `F.setWarning(tile, active, warnerId)` | Предупреждение плиты с учётом активных источников (опциональный `warnerId` / ref-count `tile.warnCount`): `true` добавляет предупреждение и ставит оттенок `(255,136,68)`, `false` снимает именно этого инициатора и при обнулении возвращает `(255,255,255)` и `state = "solid"`. |
| `F.tilesInArea(st, pos, radius)` | Возвращает детерминированно отсортированный список разрушаемых плит с центром в радиусе `radius`. |
| `F.getDestructionStats(st)` | Возвращает `{ destroyed, total, ratio, threshold, exceedsThreshold }` со строгим сравнением `> 50%`. |
| `F.support(st, pos)` | Логическая проверка опоры (`footRadius = 56`, высота `> 140` защищает от падения). |
| `F.tick(mgr, st)` | Анимирует опускание `part.slab` и ведёт падение героев (`modifier_wc_et_fall`, выбор безопасного `deathPlace`, `ForceKill(false)`). Не выполняет авто-восстановление по таймеру. |
| `F.clear(mgr, st)` | Полная очистка плит, провалов, зон и модификаторов падения при завершении/прерывании боя. |

**Граница ответственности (без конфликтов с Codex):**
- `titan_spirit.lua` **не обращается к `tile.parts`** напрямую (работает только через `st.floor.tilesInArea`, `st.floor.setWarning`, `st.floor.drop`).
- В ветке `feat/elder-titan-multi-spirit-update` внесено **0 правок** в `models/wc_et/*`, `.vmat`, `.vmdl` и `.vmap` — Codex может свободно чинить материалы плит и геометрию/материалы провалов, сохраняя указанный API `titan_floor.lua`.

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

## 5. 4-уровневый статус верификации (`feat/elder-titan-multi-spirit-update`)

- **`L1_STATIC`:** 0 новых падений (`1 FAIL, 1 WARN, 9 PASS` через `powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1`; 136 Lua, 5 KV; `L1_AUTHOR_RULING_ET PASS`; единственный оставшийся FAIL — несвязанный до-существующий `hookParallelOffset` у Pudge Junior; единственный WARN — глобальный `tick()` 5 Гц).
- **`L2_MOCK_LUA`:** **`23 PASS, 0 FAIL`** (включая `L2_TEST_TOOLS_CONTRACT` по 217 действиям / 12 категориям, `L2_BOSS_RUNTIME_ELDER_TITAN`, обновлённые `L2_ET_SINGLE` и `L2_ET_FULL`, а также 4 новых регрессионных теста:
  - `L2_ET_MULTI_SPIRIT_DISTRIBUTION` — 1 и 4 героя, ровно 6 духов, соблюдение `minSpiritSeparation`;
  - `L2_ET_INDEPENDENT_STOMP_AND_BUFF` — разнесённый по времени старт топотов, `pass-through = 0` стаков, строгое начисление на возврате `2 → 5 → 6`, отсутствие двойного учёта касание+топот;
  - `L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD` — отсутствие авто-восстановления и сброса по смене HP-фазы, идемпотентность `Floor.drop`, ровно `50%` (`12/24`) = `false` vs `> 50%` (`13/24`) = `true`, авто-запуск Restorative Echo Stomp, `modifier_wc_et_stun` + `ACT_DOTA_DISABLED`, сброс стаков и переход в цикл 2;
  - `L2_ET_EDGE_CASES_AND_CLEANUP` — прерывание восстановительного топота станом без сброса пола/стаков + повтор через `restorativeRetryDelay`, отбрасывание устаревших стаков запоздавшего духа из цикла 1, чистый `abort`/смерть во всех промежуточных состояниях и 0 двойных освобождений частиц).
- **`L3_ENGINE_TECH`:** **`PENDING_CODEX`** для новых изменений этой ветки (базовые L3-свидетельства `b00879c` сохранены в §8 ниже и НЕ распространяются на новые изменения).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING_OWNER`** (Dota 2 агентами не запускалась).

## 6. Единый список действий Codex L3 (Codex L3 Action List)

1. **Материалы плит и видимость провалов:** исправить чёрный материал `models/wc_et/slab.vmdl` и обеспечить читаемую геометрию/материалы провала `models/wc_et/pit.vmdl` (`.vmat`/текстуры/освещение, проверка перепадов высот) без нарушения контракта `titan_floor.lua` (`F.mount`, `F.drop`, `F.restore`, `F.restoreAll`).
2. **Поиск зимнего косметического набора Elder Titan в VPK:** проверить локальный `pak01_dir.vpk` на наличие подходящего зимнего сета для Elder Titan вместо стандартного списка `gear` (`hammer`, `totem`, `bracer`, `hair`, `shoulder`), подтвердив точные пути `.vmdl` и прекеш.
3. **Проверка `ACT_DOTA_DISABLED` на моделях героев игроков:** убедиться в клиенте/ресурсах, что `modifier_wc_et_stun:GetOverrideAnimation()` (`ACT_DOTA_DISABLED`) корректно воспроизводится на всех 18 героях ростера без T-pose или зависания позы.
4. **Проверка масштабирования частиц на радиус `850`:** проверить реальный масштаб CP1 для `elder_titan_echo_stomp_physical.vpcf` (`Vector(850,0,0)`) и `darkmoon_generic_aoe.vpcf` (`Vector(850,850,0)`) при Restorative Echo Stomp (и `380` для Echo Stomp духов), чтобы видимые границы точно соответствовали игровым радиусам.
5. **Сверка всех звуковых событий в `game_sounds_elder_titan.vsndevts_c`:** перепроверить `Hero_ElderTitan.AncestralSpirit.Cast`, `.Spawn`, `.Loop`, `.Damage`, `.Return`, `.Buff`, `Hero_ElderTitan.EchoStomp.Channel`, `Hero_ElderTitan.EchoStomp`, `Hero_ElderTitan.EarthSplitter.Cast`, `.Projectile`, `.Destroy`.
6. **Проверка callback-методов Natural Order (`titan_modifiers.lua:36-41`, pre-existing из `3ce7a3a`):** проверить в Workshop Tools / инспекторе клиента, что `modifier_wc_et_order_body` (`MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE`, сейчас привязан к `GetModifierPhysicalArmorBase() -> -100` вместо `GetModifierPhysicalArmorBase_Percentage()`) реально снижает базовую броню героев в игре, а также проверить `modifier_wc_et_order_spirit` (`GetModifierMagicalResistanceBaseReduction`).
7. **Безопасность загрузки на клиентской VM (`titan_modifiers.lua:1`):** проверить в консоли Dota 2 (`client` VM), что `require("winter.bosses.elder_titan").CFG` загружается без клиентских Lua-ошибок, `modifier_wc_et_return` корректно отображает `+35 * stacks` бонусного урона на HUD-тултипе Elder Titan, а `modifier_wc_et_stun` рендерит звёздочки оглушения `particles/generic_gameplay/generic_stunned.vpcf` над головой.
8. **Компиляция в Workshop Tools и безопасная локальная установка:** пересобрать изменённые модели/материалы в Source 2 Workshop Tools, выполнить установку через `tools/install_local.ps1` и зафиксировать SHA-256 всех обновлённых скриптов и собранных ассетов.

## 7. Чек-лист авторской приёмки (`L4_AUTHOR_PLAYTEST`)

1. Запустить `dota_launch_custom_game winter_coop winter_coliseum`. Включить `-wc bossdiag on`, запустить `boss_elder_titan` (`-wc boss boss_elder_titan`), поставить ИИ на паузу (`-wc ai off`) для пошаговой проверки.
2. **~6 независимых духов и распределение:** нажать «Elder Titan: призыв духов (Astral Spirit)» (`boss.extra.et_spirits`) в соло и в группе (4 героя). Проверить, что выходит 6 духов (по 1 на героя + разнесённые точки без слипания), духи останавливаются и топают **независимо**, воспроизводят оригинальный Echo Stomp (анимация/VFX/звук), усыпляют (`modifier_wc_et_sleep`) и обрушают плиты (плита под Титаном цела).
3. **Урон на пролёте vs стаки на возврате:** поймать пролётное касание духа и увернуться от его Echo Stomp — убедиться через `boss.extra.et_floor_status`, что `стаки=0` после возврата. Затем попасть под Echo Stomp духа и проследить, что бафф урона (`modifier_wc_et_return`) появляется на Титане **строго в момент возврата духа**, а не в момент топота; при касании + топот того же героя даётся ровно `+1` стак.
4. **Постоянство разрушений и порог `> 50%`:** подождать >10–15 с после обрушения плит и опустить HP Титана ниже 55% (смена `phase_1 → phase_2`) — убедиться, что плиты **не восстанавливаются** сами. Повторно ударить по уже разрушенной плите — счётчик в `boss.extra.et_floor_status` не растёт. Довести разрушения до 50% (не должно срабатывать) и перешагнуть `> 50%` — при `-wc ai on` (или через `boss.extra.et_restorative_stomp`) убедиться, что Титан запускает крупный восстановительный Echo Stomp (радиус `850`, физический урон, настоящий стан без пробуждения от удара, пол полностью восстановлен, стаки сброшены в `0`, новый цикл работает). Проверить прерывание восстановительного топота станом (пол/стаки сохраняются, после выхода из стана Титан повторяет каст).
5. **Natural Order и падение в провал:** проверить физическую ауру у тела и магическую ауру только рядом с духом (без 6x стакания). Шагнуть в провал с запасом сердец — списание ровно 1 личного сердца и возрождение на целой плите.
6. **Все 3 узора Earth Splitter:** через `boss.extra.et_splitter` последовательно проверить `cross_split` (плюс), `single_line` (4 вертикали) и **3-й узор `radial_fissure` (2 вложенных квадрата со сдвигом слоёв)** — проверить направление, момент урона, смещение к оси, замедление и **отсутствие обрушения плит**.
7. **Очистка:** проверить `-wc boss restart` во время активных духов/восстановительного топота/разлома и `-wc boss stop` при открытых плитах — нет остаточных моделей, провалов, дебаффов и зацикленных звуков. Завершить `-wc bossdiag off`.

---

## 8. Базовые свидетельства ветки `feat/elder-titan-r7-slice` (`b00879c` — историческая база L3)

Ветка `feat/elder-titan-r7-slice`, игровой коммит `b00879cfe39283ef6a33128fb9ef04038541d816`, база `4d3aaa75ffc2ec6901f974fa3a665c11db846679`. Ниже сохранены исходные технические свидетельства Codex L3 для базового среза `b00879c` (механические пункты `b00879c`, противоречащие §17.8 — синхронный замах, таймер 8 с, сброс на фазе, бонус за контакт — заменены в `feat/elder-titan-multi-spirit-update`).

- **[База `b00879c` · L3 частично]:** ResourceCompiler собрал `models/wc_et/slab.vmdl` и `models/wc_et/pit.vmdl` из OBJ/VMDL. ResourceInfo показал границы `[-240,-240,-48]…[240,240,0]`. Для обоих актёров подтверждена `ACT_DOTA_CAST_ABILITY_1` (63 и 73 кадра при 30 FPS), для Титана также `ACT_DOTA_ANCESTRAL_SPIRIT` и `ACT_DOTA_CAST_ABILITY_5`. В Earth Splitter длительность задана `CP3.y`. Базовые звуки проверены по `game_sounds_elder_titan.vsndevts_c`. Для `b00879c` были установлены и сверены SHA-256 восьми скриптов и двух моделей; Dota не запускалась.
- **[База `b00879c` · КОД CIA]:** [Исследование §4](../research/Crumbling_Island_Arena_Technical_Research.md) по ревизии `2bc3199`, `level.lua`, `Hero:TestFalling`, `DynamicEntity:Update`. В `titan_floor.lua` у клетки есть исходные трансформы, части и логическая опора; круг ног `56`, высота `> 140` исключает падение; при потере опоры `modifier_wc_et_fall` ведёт героя вниз с ускорением, затем `ForceKill(false)` (личное сердце списывает `Run.down`, `deathPlace` выбирается на ближайшей проходимой целой плите).
- **[База `b00879c` · Ограничение геометрии]:** сетка 5×5 по 480 в центральной области; это движущаяся поверхность поверх постоянного VMAP (вырезания исходного меша и динамической перепрокладки пути для NPC нет). Требуется проверка материалов/ступеней/мерцания в рамках Codex L3 (§6 выше).
