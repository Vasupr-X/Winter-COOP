# Axe

ID: 2 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=2), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Axe). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Провокация атак превращает вражеское поведение в наступательный ресурс, добивание завершает цикл.
- **Свобода применения и контригра:** Выбирать плотность врагов и порог добивания; не концентрироваться рядом, не кормить реактивный урон.
- **Урок для кастомок:** Танк с реакцией на врага интереснее пассивного мешка здоровья.

## Исходные параметры (Valve API)
- STR 25 + 2.7; AGI 18 + 1.5; INT 18 + 1.6.
- HP 700; mana 291; атака 56–60; броня 3; MR 25; MS 315; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Durable, Disabler, Carry. Facets в API: 0.

## Таланты
- Уровень 10: +3s Culling Blade Kill Buff Bonus Duration — `special_bonus_unique_axe_culling_blade_speed_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L60)).
- Уровень 10: +8% Movement Speed per active Battle Hunger — `special_bonus_unique_axe_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L61)).
- Уровень 15: +8 Battle Hunger Damage Per Second — `special_bonus_unique_axe` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L62)).
- Уровень 15: +10 Berserker's Call Armor — `special_bonus_unique_axe_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L63)).
- Уровень 20: +15 Strength — `special_bonus_strength_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L64)).
- Уровень 20: +40 Counter Helix Damage — `special_bonus_unique_axe_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L65)).
- Уровень 25: +70 Berserker's Call AoE — `special_bonus_unique_axe_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L66)).
- Уровень 25: +150 Culling Blade Damage — `special_bonus_unique_axe_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L67)).

## Способности и дополнительные действия

### Berserker's Call
- ID: `axe_berserkers_call` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2599)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 90 / 100 / 110 / 120; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Taunt; Enemy/Area; base; 2.1 / 2.4 / 2.7 / 3 (duration); area=315 [radius]; **verified**; AbilityDescription.
- Armor; Caster/Single; base; 12 / 13 / 14 / 15 (bonus_armor); duration=2.1 / 2.4 / 2.7 / 3 [duration]; **verified**; AbilityDescription.
- TriggersAbility / axe_battle_hunger; Enemy/Area; {'kind': 'Shard'}; —; area=315 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=315 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Taunt#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L447) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L455) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L441) |
| radius | 315 | Talent special_bonus_unique_axe_2: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L461) |
| bonus_armor | 12 / 13 / 14 / 15 | Talent special_bonus_unique_axe_7: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L467) |
| duration | 2.1 / 2.4 / 2.7 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L472) |
| applies_battle_hunger | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L476) |

### Battle Hunger
- ID: `axe_battle_hunger` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2611)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20 / 15 / 10 / 5; mana: 50 / 60 / 70 / 80; range: 600 / 700 / 800 / 900; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Pure; Enemy/Single; base; 12 / 16 / 20 / 24 (damage_per_second); duration=12 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 16 / 19 / 22 / 25 (slow); duration=12 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_axe_8'} / 10; 8 (speed_bonus); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 15 / 10 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L513) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L517) |
| AbilityCastRange | 600 / 700 / 800 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L521) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L509) |
| duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L531) |
| slow | 16 / 19 / 22 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L535) |
| damage_per_second | 12 / 16 / 20 / 24 | Talent special_bonus_unique_axe: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L540) |
| speed_bonus | 0 | Talent special_bonus_unique_axe_8: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L546) |
| should_stack | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L551) |

### Counter Helix
- ID: `axe_counter_helix` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2619)
- Режим: Passive; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0.3; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 100 / 120 / 140 / 160 (damage); area=275 [radius]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Area; {'kind': 'Scepter'}; — (damage_reduction); duration=— [debuff_duration]; area=275 [radius]; **contradicted**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.3 | Scepter : Delta -0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L592) |
| damage | 100 / 120 / 140 / 160 | Talent special_bonus_unique_axe_4: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L577) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L582) |
| trigger_attacks | 7 / 6 / 5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L587) |
| debuff_duration | — | Scepter : Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L598) |
| damage_reduction | — | Scepter : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L602) |
| max_stacks | — | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L607) |
| attacks_increase_counter | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L611) |

### Culling Blade
- ID: `axe_culling_blade` | слот 4 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2630)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 80 / 75 / 70; mana: 100 / 125 / 150; range: 175; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 275 / 375 / 475 (damage); **verified**; AbilityDescription.
- Execute; Enemy/Single; base; 275 / 375 / 475 (damage); **verified**; External.
- MoveSpeed; Ally/Area; base; 25 (speed_bonus); duration=6 [speed_duration]; area=900 [speed_aoe]; **verified**; AbilityDescription.
- Armor; Ally/Area; base; 10 / 15 / 20 (armor_bonus); duration=6 [speed_duration]; area=900 [speed_aoe]; **verified**; AbilityDescription.
- CooldownReset; Caster/Single; base; —; **verified**; AbilityDescription.
- Armor; Caster/Single; base; 1 / 1.5 / 2 (armor_per_stack); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 75 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L653) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L657) |
| AbilityCastRange | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L661) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L648) |
| damage | 275 / 375 / 475 | Talent special_bonus_unique_axe_5: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L667) |
| speed_bonus | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L672) |
| armor_bonus | 10 / 15 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L677) |
| speed_duration | 6 | Talent special_bonus_unique_axe_culling_blade_speed_duration: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L678) |
| speed_aoe | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L684) |
| charge_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L689) |
| armor_per_stack | 1 / 1.5 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L690) |

### One Man Army
- ID: `axe_one_man_army` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2659)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Strength; Caster/Single; base; 50 (armor_pct_as_strength); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| armor_pct_as_strength | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L713) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L718) |
| bonus_linger_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_axe.txt#L719) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
