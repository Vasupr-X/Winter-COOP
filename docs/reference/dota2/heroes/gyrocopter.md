# Gyrocopter

ID: 72 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=72), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Gyrocopter). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Ориентация на плотность целей и распределение огня, ракета создаёт отдельную угрозу.
- **Свобода применения и контригра:** Разделять одиночный и массовый бой; уничтожать ракету при возможности, разойтись.
- **Урок для кастомок:** Объект-предупреждение позволяет противнику активно противодействовать.

## Исходные параметры (Valve API)
- STR 22 + 2.5; AGI 25 + 3.4; INT 21 + 2.4.
- HP 640; mana 327; атака 43–49; броня 5.166667; MR 25; MS 315; BAT 1.7; range 365. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +25% Homing Missile Damage — `special_bonus_unique_gyrocopter_homing_missile_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L44)).
- Уровень 10: +175 Health — `special_bonus_hp_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L45)).
- Уровень 15: +0.3s Homing Missile Stun Duration — `special_bonus_unique_gyrocopter_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L46)).
- Уровень 15: -10s Call Down Cooldown — `special_bonus_unique_gyrocopter_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L47)).
- Уровень 20: +3 Flak Cannon Attacks — `special_bonus_unique_gyrocopter_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L48)).
- Уровень 20: +14 Rocket Barrage Damage — `special_bonus_unique_gyrocopter_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L49)).
- Уровень 25: -6s Flak Cannon Cooldown — `special_bonus_unique_gyrocopter_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L50)).
- Уровень 25: 2x Afterburner Movespeed — `special_bonus_unique_gyrocopter_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L51)).

## Способности и дополнительные действия

### Rocket Barrage
- ID: `gyrocopter_rocket_barrage` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6453)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 7 / 6.5 / 6 / 5.5; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 8 / 14 / 20 / 26 (rocket_damage); duration=3 [barrage_duration]; area=400 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 / 6.5 / 6 / 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L304) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L308) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L299) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L300) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L314) |
| rockets_per_second | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L315) |
| rocket_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L316) |
| barrage_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L317) |
| rocket_damage | 8 / 14 / 20 / 26 | Talent special_bonus_unique_gyrocopter_3: Delta 14 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L318) |

### Homing Missile
- ID: `gyrocopter_homing_missile` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6468)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 26 / 21 / 16 / 11; mana: 120; range: 1050; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 90 / 180 / 270 / 360 (hit_damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1.3 / 1.7 / 2.1 / 2.5 (stun_duration); **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Homing_Missile).
- DebuffImmunity; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Homing_Missile).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Homing_Missile).
- TriggersAbility / gyrocopter_rocket_barrage; Enemy/Area; {'kind': 'Shard'}; —; area=— [shard_radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 21 / 16 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L351) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L355) |
| AbilityCastRange | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L346) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L347) |
| hits_to_kill_tooltip | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L361) |
| stun_duration | 1.3 / 1.7 / 2.1 / 2.5 | Talent special_bonus_unique_gyrocopter_6: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L362) |
| attack_speed_bonus_pct | 400 / 400 / 400 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L367) |
| hit_damage | 90 / 180 / 270 / 360 | Talent special_bonus_unique_gyrocopter_homing_missile_damage: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L368) |
| max_distance | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L373) |
| pre_flight_time | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L374) |
| hits_to_kill | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L375) |
| speed | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L376) |
| acceleration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L377) |
| enemy_vision_time | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L378) |
| shard_delay | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L379) |
| shard_radius | — | Shard : Delta 700 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L383) |

### Flak Cannon
- ID: `gyrocopter_flak_cannon` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6478)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 24; mana: 50 / 60 / 70 / 80; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 4 / 5 / 6 / 7 (max_attacks); duration=12 [AbilityDuration]; area=1050 [radius]; **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 50 (attack_effectiveness); duration=12 [AbilityDuration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 | Talent special_bonus_unique_gyrocopter_1: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L424) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L414) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L405) |
| AbilityDuration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L418) |
| radius | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L429) |
| max_attacks | 4 / 5 / 6 / 7 | Talent special_bonus_unique_gyrocopter_2: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L434) |
| attack_effectiveness | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L439) |
| projectile_speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L440) |

### Afterburner
- ID: `gyrocopter_afterburner` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6443)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 1 (bonus_movement_speed_per_hit); duration=4.9 [bonus_movespeed_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 0.5 (bonus_movement_speed_per_hit_creep); duration=4.9 [bonus_movespeed_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_movespeed_duration | 4.9 | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L601) |
| bonus_movement_speed_per_hit | 1 | Talent special_bonus_unique_gyrocopter_4: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L607) |
| bonus_movement_speed_per_hit_creep | 0.5 | Talent special_bonus_unique_gyrocopter_4: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L612) |

### Side Gunner
- ID: `gyrocopter_side_gunner_spawn_ability` | слот 5 | breakable, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6487)
- Режим: Passive; цель: Enemy / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 700; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; —; area=700 [AbilityCastRange]; **contradicted**; AbilityDescription.
- ItemPotency; Caster/Single; base; 75 (attack_effectiveness); **untested**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Side_Gunner).
- CastableWhileDisabled; —/—; base; —; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Side_Gunner).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L542) |
| double_target | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L548) |
| sidegunner_fire_rate | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L549) |
| attack_effectiveness | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L550) |

### Call Down
- ID: `gyrocopter_call_down` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6492)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 75 / 65 / 55; mana: 150 / 200 / 250; range: 1000; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 200 / 350 / 500 (damage); area=425 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 60 (slow); duration=4 [slow_duration]; area=425 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Gyrocopter#Call_Down).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 75 / 65 / 55 | Talent special_bonus_unique_gyrocopter_5: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L487) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L477) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L483) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L469) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L492) |
| slow | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L493) |
| damage | 200 / 350 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L494) |
| radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L498) |
| missile_delay_tooltip | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L508) |
| strike_delay | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L509) |
| total_strikes | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L513) |
| strike_separation | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L514) |
| tracking_missile_damage | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_gyrocopter.txt#L519) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
