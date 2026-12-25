# Elder Titan — дизайн визуальной полировки разрушаемого пола (`dev/r7-trunk`)

**Статус:** **Утверждён владельцем (26.12.2026); Part A (Lua/VFX/звуки + L2 QA) и удалённая часть Part B (`map-generator/build.cjs`) реализованы на `dev/r7-trunk`; ожидает локальной сборки VMAP→VPK (`L3_ENGINE_TECH` Codex) и игровой приёмки (`L4_AUTHOR_PLAYTEST`).**
**Жёсткое ограничение:** **боевые механики Elder Titan приняты (19/20 пунктов чек-листа) и НЕ перерабатываются** `[PRACTICALLY_CONFIRMED]`.

### Легенда эпистемических тегов
- `[PRACTICALLY_CONFIRMED]` — подтверждено приёмкой владельца (`4c47c1c`) или прямым чтением/выполнением артефактов репозитория.
- `[DOCUMENTED]` — зафиксировано в файлах репозитория, официальных FGD/документации Valve, ModDota, Liquipedia.
- `[HYPOTHESIS]` — техническое предположение, требующее проверки на L3 (`pak01_dir` / `ResourceInfo` / `resourcecompiler`) или L4.
- `[TECH_LIMITATION]` — подтверждённое ограничение движка Source 2, текущей геометрии карты или удалённой среды.
- `[UNVERIFIED_VPK]` — ресурс (VPCF/VSND/VMAT/ItemDef), не подтверждённый в локальном `pak01_dir.vpk` / каталоге Фазы 2.

---

## 1. Замороженные боевые инварианты (менять ЗАПРЕЩЕНО)

На основе `Winter_Coop_Knowledge_Base.md` §17.8, `ELDER_TITAN_R7.md`, `ELDER_TITAN_FLOOR_R7.md` и кода (`elder_titan.lua`, `titan_floor.lua`, `titan_spirit.lua`) сохраняются без изменения `[PRACTICALLY_CONFIRMED]`:

1. **`F.support(st, p)`** — логическая опора по `not t.collapsed`, `footRadius = 56`, защита при `z - ground(p).z > 140`, край арены `(gridHalf + 0.5) * tileSize - footRadius`. При восстановительном топоте опора возвращается **мгновенно** (герои не падают в уже восстанавливаемые плиты).
2. **`F.stats(st)` и `F.getDestructionStats(st)`** — `total == 25` на полной арене, строгий порог `open * 2 > total` (`> 50%`, 12/24 → `false`, 13/24 → `true`, 12/25 → `false`, 13/25 → `true`).
3. **Независимый цикл духов** (`seek → stomp → return → dispose`), `~6` духов (`1` `pursue` на живого героя + `anchor` со сдвигом), пролётное касание (`touchDamage = 50`) не даёт стаков.
4. **Накопление баффа строго на физическом возврате** (`sp.stompCycleId == st.floorCycle`, `modifier_wc_et_return`).
5. **`Spirit.cancelStaleStomps(st)`** — отмена замахов духов предыдущего `floorCycle` при завершении восстановительного топота.
6. **Natural Order** (`GetModifierPhysicalArmorBase_Percentage` → `0` при `orderPct = 100`; `GetModifierMagicalResistanceBaseReduction` → `100`), без 6-кратного стакания.
7. **Все 3 узора Earth Splitter** (`single_line`, `cross_split`, `radial_fissure`) — никогда не разрушают плиты.
8. **Владение сущностями:** 25 `func_brush` (`et_tile_<gx>_<gy>`) принадлежат карте — никогда не удалять (`UTIL_Remove`). `dota_nav_walkable` (`-131..-129`) и `GNV/VHCG/TRM` остаются байт-в-байт неизменными.

---

## 2. Диагностика трёх визуальных замечаний владельца (`4c47c1c`)

### Замечание 2.1 — «Под разрушенными плитами видно помещение вместо глубокой пропасти»
**Причина установлена напрямую по `map-generator/build.cjs`, `global-light.txt`, `dota-lighting.txt`, `footer.txt` `[DOCUMENTED]`:**

1. **Мелкое плоское каменное дно на `z = -832` (глубина всего `704` ед. от пола `-128`):**
   - `build.cjs:45`: `slab(-1200, 1200, -1200, 1200, -896, -832, rock, -1200, 1200, -832, true)` где `rock = 'mod_dire_temple_000_nowalk'` (`materials/blends/mod_dire_temple_000_nowalk.vmat`, подтверждён в `mats.txt:491`).
   - При наклонной камере Dota 2 (~60° pitch) луч зрения через одну дыру `480×480` достигает противоположной северной стенки на глубине `480 * tan(60°) ≈ 831` ед. (`z ≈ -959`), а через пролом из 2–3 плит (`960..1440` ед.) — на глубине `1660..2490` ед. Поэтому пол на `-832` виден целиком как пол комнаты/подвала `[DOCUMENTED]`.
