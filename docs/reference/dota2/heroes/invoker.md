# Invoker

ID: 74 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=74), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Invoker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Комбинаторная грамматика сфер: набор заклинаний и последовательность подготовки меняются.
- **Свобода применения и контригра:** Выбирать ограниченный доступный набор под ситуацию; давить до подготовки.
- **Урок для кастомок:** Большой набор интересен, когда доступ и переключение являются решениями.

## Исходные параметры (Valve API)
- STR 19 + 2.5; AGI 14 + 2; INT 22 + 4.
- HP 580; mana 339; атака 41–47; броня 1.3333335; MR 25; MS 280; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Disabler, Escape, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +40 Ice Wall DPS — `special_bonus_unique_invoker_ice_wall_dps` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L107)).
- Уровень 10: -5s Tornado Cooldown — `special_bonus_unique_invoker_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L108)).
- Уровень 15: +25 Alacrity Damage/Speed — `special_bonus_unique_invoker_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L109)).
- Уровень 15: -6s Cold Snap Cooldown — `special_bonus_unique_invoker_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L110)).
- Уровень 20: 2x Quas/Wex/Exort Active Bonuses — `special_bonus_unique_invoker_13` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L111)).
- Уровень 20: +50% Forged Spirit Armor Reduction — `special_bonus_unique_invoker_forged_spirit_armor_reduction` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L112)). Число: Percent 50 в armor_per_attack; соответствие ключа подтверждено по ID таланта.
- Уровень 25: Radial Deafening Blast — `special_bonus_unique_invoker_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L113)).
- Уровень 25: +2 Chaos Meteors — `special_bonus_unique_invoker_additional_chaos_meteors` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L114)).

## Способности и дополнительные действия

### Quas
- ID: `invoker_quas` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6715)
- Режим: NoTarget / Immediate / IgnoreChannel / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 (hp_regen_per_instance); **verified**; AbilityDescription.
- Strength; Caster/Single; base; 1 (strength_bonus); **verified**; AbilityDescription.
- AbilityLevel; Caster/Single; {'kind': 'Scepter'}; 1 (scepter_bonus_levels); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L473) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L474) |
| max_level | 8 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L485) |
| hp_regen_per_instance | 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 | Talent special_bonus_unique_invoker_13: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L491) |
| strength_bonus | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L503) |
| scepter_bonus_levels | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L505) |

### Wex
- ID: `invoker_wex` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6727)
- Режим: NoTarget / Immediate / IgnoreChannel / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 0.6 / 1.2 / 1.8 / 2.4 / 3 / 3.6 / 4.2 / 4.8 / 5.4 (move_speed_per_instance); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 (attack_speed_per_instance); **verified**; AbilityDescription.
- Agility; Caster/Single; base; 1 (agility_bonus); **verified**; AbilityDescription.
- AbilityLevel; Caster/Single; {'kind': 'Scepter'}; 1 (scepter_bonus_levels); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L537) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L538) |
| max_level | 8 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L548) |
| move_speed_per_instance | 0.6 / 1.2 / 1.8 / 2.4 / 3 / 3.6 / 4.2 / 4.8 / 5.4 % | Talent special_bonus_unique_invoker_13: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L554) |
| attack_speed_per_instance | 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 | Talent special_bonus_unique_invoker_13: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L559) |
| agility_bonus | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L569) |
| scepter_bonus_levels | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L571) |

### Exort
- ID: `invoker_exort` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6739)
- Режим: NoTarget / Immediate / IgnoreChannel / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 (bonus_damage_per_instance); **verified**; AbilityDescription.
- Intelligence; Caster/Single; base; 1 (intelligence_bonus); **verified**; AbilityDescription.
- AbilityLevel; Caster/Single; {'kind': 'Scepter'}; 1 (scepter_bonus_levels); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L603) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L604) |
| max_level | 8 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L615) |
| bonus_damage_per_instance | 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 | Talent special_bonus_unique_invoker_13: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L621) |
| intelligence_bonus | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L635) |
| scepter_bonus_levels | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L637) |

### Invoked Spell
- ID: `invoker_empty1` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6762)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Invoked Spell
- ID: `invoker_empty2` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6764)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Invoke
- ID: `invoker_invoke` | слот 6 | innate, ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6766)
- Режим: NoTarget / Immediate / NotLearnable / IgnoreChannel / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 7; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AcquiresAbility; Caster/Single; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L697) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L698) |
| max_invoked_spells | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L705) |
| cooldown_reduction_per_orb | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L706) |
| first_ability_level | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L707) |
| second_ability_level | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L708) |
| third_ability_level | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L709) |

