# Каталог косметики и базовых портретов ростера (патч `7052`)

- **Статус:** Только справочная инвентаризация (read-only). **Никакие KV, Lua, `wardrobe.lua` и `AttachWearables` не изменялись.** Пилот нативной косметики остаётся **строго на `npc_winter_elder_titan_boss`** до закрытия L3/L4 (`COSMETICS_AND_PORTRAITS_PLAN.md`).
- **Источники фактов:** `local_vpk_cache/auto-7052/auto/items_subset.json` (4 722 записи), `portraits_base.json` (61 запись), `vpk_paths.txt` (105 920 путей; выжимка: `matched_model_count=79`, `unmatched_wardrobe_models=9`), `scripts/npc/{herolist.txt,npc_heroes_custom.txt,npc_units_custom.txt}`, `scripts/vscripts/winter/{wardrobe.lua,gifts.lua,companions.lua,second_lich.lua,second_pudge.lua,second_lycan.lua,support.lua,combat.lua}`, `scripts/vscripts/winter/bosses/*.lua`, `docs/reference/dota2/catalog/annotated/unit_authenticity_notes.json`, `Winter_Coop_Knowledge_Base.md`.
- **Политика неизменности комплектов:** перечислены **только** уже назначенные/утверждённые наборы из кода и KB; альтернативы патча `7052` (для героев без `wardrobe.lua` и боссов без назначенного сета) приведены исключительно как кандидаты `[В]` без замены утверждённых комплектов.
- **Эпистемические метки:** `[PRACTICALLY_CONFIRMED]` — найдено в кэше патча `7052` (`items_subset`/`portraits_base`/`vpk_paths`); `[DOCUMENTED]` — подтверждено кодом/KB репозитория; `[HYPOTHESIS]` — поведение в живом движке (требует L3/L4); `[TECH_LIMITATION]` — ограничение движка/схемы; `[UNVERIFIED_VPK]` — отсутствует в `items_subset.json` либо не запрашивалось в текущем проходе `vpk_paths.txt`.

---

## 0. Сверка состава файлов (важное расхождение)

| Источник | Число записей | Расхождения `[DOCUMENTED]` |
|---|---:|---|
| `herolist.txt` | 20 (18 `"1"`, 2 `"0"`) | Активная бета (18): все кроме `rubick` (`"0"`) и `bane` (`"0"`). |
| `npc_heroes_custom.txt` | 16 | **Отсутствуют** 3 активных героя: `chen`, `faceless_void`, `earth_spirit` (`DisableWearables` не задан — нативные wearables включены). **Присутствует** отложенный `rubick` (`"1"`). |
| `wardrobe.lua` (`sets`) | 18 ключей | Содержит те же 16 героев (включая `rubick` и недостижимый `wisp`), **плюс 2 вражеских капитана** (`blood`, `prophet`), и **не содержит** `chen`, `faceless_void`, `earth_spirit`, `bane`. |

---

## 1. Все 18 активных героев (+ отложенные `rubick`/`bane` и капитаны `blood`/`prophet`)

### 1.1. Сводная таблица 18 активных героев

> Обозначения `portraits_base.json`: **ДА** — модель присутствует (`Position / Angles / FOV` приведены в §1.3); **НЕТ** — отсутствует в патче-7052 кэше.

