# Mirana

ID: 9 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=9), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Mirana). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дальний снаряд, мобильность и командное скрытие создают неопределённость маршрута.
- **Свобода применения и контригра:** Предугадывать траекторию Arrow и искать подход; обзор, уклонение.
- **Урок для кастомок:** Снаряд с сильным эффектом вознаграждает предвидение.

## Исходные параметры (Valve API)
- STR 20 + 2.2; AGI 26 + 3.1; INT 22 + 1.9.
- HP 600; mana 339; атака 48–54; броня 2.3333335; MR 25; MS 285; BAT 1.7; range 630. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Escape, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: -2s Starstorm Cooldown — `special_bonus_unique_mirana_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L52)).
- Уровень 10: +150 Leap Distance — `special_bonus_unique_mirana_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L53)).
- Уровень 15: Moonlight Shadow gives +20% Evasion — `special_bonus_unique_mirana_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L54)).
- Уровень 15: +100 Leap Attack Speed — `special_bonus_unique_mirana_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L55)).
- Уровень 20: +150 Starstorm Damage — `special_bonus_unique_mirana_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L56)).
- Уровень 20: +50 Celestial Quiver Damage — `special_bonus_unique_mirana_quiver_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L57)).
- Уровень 25: +2 Multishot Sacred Arrows — `special_bonus_unique_mirana_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L58)).
- Уровень 25: -30s Moonlight Shadow Cooldown — `special_bonus_unique_mirana_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L59)).

## Способности и дополнительные действия

### Starstorm
- ID: `mirana_starfall` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L997)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12 / 12 / 12 / 12; mana: 80 / 90 / 100 / 110; range: 0; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (damage); area=675 [starfall_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 75 / 150 / 225 / 300 (damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 12 / 12 / 12 | Talent special_bonus_unique_mirana_3: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L730) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L724) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L714) |
| AbilityDuration | 10 / 10 / 10 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L719) |
| damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_mirana_7: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L735) |
| secondary_starfall_damage_percent | 80 % | Facet special_bonus_facet_mirana_starstruck: PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L740) |
| starfall_radius | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L746) |
| starfall_secondary_radius | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L751) |
| secondary_targets | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L756) |

### Sacred Arrow
- ID: `mirana_arrow` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L968)
- Режим: Directional / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 19 / 18 / 17 / 16; mana: 90; range: 3000; cast point: 0.5 / 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 60 / 160 / 260 / 360 (AbilityDamage); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 180 (arrow_bonus_damage); **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 2.3 / 3.2 / 4.1 / 5 (arrow_max_stun); **untested**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **untested**; AbilityDescription.
- TriggersAbility / mirana_starfall; Enemy/Area; {'kind': 'Scepter'}; —; area=— [scepter_radius]; **untested**; AbilityDescription.
- TriggersAbility / mirana_starfall; Enemy/Single; {'kind': 'Scepter'}; — (scepter_starstorm_target_pct); **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=400 [arrow_vision]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Mirana#Sacred_Arrow).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 / 18 / 17 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L498) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L491) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L477) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L478) |
| AbilityDuration | 3.11 / 3.11 / 3.11 / 3.11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L483) |
| AbilityDamage | 60 / 160 / 260 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L487) |
| arrow_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L506) |
| arrow_width | 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L507) |
| arrow_range | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L511) |
| arrow_max_stunrange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L512) |
| arrow_min_stun | 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L513) |
| arrow_max_stun | 2.3 / 3.2 / 4.1 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L514) |
| arrow_bonus_damage | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L515) |
| arrow_vision | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L520) |
| scepter_radius | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L525) |
| scepter_starstorm_target_pct | — % | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L530) |
| extra_arrows | — | Talent special_bonus_unique_mirana_2: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L534) |
| extra_arrows_angle | — | Talent special_bonus_unique_mirana_2: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L538) |

### Leap
- ID: `mirana_leap` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L989)
- Режим: RootDisables / NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 650 (leap_distance); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 25 / 50 / 75 / 100 (leap_speedbonus_as); duration=5 [leap_bonus_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 6 / 12 / 18 / 24 (leap_speedbonus); duration=5 [leap_bonus_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L662) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L668) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L663) |
| AbilityChargeRestoreTime | 45 / 35 / 25 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L664) |
| leap_distance | 650 | Talent special_bonus_unique_mirana_6: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L674) |
| leap_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L679) |
| leap_acceleration | 6000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L680) |
| leap_speedbonus | 6 / 12 / 18 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L681) |
| leap_speedbonus_as | 25 / 50 / 75 / 100 | Talent special_bonus_unique_mirana_1: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L682) |
| leap_bonus_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L687) |
| additional_charges | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L688) |

### Celestial Quiver
- ID: `mirana_celestial_quiver` | слот 4 | innate, breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1013)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 630; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 5 (bonus_damage); **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 20 (bonus_potency); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 630 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L826) |
| AbilityCharges | 2 | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L836) |
| AbilityChargeRestoreTime | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L827) |
| bonus_damage | 5 | HeroLevel : Delta 3; Talent special_bonus_unique_mirana_quiver_damage: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L842) |
| bonus_potency | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L850) |
| quiver_restore | 0 | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L852) |

### Moonlight Shadow
- ID: `mirana_invis` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L981)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 120 / 110 / 100; mana: 125; range: 0; cast point: 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Ally/Global; base; —; duration=18 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Global; base; 9 / 12 / 15 (bonus_movement_speed); duration=18 [duration]; **verified**; AbilityDescription.
- DamageAmplification; Caster/Single; base; 9 / 12 / 15 (bonus_outgoing_damage_pct); duration=18 [duration]; **verified**; AbilityDescription.
- Evasion; Ally/Global; {'kind': 'Talent', 'name': 'special_bonus_unique_mirana_5'} / 15; 20 (evasion); duration=18 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mirana#Moonlight_Shadow).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 / 110 / 100 | Talent special_bonus_unique_mirana_4: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L580) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L574) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L564) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L565) |
| fade_delay | 2.5 / 2 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L585) |
| duration | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L586) |
| bonus_movement_speed | 9 / 12 / 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L587) |
| evasion | 0 | Talent special_bonus_unique_mirana_5: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L588) |
| bonus_outgoing_damage_pct | 9 / 12 / 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mirana.txt#L593) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
