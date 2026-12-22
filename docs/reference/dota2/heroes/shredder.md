# Timbersaw

ID: 98 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=98), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Timbersaw). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Деревья являются ресурсом маршрута и объектом уничтожения; движение и защита связаны с окружением.
- **Свобода применения и контригра:** Выбирать точки цепи и плотность деревьев; ограничивать траектории и атаковать подходящим способом.
- **Урок для кастомок:** Ландшафт может прямо входить в боевую экономику.

## Исходные параметры (Valve API)
- STR 23 + 3.6; AGI 13 + 1.8; INT 24 + 2.7.
- HP 660; mana 363; атака 48–52; броня 2.1666667; MR 25; MS 280; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Nuker, Durable, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +0.25 Reactive Armor Regeneration Per Stack — `special_bonus_unique_timbersaw_reactive_armor_regen_per_stack` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L43)).
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L44)).
- Уровень 15: +2% Whirling Death Stat Loss — `special_bonus_unique_timbersaw_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L45)).
- Уровень 15: +6 Max / +1 Hero Attack Reactive Armor Stacks — `special_bonus_unique_timbersaw_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L46)).
- Уровень 20: Exposure Therapy Heals for 12 HP Per Tree Destroyed — `special_bonus_unique_timbersaw_exposure_therapy_health` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L47)).
- Уровень 20: +6% Chakram Slow — `special_bonus_unique_timbersaw_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L48)).
- Уровень 25: +65 Whirling Death Tree Bonus Damage — `special_bonus_unique_timbersaw` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L49)).
- Уровень 25: +75% Timber Chain Range/Projectile Speed — `special_bonus_unique_timbersaw_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L50)).

## Способности и дополнительные действия

### Whirling Death
- ID: `shredder_whirling_death` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9329)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 7.5 / 7 / 6.5 / 6; mana: 100; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 60 / 120 / 180 / 240 (whirling_damage); area=325 [whirling_radius]; **contradicted**; AbilityDescription.
- Strength; Enemy/Area; base; 13 (stat_loss_pct); duration=7 / 9 / 11 / 13 [duration]; area=325 [whirling_radius]; **contradicted**; AbilityDescription.
- Agility; Enemy/Area; base; 13 (stat_loss_pct); duration=7 / 9 / 11 / 13 [duration]; area=325 [whirling_radius]; **verified**; AbilityDescription.
- Intelligence; Enemy/Area; base; 13 (stat_loss_pct); duration=7 / 9 / 11 / 13 [duration]; area=325 [whirling_radius]; **verified**; AbilityDescription.
- AllAttributes; Enemy/Area; base; 5 (stat_loss_univ); duration=7 / 9 / 11 / 13 [duration]; area=325 [whirling_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Whirling_Death).
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7.5 / 7 / 6.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L321) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L325) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L317) |
| whirling_radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L331) |
| whirling_damage | 60 / 120 / 180 / 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L336) |
| tree_damage_scale | 7 / 14 / 21 / 28 | Talent special_bonus_unique_timbersaw: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L337) |
| whirling_tick | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L342) |
| stat_loss_pct | 13 % | Talent special_bonus_unique_timbersaw_5: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L343) |
| stat_loss_univ | 5 % | Talent special_bonus_unique_timbersaw_5: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L349) |
| duration | 7 / 9 / 11 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L354) |

### Timber Chain
- ID: `shredder_timber_chain` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9338)
- Режим: Point / RootDisables; цель: — / —; тип урона: Pure; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 4; mana: 60 / 70 / 80 / 90; range: 750 / 900 / 1050 / 1200; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 45 / 105 / 165 / 225 (damage); area=225 / 225 / 225 / 225 [radius]; **contradicted**; AbilityDescription.
- Dash; Caster/Single; base; 750 / 900 / 1050 / 1200 (AbilityCastRange); **contradicted**; AbilityDescription.
- Disarm; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Timber_Chain).
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Timber_Chain).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Timber_Chain).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L382) |
| AbilityManaCost | 60 / 70 / 80 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L386) |
| AbilityCastRange | 750 / 900 / 1050 / 1200 | Talent special_bonus_unique_timbersaw_3: Percent 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L396) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L378) |
| chain_radius | 90 / 90 / 90 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L392) |
| radius | 225 / 225 / 225 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L401) |
| speed | 2200 / 2400 / 2600 / 2800 | Talent special_bonus_unique_timbersaw_3: Percent 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L405) |
| damage | 45 / 105 / 165 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L410) |

