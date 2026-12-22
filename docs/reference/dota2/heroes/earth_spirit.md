# Earth Spirit

ID: 107 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=107), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Одна система камней служит движению, контролю и взаимодействию нескольких способностей.
- **Свобода применения и контригра:** Распределять ограниченные инструменты и строить траектории; мешать подготовке комбинаций.
- **Урок для кастомок:** Общий физический объект как язык набора способностей.

## Исходные параметры (Valve API)
- STR 23 + 3.8; AGI 17 + 2.4; INT 17 + 2.1.
- HP 660; mana 279; атака 48–52; броня 2.8333335; MR 25; MS 290; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Nuker, Escape, Disabler, Initiator, Durable. Facets в API: 0.

## Таланты
- Уровень 10: -2s Boulder Smash Cooldown — `special_bonus_unique_earth_spirit_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L49)).
- Уровень 10: +150 Rolling Boulder Distance — `special_bonus_unique_earth_spirit_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L50)).
- Уровень 15: +0.4s Rolling Boulder Stun Duration — `special_bonus_unique_earth_spirit_rolling_boulder_stun` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L51)).
- Уровень 15: +80 Boulder Smash Damage — `special_bonus_unique_earth_spirit_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L52)).
- Уровень 20: +35 Magnetize Damage Per Second — `special_bonus_unique_earth_spirit_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L53)).
- Уровень 20: +225 Geomagnetic Grip Remnant Damage — `special_bonus_unique_earth_spirit_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L54)).
- Уровень 25: Earth Spirit Magnetizes himself — `special_bonus_unique_earth_spirit_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L55)).
- Уровень 25: +250% Rolling Boulder Damage from Strength — `special_bonus_unique_earth_spirit` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L56)).

## Способности и дополнительные действия

### Boulder Smash
- ID: `earth_spirit_boulder_smash` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10014)
- Режим: Point / UnitTarget; цель: Both / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 100; range: 150; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Boulder_Smash).
- Nuke / Magical; Enemy/Area; base; 110 / 180 / 250 / 320 (rock_damage); area=180 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Single; base; 500 / 600 / 700 / 800 (unit_distance); **verified**; AbilityDescription.
- Knockback; Ally/Single; base; 500 / 600 / 700 / 800 (unit_distance); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (move_slow); duration=1.75 / 2.5 / 3.25 / 4 [duration]; area=180 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | Talent special_bonus_unique_earth_spirit_7: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L287) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L281) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L273) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L274) |
| radius | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L292) |
| rock_search_aoe | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L297) |
| rock_damage | 110 / 180 / 250 / 320 | Talent special_bonus_unique_earth_spirit_6: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L302) |
| move_slow | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L307) |
| duration | 1.75 / 2.5 / 3.25 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L308) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L309) |
| unit_distance | 500 / 600 / 700 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L310) |
| rock_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L314) |
| remnant_smash_radius_tooltip | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L318) |
| creep_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L330) |

### Rolling Boulder
- ID: `earth_spirit_rolling_boulder` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10025)
- Режим: Point / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 16 / 12 / 8 / 4; mana: 50; range: 3000; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Rolling_Boulder).
- Nuke / Magical; Enemy/Area; base; 60 / 70 / 80 / 90 (damage); area=160 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 100 (damage_str); area=160 [radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 0.3 / 0.5 / 0.7 / 0.9 (stun_duration); area=160 [radius]; **untested**; AbilityDescription.
- Dash; Caster/Single; base; 800 (distance); **untested**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **untested**; AbilityDescription.
- Phase; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Rolling_Boulder).
- UnobstructedMovement; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Rolling_Boulder).
- Interrupt; Enemy/Area; base; —; area=160 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 12 / 8 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L393) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L357) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L349) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L350) |
| radius | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L364) |
| speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L368) |
| rock_speed | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L369) |
| distance | 800 | Talent special_bonus_unique_earth_spirit_4: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L370) |
| rock_distance_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L375) |
| delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L376) |
| damage | 60 / 70 / 80 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L377) |
| stun_duration | 0.3 / 0.5 / 0.7 / 0.9 | Talent special_bonus_unique_earth_spirit_rolling_boulder_stun: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L378) |
| rock_bonus_duration | 0.3 / 0.5 / 0.7 / 0.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L383) |
| damage_str | 100 % | Talent special_bonus_unique_earth_spirit: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L388) |
| destroy_stone | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L394) |

