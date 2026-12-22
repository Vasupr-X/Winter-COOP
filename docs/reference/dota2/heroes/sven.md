# Sven

ID: 18 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=18), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Sven). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Концентрированный физический пик, массовая атака и командная защита.
- **Свобода применения и контригра:** Выбирать момент активной формы и позицию для Cleave; растягивать бой и не группироваться.
- **Урок для кастомок:** В кастомке движение с атакой может стать отдельным направлением, а не бонусом.

## Исходные параметры (Valve API)
- STR 24 + 3.5; AGI 18 + 2.2; INT 16 + 1.5.
- HP 680; mana 267; атака 61–63; броня 3; MR 25; MS 325; BAT 1.9; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Initiator, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +3.5s Warcry Duration — `special_bonus_unique_sven_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L55)).
- Уровень 10: +20% God's Strength Slow Resistance — `special_bonus_unique_sven_gods_strength_slow_resist` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L56)).
- Уровень 15: -12s God's Strength Cooldown — `special_bonus_unique_sven_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L57)).
- Уровень 15: +25% Great Cleave Damage — `special_bonus_unique_sven_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L58)).
- Уровень 20: -25% Storm Hammer Cooldown and Mana Cost — `special_bonus_unique_sven_stormhammer_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L59)).
- Уровень 20: +8 Warcry Armor — `special_bonus_unique_sven_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L60)).
- Уровень 25: +50% God's Strength Damage — `special_bonus_unique_sven_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L61)).
- Уровень 25: +1s Storm Hammer Stun Duration — `special_bonus_unique_sven_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L62)).

## Способности и дополнительные действия

### Storm Hammer
- ID: `sven_storm_bolt` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2104)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 110; range: 600; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 160 / 240 / 320 (AbilityDamage); area=250 / 270 / 290 / 310 [bolt_aoe]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1 / 1.25 / 1.5 / 1.75 (bolt_stun_duration); area=250 / 270 / 290 / 310 [bolt_aoe]; **verified**; AbilityDescription.
- Dispel / Basic; Enemy/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 180 (scepter_bonus_damage); area=250 / 270 / 290 / 310 [bolt_aoe]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Sven#Storm_Hammer).
- Dash; Caster/Single; {'kind': 'Scepter'}; 1300 (bolt_speed); **verified**; AbilityDescription.
- Invulnerability; Caster/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sven#Storm_Hammer).
- UnobstructedMovement; Caster/Single; {'kind': 'Scepter'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Sven#Storm_Hammer).
- Vision; —/Area; base; —; area=225 [vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Sven#Storm_Hammer).
- Interrupt; Enemy/Area; base; —; area=250 / 270 / 290 / 310 [bolt_aoe]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | Talent special_bonus_unique_sven_stormhammer_cooldown: Percent -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L518) |
| AbilityManaCost | 110 | Talent special_bonus_unique_sven_stormhammer_cooldown: Percent -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L523) |
| AbilityCastRange | 600 | Scepter : Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L513) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L496) |
| AbilityDamage | 80 / 160 / 240 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L503) |
| bolt_speed | 1000 | Scepter : Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L529) |
| bolt_stun_duration | 1 / 1.25 / 1.5 / 1.75 | Talent special_bonus_unique_sven_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L535) |
| bolt_aoe | 250 / 270 / 290 / 310 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L540) |
| vision_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L545) |
| scepter_bonus_damage | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L550) |

### Great Cleave
- ID: `sven_great_cleave` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2110)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Cleave; Enemy/Area; base; 60 / 70 / 80 / 90 (great_cleave_damage); area=400 / 500 / 600 / 700 [cleave_distance]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| cleave_starting_width | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L577) |
| cleave_ending_width | 270 / 300 / 330 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L582) |
| cleave_distance | 400 / 500 / 600 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L587) |
| great_cleave_damage | 60 / 70 / 80 / 90 % | Talent special_bonus_unique_sven_8: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L592) |

### Warcry
- ID: `sven_warcry` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2117)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 36 / 32 / 28 / 24; mana: 45; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Area; base; 6 / 9 / 12 / 15 (movespeed); duration=8 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- Armor; Ally/Area; base; 5 / 8 / 11 / 14 (bonus_armor); duration=8 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- Barrier / Physical; Ally/Area; {'kind': 'Shard'}; — (base_barrier_amount); duration=8 [duration]; area=900 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 36 / 32 / 28 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L627) |
| AbilityManaCost | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L631) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L623) |
| movespeed | 6 / 9 / 12 / 15 % | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L637) |
| bonus_armor | 5 / 8 / 11 / 14 | Talent special_bonus_unique_sven_7: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L642) |
| radius | 700 | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L647) |
| duration | 8 | Talent special_bonus_unique_sven_5: Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L653) |
| undispellable | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L666) |
| base_barrier_amount | — | Shard : Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L676) |

### God's Strength
- ID: `sven_gods_strength` | слот 4 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2128)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 110 / 105 / 100; mana: 100 / 125 / 150; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 110 / 150 / 190 (gods_strength_damage); duration=30 [AbilityDuration]; **verified**; AbilityDescription.
- SlowResistance; Caster/Single; base; 30 (bonus_slow_resistance); duration=30 [AbilityDuration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 105 / 100 | Talent special_bonus_unique_sven_3: Delta -12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L733) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L713) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L705) |
| AbilityDuration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L709) |
| gods_strength_damage | 110 / 150 / 190 % | Talent special_bonus_unique_sven_2: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L719) |
| bonus_slow_resistance | 30 % | Talent special_bonus_unique_sven_gods_strength_slow_resist: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L728) |

### Wrath of God
- ID: `sven_wrath_of_god` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2144)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 0.15 (bonus_damage_per_str); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage_per_str | 0.15 | HeroLevel : Delta 0.01 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sven.txt#L779) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
