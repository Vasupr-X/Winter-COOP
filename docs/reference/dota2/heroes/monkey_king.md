# Monkey King

ID: 114 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=114), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Monkey_King). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Деревья, маскировка и территория армии составляют разные способы пространственного взаимодействия.
- **Свобода применения и контригра:** Выбирать высоту, укрытие и позицию Command; рубить деревья и выталкивать.
- **Урок для кастомок:** Карта становится частью контроллера героя.

## Исходные параметры (Valve API)
- STR 19 + 2.8; AGI 23 + 3.7; INT 20 + 1.8.
- HP 580; mana 315; атака 52–56; броня 4.8333335; MR 25; MS 300; BAT 1.6; range 300. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Disabler, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +200 Tree Dance Cast Range — `special_bonus_unique_monkey_king_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L43)).
- Уровень 10: +0.25s Boundless Strike Stun Duration — `special_bonus_unique_monkey_king_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L44)).
- Уровень 15: 0 Cooldown Primal Spring — `special_bonus_unique_monkey_king_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L45)).
- Уровень 15: +110 Jingu Mastery Damage — `special_bonus_unique_monkey_king_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L46)).
- Уровень 20: Jingu Mastery Undispellable — `special_bonus_unique_monkey_king_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L47)).
- Уровень 20: +60% Boundless Strike Critical Damage — `special_bonus_unique_monkey_king_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L48)).
- Уровень 25: -1 Jingu Mastery Required Hits — `special_bonus_unique_monkey_king_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L49)).
- Уровень 25: Additional Wukong's Command Ring — `special_bonus_unique_monkey_king_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L50)).

## Способности и дополнительные действия

### Boundless Strike
- ID: `monkey_king_boundless_strike` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10817)
- Режим: Point / NormalWhenStolen; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 85 / 90 / 95 / 100; range: 1100; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 25 / 50 / 75 / 100 (strike_flat_damage); area=150 [strike_radius]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; base; 0.75 / 1 / 1.25 / 1.5 (stun_duration); area=150 [strike_radius]; **verified**; AbilityDescription.
- Critical; Caster/Single; base; 120 / 130 / 140 / 150 (strike_crit_mult); **contradicted**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; AbilityDescription.
- TriggersAbility / monkey_king_primal_spring; Enemy/—; {'kind': 'Shard'}; 35 (spring_channel_pct); **verified**; AbilityDescription.
- Dash; Caster/Single; {'kind': 'Shard'}; 1100 (strike_cast_range); duration=0.2 [duration]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=150 [strike_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L291) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L272) |
| AbilityCastRange | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L300) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L263) |
| stun_duration | 0.75 / 1 / 1.25 / 1.5 | Talent special_bonus_unique_monkey_king_9: Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L278) |
| strike_crit_mult | 120 / 130 / 140 / 150 % | Talent special_bonus_unique_monkey_king_10: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L283) |
| strike_flat_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L289) |
| strike_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L295) |
| strike_cast_range | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L304) |
| acceleration_z | 5000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L309) |
| min_height_above_lowest | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L310) |
| min_height_above_highest | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L311) |
| max_horizontal_acceleration | 30000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L312) |
| duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L313) |
| spring_channel_pct | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L314) |

### Tree Dance
- ID: `monkey_king_tree_dance` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10799)
- Режим: UnitTarget / RootDisables; цель: Enemy / Tree; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.9 / 0.6 / 0.3 / 0; mana: 0; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 1000 (ground_jump_distance); **untested**; AbilityDescription.
- Stun; Caster/Single; base; 3 (unperched_stunned_duration); **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; area=700 [perched_day_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Monkey_King#Tree_Dance).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.9 / 0.6 / 0.3 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L418) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L422) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L413) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L414) |
| leap_speed | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L428) |
| spring_leap_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L431) |
| give_up_distance | 1850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L433) |
| ground_jump_distance | 1000 | Talent special_bonus_unique_monkey_king_7: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L434) |
| perched_jump_distance | 1000 | Talent special_bonus_unique_monkey_king_7: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L439) |
| jump_damage_cooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L444) |
| perched_day_vision | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L452) |
| perched_night_vision | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L453) |
| perched_spot_height | 192 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L454) |
| unperched_stunned_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L455) |
| top_level_height | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L456) |
| impact_damage_tooltip | 140 / 210 / 280 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L457) |
| impact_movement_slow_tooltip | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L461) |
| range | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L462) |
| max_level | 4 | Facet special_bonus_facet_monkey_king_simian_stride: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L463) |

