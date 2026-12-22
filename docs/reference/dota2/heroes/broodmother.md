# Broodmother

ID: 61 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=61), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Broodmother). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Локальная инфраструктура паутины и потомства формирует собственную территорию.
- **Свобода применения и контригра:** Расширять сеть или концентрировать ресурсы; массовое поражение пауков, вытеснение из зоны.
- **Урок для кастомок:** Связность территории может быть важнее абсолютного урона.

## Исходные параметры (Valve API)
- STR 18 + 2.9; AGI 20 + 3.4; INT 18 + 2.
- HP 560; mana 291; атака 47–53; броня 2.3333335; MR 25; MS 285; BAT 1.7; range 175. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +80 Spawn Spiderlings Damage — `special_bonus_unique_broodmother_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L54)).
- Уровень 10: +20% Insatiable Hunger Lifesteal — `special_bonus_unique_broodmother_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L55)).
- Уровень 15: +5 Incapacitating Bite Attack Bonus — `special_bonus_unique_broodmother_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L56)).
- Уровень 15: +15% Incapacitating Bite Slow/Miss Chance — `special_bonus_unique_broodmother_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L57)).
- Уровень 20: -6s Spin Web Charge Restore Time — `special_bonus_unique_broodmother_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L58)).
- Уровень 20: +350 Spiderlings Health — `special_bonus_unique_broodmother_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L59)).
- Уровень 25: -0.15s BAT during Insatiable Hunger — `special_bonus_unique_broodmother_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L60)).
- Уровень 25: +7% Spin Web Move Speed and Ignore Speed Limit — `special_bonus_unique_broodmother_web_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L61)).

## Способности и дополнительные действия

### Insatiable Hunger
- ID: `broodmother_insatiable_hunger` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5648)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 45 / 40 / 35 / 30; mana: 70; range: 0; cast point: 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 40 / 50 / 60 / 70 (bonus_damage); duration=8 / 10 / 12 / 14 [duration]; **contradicted**; AbilityDescription.
- AttackDamage; Owned/Area; base; 40 / 50 / 60 / 70 (bonus_damage); duration=8 / 10 / 12 / 14 [duration]; area=1200 [aura_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Insatiable_Hunger).
- Lifesteal; Caster/Single; base; 40 / 60 / 80 / 100 (lifesteal_pct); duration=8 / 10 / 12 / 14 [duration]; **verified**; AbilityDescription.
- Lifesteal; Owned/Area; base; 40 / 60 / 80 / 100 (lifesteal_pct); duration=8 / 10 / 12 / 14 [duration]; area=1200 [aura_radius]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Shard'}; 4 (shard_damage_per_tick); duration=8 / 10 / 12 / 14 [duration]; **contradicted**; ClientTest.
- AttackDamage; Owned/Area; {'kind': 'Shard'}; 4 (shard_damage_per_tick); duration=8 / 10 / 12 / 14 [duration]; area=1200 [aura_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Insatiable_Hunger).
- BaseAttackTime; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_broodmother_1'} / 25; 0.15 (bat_bonus); duration=8 / 10 / 12 / 14 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 / 40 / 35 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L608) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L609) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L605) |
| bonus_damage | 40 / 50 / 60 / 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L615) |
| lifesteal_pct | 40 / 60 / 80 / 100 % | Talent special_bonus_unique_broodmother_6: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L620) |
| duration | 8 / 10 / 12 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L625) |
| bat_bonus | 0 | Talent special_bonus_unique_broodmother_1: Delta 0.15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L629) |
| shard_damage_per_tick | 0 % | Shard : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L634) |
| shard_damage_tick_interval | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L639) |
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L643) |

