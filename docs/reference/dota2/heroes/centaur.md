# Centaur Warrunner

ID: 96 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=96), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Centaur_Warrunner). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Собственное тело и прочность становятся инструментом инициации, а Stampede — командного движения.
- **Свобода применения и контригра:** Оценить цену Double Edge и момент общего перемещения; не стоять плотной группой.
- **Урок для кастомок:** Командная мобильность создаёт роль, отличную от обычного танка.

## Исходные параметры (Valve API)
- STR 28 + 4.3; AGI 15 + 1; INT 15 + 1.6.
- HP 760; mana 255; атака 62–64; броня 0.5; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Durable, Initiator, Disabler, Nuker, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +4.5 Health Regen — `special_bonus_hp_regen_4_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L53)).
- Уровень 10: +15 Movement Speed — `special_bonus_movement_speed_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L54)).
- Уровень 15: +10 Strength — `special_bonus_strength_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L55)).
- Уровень 15: +25% Double Edge Strength Damage — `special_bonus_unique_centaur_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L56)).
- Уровень 20: +45 Retaliate Damage — `special_bonus_unique_centaur_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L57)).
- Уровень 20: -30s Stampede Cooldown — `special_bonus_unique_centaur_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L58)).
- Уровень 25: Gains Retaliate Aura — `special_bonus_unique_centaur_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L59)).
- Уровень 25: +1s Hoof Stomp Duration — `special_bonus_unique_centaur_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L60)).

## Способности и дополнительные действия

### Hoof Stomp
- ID: `centaur_hoof_stomp` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9165)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 100 / 110 / 120 / 130; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 70 / 140 / 210 / 280 (stomp_damage); area=325 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.6 / 1.8 / 2 / 2.2 (stun_duration); area=325 [radius]; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; 0.5 (windup_time); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=325 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L298) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L299) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L297) |
| radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L305) |
| stomp_damage | 70 / 140 / 210 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L310) |
| stun_duration | 1.6 / 1.8 / 2 / 2.2 | Talent special_bonus_unique_centaur_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L315) |
| windup_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L320) |

### Double Edge
- ID: `centaur_double_edge` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9172)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 3.5; mana: 0 / 0 / 0 / 0; range: 175 / 175 / 175 / 175; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 120 / 190 / 260 / 330 (edge_damage); area=220 [radius]; **contradicted**; AbilityDescription.
- HealthCost / Magical; Caster/Single; base; 120 / 190 / 260 / 330 (edge_damage); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 85 / 110 / 135 (strength_damage); area=220 [radius]; **untested**; AbilityDescription.
- HealthCost / Magical; Caster/Single; base; 60 / 85 / 110 / 135 (strength_damage); **untested**; [Liquipedia](https://liquipedia.net/dota2/Centaur_Warrunner#Double_Edge).
- Strength; Caster/Single; {'kind': 'Shard'}; — (shard_str_pct); duration=— [shard_str_duration]; **verified**; AbilityDescription.
- Stackable / Max:shard_max_stacks; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; — (shard_movement_slow); duration=— [shard_movement_slow_duration]; area=220 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L344) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L349) |
| AbilityCastRange | 175 / 175 / 175 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L345) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L346) |
| edge_damage | 120 / 190 / 260 / 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L355) |
| strength_damage | 60 / 85 / 110 / 135 % | Talent special_bonus_unique_centaur_4: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L360) |
| radius | 220 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L365) |
| shard_str_pct | — % | Shard : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L370) |
| shard_str_duration | — | Shard : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L374) |
| shard_max_stacks | — | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L378) |
| shard_movement_slow | — % | Shard : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L382) |
| shard_movement_slow_duration | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L386) |

### Retaliate
- ID: `centaur_return` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9183)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReflection; Enemy/Single; base; 15 / 25 / 35 / 45 (return_damage); **contradicted**; AbilityDescription.
- DamageReflection; Enemy/Single; base; 14 / 21 / 28 / 35 (return_damage_str); **contradicted**; AbilityDescription.
- DamageReflection; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_centaur_1'} / 25; 15 / 25 / 35 / 45 (return_damage); area=1200 [aura_radius]; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| return_damage | 15 / 25 / 35 / 45 | Talent special_bonus_unique_centaur_3: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L414) |
| return_damage_str | 14 / 21 / 28 / 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L420) |
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L421) |
| aura_enabled | — | Talent special_bonus_unique_centaur_1: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L426) |

### Work Horse
- ID: `centaur_work_horse` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9200)
- Режим: NoTarget; цель: Friendly / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 35; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / centaur_stampede; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L522) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L525) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L531) |
| melee_attack_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L532) |
| air_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L533) |
| air_height | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L534) |
| break_distance | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L535) |

### Hitch A Ride
- ID: `centaur_mount` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9206)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invulnerability; Ally/Single; {'kind': 'While', 'ability': 'centaur_work_horse', 'ability_name': 'Work Horse'}; —; duration=8 [duration]; **untested**; AbilityDescription.
- Reposition; Ally/Single; {'kind': 'While', 'ability': 'centaur_work_horse', 'ability_name': 'Work Horse'}; —; **untested**; AbilityDescription.
- Root; Ally/Single; {'kind': 'While', 'ability': 'centaur_work_horse', 'ability_name': 'Work Horse'}; 8 (duration); **untested**; AbilityDescription.
- Phase; Ally/Single; {'kind': 'While', 'ability': 'centaur_work_horse', 'ability_name': 'Work Horse'}; —; duration=8 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Centaur_Warrunner#Hitch_A_Ride).
- AttackRange; Ally/Single; {'kind': 'While', 'ability': 'centaur_work_horse', 'ability_name': 'Work Horse'}; 200 (melee_attack_range); duration=8 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L584) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L588) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L585) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L594) |
| melee_attack_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L595) |
| air_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L596) |
| air_height | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L597) |
| break_distance | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L598) |

### Stampede
- ID: `centaur_stampede` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9192)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: AlliesYesEnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 100 / 95 / 90; mana: 150 / 200 / 250; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Haste; Ally/Global; base; —; duration=3.5 / 4 / 4.5 [duration]; **contradicted**; AbilityDescription.
- Phase; Ally/Global; base; —; duration=3.5 / 4 / 4.5 [duration]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 2 / 2.25 / 2.5 (strength_damage); area=105 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (slow_movement_speed); duration=3 [slow_duration]; area=105 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 95 / 90 | Talent special_bonus_unique_centaur_5: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L489) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L457) |
| duration | 3.5 / 4 / 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L467) |
| scepter_bonus_duration | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L471) |
| strength_damage | 2 / 2.25 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L476) |
| slow_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L481) |
| radius | 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L482) |
| slow_movement_speed | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L487) |

### Horsepower
- ID: `centaur_horsepower` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9215)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 40 (strength_to_movement_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| strength_to_movement_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_centaur.txt#L553) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
