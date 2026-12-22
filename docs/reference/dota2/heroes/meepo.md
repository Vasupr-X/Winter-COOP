# Meepo

ID: 82 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=82), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Meepo). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Множественные полноценно управляемые тела с общей угрозой гибели.
- **Свобода применения и контригра:** Разделять фарм или концентрировать бой; ловить уязвимого клона.
- **Урок для кастомок:** Микроконтроль оправдан распределённой ответственностью.

## Исходные параметры (Valve API)
- STR 23 + 2; AGI 17 + 2; INT 18 + 1.9.
- HP 660; mana 291; атака 20–26; броня 5.8333335; MR 25; MS 305; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker, Disabler, Initiator, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +6 Strength — `special_bonus_strength_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L42)).
- Уровень 10: -1.5s Earthbind Cooldown — `special_bonus_unique_meepo_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L43)).
- Уровень 15: +15% Evasion — `special_bonus_evasion_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L44)).
- Уровень 15: +40 Poof Damage — `special_bonus_unique_meepo_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L45)).
- Уровень 20: Earthbind grants True Strike on Targets — `special_bonus_unique_meepo_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L46)).
- Уровень 20: +6 Ransack Health Steal — `special_bonus_unique_meepo_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L47)).
- Уровень 25: +400 Health — `special_bonus_hp_400` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L48)).
- Уровень 25: -0.75s Poof Cast Duration — `special_bonus_unique_meepo_poof_cast_point` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L49)).

## Способности и дополнительные действия

### Earthbind
- ID: `meepo_earthbind` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8017)
- Режим: Aoe / Point; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 70 / 80 / 90 / 100; range: 750 / 900 / 1050 / 1200; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Area; base; 2 (duration); area=220 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=2 [duration]; area=220 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Earthbind).
- TrueStrike; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_meepo_4'} / 20; —; duration=2 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Earthbind).
- Vision; Enemy/Area; base; —; duration=2 [duration]; area=220 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Earthbind).
- Interrupt; Enemy/Area; base; —; area=220 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | Talent special_bonus_unique_meepo_3: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L297) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L275) |
| AbilityCastRange | 750 / 900 / 1050 / 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L270) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L271) |
| duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L281) |
| radius | 220 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L282) |
| speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L287) |
| megameepo_net_offset | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L288) |
| true_strike | — | Talent special_bonus_unique_meepo_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L293) |

### Poof
- ID: `meepo_poof` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8024)
- Режим: Point / UnitTarget / NormalWhenStolen / RootDisables; цель: Friendly / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12 / 10 / 8 / 6; mana: 80; range: 0; cast point: 1.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=1.5 [cast_duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 50 / 80 / 110 / 140 (poof_damage); area=400 [radius]; **untested**; AbilityDescription.
- Multicast; Owned/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 10 / 8 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L329) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L333) |
| AbilityCastPoint | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L325) |
| cast_duration | 1.5 | Talent special_bonus_unique_meepo_poof_cast_point: Delta -0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L340) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L346) |
| poof_damage | 50 / 80 / 110 / 140 | Talent special_bonus_unique_meepo_2: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L352) |

### Ransack
- ID: `meepo_ransack` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8033)
- Режим: Passive; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 7 / 10 / 13 / 16 (health_steal_heroes); **verified**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Ransack).
- Lifesteal; Caster/Single; base; 7 / 10 / 13 / 16 (health_steal_heroes); **verified**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Ransack).
- Heal; Owned/Single; base; 7 / 10 / 13 / 16 (health_steal_heroes); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| health_steal_heroes | 7 / 10 / 13 / 16 | Talent special_bonus_unique_meepo_6: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L380) |

### Dig
- ID: `meepo_petrify` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8054)
- Режим: NoTarget / RootDisables; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 40; mana: 125; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=4 [duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 50 (hp_restore); duration=4 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L582) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L587) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L577) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L593) |
| hp_restore | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L594) |

### Geomancy
- ID: `meepo_geomancy` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8047)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 1 (tree_regen); **verified**; AbilityDescription.
- HealthRegen; Owned/Single; base; 1 (tree_regen); **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 2 (dirt_move_speed); **untested**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 2 (dirt_move_speed); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 2 (water_move_slow); duration=2 [water_slow_duration]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| tree_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L710) |
| tree_regen | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L711) |
| dirt_move_speed | 2 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L712) |
| water_move_slow | 2 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L713) |
| water_slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L714) |

### Divided We Stand
- ID: `meepo_divided_we_stand` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8039)
- Режим: Passive; цель: Friendly / Hero / Basic; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; 1 / 2 / 3 / 4 (tooltip_clones); **contradicted**; AbilityDescription.
- Disarm; Caster/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- Hidden; Ally/Single; {'kind': 'Shard'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Meepo#Fling).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | — | Shard : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L451) |
| AbilityManaCost | — | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L455) |
| AbilityCastRange | — | Shard : Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L447) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L406) |
| tooltip_clones | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L426) |
| required_level | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L428) |
| levels_between_upgrades | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L432) |
| max_level | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L436) |
| dps_penalty_pct | 50 / 66 / 75 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L441) |
| xp_penalty_pct | 50 / 66 / 75 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L444) |
| xp_penalty_time | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L445) |
| radius_tooltip | — | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L459) |

### Fling
- ID: `meepo_fling_release` | слот 7 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8105)
- Режим: Point / UnitTarget / Aoe / NotLearnable; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reposition; Ally/Single; base; 600 / 700 / 800 / 900 (range); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 100 / 150 / 200 / 250 (fling_damage); area=200 [impact_radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -30 / -40 / -50 / -60 (movement_slow); duration=1.5 / 2 / 2.5 / 3 [fling_slow_duration]; area=200 [impact_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L663) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L666) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L658) |
| fling_damage | 100 / 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L672) |
| impact_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L677) |
| movement_slow | -30 / -40 / -50 / -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L682) |
| fling_slow_duration | 1.5 / 2 / 2.5 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L683) |
| range | 600 / 700 / 800 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L684) |
| hold_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L685) |
| fling_movespeed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L686) |
| vision_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_meepo.txt#L687) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
