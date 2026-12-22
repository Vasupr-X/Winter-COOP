# Bristleback

ID: 99 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=99), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Bristleback). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Ориентация тела определяет защищённость; накопленный ответный урон делает преследование опасным.
- **Свобода применения и контригра:** Поворачиваться спиной, выбирать темп сближения; атаковать с выгодного угла, применять Break при возможности.
- **Урок для кастомок:** Направленная броня создаёт тактическую геометрию даже в PvE.

## Исходные параметры (Valve API)
- STR 22 + 2.8; AGI 17 + 1.8; INT 15 + 2.8.
- HP 640; mana 255; атака 56–62; броня 3.8333335; MR 25; MS 295; BAT 1.8; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Initiator, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +25 Attack Speed — `special_bonus_attack_speed_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L51)).
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L52)).
- Уровень 15: +250 Goo Cast Range — `special_bonus_unique_bristleback_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L53)).
- Уровень 15: +8%/4% Bristleback Back/Side Damage Reduction — `special_bonus_unique_bristleback_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L54)).
- Уровень 20: +25 Health Regen — `special_bonus_hp_regen_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L55)).
- Уровень 20: +20 Quill Stack Damage — `special_bonus_unique_bristleback_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L56)).
- Уровень 25: -35 Bristleback Damage Threshold — `special_bonus_unique_bristleback` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L57)).
- Уровень 25: +18 Warpath Damage Per Stack — `special_bonus_unique_bristleback_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L58)).

## Способности и дополнительные действия

### Viscous Nasal Goo
- ID: `bristleback_viscous_nasal_goo` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9419)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 1.75; mana: 10 / 15 / 20 / 25; range: 650; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Enemy/Single; base; 1 / 2 / 3 / 4 (base_armor); duration=5 [goo_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 12 (base_move_slow); duration=5 [goo_duration]; **contradicted**; AbilityDescription.
- Stackable / Max:stack_limit; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L490) |
| AbilityManaCost | 10 / 15 / 20 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L494) |
| AbilityCastRange | 650 | Talent special_bonus_unique_bristleback_5: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L507) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L486) |
| goo_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L500) |
| goo_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L501) |
| base_armor | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L502) |
| armor_per_stack | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L503) |
| base_move_slow | 12 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L504) |
| move_slow_per_stack | 3 / 6 / 9 / 12 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L505) |
| stack_limit | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L506) |

### Quill Spray
- ID: `bristleback_quill_spray` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9428)
- Режим: NoTarget / Immediate / Autocast; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 3 / 3 / 3 / 3; mana: 35 / 35 / 35 / 35; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 25 / 45 / 65 / 85 (quill_base_damage); area=700 [radius]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 30 (quill_stack_damage); area=700 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bristleback#Quill_Spray).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3 / 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L542) |
| AbilityManaCost | 35 / 35 / 35 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L546) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L538) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L552) |
| quill_base_damage | 25 / 45 / 65 / 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L557) |
| quill_stack_damage | 30 | Talent special_bonus_unique_bristleback_2: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L558) |
| quill_stack_duration | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L563) |
| max_damage | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L564) |
| projectile_speed | 2400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L565) |

### Bristleback
- ID: `bristleback_bristleback` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9438)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TurnRate; Caster/Single; {'kind': 'Scepter'}; -100 (activation_turn_rate_pct); **verified**; [Liquipedia](https://liquipedia.net/dota2/Bristleback#Bristleback).
- DamageReduction; Caster/Single; base; 16 / 24 / 32 / 40 (back_damage_reduction); **verified**; AbilityDescription.
- DamageReduction; Caster/Single; base; 8 / 12 / 16 / 20 (side_damage_reduction); **verified**; AbilityDescription.
- TriggersAbility / bristleback_quill_spray; Enemy/—; base; 275 / 250 / 225 / 200 (quill_release_threshold); **contradicted**; AbilityDescription.
- TriggersAbility / bristleback_quill_spray; Enemy/—; {'kind': 'Scepter'}; 5 (activation_num_quill_sprays); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Scepter'}; -40 (activation_movement_speed_pct); **verified**; AbilityDescription.
- Disarm; Caster/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L580) |
| side_damage_reduction | 8 / 12 / 16 / 20 % | Talent special_bonus_unique_bristleback_6: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L587) |
| back_damage_reduction | 16 / 24 / 32 / 40 % | Talent special_bonus_unique_bristleback_6: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L596) |
| side_angle | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L605) |
| back_angle | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L606) |
| quill_release_threshold | 275 / 250 / 225 / 200 | Talent special_bonus_unique_bristleback: Delta -35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L607) |
| quill_release_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L612) |
| activation_cooldown | 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L621) |
| activation_manacost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L622) |
| activation_delay | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L623) |
| activation_num_quill_sprays | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L624) |
| activation_spray_interval | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L625) |
| activation_angle | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L626) |
| activation_movement_speed_pct | -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L628) |
| activation_turn_rate_pct | -100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L629) |
| activation_disable_turning | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L630) |
| activation_ignore_cast_angle | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L631) |
| activation_turn_rate | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L632) |

### Hairball
- ID: `bristleback_hairball` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9468)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 15; mana: 60; range: 750; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / bristleback_viscous_nasal_goo; Enemy/Area; base; 2 (goo_stacks); area=700 [radius]; **verified**; AbilityDescription.
- TriggersAbility / bristleback_quill_spray; Enemy/Area; base; 1 (quill_stacks); area=700 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L448) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L452) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L441) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L442) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L458) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L459) |
| quill_stacks | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L464) |
| goo_stacks | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L465) |

### Warpath
- ID: `bristleback_warpath` | слот 5 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9451)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 12 / 16 / 20 (damage_per_stack); duration=16 / 18 / 20 [stack_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 2 / 2.5 / 3 (move_speed_per_stack); duration=16 / 18 / 20 [stack_duration]; **verified**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_per_stack | 12 / 16 / 20 | Facet special_bonus_facet_bristleback_berserk: Replace 5; Talent special_bonus_unique_bristleback_3: Delta 18 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L715) |
| move_speed_per_stack | 2 / 2.5 / 3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L730) |
| stack_duration | 16 / 18 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L731) |
| max_stacks | 8 / 10 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L732) |

### Prickly
- ID: `bristleback_prickly` | слот 6 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9475)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Caster/Single; base; 5 (amp_pct); **verified**; AbilityDescription.
- StatusResistance; Enemy/Single; base; 5 (amp_pct); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| amp_pct | 5 % | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L656) |
| angle | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bristleback.txt#L661) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
