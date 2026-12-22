# Lycan

ID: 77 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=77), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lycan). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Боевой пак и форма преследования совмещают микроконтроль с командным темпом.
- **Свобода применения и контригра:** Распределять волков, выбирать окно трансформации; переживать скорость и убивать призыв.
- **Урок для кастомок:** Армия может иметь самостоятельные задачи, а не только DPS.

## Исходные параметры (Valve API)
- STR 28 + 3.4; AGI 18 + 1.7; INT 23 + 1.7.
- HP 760; mana 351; атака 52–57; броня 3; MR 25; MS 305; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Durable, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +3 Howl Armor Reduction — `special_bonus_unique_lycan_howl_armor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L42)).
- Уровень 10: +14 Wolves Damage — `special_bonus_unique_lycan_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L43)).
- Уровень 15: +375 Summon Wolves Health — `special_bonus_unique_lycan_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L44)).
- Уровень 15: -15s Shapeshift Cooldown — `special_bonus_unique_lycan_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L45)).
- Уровень 20: +7s Shapeshift Duration — `special_bonus_unique_lycan_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L46)).
- Уровень 20: +2% Pack Hunter Bonus Damage Per Stack — `special_bonus_unique_lycan_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L47)).
- Уровень 25: Howl Reduces Total Attack Damage — `special_bonus_unique_lycan_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L49)).
- Уровень 25: -25% Summon Wolves BAT — `special_bonus_unique_lycan_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L48)).

## Способности и дополнительные действия

### Summon Wolves
- ID: `lycan_summon_wolves` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7220)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 30 / 30 / 30 / 30; mana: 115 / 120 / 125 / 130; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; 2 (wolf_count); duration=50 [wolf_duration]; **verified**; AbilityDescription.
- Invisibility; Owned/Single; base; —; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; —; **verified**; AbilityDescription.
- DamageOverTime; Enemy/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; —; **verified**; External.
- Phase; Owned/Single; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Evasion; Owned/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- Haste; Owned/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- AttackSpeed; Owned/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 30 / 30 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L284) |
| AbilityManaCost | 115 / 120 / 125 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L294) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L280) |
| wolf_index | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L299) |
| wolf_duration | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L300) |
| wolf_bat | 1.2 / 1.1 / 1 / 0.9 / 0.9 / 0.9 | Facet special_bonus_facet_lycan_spirit_wolves: PerLevel —; Talent special_bonus_unique_lycan_2: Percent -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L305) |
| wolf_damage | 22 / 32 / 42 / 52 / 62 / 72 | Talent special_bonus_unique_lycan_3: Delta 14 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L311) |
| wolf_hp | 325 / 375 / 425 / 475 / 525 / 575 | Talent special_bonus_unique_lycan_7: Delta 375 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L320) |
| bonus_health | 0 | Talent special_bonus_unique_lycan_7: Delta 375 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L325) |
| bonus_damage | 0 | Talent special_bonus_unique_lycan_3: Delta 14 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L330) |
| bash_chance | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L344) |
| bash_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L345) |
| wolf_count | 2 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L346) |
| bonus_levels | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L352) |
| give_wolves_hightail | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L354) |

### Howl
- ID: `lycan_howl` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7235)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 40; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Enemy/Area; base; 25 / 30 / 35 / 40 (attack_damage_reduction); duration=8 [howl_duration]; area=2000 [radius]; **verified**; AbilityDescription.
- Armor; Enemy/Area; base; 4 / 5 / 6 / 7 (armor); duration=8 [howl_duration]; area=2000 [radius]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Global; base; 25 / 30 / 35 / 40 (attack_damage_reduction); duration=8 [howl_duration]; **verified**; AbilityDescription.
- Armor; Enemy/Global; base; 4 / 5 / 6 / 7 (armor); duration=8 [howl_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L428) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L432) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L424) |
| howl_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L442) |
| attack_damage_reduction | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L443) |
| total_attack_damage_reduction | 0 | Talent special_bonus_unique_lycan_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L451) |
| armor | 4 / 5 / 6 / 7 | Talent special_bonus_unique_lycan_howl_armor: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L460) |
| radius | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L465) |
| max_level | 4 | Facet special_bonus_facet_lycan_alpha_wolves: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L472) |

