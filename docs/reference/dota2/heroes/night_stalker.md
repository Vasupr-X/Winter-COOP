# Night Stalker

ID: 60 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=60), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Night_Stalker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Смена дня и ночи меняет доступность и силу охоты.
- **Свобода применения и контригра:** Планировать темп вокруг времени и тьмы; избегать невыгодных окон.
- **Урок для кастомок:** Глобальный циклический параметр изменяет значение героя.

## Исходные параметры (Valve API)
- STR 23 + 3; AGI 18 + 2.2; INT 15 + 1.6.
- HP 660; mana 255; атака 63–67; броня 5; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Initiator, Durable, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: -1s Void Cooldown — `special_bonus_unique_night_stalker_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L55)).
- Уровень 10: +15 Crippling Fear DPS — `special_bonus_unique_night_stalker_crippling_fear_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L56)).
- Уровень 15: +25 Dark Ascension Damage — `special_bonus_unique_night_stalker_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L57)).
- Уровень 15: 20% Hunter in the Night Status Resistance — `special_bonus_unique_night_stalker_hunter_status_resist` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L58)).
- Уровень 20: +75 Crippling Fear Radius — `special_bonus_unique_night_stalker_crippling_fear_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L59)).
- Уровень 20: +15 Strength — `special_bonus_strength_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L60)).
- Уровень 25: +100 Midnight Feast Lifesteal — `special_bonus_unique_night_stalker_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L61)).
- Уровень 25: -35s Dark Ascension Cooldown — `special_bonus_unique_night_stalker` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L62)).

## Способности и дополнительные действия

### Void
- ID: `night_stalker_void` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5517)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 11 / 10 / 9 / 8; mana: 90 / 95 / 100 / 105; range: 525; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 80 / 160 / 240 / 320 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 50 (movespeed_slow); duration=1.6 / 2.2 / 2.8 / 3.4 [duration_night]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 50 (attackspeed_slow); duration=1.6 / 2.2 / 2.8 / 3.4 [duration_night]; **verified**; AbilityDescription.
- Stun / Mini; Enemy/Single; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 80 / 160 / 240 / 320 (damage); area=400 [cast_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; 50 (movespeed_slow); duration=1.6 / 2.2 / 2.8 / 3.4 [duration_night]; area=400 [cast_radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; {'kind': 'Shard'}; 50 (attackspeed_slow); duration=1.6 / 2.2 / 2.8 / 3.4 [duration_night]; area=400 [cast_radius]; **verified**; AbilityDescription.
- Stun / Mini; Enemy/Area; {'kind': 'Shard'}; —; area=400 [cast_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Shard'}; —; area=400 [cast_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 10 / 9 / 8 | Talent special_bonus_unique_night_stalker_4: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L288) |
| AbilityManaCost | 90 / 95 / 100 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L278) |
| AbilityCastRange | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L276) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L277) |
| damage | 80 / 160 / 240 / 320 | Facet special_bonus_facet_night_stalker_voidbringer: Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L293) |
| duration_day | 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L298) |
| duration_night | 1.6 / 2.2 / 2.8 / 3.4 | Facet special_bonus_facet_night_stalker_voidbringer: Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L299) |
| movespeed_slow | 50 % | Facet special_bonus_facet_night_stalker_voidbringer: PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L304) |
| attackspeed_slow | 50 | Facet special_bonus_facet_night_stalker_voidbringer: PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L310) |
| invisible_damage_tickrate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L322) |
| max_level | 4 | Facet special_bonus_facet_night_stalker_voidbringer: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L323) |
| cast_radius | 0 | Shard : Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L332) |

### Crippling Fear
- ID: `night_stalker_crippling_fear` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5534)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 25 / 20 / 15; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Silence; Enemy/Area; base; 4.5 / 5 / 5.5 / 6 (duration_night); area=350 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 25 / 30 / 35 / 40 (dps); duration=4.5 / 5 / 5.5 / 6 [duration_night]; area=350 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L376) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L368) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L367) |
| duration_day | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L381) |
| duration_night | 4.5 / 5 / 5.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L387) |
| mana_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L399) |
| radius | 350 | Talent special_bonus_unique_night_stalker_crippling_fear_radius: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L407) |
| dps | 25 / 30 / 35 / 40 | Talent special_bonus_unique_night_stalker_crippling_fear_damage: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L414) |
| tick_rate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L419) |

### Midnight Feast
- ID: `night_stalker_midnight_feast` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5589)
- Режим: Passive; цель: — / Basic; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 39 / 36 / 33 / 30; mana: 0; range: 125; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Caster/Single; base; 12 / 16 / 20 / 24 (attack_heal); **untested**; ClientTest.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.
- Heal; Caster/Single; base; 12 / 16 / 20 / 24 (hp_restore); **untested**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **verified**; AbilityDescription.
- ManaRestore; Caster/Single; base; 10 / 12 / 14 / 16 (mp_restore); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 39 / 36 / 33 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L598) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L596) |
| AbilityCastRange | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L600) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L595) |
| attack_heal | 12 / 16 / 20 / 24 | Talent special_bonus_unique_night_stalker_2: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L606) |
| hp_restore | 12 / 16 / 20 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L612) |
| mp_restore | 10 / 12 / 14 / 16 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L613) |

### Hunter in the Night
- ID: `night_stalker_hunter_in_the_night` | слот 4 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5542)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 24 (bonus_movement_speed_pct_night); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 38 (bonus_attack_speed_night); **verified**; AbilityDescription.
- StatusResistance; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_night_stalker_hunter_status_resist'} / 15; — (bonus_status_resist_night); **verified**; AbilityDescription.
- CooldownReset; Caster/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_movement_speed_pct_night | 24 % | Scepter : Delta 15; HeroLevel : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L446) |
| bonus_attack_speed_night | 38 | Scepter : Delta 70; HeroLevel : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L455) |
| reset_cooldowns | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L463) |
| bonus_status_resist_night | — | Talent special_bonus_unique_night_stalker_hunter_status_resist: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L468) |

### Dark Ascension
- ID: `night_stalker_darkness` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5554)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 140 / 135 / 130; mana: 125 / 175 / 225; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 50 / 100 / 150 (bonus_damage); duration=30 [duration]; **verified**; AbilityDescription.
- Flying; Caster/Single; base; —; duration=30 [duration]; **verified**; AbilityDescription.
- TimeOfDay; —/—; base; —; duration=30 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=30 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Night_Stalker#Dark_Ascension).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Night_Stalker#Dark_Ascension).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 140 / 135 / 130 | Talent special_bonus_unique_night_stalker: Delta -35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L511) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L494) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L491) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L500) |
| bonus_damage | 50 / 100 / 150 | Talent special_bonus_unique_night_stalker_3: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_night_stalker.txt#L505) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