2. **Яркие белые снежные стены шахты от `-128` до `-896`:**
   - `build.cjs:40-41`: четыре окружающих плиты (`[-3000,-1200]`, `[1200,3000]` и т.д.) имеют диапазон `z = -896..-128` и материал `snow = 'mod_radiant_snow_default_001'` (`mats.txt:566`).
   - `slab()` (строки 13, 28–31) меняет материал **только на верхней грани (`face 0`)** на `materials/wc_frost/court.vmat`, оставляя все вертикальные грани (включая внутренние стенки провала и дублирующего `support`-меша на `-896..-129`) светлым снегом `mod_radiant_snow_default_001.vmat`.
3. **Прямой свет и отсутствие теней от плит:**
   - `build.cjs:57`: у всех 25 `func_brush` выставлено `"disableshadows" "string" "1"`.
   - `global-light.txt`: `env_global_light` светит под углом `angles "66 330 0"` (почти вертикально внутрь колодца) с `lightscale "5.000000"`, `ambientscale1 "1.750000"`, `ambientcolor1 "84 142 254 0"`.
   - `dota-lighting.txt`: `light_scale_day "5.000000"`, `ambient_scale_day "1.750000"`, `fog_height_day "0"`.
   - `footer.txt:47-50`: в `worldspawn` выключен высотный туман (`"AllowHeightFog" "string" "0"`, при этом уже заложен `"HeightFogAdjustment" "string" "-160"`!).
4. **Наследие старой модели:** `content/dota_addons/winter_coop/models/wc_et/pit.vmdl` ссылается на `materials/models/solids/black.vmat` (`mats.txt:19263`), но после перехода на Hammer `func_brush` (`7858463`) эта модель в `elder_titan.lua` не используется `[DOCUMENTED]`.

### Замечание 2.2 — «Предупреждение разрушения плиты выглядит слишком примитивно»
`titan_floor.lua:61-65` `[DOCUMENTED]`: выставляется только плоский желтовато-оранжевый тинт `SetRenderColor(255, 136, 68)` и одна статичная частица `elder_titan_echo_stomp_cracks.vpcf`. Нет ни нарастающего дрожания/проседания кисти, ни пыли по швам, ни локального звука/дрожания камеры, ни тумана на кромке обрушенной дыры.

### Замечание 2.3 — «При восстановительном топоте плиты мгновенно появляются на местах»
`titan_floor.lua:133-149` `[DOCUMENTED]`: `F.restoreAll` в одном тике ставит `t.brush:SetAbsOrigin(t.home)` и вызывает `Enable` без анимации, задержки волны, пыли, оседания и звука.

---

## 3. Разделение работ и замороженный контракт Part A ↔ Part B

### Замороженный контракт (не изменять при параллельной работе)

| Параметр контракта | Значение | Владелец |
|---|---|---|
| Имена кистей | `et_tile_<gx>_<gy>`, `gx, gy ∈ [-2, 2]` (25 шт.) | Part B (сохраняет) / Part A (читает) |
| Позиция покоя кисти `t.home` | `(480*gx, 480*gy, -168)` (верх `-128`, толщина `80`, низ `-208`) | Part B / Part A |
| Навигационный лист | `materials/tools/dota_nav_walkable.vmat`, `z = -131..-129`, `±1200` | Part B (не трогать, `GNV/VHCG/TRM` байт-в-байт) |
| Гарантированный ход кисти вниз | Свободный зазор не менее `960` ед. под `t.home.z` (до `z = -1128` и глубже); `t.brush` скрывается (`Disable`) после опускания на `dropOffset = 820` `[П]` (низ кисти `-1028`, верх `-988` — глубоко под туманом и вне прямой видимости) | Part B (глубина шахты) / Part A (`dropOffset`) |
| Опора визуальной кромки | На глубине `-128..-288` (`160` ед.) допускается тёмная каменная кромка; ниже `-288` — чёрная безбликовая/неосвещённая шахта до `z <= -2048` | Part B |
| Точка отсчёта тумана пропасти | Lua-слой тумана размещается на `z = -240..-420` (над зоной, где исчезает падающий герой `z = -448` при `dropDepth = 320` и ниже кромки целых плит `-208`) | Part A |
| Ключ-флаг возможности наклона `func_brush` | `ET.CFG.allowBrushTilt = false` до L4-подтверждения (риск сломать освещение/нормали/рендер `func_brush` в Source 2 `[TECH_LIMITATION]`) | Part A |
| Интерфейс `F.restoreAll(m, st, opts)` | Без `opts` (или `opts.animate == false`) — **мгновенный** возврат в `t.home` (`F.clear`, рестарт, fallback). С `opts = { animate = true, origin = Vector }` — анимированный подъём радиальной волной | Part A |

