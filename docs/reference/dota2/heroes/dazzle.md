# Dazzle

ID: 50 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=50), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Dazzle). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Время до смерти становится ресурсом; лечение распространяется по геометрии союзных единиц.
- **Свобода применения и контригра:** Чередовать спасение и нанесение урона; заставить использовать Grave преждевременно.
- **Урок для кастомок:** Спасение интересно, если оно даёт второй шанс, а не просто дополнительное HP.

## Исходные параметры (Valve API)
- STR 19 + 2.3; AGI 20 + 1.7; INT 23 + 3.5.
- HP 580; mana 351; атака 19–25; броня 3.3333335; MR 25; MS 305; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +15% Poison Touch Slow — `special_bonus_unique_dazzle_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L41)).
- Уровень 10: +100 Shadow Wave Cast Range — `special_bonus_unique_dazzle_shadow_wave_cast_range` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L42)).
- Уровень 15: +50 Poison Touch DPS — `special_bonus_unique_dazzle_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L43)).
- Уровень 15: +45 Shadow Wave Heal / Damage — `special_bonus_unique_dazzle_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L44)).
- Уровень 20: -3s Shallow Grave Cooldown — `special_bonus_unique_dazzle_shallow_grave_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L45)).
- Уровень 20: -15s Nothl Projection Cooldown — `special_bonus_unique_dazzle_nothl_projection_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L46)).
- Уровень 25: Poison Touch Undispellable — `special_bonus_unique_dazzle_poison_touch_undispellable` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L47)).
- Уровень 25: +1s Shallow Grave Duration — `special_bonus_unique_dazzle_shallow_grave_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L48)).

## Способности и дополнительные действия

### Poison Touch
- ID: `dazzle_poison_touch` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3389)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 125 / 130 / 135 / 140; range: 500 / 600 / 700 / 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Physical; Enemy/Area; base; 16 / 28 / 40 / 52 (damage); duration=3.5 / 5 / 6.5 / 8 [duration]; area=600 / 700 / 800 / 900 [end_distance]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -13 / -16 / -19 / -22 (slow); duration=3.5 / 5 / 6.5 / 8 [duration]; area=600 / 700 / 800 / 900 [end_distance]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -2.5 / -3 / -3.5 / -4 (bonus_slow); duration=3.5 / 5 / 6.5 / 8 [duration]; area=600 / 700 / 800 / 900 [end_distance]; **untested**; AbilityDescription.
- Hex; Enemy/Area; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; area=600 / 700 / 800 / 900 [end_distance]; **untested**; AbilityDescription.
- InstantKill; Enemy/Area; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; area=600 / 700 / 800 / 900 [end_distance]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Poison_Touch).
- Interrupt; Enemy/Area; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; area=600 / 700 / 800 / 900 [end_distance]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L374) |
| AbilityManaCost | 125 / 130 / 135 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L378) |
| AbilityCastRange | 500 / 600 / 700 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L369) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L370) |
| start_radius | 200 / 200 / 200 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L388) |
| end_radius | 300 / 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L393) |
| end_distance | 600 / 700 / 800 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L398) |
| targets | 2 / 4 / 6 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L402) |
| damage | 16 / 28 / 40 / 52 | Talent special_bonus_unique_dazzle_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L403) |
| slow | -13 / -16 / -19 / -22 % | Talent special_bonus_unique_dazzle_1: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L408) |
| projectile_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L413) |
| duration | 3.5 / 5 / 6.5 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L414) |
| bonus_slow | -2.5 / -3 / -3.5 / -4 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L416) |
| undispellable | 0 | Talent special_bonus_unique_dazzle_poison_touch_undispellable: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L421) |

### Shallow Grave
- ID: `dazzle_shallow_grave` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3399)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 26 / 22 / 18; mana: 90 / 100 / 110 / 120; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DeathPrevention; Ally/Single; base; —; duration=4 / 4.5 / 5 / 5.5 [duration]; **verified**; AbilityDescription.
- HealAmplification; Ally/Single; base; 3 / 5 / 7 / 9 (heal_amplify); duration=4 / 4.5 / 5 / 5.5 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 26 / 22 / 18 | Talent special_bonus_unique_dazzle_shallow_grave_cooldown: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L491) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L474) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L465) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L466) |
| duration | 4 / 4.5 / 5 / 5.5 | Talent special_bonus_unique_dazzle_shallow_grave_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L477) |
| fx_halo_height | 190 / 240 / 300 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L482) |
| heal_amplify | 3 / 5 / 7 / 9 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L486) |

