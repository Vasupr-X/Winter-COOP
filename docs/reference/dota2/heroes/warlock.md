# Warlock

ID: 37 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=37), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Warlock). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Связывание целей позволяет одной атаке влиять на других; зона и призыв поддерживают командный бой.
- **Свобода применения и контригра:** Выбирать плотность и момент вызова; разрывать связи и двигаться.
- **Урок для кастомок:** Связь между сущностями делает новые источники урона системно значимыми.

## Исходные параметры (Valve API)
- STR 22 + 2.4; AGI 10 + 1; INT 25 + 3.1.
- HP 640; mana 375; атака 52–62; броня 2.6666667; MR 25; MS 300; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Initiator, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +4% Fatal Bonds Damage — `special_bonus_unique_warlock_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L54)).
- Уровень 10: Shadow Word Increases Movespeed by 8% — `special_bonus_unique_warlock_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L55)).
- Уровень 15: +8 Upheaval Attack Speed per second on Allies — `special_bonus_unique_warlock_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L56)).
- Уровень 15: +15 Shadow Word Damage/Heal — `special_bonus_unique_warlock_shadow_word_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L57)).
- Уровень 20: 25% Damage Resistance for Chaotic Offering Golems — `special_bonus_unique_warlock_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L58)).
- Уровень 20: +50 Upheaval Damage — `special_bonus_unique_warlock_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L59)).
- Уровень 25: Summons a Golem on death — `special_bonus_unique_warlock_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L60)).
- Уровень 25: +5 Fatal Bonds Targets — `special_bonus_unique_warlock_fatal_bonds_count` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L61)).

## Способности и дополнительные действия

### Fatal Bonds
- ID: `warlock_fatal_bonds` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3067)
- Режим: UnitTarget / DontProcOtherAbilities; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 42 / 34 / 26 / 18; mana: 120 / 130 / 140 / 150; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReflection; Enemy/Area; base; 15 / 18 / 21 / 24 (damage_share_percentage); duration=18 [duration]; area=700 [search_aoe]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Warlock#Fatal_Bonds).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 42 / 34 / 26 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L367) |
| AbilityManaCost | 120 / 130 / 140 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L375) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L361) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L363) |
| count | 6 | Talent special_bonus_unique_warlock_fatal_bonds_count: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L385) |
| damage_share_percentage | 15 / 18 / 21 / 24 % | Talent special_bonus_unique_warlock_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L391) |
| duration | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L397) |
| search_aoe | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L398) |

### Shadow Word
- ID: `warlock_shadow_word` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3076)
- Режим: UnitTarget; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 110 / 120 / 130 / 140; range: 650 / 700 / 750 / 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 15 / 25 / 35 / 45 (damage); duration=10 [duration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; base; 15 / 25 / 35 / 45 (damage); duration=10 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 15 / 25 / 35 / 45 (damage); duration=10 [duration]; area=250 [spell_aoe]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; base; 15 / 25 / 35 / 45 (damage); duration=10 [duration]; area=250 [spell_aoe]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Warlock#Shadow_Word).
- MoveSpeed; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_7'} / 10; — (shard_movement_speed_pct); duration=10 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_7'} / 10; — (shard_movement_speed_pct); duration=10 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_7'} / 10; — (shard_movement_speed_pct); duration=10 [duration]; area=250 [spell_aoe]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Warlock#Shadow_Word).
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_7'} / 10; — (shard_movement_speed_pct); duration=10 [duration]; area=250 [spell_aoe]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Warlock#Shadow_Word).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L462) |
| AbilityManaCost | 110 / 120 / 130 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L429) |
| AbilityCastRange | 650 / 700 / 750 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L433) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L425) |
| damage | 15 / 25 / 35 / 45 | Talent special_bonus_unique_warlock_shadow_word_damage: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L443) |
| duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L448) |
| tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L452) |
| spell_aoe | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L453) |
| shard_movement_speed_pct | — | Talent special_bonus_unique_warlock_7: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L458) |

### Upheaval
- ID: `warlock_upheaval` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3083)
- Режим: Point / Channelled / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 45 / 40 / 35 / 30; mana: 100; range: 800; cast point: 0.4; channel: 10 / 12 / 14 / 16.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 55 / 70 / 85 / 100 (max_slow); area=575 / 600 / 625 / 650 [aoe]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 35 / 60 / 85 / 110 (max_damage); area=575 / 600 / 625 / 650 [aoe]; **contradicted**; AbilityDescription.
- AttackSpeed; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_10'} / 15; — (aspd_per_second); area=575 / 600 / 625 / 650 [aoe]; **contradicted**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; {'kind': 'Shard'}; —; duration=15 [minor_imp_duration]; **verified**; AbilityDescription.
- TriggersAbility / warlock_eldritch_summoning; Enemy/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 / 40 / 35 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L534) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L495) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L499) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L486) |
| AbilityChannelTime | 10 / 12 / 14 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L487) |
| aoe | 575 / 600 / 625 / 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L505) |
| slow_per_second | 11 / 14 / 17 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L511) |
| duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L512) |
| max_slow | 55 / 70 / 85 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L513) |
| aspd_per_second | — | Talent special_bonus_unique_warlock_10: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L514) |
| base_damage | — | Talent special_bonus_unique_warlock_3: Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L518) |
| damage_per_second | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L522) |
| max_damage | 35 / 60 / 85 / 110 | Talent special_bonus_unique_warlock_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L523) |
| damage_tick_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L528) |
| imps_interval | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L535) |
| minor_imp_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L536) |

### Eldritch Summoning
- ID: `warlock_eldritch_summoning` | слот 4 | innate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3118)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; —; duration=15 [minor_imp_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 20 (imp_explode); area=400 [tooltip_imp_explode_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| minor_imp_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L788) |
| imp_health | 5 | HeroLevel : Delta 15; Shard : Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L790) |
| imp_explode | 20 | HeroLevel : Delta 20; Shard : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L797) |
| imp_speed | 297 | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L805) |
| tooltip_imp_explode_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L812) |

### Chaotic Offering
- ID: `warlock_rain_of_chaos` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3094)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 165; mana: 200 / 400 / 600; range: 900; cast point: 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=60 [golem_duration]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 (stun_duration); area=600 [aoe]; **verified**; AbilityDescription.
- Summon / Controllable; Caster/Single; {'kind': 'Scepter'}; — (number_of_golems_scepter); duration=60 [golem_duration]; **verified**; AbilityDescription.
- Summon / Controllable; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_warlock_4'} / 25; —; duration=60 [golem_duration]; **verified**; AbilityDescription.
- Bounty; Enemy/Single; base; 100 / 150 / 200 (golem_gold_bounty); **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=600 [aoe]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Nuke / Pure; Enemy/—; base; —; **verified**; External.
- DamageOverTime / Magical; Enemy/—; base; —; **untested**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 165 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L563) |
| AbilityManaCost | 200 / 400 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L567) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L571) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L558) |
| golem_duration | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L581) |
| stun_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L582) |
| aoe | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L583) |
| golem_hp | 1500 / 2250 / 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L588) |
| golem_dmg | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L593) |
| golem_armor | 8 / 12 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L594) |
| golem_movement_speed | 320 / 340 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L595) |
| golem_health_regen | 25 / 50 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L596) |
| golem_gold_bounty | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L597) |
| stun_delay | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L598) |
| number_of_golems_scepter | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L599) |
| golem_hp_scepter | — | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L603) |
| golem_dmg_scepter | — | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L607) |
| golem_gold_bounty_scepter | — | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L611) |
| bonus_damage_resist | — | Talent special_bonus_unique_warlock_1: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L623) |
| tooltip_golem_armor | 8 / 12 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L627) |
| bonus_slow_resistance | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L632) |
| golem_on_death | — | Talent special_bonus_unique_warlock_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_warlock.txt#L639) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
