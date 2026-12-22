# Rubick

ID: 86 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=86), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Rubick). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Чужие заклинания — динамический набор инструментов, Telekinesis меняет позицию.
- **Свобода применения и контригра:** Выбирать не самое сильное заклинание вообще, а нужное под текущую ситуацию; враг решает порядок применения.
- **Урок для кастомок:** Для кастомки нужен контракт способности: копируемость, возврат, параметры и AI-пользование.

## Исходные параметры (Valve API)
- STR 21 + 2; AGI 23 + 2.2; INT 24 + 3.7.
- HP 620; mana 363; атака 49–55; броня 4.8333335; MR 25; MS 290; BAT 1.7; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: -2s Telekinesis Cooldown — `special_bonus_unique_rubick_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L45)).
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L46)).
- Уровень 15: -40% Stolen Spells Mana Cost — `special_bonus_unique_rubick_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L47)).
- Уровень 15: -4s Fade Bolt Cooldown — `special_bonus_unique_rubick_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L48)).
- Уровень 20: +12% Fade Bolt Damage Reduction — `special_bonus_unique_rubick_fade_bolt_spell_reduction` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L49)).
- Уровень 20: Telekinesis Landing Deals 300 Damage — `special_bonus_unique_rubick_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L50)).
- Уровень 25: 1.5x Curiosity Bonuses — `special_bonus_unique_rubick_curiosity_factor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L51)).
- Уровень 25: +30% Spell Amp For Stolen Spells — `special_bonus_unique_rubick_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L52)).

## Способности и дополнительные действия

### Telekinesis
- ID: `rubick_telekinesis` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8378)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 22 / 19 / 16 / 13; mana: 110; range: 550 / 575 / 600 / 625; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 0.95 / 1.2 / 1.45 / 1.7 (lift_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Rubick#Telekinesis).
- Reposition; Enemy/Single; base; 375 / 375 / 375 / 375 (max_land_distance); duration=0.3 / 0.3 / 0.3 / 0.3 [fall_duration]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; base; 0.9 / 1.1 / 1.3 / 1.5 (stun_duration); area=300 / 325 / 350 / 375 [radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_rubick_8'} / 20; — (landing_damage); area=300 / 325 / 350 / 375 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Rubick#Telekinesis_Land).
- Reposition; Ally/Single; {'kind': 'Shard'}; 600 / 600 / 600 / 600 (max_land_distance); duration=— [shard_teammate_throw_delay]; **contradicted**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Rubick#Telekinesis_Land).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; base; —; area=300 / 325 / 350 / 375 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 19 / 16 / 13 | Talent special_bonus_unique_rubick_4: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L297) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L255) |
| AbilityCastRange | 550 / 575 / 600 / 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L259) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L247) |
| lift_duration | 0.95 / 1.2 / 1.45 / 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L265) |
| stun_duration | 0.9 / 1.1 / 1.3 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L269) |
| radius | 300 / 325 / 350 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L274) |
| max_land_distance | 375 / 375 / 375 / 375 | Shard : Delta 225 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L279) |
| fall_duration | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L284) |
| shard_max_land_distance_bonus_pct | — | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L285) |
| shard_teammate_throw_delay | — | Shard : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L293) |
| landing_damage | — | Talent special_bonus_unique_rubick_8: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L302) |

### Fade Bolt
- ID: `rubick_fade_bolt` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8392)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 110 / 125 / 140 / 155; range: 800 / 800 / 800 / 800; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 85 / 165 / 245 / 325 (damage); **verified**; AbilityDescription.
- AttackDamage; Enemy/Single; base; 6 / 12 / 18 / 24 (damage_reduction); duration=9 [duration]; **contradicted**; AbilityDescription.
- SpellAmplification; Enemy/Single; base; 6 / 12 / 18 / 24 (damage_reduction); duration=9 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | Talent special_bonus_unique_rubick_3: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L418) |
| AbilityManaCost | 110 / 125 / 140 / 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L380) |
| AbilityCastRange | 800 / 800 / 800 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L384) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L375) |
| damage | 85 / 165 / 245 / 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L394) |
| jump_damage_reduction_pct | 6 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L395) |
| damage_reduction | 6 / 12 / 18 / 24 % | Talent special_bonus_unique_rubick_fade_bolt_spell_reduction: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L401) |
| duration | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L411) |
| radius | 440 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L412) |
| jump_delay | 0.25 / 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L417) |

