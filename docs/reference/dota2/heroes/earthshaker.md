# Earthshaker

ID: 7 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=7), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Earthshaker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Геометрия Fissure и плотность сущностей определяют ценность контроля и Echo Slam.
- **Свобода применения и контригра:** Не тратить разлом только как урон, выбирать плотную цель; разойтись, не давать удобный угол.
- **Урок для кастомок:** Число противников может становиться ресурсом опасности для них самих.

## Исходные параметры (Valve API)
- STR 22 + 3.7; AGI 12 + 1.4; INT 18 + 2.1.
- HP 640; mana 291; атака 51–61; броня 4; MR 25; MS 315; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Initiator, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +25 Base Damage — `special_bonus_attack_base_damage_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L52)).
- Уровень 10: +75 Fissure Damage — `special_bonus_unique_earthshaker_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L53)).
- Уровень 15: +200 Fissure Range — `special_bonus_unique_earthshaker_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L54)).
- Уровень 15: +50 Aftershock Damage — `special_bonus_unique_earthshaker_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L55)).
- Уровень 20: +45 Echo Damage — `special_bonus_unique_earthshaker_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L56)).
- Уровень 20: +65% Enchant Totem Damage — `special_bonus_unique_earthshaker_totem_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L57)).
- Уровень 25: -50% Echo Slam Cooldown — `special_bonus_unique_earthshaker_echo_cd` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L58)).
- Уровень 25: -1.5s Enchant Totem Cooldown — `special_bonus_unique_earthshaker` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L59)).

## Способности и дополнительные действия

### Fissure
- ID: `earthshaker_fissure` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1839)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 18 / 17 / 16 / 15; mana: 115 / 120 / 125 / 130; range: 1600; cast point: 0.69 / 0.69 / 0.69 / 0.69; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (fissure_damage); area=225 [fissure_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1 / 1.2 / 1.4 / 1.6 (stun_duration); area=225 [fissure_radius]; **verified**; AbilityDescription.
- Wall; —/—; base; —; duration=6.5 / 7 / 7.5 / 8 [fissure_duration]; **untested**; AbilityDescription.
- TriggersAbility / earthshaker_aftershock; Enemy/—; {'kind': 'Shard'}; 50 (shard_aftershock_stun_duration_pct); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=225 [fissure_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 17 / 16 / 15 | Shard : Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L377) |
| AbilityManaCost | 115 / 120 / 125 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L358) |
| AbilityCastRange | 1600 | Talent special_bonus_unique_earthshaker_3: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L364) |
| AbilityCastPoint | 0.69 / 0.69 / 0.69 / 0.69 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L348) |
| fissure_duration | 6.5 / 7 / 7.5 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L369) |
| fissure_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L370) |
| stun_duration | 1 / 1.2 / 1.4 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L371) |
| fissure_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_earthshaker_4: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L372) |
| shard_aftershock_stun_duration_pct | — % | Shard : Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L382) |
| free_pathing_linger_duration | — | Shard : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L386) |
| fissure_max_distance_moved | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L391) |

### Enchant Totem
- ID: `earthshaker_enchant_totem` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1856)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 5; mana: 45 / 55 / 65 / 75; range: 0; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 100 / 200 / 300 / 400 (totem_damage_percentage); duration=14 [AbilityDuration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 100 (bonus_attack_range); duration=14 [AbilityDuration]; **verified**; AbilityDescription.
- Dash; Caster/Single; {'kind': 'Scepter'}; — (distance_scepter); duration=0.8 [scepter_leap_duration]; **contradicted**; AbilityDescription.
- TriggersAbility / earthshaker_aftershock; Enemy/—; {'kind': 'Scepter'}; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Earthshaker#Enchant_Totem).
- Cleave; Enemy/Area; {'kind': 'Scepter'}; — (scepter_cleave_pct); duration=14 [AbilityDuration]; area=— [scepter_cleave_distance]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | Talent special_bonus_unique_earthshaker: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L459) |
| AbilityManaCost | 45 / 55 / 65 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L443) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L429) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L430) |
| AbilityDuration | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L435) |
| totem_damage_percentage | 100 / 200 / 300 / 400 % | Talent special_bonus_unique_earthshaker_totem_damage: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L449) |
| distance_scepter | — | Scepter : Delta 950 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L455) |
| scepter_height | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L465) |
| scepter_height_arcbuffer | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L466) |
| scepter_acceleration_z | 4000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L467) |
| scepter_acceleration_horizontal | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L468) |
| scepter_leap_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L469) |
| scepter_cleave_pct | — % | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L470) |
| scepter_cleave_starting_width | — | Scepter : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L474) |
| scepter_cleave_ending_width | — | Scepter : Delta 360 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L479) |
| scepter_cleave_distance | — | Scepter : Delta 650 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L484) |
| bonus_attack_range | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L489) |

### Aftershock
- ID: `earthshaker_aftershock` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1863)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 65 / 90 / 115 / 140 (aftershock_damage); area=350 [aftershock_range]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1 / 1.1 / 1.2 / 1.3 (AbilityDuration); area=350 [aftershock_range]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=350 [aftershock_range]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityDuration | 1 / 1.1 / 1.2 / 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L509) |
| aftershock_range | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L522) |
| aftershock_damage | 65 / 90 / 115 / 140 | Talent special_bonus_unique_earthshaker_6: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L527) |

### Echo Slam
- ID: `earthshaker_echo_slam` | слот 4 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1887)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 125 / 115 / 105; mana: 150 / 200 / 250; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 140 / 180 (echo_slam_initial_damage); area=700 [echo_slam_damage_range]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 80 / 100 (echo_slam_echo_damage); area=700 [echo_slam_echo_range]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 125 / 115 / 105 | Talent special_bonus_unique_earthshaker_echo_cd: Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L590) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L561) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L553) |
| echo_slam_damage_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L567) |
| echo_slam_echo_search_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L574) |
| echo_slam_echo_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L579) |
| echo_slam_echo_damage | 60 / 80 / 100 | Talent special_bonus_unique_earthshaker_2: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L584) |
| echo_slam_initial_damage | 100 / 140 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L589) |

### Slugger
- ID: `earthshaker_slugger` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1879)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 135 (projectile_body_damage_hero); area=175 [projectile_body_width_hero]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Earthshaker#Slugger).
- Nuke / Magical; Enemy/Area; base; 27 (projectile_body_damage_creep); area=175 [projectile_body_width_creep]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Earthshaker#Slugger).
- Vision; —/Area; base; —; area=175 [projectile_body_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earthshaker#Slugger).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| projectile_body_on_kill | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L635) |
| projectile_body_initial_impact_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L639) |
| projectile_body_speed | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L643) |
| projectile_body_distance | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L647) |
| projectile_body_width_creep | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L651) |
| projectile_body_width_hero | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L656) |
| projectile_body_vision | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L661) |
| projectile_body_damage_creep | 27 | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L666) |
| projectile_body_damage_hero | 135 | HeroLevel : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L671) |
| projectile_body_damage_additional_percent_health | 7 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earthshaker.txt#L676) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
