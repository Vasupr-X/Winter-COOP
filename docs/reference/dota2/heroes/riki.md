# Riki

ID: 32 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=32), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Riki). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Постоянная угроза скрытого присутствия, ограниченная область и выбор точки нападения.
- **Свобода применения и контригра:** Разведка или засада; обнаружение и выход из Smoke.
- **Урок для кастомок:** Информация должна иметь доступные способы восстановления.

## Исходные параметры (Valve API)
- STR 18 + 2; AGI 26 + 2.4; INT 14 + 1.3.
- HP 560; mana 243; атака 48–52; броня 4.3333335; MR 25; MS 315; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +50 Smoke Screen Radius — `special_bonus_unique_riki_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L52)).
- Уровень 10: +10% Cloak and Dagger Movement Speed — `special_bonus_unique_riki_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L53)).
- Уровень 15: 15% of Riki's Base damage added to Tricks of the Trade — `special_bonus_unique_riki_tricks_dmg` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L54)).
- Уровень 15: -3s Smoke Screen Cooldown — `special_bonus_unique_riki_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L55)).
- Уровень 20: +0.3 Backstab Multiplier — `special_bonus_unique_riki_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L56)).
- Уровень 20: -1s Blink Strike Cooldown — `special_bonus_unique_riki_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L57)).
- Уровень 25: -4s Tricks of the Trade Cooldown — `special_bonus_unique_riki_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L58)).
- Уровень 25: +500 Blink Strike Cast Range — `special_bonus_unique_riki_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L59)).

## Способности и дополнительные действия

### Smoke Screen
- ID: `riki_smoke_screen` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3882)
- Режим: Aoe / Point; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 16 / 15 / 14 / 13; mana: 75; range: 550; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Silence; Enemy/Area; base; 4.5 / 5 / 5.5 / 6 (AbilityDuration); area=400 [radius]; **verified**; AbilityDescription.
- Blind; Enemy/Area; base; 55 / 60 / 65 / 70 (miss_rate); duration=4.5 / 5 / 5.5 / 6 [AbilityDuration]; area=400 [radius]; **verified**; AbilityDescription.
- Armor; Enemy/Area; {'kind': 'Shard'}; 5 (armor_reduction); duration=4.5 / 5 / 5.5 / 6 [AbilityDuration]; area=400 [radius]; **verified**; AbilityDescription.
- Untargetable; Enemy/Area; {'kind': 'Shard'}; —; duration=4.5 / 5 / 5.5 / 6 [AbilityDuration]; area=400 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 15 / 14 / 13 | Talent special_bonus_unique_riki_3: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L424) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L394) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L389) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L390) |
| AbilityDuration | 4.5 / 5 / 5.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L400) |
| radius | 400 | Talent special_bonus_unique_riki_7: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L405) |
| miss_rate | 55 / 60 / 65 / 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L411) |
| block_targeting | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L413) |
| armor_reduction | 0 | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L419) |

### Blink Strike
- ID: `riki_blink_strike` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3917)
- Режим: UnitTarget / RootDisables; цель: Custom / Custom; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 50 / 55 / 60 / 65; range: 600 / 700 / 800 / 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 600 / 700 / 800 / 900 (AbilityCastRange); **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 25 / 35 / 45 / 55 (bonus_damage); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (slow_pct_tooltip); duration=0.75 [slow]; **verified**; AbilityDescription.
- TriggersAbility / riki_innate_backstab; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Riki#Blink_Strike).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | Talent special_bonus_unique_riki_5: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L470) |
| AbilityManaCost | 50 / 55 / 60 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L454) |
| AbilityCastRange | 600 / 700 / 800 / 900 | Talent special_bonus_unique_riki_9: Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L459) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L450) |
| bonus_damage | 25 / 35 / 45 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L465) |
| slow | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L475) |
| slow_pct_tooltip | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L476) |

### Tricks of the Trade
- ID: `riki_tricks_of_the_trade` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3924)
- Режим: Point / Aoe / Channelled; цель: Friendly / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 65; range: 400; cast point: 0.3; channel: 2.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 25 / 50 / 75 / 100 (attack_damage); duration=2 [AbilityChannelTime]; area=425 [radius]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_riki_tricks_dmg'} / 15; — (base_attack_damage_pct); duration=2 [AbilityChannelTime]; area=425 [radius]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Riki#Tricks_of_the_Trade).
- TriggersAbility / riki_innate_backstab; Enemy/Area; base; —; area=425 [radius]; **untested**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=2 [AbilityChannelTime]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Riki#Tricks_of_the_Trade).
- Phase; Caster/Single; base; —; duration=2 [AbilityChannelTime]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Riki#Tricks_of_the_Trade).
- Disjoint; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Riki#Tricks_of_the_Trade).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Riki#Tricks_of_the_Trade).
- MoveSpeed; Ally/Single; {'kind': 'Scepter'}; — (scepter_movespeed); **untested**; AbilityDescription.
- Hidden; Caster/Single; {'kind': 'Scepter'}; —; duration=2 [AbilityChannelTime]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | Talent special_bonus_unique_riki_6: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L625) |
| AbilityManaCost | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L618) |
| AbilityCastRange | 400 | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L631) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L611) |
| AbilityChannelTime | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L612) |
| radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L637) |
| attack_count | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L643) |
| speed_per_attack | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L648) |
| interval_targets | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L650) |
| attack_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L652) |
| base_attack_damage_pct | — | Talent special_bonus_unique_riki_tricks_dmg: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L656) |
| pocket_riki_enabled | — | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L667) |
| scepter_movespeed | — % | Scepter : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L672) |
| scepter_bonus_duration | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L677) |
| scepter_bonus_attacks | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L682) |
| creep_agility_multiplier | 1 | Facet special_bonus_facet_riki_exterminator: Replace 4.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L689) |

### Backstab
- ID: `riki_innate_backstab` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3899)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 0.55 (damage_multiplier); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Riki#Backstab).
- ItemPotency; Caster/Single; base; 10 (bonus_potency); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_multiplier | 0.55 | HeroLevel : Delta 0.05; Talent special_bonus_unique_riki_1: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L532) |
| ally_multiplier | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L541) |
| backstab_angle | 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L543) |
| bonus_potency | 10 % | HeroLevel : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L545) |

### Cloak and Dagger
- ID: `riki_backstab` | слот 5 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3892)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_riki_8'} / 10; — (invis_movespeed_bonus_percent); **verified**; AbilityDescription.
- Bounty; Caster/Single; base; 100 / 200 / 300 (bonus_xp_kill); **untested**; AbilityDescription.
- Bounty; Caster/Single; base; 50 (bonus_xp_assist); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| fade_delay | 4 / 3 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L502) |
| invis_movespeed_bonus_percent | — | Talent special_bonus_unique_riki_8: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L506) |
| bonus_xp_kill | 100 / 200 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L511) |
| bonus_xp_assist | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_riki.txt#L512) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