| # | Герой | `DisableWearables` (`npc_heroes_custom.txt`) | `.vmdl` в `wardrobe.lua` (VPK) | Сопоставленные `ItemDef` (патч `7052`) | `slot=""` (оружие) | `styles` / `visual_modifiers` | `portraits_base.json` | Конкретные риски / несовместимости |
|---:|---|:---:|---|---|---|---|---|---|
| 1 | `primal_beast` | `"1"` | 4 (`frostivus_pb_{arms,back,head,legs}`, все `VPK:true`) | `24736` head, `24693` back, `24747` legs, `24759` arms (*The Abominable Snowbeast*) | — | **`24736`: 2 стиля + 4 vmod** (`model_skin`×2, `particle_create frostivus_pb_head_ambient.vpcf`) | **ДА** | При переходе на `AttachWearables` нужно явно решить выбор стиля (`0` vs `1`) на `24736` (`[В]`). |
| 2 | `sven` | `"1"` | 6 (`frostivus2018_sven_icewrack_guardian_{arms,back,belt,head,shoulder,weapon}`, все `VPK:true`) | `12881` shoulder, `12887` head, `12888` arms, `12889` back, `12890` weapon, `12891` belt (*Guardian of the Sapphire Flame*) | `12890` | 0 / 0 | **ДА** | Чистый комплект (0 стилей, 0 vmod); `12890` имеет `slot: ""` (нормально для базового weapon-слота). |
| 3 | `pudge` (+ **Младший** `pudge_cute`) | `"1"` | **Отец:** 7 (`frostivus2018_pudge_walrus_slaughterer_{arms,back,belt,head,off_hand,shoulder,weapon}`, все `VPK:true`).<br>**Младший (`companions.lua`):** `pudge_cute.vmdl` (`VPK:true`) + 6 `pudge_cute_{arms,costume,hair,hook,offhand,weapon}.vmdl` (`[UNVERIFIED_VPK]` — не в словаре запроса `vpk_presence`). | **Отец (*Odobenus One*):** `12803` shoulder, `12804` arms, `12805` back, `12806` belt, `12807` offhand_weapon, `12808` head, `12809` weapon.<br>**Младший (default persona):** `709` (`persona_selector`), `768` (`ambient_effects_persona_1`, 2 vmod), `696` hook (5 vmod), `697` offhand, `712` armor, `713` head, `805` arms. *(Базовый `pudge_cute.vmdl` не является отдельным wearable — активируется `persona_selector` `13786`, 53 vmod).* | `12809` | Отец: 0 / 0.<br>Младший: `696` (5 vmod), `768` (2 vmod), `13786` (53 vmod). *(Неэкипированный `30362` Frosty the Sew-Man hook: 2 стиля + 14 vmod).* | **ДА** (обе: `pudge.vmdl` и `pudge_cute.vmdl`) | **Высокий риск:** Младший (`s.wcSon=true`) пропускается `wardrobe.lua`, подменяется через `SetOriginalModel/SetModel("pudge_cute.vmdl")` и 6 `prop_dynamic` при `ModelScale=0.67` (`companions.lua:84-88`). Смешивать `pudge_cute` с `DisableWearables "1"` и `AttachWearables` нельзя напрямую `[TECH_LIMITATION]`. В `second_pudge.lua:24` используется `ScriptLookupAttachment("attach_weapon_chain_rt")` — проверить наличие на `pudge_cute` и `12809` `[HYPOTHESIS]`. |
| 4 | `lycan` | `"1"` | 5 (`frostivus2018_lycan_savage_beast_{armor,belt,head,shoulders,weapon}`, все `VPK:true`) | **0 совпадений в `items_subset.json`** (`[UNVERIFIED_VPK]`) | `[UNVERIFIED_VPK]` | `[UNVERIFIED_VPK]` | **ДА** | **Блокер для `AttachWearables`:** все 5 `savage_beast` `.vmdl` есть в `pak01_dir`, но отсутствуют в `items_subset.json` (в кэше есть только другой сет *Grey Ghost* `22814..22821` со слотами `summon`/`ability4`, НЕ подменять!). Кроме того, **риск Shapeshift**: `gifts.lua:239` скрывает `prop_dynamic` при `modifier_lycan_shapeshift`; поведение нативных `dota_item_wearable` в форме волка требует L3/L4 `[HYPOTHESIS]`. |
| 5 | `bounty_hunter` | `"1"` | 6 (`bh_prince_of_ratsia_{armor,back,head,offhand_weapon,shoulder,weapon}`, все `VPK:true`) | `26856` head, `26857` back, `26858` armor, `26859` shoulder, `26860` offhand_weapon, `26861` weapon (*Verminator*) | `26861` | **4 вещи с vmod** (см. §3.1): `26856` (`activity cc_2024`), `26857` (`ambient`), `26860` (Jinada override + ambient), `26861` (2 Jinada overrides + `ability_icon` + ambient) | **ДА** | При `AttachWearables` подменятся `ability_icon` и частицы Jinada + activity `cc_2024`; проверить совместимость с кастомной логикой Jinada (`third.lua`/`hunter.lua`) `[HYPOTHESIS]`. |
| 6 | `juggernaut` | `"1"` | 5 (`frostivus2018_jugg_northern_wanderer_{arms,back,head,legs,weapon}`, все `VPK:true`) | `12765` weapon, `12766` legs, `12767` back, `12768` head, `12769` arms (*Odocoeleus*) | `12765` | **`12765`: vmod** (`particle_create juggernaut_blade_generic.vpcf` + `particle_snapshot ...weapon_fx.vsnap`) | **ДА** | Проверить рендер `.vsnap` snapshot на `12765` при `AttachWearables` и `ACT_DOTA_OVERRIDE_ABILITY_1` (Blade Fury) `[HYPOTHESIS]`. |
| 7 | `templar_assassin` | `"1"` | 3 default (`lanaya_{hair,cowl_shoulder,bracers_skirt}`, все `VPK:true`) | `173` head, `174` shoulder, `175` armor (`default_item`) | — | 0 / 0 | **ДА** | Зимнего сета нет — используются фиксированные `default_item`. |
| 8 | `drow_ranger` | `"1"` | 3 winter (`ice_{bracers,cape,greaves}`, `VPK:true`) + 4 default из цикла (`drow_{weapon,quiver,armor,haircowl}`, `[UNVERIFIED_VPK]` — не попали в словарь запроса) | Winter: `4185` arms, `4186` legs, `4366` back (*Ice Burst*).<br>4 default `drow_*`: **не запрашивались** (`[UNVERIFIED_VPK]`) | `[UNVERIFIED_VPK]` | Winter: 0 / 0.<br>Default: `[UNVERIFIED_VPK]` | **ДА** (`drow_base.vmdl`) | Нужно дозапросить `ItemDef` и `vpk_paths.txt` для 4 default `drow_{weapon,quiver,armor,haircowl}.vmdl` (все 4 присутствуют в `filter_manifest.json`). |
| 9 | `silencer` | `"1"` | 6 (`frostivus2018_silencer_high_priest_{arms,belt,head,off_hand,shoulder,weapon}`, все `VPK:true`) | **Двойное совпадение `ItemDef` на каждую модель:** оригинал (*Silvered Talon*) `12910` arms, `12911` offhand_weapon, `12912` head, `12913` weapon, `12914` shoulder, `12915` belt **И** *Summer Lineage* `23206..23211` | `12913` / `23209` | **`12913`: vmod** (`particle silencer_base_attack.vpcf -> silencer_base_attack_skin_1.vpcf`). У `23209` vmod пуст. | **ДА** | **Обязательный выбор `ItemDef` (`[В]`):** `12913` меняет базовый снаряд атаки, а `23209` — нет. |
| 10 | `puck` | `"1"` | 3 (`puck_snowflake_elf_{back,head,tail}`, все `VPK:true`) | `9580` back, `9581` tail, `9582` head (*Curious Coldspell*) | — | **`9580`: vmod** (`particle_create puck_snowflake_ambient.vpcf`) | **ДА** | Проверить видимость `9580` при `puck_phase_shift` и `wc_orbit` / возврате `[HYPOTHESIS]`. |
| 11 | `lich` | `"1"` | 5 (`frostivus2018_lich_frozenworlds_{arms,back,belt,head,neck}`, все `VPK:true`) | `12792` neck, `12794` arms, `12795` back, `12796` belt, `12797` head (*Vile Convocation*) | — | **4 вещи с vmod:** `12792` (`activity 2018_frostivus`), `12795`/`12796`/`12797` (`particle_create` ambient) | **ДА** | **Риск трансформации `wc_orbit` (`second_lich.lua:85-86, 154, 249`):** `MODIFIER_PROPERTY_MODEL_CHANGE` подменяет модель на `tiny_empty.vmdl` + `AddNoDraw()`. Проверить в L3/L4, прячет ли движок нативные `dota_item_wearable` и ambient-частицы автоматически `[HYPOTHESIS]`. |
| 12 | `techies` | `"1"` | 5 (`frostivus2018_techies_squad_penguins_{back,head,mount,shoulder,weapon}`, все `VPK:true`) | `12833` head, `12834` weapon, `12836` mount, `12839` shoulder, `12840` back (*Powdersled Rookery*) | `12834` | **2 вещи с vmod:** `12834` (`particle_create` weapon ambient), `12836` (`particle_create` mount ambient) | **ДА** | Многосоставный слот `mount`/`shoulder`/`head` (Squee/Spleen/Spoon) — проверить отсутствие смещения при `blast_off` и отбрасывании `wc` `[HYPOTHESIS]`. |
| 13 | `brewmaster` | `"1"` | 6 (`gifts_of_the_northern_lands_{arms,back,head,off_hand,shoulder,weapon}`, все `VPK:true`) | `21995` head, `21996` arms, `21997` back, `21998` offhand_weapon, `21999` shoulder, `22000` weapon (*Wyrmbrew Connoisseur*) | `22000` | 0 / 0 | **ДА** | **Риск Primal Split (`support.lua:46, 69, 75`):** духи `npc_dota_brewmaster_{earth,storm,fire,void}_<lvl>` спавнятся отдельно, а герой скрывается `AddNoDraw()` + `wardrobe.hide`. Проверить поведение `AddNoDraw()` с нативными `dota_item_wearable` на L3/L4 `[HYPOTHESIS]`. |
| 14 | `wisp` (Io) | **`"0"`** | 3 в таблице (`io_ti7`, `io_ti7_additive`, `io_ti7_heart`, все `VPK:true`), **но `wardrobe.lua:128` делает ранний `return`** (строка 146 — мёртвый код!) | `9235` (`io_ti7.vmdl`, `slot:"head"`, *Benevolent Companion* Arcana). `io_ti7_additive`/`io_ti7_heart` — **0 совпадений** в `items_subset.json` (подмеши Arcana) | — | **`9235`: 80 vmod** (переопределение 13+ частиц incl. `wisp_tether`/`guardian`/`overcharge`/`relocate_*`, 4 звуков `.Arc`, 6 иконок `*_alt`, иконок героя/миникарты, `arcana_level`, `cubelife`) | **ДА** | **НЕ трогать `DisableWearables "0"` и `wardrobe.lua:128`!** Нативные wearables игрока должны сохраняться. Также при `wc_rotate` (`bigspirit`) модель масштабируется на `+55%`; влияние на `9235` (если надет игроком) проверить в L4 `[HYPOTHESIS]`. |
| 15 | `batrider` | `"1"` | 4 default (`batrider_{head,cloak,belt,mount}`, все `VPK:true`) | `375` head, `376` shoulder, `377` belt, `378` mount (`default_item`) | — | 0 / 0 | **ДА** | Зимнего сета нет — фиксированные `default_item`. |
| 16 | `chen` | **отсутствует** (нативные включены) | **нет** | В `items_subset.json` найден зимний сет-кандидат (НЕ утверждён `[В]`): *Pilgrim of the Snowy Shrine* (`21762` bundle; `18778..18782`, 0 стилей / 0 vmod) | `18778` (кандидат) | 0 / 0 (кандидат) | **НЕТ** (нет в `shortlist.vmdl`) | Отсутствует в `npc_heroes_custom.txt` и `wardrobe.lua` — игроки видят собственный Steam-loadout. Камера `chen.vmdl` отсутствует в `portraits_base.json` (`[UNVERIFIED_VPK]`). |
| 17 | `faceless_void` | **отсутствует** (нативные включены) | **нет** | Зимних совпадений нет (`[UNVERIFIED_VPK]`) | — | — | **НЕТ** (нет в `shortlist.vmdl`) | Отсутствует в `npc_heroes_custom.txt` и `wardrobe.lua`; копии G1 используют `CreateIllusions` + `modifier_monkey_king_fur_army_soldier_in_position` (`faceless_void.lua:35-39`). |
| 18 | `earth_spirit` | **отсутствует** (нативные включены) | **нет** | Зимних совпадений нет (`[UNVERIFIED_VPK]`) | — | — | **НЕТ** (нет в `shortlist.vmdl`) | Отсутствует в `npc_heroes_custom.txt` и `wardrobe.lua`. Камера отсутствует в `portraits_base.json` (`[UNVERIFIED_VPK]`). |

