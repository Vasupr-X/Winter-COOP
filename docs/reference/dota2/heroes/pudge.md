# Pudge

ID: 14 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=14), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Pudge). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Крюк изменяет взаимное расположение людей; тело платит за Rot и удерживает жертву.
- **Свобода применения и контригра:** Спасать, изолировать или начинать бой; блокировать линию и прерывать канал.
- **Урок для кастомок:** Одна сильная физическая возможность допускает разные роли.

## Исходные параметры (Valve API)
- STR 25 + 3; AGI 13 + 1.4; INT 16 + 1.8.
- HP 700; mana 267; атака 70–76; броня 2.1666667; MR 25; MS 280; BAT 1.7; range 175. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Disabler, Initiator, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +5 Armor — `special_bonus_armor_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L70)).
- Уровень 10: +10% Rot Slow — `special_bonus_unique_pudge_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L71)).
- Уровень 15: +8% Spell Lifesteal — `special_bonus_spell_lifesteal_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L72)).
- Уровень 15: +150 Meat Hook Damage — `special_bonus_unique_pudge_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L73)).
- Уровень 20: +0.75s Dismember Duration — `special_bonus_unique_pudge_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L74)).
- Уровень 20: -4s Meat Hook Cooldown — `special_bonus_unique_pudge_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L75)).
- Уровень 25: 1.5x Dismember Damage/Heal — `special_bonus_unique_pudge_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L76)).
- Уровень 25: 1.5x Flesh Heap and Meat Shield bonuses — `special_bonus_unique_pudge_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L77)).

## Способности и дополнительные действия

### Meat Hook
- ID: `pudge_meat_hook` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1685)
- Режим: Point; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 120; range: 1300; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 150 / 220 / 290 / 360 (damage); **verified**; AbilityDescription.
- Pull; Enemy/Single; base; —; **verified**; AbilityDescription.
- Pull; Ally/Single; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Meat_Hook).
- InstantKill; Enemy/Single; base; —; **verified**; AbilityDescription.
- ManaRestore; Caster/Single; base; 120 (AbilityManaCost); **untested**; AbilityDescription.
- RuneControl; —/—; base; —; **untested**; AbilityDescription.
- Nuke / Pure; Enemy/Single; {'kind': 'Shard'}; — (distance_to_damage); **untested**; AbilityDescription.
- Vision; —/Area; base; —; duration=4 / 4 / 4 / 4 [vision_duration]; area=500 / 500 / 500 / 500 [vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Meat_Hook).
- Disarm; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Meat_Hook).
- Mute; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Meat_Hook).
- Root; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Meat_Hook).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | Talent special_bonus_unique_pudge_5: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L569) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L541) |
| AbilityCastRange | 1300 | Shard : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L560) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L537) |
| damage | 150 / 220 / 290 / 360 | Facet special_bonus_facet_pudge_flayers_hook: PerLevel —; Talent special_bonus_unique_pudge_7: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L547) |
| hook_speed | 1600 | Facet special_bonus_facet_pudge_flayers_hook: Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L553) |
| hook_width | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L559) |
| vision_radius | 500 / 500 / 500 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L566) |
| vision_duration | 4 / 4 / 4 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L567) |
| distance_to_damage | — % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L580) |
| min_distance_damage | — | Shard : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L585) |
| self_stun_duration_percent | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L595) |

### Rot
- ID: `pudge_rot` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1700)
- Режим: NoTarget / Toggle / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 / 60 / 90 / 120 (rot_damage); area=250 [rot_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Caster/Single; base; 30 / 60 / 90 / 120 (rot_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -14 / -20 / -26 / -32 (rot_slow); area=250 [rot_radius]; **verified**; AbilityDescription.
- HealReduction; Enemy/Area; {'kind': 'Scepter'}; — (scepter_rot_regen_reduction_pct); area=450 [rot_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L618) |
| rot_radius | 250 | Scepter : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L625) |
| rot_tick | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L631) |
| rot_slow | -14 / -20 / -26 / -32 % | Talent special_bonus_unique_pudge_4: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L632) |
| rot_damage | 30 / 60 / 90 / 120 | Scepter : Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L637) |
| scepter_rot_regen_reduction_pct | — % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L642) |

### Meat Shield
- ID: `pudge_flesh_heap` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1715)
- Режим: NoTarget / IgnoreChannel / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 20 / 19 / 18 / 17; mana: 65 / 70 / 75 / 80; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageBlock / All; Caster/Single; base; 8 / 14 / 20 / 26 (damage_block); duration=4 / 5 / 6 / 7 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 19 / 18 / 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L499) |
| AbilityManaCost | 65 / 70 / 75 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L503) |
| damage_block | 8 / 14 / 20 / 26 | Talent special_bonus_unique_pudge_1: Multiply 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L509) |
| duration | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L514) |

### Flesh Heap
- ID: `pudge_innate_graft_flesh` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1721)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Strength; Caster/Single; base; 2 (flesh_heap_strength_buff_amount); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| flesh_heap_strength_buff_amount | 2 | Talent special_bonus_unique_pudge_1: Multiply 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L768) |
| flesh_heap_range | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L773) |

### Dismember
- ID: `pudge_dismember` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1728)
- Режим: UnitTarget / Channelled; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 30 / 25 / 20; mana: 100 / 130 / 170; range: 200; cast point: 0.3 / 0.3 / 0.3; channel: 2.75 / 2.75 / 2.75.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 2.75 / 2.75 / 2.75 (AbilityChannelTime); **verified**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Dismember).
- DamageOverTime / Magical; Enemy/Single; base; 80 / 100 / 120 (dismember_damage); duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 0.3 / 0.5 / 0.7 (strength_damage); duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **untested**; AbilityDescription.
- HealthRegen; Caster/Single; base; 80 / 100 / 120 (dismember_damage); duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **untested**; AbilityDescription.
- Pull; Enemy/Single; base; —; duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Dismember).
- Vision; —/—; base; —; duration=2.75 / 2.75 / 2.75 [AbilityChannelTime]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pudge#Dismember).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L728) |
| AbilityManaCost | 100 / 130 / 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L698) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L687) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L688) |
| AbilityChannelTime | 2.75 / 2.75 / 2.75 | Talent special_bonus_unique_pudge_6: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L722) |
| dismember_damage | 80 / 100 / 120 | Talent special_bonus_unique_pudge_3: Multiply 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L702) |
| strength_damage | 0.3 / 0.5 / 0.7 | Talent special_bonus_unique_pudge_3: Multiply 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L708) |
| ticks | 6 | Talent special_bonus_unique_pudge_6: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L714) |
| pull_units_per_second | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L719) |
| pull_distance_limit | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L720) |
| animation_rate | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L721) |
| shard_regen_pct | — | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L732) |
| order_lock_duration | — | Shard : Delta 2.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L736) |
| shard_cast_range | — | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pudge.txt#L740) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
