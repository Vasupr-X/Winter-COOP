# Brewmaster

ID: 78 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=78), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Brewmaster). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Состояния и разделение на существ с разными функциями дают разные уровни микроконтроля.
- **Свобода применения и контригра:** Распределять способности духов, выбирать время Split; пережить форму или уничтожать существа.
- **Урок для кастомок:** Несколько разных управляемых инструментов лучше одинаковых копий.

## Исходные параметры (Valve API)
- STR 24 + 3.2; AGI 19 + 2; INT 17 + 1.9.
- HP 680; mana 279; атака 26–33; броня 4.166667; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Initiator, Durable, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +10 Brewlings Base Damage — `special_bonus_unique_brewmaster_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L52)).
- Уровень 10: +2/1s Drunken Brawler Brew Up / Extend Duration — `special_bonus_unique_brewmaster_brewed_up_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L53)).
- Уровень 15: +40% Cinder Brew Damage/Duration — `special_bonus_unique_brewmaster_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L54)).
- Уровень 15: +600 Brewlings Health — `special_bonus_unique_brewmaster` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L55)).
- Уровень 20: -12s Primal Split Cooldown — `special_bonus_unique_brewmaster_primal_split_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L56)).
- Уровень 20: +110 Attack Speed — `special_bonus_attack_speed_110` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L57)).
- Уровень 25: 1.5x Drunken Brawler Stance Bonuses — `special_bonus_unique_brewmaster_drunken_brawler_stance_bonus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L58)).
- Уровень 25: Cinder Brew applies Fear when ignited — `special_bonus_unique_brewmaster_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L59)).

## Способности и дополнительные действия

### Thunder Clap
- ID: `brewmaster_thunder_clap` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7496)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 100; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 160 / 240 / 320 (damage); area=400 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 20 / 30 / 40 / 50 (movement_slow); duration=3.5 / 3.75 / 4 / 4.25 [duration]; area=400 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 20 / 30 / 40 / 50 (attack_speed_slow); duration=3.5 / 3.75 / 4 / 4.25 [duration]; area=400 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L255) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L249) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L244) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L260) |
| damage | 80 / 160 / 240 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L265) |
| movement_slow | 20 / 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L270) |
| attack_speed_slow | 20 / 30 / 40 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L271) |
| duration | 3.5 / 3.75 / 4 / 4.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L272) |

### Cinder Brew
- ID: `brewmaster_cinder_brew` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7506)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 19 / 17 / 15 / 13; mana: 50 / 60 / 70 / 80; range: 950; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 40 / 70 / 100 / 130 (barrel_impact_damage); area=75 [barrel_width]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 40 / 70 / 100 / 130 (barrel_impact_damage); area=400 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Brewmaster#Cinder_Brew).
- MoveSpeed; Enemy/Area; base; 24 / 28 / 32 / 36 (movement_slow); duration=5 [duration]; area=400 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (total_ignite_damage); duration=5 [duration]; area=400 [radius]; **contradicted**; AbilityDescription.
- Fear; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_brewmaster_4'} / 25; — (fear_duration); area=400 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_brewmaster_4'} / 25; —; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 / 17 / 15 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L343) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L347) |
| AbilityCastRange | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L389) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L340) |
| duration | 5 | Talent special_bonus_unique_brewmaster_5: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L353) |
| total_ignite_damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_brewmaster_5: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L358) |
| movement_slow | 24 / 28 / 32 / 36 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L363) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L364) |
| extra_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L368) |
| projectile_speed | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L369) |
| projectile_width | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L373) |
| barrel_width | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L378) |
| barrel_impact_damage | 40 / 70 / 100 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L383) |
| min_movement | -15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L393) |
| max_movement | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L397) |
| fear_duration | — | Talent special_bonus_unique_brewmaster_4: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L401) |

### Drunken Brawler
- ID: `brewmaster_drunken_brawler` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7517)
- Режим: NoTarget / Immediate / IgnoreChannel / IgnoreInvisible / IgnoreSilence; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MagicResistance; Caster/Single; base; 8 / 12 / 16 / 20 (magic_resist); **verified**; AbilityDescription.
- Armor; Caster/Single; base; 3 / 5 / 7 / 9 (bonus_armor); **verified**; AbilityDescription.
- Evasion; Caster/Single; base; 15 / 20 / 25 / 30 (dodge_chance); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 4 / 6 / 8 / 10 (bonus_move_speed); **verified**; AbilityDescription.
- Critical; Caster/Single; base; 120 / 140 / 160 / 180 (crit_multiplier); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 10 / 20 / 30 / 40 (attack_speed); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Brewmaster#Drunken_Brawler).
- CastableWhileDisabled; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Abilities#Toggle).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L426) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L430) |
| magic_resist | 8 / 12 / 16 / 20 % | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L437) |
| bonus_armor | 3 / 5 / 7 / 9 | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L442) |
| dodge_chance | 15 / 20 / 25 / 30 % | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L449) |
| bonus_move_speed | 4 / 6 / 8 / 10 % | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L454) |
| crit_chance | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L461) |
| crit_multiplier | 120 / 140 / 160 / 180 % | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L462) |
| attack_speed | 10 / 20 / 30 / 40 | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L467) |
| stance_multiplier_tooltip | — | Talent special_bonus_unique_brewmaster_drunken_brawler_stance_bonus: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L473) |
| brewed_up_duration | 5 | Talent special_bonus_unique_brewmaster_brewed_up_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L479) |
| brewed_up_duration_extend | 2 | Talent special_bonus_unique_brewmaster_brewed_up_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L484) |
| brewed_up_bonus | 150 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L489) |
| hangover_time | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L491) |

