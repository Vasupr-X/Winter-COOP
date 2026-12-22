# Razor

ID: 15 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=15), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Razor). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Связь с целью переносит силу атаки между участниками.
- **Свобода применения и контригра:** Поддерживать дистанцию Static Link или менять цель; разрывать связь перемещением.
- **Урок для кастомок:** Связанный ресурс создаёт физически читаемый конфликт.

## Исходные параметры (Valve API)
- STR 22 + 2.8; AGI 24 + 2.8; INT 21 + 2.2.
- HP 640; mana 327; атака 44–56; броня 4; MR 25; MS 280; BAT 1.7; range 475. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Nuker, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +0.75s Plasma Field Slow Duration — `special_bonus_unique_razor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L56)).
- Уровень 10: +4 Armor — `special_bonus_armor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L57)).
- Уровень 15: +6 Static Link Damage Steal — `special_bonus_unique_razor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L58)).
- Уровень 15: +12 Strength — `special_bonus_strength_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L59)).
- Уровень 20: +35% Storm Surge Slow and Damage — `special_bonus_unique_razor_storm_surge_damage_and_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L60)).
- Уровень 20: -0.1s Eye of the Storm Strike Interval — `special_bonus_unique_razor_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L61)).
- Уровень 25: Creates A Second Plasma Field Delayed By 0.8s — `special_bonus_unique_razor_plasmafield_second_ring` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L62)).
- Уровень 25: Static Link Steals Attack Speed — `special_bonus_unique_razor_static_link_aspd` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L63)).

## Способности и дополнительные действия

### Plasma Field
- ID: `razor_plasma_field` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2753)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 12 / 11 / 10; mana: 125; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 115 / 150 / 185 (damage_max); area=700 [radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 25 / 30 / 35 / 40 (slow_max); duration=1.5 [slow_duration]; area=700 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_razor_plasmafield_second_ring'} / 25; 80 / 115 / 150 / 185 (damage_max); area=700 [radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_razor_plasmafield_second_ring'} / 25; 25 / 30 / 35 / 40 (slow_max); duration=1.5 [slow_duration]; area=700 [radius]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=700 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Razor#Plasma_Field).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 12 / 11 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L378) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L382) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L373) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L374) |
| damage_min | 35 / 40 / 45 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L388) |
| damage_max | 80 / 115 / 150 / 185 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L393) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L397) |
| total_ability_time | 2.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L402) |
| slow_min | 5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L403) |
| slow_max | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L404) |
| slow_duration | 1.5 | Talent special_bonus_unique_razor_4: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L409) |
| second_ring_delay | 0 | Talent special_bonus_unique_razor_plasmafield_second_ring: Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L414) |
| second_ring_reduction | 0 | Talent special_bonus_unique_razor_plasmafield_second_ring: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L419) |

### Static Link
- ID: `razor_static_link` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2762)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 44 / 36 / 28 / 20; mana: 45 / 50 / 55 / 60; range: 550; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Enemy/Single; base; 6 / 12 / 18 / 24 (drain_rate); duration=12 / 14 / 16 / 18 [drain_duration]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 6 / 12 / 18 / 24 (drain_rate); duration=12 / 14 / 16 / 18 [drain_duration]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_razor_static_link_aspd'} / 25; 6 / 12 / 18 / 24 (drain_rate); duration=12 / 14 / 16 / 18 [drain_duration]; **contradicted**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_razor_static_link_aspd'} / 25; 6 / 12 / 18 / 24 (drain_rate); duration=12 / 14 / 16 / 18 [drain_duration]; **contradicted**; AbilityDescription.
- AttackWhileMoving; Caster/Single; base; —; duration=10 [drain_length]; **untested**; AbilityDescription.
- Vision; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Razor#Static_Link).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 44 / 36 / 28 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L449) |
| AbilityManaCost | 45 / 50 / 55 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L453) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L490) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L445) |
| drain_length | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L459) |
| drain_duration | 12 / 14 / 16 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L463) |
| drain_rate | 6 / 12 / 18 / 24 | Talent special_bonus_unique_razor: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L464) |
| drain_range_buffer | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L469) |
| radius | 200 / 200 / 200 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L470) |
| speed | 900 / 900 / 900 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L471) |
| vision_duration | 3.34 / 3.34 / 3.34 / 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L472) |
| attack_speed_factor | 0 | Talent special_bonus_unique_razor_static_link_aspd: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L473) |

### Storm Surge
- ID: `razor_storm_surge` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2770)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReflection; Enemy/Area; base; 65 / 100 / 135 / 170 (strike_damage); area=700 [strike_search_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 25 / 30 / 35 / 40 (strike_move_slow_pct); duration=1 [strike_slow_duration]; area=700 [strike_search_radius]; **verified**; AbilityDescription.
- DamageReflection; Enemy/—; {'kind': 'Shard'}; 65 / 100 / 135 / 170 (strike_damage); **untested**; AbilityDescription.
- MoveSpeed; Enemy/—; {'kind': 'Shard'}; 25 / 30 / 35 / 40 (strike_move_slow_pct); duration=1 [strike_slow_duration]; **untested**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Shard'}; 2 (strike_cd_reduction_during_storm); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| strike_pct_chance | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L515) |
| strike_target_count | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L516) |
| strike_damage | 65 / 100 / 135 / 170 | Talent special_bonus_unique_razor_storm_surge_damage_and_slow: Percent 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L517) |
| strike_move_slow_pct | 25 / 30 / 35 / 40 % | Talent special_bonus_unique_razor_storm_surge_damage_and_slow: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L522) |
| strike_slow_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L527) |
| strike_search_radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L528) |
| strike_internal_cd | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L534) |
| strike_cd_reduction_during_storm | 0 | Shard : Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L539) |
| hit_targets_inside_eye_of_the_storm | 0 | Shard : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L546) |
| eye_of_the_storm_chance_multiplier | 0 | Shard : Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L551) |

### Unstable Current
- ID: `razor_unstable_current` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2815)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; — (movespeed_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| movespeed_pct | — % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L577) |

### Eye of the Storm
- ID: `razor_eye_of_the_storm` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2782)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 80 / 70 / 60; mana: 100 / 150 / 200; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 60 / 75 / 90 (damage); duration=30 [duration]; area=500 [radius]; **contradicted**; AbilityDescription.
- Armor; Enemy/Area; base; 1 (armor_reduction); duration=30 [duration]; area=500 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Scepter'}; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 70 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L610) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L614) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L606) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L624) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L629) |
| strike_interval | 0.7 / 0.6 / 0.5 | Talent special_bonus_unique_razor_2: Delta -0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L630) |
| armor_reduction | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L635) |
| damage | 60 / 75 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_razor.txt#L639) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
