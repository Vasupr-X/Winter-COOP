# Nyx Assassin

ID: 88 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=88), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Nyx_Assassin). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Вражеское нападение может стать источником ответного контроля.
- **Свобода применения и контригра:** Выбирать момент реакции и раскрытия Vendetta; не активировать Carapace неосознанно.
- **Урок для кастомок:** Контригра через сознательный отказ от привычной атаки.

## Исходные параметры (Valve API)
- STR 17 + 2.7; AGI 18 + 2.9; INT 21 + 2.6.
- HP 540; mana 327; атака 26–30; броня 4; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Disabler, Nuker, Initiator, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +25% Spiked Carapace Damage Reflect — `special_bonus_unique_nyx_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L41)).
- Уровень 10: +0.2s Impale Stun Duration — `special_bonus_unique_nyx_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L42)).
- Уровень 15: +50 Vendetta Damage — `special_bonus_unique_nyx_vendetta_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L43)).
- Уровень 15: -2s Mind Flare Cooldown — `special_bonus_unique_nyx_jolt_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L44)).
- Уровень 20: +0.6s Spiked Carapace Stun Duration — `special_bonus_unique_nyx_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L45)).
- Уровень 20: +140 Impale Damage — `special_bonus_unique_nyx_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L46)).
- Уровень 25: Permanent 2x Scarab Metabolism — `special_bonus_unique_nyx_assassin_scarab_metabolism` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L47)).
- Уровень 25: +80 Agility — `special_bonus_agility_80` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L48)).

## Способности и дополнительные действия

### Impale
- ID: `nyx_assassin_impale` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8530)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 90 / 100 / 110 / 120; range: 750; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (impale_damage); area=140 [width]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.25 / 1.5 / 1.75 / 2 (duration); area=140 [width]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=140 [width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L263) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L267) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L258) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L259) |
| width | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L274) |
| duration | 1.25 / 1.5 / 1.75 / 2 | Talent special_bonus_unique_nyx_3: Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L279) |
| length | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L284) |
| speed | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L285) |
| impale_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_nyx_2: Delta 140 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L286) |

### Mind Flare
- ID: `nyx_assassin_jolt` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8578)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 11 / 9.5 / 8 / 6.5; mana: 100 / 105 / 110 / 115; range: 800; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 20 / 25 / 30 / 35 (max_mana_as_damage_pct); **verified**; AbilityDescription.
- ManaBurn; Enemy/Single; base; 12.5 / 15 / 17.5 / 20 (mana_burn_pct); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 9.5 / 8 / 6.5 | Talent special_bonus_unique_nyx_jolt_cooldown: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L380) |
| AbilityManaCost | 100 / 105 / 110 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L374) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L365) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L366) |
| max_mana_as_damage_pct | 20 / 25 / 30 / 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L385) |
| mana_burn_pct | 12.5 / 15 / 17.5 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L390) |

### Spiked Carapace
- ID: `nyx_assassin_spiked_carapace` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8543)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 20 / 16 / 12 / 8; mana: 40 / 40 / 40 / 40; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageNegation; Caster/Single; base; —; duration=2 [reflect_duration]; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.7 / 1 / 1.3 / 1.6 (stun_duration); **verified**; AbilityDescription.
- DamageReflection; Enemy/Single; base; 140 (damage_reflect_pct); duration=2 [reflect_duration]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 16 / 12 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L421) |
| AbilityManaCost | 40 / 40 / 40 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L426) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L422) |
| reflect_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L432) |
| stun_duration | 0.7 / 1 / 1.3 / 1.6 | Talent special_bonus_unique_nyx_6: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L436) |
| damage_reflect_pct | 140 % | Talent special_bonus_unique_nyx_4: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L441) |

### Burrow
- ID: `nyx_assassin_burrow` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8564)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 1.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Caster/Single; base; 40 (damage_reduction); **verified**; AbilityDescription.
- Invisibility; Caster/Single; base; —; **verified**; AbilityDescription.
- Root; Caster/Single; base; —; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; —; area=350 [carapace_radius]; **untested**; AbilityDescription.
- CastRange; Caster/Single; base; 400 (cast_range); **untested**; AbilityDescription.
- CooldownReduction; Caster/Single; base; 25 (cooldown_reduction); **untested**; AbilityDescription.
- TriggersAbility / nyx_assassin_scarab_metabolism; Caster/Single; base; 3 (scarab_metabolism_multiplier); **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=350 [carapace_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L552) |
| scarab_metabolism_multiplier | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L558) |
| damage_reduction | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L559) |
| cast_range | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L560) |
| cooldown_reduction | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L561) |
| carapace_radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L562) |

### Scarab Metabolism
- ID: `nyx_assassin_scarab_metabolism` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8597)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 5 (bonus_movement_speed); **untested**; AbilityDescription.
- HealthRegen; Caster/Single; base; 0.35 (health_regen_pct); **untested**; AbilityDescription.
- ManaRegen; Caster/Single; base; 0.35 (mana_regen_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| out_of_combat_time | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L670) |
| health_regen_pct | 0.35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L671) |
| mana_regen_pct | 0.35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L672) |
| bonus_movement_speed | 5 | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L673) |
| breaks_on_damage | 1 | Talent special_bonus_unique_nyx_assassin_scarab_metabolism: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L678) |
| multiplier | 1 | Talent special_bonus_unique_nyx_assassin_scarab_metabolism: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L683) |

### Vendetta
- ID: `nyx_assassin_vendetta` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8555)
- Режим: Immediate / NoTarget / IgnoreChannel; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 80 / 70 / 60; mana: 180 / 240 / 300; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=45 / 50 / 55 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 16 / 18 / 20 (movement_speed); duration=45 / 50 / 55 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=45 / 50 / 55 [duration]; **verified**; AbilityDescription.
- Nuke / Pure; Enemy/Single; base; 300 / 400 / 500 (bonus_damage); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Nyx_Assassin#Vendetta).
- Break; Enemy/Single; base; 4 (break_duration); **untested**; AbilityDescription.
- AttackRange; Caster/Single; base; 75 (attack_range_bonus); **untested**; AbilityDescription.
- CastSpeed; Caster/Single; base; 70 (attack_animation_bonus); **untested**; AbilityDescription.
- Haste; Caster/Single; {'kind': 'Shard'}; —; duration=15 [free_pathing_duration]; **untested**; AbilityDescription.
- UnobstructedMovement; Caster/Single; {'kind': 'Shard'}; —; duration=15 [free_pathing_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 70 / 60 | Shard : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L484) |
| AbilityManaCost | 180 / 240 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L490) |
| duration | 45 / 50 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L494) |
| movement_speed | 16 / 18 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L499) |
| bonus_damage | 300 / 400 / 500 | Talent special_bonus_unique_nyx_vendetta_damage: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L503) |
| health_regen_rate_scepter | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L509) |
| mana_regen_rate_scepter | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L510) |
| break_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L511) |
| free_pathing_duration | 0 | Shard : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L516) |
| free_pathing_movement_speed_bonus | 0 | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L522) |
| attack_animation_bonus | 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L528) |
| attack_range_bonus | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L529) |

### Unburrow
- ID: `nyx_assassin_unburrow` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8575)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L589) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L593) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nyx_assassin.txt#L585) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