### Liquid Courage
- ID: `brewmaster_liquid_courage` | слот 4 | innate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7539)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- StatusResistance; Caster/Single; base; 10 (status_resist); duration=5 [trigger_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 30 (max_speed); duration=5 [trigger_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 10 (min_speed); duration=5 [trigger_duration]; **untested**; AbilityDescription.
- HealthRegen; Caster/Single; {'kind': 'Shard'}; 3 (max_hp_regen); duration=5 [drink_duration]; **untested**; AbilityDescription.
- StatusResistance; Caster/Single; {'kind': 'Shard'}; 10 (status_resist); duration=5 [drink_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 50 (max_speed); duration=5 [drink_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 10 (min_speed); duration=5 [drink_duration]; **untested**; AbilityDescription.
- HealthRegen; Ally/Single; {'kind': 'Shard'}; 3 (max_hp_regen); duration=5 [drink_duration]; **untested**; AbilityDescription.
- StatusResistance; Ally/Single; {'kind': 'Shard'}; 10 (status_resist); duration=5 [drink_duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; {'kind': 'Shard'}; 50 (max_speed); duration=5 [drink_duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; {'kind': 'Shard'}; 10 (min_speed); duration=5 [drink_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | Shard : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L554) |
| AbilityManaCost | 0 | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L564) |
| AbilityCastRange | 0 | Shard : Delta 800 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L569) |
| damage_threshold | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L531) |
| trigger_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L532) |
| damage_reset_interval | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L533) |
| trigger_cooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L534) |
| status_resist | 10 % | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L535) |
| min_speed | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L541) |
| max_speed | 30 % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L542) |
| speed_toggle_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L547) |
| drink_duration | 0 | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L549) |
| AbilityCastPoint | 0 | Shard : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L559) |
| projectile_speed | 0 | Shard : Delta 1000 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L574) |
| max_hp_regen | 0 % | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L579) |

### Primal Split
- ID: `brewmaster_primal_split` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7552)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 140 / 130 / 120; mana: 150 / 200 / 250 / 250; range: 0; cast point: 0.55; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=16 / 20 / 24 / 24 [duration]; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=0.6 [split_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Brewmaster#Primal_Split).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Brewmaster#Primal_Split).
- AbilityLevel; Caster/Single; {'kind': 'Scepter'}; 1 (scepter_bonus_levels); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; —; **verified**; External.
- Stun; Enemy/Single; base; —; **untested**; External.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- MagicResistance; Owned/Single; base; —; **untested**; External.
- StatusResistance; Owned/Single; base; —; **untested**; External.
- SlowResistance; Owned/Single; base; —; **untested**; External.
- AffectsBuildings; —/—; base; —; **verified**; External.
- Dispel / Basic; Enemy/—; base; —; **untested**; External.
- Dispel / Basic; Ally/—; base; —; **untested**; External.
- Nuke; Enemy/—; base; —; **verified**; External.
- Cyclone; Enemy/Single; base; —; **untested**; External.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Nuke; Enemy/Single; base; —; **verified**; External.
- Invisibility; Owned/Single; base; —; **untested**; External.
- MoveSpeed; Owned/Single; base; —; **untested**; External.
- AttackDamage; Owned/Single; base; —; **untested**; External.
- DamageOverTime / Magical; Enemy/—; base; —; **contradicted**; External.
- Phase; Owned/Single; base; —; **verified**; External.
- StatusResistance; Owned/Single; base; —; **untested**; External.
- Pull; Enemy/Single; base; —; **untested**; External.
- Pull; Ally/Single; base; —; **untested**; External.
- Nuke / Magical; Enemy/Single; base; —; **untested**; External.
- Dash; Owned/Single; base; —; **untested**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 140 / 130 / 120 | Talent special_bonus_unique_brewmaster_primal_split_cooldown: Delta -12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L687) |
| AbilityManaCost | 150 / 200 / 250 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L614) |
| AbilityCastPoint | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L610) |
| duration | 16 / 20 / 24 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L621) |
| split_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L627) |
| tooltip_earth_brewling_hp | 1400 / 2200 / 3000 / 3800 | Talent special_bonus_unique_brewmaster: Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L628) |
| tooltip_earth_brewling_damage | 35 / 70 / 105 / 140 | Talent special_bonus_unique_brewmaster_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L634) |
| tooltip_storm_brewling_hp | 1000 / 1500 / 2000 / 2500 | Talent special_bonus_unique_brewmaster: Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L639) |
| tooltip_storm_brewling_damage | 30 / 50 / 70 / 90 | Talent special_bonus_unique_brewmaster_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L644) |
| tooltip_fire_brewling_hp | 1300 / 1450 / 1600 / 1750 | Talent special_bonus_unique_brewmaster: Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L650) |
| tooltip_fire_brewling_damage | 70 / 115 / 160 / 205 | Talent special_bonus_unique_brewmaster_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L655) |
| bonus_brewling_hp | 0 | Talent special_bonus_unique_brewmaster: Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L671) |
| bonus_damage | 0 | Talent special_bonus_unique_brewmaster_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L676) |
| primal_split_cancel | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L681) |
| give_brawler_passive | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L693) |
| scepter_bonus_levels | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_brewmaster.txt#L694) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
