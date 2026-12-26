# Наполнение карты Winter Coop — Визуальный каталог ресурсов Frostivus / Зима и варианты освещения (ЧЕРНОВИК ДЛЯ СХЕМЫ ВЛАДЕЛЬЦА)

> **Статус:** Черновик исследовательского каталога по реальному патчу Dota 2 **`7052`** (`local_vpk_cache/auto-7052-v2`).  
> **Важно:** Окончательная расстановка декораций, зонирование и выбор художественной схемы освещения **НЕ утверждаются агентами** — документ подготовлен как справочная база с точными размерами карты, проверенными путями VPK и габаритами пропов под графические схемы владельца.

---

## 1. Аудит незаполненных пространств текущей карты (`inner_5280`)

Источник: `files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs` (`inner_5280`, `worldBoundsHalf = 6144`, `courtHalf = 2880`, `etGrid = 11×11 × 480`).  
**Текущее состояние декора:** `0` `prop_static`, `0` факелов/жаровен, `0` `light_dynamic`, `0` `env_cubemap`, `0` `post_processing_volume`. Кроме того, `build.cjs:48-52` перекрывает верхнюю грань (face 0) всех не-`rock` плит одним плоским `materials/wc_frost/court.vmat` (без normal map и specular).

| Зона карты | Координаты (локальные / мировые) | Габариты (Ш × Г × В, ед.) | Верх Z | Текущее состояние / незаполненный потенциал |
| :--- | :--- | :--- | :--- | :--- |
| **Боевое ядро (`11×11` плит Титана)** | `[-2640, 2640]²` | `5280 × 5280 × 80` (`121` плита `480×480`) | `-128` | Игровая зона боя — силуэты должны оставаться чистыми; нужен PBR-рельеф пола без перегруза читаемости телеграфов. |
| **Неразрушаемый обод (4 стороны)** | `±2640..±2880` по периметру | Ширина `240` (внешний контур `5760×5760`) | `-128` | Полностью пустой бордюр (нет угловых столбиков, кромки льда/сосулек, ориентиров). |
| **Шахта пропасти** | Стенки `±2640..±2704`, дно Z `-2048` | Глубина `1760` (`1920` ниже `-128`) | `-2048` | Глухая чёрная шахта (`black.vmat`) без сосулек на кромке, скальных рёбер и глубинного тумана. |
| **4 рампы внешнего кольца** | Лок. `y = 2880..3680`, расширение `±2880 → ±3680` | `5760 → 7360 × 800`, подъём `128` (`9.1°`) | `-128 → 0` | Голые трапеции без боковых парапетов, фонарей, баннеров и сугробов. |
| **4 снежные террасы-кромки** | Лок. `y = 3680..3880` | `7360 → 7760 × 200` | `0` | Пустая полоса по всему периметру между рампами и стенами. |
| **8 боковых снежных крыльев** | Лок. `x = ±[1000..3880→4880]`, `y = 3880..4880` (`±1280` у Юга) | Глубина `1000`, ширина `2880→3880` (С/З/В) / `2600→3600` (Ю) | `0` | **Крупнейшие пустые открытые зоны кольца!** Нет елей, сугробов, ледяных шипов, домиков, костров. |
| **8 стен периметра + 56 контрфорсов** | Стены `y = 4880..5168` (`288` толщ.); 56 столбов с шагом `520` | Стена `H=512`, контрфорсы `140×190×583` (7 на сторону × 8) | `512 / 583` | **56 абсолютно голых прямоугольных блоков** без факелов, бра, жаровен, знамён и колонн. |
| **4 дверных проёма комнат** | Лок. `x = [-560, 560]`, фланги `y = 3860..4090` | Проход `1120` шир., фланги `H=361` | `361` | Пустые проёмы без арок, ворот, козырьков и направляющих фонарей. |
| **Северная комната (`+Y`)** | `[-1000,1000] × [3880,5440]` + 4-ступенчатый подиум (`1070×780 → 860×555`, Z `+36`) | **`2000 × 1560`** | `0` (`+36`) | Пустой 4-ступенчатый подиум — идеально под главную ёлку `frostivus_ancient` (`635×694×622`) или трон/алтарь Старого Года. |
| **Западная (`-X`) и Восточная (`+X`) торговые комнаты** | Лок. `[-1000,1000] × [3880,5440]` | **`2000 × 1560`** каждая | `0` | Абсолютно пустые каменные коробки без прилавков, шатров, ковров, полок, тёплого света и декора торговцев. |
| **Стартовый зал (Юг, `-Y`)** | Верхняя терраса `2560×650` (Z `+4`), 6 ступеней (`384`), низ `2560×866` (Z `-96`) | **`2560 × 1900`** | `+4 → -96` | **4 пустых постамента** (`216×216`, Z `+16`) на верхней террасе + низкая задняя видовая стена (`H=169` вместо `436`) с обзором за пределы арены. |
| **4 внешних диагональных угла** | За стенами `|x|>5024 / |y|>5168` до `±6144` | `~1000 × 1000+` на угол | Пустота | Открытая видовая зона для силуэтов зимнего леса, скал, башен зимней деревни и ночного неба. |

