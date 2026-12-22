# Dark Willow

ID: 119 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=119), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Dark_Willow). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Чередование недоступности, ловушек и страха позволяет менять инициативу.
- **Свобода применения и контригра:** Выбирать оборону или преследование; пережидать защитные окна и обходить корни.
- **Урок для кастомок:** Разные временные окна контроля создают разнообразные решения.

## Исходные параметры (Valve API)
- STR 19 + 2; AGI 18 + 1.6; INT 22 + 3.5.
- HP 580; mana 339; атака 49–57; броня 3; MR 25; MS 290; BAT 1.5; range 475. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +1s Bedlam Duration — `special_bonus_unique_dark_willow_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L46)).
- Уровень 10: +12 Intelligence — `special_bonus_intelligence_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L47)).
- Уровень 15: +30 Bedlam Damage — `special_bonus_unique_dark_willow_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L48)).
- Уровень 15: -20s Terrorize Cooldown — `special_bonus_unique_dark_willow_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L49)).
- Уровень 20: +1.5s Shadow Realm Duration — `special_bonus_unique_dark_willow_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L50)).
- Уровень 20: -7s Bramble Maze CD — `special_bonus_unique_dark_willow_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L51)).
- Уровень 25: +2 Bedlam Attack Targets — `special_bonus_unique_dark_willow_bedlam_targets` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L52)).
- Уровень 25: 500 Terrorize Impact Damage — `special_bonus_unique_dark_willow_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L53)).

## Способности и дополнительные действия

### Bramble Maze
- ID: `dark_willow_bramble_maze` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10890)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22; mana: 100 / 120 / 140 / 160; range: 1000 / 1100 / 1200 / 1300; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Area; base; 1 / 1.5 / 2 / 2.5 (latch_duration); area=500 [placement_range]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 50 / 55 / 60 / 65 (damage_per_tick); duration=1 / 1.5 / 2 / 2.5 [latch_duration]; area=500 [placement_range]; **contradicted**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=1 / 1.5 / 2 / 2.5 [latch_duration]; area=500 [placement_range]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dark_Willow#Bramble_Maze).
- Interrupt; Enemy/Area; base; —; area=500 [placement_range]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 | Talent special_bonus_unique_dark_willow_3: Delta -7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L330) |
| AbilityManaCost | 100 / 120 / 140 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L300) |
| AbilityCastRange | 1000 / 1100 / 1200 / 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L292) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L293) |
| placement_range | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L306) |
| placement_count | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L310) |
| placement_duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L314) |
| extra_brambles_placement_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L315) |
| latch_duration | 1 / 1.5 / 2 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L316) |
| latch_range | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L317) |
| damage_per_tick | 50 / 55 / 60 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L321) |
| latch_creation_interval | 0.075 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L326) |
| latch_creation_delay | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L327) |
| initial_creation_delay | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L328) |

### Shadow Realm
- ID: `dark_willow_shadow_realm` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10898)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 21 / 19 / 17 / 15; mana: 80 / 90 / 100 / 110; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Untargetable; Caster/Single; base; —; duration=5 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=5 [duration]; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 120 / 200 / 280 / 360 (damage); **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 600 (attack_range_bonus); duration=5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 19 / 17 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L499) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L493) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L489) |
| duration | 5 | Talent special_bonus_unique_dark_willow_1: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L505) |
| fade_time | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L510) |
| damage | 120 / 200 / 280 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L511) |
| attack_range_bonus | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L512) |
| max_damage_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L513) |

### Cursed Crown
- ID: `dark_willow_cursed_crown` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10911)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 80 / 90 / 100 / 110; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.5 / 1.8 / 2.1 / 2.4 (stun_duration); area=360 [stun_radius]; **verified**; AbilityDescription.
- TriggersAbility / dark_willow_bramble_maze; Enemy/—; {'kind': 'Shard'}; — (shard_bramble_amount); **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Willow#Cursed_Crown).
- Interrupt; Enemy/Area; base; —; area=360 [stun_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | Shard : Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L592) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L556) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L551) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L552) |
| delay | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L562) |
| stun_duration | 1.5 / 1.8 / 2.1 / 2.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L563) |
| stun_radius | 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L567) |
| shard_bramble_amount | — | Shard : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L576) |
| shard_spawn_radius | — | Shard : Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L580) |

### Bedlam
- ID: `dark_willow_bedlam` | слот 4 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10928)
- Режим: NoTarget / Immediate; цель: Friendly / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30; mana: 100 / 150 / 200; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 70 / 110 / 150 (attack_damage); duration=5.5 [roaming_duration]; area=300 [attack_radius]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; duration=5.5 [roaming_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dark_Willow#Bedlam).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L363) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L367) |
| attack_damage | 70 / 110 / 150 | Talent special_bonus_unique_dark_willow_4: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L373) |
| attack_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L378) |
| attack_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L379) |
| attack_targets | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L384) |
| roaming_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L385) |
| roaming_seconds_per_rotation | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L390) |
| roaming_duration | 5.5 | Talent special_bonus_unique_dark_willow_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L391) |
| target_count | 1 | Talent special_bonus_unique_dark_willow_bedlam_targets: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L397) |
| travel_speed | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L402) |

### Pixie Dust
- ID: `dark_willow_pixie_dust` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10936)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealAmplification; Caster/Single; base; 20 (hp_regen_amp); **untested**; AbilityDescription.
- ManaRegen; Caster/Single; base; 20 (mana_regen_amp); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| hp_regen_amp | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L618) |
| mana_regen_amp | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L619) |
| hp_regen_amp_out_of_world | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L621) |
| mana_regen_amp_out_of_world | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L622) |

### Terrorize
- ID: `dark_willow_terrorize` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10921)
- Режим: Point / Aoe / NormalWhenStolen; цель: Enemy / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 150; range: 1200; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Fear; Enemy/Area; base; 2.8 / 3 / 3.2 (destination_status_duration); area=450 / 500 / 550 [destination_radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=2.8 / 3 / 3.2 [destination_status_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_dark_willow_2'} / 25; — (impact_damage); area=450 / 500 / 550 [destination_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=450 / 500 / 550 [destination_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | Talent special_bonus_unique_dark_willow_7: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L459) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L443) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L437) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L438) |
| destination_travel_speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L449) |
| destination_radius | 450 / 500 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L450) |
| destination_status_duration | 2.8 / 3 / 3.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L455) |
| return_travel_speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L456) |
| starting_height | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L457) |
| impact_damage | — | Talent special_bonus_unique_dark_willow_2: Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dark_willow.txt#L464) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
