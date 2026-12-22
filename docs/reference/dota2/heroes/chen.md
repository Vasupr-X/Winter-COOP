# Chen

ID: 66 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=66), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Chen). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Нейтральные существа — модульный набор способностей поверх героя.
- **Свобода применения и контригра:** Выбирать состав армии, сохранять ценных крипов и координировать лечение; лишать доступа к крипам.
- **Урок для кастомок:** Окружение само становится библиотекой инструментов; автономность требует правил возврата.

## Исходные параметры (Valve API)
- STR 23 + 2.2; AGI 15 + 2.1; INT 19 + 3.2.
- HP 660; mana 303; атака 48–58; броня 1.5; MR 25; MS 305; BAT 1.7; range 650. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +75 Penitence Damage — `special_bonus_unique_chen_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L40)).
- Уровень 10: Anointed Zealot gains +25% Health/Damage — `special_bonus_unique_chen_zealot` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L41)).
- Уровень 15: +12% Zealot Controlled Unit Damage/Spell Amp — `special_bonus_unique_chen_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L42)).
- Уровень 15: +15% Penitence Slow — `special_bonus_unique_chen_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L43)).
- Уровень 20: +15% Divine Favor Heal Amplification — `special_bonus_unique_chen_divine_favor_healing` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L44)).
- Уровень 20: +1300 Zealot Controlled Unit Minimum Health — `special_bonus_unique_chen_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L45)).
- Уровень 25: Hand of God applies a Strong Dispel — `special_bonus_unique_chen_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L46)).
- Уровень 25: Hand of God Fully Heals Chen and His Creeps — `special_bonus_unique_chen_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L47)).

## Способности и дополнительные действия

### Penitence
- ID: `chen_penitence` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6029)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 80 / 90 / 100 / 110; range: 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 60 / 120 / 180 / 240 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -12 / -18 / -24 / -30 (bonus_movement_speed); duration=5 / 6 / 7 / 8 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Ally/Single; base; 20 / 40 / 60 / 80 (bonus_attack_speed); duration=5 / 6 / 7 / 8 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L297) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L301) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L296) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L292) |
| duration | 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L307) |
| speed | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L308) |
| bonus_movement_speed | -12 / -18 / -24 / -30 % | Talent special_bonus_unique_chen_8: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L309) |
| bonus_attack_speed | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L314) |
| damage | 60 / 120 / 180 / 240 | Talent special_bonus_unique_chen_11: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L315) |

### Holy Persuasion
- ID: `chen_holy_persuasion` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6045)
- Режим: UnitTarget; цель: Both / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 15; mana: 110 / 130 / 150 / 170; range: 600; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Conversion; Enemy/Single; base; 1 / 2 / 3 / 4 (max_units); **verified**; AbilityDescription.
- Bounty; Caster/Single; base; 25 / 50 / 75 / 100 (gold_pct); **untested**; AbilityDescription.
- Heal; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chen#Holy_Persuasion).
- ManaRestore; Owned/Single; base; —; **untested**; AbilityDescription.
- Dispel / Basic; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chen#Holy_Persuasion).
- Teleport; Owned/Single; base; —; duration=6 / 5 / 4 / 3 [teleport_delay]; **untested**; AbilityDescription.
- Conversion; Enemy/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- AbilityLevel; Owned/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L479) |
| AbilityManaCost | 110 / 130 / 150 / 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L483) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L478) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L474) |
| max_units | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L489) |
| level_req | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L490) |
| gold_pct | 25 / 50 / 75 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L491) |
| creep_ability_level | 0 | Shard : Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L496) |
| unsummon_time | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L502) |
| unsummon_cooldown_reduction | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L503) |
| teleport_delay | 6 / 5 / 4 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L504) |