### Cold Snap
- ID: `invoker_cold_snap` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6773)
- Режим: UnitTarget / NotLearnable; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 19; mana: 100; range: 1000; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 28 / 36 / 44 / 52 / 60 / 68 / 76 / 84 / 92 (freeze_damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.4 (freeze_duration); **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 | Talent special_bonus_unique_invoker_9: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L770) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L760) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L757) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L758) |
| duration | 3 / 3.4 / 3.8 / 4.2 / 4.6 / 5 / 5.4 / 5.8 / 6.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L775) |
| freeze_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L780) |
| freeze_cooldown | 0.8 / 0.77 / 0.74 / 0.71 / 0.68 / 0.65 / 0.62 / 0.59 / 0.56 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L781) |
| freeze_damage | 28 / 36 / 44 / 52 / 60 / 68 / 76 / 84 / 92 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L786) |
| damage_trigger | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L796) |

### Ghost Walk
- ID: `invoker_ghost_walk` | слот 8 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6783)
- Режим: NoTarget / Immediate / NotLearnable / IgnoreChannel; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 40; mana: 175; range: 0; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=50 [duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 (health_regen); duration=50 [duration]; **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 (mana_regen); duration=50 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -20 / -25 / -30 / -35 / -40 / -45 / -50 / -55 / -60 (enemy_slow); duration=50 [duration]; area=450 [area_of_effect]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; -20 / -15 / -10 / -5 / 0 / 5 / 10 / 15 / 20 (self_slow); duration=50 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=50 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Invoker#Ghost_Walk).
- TriggersAbility / invoker_ice_wall; Enemy/Area; {'kind': 'Shard'}; 1.25 (ice_wall_damage_multiplier); area=450 [area_of_effect]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L850) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L842) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L843) |
| duration | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L854) |
| area_of_effect | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L855) |
| enemy_slow | -20 / -25 / -30 / -35 / -40 / -45 / -50 / -55 / -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L859) |
| self_slow | -20 / -15 / -10 / -5 / 0 / 5 / 10 / 15 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L864) |
| aura_fade_time | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L870) |
| health_regen | 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L871) |
| mana_regen | 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L876) |
| apply_ice_wall_debuff | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L881) |
| ice_wall_damage_multiplier | 1 | Shard : Replace 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L886) |

### Tornado
- ID: `invoker_tornado` | слот 9 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6796)
- Режим: Point / NotLearnable / Overshoot; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 27; mana: 140; range: 2000; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Cyclone; Enemy/Area; base; 1.2 / 1.4 / 1.6 / 1.8 / 2 / 2.2 / 2.4 / 2.6 / 2.8 (lift_duration); area=200 [area_of_effect]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 50 (base_damage); area=200 [area_of_effect]; **contradicted**; AbilityDescription.
- Dispel / Basic; Enemy/Area; base; —; area=200 [area_of_effect]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Invoker#Tornado).
- Vision; —/Area; base; —; area=200 [vision_distance]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Invoker#Tornado).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Scepter'}; 50 / 60 / 70 / 80 / 90 / 100 / 110 / 120 / 130 (twister_damage); duration=2.7 / 2.9 / 3.1 / 3.3 / 3.5 / 3.7 / 3.9 / 4.1 / 4.3 [twister_duration]; area=150 [twister_radius]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=200 [area_of_effect]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 27 | Talent special_bonus_unique_invoker_3: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L954) |
| AbilityManaCost | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L948) |
| AbilityCastRange | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L945) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L946) |
| travel_distance | 1500 / 1800 / 2100 / 2400 / 2700 / 3000 / 3300 / 3600 / 3900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L959) |
| travel_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L964) |
| area_of_effect | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L965) |
| vision_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L970) |
| end_vision_duration | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L975) |
| lift_duration | 1.2 / 1.4 / 1.6 / 1.8 / 2 / 2.2 / 2.4 / 2.6 / 2.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L976) |
| base_damage | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L981) |
| wex_damage | 45 / 90 / 135 / 180 / 225 / 270 / 315 / 360 / 405 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L991) |
| twister_distance_interval | 0 | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L996) |
| twister_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1001) |
| twister_damage | 0 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1006) |
| twister_duration | 0 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1013) |
| twister_tick_rate | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1020) |

