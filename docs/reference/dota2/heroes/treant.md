# Treant Protector

ID: 83 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=83), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Treant_Protector). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Удалённая поддержка инфраструктуры и использование деревьев связывают карту с обороной.
- **Свобода применения и контригра:** Распределять защиту и выбирать нарушаемую территорию; раскрывать и разрушать деревья.
- **Урок для кастомок:** Поддержка объектов карты расширяет роль за пределы боя.

## Исходные параметры (Valve API)
- STR 25 + 3.4; AGI 15 + 1.8; INT 17 + 1.8.
- HP 700; mana 279; атака 85–93; броня 3.5; MR 25; MS 280; BAT 1.9; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Initiator, Durable, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +3s Living Armor Duration — `special_bonus_unique_treant_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L38)).
- Уровень 10: +50 Base Damage — `special_bonus_attack_base_damage_50` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L39)).
- Уровень 15: +10% Leech Seed Damage to Healing — `special_bonus_unique_treant_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L40)).
- Уровень 15: +25 Nature's Grasp Damage — `special_bonus_unique_treant_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L41)).
- Уровень 20: +20 Living Armor Damage Block — `special_bonus_unique_treant_13` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L42)).
- Уровень 20: +80 Leech Seed Bonus Damage — `special_bonus_unique_treant_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L43)).
- Уровень 25: -5s Leech Seed Cooldown — `special_bonus_unique_treant_14` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L44)).
- Уровень 25: 450 AoE Living Armor — `special_bonus_unique_treant_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L45)).

## Способности и дополнительные действия

### Nature's Grasp
- ID: `treant_natures_grasp` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7947)
- Режим: Point; цель: — / Tree; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 23 / 21 / 19 / 17; mana: 90; range: 1500; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 25 / 30 / 35 / 40 (movement_slow); duration=9 / 10 / 11 / 12 [vines_duration]; area=135 [latch_range]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 35 / 50 / 65 / 80 (damage_per_second); duration=9 / 10 / 11 / 12 [vines_duration]; area=135 [latch_range]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=9 / 10 / 11 / 12 [vines_duration]; area=150 [latch_vision]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Nature's_Grasp).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 / 21 / 19 / 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L343) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L347) |
| AbilityCastRange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L338) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L339) |
| damage_per_second | 35 / 50 / 65 / 80 | Talent special_bonus_unique_treant_9: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L353) |
| movement_slow | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L359) |
| vines_duration | 9 / 10 / 11 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L360) |
| creation_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L361) |
| initial_latch_delay | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L362) |
| vine_spawn_interval | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L363) |
| latch_range | 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L364) |
| latch_vision | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L369) |

### Leech Seed
- ID: `treant_leech_seed` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7953)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 20; range: 150; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 20 / 40 / 60 / 80 (leech_damage); **verified**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Leech_Seed).
- Root; Enemy/Single; base; 0.75 / 1 / 1.25 / 1.5 (duration); **verified**; AbilityDescription.
- Disarm; Enemy/Single; base; 0.75 / 1 / 1.25 / 1.5 (duration); **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=0.75 / 1 / 1.25 / 1.5 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Leech_Seed).
- Heal; Ally/Area; base; 15 / 25 / 35 / 45 (flat_heal); area=650 [radius]; **contradicted**; AbilityDescription.
- Heal; Ally/Area; base; 10 / 15 / 20 / 25 (leech_heal); area=650 [radius]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Leech_Seed).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | Talent special_bonus_unique_treant_14: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L424) |
| AbilityManaCost | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L393) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L391) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L392) |
| duration | 0.75 / 1 / 1.25 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L400) |
| flat_heal | 15 / 25 / 35 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L403) |
| leech_heal | 10 / 15 / 20 / 25 % | Talent special_bonus_unique_treant_3: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L405) |
| leech_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_treant_2: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L411) |
| max_heal_units | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L417) |
| radius | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L418) |
| healing_pulse_count | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L430) |
| projectile_speed | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L432) |

