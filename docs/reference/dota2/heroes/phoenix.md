# Phoenix

ID: 110 • Strength • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=110), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Phoenix). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Самоповреждение и уязвимое яйцо превращают возрождение в командную задачу.
- **Свобода применения и контригра:** Выбирать место Supernova и здоровье для инструментов; атаки по яйцу или отход.
- **Урок для кастомок:** Альтернативное условие уничтожения босса создаёт совместную ответственность.

## Исходные параметры (Valve API)
- STR 23 + 3.3; AGI 12 + 1.5; INT 16 + 1.8.
- HP 660; mana 267; атака 44–54; броня 1; MR 25; MS 280; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Initiator, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +25% Icarus Dive Slow — `special_bonus_unique_phoenix_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L47)).
- Уровень 10: +1% Dying Light Missing Health as Damage — `special_bonus_unique_phoenix_dying_light_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L48)).
- Уровень 15: +20 Fire Spirits Damage Per Second — `special_bonus_unique_phoenix_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L49)).
- Уровень 15: +25 Health Regen — `special_bonus_hp_regen_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L50)).
- Уровень 20: +1.25% Max Health Sun Ray Damage — `special_bonus_unique_phoenix_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L51)).
- Уровень 20: +0.6s Supernova Stun Duration — `special_bonus_unique_phoenix_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L52)).
- Уровень 25: +2 Supernova Pip Health — `special_bonus_unique_phoenix_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L53)).
- Уровень 25: +1000 Icarus Dive Cast Range — `special_bonus_unique_phoenix_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L54)).

## Способности и дополнительные действия

### Icarus Dive
- ID: `phoenix_icarus_dive` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10208)
- Режим: Point / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 40 / 35 / 30 / 25; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (damage_per_second); duration=4 [burn_duration]; area=200 [hit_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 10 / 15 / 20 / 25 (slow_movement_speed_pct); duration=4 [burn_duration]; area=200 [hit_radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 1100 / 1200 / 1300 / 1400 (dash_length); duration=2 [dive_duration]; **contradicted**; AbilityDescription.
- HealthCost / HpRemoval; Caster/Single; base; 15 (hp_cost_perc); **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Icarus_Dive).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Icarus_Dive).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L260) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L264) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L256) |
| hp_cost_perc | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L270) |
| dash_length | 1100 / 1200 / 1300 / 1400 | Talent special_bonus_unique_phoenix_4: Delta 1000 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L271) |
| dash_width | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L276) |
| hit_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L281) |
| burn_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L286) |
| damage_per_second | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L287) |
| burn_tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L293) |
| slow_movement_speed_pct | 10 / 15 / 20 / 25 % | Talent special_bonus_unique_phoenix_6: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L294) |
| dive_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L299) |

### Fire Spirits
- ID: `phoenix_fire_spirits` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10220)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 50 / 40 / 30 / 20; mana: 100; range: 1400; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (damage_per_second); duration=4 [duration]; area=200 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -35 / -70 / -105 / -140 (attackspeed_slow); duration=4 [duration]; area=200 [radius]; **verified**; AbilityDescription.
- HealthCost / HpRemoval; Caster/Single; base; 20 (hp_cost_perc); **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Fire_Spirits).
- Vision; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 40 / 30 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L341) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L345) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L337) |
| hp_cost_perc | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L351) |
| spirit_duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L352) |
| spirit_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L353) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L354) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L359) |
| attackspeed_slow | -35 / -70 / -105 / -140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L360) |
| damage_per_second | 20 / 40 / 60 / 80 | Talent special_bonus_unique_phoenix_3: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L361) |
| spirit_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L366) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L367) |

### Sun Ray
- ID: `phoenix_sun_ray` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10241)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30; mana: 90 / 105 / 120 / 135; range: 1200; cast point: 0.01; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 20 / 25 / 30 / 35 (base_damage); duration=6 [AbilityDuration]; area=130 [radius]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 1.5 / 3 / 4.5 / 6 (hp_perc_damage); duration=6 [AbilityDuration]; area=130 [radius]; **untested**; AbilityDescription.
- HealthRegen; Ally/Area; base; 7 / 10 / 13 / 16 (base_heal); duration=6 [AbilityDuration]; area=130 [radius]; **untested**; AbilityDescription.
- HealthRegen; Ally/Area; base; 0.4 / 0.8 / 1.2 / 1.6 (hp_perc_heal); duration=6 [AbilityDuration]; area=130 [radius]; **untested**; AbilityDescription.
- HealthCost / HpRemoval; Caster/Single; base; 5 (hp_cost_perc_per_second); duration=6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Sun_Ray).
- Disarm; Caster/Single; base; 6 (AbilityDuration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Sun_Ray).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Sun_Ray).
- TurnRate; Caster/Single; base; —; duration=6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Sun_Ray).
- MoveSpeed; Caster/Single; base; —; duration=6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Sun_Ray).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L394) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L399) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L389) |
| AbilityCastPoint | 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L390) |
| AbilityDuration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L395) |
| hp_cost_perc_per_second | 5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L405) |
| base_damage | 20 / 25 / 30 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L406) |
| hp_perc_damage | 1.5 / 3 / 4.5 / 6 % | Talent special_bonus_unique_phoenix_5: Delta 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L407) |
| base_heal | 7 / 10 / 13 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L412) |
| hp_perc_heal | 0.4 / 0.8 / 1.2 / 1.6 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L413) |
| radius | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L414) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L419) |
| forward_move_speed | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L420) |
| turn_rate_initial | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L421) |
| turn_rate | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L422) |