---

## 2. Проверенный каталог ресурсов патча `7052` (с реальными габаритами `vmdl_meta.json`)

Все пути ниже верифицированы дословно в `vpk_paths.txt` (105 920 путей патча `7052`). Габариты `Ш × Г × В` (в юнитах Hammer) вычислены напрямую из `bounds_min`/`bounds_max` (`vmdl_meta.json`).

### 2.1. Frostivus и праздничные объекты (габариты подтверждены в `vmdl_meta.json`)

| Путь VPK | Ш × Г × В (ед.) | Особенности (скины, пивот, анимации, аттачменты) |
| :--- | :--- | :--- |
| `models/props_frostivus/frostivus_ancient/frostivus_ancient.vmdl` | **635 × 694 × 622** | Главная праздничная ёлка Frostivus; `attach_treebase`, `attach_ornament`. Помещается на Северный подиум (`1070×780`) с запасом ~200 ед. |
| `models/props_frostivus/frostivus_ancient/frostivus_ancient_snow.vmdl` | **345 × 279 × 400** | Снежная шапка-оверлей от Z `+165` (в пару к `frostivus_ancient`). |
| `models/props_frostivus/frostivus_ancient/frostivus_igloo.vmdl` | **178 × 125 × 73** | Низкое снежное иглу (`igloo.vmat` + `igloo_add.vmat`). |
| `models/props_frostivus/frostivus_ancient/radiant_tower003_tinsel.vmdl` | **144 × 137 × 251** | Мишура/гирлянда-оверлей от Z `+104` (под `radiant_tower001.vmdl`). |
| `models/props_frostivus/frostivus_snowman.vmdl` | **117 × 154 × 165** | Снеговик Frostivus; `attach_hitloc`, `attach_mouth`, анимация `spawn` (1.0 с). |
| `models/props_tree/frostivus_tree.vmdl` | **220 × 227 × 324** | Нарядная зимняя ель; почти 1:1 по основанию к постаментам Стартового зала (`216×216`). |
| `models/props_winter/present_centered.vmdl` | **86 × 85 × 112** | **2 скина** (`0`, `1` — синий/красный), анимации `present_spawn`/`present_idle_frostivus`. **Пивот по центру высоты (`min.z = -45.3`) — при постановке на пол поднимать Z!** |
| `models/items/tiny/frozen_stonehenge/frozen_stonehenge_weapon_frostivus.vmdl` | **111 × 111 × 277** | Заиндевевший праздничный обелиск/ёлочка (`attach_star`). |

### 2.2. Зимняя природа, снег и лёд (габариты подтверждены)

| Путь VPK | Ш × Г × В (ед.) | Особенности |
| :--- | :--- | :--- |
| `models/props_tree/tree_pine_01_heavysnow.vmdl` | **173 × 173 × 331** | Плотная заснеженная ель (bodygroups: целая / пень). |
| `models/props_winter/snowdrift_001.vmdl` | **114 × 238 × 67** | Низкий сугроб к стыкам стен и углов. |
| `models/props_winter/snowdrift_002.vmdl` | **150 × 406 × 94** | Средний вытянутый сугроб. |
| `models/props_winter/snowdrift_straight_lrg.vmdl` | **178 × 522 × 223** | Высокий снежный вал вдоль длинных стен. |
| `models/props_winter/ice_spike_lrg.vmdl` | **101 × 91 × 220** | Крупный ледяной шип (холодный акцент). |
| `models/props_winter/ice_spike_med.vmdl` | **117 × 44 × 159** | Средний ледяной шип в кластер к `ice_spike_lrg`. |
| `models/props_winter/icicle_01.vmdl` | **19 × 38 × 65** | **Пивот сверху (`min.z = -64.0`)** — свисает вниз с кромки пропасти / карнизов. |
| `models/props_nature/cliff_wall001_snow.vmdl`..`004_snow.vmdl` | **138–292 × 208–453 × 176–309** | Снежные скальные стенки (по 2 скина) для маскировки прямых углов. |
| `models/props_debris/riveredge_rocks_small001_snow.vmdl` | **119 × 108 × 47** | Низкие заснеженные камни. |

