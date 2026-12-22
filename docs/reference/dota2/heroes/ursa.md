# Ursa

ID: 70 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=70), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Ursa). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Последовательные удары по одной цели наращивают угрозу, защитное окно поддерживает фокус.
- **Свобода применения и контригра:** Не терять цель или переключиться; кайтить и разрывать последовательность.
- **Урок для кастомок:** Угроза длительного контакта может быть читаемой альтернативой мгновенному burst.

## Исходные параметры (Valve API)
- STR 25 + 2.4; AGI 18 + 2.8; INT 16 + 1.5.
- HP 700; mana 267; атака 42–46; броня 4; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +9s Fury Swipes Reset Time — `special_bonus_unique_ursa_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L42)).
- Уровень 10: +1.75 Mana Regen — `special_bonus_mp_regen_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L43)).
- Уровень 15: +0.5% Maul Health As Damage — `special_bonus_unique_ursa_maul_health` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L44)).
- Уровень 15: +25% Enrage Status Resistance — `special_bonus_unique_ursa_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L45)).
- Уровень 20: +300 Earthshock Radius — `special_bonus_unique_ursa_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L46)).
- Уровень 20: +6 Fury Swipes Damage — `special_bonus_unique_ursa` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L47)).
- Уровень 25: Earthshock has 2 Charges — `special_bonus_unique_ursa_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L48)).
- Уровень 25: +3 Overpower Attacks — `special_bonus_unique_ursa_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L49)).

## Способности и дополнительные действия

### Earthshock
- ID: `ursa_earthshock` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6371)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 13 / 11 / 9; mana: 95; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 140 / 200 / 260 (AbilityDamage); area=385 [shock_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -16 / -24 / -32 / -40 (movement_slow); duration=3.5 [AbilityDuration]; area=385 [shock_radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 250 (hop_distance); duration=0.25 [hop_duration]; **verified**; AbilityDescription.
- TriggersAbility / ursa_fury_swipes; Enemy/Area; {'kind': 'Shard'}; — (fury_swipe_stacks_on_hit); area=385 [shock_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 13 / 11 / 9 | Talent special_bonus_unique_ursa_3: Replace 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L270) |
| AbilityManaCost | 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L243) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L229) |
| AbilityCharges | 0 | Talent special_bonus_unique_ursa_3: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L275) |
| AbilityChargeRestoreTime | 15 / 13 / 11 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L280) |
| AbilityDuration | 3.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L235) |
| AbilityDamage | 80 / 140 / 200 / 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L239) |
| shock_radius | 385 | Talent special_bonus_unique_ursa_2: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L249) |
| movement_slow | -16 / -24 / -32 / -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L255) |
| hop_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L256) |
| hop_duration | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L260) |
| hop_height | 83 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L261) |
| fury_swipe_stacks_on_hit | — | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L266) |

### Overpower
- ID: `ursa_overpower` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6380)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 12 / 11 / 10 / 9; mana: 45 / 50 / 55 / 60; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 400 (attack_speed_bonus_pct); duration=20 [AbilityDuration]; **verified**; AbilityDescription.
- SlowResistance; Caster/Single; base; 25 (slow_resist); duration=20 [AbilityDuration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 11 / 10 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L309) |
| AbilityManaCost | 45 / 50 / 55 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L314) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L304) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L305) |
| AbilityDuration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L310) |
| max_attacks | 3 / 4 / 5 / 6 | Talent special_bonus_unique_ursa_7: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L320) |
| attack_speed_bonus_pct | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L325) |
| slow_resist | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L326) |

### Fury Swipes
- ID: `ursa_fury_swipes` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6388)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 12 / 20 / 28 / 36 (damage_per_stack); duration=8 / 12 / 16 / 20 [bonus_reset_time]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_reset_time | 8 / 12 / 16 / 20 | Talent special_bonus_unique_ursa_4: Delta 9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L347) |
| bonus_reset_time_roshan | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L352) |
| damage_per_stack | 12 / 20 / 28 / 36 | Talent special_bonus_unique_ursa: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L353) |

### Maul
- ID: `ursa_maul` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6417)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 1.75 (health_as_damage_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| health_as_damage_pct | 1.75 % | Talent special_bonus_unique_ursa_maul_health: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L457) |

### Enrage
- ID: `ursa_enrage` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6397)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 60 / 45 / 30; mana: 0 / 0 / 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction / All; Caster/Single; base; 80 (damage_reduction); duration=4 / 4.5 / 5 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ursa#Enrage).
- StatusResistance; Caster/Single; base; 50 (status_resistance); duration=4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 / 45 / 30 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L407) |
| AbilityManaCost | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L401) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L393) |
| damage_reduction | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L413) |
| status_resistance | 50 % | Talent special_bonus_unique_ursa_8: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L414) |
| duration | 4 / 4.5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ursa.txt#L419) |

## История
Патчи в сравнимом машинном архиве: 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