### Divine Favor
- ID: `chen_divine_favor` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6037)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 75; range: 1200; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Ally/Area; base; 1.5 / 3 / 4.5 / 6 (heal_rate); area=1200 [aura_radius]; **contradicted**; AbilityDescription.
- Armor; Ally/Single; base; 5 / 10 / 15 / 20 (bonus_armor); duration=6 [duration]; **verified**; AbilityDescription.
- HealAmplification; Ally/Single; base; 5 / 10 / 15 / 20 (heal_amp); duration=6 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L394) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L395) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L409) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L393) |
| heal_rate | 1.5 / 3 / 4.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L403) |
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L404) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L410) |
| bonus_armor | 5 / 10 / 15 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L412) |
| heal_amp | 5 / 10 / 15 / 20 % | Talent special_bonus_unique_chen_divine_favor_healing: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L413) |
| creep_bonus | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L418) |

### Zealot
- ID: `chen_zealot` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6084)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 60; mana: 0; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MaxHealth; Owned/Single; base; 400 (health_min); **untested**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 5 (movement_speed_bonus); **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; 5 (damage_bonus); **untested**; AbilityDescription.
- SpellAmplification; Owned/Single; base; 5 (damage_bonus); **untested**; AbilityDescription.
- Summon / Controllable; Caster/Single; base; 1 (zealots); **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; — (damage); **untested**; AbilityDescription.
- MaxHealth; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_chen_zealot'} / 10; 25 (bonus_hp); **untested**; AbilityDescription.
- NeedsKind; Owned/Single; base; —; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; —; **untested**; External.
- Heal; Ally/Single; base; —; **untested**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | HeroLevel : Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L665) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L660) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L658) |
| zealots | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L664) |
| health_min | 400 | HeroLevel : Delta 50; Talent special_bonus_unique_chen_4: Delta 1300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L671) |
| movement_speed_bonus | 5 | HeroLevel : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L677) |
| damage_bonus | 5 % | HeroLevel : Delta 2; Talent special_bonus_unique_chen_5: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L682) |
| damage | — | HeroLevel : Delta 2; Talent special_bonus_unique_chen_zealot: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L688) |
| bonus_hp | 0 | Talent special_bonus_unique_chen_zealot: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L693) |

### Hand of God
- ID: `chen_hand_of_god` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6060)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 150 / 130 / 110; mana: 200 / 300 / 400; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Global; base; 200 / 300 / 400 (heal_amount); **verified**; AbilityDescription.
- HealthRegen; Ally/Global; base; 20 / 30 / 40 (heal_per_second); duration=10 [hot_duration]; **contradicted**; AbilityDescription.
- Dispel / Strong; Ally/Global; {'kind': 'Talent', 'name': 'special_bonus_unique_chen_12'} / 25; —; **verified**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_chen_2'} / 25; —; **verified**; AbilityDescription.
- Heal; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_chen_2'} / 25; —; **verified**; AbilityDescription.
- DebuffImmunity; Ally/Area; {'kind': 'Scepter'}; —; duration=6 [AbilityChannelTime]; area=800 [debuff_immune_radius]; **verified**; AbilityDescription.
- MagicResistance; Ally/Area; {'kind': 'Scepter'}; — (debuff_immune_resist); duration=6 [AbilityChannelTime]; area=800 [debuff_immune_radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; {'kind': 'Scepter'}; —; duration=6 [AbilityChannelTime]; area=800 [debuff_immune_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 150 / 130 / 110 | Scepter : Delta -40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L594) |
| AbilityManaCost | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L588) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L578) |
| AbilityChannelTime | — | Scepter : Replace 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L622) |
| heal_amount | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L600) |
| hot_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L604) |
| heal_per_second | 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L605) |
| ancient_creeps_scepter | — | Shard : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L609) |
| does_purge | — | Talent special_bonus_unique_chen_12: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L613) |
| full_heal_on_chen_and_creeps | — | Talent special_bonus_unique_chen_2: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L617) |
| debuff_immune_radius | — | Scepter : Replace 800 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L627) |
| debuff_immune_resist | — % | Scepter : Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L633) |
| nearby_hot_boost | — % | Scepter : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chen.txt#L638) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