---

## 4. Part A: Удалённая Lua/VFX-реализация (Antigravity, НОЛЬ правок VMAP)

Затрагиваемые файлы: `elder_titan_cfg.lua`, `titan_floor.lua`, `elder_titan.lua`, при необходимости минимальные правки моков/тестов `tools/smoke_mock_dota.lua`. `winter_coliseum.vmap`, `winter_coliseum.vpk`, `map-generator/build.cjs` **НЕ редактируются**.

### A.1. Слой визуальной глубины пропасти на Lua (работает как с текущей картой, так и усиливает Part B)
1. **Затемняющий слой-заглушка под пролом (опциональный временный мост ДО Part B — по флагу `ET.CFG.spawnAbyssMist = true`):**
   - **Без новых VMAP/моделей:** при старте боя НЕ спавнить непрозрачные плоскости (иначе падающая кисть/герой визуально провалятся сквозь неё). Вместо этого использовать два уровня частиц:
     - **Подъаренный общий туман (`st.abyssFx`)** при наличии хотя бы 1 обрушенной плиты (2×2 сетка или 1 крупный эмиттер на `z = -340` под `±1200`), либо:
     - **Локальная кромка дымки пропасти (`t.chasmFx`)** на каждую обрушенную плиту (`t.center - Vector(0, 0, 120)`), уничтожается и освобождается при `F.restoreAll` / `F.clear`. Бюджет в худшем случае: `<= 25` эмиттеров (типично `<= 13`).
   - **Кандидаты частиц из индекса репозитория (`[DOCUMENTED]` в манифестах, но CP/цвет/альфа требуют L3/L4!):**
     - `particles/creatures/aghanim/aghanim_self_frost_mist.vpcf` (`CURRENT_ASSET_MANIFEST` в `assets.csv`, `[UNVERIFIED_VPK]` по CP и масштабу под 480 ед.).
     - `particles/generic_gameplay/winter_effects_snow_kickup.vpcf` (`CURRENT_ASSET_MANIFEST` в `assets.csv`, `[UNVERIFIED_VPK]` по CP).
     - Альтернатива после экспорта каталога Фазы 2: подобрать тёмный дымовой/бездонный VPCF с нулевым свечением (из `pak01_dir`).
   - **Честное ограничение `[TECH_LIMITATION]`:** частицы сами по себе НЕ заменяют геометрию Part B! Пока под `-832` лежит освещённый `mod_dire_temple_000_nowalk.vmat` и белые снежные стенки, сквозь полупрозрачную дымку всё равно будут угадываться углы «комнаты». Полное устранение эффекта помещения возможно только вместе с **Part B**.

### A.2. Многостадийное предупреждение разрушения и обрушение (`titan_floor.lua`)
Сохраняя строгий ref-counting по `t.warnings[key]`:
- Ввести `t.warnStartedAt` (время активации **первого** источника `key`), `t.warnFx = {}` (список всех активных партикл-индексов предупреждения), сохранив `t.crack = t.warnFx[1]` для обратной совместимости контракта и L2-проверок.
- **Единый безопасный трекинг через `Manager:trackParticle` / `Manager:releaseParticle`** (согласно регламенту очистки — никаких ручных `DestroyParticle` в обход `Manager`, нулевой риск double-release).
- **3 стадии по `elapsed = now() - t.warnStartedAt` (на `echoStompWindup = 1.6 с` `[П]`):**

| Стадия | Окно (`[П]`) | Визуал кисти `t.brush` | Частицы и звук |
|---|---|---|---|
| **1. Трещина (Fracture)** | `0.00–0.55 с` | Лёгкий холодно-серый сдвиг `(215, 210, 205)` вместо примитивного жёлтого `(255, 136, 68)`; микро-дрожь `Z ±2` ед. | `elder_titan_echo_stomp_cracks.vpcf` `[PRACTICALLY_CONFIRMED в pak01_dir]` на `t.center + (0,0,3)` (CP1 = `(240,240,0)`). Низкая затухающая пыль (опционально) |
| **2. Нестабильность (Instability)** | `0.55–1.15 с` | Затемнение `(182, 174, 166)`; нарастающая тряска `XY ±3..5`, `Z -4..+2`, проседание базовой высоты на `-4 → -10` ед.; периодическая пыль (1 раз в `0.28 с`, `<= 2` импульсов на плиту) | `particles/generic_gameplay/dust_impact.vpcf` (`base_manifest_2026` в `resource_references.csv`, `[UNVERIFIED_VPK]` по CP) по 4 углам/краям `t.center` |
| **3. Предобвал (Imminent)** | `1.15–1.60 с` | Глубокий оттенок растрескавшегося камня `(148, 136, 126)` (без жёлтого свечения); ускоренная дрожь `XY ±6`, проседание `-12 → -24` ед. (кисть физически начинает проваливаться под кромку соседних целых плит, обнажая тёмный скол `stone_path001_winter.vmat`) | Однократный `dust_impact.vpcf` + короткий локальный `ScreenShake(t.center, 2.5, 90, 0.25, 650, 0, false)` `[DOCUMENTED VScript API]` |