### Shadow Wave
- ID: `dazzle_shadow_wave` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3406)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 10 / 9 / 8 / 7; mana: 90; range: 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Single; base; 85 / 105 / 125 / 145 (damage); **verified**; AbilityDescription.
- Heal; Caster/Single; base; 85 / 105 / 125 / 145 (damage); **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 85 / 105 / 125 / 145 (damage); area=185 [damage_radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Single; {'kind': 'Scepter'}; 85 / 105 / 125 / 145 (damage); **contradicted**; AbilityDescription.
- Heal; Ally/Area; {'kind': 'Scepter'}; 85 / 105 / 125 / 145 (damage); area=185 [damage_radius]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 / 9 / 8 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L521) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L525) |
| AbilityCastRange | 800 | Talent special_bonus_unique_dazzle_shadow_wave_cast_range: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L532) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L517) |
| bounce_radius | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L538) |
| damage_radius | 185 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L543) |
| max_targets | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L548) |
| tooltip_max_targets_inc_dazzle | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L549) |
| damage | 85 / 105 / 125 / 145 | Talent special_bonus_unique_dazzle_2: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L550) |
| scepter_heal_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L556) |
| scepter_cd_increase | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L557) |

### Through the Realm
- ID: `dazzle_through_the_realm` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3444)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; **untested**; External.
- CastableWhileDisabled; —/—; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; **untested**; External.
- Invulnerability; Caster/Single; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Through_the_Realm).
- UnobstructedMovement; Caster/Single; {'kind': 'While', 'ability': 'dazzle_nothl_projection', 'ability_name': 'Nothl Projection'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Through_the_Realm).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L757) |

### Weave
- ID: `dazzle_innate_weave` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3417)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Ally/Single; base; 1 (armor_change); duration=6.9 [duration]; **verified**; AbilityDescription.
- Armor; Enemy/Single; base; 1 (armor_change); duration=6.9 [duration]; **verified**; AbilityDescription.
- Armor; Caster/Single; base; 1 (armor_change); duration=6.9 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Weave).
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| armor_change | 1 | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L776) |
| duration | 6.9 | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L781) |
| affects_allies | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L786) |
| affects_enemies | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L787) |

### Nothl Projection
- ID: `dazzle_nothl_projection` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3428)
- Режим: Point; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 70 / 60 / 50; mana: 100 / 150 / 200; range: 450; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invulnerability; Caster/Single; base; —; duration=12 [max_duration]; **contradicted**; AbilityDescription.
- Stun; Caster/Single; base; 12 (max_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Nothl_Projection).
- Phase; Caster/Single; base; —; duration=12 [max_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Nothl_Projection).
- UnobstructedMovement; Caster/Single; base; —; duration=12 [max_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Nothl_Projection).
- Pull; Caster/Single; base; 1600 (leash_start); **contradicted**; AbilityDescription.
- Heal; Ally/Single; base; 225 / 300 / 375 (shallow_grave_heal); **contradicted**; AbilityDescription.
- CooldownReduction; Caster/Single; base; 30 / 40 / 50 (shadow_wave_cdr); duration=12 [max_duration]; **contradicted**; AbilityDescription.
- Dispel / Strong; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dazzle#Nothl_Projection).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 / 60 / 50 | Talent special_bonus_unique_dazzle_nothl_projection_cooldown: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L708) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L702) |
| AbilityCastRange | 450 | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L713) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L697) |
| min_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L718) |
| max_duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L719) |
| initial_travel_speed | 1700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L723) |
| soul_return_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L724) |
| soul_return_min_speed | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L725) |
| leash_start | 1600 | Shard : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L726) |
| base_leash_pull | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L731) |
| leash_increase | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L732) |
| poison_touch_hex | 1.4 / 1.6 / 1.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L734) |
| shallow_grave_heal | 225 / 300 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L735) |
| shadow_wave_cdr | 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L736) |
| shard_cast_range_bonus | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L739) |
| shard_leash_range_bonus | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dazzle.txt#L740) |

### End Projection
- ID: `dazzle_nothl_projection_end` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3442)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
