# Faceless Void

ID: 41 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=41), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Faceless_Void). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Временная остановка локального пространства и возврат части недавнего ущерба.
- **Свобода применения и контригра:** Учитывать союзников в Chronosphere и последовательность входа; не группироваться.
- **Урок для кастомок:** Временная геометрия может создавать кооперативные ошибки.

## Исходные параметры (Valve API)
- STR 20 + 2.6; AGI 24 + 3.3; INT 15 + 1.5.
- HP 600; mana 255; атака 58–64; броня 4; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Initiator, Disabler, Escape, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +6 Time Dilation DPS Per Cooldown — `special_bonus_unique_faceless_void_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L51)).
- Уровень 10: +0.5s Time Walk Backtrack Duration — `special_bonus_unique_faceless_void_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L52)).
- Уровень 15: +35 Time Lock Damage — `special_bonus_unique_faceless_void_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L53)).
- Уровень 15: +125 Time Walk Range — `special_bonus_unique_faceless_void_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L54)).
- Уровень 20: +80 Attack Speed during Chronosphere — `special_bonus_unique_faceless_void` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L55)).
- Уровень 20: -1s Time Walk Cooldown — `special_bonus_unique_faceless_void_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L56)).
- Уровень 25: +20% Backtrack Chance — `special_bonus_unique_faceless_void_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L57)).
- Уровень 25: +125 Chronosphere AoE — `special_bonus_unique_faceless_void_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L58)).

## Способности и дополнительные действия

### Time Walk
- ID: `faceless_void_time_walk` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4531)
- Режим: Point / Directional / RootDisables; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 16 / 11 / 6; mana: 40; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 650 / 700 / 750 / 800 (range); **verified**; AbilityDescription.
- Heal; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Time_Walk).
- Invulnerability; Caster/Single; base; —; **verified**; AbilityDescription.
- TriggersAbility / faceless_void_time_lock; Enemy/Area; {'kind': 'Scepter'}; —; area=— [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 16 / 11 / 6 | Talent special_bonus_unique_faceless_void_5: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L300) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L284) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L275) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L276) |
| speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L294) |
| range | 650 / 700 / 750 / 800 | Talent special_bonus_unique_faceless_void_8: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L295) |
| backtrack_duration | 2 | Talent special_bonus_unique_faceless_void_7: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L305) |
| dodge_chance_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L315) |
| radius | — | Scepter : Delta 325 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L316) |

### Time Dilation
- ID: `faceless_void_time_dilation` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4544)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 90; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 9 / 10 / 11 / 12 (damage_per_stack); duration=6 / 7 / 8 / 9 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 4 / 5 / 6 / 7 (slow); duration=6 / 7 / 8 / 9 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 4 / 5 / 6 / 7 (attack_slow); duration=6 / 7 / 8 / 9 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- CooldownReduction; Enemy/Area; base; 30 / 40 / 50 / 60 (cooldown_percentage); duration=6 / 7 / 8 / 9 [duration]; area=700 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 9 / 10 / 11 / 12 (self_movespeed_tooltip); duration=6 / 7 / 8 / 9 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Shard'}; 17 / 18 / 19 / 20 (self_attackspeed_tooltip); duration=6 / 7 / 8 / 9 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L457) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L458) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L456) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L465) |
| duration | 6 / 7 / 8 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L470) |
| slow | 4 / 5 / 6 / 7 % | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L471) |
| attack_slow | 4 / 5 / 6 / 7 | Shard : Delta 13 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L476) |
| cooldown_percentage | 30 / 40 / 50 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L481) |
| damage_per_stack | 9 / 10 / 11 / 12 | Talent special_bonus_unique_faceless_void_6: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L483) |
| self_movespeed_tooltip | 0 % | Shard : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L488) |
| self_attackspeed_tooltip | 0 | Shard : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L493) |
| self_buff | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L498) |

### Time Lock
- ID: `faceless_void_time_lock` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4558)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 0.5 (duration); **verified**; AbilityDescription.
- Bash; Enemy/Single; base; 12 / 16 / 20 / 24 (chance_pct); duration=0.5 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Time_Lock).
- Nuke / Magical; Enemy/Single; base; 18 / 22 / 26 / 30 (bonus_damage); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L431) |
| duration_creep | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L432) |
| chance_pct | 12 / 16 / 20 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L433) |
| bonus_damage | 18 / 22 / 26 / 30 | Talent special_bonus_unique_faceless_void_3: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L434) |
| delay | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L439) |

### Reverse Time Walk
- ID: `faceless_void_time_walk_reverse` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4539)
- Режим: NoTarget / RootDisables; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0.5; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 3000 (speed); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L387) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L391) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L382) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L383) |
| buff_duration | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L401) |
| speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L402) |

### Distortion Field
- ID: `faceless_void_distortion_field` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4592)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- NeedsKind; Ally/Area; base; 40 (attack_projectile_slow); area=1200 [friendly_hero_distance]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| attack_projectile_slow | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L340) |
| slow_distance_max | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L341) |
| friendly_hero_distance | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L346) |

### Chronosphere
- ID: `faceless_void_chronosphere` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4566)
- Режим: Aoe / Point; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 155 / 145 / 135; mana: 125 / 200 / 275; range: 500; cast point: 0.35 / 0.35 / 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 3.75 / 4.25 / 4.75 (duration); area=500 [radius]; **contradicted**; AbilityDescription.
- Stun; Ally/Area; base; 3.75 / 4.25 / 4.75 (duration); area=500 [radius]; **contradicted**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.
- Haste; Caster/Single; base; —; duration=3.75 / 4.25 / 4.75 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Chronosphere).
- Haste; Owned/Single; base; —; duration=3.75 / 4.25 / 4.75 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Chronosphere).
- Phase; Caster/Single; base; —; duration=3.75 / 4.25 / 4.75 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Chronosphere).
- Phase; Owned/Single; base; —; duration=3.75 / 4.25 / 4.75 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Chronosphere).
- TrueSight; Enemy/Area; base; —; duration=3.75 / 4.25 / 4.75 [duration]; area=500 [radius]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; duration=3.75 / 4.25 / 4.75 [duration]; area=475 [vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Faceless_Void#Chronosphere).
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_faceless_void'} / 20; 80 (bonus_attack_speed); duration=3.75 / 4.25 / 4.75 [duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=500 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 155 / 145 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L529) |
| AbilityManaCost | 125 / 200 / 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L533) |
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L523) |
| AbilityCastPoint | 0.35 / 0.35 / 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L524) |
| radius | 500 | Talent special_bonus_unique_faceless_void_2: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L543) |
| duration | 3.75 / 4.25 / 4.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L549) |
| vision_radius | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L553) |
| bonus_attack_speed | 0 | Talent special_bonus_unique_faceless_void: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_faceless_void.txt#L558) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