### Arcane Supremacy
- ID: `rubick_arcane_supremacy` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8400)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastRange; Caster/Single; base; 50 / 100 / 150 / 200 (cast_range); **verified**; AbilityDescription.
- SpellAmplification; Caster/Single; base; 9 / 13 / 17 / 21 (spell_amp); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| cast_range | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L472) |
| spell_amp | 9 / 13 / 17 / 21 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L473) |

### Stolen Spell
- ID: `rubick_empty1` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8438)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Stolen Spell
- ID: `rubick_empty2` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8440)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Spell Steal
- ID: `rubick_spell_steal` | слот 6 | ultimate, has_shard_upgrade, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8424)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 16 / 10 / 4; mana: 25 / 25 / 25; range: 1000 / 1000 / 1000; cast point: 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AcquiresAbility; Caster/Single; base; —; duration=180 / 240 / 300 [duration]; **verified**; AbilityDescription.
- ManaCostReduction; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_rubick_6'} / 15; 40 (stolen_mana_reduction); **contradicted**; AbilityDescription.
- SpellAmplification; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_rubick_5'} / 25; — (spell_amp_percent); **verified**; AbilityDescription.
- CooldownReduction; Caster/Single; base; 10 / 20 / 30 (stolen_spell_cooldown_percent); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 10 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L586) |
| AbilityManaCost | 25 / 25 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L590) |
| AbilityCastRange | 1000 / 1000 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L594) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L581) |
| cast_range_scepter | — | Scepter : Delta 1400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L600) |
| projectile_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L604) |
| stolen_mana_reduction | 0 % | Talent special_bonus_unique_rubick_6: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L606) |
| stolen_spell_cooldown_percent | 10 / 20 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L612) |
| spell_amp_percent | — | Talent special_bonus_unique_rubick_5: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L617) |
| duration | 180 / 240 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L621) |
| curiosity_steal_factor | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L626) |

### Telekinesis Land
- ID: `rubick_telekinesis_land` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8388)
- Режим: Point / Immediate / Aoe / DontCancelChannel / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 300 / 325 / 350 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L326) |

### rubick_hidden1
- ID: `rubick_hidden1` | 
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### rubick_hidden2
- ID: `rubick_hidden2` | 
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Curiosity
- ID: `rubick_curiosity` | слот 10 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8411)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 1 (curiosity_attack_damage); **verified**; AbilityDescription.
- StatusResistance; Enemy/Single; base; 0.3 (curiosity_modifier_amp); **contradicted**; AbilityDescription.
- BuffDuration; Caster/Single; base; 0.3 (curiosity_modifier_amp); **untested**; AbilityDescription.
- AreaOfEffect; Caster/Single; base; 2 (curiosity_aoe_bonus); **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| curiosity_per_spell_cast | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L519) |
| curiosity_duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L520) |
| curiosity_per_level | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L521) |
| curiosity_attack_damage | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L524) |
| curiosity_modifier_amp | 0.3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L525) |
| curiosity_aoe_bonus | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L526) |
| curiosity_per_kill | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L528) |
| grace_period | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L529) |
| curiosity_factor | 0 | Talent special_bonus_unique_rubick_curiosity_factor: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L530) |
| charge_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L536) |

### Telekinesis Land
- ID: `rubick_telekinesis_land_self` | слот 11 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8390)
- Режим: Point / Aoe / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 300 / 325 / 350 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rubick.txt#L349) |

### rubick_hidden3
- ID: `rubick_hidden3` | 
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### rubick_hidden4
- ID: `rubick_hidden4` | 
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### rubick_hidden5
- ID: `rubick_hidden5` | 
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
