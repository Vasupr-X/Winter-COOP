# Storm Spirit

ID: 17 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=17), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мана определяет дальность и длительность мобильности, атака чередуется с заклинаниями.
- **Свобода применения и контригра:** Оценивать стоимость входа и запас выхода; давление на ресурс и контроль.
- **Урок для кастомок:** Мобильность с непрерывной ценой создаёт решения в каждом бою.

## Исходные параметры (Valve API)
- STR 21 + 2; AGI 22 + 2.6; INT 24 + 3.7.
- HP 620; mana 363; атака 47–60; броня 4.666667; MR 25; MS 285; BAT 1.6; range 480. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker, Initiator, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +175 Health — `special_bonus_hp_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L50)).
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L51)).
- Уровень 15: +60/25% Overload Attack/Movement Speed Slow — `special_bonus_unique_storm_spirit_overload_aspd` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L52)).
- Уровень 15: +60 Static Remnant Damage — `special_bonus_unique_storm_spirit_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L53)).
- Уровень 20: +0.2s Electric Vortex Duration — `special_bonus_unique_storm_spirit` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L54)).
- Уровень 20: -1.25s Static Remnant Cooldown — `special_bonus_unique_storm_spirit_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L55)).
- Уровень 25: 2x Overload Attack Bounce — `special_bonus_unique_storm_spirit_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L56)).
- Уровень 25: 450 Distance Auto Remnant in Ball Lightning — `special_bonus_unique_storm_spirit_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L57)).

## Способности и дополнительные действия

### Static Remnant
- ID: `storm_spirit_static_remnant` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2827)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 3.5; mana: 70 / 80 / 90 / 100; range: 800; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (static_remnant_damage); area=300 [static_remnant_damage_radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=12 [AbilityDuration]; area=100 [static_remnant_vision_radius_day]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3.5 | Talent special_bonus_unique_storm_spirit_8: Delta -1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L303) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L285) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L318) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L277) |
| AbilityDuration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L281) |
| static_remnant_radius | 235 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L291) |
| static_remnant_damage_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L296) |
| static_remnant_delay | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L302) |
| static_remnant_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_storm_spirit_5: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L309) |
| is_point_targeted | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L314) |
| static_remnant_travel_speed | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L322) |
| static_remnant_vision_radius_day | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L326) |
| static_remnant_vision_radius_night | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L331) |

### Electric Vortex
- ID: `storm_spirit_electric_vortex` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2838)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 60 / 70 / 80 / 90; range: 300; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Pull; Enemy/Single; base; 180 / 220 / 260 / 300 (electric_vortex_pull_distance); duration=1.1 / 1.4 / 1.7 / 2 [AbilityDuration]; **contradicted**; AbilityDescription.
- Stun; Enemy/Single; base; 1.1 / 1.4 / 1.7 / 2 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Electric_Vortex).
- MoveSpeed; Caster/Single; base; -50 (electric_vortex_self_slow); duration=3 [electric_vortex_self_slow_duration]; **contradicted**; KeyNames.
- Pull; Enemy/Area; {'kind': 'Scepter'}; 180 / 220 / 260 / 300 (electric_vortex_pull_distance); duration=1.1 / 1.4 / 1.7 / 2 [AbilityDuration]; area=— [radius_scepter]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Scepter'}; 1.1 / 1.4 / 1.7 / 2 (AbilityDuration); area=— [radius_scepter]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Electric_Vortex).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=— [radius_scepter]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L363) |
| AbilityManaCost | 60 / 70 / 80 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L367) |
| AbilityCastRange | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L359) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L358) |
| electric_vortex_pull_distance | 180 / 220 / 260 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L373) |
| electric_vortex_pull_tether_range | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L374) |
| electric_vortex_self_slow | -50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L375) |
| electric_vortex_self_slow_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L376) |
| AbilityDuration | 1.1 / 1.4 / 1.7 / 2 | Talent special_bonus_unique_storm_spirit: Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L377) |
| radius_scepter | — | Scepter : Delta 475 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L382) |

### Overload
- ID: `storm_spirit_overload` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2847)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 25 / 50 / 75 / 100 (overload_damage); area=300 [overload_aoe]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -90 (overload_attack_slow); duration=0.8 [AbilityDuration]; area=300 [overload_aoe]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -80 (overload_move_slow); duration=0.8 [AbilityDuration]; area=300 [overload_aoe]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.
- AttackSpeed; Ally/Area; {'kind': 'Shard'}; — (shard_attack_speed_bonus); duration=— [shard_activation_duration]; area=— [shard_activation_radius]; **contradicted**; AbilityDescription.
- TriggersAbility / storm_spirit_overload; Ally/Area; {'kind': 'Shard'}; — (shard_activation_charges); area=— [shard_activation_radius]; **untested**; AbilityDescription.
- Nuke / Physical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_storm_spirit_7'} / 25; 50 (overload_damage_pct); **untested**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Overload).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityDuration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L409) |
| overload_aoe | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L421) |
| overload_move_slow | -80 % | Talent special_bonus_unique_storm_spirit_overload_aspd: Delta -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L426) |
| overload_attack_slow | -90 | Talent special_bonus_unique_storm_spirit_overload_aspd: Delta -60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L431) |
| overload_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L436) |
| shard_activation_radius | — | Shard : Delta 750 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L441) |
| shard_activation_charges | — | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L446) |
| shard_activation_duration | — | Shard : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L450) |
| shard_manacost | — | Shard : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L454) |
| shard_cooldown | — | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L458) |
| shard_attack_speed_bonus | — | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L462) |
| overload_bounces | — | Talent special_bonus_unique_storm_spirit_7: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L470) |
| overload_damage_pct | — | Talent special_bonus_unique_storm_spirit_7: Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L474) |

### Ball Lightning
- ID: `storm_spirit_ball_lightning` | слот 4 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2863)
- Режим: Point / RootDisables / CanSelfCast / OptionalUnitTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 30; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 6 / 10 / 14 (AbilityDamage); area=200 [ball_lightning_aoe]; **untested**; AbilityDescription.
- Dash; Caster/Single; base; 1400 / 1850 / 2300 (ball_lightning_move_speed); **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=400 [ball_lightning_vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Ball_Lightning).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Ball_Lightning).
- AttackWhileMoving; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Storm_Spirit#Ball_Lightning).
- TriggersAbility / storm_spirit_static_remnant; Enemy/—; {'kind': 'Talent', 'name': 'special_bonus_unique_storm_spirit_4'} / 25; — (auto_remnant_interval); **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityManaCost | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L501) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L496) |
| AbilityDamage | 6 / 10 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L505) |
| ball_lightning_initial_mana_percentage | 7.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L511) |
| ball_lightning_initial_mana_base | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L512) |
| ball_lightning_move_speed | 1400 / 1850 / 2300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L513) |
| ball_lightning_aoe | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L514) |
| ball_lightning_travel_cost_base | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L519) |
| ball_lightning_travel_cost_percent | 0.65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L520) |
| ball_lightning_vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L521) |
| blocker_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L526) |
| scepter_remnant_interval | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L527) |
| auto_remnant_interval | — | Talent special_bonus_unique_storm_spirit_4: Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L528) |

### Galvanized
- ID: `storm_spirit_galvanized` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2821)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRegen; Caster/Single; base; 0.25 (mp_per_kill); **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 0.1 (perma_mp_per_kill); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| perma_mp_per_kill | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L550) |
| mp_per_kill | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L551) |
| aoe | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L552) |
| charges_per_death | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L557) |
| level_divisor | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_storm_spirit.txt#L558) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
