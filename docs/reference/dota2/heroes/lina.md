# Lina

ID: 25 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=25), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lina). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Заклинания поддерживают боевой темп, переходящий в усиленную обычную атаку.
- **Свобода применения и контригра:** Выбор между прокастом и длительным боем; не давать поддерживать темп.
- **Урок для кастомок:** Синергия разных типов урона без обязательной фиксированной комбинации.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 21 + 2.6; INT 28 + 4.
- HP 620; mana 411; атака 49–57; броня 3.5; MR 25; MS 290; BAT 1.6; range 670. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Carry, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +100 Light Strike Array Cast Range — `special_bonus_unique_lina_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L54)).
- Уровень 10: -3s Dragon Slave Cooldown — `special_bonus_unique_lina_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L55)).
- Уровень 15: +30 Damage — `special_bonus_attack_damage_30` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L56)).
- Уровень 15: +110 Light Strike Array Damage — `special_bonus_unique_lina_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L57)).
- Уровень 20: -20s Laguna Blade Cooldown — `special_bonus_unique_lina_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L58)).
- Уровень 20: +10/1% Fiery Soul Per Stack — `special_bonus_unique_lina_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L59)).
- Уровень 25: +1s Slow Burn Duration — `special_bonus_unique_lina_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L60)).
- Уровень 25: 150% Attack Crit On Targets Affected By Slow Burn — `special_bonus_unique_lina_crit_debuff` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L61)).

## Способности и дополнительные действия

### Dragon Slave
- ID: `lina_dragon_slave` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L887)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 11 / 10 / 9 / 8; mana: 90 / 100 / 110 / 120; range: 1075; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 65 / 125 / 185 / 245 (dragon_slave_damage); area=1075 [dragon_slave_distance]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 10 / 9 / 8 | Talent special_bonus_unique_lina_1: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L346) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L323) |
| AbilityCastRange | 1075 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L313) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L314) |
| AbilityDuration | 0.6875 / 0.6875 / 0.6875 / 0.6875 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L319) |
| dragon_slave_damage | 65 / 125 / 185 / 245 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L329) |
| dragon_slave_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L333) |
| dragon_slave_width_initial | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L334) |
| dragon_slave_width_end | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L339) |
| dragon_slave_distance | 1075 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L344) |

### Light Strike Array
- ID: `lina_light_strike_array` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L894)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 13 / 11 / 9 / 7; mana: 100 / 110 / 120 / 130; range: 700; cast point: 0.45 / 0.45 / 0.45 / 0.45; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 80 / 125 / 170 / 215 (light_strike_array_damage); area=250 [light_strike_array_aoe]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 / 1.6 / 2 / 2.4 (light_strike_array_stun_duration); area=250 [light_strike_array_aoe]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=250 [light_strike_array_aoe]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 11 / 9 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L374) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L378) |
| AbilityCastRange | 700 | Talent special_bonus_unique_lina_4: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L384) |
| AbilityCastPoint | 0.45 / 0.45 / 0.45 / 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L370) |
| light_strike_array_aoe | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L389) |
| light_strike_array_delay_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L394) |
| light_strike_array_stun_duration | 1.2 / 1.6 / 2 / 2.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L399) |
| light_strike_array_damage | 80 / 125 / 170 / 215 | Talent special_bonus_unique_lina_3: Delta 110 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L400) |

### Fiery Soul
- ID: `lina_fiery_soul` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L903)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 7 / 14 / 21 / 28 (fiery_soul_attack_speed_bonus); duration=16 [fiery_soul_stack_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 1 / 1.5 / 2 / 2.5 (fiery_soul_move_speed_bonus); duration=16 [fiery_soul_stack_duration]; **contradicted**; AbilityDescription.
- Stackable / Max:fiery_soul_max_stacks; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| fiery_soul_attack_speed_bonus | 7 / 14 / 21 / 28 | Talent special_bonus_unique_lina_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L425) |
| fiery_soul_move_speed_bonus | 1 / 1.5 / 2 / 2.5 % | Talent special_bonus_unique_lina_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L430) |
| fiery_soul_max_stacks | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L436) |
| fiery_soul_stack_duration | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L437) |

### Flame Cloak
- ID: `lina_flame_cloak` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L924)
- Режим: Immediate / NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 25; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- UnobstructedMovement; Caster/Single; base; —; duration=8 [flame_cloak_duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 40 (magic_resistance); duration=8 [flame_cloak_duration]; **verified**; AbilityDescription.
- SpellAmplification; Caster/Single; base; 30 (spell_amp); duration=8 [flame_cloak_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L461) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L465) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L462) |
| flame_cloak_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L471) |
| magic_resistance | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L472) |
| spell_amp | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L477) |
| visualzdelta | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L482) |
| zchangespeed | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L483) |

### Slow Burn
- ID: `lina_slow_burn` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L943)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 64 (burn_damage_pct); duration=4 [burn_duration]; **contradicted**; AbilityDescription.
- Critical; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_lina_crit_debuff'} / 25; 150 (target_crit_multiplier); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| impact_damage_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L583) |
| burn_damage_pct | 64 % | Talent special_bonus_unique_lina_7: Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L584) |
| burn_duration | 4 | Talent special_bonus_unique_lina_7: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L589) |
| additional_tick_total_damage_tooltip | 0 | Talent special_bonus_unique_lina_7: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L594) |
| target_crit_multiplier | 0 | Talent special_bonus_unique_lina_crit_debuff: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L599) |

### Laguna Blade
- ID: `lina_laguna_blade` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L913)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 70 / 60 / 50; mana: 150 / 300 / 450; range: 750; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 360 / 525 / 690 (damage); **verified**; AbilityDescription.
- TriggersAbility / lina_fiery_soul; Caster/Single; {'kind': 'Shard'}; 12 (supercharge_stacks); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 / 60 / 50 | Talent special_bonus_unique_lina_6: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L537) |
| AbilityManaCost | 150 / 300 / 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L522) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L513) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L514) |
| damage | 360 / 525 / 690 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L532) |
| damage_delay | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L536) |
| supercharge_duration | 0 | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L546) |
| supercharge_stacks | 0 | Shard : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lina.txt#L551) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
