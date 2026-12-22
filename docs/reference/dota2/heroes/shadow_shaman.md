# Shadow Shaman

ID: 27 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=27), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Длительное точечное удержание и автономные осадные объекты.
- **Свобода применения и контригра:** Сохранять контроль под нужную цель или ставить ловушку Ward; прерывать канал.
- **Урок для кастомок:** Призванные объекты могут создавать и оборонительную геометрию.

## Исходные параметры (Valve API)
- STR 20 + 2.3; AGI 16 + 1.6; INT 23 + 3.3.
- HP 600; mana 351; атака 63–70; броня 4.666667; MR 25; MS 285; BAT 1.7; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Pusher, Disabler, Nuker, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +170 Shackles Total Damage — `special_bonus_unique_shadow_shaman_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L50)).
- Уровень 10: +1.75 Mana Regen — `special_bonus_mp_regen_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L51)).
- Уровень 15: +160 Serpent Wards Attack Range — `special_bonus_unique_shadow_shaman_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L52)).
- Уровень 15: Hex Breaks — `special_bonus_unique_shadow_shaman_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L53)).
- Уровень 20: +1.5s Shackles Duration — `special_bonus_unique_shadow_shaman_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L54)).
- Уровень 20: +50% Serpent Wards Max HP — `special_bonus_unique_shadow_shaman_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L55)).
- Уровень 25: +250 Ether Shock Damage — `special_bonus_unique_shadow_shaman_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L56)).
- Уровень 25: +1 Ward Attack Targets — `special_bonus_unique_shadow_shaman_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L57)).

## Способности и дополнительные действия

### Ether Shock
- ID: `shadow_shaman_ether_shock` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3805)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 90 / 105 / 120 / 135; range: 600; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 125 / 190 / 255 / 320 (damage); area=600 [end_distance]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L360) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L364) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L355) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L356) |
| start_radius | 200 / 200 / 200 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L370) |
| end_radius | 300 / 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L375) |
| end_distance | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L380) |
| targets | 3 / 5 / 7 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L384) |
| damage | 125 / 190 / 255 / 320 | Talent special_bonus_unique_shadow_shaman_3: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L388) |

### Hex
- ID: `shadow_shaman_voodoo` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3811)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 120 / 140 / 160 / 180; range: 550; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Hex; Enemy/Single; base; 2 / 2.3 / 2.6 / 2.9 (duration); **verified**; AbilityDescription.
- Break; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_shadow_shaman_7'} / 15; 2 / 2.3 / 2.6 / 2.9 (duration); **verified**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L419) |
| AbilityManaCost | 120 / 140 / 160 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L423) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L414) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L415) |
| movespeed | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L429) |
| duration | 2 / 2.3 / 2.6 / 2.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L430) |

### Shackles
- ID: `shadow_shaman_shackles` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3817)
- Режим: UnitTarget / Channelled; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 125 / 140 / 155 / 170; range: 450; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 2.4 / 3 / 3.6 / 4.2.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 2.4 / 3 / 3.6 / 4.2 (channel_time); **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Shackles).
- DamageOverTime / Magical; Enemy/Single; base; 100 / 160 / 220 / 280 (total_damage); duration=2.4 / 3 / 3.6 / 4.2 [channel_time]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 100 / 160 / 220 / 280 (total_damage); duration=2.4 / 3 / 3.6 / 4.2 [channel_time]; **contradicted**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=2.4 / 3 / 3.6 / 4.2 [channel_time]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Shackles).
- Vision; —/—; base; —; duration=2.4 / 3 / 3.6 / 4.2 [channel_time]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Shackles).
- TriggersAbility / shadow_shaman_ether_shock; Enemy/Area; {'kind': 'Scepter'}; — (scepter_shock_pct); area=— [scepter_shock_radius]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L463) |
| AbilityManaCost | 125 / 140 / 155 / 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L467) |
| AbilityCastRange | 450 | Scepter : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L473) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L458) |
| AbilityChannelTime | 2.4 / 3 / 3.6 / 4.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L462) |
| tick_interval | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L479) |
| total_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_shadow_shaman_6: Delta 170 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L480) |
| channel_time | 2.4 / 3 / 3.6 / 4.2 | Talent special_bonus_unique_shadow_shaman_2: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L485) |
| ward_linger_duration | 0 | Scepter : Replace 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L490) |
| heal_percentage | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L507) |
| scepter_shock_pct | — % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L512) |
| scepter_shock_radius | — | Scepter : Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L517) |
| scepter_shock_interval | — | Scepter : Delta 0.9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L522) |
| alt_cast_on_allies | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L527) |
| ally_break_range | — | Scepter : Delta 2000 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L532) |

