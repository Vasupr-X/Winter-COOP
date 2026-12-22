# Luna

ID: 48 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=48), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Luna). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Отскоки атак и распределение лучей меняются с плотностью целей.
- **Свобода применения и контригра:** Выбор изоляции для Eclipse или плотности для Glaives; разбивать условия.
- **Урок для кастомок:** Один параметр среды может давать противоположные преимущества.

## Исходные параметры (Valve API)
- STR 21 + 2.2; AGI 24 + 3.2; INT 23 + 1.9.
- HP 620; mana 351; атака 50–56; броня 6; MR 25; MS 325; BAT 1.7; range 330. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: -5% Moon Glaives Damage Reduction — `special_bonus_unique_luna_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L44)).
- Уровень 10: +0.5s Lucent Beam Ministun — `special_bonus_unique_luna_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L45)).
- Уровень 15: +1 Lunar Orbit Glaive — `special_bonus_unique_luna_lunar_orbit_glaive_count` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L46)).
- Уровень 15: +80 Lucent Beam Damage — `special_bonus_unique_luna_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L47)).
- Уровень 20: -40s Eclipse Cooldown — `special_bonus_unique_luna_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L48)).
- Уровень 20: 1.5x Lunar Orbit Damage / Speed — `special_bonus_unique_luna_lunar_orbit_speed_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L49)).
- Уровень 25: +25/50 Lunar Blessing Allied/Self Damage — `special_bonus_unique_luna_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L50)).
- Уровень 25: Lucent Beam Hits 2 Additional Targets — `special_bonus_unique_luna_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L51)).

## Способности и дополнительные действия

### Lucent Beam
- ID: `luna_lucent_beam` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4936)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 9 / 8 / 7 / 6; mana: 90 / 100 / 110 / 120; range: 800; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 75 / 150 / 225 / 300 (beam_damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.6 (stun_duration); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_luna_5'} / 25; 75 / 150 / 225 / 300 (beam_damage); **contradicted**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_luna_5'} / 25; 0.6 (stun_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Luna#Lucent_Beam).
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Luna#Lucent_Beam).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 8 / 7 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L336) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L341) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L327) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L328) |
| beam_damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_luna_1: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L346) |
| stun_duration | 0.6 | Talent special_bonus_unique_luna_4: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L362) |
| lucent_beam_bounce_range | — | Talent special_bonus_unique_luna_5: Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L381) |
| lucent_beam_additional_targets | — | Talent special_bonus_unique_luna_5: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L386) |

### Lunar Orbit
- ID: `luna_lunar_orbit` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4965)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 40 / 35 / 30 / 25; mana: 65 / 70 / 75 / 80; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 28 / 32 / 36 / 40 (rotating_glaives_collision_damage); duration=5 / 6 / 7 / 8 [rotating_glaives_duration]; area=225 [rotating_glaives_movement_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Luna#Lunar_Orbit).
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Luna#Lunar_Orbit).
- DamageReduction; Caster/Single; base; 8 / 12 / 16 / 20 (rotating_glaives_damage_reduction); duration=5 / 6 / 7 / 8 [rotating_glaives_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 20 (bonus_movement_speed); duration=5 / 6 / 7 / 8 [rotating_glaives_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L458) |
| AbilityManaCost | 65 / 70 / 75 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L463) |
| rotating_glaives_duration | 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L416) |
| rotating_glaives | 4 | Talent special_bonus_unique_luna_lunar_orbit_glaive_count: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L421) |
| rotating_glaives_movement_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L427) |
| rotating_glaives_movement_radius_expand_speed_scale | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L432) |
| rotating_glaives_hit_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L437) |
| rotating_glaives_collision_damage | 28 / 32 / 36 / 40 % | Talent special_bonus_unique_luna_lunar_orbit_speed_damage: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L442) |
| rotating_glaives_speed | 160 | Talent special_bonus_unique_luna_lunar_orbit_speed_damage: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L448) |
| rotating_glaive_collision_speed_damage_tooltip | 0 | Talent special_bonus_unique_luna_lunar_orbit_speed_damage: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L453) |
| rotating_glaives_damage_reduction | 8 / 12 / 16 / 20 % | Shard : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L468) |
| bonus_movement_speed | 0 % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L474) |

### Moon Glaives
- ID: `luna_moon_glaive` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4944)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 3 / 4 / 5 / 6 (bounces); area=500 [range]; **untested**; External.
- AttackDamage; Caster/Single; base; 50 / 45 / 40 / 35 (damage_reduction_percent); **untested**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Luna#Moon_Glaives).
- ItemPotency; Caster/Single; base; 40 (effectiveness_reduction_percent); **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Luna#Moon_Glaives).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| range | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L500) |
| bounces | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L505) |
| damage_reduction_percent | 50 / 45 / 40 / 35 % | Talent special_bonus_unique_luna_7: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L506) |
| effectiveness_reduction_percent | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L512) |

### Lunar Blessing
- ID: `luna_lunar_blessing` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4959)
- Режим: Passive / Aura; цель: Friendly / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Ally/Area; base; — (bonus_damage); area=1200 [radius]; **contradicted**; AbilityDescription.
- AttackDamage; Ally/Global; base; — (bonus_damage); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; — (self_bonus_damage); **contradicted**; AbilityDescription.
- VisionRange; Caster/Single; base; 225 (bonus_night_vision); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L535) |
| bonus_damage | — | HeroLevel : Delta 1; Talent special_bonus_unique_luna_3: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L541) |
| self_bonus_damage | — | HeroLevel : Delta 2; Talent special_bonus_unique_luna_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L547) |
| bonus_night_vision | 225 | HeroLevel : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L553) |

### Eclipse
- ID: `luna_eclipse` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4975)
- Режим: NoTarget; цель: Friendly / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 105; mana: 150 / 200 / 250; range: 0; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / luna_lucent_beam; Enemy/Area; base; 6 / 9 / 12 (beams); area=675 [radius]; **verified**; AbilityDescription.
- TimeOfDay; —/—; base; —; duration=10 [night_duration]; **verified**; AbilityDescription.
- Vision; —/Area; {'kind': 'Scepter'}; —; duration=1.7999999999999998 / 3.6 / 5.4 [AbilityDuration]; area=675 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Luna#Eclipse).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 105 | Talent special_bonus_unique_luna_6: Delta -40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L659) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L616) |
| AbilityCastRange | 0 | Scepter : Delta 2500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L644) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L611) |
| beams | 6 / 9 / 12 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L623) |
| beam_interval | 0.6 / 0.6 / 0.6 | Scepter : Delta -0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L628) |
| beam_interval_scepter | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L633) |
| radius | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L634) |
| hit_count | 5 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L639) |
| AbilityDuration | 2.4 / 4.2 / 6 | Scepter : Delta -0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L649) |
| night_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_luna.txt#L654) |

## История
Патчи в сравнимом машинном архиве: 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