### Toggle Movement
- ID: `phoenix_sun_ray_toggle_move` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10260)
- Режим: NoTarget / NotLearnable / Immediate / RootDisables; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- UnobstructedMovement; Caster/Single; base; —; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Toggle_Movement).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L470) |

### Dying Light
- ID: `phoenix_dying_light` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10297)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 3.5 (damage_pct); area=400 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L609) |
| damage_pct | 3.5 % | Talent special_bonus_unique_phoenix_dying_light_damage: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L614) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L619) |

### Supernova
- ID: `phoenix_supernova` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10264)
- Режим: NoTarget; цель: Friendly / Hero; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 120; mana: 150 / 200 / 250; range: 450; cast point: 0.01; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 50 / 80 / 110 (damage_per_sec); duration=6 [AbilityDuration]; area=1200 [aura_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.8 / 2.1 / 2.4 (stun_duration); area=1200 [aura_radius]; **verified**; AbilityDescription.
- Transformation; Caster/Single; base; —; duration=6 [AbilityDuration]; **contradicted**; AbilityDescription.
- Reincarnation; Caster/Single; base; —; duration=6 [AbilityDuration]; **contradicted**; AbilityDescription.
- Heal; Caster/Single; base; —; **verified**; AbilityDescription.
- ManaRestore; Caster/Single; base; —; **verified**; AbilityDescription.
- CooldownReset; Caster/Single; base; —; **verified**; AbilityDescription.
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Invulnerability; Caster/Single; base; —; duration=6 [AbilityDuration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Disarm; Caster/Single; base; 6 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Mute; Caster/Single; base; 6 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Root; Caster/Single; base; 6 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- TimeOfDay; —/—; base; —; duration=6 [AbilityDuration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Heal; Ally/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Dispel / Strong; Ally/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- CooldownReset; Ally/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Disjoint; Ally/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- ManaRestore; Ally/Single; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Reincarnation; Ally/Single; {'kind': 'Scepter'}; —; duration=6 [AbilityDuration]; **contradicted**; AbilityDescription.
- Banish; Ally/Single; {'kind': 'Scepter'}; 6 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Invulnerability; Ally/Single; {'kind': 'Scepter'}; —; duration=6 [AbilityDuration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phoenix#Supernova).
- Interrupt; Enemy/Area; base; —; area=1200 [aura_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L501) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L506) |
| AbilityCastRange | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L495) |
| AbilityCastPoint | 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L496) |
| AbilityDuration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L502) |
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L512) |
| damage_per_sec | 50 / 80 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L517) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L518) |
| stun_duration | 1.8 / 2.1 / 2.4 | Talent special_bonus_unique_phoenix_2: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L519) |
| max_hero_attacks | 6 / 8 / 10 | Talent special_bonus_unique_phoenix_1: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L524) |
| max_hero_attacks_scepter | — | Scepter : PerLevel —; Talent special_bonus_unique_phoenix_1: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L529) |
| cast_range_tooltip_scepter | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L534) |

### Launch Fire Spirit
- ID: `phoenix_launch_fire_spirit` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10231)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (damage_per_second); duration=4 [duration]; area=200 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -35 / -70 / -105 / -140 (attackspeed_slow); duration=4 [duration]; area=200 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L562) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L566) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L557) |
| hp_cost_perc | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L572) |
| spirit_duration | 20 / 20 / 20 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L573) |
| spirit_speed | 1000 / 1000 / 1000 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L574) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L575) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L580) |
| attackspeed_slow | -35 / -70 / -105 / -140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L581) |
| damage_per_second | 20 / 40 / 60 / 80 | Talent special_bonus_unique_phoenix_3: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L582) |
| spirit_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L587) |
| tick_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L588) |

### Stop Icarus Dive
- ID: `phoenix_icarus_dive_stop` | слот 8 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10217)
- Режим: Immediate / NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L315) |

### Stop Sun Ray
- ID: `phoenix_sun_ray_stop` | слот 9 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10257)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phoenix.txt#L454) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