- **Наклон кисти (`SetAbsAngles`):** в Source 2 произвольный поворот `func_brush` может ломать освещение/нормали и ограничиваться AABB `[TECH_LIMITATION]`. Реализация предусматривает необязательный микронаклон `±1.5°` под флагом `ET.CFG.allowBrushTilt = false` (по умолчанию выключен до отдельной L4-проверки на 1 плите).
- **Перекрывающиеся замахи (`F.warn` / `F.cancel`):**
  - Повторный `F.warn(t, "k2")` при уже активном `"k1"` **не** перезапускает `t.warnStartedAt` и **не** дублирует `t.warnFx` / `t.crack`.
  - `F.cancel(t, "k1")` снимает только ключ `"k1"`; если `"k2"` ещё активен — дрожь, проседание и трещины продолжаются.
  - Снятие последнего ключа возвращает `t.brush:SetAbsOrigin(t.home)` (или не мешает `t.rise`, если плита ещё поднимается!), `SetAbsAngles(0,0,0)` (при `allowBrushTilt`), `SetRenderColor(255,255,255)`, чистит `t.warnFx` и `t.crack = nil`, `t.warnStartedAt = nil`.
- **Момент обрушения (`F.drop`):**
  - Если плита была в `t.rise`, немедленно обнуляет `t.rise = nil` и стартует падение **от текущей высоты `t.dropStartZ = t.brush:GetAbsOrigin().z`** (без телепорта обратно в `-168`!).
  - Спавнит `elder_titan_echo_stomp_debris_large.vpcf` `[PRACTICALLY_CONFIRMED в pak01_dir]` + `particles/generic_gameplay/dust_impact_large.vpcf` (`base_manifest_2026`, `[UNVERIFIED_VPK]` по CP).
  - Локальный `ScreenShake(t.center, 5.5, 110, 0.35, 780, 0, false)`.
  - Создаёт `t.chasmFx` (дымка кромки пропасти), если включён `spawnAbyssMist`.
  - `F.tick` (уже крутится на `0.03 с ≈ 33 Гц` в `elder_titan.lua:524-531`!) опускает кисть квадратично `dropOffset = 820` (`[П]`, глубже старых `768`, гарантированно ниже кромки дымки), после `k >= 1` вызывает `Disable` и ставит `t.hidden = true`. (Постоянное падение с лёгким дрожанием `XY ±2` в первые `0.15 с` усиливает ощущение отрыва плиты.)

### A.3. Физический анимированный подъём плит на восстановительный Echo Stomp (`titan_floor.lua` + `elder_titan.lua`)
1. **Вызов из `elder_titan.lua:295`:**
   ```lua
   local restored = Floor.restoreAll(st.manager, st, { animate = true, origin = r.pos })
   ```
   Все вызовы без `opts` (`F.clear`, `m:abort`, `m:restart`, смерть босса, аварийный fallback при пропавшей кисти) остаются **мгновенными** (`t.brush:SetAbsOrigin(t.home)`, `Enable`, `t.state = "solid"`).
2. **Мгновенная логическая целостность (нулевое изменение принятых правил боя):**
   - Внутри `F.restoreAll(..., { animate = true, origin = r.pos })`:
     - сразу снимаются `t.warnings`, `t.warnFx`, `t.chasmFx`;
     - сразу выставляются `t.collapsed = false`, `t.openAt = nil`;
     - сразу вызываются `m.world:setUnavailableZone(id, nil)` и `m.objects:removeHazard(id, "restored")`;
     - `F.support` мгновенно возвращает `true` → герои **не** падают в восстанавливаемую плитку! Высоту героев (`SetAbsOrigin`) при подъёме **не** трогать, чтобы не конфликтовать с `modifier_wc_et_stun` и контроллерами движения.
