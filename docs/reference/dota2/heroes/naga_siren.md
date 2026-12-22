# Naga Siren

ID: 89 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=89), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Naga_Siren). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Иллюзии для распределения по карте и массовый сон для переорганизации боя.
- **Свобода применения и контригра:** Выбирать фарм или давление, момент окончания Song; учитывать разделение участников.
- **Урок для кастомок:** Пауза в конфликте может быть инструментом переговоров и перестройки.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 22 + 3.4; INT 19 + 2.
- HP 620; mana 303; атака 45–47; броня 4.666667; MR 25; MS 330; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Pusher, Disabler, Initiator, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +125 Reel In Pull Speed — `special_bonus_unique_naga_siren_reel_in_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L43)).
- Уровень 10: +30% Rip Tide Damage — `special_bonus_unique_naga_siren_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L44)).
- Уровень 15: +10% Mirror Image Damage — `special_bonus_unique_naga_siren_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L45)).
- Уровень 15: +3% Eelskin Evasion Per Naga — `special_bonus_unique_naga_siren_eelskin_evasion` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L46)).
- Уровень 20: -25s Song of the Siren Cooldown — `special_bonus_unique_naga_siren_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L47)).
- Уровень 20: -6s Mirror Image Cooldown — `special_bonus_unique_naga_siren_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L48)).
- Уровень 25: +1 Mirror Image Illusion — `special_bonus_unique_naga_siren` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L49)).
- Уровень 25: +25 Agility — `special_bonus_agility_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L50)).

## Способности и дополнительные действия

### Mirror Image
- ID: `naga_siren_mirror_image` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8626)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 40 / 35 / 30 / 25; mana: 75 / 90 / 105 / 120; range: 0; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; 3 (images_count); duration=26 [illusion_duration]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=0.5 [invuln_duration]; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Naga_Siren#Mirror_Image).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 / 25 | Talent special_bonus_unique_naga_siren_6: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L298) |
| AbilityManaCost | 75 / 90 / 105 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L266) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L262) |
| illusion_duration | 26 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L272) |
| outgoing_damage | -75 / -70 / -65 / -60 | Talent special_bonus_unique_naga_siren_4: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L273) |
| outgoing_damage_tooltip | 25 / 30 / 35 / 40 % | Talent special_bonus_unique_naga_siren_4: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L278) |
| incoming_damage | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L283) |
| tooltip_incoming_damage_total_pct | 350 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L287) |
| images_count | 3 | Talent special_bonus_unique_naga_siren: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L291) |
| invuln_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L296) |

### Ensnare
- ID: `naga_siren_ensnare` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8636)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 70 / 80 / 90 / 100; range: 500 / 525 / 550 / 575; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Single; base; 2.75 / 3.5 / 4.25 / 5 (duration); **verified**; AbilityDescription.
- Break; Enemy/Single; {'kind': 'Scepter'}; 2.75 / 3.5 / 4.25 / 5 (duration); **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=2.75 / 3.5 / 4.25 / 5 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Naga_Siren#Ensnare).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).
- PiercesDebuffImmunity; —/—; {'kind': 'Scepter'}; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L353) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L339) |
| AbilityCastRange | 500 / 525 / 550 / 575 | Scepter : Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L358) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L331) |
| duration | 2.75 / 3.5 / 4.25 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L346) |
| net_speed | 1500 | Scepter : Percent 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L347) |
| fake_ensnare_distance | 900 / 900 / 900 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L352) |
| can_target_magic_immune | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L363) |
| does_break | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L368) |

### Rip Tide
- ID: `naga_siren_rip_tide` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8641)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 30 / 40 / 50 / 60 (damage); area=300 [radius]; **contradicted**; AbilityDescription.
- Armor; Enemy/Area; base; -3.5 / -5 / -6.5 / -8 (armor_reduction); duration=4 [duration]; area=300 [radius]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L395) |
| hits | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L401) |
| armor_reduction | -3.5 / -5 / -6.5 / -8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L405) |
| damage | 30 / 40 / 50 / 60 | Talent special_bonus_unique_naga_siren_2: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L409) |
| radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L415) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L420) |

### Reel In
- ID: `naga_siren_reel_in` | слот 4 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8704)
- Режим: NoTarget / NotLearnable / Channelled; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Pull; Enemy/Area; base; —; duration=5 [AbilityChannelTime]; area=1600 [radius]; **verified**; AbilityDescription.
- Phase; Enemy/Area; base; —; duration=5 [AbilityChannelTime]; area=1600 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Naga_Siren#Reel_In).
- PiercesDebuffImmunity; —/—; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L650) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L654) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L645) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L644) |
| AbilityChannelTime | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L655) |
| radius | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L661) |
| pull_strength | 200 | Talent special_bonus_unique_naga_siren_reel_in_speed: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L666) |
| min_pull_distance | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L671) |
| can_target_magic_immune | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L672) |

### Eelskin
- ID: `naga_siren_eelskin` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8674)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Evasion; Caster/Single; base; 5 (evasion_per_naga); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| evasion_per_naga | 5 % | HeroLevel : Delta 0.1; Talent special_bonus_unique_naga_siren_eelskin_evasion: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L501) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L507) |

### Song of the Siren
- ID: `naga_siren_song_of_the_siren` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8647)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 160 / 130 / 100; mana: 150 / 250 / 350; range: 900 / 1150 / 1400; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Sleep; Enemy/Area; base; 7 (duration); area=900 / 1150 / 1400 [radius]; **contradicted**; AbilityDescription.
- Invulnerability; Enemy/Area; base; —; duration=7 [duration]; area=900 / 1150 / 1400 [radius]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Naga_Siren#Song_of_the_Siren).
- HealthRegen; Ally/Area; base; 1 / 2 / 3 (heal_pct); duration=7 [duration]; area=900 / 1150 / 1400 [radius]; **verified**; AbilityDescription.
- ManaRegen; Ally/Area; {'kind': 'Shard'}; — (mana_pct); duration=7 [duration]; area=900 / 1150 / 1400 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=900 / 1150 / 1400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 160 / 130 / 100 | Talent special_bonus_unique_naga_siren_5: Delta -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L598) |
| AbilityManaCost | 150 / 250 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L573) |
| AbilityCastRange | 900 / 1150 / 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L568) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L567) |
| radius | 900 / 1150 / 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L579) |
| duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L584) |
| animation_rate | 0.55 / 0.55 / 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L588) |
| heal_pct | 1 / 2 / 3 % | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L589) |
| mana_pct | — % | Shard : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L594) |

### Song of the Siren End
- ID: `naga_siren_song_of_the_siren_cancel` | слот 7 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8657)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L624) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_naga_siren.txt#L619) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
