# Leshrac

ID: 52 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=52), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Leshrac). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Непрерывное присутствие и расход маны создают область угрозы вокруг героя.
- **Свобода применения и контригра:** Управлять ресурсом и близостью; вытеснять из боя, ограничивать восстановление.
- **Урок для кастомок:** Поддерживаемая зона требует понятной цены и возможности уйти.

## Исходные параметры (Valve API)
- STR 20 + 2.5; AGI 17 + 2.5; INT 22 + 3.5.
- HP 600; mana 339; атака 49–55; броня 3.8333335; MR 25; MS 325; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Nuker, Pusher, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L51)).
- Уровень 10: +4 Armor — `special_bonus_armor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L52)).
- Уровень 15: +80 Lightning Storm Damage — `special_bonus_unique_leshrac_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L53)).
- Уровень 15: +10% Damage Reduction during Pulse Nova — `special_bonus_unique_leshrac_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L54)).
- Уровень 20: +10 Diabolic Edict Explosions — `special_bonus_unique_leshrac_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L55)).
- Уровень 20: +30 Pulse Nova Damage — `special_bonus_unique_leshrac_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L56)).
- Уровень 25: Diabolic Edict Hits An Additional Target — `special_bonus_unique_leshrac_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L57)).
- Уровень 25: Pulse Nova triggers Lightning Storm — `special_bonus_unique_leshrac_pulse_nova_lightning` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L58)).

## Способности и дополнительные действия

### Split Earth
- ID: `leshrac_split_earth` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1558)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 11; mana: 80 / 100 / 120 / 140; range: 650; cast point: 0.7 / 0.7 / 0.7 / 0.7; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 115 / 170 / 225 / 280 (AbilityDamage); area=150 / 170 / 190 / 210 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.7 (duration); area=150 / 170 / 190 / 210 [radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 115 / 170 / 225 / 280 (AbilityDamage); area=150 / 170 / 190 / 210 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Shard'}; 1.7 (duration); area=150 / 170 / 190 / 210 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=150 / 170 / 190 / 210 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L258) |
| AbilityManaCost | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L262) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L253) |
| AbilityCastPoint | 0.7 / 0.7 / 0.7 / 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L254) |
| AbilityDamage | 115 / 170 / 225 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L266) |
| AbilityDuration | 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L267) |
| delay | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L273) |
| radius | 150 / 170 / 190 / 210 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L274) |
| duration | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L279) |
| shard_radius_increase | — | Shard : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L280) |
| shard_max_count | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L284) |
| shard_secondary_delay | — | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L288) |

### Diabolic Edict
- ID: `leshrac_diabolic_edict` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1567)
- Режим: NoTarget; цель: Enemy / Hero / Basic / Building; тип урона: Pure; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 22 / 21 / 20 / 19; mana: 90 / 120 / 150 / 180; range: 0; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 9 / 16 / 23 / 30 (damage); duration=8 [AbilityDuration]; area=450 [radius]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 21 / 20 / 19 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L319) |
| AbilityManaCost | 90 / 120 / 150 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L323) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L315) |
| num_explosions | 40 | Talent special_bonus_unique_leshrac_1: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L332) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L338) |
| affects_buildings | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L344) |
| damage | 9 / 16 / 23 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L348) |
| targets | 1 | Talent special_bonus_unique_leshrac_7: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L352) |
| AbilityDuration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L357) |

### Lightning Storm
- ID: `leshrac_lightning_storm` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1577)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 4; mana: 80 / 100 / 120 / 140; range: 600; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 90 / 140 / 190 / 240 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 75 (movespeed_slow); duration=0.45 / 0.7 / 0.95 / 1.2 [slow_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L388) |
| AbilityManaCost | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L392) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L383) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L384) |
| damage | 90 / 140 / 190 / 240 | Talent special_bonus_unique_leshrac_6: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L399) |
| jump_count | 5 / 7 / 9 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L404) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L405) |
| jump_delay | 0.25 / 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L410) |
| movespeed_slow | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L411) |
| slow_duration | 0.45 / 0.7 / 0.95 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L412) |
| pulse_nova_lightning_interval | 0 | Talent special_bonus_unique_leshrac_pulse_nova_lightning: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L417) |

### Nihilism
- ID: `leshrac_greater_lightning_storm` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1585)
- Режим: NoTarget / Immediate; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 25; mana: 125; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Disarm; Enemy/Area; base; 4 (duration); area=550 [radius]; **untested**; AbilityDescription.
- Dispel / Basic; Enemy/Area; base; —; duration=4 [duration]; area=550 [radius]; **untested**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; duration=4 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L450) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L454) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L460) |
| radius | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L461) |

### Defilement
- ID: `leshrac_defilement` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1597)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AreaOfEffect; Caster/Single; base; 0.6 (aoe_per_int); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| aoe_per_int | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L561) |

### Pulse Nova
- ID: `leshrac_pulse_nova` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1590)
- Режим: NoTarget / Toggle / IgnoreChannel; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 1 / 1 / 1 / 1; mana: 50 / 60 / 70; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 130 / 180 (damage); area=500 [radius]; **verified**; AbilityDescription.
- DamageReduction; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_leshrac_4'} / 15; 10 (damage_resistance); **verified**; AbilityDescription.
- TriggersAbility / leshrac_lightning_storm; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_leshrac_pulse_nova_lightning'} / 25; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L494) |
| AbilityManaCost | 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L499) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L493) |
| mana_cost_per_second | 20 / 40 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L505) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L506) |
| damage | 80 / 130 / 180 | Talent special_bonus_unique_leshrac_3: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L511) |
| damage_resistance | 0 | Talent special_bonus_unique_leshrac_4: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_leshrac.txt#L516) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