3. **Радиальная волна и профиль движения (`t.state = "rising"`, `t.rise = { startAt, duration, startZ, settledFx }`):**
   - Параметры `[П]` в `elder_titan_cfg.lua`:
     - `riseStartOffset = 768` (или фактический текущий `z`, если плита не успела скрыться);
     - `riseDuration = 0.80` с;
     - `riseWaveSpeed = 2400` ед./с, `riseMaxDelay = 0.55` с (`delay = min(0.55, dist2D(t.center, origin) / 2400)`);
     - `riseOvershoot = 24` ед. (верх временно поднимается до `z = -104`, обнажая каменный фасочный бортик `stone_path001_winter.vmat`, и не конфликтует с невидимым `dota_nav_walkable` на `-131..-129`);
     - `risePeakU = 0.76` (доля времени на подъём до пика; оставшиеся `0.24` — тяжёлая осадка до `t.home.z`).
   - **Стадия ожидания задержки (`time < rise.startAt`):** если кисть была `hidden = true`, оставить её скрытой (`Disable`), чтобы не мелькала глубоко внизу до начала своей волны.
   - **Старт подъёма (первый тик при `time >= rise.startAt`):**
     - `t.brush:SetAbsOrigin(Vector(t.home.x, t.home.y, rise.startZ))`
     - `input(t, "Enable")`, `t.hidden = false`
     - Выброс пыли/обломков из пролома (`dust_impact_large.vpcf`, опционально `primal_beast_trample_shockwave_aoe_ring.vpcf` — `[UNVERIFIED_VPK]`) + опционально звук каменного гула (см. §6, без выдумывания несуществующих имён!).
   - **Кривая по `u = clamp((time - rise.startAt) / riseDuration, 0, 1)`:**
     - При `u < 0.76`: кубический ease-out `s = u / 0.76`, `e = 1 - (1 - s)^3`, `z = rise.startZ + (t.home.z + riseOvershoot - rise.startZ) * e`. (Плита преодолевает кромку пола `-128` примерно за `~0.42–0.46 с`, минимизируя визуальное расхождение с ногами героев, стоящих на ней!)
     - При `u >= 0.76`: плавная осадка `s = (u - 0.76) / 0.24`, `e = s * s * (3 - 2 * s)`, `z = t.home.z + riseOvershoot * (1 - e)`.
   - **Фиксация (`u >= 1`):**
     - `t.brush:SetAbsOrigin(t.home)`, `SetRenderColor(255,255,255)`, `t.rise = nil`.
     - Короткий пылевой выхлоп осадки (`winter_effects_snow_kickup.vpcf` / `dust_impact.vpcf`, `[UNVERIFIED_VPK]`) + мягкий `ScreenShake(t.center, 2.0, 80, 0.18, 600, 0, false)` (с троттлингом не чаще 1 раза на 0.12 с, чтобы не суммировать 25 трясок).
     - Переход `t.state = next(t.warnings) and "warning" or "solid"`. Если за время подъёма пришёл новый замах цикла 2 (`F.warn`), предупреждение корректно активирует трещины без потери подъёма (если `t.state == "rising"`, `F.warn` записывает `t.warnings[key] = true` и не сбрасывает `t.rise`, а трещины привязывает к `t.home` после завершения подъёма либо сразу после посадки!).
4. **Крайние случаи:**
   - **Abort / restart / смерть босса во время `rising`:** `F.clear` → `F.restoreAll(m, st)` (без `opts`) мгновенно ставит `t.home`, чистит `t.rise`, `t.chasmFx`, `t.warnFx`, `t.crack`, нулевые утечки.
   - **Повторный `F.drop` во время `rising`:** разрешён (уже цикл 2), обнуляет `t.rise`, начинает падение с текущего `z` кисти (без скачка в `-168`).
   - **Повторный `F.restoreAll` во время `rising`:** обновляет `t.rise` только для реально `collapsed` плит, не сбрасывая уже поднимающиеся (или мгновенно завершает при `animate == false`).

### A.4. Влияние на существующие L2-тесты (`tools/smoke_mock_dota.lua`)
При реализации Part A нужно явно обновить (не ломать вслепую!):
- Строки `1054, 1056, 1064` (`L2_ET_SINGLE`): проверяют `tile.brush.tint[2] == 136` — обновить под новый стартовый цвет стадии 1 (`210`) и добавить проверку смены стадий 1→2→3 (`z < -168` до `F.drop`).
- Строки `1532, 1674` (`L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD`, `Case 2b`): проверяют `z == -168` **сразу** после `finishRestorative`. Обновить на: (1) сразу после `finishRestorative`: `open == 0`, `support == true`, `state == "rising"` (либо `"solid"` если ещё ждёт задержки, но `collapsed == false`), `unavailableZones` пусто; (2) после промотки `riseMaxDelay + riseDuration + 0.05`: все 25 кистей `state == "solid"`, `not hidden`, `z == -168`.
- `L2_ET_SINGLE` строка `1095` вызывает `F.restoreAll(m, st)` без `opts` — обязан по-прежнему восстанавливать **мгновенно**!
- В моке `func_brush` (строки 611–632) добавить заглушки `ScreenShake`, `SetAbsAngles` (для проверки возврата к `0,0,0` при флаге), трекинг `chasmFx` и счётчик `Enable/Disable`.