### Geomagnetic Grip
- ID: `earth_spirit_geomagnetic_grip` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10041)
- Режим: Point / UnitTarget; цель: Friendly / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13; mana: 75; range: 1000 / 1100 / 1200 / 1300; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Geomagnetic_Grip).
- Pull; Ally/Single; base; —; **verified**; AbilityDescription.
- Silence; Enemy/Area; base; 2.3 / 2.7 / 3.1 / 3.5 (duration); area=180 [radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (rock_damage); area=180 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 | Shard : Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L461) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L430) |
| AbilityCastRange | 1000 / 1100 / 1200 / 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L424) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L425) |
| radius | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L437) |
| rock_damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_earth_spirit_5: Delta 225 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L442) |
| pull_units_per_second | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L447) |
| duration | 2.3 / 2.7 / 3.1 / 3.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L448) |
| pull_units_per_second_heroes | 600 | Shard : Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L449) |
| cast_range_heroes | 550 / 600 / 650 / 700 | Shard : Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L454) |
| speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L459) |
| total_pull_distance | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L460) |

### Stone Remnant
- ID: `earth_spirit_stone_caller` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10053)
- Режим: Point / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 1100; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; —; duration=60 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Stone_Remnant).
- AttackDamage; Caster/Single; base; 3 (attack_damage_per_stone); **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 7.5 (attack_damage_per_stone_used); duration=10 [buff_duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L526) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L522) |
| AbilityCastRange | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L488) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L489) |
| AbilityCharges | 7 | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L515) |
| AbilityChargeRestoreTime | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L530) |
| duration | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L502) |
| rolling_offset_distance | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L521) |
| attack_damage_per_stone | 3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L539) |
| attack_damage_per_stone_used | 7.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L540) |
| buff_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L541) |

### Enchant Remnant
- ID: `earth_spirit_petrify` | слот 5 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10084)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 45; mana: 150; range: 175; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 2.4 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Enchant_Remnant).
- Invulnerability; Enemy/Single; base; —; duration=2.4 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Enchant_Remnant).
- TrueSight; Enemy/Single; base; —; duration=2.4 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Enchant_Remnant).
- Stun; Ally/Single; base; 2.4 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Enchant_Remnant).
- Invulnerability; Ally/Single; base; —; duration=2.4 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Earth_Spirit#Enchant_Remnant).
- Nuke / Magical; Enemy/Area; base; 450 (damage); area=450 [aoe]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L575) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L579) |
| AbilityCastRange | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L568) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L569) |
| duration | 2.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L585) |
| damage | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L586) |
| aoe | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L591) |
| ally_cast_range | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L596) |

### Magnetize
- ID: `earth_spirit_magnetize` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10074)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 100; range: 350; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 40 / 80 / 120 (damage_per_second); duration=6 [damage_duration]; area=350 [cast_radius]; **verified**; ClientTest.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L630) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L634) |
| AbilityCastRange | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L625) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L626) |
| cast_radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L640) |
| damage_per_second | 40 / 80 / 120 | Talent special_bonus_unique_earth_spirit_8: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L645) |
| damage_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L651) |
| rock_search_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L658) |
| rock_explosion_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L663) |
| damage_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L668) |
| rock_explosion_delay | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L669) |
| silence_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L670) |
| slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L671) |
| magnetize_self | 0 | Talent special_bonus_unique_earth_spirit_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_earth_spirit.txt#L686) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
