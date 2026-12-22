# Kunkka

ID: 23 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=23), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Kunkka). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Привязка будущей позиции и отложенные пространственные события.
- **Свобода применения и контригра:** Комбинировать X с Torrent/Ship, учитывать возможность освобождения; избегать предсказуемого маршрута.
- **Урок для кастомок:** Запланированный момент воздействия как материал для головоломки.

## Исходные параметры (Valve API)
- STR 24 + 3.6; AGI 14 + 1.6; INT 18 + 1.8.
- HP 680; mana 291; атака 54–60; броня 4.3333335; MR 25; MS 315; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Disabler, Initiator, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1s Admiral's Rum Buff Duration — `special_bonus_unique_kunkka_rum_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L46)).
- Уровень 10: Tidebringer applies 60% slow for 1s — `special_bonus_unique_kunkka_tidebringer_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L47)).
- Уровень 15: +25% Torrent Damage/Knock Up Duration — `special_bonus_unique_kunkka_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L48)).
- Уровень 15: +80 Tidebringer Damage — `special_bonus_unique_kunkka_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L49)).
- Уровень 20: -4s Torrent Cooldown — `special_bonus_unique_kunkka_torrent_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L50)).
- Уровень 20: +80% Tidebringer Cleave Damage — `special_bonus_unique_kunkka_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L51)).
- Уровень 25: +75 Spell Area of Effect — `special_bonus_spell_aoe_75` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L52)).
- Уровень 25: Tidebringer Ignores 25% Armor — `special_bonus_unique_kunkka_tidebringer_armor_pierce` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L53)).

## Способности и дополнительные действия

### Torrent
- ID: `kunkka_torrent` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2986)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 90; range: 1300; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 110 / 180 / 250 / 320 (torrent_damage); duration=1.4 [stun_duration]; area=250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Torrent).
- Stun; Enemy/Area; base; 1.4 (stun_duration); area=250 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -40 (movespeed_bonus); duration=1 / 2 / 3 / 4 [slow_duration]; area=250 [radius]; **contradicted**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | Talent special_bonus_unique_kunkka_torrent_cooldown: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L432) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L402) |
| AbilityCastRange | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L392) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L393) |
| radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L412) |
| movespeed_bonus | -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L417) |
| slow_duration | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L418) |
| stun_duration | 1.4 | Talent special_bonus_unique_kunkka_7: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L419) |
| delay | 1.6 / 1.6 / 1.6 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L424) |
| torrent_damage | 110 / 180 / 250 / 320 | Talent special_bonus_unique_kunkka_7: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L425) |
| damage_tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L431) |

### Tidebringer
- ID: `kunkka_tidebringer` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2997)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 0; range: 150; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 35 / 70 / 105 / 140 (damage_bonus); **verified**; AbilityDescription.
- Cleave; Enemy/Area; base; 150 (cleave_damage); area=650 / 775 / 900 / 1025 [cleave_distance]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_kunkka_tidebringer_slow'} / 10; -60 (movespeed_slow); duration=1 [movespeed_slow_duration]; area=650 / 775 / 900 / 1025 [cleave_distance]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Tidebringer).
- ArmorPiercing; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_kunkka_tidebringer_armor_pierce'} / 25; 25 (pierces_armor); **contradicted**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Silence#Abilities_Castable_When_Silenced).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L560) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L512) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L513) |
| cleave_starting_width | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L519) |
| cleave_ending_width | 500 / 550 / 600 / 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L524) |
| cleave_distance | 650 / 775 / 900 / 1025 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L529) |
| damage_bonus | 35 / 70 / 105 / 140 | Talent special_bonus_unique_kunkka_2: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L534) |
| cleave_damage | 150 % | Talent special_bonus_unique_kunkka_4: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L539) |
| movespeed_slow | 0 | Talent special_bonus_unique_kunkka_tidebringer_slow: Delta -60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L544) |
| movespeed_slow_duration | 0 | Talent special_bonus_unique_kunkka_tidebringer_slow: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L549) |
| pierces_armor | 0 | Talent special_bonus_unique_kunkka_tidebringer_armor_pierce: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L577) |

### X Marks the Spot
- ID: `kunkka_x_marks_the_spot` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3006)
- Режим: UnitTarget; цель: Both / Hero; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 50; range: 675 / 750 / 875 / 1000; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reposition; Enemy/Single; base; —; duration=3 [duration]; **contradicted**; AbilityDescription.
- Teleport; Ally/Single; base; —; duration=6 [allied_duration]; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; duration=5.94 [fow_duration]; area=400 [fow_range]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#X_Marks_the_Spot).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L608) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L612) |
| AbilityCastRange | 675 / 750 / 875 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L603) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L604) |
| duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L618) |
| allied_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L619) |
| fow_range | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L620) |
| fow_duration | 5.94 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L621) |

### Admiral's Rum
- ID: `kunkka_admirals_rum` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3037)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 50.5; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction / All; Caster/Single; base; 18 (ghostship_absorb); duration=5 [buff_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Admiral's_Rum).
- MoveSpeed; Caster/Single; base; 7.75 (movespeed_bonus); duration=5 [buff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50.5 | HeroLevel : Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L823) |
| damage_threshold | 65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L806) |
| ghostship_absorb | 18 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L807) |
| buff_duration | 5 | Talent special_bonus_unique_kunkka_rum_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L813) |
| movespeed_bonus | 7.75 % | HeroLevel : Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L818) |

### Tidal Wave
- ID: `kunkka_tidal_wave` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3027)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 12; mana: 75; range: 1050; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Tidal_Wave).
- Nuke / Magical; Enemy/Area; base; 180 (damage); area=750 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 600 (knockback_distance); duration=1 [duration]; area=750 [radius]; **verified**; AbilityDescription.
- Disarm; Enemy/Area; base; 1 (duration); area=750 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Tidal_Wave).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L353) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L357) |
| AbilityCastRange | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L346) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L347) |
| speed | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L363) |
| radius | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L364) |
| damage | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L369) |
| duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L370) |
| wave_distance_tooltip | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L371) |
| knockback_distance | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L372) |

### Ghostship
- ID: `kunkka_ghostship` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3016)
- Режим: Directional / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 90 / 80 / 70; mana: 125 / 175 / 225; range: 1000; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 350 / 450 / 550 (AbilityDamage); area=450 [ghostship_width]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 (stun_duration); area=450 [ghostship_width]; **verified**; AbilityDescription.
- TriggersAbility / kunkka_admirals_rum; Ally/Area; base; 2 (rum_factor); area=450 [ghostship_width]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; — (cannon_ball_damage_pct); area=— [cannon_ball_radius]; **untested**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kunkka#Ghostship).
- Interrupt; Enemy/Area; base; —; area=450 [ghostship_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 80 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L728) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L711) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L698) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L699) |
| AbilityDamage | 350 / 450 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L707) |
| tooltip_delay | 3.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L717) |
| ghostship_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L718) |
| ghostship_width | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L719) |
| stun_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L725) |
| ghostship_speed | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L726) |
| rum_factor | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L727) |
| fleet_interval | — | Scepter : Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L733) |
| fleet_count | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L738) |
| fire_cannons | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L743) |
| cannon_ball_damage_pct | — % | Scepter : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L748) |
| cannon_ball_distance | — | Scepter : Delta 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L753) |
| cannon_ball_speed | — | Scepter : Delta 1400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L758) |
| cannon_count | — | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L763) |
| cannon_ball_radius | — | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L768) |
| num_cannon_volleys | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L773) |
| cannon_fire_interval | — | Scepter : Delta 0.78 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L774) |
| forward_cannon_count | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L779) |
| base_cannon_rotation | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L784) |
| rotation_per_cannon | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L785) |
| initial_cannon_offset | -150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L786) |
| distance_between_cannons | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L787) |

### Return
- ID: `kunkka_return` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3014)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / kunkka_x_marks_the_spot; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- TriggersAbility / kunkka_x_marks_the_spot; Ally/Single; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L667) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L671) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kunkka.txt#L663) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