---

## 5. Part B: Неизбежные локальные Hammer/VMAP операции (Codex)

**Файлы:** `map-generator/build.cjs`, новый/существующий тёмный материал (при необходимости `map-generator/frost.cjs` → `content/dota_addons/winter_coop/materials/wc_frost/abyss.vmat` + `.tga`), `content/dota_addons/winter_coop/maps/winter_coliseum.vmap`, `game/dota_addons/winter_coop/maps/winter_coliseum.vpk`.

### B.1. Точечные изменения в `build.cjs` (закрывает Замечание 2.1 навсегда)
1. **Углубить шахту с `-832` до `z = -2048` (`1920` ед. от поверхности `-128`):**
   - Удалить светлую каменную плиту-«пол комнаты» на строке 45: `slab(-1200,1200,-1200,1200,-896,-832,rock,...)`.
   - Заменить её на тёмный глубокий колодец `[-1200, 1200] × [-1200, 1200]`, идущий от `z = -288` до `z = -2048` (четыре вертикальные внутренние облицовочные стенки толщиной `16–32` ед. **внутрь** периметра или снаружи впритык за `±1200`, чтобы не перекрыть ход `func_brush` ±1200! — **проверить координаты, чтобы `et_tile_±2_±2` не цепляли стенки по `±1200`!** Правильно: размещать внутреннюю грань облицовки ровно на `±1200`, тело стенки наружу `1200..1232` или убирать `snow` из зоны `±1200`).
2. **Убрать белые снежные стенки внутри провала (`-128..-896`):**
   - Для четырёх окружающих плит (`build.cjs:40-41`) либо заменить материал вертикальных граней, обращённых внутрь `±1200`, на тёмную скалу `materials/blends/mod_dire_rockwall_000.vmat` (`mats.txt:486`) или `materials/blends/trench_dire000.vmat` (`mats.txt:658`) на верхнем поясе `-128..-288` (`160` ед. глубины — видимый толстый срез породы!), а ниже `-288` до `-2048` облицевать **полностью чёрным неосвещённым материалом**:
     - Кандидат 1 (уже в `mats.txt:19263` и `pit.vmdl`): `materials/models/solids/black.vmat` (`[UNVERIFIED_VPK]` — проверить в Hammer/L3, не даёт ли блика/серого амбиента).
     - Кандидат 2 (уже в `mats.txt:863`): `materials/dev/black.vmat` (`[UNVERIFIED_VPK]` — проверить поведение в компилируемой карте, нет ли предупреждений `dev/`).
     - Кандидат 3 (надёжный контролируемый): кастомный `materials/wc_frost/abyss.vmat` на шейдере `unlit.vfx` (абсолютно чёрная 16×16 текстура, без спекуляра и без освещения; проверить в L3 компиляторе Dota 2, поддерживается ли `unlit.vfx` в текущем `resourcecompiler` `[HYPOTHESIS]`!).
3. **Заблокировать прямой свет внутри шахты:**
   - Разместить горизонтальный барьер света или проверить `materials/tools/toolsblocklight.vmat` (`mats.txt:27578`) — **осторожно:** не ставить его над `-128`, чтобы не затемнить сами плиты и героев! Если `toolsblocklight` не подходит для динамических кистей, **полностью полагаться на `unlit`-чёрный материал шахты** (ему свет безразличен).
   - **НЕ включать глобально `AllowHeightFog = "1"`** на всей карте без визуальной проверки — это может залить туманом лестницы/комнаты на `z = -320..0`! Если пробовать height fog, то только с порогом строго ниже `-208` (`HeightFogAdjustment` / `fog_height_day`) и отдельной проверкой L3/L4. Проверить в L3, работает ли `fog_volume` (`materials/tools/fogvolume.vmat`, `mats.txt:27558`) внутри Dota 2 (часть документации относится к CS2/HLA `[HYPOTHESIS]`).
