# Underlord

ID: 108 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=108), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Underlord). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Пространственное удержание, снижение атаки и глобальная транспортная инфраструктура.
- **Свобода применения и контригра:** Выбирать зону боя и соединение маршрутов; не стоять в опасной области.
- **Урок для кастомок:** Двусторонний проход превращает расположение команды в ресурс.

## Исходные параметры (Valve API)
- STR 25 + 3.2; AGI 12 + 1.6; INT 18 + 2.3.
- HP 700; mana 291; атака 62–68; броня 5; MR 25; MS 290; BAT 1.7; range 200. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Durable, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +5% Invading Force Movement Bonus/Barrier — `special_bonus_unique_underlord_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L54)).
- Уровень 10: +15s Atrophy Aura Duration — `special_bonus_unique_underlord_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L55)).
- Уровень 15: Pit of Malice Slows by 20% — `special_bonus_unique_underlord_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L56)).
- Уровень 15: -5s Firestorm Cooldown — `special_bonus_unique_underlord_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L57)).
- Уровень 20: +0.6% Firestorm Burn Damage — `special_bonus_unique_underlord_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L58)).
- Уровень 20: +10% Atrophy Aura Attack Damage Reduction/Gain — `special_bonus_unique_underlord_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L59)).
- Уровень 25: +0.4s Pit of Malice Root — `special_bonus_unique_underlord` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L60)).
- Уровень 25: 160 DPS in 700 Radius Around Fiend's Gate — `special_bonus_unique_underlord_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L61)).

## Способности и дополнительные действия

### Firestorm
- ID: `abyssal_underlord_firestorm` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10107)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 15 / 14 / 13; mana: 110 / 125 / 140 / 155; range: 675; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 30 / 55 / 80 / 105 (wave_damage); area=425 [radius]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 1.5 / 2 / 2.5 / 3 (burn_damage); duration=2 [burn_duration]; area=425 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 15 / 14 / 13 | Talent special_bonus_unique_underlord_5: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L266) |
| AbilityManaCost | 110 / 125 / 140 / 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L260) |
| AbilityCastRange | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L253) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L254) |
| radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L271) |
| wave_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L276) |
| wave_count | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L280) |
| wave_damage | 30 / 55 / 80 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L281) |
| wave_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L286) |
| burn_damage | 1.5 / 2 / 2.5 / 3 % | Talent special_bonus_unique_underlord_4: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L287) |
| burn_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L292) |
| burn_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L293) |
| can_target_units | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L294) |
| shard_wave_count_bonus | — | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L298) |
| shard_wave_interval_reduction | — % | Shard : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L302) |

### Pit of Malice
- ID: `abyssal_underlord_pit_of_malice` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10119)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 25 / 20 / 15; mana: 110 / 120 / 130 / 140; range: 675; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 20 / 30 / 40 / 50 (pit_damage); area=400 [radius]; **verified**; AbilityDescription.
- Root; Enemy/Area; base; 1.5 / 1.6 / 1.7 / 1.8 (ensnare_duration); area=400 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=12 [pit_duration]; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Underlord#Pit_of_Malice).
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_underlord_6'} / 15; 20 (speed_bonus); duration=12 [pit_duration]; area=400 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L329) |
| AbilityManaCost | 110 / 120 / 130 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L333) |
| AbilityCastRange | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L323) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L324) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L339) |
| pit_duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L345) |
| pit_interval | 3.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L346) |
| pit_damage | 20 / 30 / 40 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L347) |
| ensnare_duration | 1.5 / 1.6 / 1.7 / 1.8 | Talent special_bonus_unique_underlord: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L348) |
| speed_bonus | 0 | Talent special_bonus_unique_underlord_6: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L353) |

### Atrophy Aura
- ID: `abyssal_underlord_atrophy_aura` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10127)
- Режим: Passive / Aura; цель: Enemy / —; тип урона: Physical; immunity: AlliesYesEnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Enemy/Area; base; 8 / 16 / 24 / 32 (damage_reduction_pct); area=900 [radius]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 30 / 35 / 40 / 45 (bonus_damage_from_hero); duration=30 / 40 / 50 / 60 [bonus_damage_duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 2 / 4 / 6 / 8 (bonus_damage_from_creep); duration=30 / 40 / 50 / 60 [bonus_damage_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Underlord#Atrophy_Aura).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L380) |
| damage_reduction_pct | 8 / 16 / 24 / 32 % | Talent special_bonus_unique_underlord_3: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L386) |
| bonus_damage_from_creep | 2 / 4 / 6 / 8 | Talent special_bonus_unique_underlord_3: Percent 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L393) |
| bonus_damage_from_hero | 30 / 35 / 40 / 45 | Talent special_bonus_unique_underlord_3: Percent 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L399) |
| bonus_damage_duration | 30 / 40 / 50 / 60 | Talent special_bonus_unique_underlord_8: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L405) |

### Invading Force
- ID: `abyssal_underlord_raid_boss` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10154)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Single; base; 9.5 (bonus_ms); duration=6 [buff_duration]; **contradicted**; AbilityDescription.
- Barrier / Physical; Ally/Single; base; 8.5 (barrier_max_health_pct); duration=6 [buff_duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 9.5 (bonus_ms); duration=6 [buff_duration]; **untested**; AbilityDescription.
- Barrier / Physical; Ally/Single; base; 8.5 (barrier_max_health_pct); duration=6 [buff_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| barrier_max_health_pct | 8.5 % | HeroLevel : Delta 0.25; Talent special_bonus_unique_underlord_7: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L655) |
| bonus_ms | 9.5 % | HeroLevel : Delta 0.5; Talent special_bonus_unique_underlord_7: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L661) |
| dark_portal_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L667) |
| buff_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L668) |

### Fiend's Gate
- ID: `abyssal_underlord_dark_portal` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10143)
- Режим: Point; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 115 / 105 / 95; mana: 175; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Underlord#Fiend's_Gate).
- Teleport; Ally/Single; base; —; duration=3.5 / 3.25 / 3 [warp_channel_duration]; **contradicted**; AbilityDescription.
- Vision; —/—; base; —; duration=20 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Underlord#Fiend's_Gate).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_underlord_9'} / 25; 160 (dps); duration=20 [duration]; area=700 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Underlord#Fiend's_Gate).
- TriggersAbility / abyssal_underlord_pit_of_malice; Enemy/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 115 / 105 / 95 | Scepter : Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L539) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L533) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L525) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L526) |
| duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L544) |
| minimum_distance | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L545) |
| spawn_pit_on_cast | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L546) |
| warp_channel_duration | 3.5 / 3.25 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L550) |
| distance_from_fountain | 1425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L551) |
| dps | 0 | Talent special_bonus_unique_underlord_9: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L552) |
| radius | 0 | Talent special_bonus_unique_underlord_9: Delta 700 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L557) |
| hull_radius | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L570) |
| gold_bounty | 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L571) |
| xp_bounty | 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L572) |
| aura_radius | — | Scepter : Delta 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L573) |
| shot_speed | — | Scepter : Delta 950 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L578) |
| shot_slow_duration | — | Scepter : Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L587) |
| shot_movement_speed_pct | — | Scepter : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L591) |
| shot_cooldown | — | Scepter : Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L596) |
| shot_vision | — | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L600) |
| shot_vision_duration | — | Scepter : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abyssal_underlord.txt#L605) |

## История
Патчи в сравнимом машинном архиве: 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
