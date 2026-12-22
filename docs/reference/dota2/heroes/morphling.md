# Morphling

ID: 10 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=10), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Morphling). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Перераспределяет собственное тело и заимствует чужой набор возможностей.
- **Свобода применения и контригра:** Переключаться между живучестью и уроном; давление в окно смены формы.
- **Урок для кастомок:** Перенастраиваемые параметры требуют понятных обратимых компромиссов, как у кастомного Bane.

## Исходные параметры (Valve API)
- STR 16 + 2.8; AGI 33 + 4.2; INT 19 + 2.
- HP 520; mana 303; атака 45–54; броня 4.5; MR 25; MS 285; BAT 1.5; range 350. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Durable, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +15% Magic Resistance — `special_bonus_magic_resistance_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L47)).
- Уровень 10: +12s Morph Duration — `special_bonus_unique_morphling_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L48)).
- Уровень 15: +250 Waveform Range — `special_bonus_unique_morphling_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L49)).
- Уровень 15: +75 Attack Range — `special_bonus_attack_range_75` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L50)).
- Уровень 20: -3s Adaptive Strike Cooldown — `special_bonus_unique_morphling_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L51)).
- Уровень 20: +15 Agility — `special_bonus_agility_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L52)).
- Уровень 25: -40% Waveform Cooldown — `special_bonus_unique_morphling_waveform_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L53)).
- Уровень 25: +35 Strength — `special_bonus_strength_35` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L54)).

## Способности и дополнительные действия

### Waveform
- ID: `morphling_waveform` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2403)
- Режим: Point / RootDisables / Overshoot; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 115; range: 700 / 775 / 850 / 925; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (AbilityDamage); area=200 [width]; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 700 / 775 / 850 / 925 (AbilityCastRange); **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Morphling#Waveform).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | Talent special_bonus_unique_morphling_waveform_cooldown: Percent -40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L383) |
| AbilityManaCost | 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L362) |
| AbilityCastRange | 700 / 775 / 850 / 925 | Talent special_bonus_unique_morphling_1: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L378) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L350) |
| AbilityDamage | 75 / 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L358) |
| speed | 1250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L368) |
| width | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L369) |

### Adaptive Strike
- ID: `morphling_adaptive_strike_agi` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2408)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 17 / 14 / 11 / 8; mana: 40 / 50 / 60 / 70; range: 600 / 675 / 750 / 825; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 50 / 70 / 90 / 110 (damage_base); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 1 / 1.5 / 2 / 2.5 (damage_max); **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 1.4 / 1.8 / 2.2 / 2.6 (stun_max); **untested**; AbilityDescription.
- Knockback; Enemy/Single; base; 350 (knockback_max); duration=0.5 [knockback_duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 14 / 11 / 8 | Talent special_bonus_unique_morphling_7: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L433) |
| AbilityManaCost | 40 / 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L422) |
| AbilityCastRange | 600 / 675 / 750 / 825 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L414) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L415) |
| damage_base | 50 / 70 / 90 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L438) |
| damage_min | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L443) |
| damage_max | 1 / 1.5 / 2 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L448) |
| stun_min | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L453) |
| stun_max | 1.4 / 1.8 / 2.2 / 2.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L457) |
| knockback_min | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L461) |
| knockback_max | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L465) |
| knockback_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L469) |
| projectile_speed | 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L473) |

### Attribute Shift (Agility Gain)
- ID: `morphling_morph_agi` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2449)
- Режим: NoTarget / Toggle; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Agility; Caster/Single; base; 4 / 8 / 12 / 16 (morph_rate); **contradicted**; AbilityDescription.
- Strength; Caster/Single; base; 4 / 8 / 12 / 16 (morph_rate); **contradicted**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L495) |
| points_per_tick | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L501) |
| morph_rate | 4 / 8 / 12 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L502) |
| mana_cost | 10 | Shard : Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L506) |
| castable_while_stunned | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L511) |

### Attribute Shift (Strength Gain)
- ID: `morphling_morph_str` | слот 4 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2457)
- Режим: NoTarget / Toggle; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Strength; Caster/Single; base; 4 / 8 / 12 / 16 (morph_rate); **contradicted**; AbilityDescription.
- Agility; Caster/Single; base; 4 / 8 / 12 / 16 (morph_rate); **contradicted**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L532) |
| points_per_tick | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L538) |
| morph_rate | 4 / 8 / 12 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L539) |
| mana_cost | 10 | Shard : Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L543) |
| castable_while_stunned | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L548) |

### Morph
- ID: `morphling_replicate` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2464)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 125 / 90 / 55; mana: 50; range: 700 / 850 / 1000; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=24 [duration]; **verified**; AbilityDescription.
- Multicast; Caster/Single; {'kind': 'Scepter'}; 2 (scepter_echo_count); **untested**; AbilityDescription.
- Illusion / Uncontrollable; Caster/Single; {'kind': 'Scepter'}; 2 (scepter_echo_count); duration=— [scepter_echo_visible_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Morphling#Morph).
- AcquiresAbility; Caster/Single; base; —; duration=24 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 125 / 90 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L654) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L658) |
| AbilityCastRange | 700 / 850 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L648) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L649) |
| duration | 24 | Talent special_bonus_unique_morphling_8: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L664) |
| scepter_echo_count | 0 | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L669) |
| scepter_echo_cast_delay | 0 | Scepter : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L674) |
| scepter_echo_damage_outgoing_pct | 0 % | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L679) |
| scepter_echo_damage_falloff_pct | — | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L684) |
| scepter_echo_damage_second_tooltip_only | — % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L688) |
| scepter_echo_min_model_scale | — | Scepter : Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L693) |
| scepter_echo_appear_distance | — | Scepter : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L697) |
| scepter_echo_visible_duration | — | Scepter : Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L701) |
| scepter_echo_retarget_radius | — | Scepter : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L706) |

### Morph Replicate
- ID: `morphling_morph_replicate` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2476)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L732) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L727) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L728) |

### Ebb and Flow
- ID: `morphling_ebb_and_flow` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2432)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastRange; Caster/Single; base; 25 (cast_range_per_str); **verified**; AbilityDescription.
- SlowResistance; Caster/Single; base; 25 (slow_resist_per_str); **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 25 (attack_range_per_agi); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 15 (move_speed_per_agi); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| swell_up_duration | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L841) |
| swell_down_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L842) |
| swell_duration | 5.2 | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L843) |
| max_swell_duration | 2.7 | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L848) |
| model_scale | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L854) |
| stats_pct | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L855) |
| attack_range_per_agi | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L860) |
| move_speed_per_agi | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L861) |
| cast_range_per_str | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L862) |
| slow_resist_per_str | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L863) |
| model_scale_max | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_morphling.txt#L865) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