4. **Проверка `world_bounds` (`world-bounds.txt`):** `min "-6200 -6200 0" / max "6200 6200 0"` — проверить в L3, не обрезается ли отрисовка/камера/отсечение (frustum/PVS) шахты на `-2048`.
5. **Сохранить `func_brush` и `dota_nav_walkable`:**
   - 25 `et_tile_<gx>_<gy>` оставить в `t.home = (480*gx, 480*gy, -168)` с `ScriptedMovement="1"`.
   - Опционально в L3 проверить, допустимо ли убрать `disableshadows="1"` (скорее всего оставить `"1"`, чтобы движущаяся плита не давала грязных запечённых теней на соседей `[HYPOTHESIS]`).
   - Пересобрать `winter_coliseum.vmap` → `winter_coliseum.vpk` (`resourcecompiler -f -noassetbuild`), **обязательно сверить байт-в-байт `GNV`, `VHCG`, `TRM`**, проверить `ResourceInfo` на 25 кистей и отсутствие коллизии ниже `-128`, зафиксировать новый SHA-256 VPK в `ELDER_TITAN_FLOOR_R7.md` и поставить пакет атомарно (VMAP + VPK + `abyss.vmat_c` если создан + Lua).

---

## 6. Реестр `[UNVERIFIED_VPK]` ресурсов для каталога / L3 (Codex)

| Ресурс / свойство | Статус до L3 | Что проверить в `pak01_dir` / `ResourceInfo` |
|---|---|---|
| `particles/generic_gameplay/dust_impact.vpcf` | `base_manifest_2026` (`resource_references.csv`), `[UNVERIFIED_VPK]` в локальном клиенте | Существование, CP0 (точка), CP1 (масштаб/направление?), цвет, длительность (не зациклена ли!) |
| `particles/generic_gameplay/dust_impact_large.vpcf` | `base_manifest_2026` (`resource_references.csv`), `[UNVERIFIED_VPK]` | То же + читаемость масштаба на плите `480×480` |
| `particles/generic_gameplay/winter_effects_snow_kickup.vpcf` | `CURRENT_ASSET_MANIFEST` (`assets.csv`), `[UNVERIFIED_VPK]` | То же + контраст на светлом `court.vmat` |
| `particles/creatures/aghanim/aghanim_self_frost_mist.vpcf` | `CURRENT_ASSET_MANIFEST` (`assets.csv`), `[UNVERIFIED_VPK]` | То же + не слишком ли яркий/белый (для бездны нужна тёмная дымка, а не сияние) |
| `particles/units/heroes/hero_primal_beast/primal_beast_trample_shockwave_aoe_ring.vpcf` | `CURRENT_ASSET_MANIFEST` (`assets.csv`), `[UNVERIFIED_VPK]` | То же + CP1 радиуса при всплытии плиты |
| Звук каменного скрежета / гула при трещине и подъёме плиты | `[UNVERIFIED_VPK]` (не придумывать имя!) | Выбрать реальный существующий `soundevent` из `game_sounds_elder_titan.vsndevts_c`, `game_sounds_tiny.vsndevts_c` или `game_sounds_earthshaker.vsndevts_c` |
| `materials/models/solids/black.vmat`, `materials/dev/black.vmat`, `unlit.vfx` | В `mats.txt`, `[UNVERIFIED_VPK]` поведение под `env_global_light` | Отсутствие бликов, серого амбиента и ошибок `resourcecompiler` |
| `fog_volume` / `AllowHeightFog` в Dota 2 | `[HYPOTHESIS]` | Работает ли в актуальной сборке Dota 2 без засветки арены |

*(Уже подтверждены локальным `pak01_dir` в `ELDER_TITAN_FLOOR_R7.md`: `elder_titan_echo_stomp_cracks.vpcf`, `elder_titan_echo_stomp_debris_large.vpcf` `[PRACTICALLY_CONFIRMED]`.)*

---

## 7. Критерии приёмки (`L2`, `L3`, `L4`) и антиформализм

### `L2_MOCK_LUA`
- Ref-counting предупреждения: перекрытие `F.warn(t,"a")` + `F.warn(t,"b")` не дублирует `warnFx` и не перезапускает `warnStartedAt`; `F.cancel(t,"a")` оставляет тряску/проседание/трещины активными; `F.cancel(t,"b")` полностью сбрасывает `t.home`, `SetRenderColor(255,255,255)`, `warnFx`, `crack`.
- 3 стадии предупреждения дают монотонное изменение цвета и проседания (`z_stage3 < z_stage2 < z_stage1 <= -168`) без жёлтого `(255,136,68)`.
- `F.restoreAll(m, st)` (без `opts`) — мгновенный возврат в `-168`, `state == "solid"`.
- `F.restoreAll(m, st, { animate = true, origin = r.pos })`:
  - Мгновенно: `open == 0`, `F.support == true`, `unavailableZones` и `et_chasm` удалены, `chasmFx` освобождены.
  - Во время волны: ближняя плита стартует раньше дальней (радиальный порядок `delay(near) < delay(far)`), скрыта до `startAt`, проходит пик `z > -168` (`overshoot`) и фиксируется точно на `z == -168`, `state == "solid"`.
  - Новый `F.warn` во время `rising` не теряется и не ломает подъём; `F.drop` во время `rising` падает от текущего `z` (без скачка в `-168`).
  - `m:abort` / `m:restart` / смерть босса в середине `warning`, `dropping`, `rising` → 0 double-destroy/double-release, 0 утечек `chasmFx`/`warnFx`, все 25 кистей `not hidden`, `z == -168`, `state == "solid"`.
