# Skywrath Mage

ID: 101 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=101), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Skywrath_Mage). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Точечный магический фокус с усилением уязвимости и зоной распределяемого урона.
- **Свобода применения и контригра:** Сочетать контроль союзников и выбор цели; разделять или переживать урон.
- **Урок для кастомок:** Сильный командный фокус может зависеть от внешней подготовки.

## Исходные параметры (Valve API)
- STR 22 + 2; AGI 13 + 0.8; INT 25 + 4.1.
- HP 640; mana 375; атака 41–51; броня 0.16666675; MR 25; MS 325; BAT 1.7; range 625. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +5 Shield Of The Scion Barrier — `special_bonus_unique_skywrath_scion_shield_barrier` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L54)).
- Уровень 10: +125 Arcane Bolt Cast Range — `special_bonus_unique_skywrath_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L55)).
- Уровень 15: -5s Ancient Seal Cooldown — `special_bonus_unique_skywrath` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L56)).
- Уровень 15: +25% Concussive Shot Slow — `special_bonus_unique_skywrath_concussive_shot_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L57)).
- Уровень 20: Global Concussive Shot — `special_bonus_unique_skywrath_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L58)).
- Уровень 20: +8% Ancient Seal Increased Magic Damage — `special_bonus_unique_skywrath_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L59)).
- Уровень 25: +1.5x Arcane Bolt Int Multiplier — `special_bonus_unique_skywrath_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L60)).
- Уровень 25: +350 Mystic Flare Damage — `special_bonus_unique_skywrath_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L61)).

## Способности и дополнительные действия

### Arcane Bolt
- ID: `skywrath_mage_arcane_bolt` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9637)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 5 / 4 / 3 / 2; mana: 70; range: 875; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 60 / 90 / 120 / 150 (bolt_damage); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 1.5 (int_multiplier); **untested**; AbilityDescription.
- Vision; —/Area; base; —; duration=3.34 [vision_duration]; area=325 [bolt_vision]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; 60 / 90 / 120 / 150 (bolt_damage); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; 1.5 (int_multiplier); **untested**; AbilityDescription.
- PiercesDebuffImmunity; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_skywrath_6'} / 10; —; **untested**; KeyNames.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 / 4 / 3 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L366) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L370) |
| AbilityCastRange | 875 | Talent special_bonus_unique_skywrath_6: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L376) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L362) |
| pierce_spell_immunity | — | Talent special_bonus_unique_skywrath_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L381) |
| bolt_speed | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L385) |
| bolt_vision | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L386) |
| bolt_damage | 60 / 90 / 120 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L387) |
| int_multiplier | 1.5 | Talent special_bonus_unique_skywrath_2: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L388) |
| vision_duration | 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L394) |
| extra_bolt_search_radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L395) |
| secondary_bolt_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L400) |
| total_bolt_count | 1 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L402) |

### Concussive Shot
- ID: `skywrath_mage_concussive_shot` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9646)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 80 / 85 / 90 / 95; range: 1600; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 120 / 180 / 240 / 300 (damage); area=250 [slow_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (movement_speed_pct); duration=4 [slow_duration]; area=250 [slow_radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=3.34 [vision_duration]; area=300 [shot_vision]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 120 / 180 / 240 / 300 (damage); area=250 [slow_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; 40 (movement_speed_pct); duration=4 [slow_duration]; area=250 [slow_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L434) |
| AbilityManaCost | 80 / 85 / 90 / 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L439) |
| AbilityCastRange | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L429) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L428) |
| launch_radius | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L446) |
| launch_global | — | Talent special_bonus_unique_skywrath_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L451) |
| slow_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L455) |
| speed | 800 / 800 / 800 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L460) |
| damage | 120 / 180 / 240 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L461) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L462) |
| movement_speed_pct | 40 % | Talent special_bonus_unique_skywrath_concussive_shot_slow: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L463) |
| shot_vision | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L468) |
| vision_duration | 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L473) |
| scepter_radius | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L474) |

### Ancient Seal
- ID: `skywrath_mage_ancient_seal` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9657)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 14; mana: 80 / 90 / 100 / 110; range: 700 / 750 / 800 / 850; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Silence; Enemy/Single; base; 3 / 4 / 5 / 6 (seal_duration); **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; base; -16 / -20 / -24 / -28 (resist_debuff); duration=3 / 4 / 5 / 6 [seal_duration]; **verified**; AbilityDescription.
- Silence; Enemy/Single; {'kind': 'Scepter'}; 3 / 4 / 5 / 6 (seal_duration); **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; {'kind': 'Scepter'}; -16 / -20 / -24 / -28 (resist_debuff); duration=3 / 4 / 5 / 6 [seal_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | Talent special_bonus_unique_skywrath: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L523) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L505) |
| AbilityCastRange | 700 / 750 / 800 / 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L500) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L501) |
| resist_debuff | -16 / -20 / -24 / -28 % | Talent special_bonus_unique_skywrath_3: Delta -8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L511) |
| seal_duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L517) |
| scepter_radius | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L518) |

### Shield of the Scion
- ID: `skywrath_mage_shield_of_the_scion` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9621)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / Magical; Caster/Single; base; 13.5 (damage_barrier); duration=10 [barrier_duration]; **verified**; AbilityDescription.
- Intelligence; Caster/Single; base; 1 (bonus_intelligence); **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| stack_duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L604) |
| bonus_intelligence | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L605) |
| damage_barrier | 13.5 | HeroLevel : Delta 1.5; Talent special_bonus_unique_skywrath_scion_shield_barrier: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L606) |
| barrier_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L614) |

### Mystic Flare
- ID: `skywrath_mage_mystic_flare` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9663)
- Режим: Point / Aoe; цель: — / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 55 / 35 / 15; mana: 300 / 550 / 800; range: 1200; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 800 / 1125 / 1450 (damage); duration=2 [duration]; area=170 [radius]; **verified**; AbilityDescription.
- InstantKill; Enemy/Area; base; —; area=170 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Scepter'}; 800 / 1125 / 1450 (damage); duration=2 [duration]; area=170 [radius]; **contradicted**; AbilityDescription.
- InstantKill; Enemy/Area; {'kind': 'Scepter'}; —; area=170 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 55 / 35 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L557) |
| AbilityManaCost | 300 / 550 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L561) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L550) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L551) |
| radius | 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L567) |
| duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L572) |
| damage | 800 / 1125 / 1450 | Talent special_bonus_unique_skywrath_5: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L573) |
| damage_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L578) |
| scepter_radius | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skywrath_mage.txt#L579) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
