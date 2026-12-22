# Disruptor

ID: 87 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=87), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Disruptor). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Возвращение врага в прошлую позицию и запирание зоны наказывают неправильный маршрут.
- **Свобода применения и контригра:** Предсказывать Glimpse и ставить контроль там, где цель окажется; учитывать историю движения.
- **Урок для кастомок:** Память позиции — самостоятельная игровая механика.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 15 + 1.4; INT 21 + 2.9.
- HP 620; mana 327; атака 47–57; броня 2.5; MR 25; MS 300; BAT 1.7; range 625. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +20 Movement Speed — `special_bonus_movement_speed_20` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L49)).
- Уровень 10: +15 Thunder Strike Damage per Strike — `special_bonus_unique_disruptor_consecutive_strike_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L50)).
- Уровень 15: +15%/300 Glimpse Distance To Damage/Max — `special_bonus_unique_disruptor_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L51)).
- Уровень 15: +60 Static Storm Max DPS — `special_bonus_unique_disruptor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L52)).
- Уровень 20: +1s Kinetic Field Duration — `special_bonus_unique_disruptor_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L53)).
- Уровень 20: +75 Static Storm Radius — `special_bonus_unique_disruptor_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L54)).
- Уровень 25: 2 Glimpse Charges — `special_bonus_unique_disruptor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L55)).
- Уровень 25: +6 Thunder Strike Strikes — `special_bonus_unique_disruptor_thunder_strike_strikes` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L56)).

## Способности и дополнительные действия

### Thunder Strike
- ID: `disruptor_thunder_strike` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8468)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18 / 15 / 12 / 9; mana: 115 / 120 / 125 / 130; range: 800; cast point: 0.05 / 0.05 / 0.05 / 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 30 / 60 / 90 / 120 (strike_damage); area=260 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (slow_amount); duration=0.3 [slow_duration]; area=260 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 100 (slow_amount); duration=0.3 [slow_duration]; area=260 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 15 / 12 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L282) |
| AbilityManaCost | 115 / 120 / 125 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L286) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L292) |
| AbilityCastPoint | 0.05 / 0.05 / 0.05 / 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L278) |
| radius | 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L296) |
| strikes | 4 | Talent special_bonus_unique_disruptor_thunder_strike_strikes: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L302) |
| strike_interval | 2 | Talent special_bonus_unique_disruptor_thunder_strike_strikes: Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L308) |
| strike_damage | 30 / 60 / 90 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L313) |
| strike_damage_bonus | 0 | Talent special_bonus_unique_disruptor_consecutive_strike_damage: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L314) |
| slow_duration | 0.3 | Facet special_bonus_facet_disruptor_thunderstorm: Multiply 1.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L319) |
| slow_amount | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L324) |
| shard_ground_delay | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L325) |

### Glimpse
- ID: `disruptor_glimpse` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8477)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 22 / 20 / 18; mana: 70 / 85 / 100 / 115; range: 600 / 1000 / 1400 / 1800; cast point: 0.05 / 0.05 / 0.05 / 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reposition; Enemy/Single; base; —; **verified**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 100 / 160 / 220 / 280 (max_damage); **contradicted**; AbilityDescription.
- Silence; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Glimpse).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Glimpse).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 22 / 20 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L373) |
| AbilityManaCost | 70 / 85 / 100 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L360) |
| AbilityCastRange | 600 / 1000 / 1400 / 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L364) |
| AbilityCastPoint | 0.05 / 0.05 / 0.05 / 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L353) |
| AbilityCharges | 0 | Talent special_bonus_unique_disruptor_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L389) |
| backtrack_time | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L370) |
| cast_range | 600 / 1000 / 1400 / 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L371) |
| min_damage | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L377) |
| max_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_disruptor_9: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L378) |
| damage_to_distance_pct | 20 / 25 / 30 / 35 % | Talent special_bonus_unique_disruptor_9: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L383) |

### Kinetic Field
- ID: `disruptor_kinetic_field` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8494)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 70; range: 900; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Wall; Enemy/Area; base; —; duration=2.6 / 3.2 / 3.8 / 4.4 [duration]; area=350 [radius]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=350 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Kinetic_Field).
- Interrupt; Enemy/Area; base; —; area=350 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Leash#Sources).
- TriggersAbility / disruptor_electromagnetic_repulsion; Enemy/—; {'kind': 'Shard'}; 50 (strike_knockback_pct_tooltip_only); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L434) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L424) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L428) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L419) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L439) |
| formation_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L444) |
| duration | 2.6 / 3.2 / 3.8 / 4.4 | Talent special_bonus_unique_disruptor_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L445) |
| wall_thickness | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L455) |
| tick_rate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L460) |
| strike_on_touch | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L466) |
| strike_knockback_pct_tooltip_only | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L471) |

### Kinetic Fence
- ID: `disruptor_kinetic_fence` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8511)
- Режим: Point / VectorTargeting; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12; mana: 50; range: 1200; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Wall; Enemy/Area; base; —; duration=4.4 [duration]; area=350 [radius]; **untested**; AbilityDescription.
- TriggersAbility / disruptor_electromagnetic_repulsion; Enemy/—; {'kind': 'Shard'}; 50 (strike_knockback_pct_tooltip_only); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L521) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L502) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L508) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L497) |
| wall_width | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L512) |
| wall_thickness | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L517) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L526) |
| formation_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L531) |
| duration | 4.4 | Talent special_bonus_unique_disruptor_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L532) |
| tick_rate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L545) |
| strike_on_touch | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L551) |
| strike_knockback_pct_tooltip_only | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L556) |

### Electromagnetic Repulsion
- ID: `disruptor_electromagnetic_repulsion` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8518)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 5; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Knockback; Enemy/Area; base; 400 (effect_radius); duration=0.2 [knockback_duration]; area=400 [effect_radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 1.5 (damage_per_int); area=400 [effect_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Electromagnetic_Repulsion).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Electromagnetic_Repulsion).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L638) |
| damage_threshold | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L648) |
| effect_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L649) |
| knockback_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L654) |
| damage_reset_interval | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L655) |
| damage_per_int | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L657) |
| shard_touch_interval | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L658) |
| shard_touch_knockback_pct | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L659) |

### Static Storm
- ID: `disruptor_static_storm` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8502)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 100 / 85 / 70; mana: 125 / 175 / 225; range: 800; cast point: 0.05; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 200 / 275 / 350 (damage_max); duration=6 [duration]; area=550 [radius]; **contradicted**; AbilityDescription.
- Silence; Enemy/Area; base; 6 (duration); area=550 [radius]; **verified**; AbilityDescription.
- Mute; Enemy/Area; {'kind': 'Scepter'}; 6 (duration); area=550 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=6 [duration]; area=550 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Disruptor#Static_Storm).
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=550 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 85 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L590) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L594) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L598) |
| AbilityCastPoint | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L586) |
| radius | 550 | Talent special_bonus_unique_disruptor_8: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L604) |
| pulses | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L610) |
| damage_max | 200 / 275 / 350 | Talent special_bonus_unique_disruptor: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L614) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_disruptor.txt#L619) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