### Feral Impulse
- ID: `lycan_feral_impulse` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7243)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 10 / 20 / 30 / 40 (bonus_damage); **contradicted**; AbilityDescription.
- AttackDamage; Owned/Single; base; 10 / 20 / 30 / 40 (bonus_damage); **contradicted**; AbilityDescription.
- HealthRegen; Caster/Single; base; 2 / 4 / 6 / 8 (bonus_hp_regen); **contradicted**; AbilityDescription.
- HealthRegen; Owned/Single; base; 2 / 4 / 6 / 8 (bonus_hp_regen); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage | 10 / 20 / 30 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L533) |
| bonus_hp_regen | 2 / 4 / 6 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L541) |
| max_level | 4 | Facet special_bonus_facet_lycan_alpha_wolves: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L546) |

### Wolf Bite
- ID: `lycan_wolf_bite` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7302)
- Режим: UnitTarget / NotLearnable; цель: Friendly / Hero / CreepHero; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 105 / 95 / 85; mana: 150; range: 300; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / lycan_shapeshift; Ally/Single; base; —; **verified**; AbilityDescription.
- TriggersAbility / lycan_pack_hunter; Ally/Single; base; —; **untested**; AbilityDescription.
- AttackRange; Ally/Single; base; 150 (attack_range); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 105 / 95 / 85 | Talent special_bonus_unique_lycan_8: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L401) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L391) |
| AbilityCastRange | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L387) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L383) |
| attack_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L400) |

### Pack Hunter
- ID: `lycan_pack_hunter` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7249)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 5 (bonus_damage); duration=6 [mark_duration]; **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; 5 (bonus_damage); duration=6 [mark_duration]; **untested**; AbilityDescription.
- Lifesteal; Caster/Single; base; 3 (lifesteal); duration=6 [mark_duration]; **untested**; AbilityDescription.
- Lifesteal; Owned/Single; base; 3 (lifesteal); duration=6 [mark_duration]; **untested**; AbilityDescription.
- Vision; Enemy/Single; base; —; duration=6 [mark_duration]; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=6 [mark_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| mark_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L502) |
| mark_range | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L503) |
| bonus_damage | 5 % | Talent special_bonus_unique_lycan_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L504) |
| lifesteal | 3 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L510) |

### Shapeshift
- ID: `lycan_shapeshift` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7263)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 105 / 95 / 85; mana: 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=25 [duration]; **verified**; AbilityDescription.
- Haste; Caster/Single; base; 550 (speed); duration=25 [duration]; **verified**; AbilityDescription.
- Haste; Owned/Single; base; 550 (speed); duration=25 [duration]; **verified**; AbilityDescription.
- Critical; Caster/Single; base; 160 / 200 / 240 (crit_multiplier); duration=25 [duration]; **verified**; AbilityDescription.
- Critical; Owned/Single; base; 160 / 200 / 240 (crit_multiplier); duration=25 [duration]; **verified**; AbilityDescription.
- MaxHealth; Caster/Single; base; 225 / 325 / 425 (health_bonus); duration=25 [duration]; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 1.1 (transformation_time); **verified**; [Liquipedia](https://liquipedia.net/dota2/Lycan#Shapeshift).
- VisionRange; Caster/Single; base; 1000 (bonus_night_vision); duration=25 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 105 / 95 / 85 | Talent special_bonus_unique_lycan_8: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L599) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L575) |
| duration | 25 | Talent special_bonus_unique_lycan_1: Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L581) |
| speed | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L586) |
| bonus_night_vision | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L587) |
| transformation_time | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L588) |
| crit_chance | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L589) |
| crit_multiplier | 160 / 200 / 240 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L590) |
| health_bonus | 225 / 325 / 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L591) |
| is_wolfpack | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lycan.txt#L592) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