### E.M.P.
- ID: `invoker_emp` | слот 10 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6810)
- Режим: Point / NotLearnable / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 27; mana: 125; range: 950; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaBurn; Enemy/Area; base; 100 / 175 / 250 / 325 / 400 / 475 / 550 / 625 / 700 (mana_burned); area=675 [area_of_effect]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 (damage_per_mana_pct); area=675 [area_of_effect]; **untested**; AbilityDescription.
- ManaRestore; Caster/Single; base; 25 (self_mana_restore_pct); **untested**; AbilityDescription.
- Pull; Enemy/Area; {'kind': 'Shard'}; —; duration=2.9 [delay]; area=675 [area_of_effect]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 27 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1090) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1091) |
| AbilityCastRange | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1086) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1087) |
| delay | 2.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1097) |
| area_of_effect | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1102) |
| mana_burned | 100 / 175 / 250 / 325 / 400 / 475 / 550 / 625 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1107) |
| damage_per_mana_pct | 60 % | Shard : Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1112) |
| drag_speed | 0 | Shard : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1118) |
| self_mana_restore_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1123) |

### Alacrity
- ID: `invoker_alacrity` | слот 11 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6822)
- Режим: UnitTarget / NotLearnable; цель: Friendly / Hero / Creep; тип урона: Physical; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 15; mana: 75; range: 700; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Ally/Single; base; 10 / 22 / 34 / 46 / 58 / 70 / 82 / 94 / 106 (bonus_attack_speed); duration=9 [duration]; **verified**; AbilityDescription.
- AttackDamage; Ally/Single; base; 10 / 22 / 34 / 46 / 58 / 70 / 82 / 94 / 106 (bonus_damage); duration=9 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1192) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1193) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1188) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1189) |
| bonus_attack_speed | 10 / 22 / 34 / 46 / 58 / 70 / 82 / 94 / 106 | Talent special_bonus_unique_invoker_5: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1199) |
| bonus_damage | 10 / 22 / 34 / 46 / 58 / 70 / 82 / 94 / 106 | Talent special_bonus_unique_invoker_5: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1205) |
| duration | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1218) |

### Chaos Meteor
- ID: `invoker_chaos_meteor` | слот 12 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6832)
- Режим: Point / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 50; mana: 200; range: 700; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 55 / 75 / 95 / 115 / 135 / 155 / 175 / 195 / 215 (main_damage); area=275 [area_of_effect]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 12 / 16 / 20 / 24 / 28 / 32 / 36 / 40 / 44 (burn_dps); duration=3 [burn_duration]; area=275 [area_of_effect]; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; area=500 [vision_distance]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Invoker#Chaos_Meteor).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1285) |
| AbilityManaCost | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1275) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1272) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1273) |
| land_time | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1289) |
| area_of_effect | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1290) |
| travel_distance | 465 / 615 / 780 / 930 / 1095 / 1245 / 1410 / 1575 / 1725 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1296) |
| travel_speed | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1305) |
| damage_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1309) |
| vision_distance | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1315) |
| end_vision_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1320) |
| main_damage | 55 / 75 / 95 / 115 / 135 / 155 / 175 / 195 / 215 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1321) |
| burn_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1326) |
| burn_dps | 12 / 16 / 20 / 24 / 28 / 32 / 36 / 40 / 44 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1327) |
| meteor_count | 1 | Talent special_bonus_unique_invoker_additional_chaos_meteors: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1334) |

### Sun Strike
- ID: `invoker_sun_strike` | слот 13 | has_shard_upgrade, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6849)
- Режим: Point / NotLearnable / Aoe; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 23; mana: 175; range: 0; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 175 / 215 / 255 / 295 / 335 / 375 / 415 / 455 / 495 (damage); area=175 [area_of_effect]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=4 [vision_duration]; area=400 [vision_distance]; **verified**; AbilityDescription.
- TriggersAbility / invoker_forge_spirit; Caster/Single; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.
- Nuke / Pure; Enemy/Global; {'kind': 'Scepter'}; 175 / 215 / 255 / 295 / 335 / 375 / 415 / 455 / 495 (damage); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1413) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1401) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1397) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1398) |
| delay | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1407) |
| area_of_effect | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1408) |
| damage | 175 / 215 / 255 / 295 / 335 / 375 / 415 / 455 / 495 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1418) |
| vision_distance | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1423) |
| vision_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1428) |
| cataclysm_count | 0 | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1429) |
| cataclysm_cooldown | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1434) |
| cataclysm_min_range | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1438) |
| cataclysm_max_range | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1442) |
| cataclysm_damage_pct | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1446) |
| create_forged_spirit_on_hero_damage | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1450) |