### 1.2. Отложенные герои (`herolist.txt: "0"`) и вражеские капитаны из `wardrobe.lua`

| Категория | Имя / юнит | `DisableWearables` | `.vmdl` в `wardrobe.lua` (VPK) | `ItemDef` (патч `7052`) | `slot=""` / `vmod` | `portraits_base.json` | Важное несоответствие / риск |
|---|---|---|---|---|---|---|---|
| Отложен (`"0"`) | `rubick` | `"1"` | 4 (`nutcracker_{back,head,shoulder,weapon}`, все `VPK:true`) | `14425` head, `14435` shoulder, `14436` back, `14437` weapon (*March of the Crackerjack Mage*) | `14437` (`slot:""`); **все 4 с vmod** (ambient + замена `rubick_staff_ambient.vpcf` на null) | **ДА** (внимание: `FOV=75` в базовом файле) | Отложен до после беты, но присутствует в `npc_heroes_custom.txt` и `wardrobe.lua`. |
| Отложен (`"0"`) | `bane` | отсутствует | нет | Зимних совпадений нет | — | **НЕТ** | Отложен; в `npc_heroes_custom.txt`/`wardrobe.lua` отсутствует. |
| Враж. капитан | `npc_winter_blood` (`blood`) | отсутствует (`npc_units_custom.txt:167`) | 7 (`frostivus2018_bs_iceblood_hound_*`, все `VPK:true`; `strip(h)` пропущен в `wardrobe.lua:131`) | `12717` offhand, `12718` weapon, `12719` belt, `12720` back, `12721` arms, `12722` shoulder, `12723` head (все названы ***Harvest's Hound***!) | `12718` (`slot:""`); 3 с vmod (`12717`/`12718` `ACT_DOTA_TAUNT`, `12723` ambient) | **ДА** (`ModelScale=1.35`) | **ПРЯМОЙ КОНФЛИКТ С KB §2.3.1:101:** KB прямо запрещает *«не Harvest's Hound»*, но пути `frostivus2018_bs_iceblood_hound_*` в патче `7052` соответствуют именно **`Harvest's Hound`** (`12717..12723`)! Требуется решение владельца `[В]`. |
| Враж. капитан | `npc_winter_prophet` (`prophet`) | отсутствует (`npc_units_custom.txt:192`) | 5 (`frostivus2018_dp_mistress_of_the_blizzard_{armor,belt,head,misc,skirt}`, все `VPK:true`; `strip(h)` пропущен) | `12739` belt, `12741` armor, `12742` head, `12743` misc (*Long Night*); **`skirt` — 0 совпадений в `items_subset.json` `[UNVERIFIED_VPK]`** | 0 / 0 | **ДА** (`ModelScale=1.35`) | **Расхождение KB §2.3.2:107 vs код:** KB называет *Wail of the Winter Revenant* (Frostivus 2019), тогда как `wardrobe.lua` надевает *Mistress of the Blizzard / Long Night* (Frostivus 2018). |

### 1.3. Базовые камеры `portraits_base.json` (патч `7052`)

- **В наличии (15 из 18 активных + `pudge_cute` + `rubick` + `blood` + `prophet`):** `batrider`, `bounty_hunter`, `brewmaster`, `drow_base` (`FOV=20`), `juggernaut` (`FOV=10`), `lich`, `lycan`, `primal_beast_base` (`Far=5000`), `puck`, `pudge`, `pudge_cute`, `silencer`, `sven`, `techies`, `lanaya`, `wisp`, `rubick` (`FOV=75`), `blood_seeker`, `death_prophet`.
- **Отсутствуют в кэше `portraits_base.json` (не входили в `shortlist.vmdl`):** `chen`, `faceless_void`, `earth_spirit`, `bane` — требуется расширить `filter_manifest.json` при следующем запуске экспорта `[UNVERIFIED_VPK]`.

---

## 2. Все 7 боссов (`npc_units_custom.txt` + `winter/bosses/*.lua`)

> *(Примечание: `npc_winter_old_year`, `wraith_king.vmdl`, `ModelScale=1.75` — NPC эвакуации §16, не входит в пул 7 боссов. В `npc_units_custom.txt` ни у одного босса флаг `DisableWearables` не задан.)*

| # | Босс / `unit_name` | `BaseClass` | `Model` (`VPK`) | `ModelScale` | Текущий механизм косметики | `portraits_base.json` | Утверждённый сет (KB) / кандидаты патча `7052` и риски |
|---:|---|---|---|:---:|---|---|---|
| 1a | **Ogre Duo:** `npc_winter_ogre_brute` | `npc_dota_creature` | `models/creeps/neutral_creeps/n_creep_ogre_med/n_creep_ogre_med.vmdl` (`true`) | `"2.65"` | **Нет** (`prop_dynamic` только для камней/борозд) | **ДА** (`103.64 -47.21 138.89`, `358.35 154.48 0.00`, `FOV=31`) | **Несовместимость скелета `[TECH_LIMITATION]`:** нейтральный крип, а не `npc_dota_hero_ogre_magi`. Предметы героя (*Grey Wastes* `12798..12802`, `7910` с 2 стилями/25 vmod) **нельзя** вешать через `AttachWearables`. Риск кадрирования портрета при `ModelScale=2.65`. |
| 1b | **Ogre Duo:** `npc_winter_ogre_frostmage` | `npc_dota_creature` | `models/creeps/neutral_creeps/n_creep_ogre_lrg/n_creep_ogre_lrg.vmdl` (`true`) | `"2.05"` | **Нет** | **ДА** (`149.29 -108.86 131.97`, `343.01 147.24 0.00`, `FOV=20`) | То же: нейтральный крип, геройские `ItemDef` несовместимы `[TECH_LIMITATION]`. Риск кадрирования при `ModelScale=2.05`. |
| 2 | **Treant:** `npc_winter_treant_boss` *(миньоны: `treant_ent` `1.05`, `enchanted_tree` `1.40`)* | `npc_dota_creature` | `models/heroes/treant_protector/treant_protector.vmdl` (`true`) | `"1.65"` | **Нет** | **ДА** (`394.95 196.02 199.06`, `7.40 210.83 0.00`, `FOV=11`).<br>*(Миньоны: `treant.vmdl` — **ДА**, `frostivus_tree.vmdl` — **НЕТ**)* | Сет в KB §2.4.2 не закреплён. Кандидаты патча `7052` (НЕ утверждены `[В]`, 0 стилей / 0 vmod): *Boreal Sentinel* (`12855..12858`) или *Frost Auburn Hideaway* (`21185` bundle; `12181`, `9704..9706`). Риск `FOV=11` при `ModelScale=1.65`. |
| 3 | **Elder Titan [ПИЛОТ]:** `npc_winter_elder_titan_boss` *(миньон: `et_spirit` `1.15`)* | `npc_dota_creature` | `models/heroes/elder_titan/elder_titan.vmdl` (`true`) | `"1.55"` | **Пилот `Creature.AttachWearables`** (`26892, 26893, 26894, 26896, 26897`, `useNativeWearables=true`; `prop_dynamic` отключён; `26924` bundle исключён) | **ДА** (`184.21 -118.40 194.59`, `356.47 143.29 350.00`, `FOV=18`; `portraits.txt` в итерации 1 не создавался).<br>*(`ancestral_spirit.vmdl` — **ДА**)* | *Blades of the Terraforge* — все 5 wearable-записей имеют 0 стилей / 0 vmod; `26894` Weapon имеет `slot:""`. Статус: **`L1/L2 PASS`, `L3/L4 PENDING`**. Откат требует атомарного удаления `AttachWearables` и `useNativeWearables=false`. |
| 4 | **Ancient Apparition:** `npc_winter_aa_boss` *(миньон: `aa_snowman` `1.25`)* | `npc_dota_creature` | `models/heroes/ancient_apparition/ancient_apparition.vmdl` (`true`) | `"1.55"` | **Нет** | **ДА** (`209.67 -100.07 145.10`, `347.43 151.74 0.00`, `FOV=15`).<br>*(`frostivus_snowman.vmdl` — **НЕТ**)* | KB §2.4.4: *«выбран тематический образ снеговика; точное имя проверить»*. Кандидаты патча `7052` (`[В]`, не подключать без решения владельца!): ***Silent Wight*** (`mr_frostys_*`: `30378` [vmod:2], `30379` [0], `30380` [vmod:2], `30381` [vmod:2]), *Secrets of the Frost Singularity* (`21237` bundle; `12439..12442`), *Prophet Foretold* (`7844, 8713, 8714, 8726`, все vmod:0). Отдельный гэп: **0 вызовов `StartGesture`** (`unit_authenticity_notes.json`). |
| 5 | **Jakiro:** `npc_winter_jakiro_boss` | `npc_dota_creature` | `models/heroes/jakiro/jakiro.vmdl` (`true`) | `"1.50"` | **Нет** | **ДА** (`240.03 -95.76 82.98`, `349.83 149.93 11.16`, `FOV=25`, `Far=1000`, `anim_rate=1`) | Сет в KB §2.4.5 не закреплён. Кандидаты патча `7052` (`[В]`): *Herald of Frost and Flame* (`25719` bundle; `25720..25723`, у `25721` head 3 vmod), *Tines of the Pyrexae* (`28971..28974`, все 0 vmod). Гэп: **0 вызовов `StartGesture`**. |
| 6 | **Enigma:** `npc_winter_enigma_boss` *(миньоны: `eidolon` `1.0`, `greater_eidolon` `1.55`)* | `npc_dota_creature` | `models/heroes/enigma/enigma.vmdl` (`true`) | `"1.55"` | **Нет** | **ДА** (`211.45 -73.36 265.07`, `9.14 161.31 340.00`, `FOV=15`).<br>*(`eidelon.vmdl` — **ДА**)* | **0 зимних `ItemDef`** найдено для `npc_dota_hero_enigma` `[PRACTICALLY_CONFIRMED]`. Гэп: **0 вызовов `StartGesture`**. |
| 7 | **Razor:** `npc_winter_razor_boss` *(объект: `razor_generator` `radiant_tower001.vmdl` `0.65`)* | `npc_dota_creature` | `models/heroes/razor/razor.vmdl` (`true`) | `"1.55"` | **Нет** | **ДА** (`194.38 -145.10 166.78`, `348.66 146.35 340.00`, `FOV=12`).<br>*(`radiant_tower001.vmdl` — **НЕТ**)* | Сет в KB §2.4.7 не закреплён. Кандидат патча `7052` (`[В]`, 0 стилей / 0 vmod): *Maze Keeper* (`frostivus2018_razor_thundersnow_*`: `12810` belt, `12811` weapon `slot:""`, `12812` head, `12813` arms, `12814` armor). |

---

## 3. Сводка конфликтов, `visual_modifiers` / `styles` и открытых решений (`[В]`)

### 3.1. Предметы назначенных наборов с `styles` или непустыми `visual_modifiers`

- **Альтернативные `styles` (> 0):**
  1. `primal_beast` — `24736` (*The Abominable Snowbeast - Head*): **2 стиля** + `model_skin`×2 + ambient.
  2. *(Неэкипированные справочные записи с 2 стилями)*: `pudge_cute` `30362` (14 vmod), `ogre_magi` `7910` (25 vmod — несовместим с нейтральным огром).
- **Непустые `visual_modifiers` среди `wardrobe.lua` (10 ключей / 22 записи):**
  1. `bounty_hunter`: `26856` (`activity ALL cc_2024`), `26857` (back ambient), `26860` (Jinada + ambient), `26861` (weapon ambient + 2× Jinada + **`ability_icon bounty_hunter_jinada`**).
  2. `primal_beast`: `24736` (`model_skin`×2 + `frostivus_pb_head_ambient.vpcf`).
  3. `juggernaut`: `12765` (`juggernaut_blade_generic.vpcf` + **`.vsnap` particle snapshot**).
  4. `silencer`: **`12913`** (`silencer_base_attack.vpcf` -> `silencer_base_attack_skin_1.vpcf`) — в отличие от `23209` (*Summer Lineage*, пустой `vmod`).
  5. `rubick` (отложен): `14425`, `14435`, `14436`, `14437`.
  6. `puck`: `9580` (`puck_snowflake_ambient.vpcf`).
  7. `lich`: `12792` (`activity ALL 2018_frostivus`), `12795`, `12796`, `12797` (ambient).
  8. `techies`: `12834`, `12836` (ambient).
  9. `wisp`: `9235` (**80 vmod** — оставить нативным!).
  10. `blood` (вражеский капитан): `12717`/`12718` (`ACT_DOTA_TAUNT`), `12723` (ambient).
  11. *(Младший `pudge_cute`, вне `wardrobe.lua`)*: `13786` (`persona_selector`, 53 vmod), `696` (5 vmod), `768` (2 vmod).
- **Записи с пустым/null `slot: ""` (стандарт Valve для weapon-слота):** `26861` (BH), `12890` (Sven), `12809` (Pudge), `12765` (Jugg), `12913`/`23209` (Silencer), `14437` (Rubick), `12834` (Techies), `22000` (Brewmaster), `12718` (Blood), `26894` (ET пилот).

### 3.2. Модели из `wardrobe.lua` / `companions.lua`, не найденные в `items_subset.json`

- **9 путей с `VPK: true`, но без `ItemDef` в `items_subset.json`:**
  - `models/items/lycan/frostivus2018_lycan_savage_beast_{armor,belt,head,shoulders,weapon}/...vmdl` (**5 моделей — полный сет Lycan!**) `[UNVERIFIED_VPK]`.
  - `models/items/death_prophet/frostivus2018_dp_mistress_of_the_blizzard_skirt/...vmdl` (капитан `prophet`) `[UNVERIFIED_VPK]`.
  - `models/heroes/pudge_cute/pudge_cute.vmdl` (базовая модель персоны, не wearable).
  - `models/items/io/io_ti7/io_ti7_additive.vmdl` и `io_ti7_heart.vmdl` (подмеши Arcana `9235`).
- **Подтверждены по локальному VPK-индексу (`[PRACTICALLY_CONFIRMED]`):** 4 базовых слота `drow_{armor,haircowl,quiver,weapon}.vmdl` (`local_vpk_cache/auto-7052/auto/vpk_paths.txt:2373-2384`) и 6 подмоделей `pudge_cute_{arms,costume,hair,hook,offhand,weapon}.vmdl` (`local_vpk_cache/auto-7052/auto/vpk_paths.txt:3374-3385`).

### 3.3. Пробелы камер портретов (`portraits_base.json`) и риски `ModelScale`

1. Отсутствуют в `portraits_base.json`: **`chen`**, **`faceless_void`**, **`earth_spirit`**, **`bane`**, **`frostivus_snowman.vmdl`**, **`frostivus_tree.vmdl`**, **`radiant_tower001.vmdl`**.
2. Риск масштабирования `npc_dota_creature` (`ModelScale 1.50`–`2.65` у 7 боссов) проверяется на **пилоте ET** в L4 `[HYPOTHESIS]`.
3. Не копировать базовый `portraits.txt` целиком; при подтверждении H3 на ET тестировать строго точечную запись.

### 3.4. Открытые решения владельца (`[В]`) до любого масштабирования после пилота ET

1. **Bloodseeker (`npc_winter_blood`):** оставить `frostivus2018_bs_iceblood_hound_*` (фактически *Harvest's Hound* `12717..12723`, вопреки тексту KB §2.3.1 «не Harvest's Hound») или выбрать другой зимний сет?
2. **Death Prophet (`npc_winter_prophet`):** оставить *Long Night* (2018) или перейти на *Wail of the Winter Revenant* (2019, KB §2.3.2)? Уточнить `ItemDef` для `skirt`.
3. **Silencer:** при переходе на `AttachWearables` выбрать **`12913`** (с кастомной атакой) или **`23209`** (*Summer Lineage*, без vmod)?
4. **Primal Beast (`24736`):** какой стиль (`0` vs `1`) фиксировать?
5. **Lycan:** оставить `prop_dynamic` для `savage_beast` (отсутствует в `items_subset.json`) или проверить `items_game.txt` / утвердить другой `ItemDef`-сет?
6. **Боссы без назначенного сета (`AA` — *Silent Wight* `30378..30381`?, `Treant`, `Jakiro`, `Razor`):** утвердить или оставить дефолт **строго после `PASS` пилота Elder Titan на L3+L4**.
7. **`chen`, `faceless_void`, `earth_spirit`:** добавить ли их в `npc_heroes_custom.txt` / `wardrobe.lua` / `filter_manifest.json` `shortlist.vmdl` (или оставить нативными для игроков)?