### Primal Spring
- ID: `monkey_king_primal_spring` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10808)
- Режим: Point / Aoe / Channelled / NotLearnable / RootDisables / Overshoot; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 110 / 200 / 290 / 380 (impact_damage); area=375 [impact_radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 30 / 40 / 50 / 60 (impact_movement_slow); duration=4 [impact_slow_duration]; area=375 [impact_radius]; **untested**; AbilityDescription.
- Dash; Caster/Single; base; 800 (AbilityCastRange); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | Talent special_bonus_unique_monkey_king_8: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L509) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L503) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L495) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L494) |
| AbilityChannelTime | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L499) |
| impact_damage | 110 / 200 / 290 / 380 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L515) |
| impact_movement_slow | 30 / 40 / 50 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L519) |
| impact_slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L520) |
| impact_radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L521) |

### Jingu Mastery
- ID: `monkey_king_jingu_mastery` | слот 4 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10825)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Lifesteal; Caster/Single; base; 20 / 40 / 60 / 80 (lifesteal); duration=35 [max_duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 30 / 80 / 130 / 180 (bonus_damage); duration=35 [max_duration]; **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L663) |
| required_hits | 4 | Talent special_bonus_unique_monkey_king_11: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L669) |
| counter_duration | 5.5 / 7 / 8.5 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L674) |
| charges | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L675) |
| bonus_damage | 30 / 80 / 130 / 180 | Talent special_bonus_unique_monkey_king_2: Delta 110 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L676) |
| lifesteal | 20 / 40 / 60 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L682) |
| max_duration | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L683) |
| buff_is_undispellable | 0 | Talent special_bonus_unique_monkey_king_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L684) |

### Mischief
- ID: `monkey_king_mischief` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10839)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 24.5; mana: 0 / 0 / 0 / 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- NeedsKind; Caster/Single; base; —; **untested**; AbilityDescription.
- DamageNegation; Caster/Single; base; —; duration=0.1 [invul_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 8 (movespeed); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24.5 | HeroLevel : Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L351) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L342) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L334) |
| movespeed | 8 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L348) |
| reveal_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L349) |
| invul_duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L357) |

### Wukong's Command
- ID: `monkey_king_wukongs_command` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10859)
- Режим: Point / Aoe / NormalWhenStolen; цель: — / Hero; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 100; range: 0; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; —; duration=14 [duration]; area=750 [second_radius]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_monkey_king_6'} / 25; —; duration=14 [duration]; area=1100 [third_radius]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; 5 (num_first_soldiers); duration=14 [duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; 9 (num_second_soldiers); duration=14 [duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_monkey_king_6'} / 25; 7 (num_third_soldiers); duration=14 [duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; {'kind': 'Scepter'}; —; duration=— [scepter_spawn_duration]; **verified**; AbilityDescription.
- Armor; Caster/Single; base; 15 / 20 / 25 (bonus_armor); duration=14 [duration]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Scepter'}; —; duration=— [scepter_spawn_duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L570) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L574) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L565) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L564) |
| first_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L580) |
| second_radius | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L585) |
| third_radius | — | Talent special_bonus_unique_monkey_king_6: Replace 1100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L590) |
| num_first_soldiers | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L595) |
| num_second_soldiers | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L596) |
| num_third_soldiers | — | Talent special_bonus_unique_monkey_king_6: Replace 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L597) |
| move_speed | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L601) |
| bonus_armor | 15 / 20 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L602) |
| attack_speed | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L606) |
| duration | 14 | Facet special_bonus_facet_monkey_king_wukongs_faithful: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L609) |
| cast_range | 625 | Talent special_bonus_unique_monkey_king_6: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L619) |
| cast_range_scepter | — | Scepter : Delta 1550 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L625) |
| cooldown_scepter | — | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L630) |
| scepter_spawn_interval | — | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L634) |
| scepter_spawn_duration | — | Scepter : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L638) |

### Spring Early
- ID: `monkey_king_primal_spring_early` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10814)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L543) |

### Revert Form
- ID: `monkey_king_untransform` | слот 8 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10856)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L383) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L388) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L376) |
| AbilityDuration | 10 / 10 / 10 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L384) |

### Changing of the Guard
- ID: `monkey_king_transfiguration` | слот 9 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10853)
- Режим: Point / NotLearnable / RootDisables; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 5; mana: 0; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invulnerability; Caster/Single; {'kind': 'While', 'ability': 'monkey_king_wukongs_command', 'ability_name': "Wukong's Command"}; —; duration=1.5 [transfiguration_duration]; **untested**; AbilityDescription.
- Disarm; Caster/Single; {'kind': 'While', 'ability': 'monkey_king_wukongs_command', 'ability_name': "Wukong's Command"}; 1.5 (transfiguration_duration); **untested**; AbilityDescription.
- Silence; Caster/Single; {'kind': 'While', 'ability': 'monkey_king_wukongs_command', 'ability_name': "Wukong's Command"}; 1.5 (transfiguration_duration); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L714) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L717) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L707) |
| transfiguration_duration | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L723) |
| initial_cooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_monkey_king.txt#L724) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