### 2.3. Архитектура, Колизей, Дворец Crownfall и торговые комнаты (габариты подтверждены)

| Путь VPK | Ш × Г × В (ед.) | Особенности и ловушки пивота |
| :--- | :--- | :--- |
| `models/events/crownfall/survivors/architecture/palace/cf_palace_brazier.vmdl` | **104 × 88 × 198** | Напольная жаровня — отличный якорь тёплого света у проёмов, подиума и контрфорсов. |
| `models/events/crownfall/survivors/architecture/palace/cf_palace_banner_a_static.vmdl` | **88 × 0 × 517** | Плоский баннер, **пивот сверху (`min.z = -517`)** — высота точно под стены `512–583`. |
| `models/events/crownfall/survivors/architecture/palace/cf_palace_new_column_large_a_w_brazier.vmdl` | **270 × 270 × 1431** | Гигантская колонна (`1431` выс.!), 2 аттачмента `brazier_left/right`. |
| `models/events/crownfall/survivors/imperia_throne/imperia_throne.vmdl` | **1157 × 1117 × 913** | Монументальный трон (больше Северного подиума 1:1 — требует масштабирования при использовании). |
| `models/props_stone/colosseum_wall/colosseum_wall001.vmdl`..`005.vmdl` | **140–270 × 159–243 × 402–414** | Сегменты и углы каменной стены Колизея (2 скина, утоплены Z `-257..+157`). |
| `models/props_structures/radiant_tower001.vmdl` | **191 × 191 × 302** | Каменная башня-основа под `radiant_tower003_tinsel.vmdl`. |
| `models/props_generic/gate_wooden_closed_01.vmdl` | **414 × 349 × 455** | Тяжёлые деревянные ворота. |
| `models/props_debris/secret_shop001.vmdl` | **299 × 191 × 173** | Прилавок-навес Потайной лавки (свободно входит в комнаты `2000×1560`). |
| `models/props_debris/shop_set_box001.vmdl` | **79 × 105 × 30** | Ящик торговца. |
| `models/props_debris/lantern001.vmdl` | **28 × 28 × 97** | Фонарь с цикличной анимацией `lantern001_idle` (0.8 с). |
| `models/props_generic/barrel_01.vmdl` | **82 × 82 × 130** | Бочка для торговых комнат. |

---

## 3. Короткий список из 36 новых верифицированных VPK-моделей для PNG-каталога Codex

Эти 36 моделей подтверждены в `vpk_paths.txt` патча `7052`, но ещё не экспортировались в `vmdl_meta.json`. На следующем батче Codex они дадут точные габариты + офлайн контакт-листы PNG (фронт/бок/верх), чтобы владелец мог выбрать объекты визуально:

- **Frostivus и праздники (10):** `frostivus_treasure_chest.vmdl`, `elon_sled.vmdl`, `frostivus_ancient_bare.vmdl`, `frostivus_ancient_decorations.vmdl`, `frostivus_candy.vmdl`, `present.vmdl`, `banner_radiant_winter.vmdl`, `logo_radiant_winter_large.vmdl`, `carnival_radiant_stringlights_01.vmdl`, `carnival_lightpole_stringlights_radiant.vmdl`.
- **Зимняя природа и деревня (9):** `tree_pine_02_heavysnow.vmdl`, `tree_pine_snow_01.vmdl`, `tree_oak_snow_01.vmdl`, `cliff_wall005_snow.vmdl`, `snowdrift_003.vmdl`, `ice_spike_sml.vmdl`, `snow_village_building_1.vmdl`, `snow_village_tower_1.vmdl`, `tuskhouse01.vmdl`.
- **Архитектура, арки, факелы, парапеты (9):** `cf_palace_new_column_large_a.vmdl`, `cf_palace_new_column_large_a_w_sconce.vmdl`, `cf_palace_outer_wall_a_front_arch.vmdl`, `cf_palace_hall_door.vmdl`, `cf_throne_room_entrance.vmdl`, `sconce_coloseum_000.vmdl`, `torch001.vmdl`, `ramp_wall_lft_001b_snow.vmdl`, `stone_guard_statue_001.vmdl`.
- **Торговые комнаты и лавки (8):** `secretshop_radiant001.vmdl`, `sideshop_radiant001.vmdl`, `shopkeeper_store001.vmdl`, `shopkeeper_table001.vmdl`, `weapon_rack_00.vmdl`, `tent_01a.vmdl`, `carnival_rug.vmdl`, `carnival_firepit.vmdl`.
- **Плюс PNG-листы для 8 уже выгруженных ключевых объектов:** `frostivus_ancient`, `frostivus_tree`, `frostivus_snowman`, `present_centered`, `cf_palace_brazier`, `imperia_throne`, `secret_shop001`, `lantern001`.

