# Slardar

ID: 28 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=28), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Slardar). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Информация о цели, снижение брони и преследование через позиционные особенности.
- **Свобода применения и контригра:** Выбирать отмеченную цель, использовать дистанцию и пространство; очищать метку где возможно.
- **Урок для кастомок:** Информация и уязвимость могут быть одним связанным эффектом.

## Исходные параметры (Valve API)
- STR 21 + 3.4; AGI 17 + 2.1; INT 15 + 1.5.
- HP 620; mana 255; атака 51–59; броня 4.8333335; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Initiator, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +2s Guardian Sprint Duration — `special_bonus_unique_slardar_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L51)).
- Уровень 10: +175 Health — `special_bonus_hp_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L52)).
- Уровень 15: -1.5s Slithereen Crush Cooldown — `special_bonus_unique_slardar_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L53)).
- Уровень 15: -3 Corrosive Haze Armor — `special_bonus_unique_slardar_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L54)).
- Уровень 20: +125 Slithereen Crush Damage — `special_bonus_unique_slardar` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L55)).
- Уровень 20: +16% Seaborn Sentinel Bonus Attack Damage — `special_bonus_unique_slardar_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L56)).
- Уровень 25: +200 Bash of the Deep Damage — `special_bonus_unique_slardar_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L57)).
- Уровень 25: Corrosive Haze Undispellable — `special_bonus_unique_slardar_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L58)).

## Способности и дополнительные действия

### Guardian Sprint
- ID: `slardar_sprint` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4259)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 33 / 28 / 23 / 18; mana: 25; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 10 / 18 / 26 / 34 (bonus_speed); duration=10 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=10 [duration]; **verified**; AbilityDescription.
- SlowResistance; Caster/Single; base; 100 (slow_resistance_tooltip); duration=10 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 33 / 28 / 23 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L304) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L297) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L292) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L293) |
| bonus_speed | 10 / 18 / 26 / 34 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L309) |
| duration | 10 | Talent special_bonus_unique_slardar_7: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L310) |
| speed_burst_max_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L316) |
| slow_resistance_tooltip | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L317) |

### Slithereen Crush
- ID: `slardar_slithereen_crush` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4266)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 8.5 / 8 / 7.5 / 7; mana: 100; range: 0; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 60 / 140 / 220 / 300 (crush_damage); area=325 [crush_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 (stun_duration); area=325 [crush_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -20 / -25 / -30 / -35 (crush_extra_slow); duration=3 / 4 / 5 / 6 [crush_extra_slow_duration]; area=325 [crush_radius]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -20 / -25 / -30 / -35 (crush_attack_slow_tooltip); duration=3 / 4 / 5 / 6 [crush_extra_slow_duration]; area=325 [crush_radius]; **contradicted**; AbilityDescription.
- TriggersAbility / slardar_seaborn_sentinel; Caster/Single; base; 7 (puddle_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Slardar#Slithereen_Crush).
- TriggersAbility / slardar_amplify_damage; Enemy/Area; {'kind': 'Shard'}; — (shard_amp_duration); area=325 [crush_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=325 [crush_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8.5 / 8 / 7.5 / 7 | Talent special_bonus_unique_slardar_4: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L423) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L372) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L367) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L368) |
| crush_radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L383) |
| crush_extra_slow | -20 / -25 / -30 / -35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L388) |
| crush_attack_slow_tooltip | -20 / -25 / -30 / -35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L392) |
| crush_extra_slow_duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L393) |
| stun_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L394) |
| puddle_duration | 7 | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L398) |
| puddle_radius | 325 | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L403) |
| crush_damage | 60 / 140 / 220 / 300 | Talent special_bonus_unique_slardar: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L409) |
| shard_amp_duration | — | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L414) |

### Bash of the Deep
- ID: `slardar_bash` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4280)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Bash; Enemy/Single; base; —; duration=1 [duration]; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Slardar#Bash_of_the_Deep).
- Nuke / Physical; Enemy/Single; base; 35 / 90 / 145 / 200 (bonus_damage); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage | 35 / 90 / 145 / 200 | Talent special_bonus_unique_slardar_2: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L454) |
| duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L459) |
| attack_count | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L460) |

### Seaborn Sentinel
- ID: `slardar_seaborn_sentinel` | слот 4 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4250)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 18 (river_speed); **untested**; AbilityDescription.
- HealthRegen; Caster/Single; base; 1.75 (puddle_regen); **untested**; AbilityDescription.
- Armor; Caster/Single; base; 1.8 (puddle_armor); **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 11.4 (river_damage_pct); **untested**; AbilityDescription.
- StatusResistance; Caster/Single; {'kind': 'Scepter'}; — (puddle_status_resistance); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| river_speed | 18 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L251) |
| puddle_regen | 1.75 | HeroLevel : Delta 0.25; Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L252) |
| puddle_armor | 1.8 | HeroLevel : Delta 0.2; Scepter : Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L258) |
| puddle_status_resistance | — % | Scepter : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L264) |
| river_damage_pct | 11.4 % | HeroLevel : Delta 0.6; Talent special_bonus_unique_slardar_6: Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L268) |
| scepter_puddle_radius_tooltip | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L274) |
| scepter_puddle_duration_increase_tooltip | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L275) |

### Corrosive Haze
- ID: `slardar_amplify_damage` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4287)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 5; mana: 25; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Enemy/Single; base; -8 / -14 / -20 (armor_reduction); duration=18 [duration]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=18 [duration]; **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=18 [duration]; **verified**; AbilityDescription.
- TriggersAbility / slardar_seaborn_sentinel; Caster/Single; base; 7 (puddle_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Slardar#Corrosive_Haze).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L493) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L497) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L487) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L488) |
| armor_reduction | -8 / -14 / -20 | Talent special_bonus_unique_slardar_5: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L506) |
| duration | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L511) |
| undispellable | 0 | Talent special_bonus_unique_slardar_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L515) |
| puddle_radius | 100 | Scepter : Multiply 1.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L520) |
| puddle_duration | 7 | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slardar.txt#L526) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