### Forge Spirit
- ID: `invoker_forge_spirit` | слот 14 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6859)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 27; mana: 75; range: 0; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=24 / 30 / 36 / 42 / 48 / 54 / 60 / 66 / 72 [spirit_duration]; **verified**; AbilityDescription.
- Armor; Enemy/Single; base; 0.8 / 0.9 / 1 / 1.1 / 1.2 / 1.3 / 1.4 / 1.5 / 1.6 (armor_per_attack); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 27 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1505) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1506) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1507) |
| spirit_damage | 20 / 30 / 40 / 50 / 60 / 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1513) |
| spirit_mana | 100 / 150 / 200 / 250 / 300 / 350 / 400 / 450 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1518) |
| spirit_armor | 0 / 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1523) |
| spirit_attack_range | 305 / 360 / 415 / 470 / 525 / 580 / 635 / 690 / 745 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1528) |
| spirit_hp | 300 / 400 / 500 / 600 / 700 / 800 / 900 / 1000 / 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1533) |
| spirit_duration | 24 / 30 / 36 / 42 / 48 / 54 / 60 / 66 / 72 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1537) |
| armor_per_attack | 0.8 / 0.9 / 1 / 1.1 / 1.2 / 1.3 / 1.4 / 1.5 / 1.6 | Talent special_bonus_unique_invoker_forged_spirit_armor_reduction: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1542) |
| extra_spirit_count_quas | 1 / 1 / 1 / 2 / 2 / 2 / 2 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1548) |
| extra_spirit_count_exort | 1 / 1 / 1 / 2 / 2 / 2 / 2 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1553) |

### Ice Wall
- ID: `invoker_ice_wall` | слот 15 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6875)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 23; mana: 125; range: 0; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 / 36 / 42 / 48 / 54 / 60 / 66 / 72 / 78 (damage_per_second); duration=3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 [duration]; area=105 [wall_width]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -30 / -45 / -60 / -75 / -90 / -105 / -120 / -135 / -150 (slow); duration=2 [slow_duration]; area=105 [wall_width]; **verified**; AbilityDescription.
- Root; Enemy/Area; {'kind': 'Scepter'}; 2.5 (root_duration); area=150 [wall_width]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 325 (root_damage); area=150 [wall_width]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=150 [wall_width]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1650) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1651) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1652) |
| duration | 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1659) |
| slow | -30 / -45 / -60 / -75 / -90 / -105 / -120 / -135 / -150 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1664) |
| slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1669) |
| damage_per_second | 30 / 36 / 42 / 48 / 54 / 60 / 66 / 72 / 78 | Talent special_bonus_unique_invoker_ice_wall_dps: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1670) |
| tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1676) |
| wall_place_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1677) |
| wall_total_length | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1678) |
| wall_width | 105 | Scepter : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1684) |
| vector_cast_range | 0 | Scepter : Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1691) |
| glacier_formation_delay | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1697) |
| glacier_formation_speed | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1698) |
| root_delay | 0 | Scepter : Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1699) |
| root_duration | 0 | Scepter : Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1704) |
| root_damage | 0 | Scepter : Delta 325 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1710) |

### Deafening Blast
- ID: `invoker_deafening_blast` | слот 16 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6889)
- Режим: Point / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 36; mana: 250; range: 1000; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 70 / 110 / 150 / 190 / 230 / 270 / 310 / 350 / 390 (damage); area=1000 [travel_distance]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; —; duration=1.1 / 1.2 / 1.3 / 1.4 / 1.5 / 1.6 / 1.7 / 1.8 / 1.9 [knockback_duration]; area=1000 [travel_distance]; **verified**; AbilityDescription.
- Disarm; Enemy/Area; base; 1.5 / 2 / 2.5 / 3 / 3.5 / 4 / 4.5 / 5 / 5.5 (disarm_duration); area=1000 [travel_distance]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1795) |
| AbilityManaCost | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1796) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1791) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1792) |
| travel_distance | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1804) |
| travel_speed | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1809) |
| radius_start | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1810) |
| radius_end | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1815) |
| end_vision_duration | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1820) |
| damage | 70 / 110 / 150 / 190 / 230 / 270 / 310 / 350 / 390 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1821) |
| knockback_duration | 1.1 / 1.2 / 1.3 / 1.4 / 1.5 / 1.6 / 1.7 / 1.8 / 1.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1826) |
| disarm_duration | 1.5 / 2 / 2.5 / 3 / 3.5 / 4 / 4.5 / 5 / 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1831) |
| radial_count | 1 | Talent special_bonus_unique_invoker_2: Delta 11 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_invoker.txt#L1836) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
