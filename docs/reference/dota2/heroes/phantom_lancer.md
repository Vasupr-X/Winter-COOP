# Phantom Lancer

ID: 12 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=12), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Phantom_Lancer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Множество похожих сущностей скрывает оригинал и переносит нагрузку на распознавание.
- **Свобода применения и контригра:** Размножать или менять позицию; массовый урон и поиск оригинала.
- **Урок для кастомок:** Обман через одинаковые тела работает лишь при ограниченной информации.

## Исходные параметры (Valve API)
- STR 21 + 2.2; AGI 26 + 3.2; INT 21 + 1.8.
- HP 620; mana 327; атака 52–62; броня 4.3333335; MR 25; MS 285; BAT 1.7; range 225. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Pusher, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1s Spirit Lance Slow Duration — `special_bonus_unique_phantom_lancer_lance_slow_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L48)).
- Уровень 10: +125 Doppelganger Cast Range — `special_bonus_unique_phantom_lancer_doppelwalk_cast_range` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L49)).
- Уровень 15: +80 Spirit Lance Damage — `special_bonus_unique_phantom_lancer_lance_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L50)).
- Уровень 15: +4% Juxtapose Illusion Trigger Chance — `special_bonus_unique_phantom_lancer_juxtapose_illusio_proc_chance` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L51)).
- Уровень 20: 40% Illusion Spirit Lance Damage — `special_bonus_unique_phantom_lancer_illusion_lances` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L52)).
- Уровень 20: -70% Juxtapose Illusion Damage Taken — `special_bonus_unique_phantom_lancer_juxtapose_damage_in` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L53)).
- Уровень 25: -3s Doppelganger Cooldown — `special_bonus_unique_phantom_lancer_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L54)).
- Уровень 25: +2s Illusory Armaments Duration — `special_bonus_unique_phantom_lancer_illusory_armaments_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L55)).

## Способности и дополнительные действия

### Spirit Lance
- ID: `phantom_lancer_spirit_lance` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2677)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 10 / 9 / 8 / 7; mana: 120; range: 600 / 650 / 700 / 750; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 160 / 220 / 280 (lance_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -14 / -21 / -28 / -35 (movement_speed_pct); duration=3 [duration]; **verified**; AbilityDescription.
- Illusion / Controllable; Caster/Single; base; —; duration=3.5 / 5 / 6.5 / 8 [illusion_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_phantom_lancer_illusion_lances'} / 20; 100 / 160 / 220 / 280 (lance_damage); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 / 9 / 8 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L335) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L275) |
| AbilityCastRange | 600 / 650 / 700 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L279) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L271) |
| lance_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_phantom_lancer_lance_damage: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L285) |
| lance_speed | 1000 / 1000 / 1000 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L291) |
| duration | 3 | Talent special_bonus_unique_phantom_lancer_lance_slow_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L292) |
| movement_speed_pct | -14 / -21 / -28 / -35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L298) |
| illusion_duration | 3.5 / 5 / 6.5 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L302) |
| illusion_damage_out_pct | -85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L303) |
| tooltip_illusion_damage | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L307) |
| illusion_damage_in_pct | 300 / 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L315) |
| tooltip_illusion_total_damage_in_pct | 400 / 400 / 400 / 400 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L316) |
| fake_lance_distance | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L317) |
| illusion_lance_damage_pct | — | Talent special_bonus_unique_phantom_lancer_illusion_lances: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L331) |

### Doppelganger
- ID: `phantom_lancer_doppelwalk` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2691)
- Режим: Point / Aoe / RootDisables; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 22 / 18 / 14 / 10; mana: 70; range: 575; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Illusion / Controllable; Caster/Single; base; —; duration=8 [illusion_duration]; **verified**; AbilityDescription.
- Teleport; Caster/Single; base; 575 (AbilityCastRange); duration=1 [delay]; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=1 [delay]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Lancer#Doppelganger).
- Disjoint; Caster/Single; base; —; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 18 / 14 / 10 | Talent special_bonus_unique_phantom_lancer_4: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L395) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L362) |
| AbilityCastRange | 575 | Talent special_bonus_unique_phantom_lancer_doppelwalk_cast_range: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L401) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L358) |
| illusion_1_damage_out_pct | -100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L368) |
| illusion_2_damage_out_pct | -80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L370) |
| illusion_2_damage_in_pct | 500 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L371) |
| target_aoe | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L372) |
| search_radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L377) |
| delay | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L382) |
| illusion_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L383) |
| illusion_extended_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L384) |
| illusion_2_amount | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L385) |

### Phantom Rush
- ID: `phantom_lancer_phantom_edge` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2703)
- Режим: Immediate / NoTarget / Toggle / IgnoreSilence; цель: — / —; тип урона: Physical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 11 / 7 / 3; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Haste; Caster/Single; base; 800 (bonus_speed); **untested**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Lancer#Phantom_Rush).
- Evasion; Caster/Single; base; 20 / 30 / 40 / 50 (evasion); **untested**; AbilityDescription.
- Phase; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Lancer#Phantom_Rush).
- Dash; Caster/Single; base; 800 (bonus_speed); **untested**; AbilityDescription.
- Illusion / Controllable; Caster/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Abilities#Toggle).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 11 / 7 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L538) |
| min_distance | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L544) |
| max_distance | 600 / 675 / 750 / 825 | Scepter : Delta 525 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L545) |
| bonus_speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L550) |
| illusion_spawn_radius | — | Scepter : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L554) |
| illusion_spawn_travel_distance | — | Scepter : Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L558) |
| evasion | 20 / 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L562) |

### Illusory Armaments
- ID: `phantom_lancer_illusory_armaments` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2726)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Owned/Single; base; 15 (outgoing_floor); duration=3 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| outgoing_floor | 15 % | HeroLevel : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L580) |
| duration | 3 | Talent special_bonus_unique_phantom_lancer_illusory_armaments_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L587) |

### Juxtapose
- ID: `phantom_lancer_juxtapose` | слот 5 | ultimate, breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2715)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; —; duration=7 [illusion_duration]; **verified**; AbilityDescription.
- Invisibility; Caster/Single; {'kind': 'Shard'}; —; duration=— [invis_duration]; **untested**; AbilityDescription.
- Illusion / Uncontrollable; Caster/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; — (invis_movespeed); duration=— [invis_duration]; **untested**; AbilityDescription.
- Phase; Caster/Single; {'kind': 'Shard'}; —; duration=— [invis_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Lancer#Juxtapose).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | — | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L500) |
| AbilityManaCost | — | Shard : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L495) |
| max_illusions | 6 / 8 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L428) |
| proc_chance_pct | 40 / 45 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L433) |
| illusion_proc_chance_pct | 9 % | Talent special_bonus_unique_phantom_lancer_juxtapose_illusio_proc_chance: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L435) |
| illusion_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L441) |
| illusion_from_illusion_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L446) |
| illusion_damage_out_pct | -85 | Facet special_bonus_facet_phantom_lancer_divergence: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L451) |
| tooltip_illusion_damage | 15 % | Facet special_bonus_facet_phantom_lancer_divergence: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L458) |
| illusion_damage_in_pct | 500 | Talent special_bonus_unique_phantom_lancer_juxtapose_damage_in: Delta -70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L468) |
| tooltip_total_illusion_damage_in_pct | 600 % | Talent special_bonus_unique_phantom_lancer_juxtapose_damage_in: Delta -70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L475) |
| invis_duration | — | Shard : Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L486) |
| invis_movespeed | — % | Shard : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_lancer.txt#L490) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