### Living Armor
- ID: `treant_living_armor` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7962)
- Режим: UnitTarget / Point; цель: Friendly / Hero / Basic / Building; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 80; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Ally/Single; base; 4 / 7 / 10 / 13 (heal_per_second); duration=12 [duration]; **verified**; AbilityDescription.
- DamageBlock / All; Ally/Single; base; 60 / 80 / 100 / 120 (damage_block_base); duration=12 [duration]; **contradicted**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_treant_7'} / 25; 4 / 7 / 10 / 13 (heal_per_second); duration=12 [duration]; area=— [aoe_radius]; **verified**; AbilityDescription.
- DamageBlock / All; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_treant_7'} / 25; 60 / 80 / 100 / 120 (damage_block_base); duration=12 [duration]; area=— [aoe_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L457) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L461) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L452) |
| heal_per_second | 4 / 7 / 10 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L465) |
| duration | 12 | Talent special_bonus_unique_treant_8: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L469) |
| aoe_radius | — | Talent special_bonus_unique_treant_7: Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L474) |
| damage_block_base | 60 / 80 / 100 / 120 | Talent special_bonus_unique_treant_13: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L480) |
| damage_block_loss | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L491) |
| damage_block_threshold | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L492) |

### Eyes In The Forest
- ID: `treant_eyes_in_the_forest` | слот 4 | has_shard_upgrade, granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7979)
- Режим: UnitTarget / Aoe; цель: — / Tree; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 30; range: 350; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Vision; —/Area; base; —; duration=360 [duration]; area=800 [vision_aoe]; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=360 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Eyes_In_The_Forest).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityManaCost | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L612) |
| AbilityCastRange | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L601) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L602) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L607) |
| AbilityChargeRestoreTime | 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L608) |
| vision_aoe | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L618) |
| hits_to_kill | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L624) |
| duration | 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L625) |

### Nature's Guise
- ID: `treant_natures_guise` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7929)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 36; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 10 (movement_bonus); **verified**; AbilityDescription.
- Invisibility; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Phase; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Nature's_Guise).
- UnobstructedMovement; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 36 | HeroLevel : Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L292) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L275) |
| grace_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L280) |
| cooldown_time | 2.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L281) |
| movement_bonus | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L286) |

### Overgrowth
- ID: `treant_overgrowth` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7971)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 110 / 100 / 90; mana: 200 / 250 / 300; range: 0; cast point: 0.5 / 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 95 (damage); duration=3 / 4 / 5 [duration]; area=800 [radius]; **verified**; AbilityDescription.
- Root; Enemy/Area; base; 3 / 4 / 5 (duration); area=800 [radius]; **verified**; AbilityDescription.
- Disarm; Enemy/Area; base; 3 / 4 / 5 (duration); area=800 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=3 / 4 / 5 [duration]; area=800 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Overgrowth).
- Strength; Caster/Single; {'kind': 'Scepter'}; — (strength_bonus); duration=— [bloom_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Scepter'}; — (movement_speed); duration=— [bloom_duration]; **verified**; AbilityDescription.
- SlowResistance; Caster/Single; {'kind': 'Scepter'}; —; duration=— [bloom_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Treant_Protector#Overgrowth).
- Phase; Caster/Single; {'kind': 'Scepter'}; —; duration=— [bloom_duration]; **untested**; AbilityDescription.
- Cleave; Enemy/Area; {'kind': 'Scepter'}; — (splash_pct); duration=— [bloom_duration]; area=— [splash_radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=800 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 100 / 90 | Scepter : Delta -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L545) |
| AbilityManaCost | 200 / 250 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L526) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L511) |
| duration | 3 / 4 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L532) |
| radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L533) |
| damage | 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L539) |
| bloom_duration | — | Scepter : Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L556) |
| strength_bonus | — % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L561) |
| splash_pct | — % | Scepter : Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L566) |
| splash_radius | — | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L571) |
| movement_speed | — | Scepter : Delta 345 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_treant.txt#L577) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
