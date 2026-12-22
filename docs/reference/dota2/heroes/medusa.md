# Medusa

ID: 94 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=94), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Medusa). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мана как защита, взгляд и распределённые атаки.
- **Свобода применения и контригра:** Решать расход маны и позицию; давление на ману, смена направления взгляда.
- **Урок для кастомок:** Один ресурс исполняет несколько конфликтующих функций.

## Исходные параметры (Valve API)
- STR 0 + 0; AGI 22 + 3.6; INT 26 + 3.6.
- HP 200; mana 387; атака 48–54; броня 2.6666667; MR 25; MS 275; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +0.4s Gorgon's Grasp Duration — `special_bonus_unique_medusa_gorgons_grasp_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L50)).
- Уровень 10: +12% Stone Gaze Bonus Physical Damage — `special_bonus_unique_medusa_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L51)).
- Уровень 15: +50 Gorgon's Grasp Initial Radius — `special_bonus_unique_medusa_gorgons_grasp_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L52)).
- Уровень 15: -4s Mystic Snake Cooldown — `special_bonus_unique_medusa_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L53)).
- Уровень 20: +40% Mystic Snake Damage / Mana Gain — `special_bonus_unique_medusa_snake_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L54)).
- Уровень 20: +12% Split Shot Outgoing Damage — `special_bonus_unique_medusa_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L55)).
- Уровень 25: +3s Stone Gaze Duration — `special_bonus_unique_medusa` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L56)).
- Уровень 25: +40 Intelligence — `special_bonus_intelligence_40` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L57)).

## Способности и дополнительные действия

### Split Shot
- ID: `medusa_split_shot` | слот 1 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8988)
- Режим: NoTarget / Toggle / Immediate / IgnoreSilence / IgnoreInvisible; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Single; base; 4 (arrow_count); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 50 / 60 / 70 / 80 (damage_modifier_tooltip); **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Abilities#Toggle).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L292) |
| damage_modifier | -50 / -40 / -30 / -20 | Talent special_bonus_unique_medusa_2: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L298) |
| damage_modifier_tooltip | 50 / 60 / 70 / 80 % | Talent special_bonus_unique_medusa_2: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L303) |
| arrow_count | 4 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L308) |
| process_procs | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L313) |
| split_shot_bonus_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L318) |

### Mystic Snake
- ID: `medusa_mystic_snake` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8996)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 80 / 95 / 110 / 125; range: 750; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 90 / 140 / 190 / 240 (snake_damage); **verified**; AbilityDescription.
- ManaRestore; Caster/Single; base; 15 (snake_mana_steal); **contradicted**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Medusa#Mystic_Snake).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | Talent special_bonus_unique_medusa_5: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L349) |
| AbilityManaCost | 80 / 95 / 110 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L354) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L347) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L348) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L355) |
| snake_jumps | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L360) |
| jump_delay | 0.25 / 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L365) |
| snake_damage | 90 / 140 / 190 / 240 | Talent special_bonus_unique_medusa_snake_damage: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L366) |
| snake_mana_steal | 15 % | Talent special_bonus_unique_medusa_snake_damage: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L373) |
| snake_scale | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L378) |
| initial_speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L379) |
| return_speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L380) |
| stone_form_scepter_base | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L381) |
| stone_form_scepter_increment | — | Scepter : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L385) |
| movement_slow | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L389) |

### Gorgon's Grasp
- ID: `medusa_gorgon_grasp` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9027)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 25 / 20 / 15; mana: 65 / 85 / 105 / 125; range: 625; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 120 / 180 / 240 (damage); area=150 [radius]; **contradicted**; AbilityDescription.
- Root; Enemy/Area; base; 0.8 / 1.2 / 1.6 / 2 (duration); area=150 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=0.8 / 1.2 / 1.6 / 2 [duration]; area=150 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Medusa#Gorgon's_Grasp).
- DamageOverTime / Magical; Enemy/Area; base; 12 / 24 / 36 / 48 (damage_pers); duration=0.8 / 1.2 / 1.6 / 2 [duration]; area=150 [radius]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=150 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L584) |
| AbilityManaCost | 65 / 85 / 105 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L574) |
| AbilityCastRange | 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L568) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L569) |
| radius | 150 | Talent special_bonus_unique_medusa_gorgons_grasp_radius: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L586) |
| radius_grow | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L593) |
| delay | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L594) |
| volley_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L595) |
| volley_spread_pct | 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L596) |
| volley_count | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L597) |
| duration | 0.8 / 1.2 / 1.6 / 2 | Talent special_bonus_unique_medusa_gorgons_grasp_duration: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L599) |
| damage | 60 / 120 / 180 / 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L605) |
| damage_pers | 12 / 24 / 36 / 48 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L606) |
| damage_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L607) |

### Cold Blooded
- ID: `medusa_cold_blooded` | слот 4 | breakable, granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9024)
- Режим: Passive; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / medusa_mystic_snake; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- Stun; Enemy/Single; base; 1 (stone_form_scepter_base_tooltip); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Medusa#Cold_Blooded).
- Interrupt; Enemy/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L266) |
| stone_form_scepter_base_tooltip | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L273) |

### Mana Shield
- ID: `medusa_mana_shield` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9007)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Caster/Single; base; 98 (absorption_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_per_mana | 2 | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L433) |
| illusion_percentage | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L438) |
| absorption_pct | 98 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L440) |
| aspd_increase_smoothness | 0.015 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L443) |

### Stone Gaze
- ID: `medusa_stone_gaze` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9014)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 90; mana: 250; range: 1200; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 35 (slow); duration=4.5 / 5 / 5.5 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 35 (slow); duration=4.5 / 5 / 5.5 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- TurnRate; Enemy/Area; base; —; duration=4.5 / 5 / 5.5 [duration]; area=1200 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Medusa#Stone_Gaze).
- Stun; Enemy/Area; base; 2 / 2.2 / 2.4 (stone_duration); area=1200 [radius]; **untested**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 35 / 45 / 55 (bonus_physical_damage); duration=2 / 2.2 / 2.4 [stone_duration]; area=1200 [radius]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 50 (speed_boost); duration=4.5 / 5 / 5.5 [duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=1200 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L518) |
| AbilityManaCost | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L523) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L517) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L507) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L528) |
| duration | 4.5 / 5 / 5.5 | Talent special_bonus_unique_medusa: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L533) |
| slow | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L538) |
| stone_duration | 2 / 2.2 / 2.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L539) |
| face_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L540) |
| vision_cone | 0.08715 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L541) |
| bonus_physical_damage | 35 / 45 / 55 % | Talent special_bonus_unique_medusa_8: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L542) |
| speed_boost | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_medusa.txt#L548) |

## История
Патчи в сравнимом машинном архиве: 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