---

## 4. Освещение, атмосфера и PBR-возможности (подтверждено по FGD и `arena_vmat_meta.json`)

### Подтверждённые сущности FGD (`7052`)
- **Есть в FGD:** `ent_dota_lightinfo`, `env_global_light`, `prop_static` (`dota.fgd`); `light_dynamic` (`base.fgd`); `env_cubemap` (`core/lights.fgd`); `post_processing_volume` (`postprocessing.fgd`). *(Работу `light_dynamic`, `env_cubemap`, `post_processing_volume` в Dota 2 нужно подтвердить в L3.)*
- **Отсутствуют в FGD:** `light_omni`, `info_overlay` — **не использовать** в генераторе карты.
- **Найденные дефекты текущего света:** расхождение угла азимута на 30° (`global-light.txt`: `66 330 0` vs `dota-lighting.txt`: `66 0 0`); `AllowHeightFog = "0"` в `footer.txt`; пустой `skybox_name ""` в `dota-lighting.txt`; `crownfall_palace_brazier_fire.vpcf` имеет `emits_deferred_light: false` (сам огонь не освещает стены без `light_dynamic`).
- **Главная причина «плоского» пола:** `court.vmat` не имеет ни `F_NORMAL_MAP`, ни `F_SPECULAR`, а текущие `snow`/`pave` в `build.cjs` используют старые бленды без карт нормалей (`mod_radiant_snow_default_001`, `stone_path001_winter`). Современные зимние бленды с `F_NORMAL_MAP + F_SPECULAR + F_PARALLAX_MAP_ON_3`: `mod_radiant_winter_000.vmat`, `mod_radiant_winter_path_000.vmat`, `snowstrips_blend_000.vmat`, `cf_palace_floor_tiles_square.vmat`.

### Нейтральные варианты художественного освещения (на выбор владельца)

| Вариант | Концепция | Главные плюсы и риски для читаемости боя |
| :--- | :--- | :--- |
| **A. Лунный холод + тёплые жаровни** | Прохладный серебристо-синий свет на арене + тёплые янтарные пятна у проёмов, торговых комнат и постаментов Стартового зала. | Максимальный контраст силуэтов героев и телеграфов на приглушённом снегу; торговые комнаты мгновенно читаются как безопасные. |
| **B. Ясный праздничный Frostivus-день** | Светлый зимний Колизей, чистый дневной снег, мягкие лазурные тени. | Праздничное настроение и лёгкая навигация; риск — белые/голубые телеграфы слабее читаются на слишком ярком снегу. |
| **C. Сумерки + северное сияние** | Индиго-фиолетовый горизонт (`sky_darkmoon_01up`), `econ_weather_aurora.vpcf` за стенами, скользящий свет. | Атмосферная глубина и драматизм; риск — тёмные эффекты (Enigma и др.) могут сливаться со стенами и пропастью без баланса факелов. |

**Независимые опции к любому варианту:**
- Включить `AllowHeightFog "1"` ниже уровня `-128` в шахте пропасти (чтобы бездна читалась глубиной, а не плоским чёрным квадратом), оставив боевую поверхность чистой.
- Погода: текущий `particles/rain_fx/winter_terrain.vpcf` (уже проверен) либо более лёгкий `snow.vpcf` / `weather_frostivus_snow.vpcf` (после L3-проверки CP).
- **НЕ** включать `deferred_post_process_winter.vmat` (мультяшный ink-outline шейдер с риском порчи читаемости).