### Fowl Play
- ID: `shadow_shaman_fowl_play` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3860)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 120; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- DeathPrevention; Caster/Single; base; —; **verified**; AbilityDescription.
- DamageReduction; Caster/Single; base; 100 (damage_reduction_pct); duration=1 [damage_reduction_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 5 (movespeed_bonus_pct); duration=3 [hex_duration]; **verified**; AbilityDescription.
- Hex; Caster/Single; base; 3 (hex_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Fowl_Play).
- Illusion / Uncontrollable; Caster/Single; base; 3 (total_chickens); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Fowl_Play).
- CooldownReset; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Fowl_Play).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L699) |
| hex_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L689) |
| movespeed_bonus_pct | 5 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L690) |
| total_chickens | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L695) |
| damage_reduction_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L703) |
| damage_reduction_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L708) |
| levels_per_chicken | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L711) |
| invuln_duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L712) |
| ally_chicken_images_take_damage_percent | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L714) |

### Urnaconda
- ID: `shadow_shaman_urnaconda` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3835)
- Режим: Point / Aoe / NotLearnable; цель: Enemy / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 50; mana: 140; range: 650; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 275 (impact_damage); area=225 [impact_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Urnaconda).
- Ward / Controllable; Caster/Single; base; —; duration=15 [ward_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L777) |
| AbilityManaCost | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L771) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L765) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L766) |
| ward_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L778) |
| speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L779) |
| impact_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L780) |
| impact_damage | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L781) |
| megaward_multiplier_tooltip | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L782) |

### Mass Serpent Ward
- ID: `shadow_shaman_mass_serpent_ward` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3824)
- Режим: Point / Aoe; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 110; mana: 200 / 350 / 550; range: 550; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Controllable; Caster/Single; base; 10 (ward_count); duration=45 / 45 / 45 [duration]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=45 / 45 / 45 [duration]; **untested**; AbilityDescription.
- AttackRange; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_shadow_shaman_8'} / 15; — (bonus_attack_range); **untested**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_shadow_shaman_4'} / 25; — (bonus_attack_targets); **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- Wall; —/Area; base; —; duration=45 / 45 / 45 [duration]; area=150 [spawn_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Shaman#Mass_Serpent_Ward).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L567) |
| AbilityManaCost | 200 / 350 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L571) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L561) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L562) |
| ward_count | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L577) |
| bonus_attack_range | — | Talent special_bonus_unique_shadow_shaman_8: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L582) |
| duration | 45 / 45 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L586) |
| spawn_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L587) |
| hits_to_destroy_tooltip | 2 | Talent special_bonus_unique_shadow_shaman_1: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L588) |
| ward_health | 2 | Talent special_bonus_unique_shadow_shaman_1: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L593) |
| bonus_attack_targets | — | Talent special_bonus_unique_shadow_shaman_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L598) |
| ward_damage_tooltip | 50 / 85 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L602) |
| mega_ward_multiplier_damage | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L606) |
| mega_ward_multiplier_health | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L611) |
| mega_ward_health_tooltip | 8 | Talent special_bonus_unique_shadow_shaman_1: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L616) |
| mega_ward_damage_tooltip | 200 / 340 / 480 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L622) |
| mega_ward_model_scale_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_shaman.txt#L627) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
