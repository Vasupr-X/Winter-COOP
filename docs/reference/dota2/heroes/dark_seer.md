# Dark Seer

ID: 55 • Intelligence • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=55), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Dark_Seer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Перемещение врагов и союзников создаёт геометрию, а Wall обращает силу противника против него.
- **Свобода применения и контригра:** Подготовить Vacuum и стену в нужной последовательности; избегать сгруппированности.
- **Урок для кастомок:** Вражеские характеристики как материал для отражений.

## Исходные параметры (Valve API)
- STR 20 + 2.6; AGI 19 + 1.5; INT 23 + 2.7.
- HP 600; mana 351; атака 54–60; броня 5.166667; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +15% Wall of Replica Illusion Damage — `special_bonus_unique_dark_seer_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L51)).
- Уровень 10: +4 Armor — `special_bonus_armor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L52)).
- Уровень 15: -4s Vacuum Cooldown — `special_bonus_unique_dark_seer_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L53)).
- Уровень 15: -1.5s Surge Cooldown — `special_bonus_unique_dark_seer_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L54)).
- Уровень 20: -40s Wall of Replica Cooldown — `special_bonus_unique_dark_seer_13` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L55)).
- Уровень 20: +50 Ion Shell Damage — `special_bonus_unique_dark_seer` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L56)).
- Уровень 25: 2 Ion Shell Charges  — `special_bonus_unique_dark_seer_14` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L57)).
- Уровень 25: 350 AoE Surge — `special_bonus_unique_dark_seer_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L58)).

## Способности и дополнительные действия

### Vacuum
- ID: `dark_seer_vacuum` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5102)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 50 / 42 / 34 / 26; mana: 60 / 90 / 120 / 150; range: 450 / 500 / 550 / 600; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Pull; Enemy/Area; base; —; duration=0.3 / 0.4 / 0.5 / 0.6 [duration]; area=325 / 400 / 475 / 550 [radius]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; base; 0.3 / 0.4 / 0.5 / 0.6 (duration); area=325 / 400 / 475 / 550 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Vacuum).
- Phase; Enemy/Area; base; —; duration=0.3 / 0.4 / 0.5 / 0.6 [duration]; area=325 / 400 / 475 / 550 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Vacuum).
- UnobstructedMovement; Enemy/Area; base; —; duration=0.3 / 0.4 / 0.5 / 0.6 [duration]; area=325 / 400 / 475 / 550 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Vacuum).
- Nuke / Magical; Enemy/Area; base; 70 / 130 / 190 / 250 (damage); area=325 / 400 / 475 / 550 [radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=325 / 400 / 475 / 550 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 42 / 34 / 26 | Talent special_bonus_unique_dark_seer_2: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L325) |
| AbilityManaCost | 60 / 90 / 120 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L319) |
| AbilityCastRange | 450 / 500 / 550 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L310) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L311) |
| radius | 325 / 400 / 475 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L330) |
| duration | 0.3 / 0.4 / 0.5 / 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L335) |
| damage | 70 / 130 / 190 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L336) |
| radius_tree | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L337) |

### Ion Shell
- ID: `dark_seer_ion_shell` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5110)
- Режим: UnitTarget; цель: Both / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9 / 9 / 9 / 9; mana: 100 / 110 / 120 / 130; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 / 50 / 70 / 90 (damage_per_second); duration=20 / 22 / 24 / 26 [duration]; area=275 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 9 / 9 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L365) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L369) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L360) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L361) |
| AbilityCharges | 0 | Talent special_bonus_unique_dark_seer_14: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L396) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L379) |
| damage_per_second | 30 / 50 / 70 / 90 | Talent special_bonus_unique_dark_seer: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L384) |
| duration | 20 / 22 / 24 / 26 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L389) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L394) |

### Surge
- ID: `dark_seer_surge` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5119)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 19 / 14 / 9; mana: 50; range: 600; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Haste; Ally/Single; base; 550 (speed_boost); duration=3 / 4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- Phase; Ally/Single; base; —; duration=3 / 4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- Haste; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_dark_seer_3'} / 25; 550 (speed_boost); duration=3 / 4 / 5 / 6 [duration]; area=— [aoe_radius]; **verified**; AbilityDescription.
- Phase; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_dark_seer_3'} / 25; —; duration=3 / 4 / 5 / 6 [duration]; area=— [aoe_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; — (trail_move_slow); duration=— [trail_duration]; area=150 [trail_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Shard'}; — (trail_damage); duration=— [trail_duration]; area=150 [trail_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Surge).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 19 / 14 / 9 | Talent special_bonus_unique_dark_seer_6: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L445) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L435) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L427) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L428) |
| duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L451) |
| speed_boost | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L456) |
| trail_radius | 0 | Shard : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L457) |
| trail_duration | — | Shard : Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L463) |
| trail_move_slow | — % | Shard : Delta -35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L467) |
| trail_damage | — | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L471) |
| trail_damage_interval | — | Shard : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L475) |
| aoe_radius | — | Talent special_bonus_unique_dark_seer_3: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L479) |

### Normal Punch
- ID: `dark_seer_normal_punch` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5139)
- Режим: Passive; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 10; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Normal_Punch).
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1.25 (max_stun); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 400 (max_damage); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Normal_Punch).
- Knockback; Enemy/Single; base; 350 (knockback_distance); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Normal_Punch).
- TrueStrike; Caster/Single; base; —; **untested**; AbilityDescription.
- Illusion / Controllable; Caster/Single; base; —; duration=6 [illusion_duration]; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; base; 60 (replica_effectiveness); **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L276) |
| max_stun | 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L282) |
| recent_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L283) |
| max_distance | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L284) |
| knockback_distance | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L285) |
| illusion_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L286) |
| max_damage | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L287) |
| replica_effectiveness | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L288) |
| normal_punch_illusion_delay | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L289) |

### Quick Wit
- ID: `dark_seer_aggrandize` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5165)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 1 (int_to_atkspd); **verified**; ClientTest.
- Heal; Caster/Single; base; 8.5 (heal_pct); **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; 8.5 (heal_pct); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| int_to_atkspd | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L644) |
| heal_pct | 8.5 % | HeroLevel : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L650) |

### Wall of Replica
- ID: `dark_seer_wall_of_replica` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5125)
- Режим: Point / VectorTargeting; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 80 / 80 / 80; mana: 125 / 250 / 375; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 40 (movement_slow); duration=1 [slow_duration]; area=1300 [width]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 25 / 40 / 55 (wall_damage); area=1300 [width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Seer#Wall_of_Replica).
- Illusion / Controllable; Caster/Single; base; —; duration=30 [duration]; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; base; 60 (replica_effectiveness); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 80 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L513) |
| AbilityManaCost | 125 / 250 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L517) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L507) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L508) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L523) |
| replica_damage_outgoing | -30 / -20 / -10 | Talent special_bonus_unique_dark_seer_7: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L524) |
| replica_effectiveness | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L529) |
| tooltip_outgoing | 70 / 80 / 90 % | Talent special_bonus_unique_dark_seer_7: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L530) |
| replica_damage_incoming | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L535) |
| tooltip_replica_total_damage_incoming | 200 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L536) |
| width | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L542) |
| movement_slow | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L548) |
| slow_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L549) |
| scepter_length_multiplier | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L553) |
| wall_damage | 25 / 40 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L557) |
| cooldown_reduction | — | Talent special_bonus_unique_dark_seer_13: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_seer.txt#L558) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