### Spin Web
- ID: `broodmother_spin_web` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5617)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 40; range: 1200; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 10 / 20 / 30 / 40 (bonus_movespeed); **verified**; AbilityDescription.
- MoveSpeed; Owned/Area; base; 10 / 20 / 30 / 40 (bonus_movespeed); area=1200 [radius]; **verified**; AbilityDescription.
- TurnRate; Caster/Single; base; 0.2 (bonus_turn_rate); **contradicted**; AbilityDescription.
- TurnRate; Owned/Area; base; 0.2 (bonus_turn_rate); area=1200 [radius]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spin_Web).
- Phase; Owned/Area; base; —; area=1200 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spin_Web).
- UnobstructedMovement; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spin_Web).
- UnobstructedMovement; Owned/Area; base; —; area=1200 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spin_Web).
- NeedsKind; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_broodmother_web_speed'} / 25; 1 (break_move_cap); **untested**; AbilityDescription.
- NeedsKind; Owned/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_broodmother_web_speed'} / 25; 1 (break_move_cap); area=1200 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L400) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L401) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L398) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L399) |
| AbilityCharges | 3 / 5 / 7 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L402) |
| AbilityChargeRestoreTime | 27 | Talent special_bonus_unique_broodmother_5: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L427) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L409) |
| count | 3 / 5 / 7 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L414) |
| bonus_movespeed | 10 / 20 / 30 / 40 % | Talent special_bonus_unique_broodmother_web_speed: Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L422) |
| bonus_turn_rate | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L433) |
| break_move_cap | 0 | Talent special_bonus_unique_broodmother_web_speed: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L439) |

### Incapacitating Bite
- ID: `broodmother_incapacitating_bite` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5640)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blind; Enemy/Single; base; 30 / 40 / 50 / 60 (miss_chance); duration=2 / 2 / 2 / 2 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -15 / -20 / -25 / -30 (bonus_movespeed); duration=2 / 2 / 2 / 2 [duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 3 / 6 / 9 / 12 (attack_damage); duration=2 / 2 / 2 / 2 [duration]; **contradicted**; AbilityDescription.
- AttackDamage; Owned/Single; base; 3 / 6 / 9 / 12 (attack_damage); duration=2 / 2 / 2 / 2 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Incapacitating_Bite).
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| miss_chance | 30 / 40 / 50 / 60 % | Talent special_bonus_unique_broodmother_4: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L570) |
| bonus_movespeed | -15 / -20 / -25 / -30 % | Talent special_bonus_unique_broodmother_4: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L575) |
| duration | 2 / 2 / 2 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L580) |
| attack_damage | 3 / 6 / 9 / 12 | Talent special_bonus_unique_broodmother_2: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L581) |

### Spinner's Snare
- ID: `broodmother_sticky_snare` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5610)
- Режим: Point / VectorTargeting / Channelled; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 70; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Single; base; 3 (root_duration); **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 100 (damage_per_second); **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spinner's_Snare).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L684) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L673) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L674) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L679) |
| AbilityChargeRestoreTime | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L680) |
| formation_delay | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L690) |
| root_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L691) |
| damage_per_second | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L692) |
| count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L697) |
| width | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L698) |

### Spider's Milk
- ID: `broodmother_spiders_milk` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5654)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 2.9 (kill_heal_heroes); duration=3 [kill_heal_duration]; **contradicted**; AbilityDescription.
- HealthRegen; Owned/Area; base; 2.9 (kill_heal_heroes); duration=3 [kill_heal_duration]; area=900 [kill_heal_aoe]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Broodmother#Spider's_Milk).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| kill_heal_heroes | 2.9 % | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L462) |
| kill_creeps_penalty | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L468) |
| kill_heal_aoe | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L469) |
| kill_heal_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L474) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L475) |

### Spawn Spiderlings
- ID: `broodmother_spawn_spiderlings` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5598)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9 / 8 / 7; mana: 100 / 125 / 150; range: 900; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 220 / 320 / 420 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 25 / 35 / 45 (movement_speed); duration=4 [slow_duration]; **verified**; AbilityDescription.
- Summon / Controllable; Caster/Single; base; 4 / 5 / 6 (count); duration=40 [spiderling_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; —; **verified**; External.
- Summon / Controllable; Caster/Single; base; —; **contradicted**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 8 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L287) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L288) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L285) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L286) |
| buff_duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L298) |
| spiderling_duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L299) |
| damage | 220 / 320 / 420 | Talent special_bonus_unique_broodmother_3: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L300) |
| damage_bonus | 0 / 6 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L305) |
| hp_bonus | 0 | Talent special_bonus_unique_broodmother_7: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L306) |
| count | 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L311) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L315) |
| tooltip_spiderling_hp | 325 | Talent special_bonus_unique_broodmother_7: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L316) |
| tooltip_spiderling_damage | 18.5 / 24.5 / 30.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L321) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L327) |
| movement_speed | 25 / 35 / 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_broodmother.txt#L331) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
