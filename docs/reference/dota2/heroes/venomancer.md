# Venomancer

ID: 40 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=40), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Venomancer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Отложенный урон и сеть неподвижных объектов формируют мягкое территориальное давление.
- **Свобода применения и контригра:** Выбирать маршруты и места Ward; избегать долгого контакта.
- **Урок для кастомок:** Постепенное ухудшение состояния мотивирует движение без бесконечного контроля.

## Исходные параметры (Valve API)
- STR 19 + 2.1; AGI 25 + 2.8; INT 19 + 1.9.
- HP 580; mana 303; атака 18–21; броня 4.166667; MR 25; MS 280; BAT 1.7; range 450. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Initiator, Pusher, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: -5s Venomous Gale CD — `special_bonus_unique_venomancer_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L52)).
- Уровень 10: 15% Poison Sting Health Regen Reduction — `special_bonus_unique_venomancer_poisonsting_regen_reduction` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L53)).
- Уровень 15: +75 Noxious Plague Spread Radius — `special_bonus_unique_venomancer_plague_spread` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L54)).
- Уровень 15: +10% Poison Sting Slow — `special_bonus_unique_venomancer_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L55)).
- Уровень 20: Snakebite Undispellable — `special_bonus_unique_venomancer_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L56)).
- Уровень 20: -2s Plague Ward Cooldown — `special_bonus_unique_venomancer_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L57)).
- Уровень 25: +2% Noxious Plague Max Health Damage — `special_bonus_unique_venomancer_plague_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L58)).
- Уровень 25: 2.5x Plague Ward HP/Damage — `special_bonus_unique_venomancer` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L59)).

## Способности и дополнительные действия

### Venomous Gale
- ID: `venomancer_venomous_gale` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4436)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 21 / 20 / 19 / 18; mana: 95 / 105 / 115 / 125; range: 800; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 25 / 50 / 75 / 100 (strike_damage); area=125 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 10 / 40 / 70 / 100 (tick_damage); duration=15 [duration]; area=125 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -35 / -40 / -45 / -50 (movement_slow); duration=15 [duration]; area=125 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Venomancer#Venomous_Gale).
- TriggersAbility / venomancer_plague_ward; Enemy/Area; {'kind': 'Shard'}; 2 (num_created_wards_tooltip); area=125 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 20 / 19 / 18 | Talent special_bonus_unique_venomancer_3: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L373) |
| AbilityManaCost | 95 / 105 / 115 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L319) |
| AbilityCastRange | 800 | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L325) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L312) |
| duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L331) |
| strike_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L332) |
| tick_damage | 10 / 40 / 70 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L337) |
| tick_interval | 3 / 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L342) |
| movement_slow | -35 / -40 / -45 / -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L343) |
| radius | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L344) |
| speed | 1200 | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L349) |
| create_wards | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L354) |
| shard_travel_tooltip | — % | Shard : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L359) |
| num_created_wards_tooltip | 0 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L363) |
| ward_hp_dmg_pct | 0 | Shard : Replace 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L368) |

### Snakebite
- ID: `venomancer_snakebite` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4521)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 70 / 80 / 90 / 100; range: 600 / 650 / 700 / 750; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 40 / 70 / 100 / 130 (base_damage); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 10 / 20 / 30 / 40 (tick_damage); duration=6 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L625) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L629) |
| AbilityCastRange | 600 / 650 / 700 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L620) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L621) |
| base_damage | 40 / 70 / 100 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L636) |
| tick_damage | 10 / 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L638) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L643) |
| damage_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L644) |
| undispellable | 0 | Talent special_bonus_unique_venomancer_5: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L646) |

### Plague Ward
- ID: `venomancer_plague_ward` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4463)
- Режим: Point; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 5; mana: 24 / 26 / 28 / 30; range: 850; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Controllable; Caster/Single; base; —; duration=40 [duration]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=40 [duration]; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- TriggersAbility / venomancer_poison_sting; Enemy/Single; base; 50 (poison_sting_potency); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | Talent special_bonus_unique_venomancer_8: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L467) |
| AbilityManaCost | 24 / 26 / 28 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L461) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L453) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L454) |
| gold_bounty_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L476) |
| duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L486) |
| poison_sting_potency | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L491) |
| ward_model_scale | 1 | Talent special_bonus_unique_venomancer: Multiply 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L496) |
| ward_base_damage | 16 / 24 / 32 / 40 | Talent special_bonus_unique_venomancer: Multiply 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L502) |
| ward_damage_spread | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L508) |
| ward_max_health | 150 / 250 / 350 / 450 | Talent special_bonus_unique_venomancer: Multiply 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L513) |
| ward_gold_bounty_min | 10 / 14 / 18 / 22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L519) |
| ward_gold_bounty_max | 10 / 14 / 18 / 22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L520) |
| magic_immune | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L522) |

### Poison Sting
- ID: `venomancer_poison_sting` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4448)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 8 (movement_speed); duration=4.5 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 9 (damage); duration=4.5 [duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- HealReduction; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_venomancer_poisonsting_regen_reduction'} / 10; 15 (hp_regen_reduction); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 4.5 | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L409) |
| damage | 9 | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L415) |
| movement_speed | 8 % | Talent special_bonus_unique_venomancer_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L422) |
| hp_regen_reduction | 0 | Talent special_bonus_unique_venomancer_poisonsting_regen_reduction: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L428) |

### Noxious Plague
- ID: `venomancer_noxious_plague` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4472)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 200 / 250 / 300; range: 900; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 150 / 200 / 250 (impact_damage); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 2 / 3 / 4 (damage_per_second); duration=4 [debuff_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 50 (movement_slow); duration=4 [debuff_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 150 / 200 / 250 (impact_damage); area=700 [debuff_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 150 / 200 / 250 (impact_damage); area=700 [debuff_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 2 / 3 / 4 (damage_per_second); duration=4 [debuff_duration]; area=700 [debuff_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 50 (movement_slow); duration=4 [debuff_duration]; area=700 [debuff_radius]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; {'kind': 'Scepter'}; — (mres_reduce); duration=4 [debuff_duration]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Area; {'kind': 'Scepter'}; — (mres_reduce); duration=4 [debuff_duration]; area=700 [debuff_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | Scepter : Delta -35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L557) |
| AbilityManaCost | 200 / 250 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L553) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L547) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L548) |
| debuff_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L563) |
| impact_damage | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L564) |
| damage_per_second | 2 / 3 / 4 % | Talent special_bonus_unique_venomancer_plague_damage: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L565) |
| damage_tick_rate | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L570) |
| debuff_time_transfer | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L572) |
| movement_slow | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L574) |
| debuff_radius | 700 | Talent special_bonus_unique_venomancer_plague_spread: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L576) |
| spread_count | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L583) |
| mres_reduce | — % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L588) |
| impact_damage_reduce | 100 | Scepter : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L593) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_venomancer.txt#L599) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
