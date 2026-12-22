# Tusk

ID: 100 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=100), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Tusk). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Перемещение союзников, физическое препятствие и спасение через Snowball.
- **Свобода применения и контригра:** Оценить кто входит в снежный ком и куда, строить стены; избегать траектории.
- **Урок для кастомок:** Кооперативный транспорт как инструмент, а не просто рывок.

## Исходные параметры (Valve API)
- STR 23 + 3.9; AGI 23 + 1.9; INT 18 + 1.8.
- HP 660; mana 291; атака 52–56; броня 4.8333335; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +2s Tag Team Duration — `special_bonus_unique_tusk_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L43)).
- Уровень 10: +0.75s Walrus Punch Stun Duration — `special_bonus_unique_tusk_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L44)).
- Уровень 15: +325 Health — `special_bonus_hp_325` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L45)).
- Уровень 15: +120 Snowball Damage — `special_bonus_unique_tusk_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L46)).
- Уровень 20: -6s Snowball Cooldown — `special_bonus_unique_tusk_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L47)).
- Уровень 20: +75% Walrus Punch Crit — `special_bonus_unique_tusk` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L48)).
- Уровень 25: Ice Shards slow by 50% and deal 110 DPS — `special_bonus_unique_tusk_shard_dps` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L49)).
- Уровень 25: 12% Chance Walrus Punch — `special_bonus_unique_tusk_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L50)).

## Способности и дополнительные действия

### Ice Shards
- ID: `tusk_ice_shards` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9506)
- Режим: Directional / Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 23 / 20 / 17 / 14; mana: 100; range: 1400; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (shard_damage); area=200 [shard_width]; **verified**; AbilityDescription.
- Wall; —/Area; base; —; duration=4 / 5 / 6 / 7 [shard_duration]; area=200 [shard_distance]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_tusk_shard_dps'} / 25; — (aghs_shard_move_slow); duration=4 / 5 / 6 / 7 [shard_duration]; area=200 [shard_distance]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_tusk_shard_dps'} / 25; — (aghs_shard_damage); duration=4 / 5 / 6 / 7 [shard_duration]; area=200 [shard_distance]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Ice_Shards).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 / 20 / 17 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L341) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L307) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L302) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L303) |
| shard_width | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L313) |
| shard_damage | 75 / 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L318) |
| shard_count | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L323) |
| shard_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L324) |
| shard_duration | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L325) |
| shard_angle_step | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L326) |
| shard_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L327) |
| aghs_shard_move_slow | — % | Talent special_bonus_unique_tusk_shard_dps: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L329) |
| aghs_shard_damage | — | Talent special_bonus_unique_tusk_shard_dps: Delta 110 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L333) |

### Snowball
- ID: `tusk_snowball` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9518)
- Режим: UnitTarget / RootDisables; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 21 / 19 / 17 / 15; mana: 75 / 75 / 75 / 75; range: 1150; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 575 / 600 / 625 / 650 (snowball_speed); duration=3 [snowball_duration]; **contradicted**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Snowball).
- Invulnerability; Ally/Area; base; —; area=325 [snowball_grab_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Snowball).
- Hidden; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Snowball).
- Hidden; Ally/Area; base; —; area=325 [snowball_grab_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Snowball).
- Nuke / Magical; Enemy/Area; base; 80 / 140 / 200 / 260 (snowball_damage); area=200 [snowball_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 0.6 / 0.8 / 1 / 1.2 (stun_duration); area=200 [snowball_radius]; **untested**; AbilityDescription.
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Snowball).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Launch_Snowball).
- Interrupt; Enemy/Area; base; —; area=200 [snowball_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 19 / 17 / 15 | Talent special_bonus_unique_tusk_6: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L426) |
| AbilityManaCost | 75 / 75 / 75 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L387) |
| AbilityCastRange | 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L382) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L383) |
| snowball_damage | 80 / 140 / 200 / 260 | Talent special_bonus_unique_tusk_2: Delta 120 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L393) |
| snowball_speed | 575 / 600 / 625 / 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L398) |
| snowball_damage_bonus | 40 / 65 / 90 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L399) |
| stun_duration | 0.6 / 0.8 / 1 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L400) |
| stun_duration_bonus | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L401) |
| snowball_windup_radius | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L402) |
| snowball_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L408) |
| snowball_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L409) |
| snowball_grow_rate | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L414) |
| snowball_windup | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L419) |
| snowball_grab_radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L420) |
| snowball_speed_bonus | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L425) |

### Tag Team
- ID: `tusk_tag_team` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9540)
- Режим: NoTarget / Immediate; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 70; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Ally/Single; base; 25 / 50 / 75 / 100 (bonus_damage); duration=6 [debuff_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 75 (movement_slow); duration=0.5 [slow_duration]; area=350 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Tag_Team).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L527) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L531) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L521) |
| bonus_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L537) |
| movement_slow | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L541) |
| slow_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L542) |
| debuff_duration | 6 | Talent special_bonus_unique_tusk_3: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L543) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L549) |

### Drinking Buddies
- ID: `tusk_drinking_buddies` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9551)
- Режим: UnitTarget / RootDisables; цель: Friendly / Hero / Basic; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 14; mana: 80; range: 1000; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Pull; Ally/Single; base; —; duration=0.2 [pull_duration]; **contradicted**; AbilityDescription.
- Pull; Caster/Single; base; —; duration=0.2 [pull_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 30 (movespeed_bonus); duration=7 [buff_duration]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 30 (movespeed_bonus); duration=7 [buff_duration]; **verified**; AbilityDescription.
- Armor; Caster/Single; base; 7 (armor_bonus); duration=7 [buff_duration]; **verified**; AbilityDescription.
- Armor; Ally/Single; base; 7 (armor_bonus); duration=7 [buff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L581) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L585) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L591) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L575) |
| alt_cast_castrange_pct | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L592) |
| buff_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L593) |
| pull_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L597) |
| min_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L599) |
| max_distance | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L600) |
| movespeed_bonus | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L602) |
| armor_bonus | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L603) |

### Walrus Kick
- ID: `tusk_walrus_kick` | слот 5 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9576)
- Режим: UnitTarget / VectorTargeting; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 12; mana: 100; range: 250; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 1 (air_time); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 550 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 40 (move_slow); duration=2 [slow_duration]; **contradicted**; AbilityDescription.
- Knockback; Enemy/Single; base; 1200 (push_length); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 550 (damage); area=250 [search_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (move_slow); duration=2 [slow_duration]; area=250 [search_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Walrus_Kick).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Walrus_Kick).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L723) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L727) |
| AbilityCastRange | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L718) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L717) |
| air_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L733) |
| push_length | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L734) |
| move_slow | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L735) |
| slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L736) |
| damage | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L737) |
| search_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L742) |
| creep_cooldown_reduction_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L747) |

### Walrus PUNCH!
- ID: `tusk_walrus_punch` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9569)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 13 / 10; mana: 75; range: 150; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Critical; Caster/Single; base; 200 / 250 / 300 (crit_multiplier); **contradicted**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 60 / 90 / 120 (bonus_damage); **verified**; AbilityDescription.
- CastSpeed; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tusk#Walrus_PUNCH!).
- Stun; Enemy/Single; base; 1 (air_time); **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 13 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L666) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L670) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L661) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L660) |
| bonus_damage | 60 / 90 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L676) |
| crit_multiplier | 200 / 250 / 300 % | Talent special_bonus_unique_tusk: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L677) |
| air_time | 1 | Talent special_bonus_unique_tusk_7: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L682) |
| push_length | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L687) |
| proc_chance | — | Talent special_bonus_unique_tusk_4: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L688) |

### Launch Snowball
- ID: `tusk_launch_snowball` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9533)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L447) |

### Bitter Chill
- ID: `tusk_bitter_chill` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9565)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Enemy/Area; base; 12 (attack_speed_slow); area=350 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L624) |
| attack_speed_slow | 12 | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tusk.txt#L629) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