- Регрессия всех боевых инвариантов (§1): 0 изменений в `>50%`, возврате стаков, `cancelStaleStomps`, Natural Order, 3 Earth Splitters.

### `L3_ENGINE_TECH` (после Part B)
- Все ресурсы §6 проверены в `pak01_dir` / `ResourceInfo`.
- `winter_coliseum.vmap` скомпилирован без новых ошибок `resourcecompiler`; `GNV`, `VHCG`, `TRM` байт-в-байт прежние.
- В `ResourceInfo`: 25 `func_brush` на `(480gx, 480gy, -168)`, отсутствует плита на `z = -832`, глубина шахты `>= 1900` ед.

### `L4_AUTHOR_PLAYTEST` (только владелец, антиформализм)
- **Антиформализм:** число созданных частиц (`createdFx > 0`), вызовы `SetRenderColor` / `ScreenShake` / `SetAbsOrigin` сами по себе **НЕ** доказывают качество. Оценивается только живой вид с игровой камеры (~60°):
  1. Открыть **1 плитку** и **кластер 3×3 (9 плиток)**: с обычной и максимальной дистанции камеры под полом видна **тёмная бездонная пропасть** (ни пола комнаты, ни белых снежных стенок, ни бликов).
  2. Вызвать топот духов: различимы **3 фазы предупреждения** (трещины → дрожь + пыль → тёмный скол и проседание), на светлом снегу `court.vmat` читаемо и не выглядит «плоским жёлтым прямоугольником»; обломки и дымка кромки убедительны.
  3. Проверить перекрытие двух духов на одной плите и отмену при восстановительном топоте — нет мигания, зависших трещин или залипших проседаний.
  4. Довести до `>50%` (или вызвать `boss.extra.et_restorative_stomp`): плиты **поднимаются плавной радиальной волной** от Титана из глубины с коротким выбросом/осадкой, пылью и звуком (без рывков сети/дёргания камеры), стыки снова бесшовны, герои не проваливаются при беге по поднимающимся плитам.
  5. Проверить 2–4 игроков (если возможно) на отсутствие фризов/дёрганья интерполяции при массовом подъёме 13+ кистей и сделать `-wc boss restart` + `-wc boss stop`.
  6. **Особые контрольные точки Source 2 из аудита `wc-source2` (обязательно проверить на L3/L4):**
     - `dota-lighting.txt` (`fog_start_day=1080`, `fog_end_day=4500`, `fog_color_day="164 239 255"`): проверить, не высветляет ли голубой туман дно чёрной шахты на `z=-2048` (если да — использовать локальное затемнение или `unlit.vfx` + `WC_ABYSS_MAT`).
     - `materials/models/solids/black.vmat`: проверить в `resourcecompiler` (L3) и под `env_global_light` (L4) отсутствие предупреждений и бликов; при бликах переключить `WC_ABYSS_MAT=materials/wc_frost/abyss.vmat` (`unlit.vfx`).
     - `aghanim_self_frost_mist.vpcf` (`spawnAbyssMist`): проверить, не светится ли белым/голубым поверх чёрной пропасти (при необходимости отключается одним флагом `spawnAbyssMist = false`).
     - `dust_impact.vpcf`, `dust_impact_large.vpcf`, `winter_effects_snow_kickup.vpcf`: подтвердить в L3/L4, что не зациклены и корректны без явного `CP1`.
     - Визуальное рассогласование мгновенного `F.support` на дальних плитах (до `0.97 с` для неоглушённых героев вне радиуса `850` + краткий `24u` overshoot) и зазор `cracksFx` при проседании `-24u` в стадии 3.
     - Звуковой микс `Hero_ElderTitan.EarthSplitter.Cast`/`Destroy` на фазе 3 и подъёме плит: проверить, не путается ли телеграф с реальным `Earth Splitter` (после полного экспорта `soundevents_index.json` заменить на отдельный каменный скрежет/удар).
