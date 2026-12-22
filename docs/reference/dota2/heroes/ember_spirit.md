# Ember Spirit

ID: 106 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=106), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Оставленные точки перемещения превращают маршрут в запас будущей мобильности.
- **Свобода применения и контригра:** Резервировать Remnant или расходовать на нападение; контроль после возвращения.
- **Урок для кастомок:** Постоянные точки возврата позволяют игроку программировать будущее движение.

## Исходные параметры (Valve API)
- STR 21 + 2.5; AGI 21 + 3.2; INT 20 + 2.2.
- HP 620; mana 315; атака 51–55; броня 3.5; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker, Disabler, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +12 Damage — `special_bonus_attack_damage_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L47)).
- Уровень 10: +165 Flame Guard Barrier Amount — `special_bonus_unique_ember_spirit_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L48)).
- Уровень 15: +70% Flame Guard Damage Per Second — `special_bonus_unique_ember_spirit_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L49)).
- Уровень 15: +0.8s Searing Chains Duration — `special_bonus_unique_ember_spirit_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L50)).
- Уровень 20: +45 Sleight of Fist Hero Damage — `special_bonus_unique_ember_spirit_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L51)).
- Уровень 20: +50 Searing Chains Damage — `special_bonus_unique_ember_spirit_chains_dps` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L52)).
- Уровень 25: 2 Sleight of Fist Charges — `special_bonus_unique_ember_spirit_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L53)).
- Уровень 25: -12s Remnant Charge Restore Time — `special_bonus_unique_ember_spirit_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L54)).

## Способности и дополнительные действия

### Searing Chains
- ID: `ember_spirit_searing_chains` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9933)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 12 / 11 / 10; mana: 80 / 90 / 100 / 110; range: 400; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Area; base; 1.25 / 1.75 / 2.25 / 2.75 (duration); area=400 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 100 (damage_per_second); duration=1.25 / 1.75 / 2.25 / 2.75 [duration]; area=400 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=1.25 / 1.75 / 2.25 / 2.75 [duration]; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit#Searing_Chains).
- Interrupt; Enemy/Area; base; —; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 12 / 11 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L253) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L257) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L248) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L249) |
| duration | 1.25 / 1.75 / 2.25 / 2.75 | Talent special_bonus_unique_ember_spirit_2: Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L263) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L268) |
| damage_per_second | 100 | Talent special_bonus_unique_ember_spirit_chains_dps: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L273) |
| tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L280) |
| unit_count | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L281) |

### Sleight of Fist
- ID: `ember_spirit_sleight_of_fist` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9942)
- Режим: Point / Aoe / RootDisables; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 11 / 9 / 7; mana: 60; range: 650; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; —; area=250 / 350 / 450 / 550 [radius]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 40 / 80 / 120 / 160 (bonus_hero_damage); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit#Sleight_of_Fist).
- ItemPotency; Caster/Single; base; 80 (attack_effectiveness); **untested**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit#Sleight_of_Fist).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 11 / 9 / 7 | Talent special_bonus_unique_ember_spirit_4: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L344) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L315) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L306) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L307) |
| AbilityCharges | 0 | Talent special_bonus_unique_ember_spirit_4: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L339) |
| AbilityChargeRestoreTime | 13 / 11 / 9 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L349) |
| radius | 250 / 350 / 450 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L321) |
| attack_effectiveness | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L326) |
| bonus_hero_damage | 40 / 80 / 120 / 160 | Talent special_bonus_unique_ember_spirit_6: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L327) |
| attack_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L333) |

### Flame Guard
- ID: `ember_spirit_flame_guard` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9954)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 32; mana: 65 / 80 / 95 / 110; range: 400; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / Magical; Caster/Single; base; 60 / 140 / 220 / 300 (absorb_amount); duration=9 / 12 / 15 / 18 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 20 / 30 / 40 / 50 (damage_per_second); duration=9 / 12 / 15 / 18 [duration]; area=500 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 32 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L386) |
| AbilityManaCost | 65 / 80 / 95 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L390) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L381) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L382) |
| duration | 9 / 12 / 15 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L396) |
| passive_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L397) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L402) |
| damage_per_second | 20 / 30 / 40 / 50 | Talent special_bonus_unique_ember_spirit_3: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L403) |
| linger_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L408) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L409) |
| shield_pct_absorb | 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L414) |
| absorb_amount | 60 / 140 / 220 / 300 | Talent special_bonus_unique_ember_spirit_1: Delta 165 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L415) |

### Activate Fire Remnant
- ID: `ember_spirit_activate_fire_remnant` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9974)
- Режим: Point / NotLearnable / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 100 / 125 / 150; range: 99999; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit#Activate_Fire_Remnant).
- Nuke / Magical; Enemy/Area; base; 100 / 185 / 270 (damage); area=450 [radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 1300 (speed); **contradicted**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ember_Spirit#Activate_Fire_Remnant).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L572) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L576) |
| AbilityCastRange | 99999 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L566) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L567) |
| speed_multiplier | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L583) |
| max_charges | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L584) |
| charge_restore_time | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L585) |
| damage | 100 / 185 / 270 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L586) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L587) |
| speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L592) |
| scepter_mana_cost | — | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L593) |

### Immolation
- ID: `ember_spirit_immolation` | слот 5 | innate, breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9965)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 10 (damage); area=200 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 200 | Shard : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L447) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L453) |
| damage | 10 | HeroLevel : Delta 1; Shard : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L454) |

### Fire Remnant
- ID: `ember_spirit_fire_remnant` | слот 6 | ultimate, has_shard_upgrade, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9977)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0.5; mana: 0; range: 1400; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; —; duration=45 [duration]; **verified**; AbilityDescription.
- CooldownReset; Caster/Single; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; {'kind': 'Shard'}; —; duration=45 [duration]; **verified**; AbilityDescription.
- TriggersAbility / ember_spirit_immolation; Enemy/—; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L495) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L500) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L487) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L488) |
| AbilityCharges | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L496) |
| AbilityChargeRestoreTime | 35 | Talent special_bonus_unique_ember_spirit_5: Delta -12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L508) |
| speed_multiplier | 250 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L507) |
| damage | 100 / 185 / 270 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L513) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L518) |
| duration | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L523) |
| scepter_range | — | Scepter : Delta 3000 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L524) |
| scepter_speed_multiplier | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L528) |
| scepter_max_charges | — | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L532) |
| shard_charge_radius | 0 | Shard : Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L536) |
| apply_immolation_to_remnant | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ember_spirit.txt#L542) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
