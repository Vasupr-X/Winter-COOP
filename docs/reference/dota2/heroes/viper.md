# Viper

ID: 47 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=47), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Viper). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Накопительная атака и зональное давление на поведение цели.
- **Свобода применения и контригра:** Держать нужную дистанцию и контроль зоны; разрывать контакт, выбирать тип урона.
- **Урок для кастомок:** Простой набор может быть испытанием позиционирования.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 21 + 2.9; INT 17 + 2.
- HP 620; mana 279; атака 48–50; броня 1.5; MR 25; MS 275; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Initiator, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +1s Viper Strike Duration — `special_bonus_unique_viper_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L58)).
- Уровень 10: +15 Corrosive Skin Damage Per Second — `special_bonus_unique_viper_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L59)).
- Уровень 15: +20/50 Nethertoxin Min/Max Damage — `special_bonus_unique_viper_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L60)).
- Уровень 15: +15% Poison Attack Slow / Damage — `special_bonus_unique_viper_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L61)).
- Уровень 20: +70 Viper Strike DPS — `special_bonus_unique_viper_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L62)).
- Уровень 20: +0.35 Predator Damage Per Missing Health — `special_bonus_unique_viper_predator_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L63)).
- Уровень 25: Nethertoxin Radius increases by 25 every 0.5s — `special_bonus_unique_viper_nethertoxin_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L64)).
- Уровень 25: -50% Viper Strike Mana Cost / Cooldown — `special_bonus_unique_viper_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L65)).

## Способности и дополнительные действия

### Poison Attack
- ID: `viper_poison_attack` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4863)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 20; range: 600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 3 / 6 / 9 / 12 (movement_speed); duration=4 [duration]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; base; 4 / 6 / 8 / 10 (magic_resistance); duration=4 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 4 / 8 / 12 / 16 (damage); duration=4 [duration]; **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.
- Armor; Enemy/Single; {'kind': 'Shard'}; — (shard_armor_reduction); duration=4 [duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Shard'}; — (shard_building_dmg_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L325) |
| AbilityManaCost | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L333) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L320) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L321) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L339) |
| damage | 4 / 8 / 12 / 16 | Talent special_bonus_unique_viper_7: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L343) |
| movement_speed | 3 / 6 / 9 / 12 | Talent special_bonus_unique_viper_7: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L349) |
| magic_resistance | 4 / 6 / 8 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L355) |
| max_stacks | 6 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L360) |
| bonus_range | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L365) |
| shard_armor_reduction | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L366) |
| shard_building_dmg_pct | — % | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L370) |

### Nethertoxin
- ID: `viper_nethertoxin` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4877)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 14; mana: 70; range: 900; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 35 / 65 / 95 / 125 (max_damage); duration=6.5 / 7 / 7.5 / 8 [duration]; area=400 [radius]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 30 / 40 / 50 / 60 (attack_slow); duration=6.5 / 7 / 7.5 / 8 [duration]; area=400 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L407) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L411) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L403) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L402) |
| min_damage | 15 / 25 / 35 / 45 | Talent special_bonus_unique_viper_3: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L418) |
| max_damage | 35 / 65 / 95 / 125 | Talent special_bonus_unique_viper_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L423) |
| max_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L428) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L432) |
| attack_slow | 30 / 40 / 50 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L437) |
| duration | 6.5 / 7 / 7.5 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L438) |
| projectile_speed | 2400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L442) |
| radius_increase | 0 | Talent special_bonus_unique_viper_nethertoxin_radius: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L443) |
| expand_interval | 0 | Talent special_bonus_unique_viper_nethertoxin_radius: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L448) |

### Corrosive Skin
- ID: `viper_corrosive_skin` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4889)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReflection; Enemy/Single; base; 10 / 15 / 20 / 25 (damage); duration=4 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 9 / 18 / 27 / 36 (bonus_attack_speed); duration=4 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 10 / 15 / 20 / 25 (bonus_magic_resistance); **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; {'kind': 'Scepter'}; 9 / 18 / 27 / 36 (bonus_attack_speed); duration=4 [duration]; **verified**; ClientTest.
- MagicResistance; Caster/Single; {'kind': 'Scepter'}; 10 / 15 / 20 / 25 (bonus_magic_resistance); **untested**; AbilityDescription.
- DamageReflection; Enemy/Single; {'kind': 'Scepter'}; 10 / 15 / 20 / 25 (damage); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L482) |
| bonus_attack_speed | 9 / 18 / 27 / 36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L486) |
| bonus_magic_resistance | 10 / 15 / 20 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L491) |
| damage | 10 / 15 / 20 / 25 | Talent special_bonus_unique_viper_1: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L496) |
| max_range | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L501) |
| effect_multiplier_distance | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L506) |
| effect_multiplier | — | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L511) |
| nethertoxin_bonus_pct | — % | Scepter : Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L516) |
| nethertoxin_bonus_pct_max_duration_tooltip | — | Scepter : Replace 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L520) |

### Nosedive
- ID: `viper_nose_dive` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4911)
- Режим: Point / Aoe / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 25; mana: 75; range: 700; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / viper_nethertoxin; Enemy/—; base; —; **verified**; AbilityDescription.
- TriggersAbility / viper_corrosive_skin; Enemy/Area; base; 4 (effect_duration); area=500 [corrosive_radius]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Viper#Nosedive).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L659) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L663) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L655) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L654) |
| corrosive_radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L671) |
| duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L676) |
| effect_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L677) |
| dive_speed | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L678) |
| start_height | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L682) |

### Predator
- ID: `viper_predator` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4921)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 0.24 (damage); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage | 0.24 | HeroLevel : Delta 0.06; Talent special_bonus_unique_viper_predator_damage: Delta 0.35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L546) |

### Viper Strike
- ID: `viper_viper_strike` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4902)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 50 / 40 / 30; mana: 100 / 150 / 200; range: 750; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 70 / 110 / 150 (damage); duration=6 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 60 / 70 / 80 (bonus_movement_speed); duration=6 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 100 / 140 / 180 (bonus_attack_speed); duration=6 [duration]; **verified**; AbilityDescription.
- Break; Enemy/Single; base; 6 (duration); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 40 / 30 | Talent special_bonus_unique_viper_8: Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L617) |
| AbilityManaCost | 100 / 150 / 200 | Talent special_bonus_unique_viper_8: Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L622) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L580) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L581) |
| duration | 6 | Talent special_bonus_unique_viper_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L596) |
| damage | 70 / 110 / 150 | Talent special_bonus_unique_viper_2: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L601) |
| bonus_movement_speed | 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L606) |
| bonus_attack_speed | 100 / 140 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L611) |
| projectile_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L627) |
| max_charges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L628) |
| charge_restore_time | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L629) |
| does_break | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_viper.txt#L630) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