### Reactive Armor
- ID: `shredder_reactive_armor` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9349)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Caster/Single; base; 0.4 / 0.5 / 0.6 / 0.7 (bonus_armor); duration=10 / 12 / 14 / 16 [stack_duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 0.5 / 0.6 / 0.7 / 0.8 (bonus_hp_regen); duration=10 / 12 / 14 / 16 [stack_duration]; **verified**; AbilityDescription.
- Stackable / Max:stack_limit; —/—; base; —; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; {'kind': 'Scepter'}; — (initial_shield); duration=— [duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; — (base_explosion); area=— [explosion_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | — | Scepter : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L460) |
| AbilityManaCost | — | Scepter : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L456) |
| bonus_armor | 0.4 / 0.5 / 0.6 / 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L433) |
| bonus_hp_regen | 0.5 / 0.6 / 0.7 / 0.8 | Talent special_bonus_unique_timbersaw_reactive_armor_regen_per_stack: Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L434) |
| stack_limit | 10 / 20 / 30 / 40 | Talent special_bonus_unique_timbersaw_2: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L441) |
| stack_duration | 10 / 12 / 14 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L446) |
| stacks_per_hero_attack | 4 | Talent special_bonus_unique_timbersaw_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L450) |
| initial_shield | — | Scepter : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L464) |
| shield_per_sec | — | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L468) |
| shield_per_sec_per_enemy | — | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L472) |
| max_shield | — | Scepter : Delta 800 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L476) |
| duration | — | Scepter : Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L480) |
| radius | — | Scepter : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L484) |
| explosion_radius | — | Scepter : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L489) |
| base_explosion | — | Scepter : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L494) |

### Flamethrower
- ID: `shredder_flamethrower` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9371)
- Режим: NoTarget / Immediate; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20; mana: 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 70 (damage_per_second); duration=8 [duration]; area=400 [length]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (move_slow_pct); duration=8 [duration]; area=400 [length]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; 50 (building_dmg_pct); **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=8 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Flamethrower).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Flamethrower).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L273) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L277) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L268) |
| damage_per_second | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L283) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L284) |
| width | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L285) |
| length | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L290) |
| move_slow_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L295) |
| building_dmg_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L296) |
| debuff_linger_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L297) |

### Chakram
- ID: `shredder_chakram` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9359)
- Режим: Point / Aoe; цель: — / —; тип урона: Pure; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 8 / 8 / 8; mana: 90 / 120 / 150; range: 1200 / 1200 / 1200; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 70 / 140 / 210 (pass_damage); area=200 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Area; base; 50 / 70 / 90 (damage_per_second); area=200 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 5 (slow); area=200 [radius]; **contradicted**; AbilityDescription.
- Disarm; Caster/Single; base; —; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Chakram).
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 / 8 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L531) |
| AbilityManaCost | 90 / 120 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L535) |
| AbilityCastRange | 1200 / 1200 / 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L525) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L526) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L541) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L542) |
| pass_damage | 70 / 140 / 210 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L547) |
| damage_per_second | 50 / 70 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L551) |
| slow | 5 % | Talent special_bonus_unique_timbersaw_4: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L555) |
| damage_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L560) |
| break_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L561) |
| mana_per_second | 10 / 15 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L566) |
| pass_slow_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L567) |
| slow_health_percentage | 5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L568) |
| castpoint_scepter | — | Scepter : Delta 0.15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L569) |

### Return Chakram
- ID: `shredder_return_chakram` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9368)
- Режим: NoTarget / Immediate / IgnoreChannel / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L691) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L686) |

### Exposure Therapy
- ID: `shredder_exposure_therapy` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9410)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRestore; Caster/Single; base; 4 (mana_restore); **contradicted**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_timbersaw_exposure_therapy_health'} / 20; 12 (health_restore); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Timbersaw#Exposure_Therapy).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| mana_restore | 4 | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L794) |
| health_restore | 0 | Talent special_bonus_unique_timbersaw_exposure_therapy_health: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shredder.txt#L800) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
