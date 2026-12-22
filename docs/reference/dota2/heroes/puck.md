# Puck

ID: 13 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=13), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Puck). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Множество обратимых пространственных решений и уклонение вместо прочности.
- **Свобода применения и контригра:** Резервировать выход, менять позицию Orb; ловить после Phase Shift.
- **Урок для кастомок:** Свобода применения при явных временных ограничениях.

## Исходные параметры (Valve API)
- STR 17 + 2.4; AGI 16 + 2.1; INT 23 + 3.8.
- HP 540; mana 351; атака 45–53; броня 2.6666667; MR 25; MS 290; BAT 1.7; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +35 Illusory Orb Damage — `special_bonus_unique_puck_orb_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L46)).
- Уровень 10: +1.25s Waning Rift Silence Duration — `special_bonus_unique_puck_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L47)).
- Уровень 15: +2% Puckish Health and Mana Restoration — `special_bonus_unique_puck_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L48)).
- Уровень 15: +60 Waning Rift Damage — `special_bonus_unique_puck_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L49)).
- Уровень 20: -2s Waning Rift Cooldown — `special_bonus_unique_puck_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L50)).
- Уровень 20: +200 Initial/Break Dream Coil Damage — `special_bonus_unique_puck_coil_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L51)).
- Уровень 25: -30s Dream Coil Cooldown — `special_bonus_unique_puck` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L52)).
- Уровень 25: +350 Waning Rift Radius/Max Distance — `special_bonus_unique_puck_rift_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L53)).

## Способности и дополнительные действия

### Illusory Orb
- ID: `puck_illusory_orb` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3326)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12 / 11 / 10 / 9; mana: 90 / 100 / 110 / 120; range: 1950; cast point: 0.1 / 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 70 / 140 / 210 / 280 (damage); area=225 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 70 / 140 / 210 / 280 (damage); area=225 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=2.5 [vision_duration]; area=450 [orb_vision]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 11 / 10 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L269) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L242) |
| AbilityCastRange | 1950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L235) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L234) |
| radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L248) |
| max_distance | 1950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L253) |
| orb_speed | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L254) |
| orb_vision | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L258) |
| vision_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L263) |
| damage | 70 / 140 / 210 / 280 | Talent special_bonus_unique_puck_orb_damage: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L264) |
| warning_sound_time | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L273) |
| curve_orb | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L274) |
| curve_orb_duration_multiplier | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L275) |
| curve_orb_max_acceleration | 0.0015 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L276) |
| curve_orb_pullback_bonus_launch_speed | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L277) |
| curve_strength | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L278) |
| vector_reticle_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L279) |
| damage_over_time_pct | 3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L282) |
| damage_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L283) |
| max_orb_duration_tooltip | 5.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L284) |

### Waning Rift
- ID: `puck_waning_rift` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3340)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 100 / 110 / 120 / 130; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 350 (max_distance); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 120 / 180 / 240 (damage); area=400 [radius]; **verified**; AbilityDescription.
- Silence; Enemy/Area; base; 2 / 2.5 / 3 / 3.5 (silence_duration); area=400 [radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Puck#Waning_Rift).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | Talent special_bonus_unique_puck_2: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L408) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L355) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L351) |
| radius | 400 | Talent special_bonus_unique_puck_rift_radius: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L361) |
| silence_duration | 2 / 2.5 / 3 / 3.5 | Talent special_bonus_unique_puck_7: Delta 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L367) |
| damage | 60 / 120 / 180 / 240 | Talent special_bonus_unique_puck_6: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L372) |
| max_distance | 350 | Talent special_bonus_unique_puck_rift_radius: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L377) |

### Phase Shift
- ID: `puck_phase_shift` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3356)
- Режим: NoTarget / Channelled; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 8 / 7.5 / 7 / 6.5; mana: 0 / 0 / 0 / 0; range: 0; cast point: 0.01; channel: 1 / 1.75 / 2.5 / 3.25.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invulnerability; Caster/Single; base; —; duration=1 / 1.75 / 2.5 / 3.25 [duration]; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Puck#Phase_Shift).
- ExtraAttack; Enemy/Single; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- AttackModifier; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; — (shard_bonus_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 / 7.5 / 7 / 6.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L452) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L437) |
| AbilityCastPoint | 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L430) |
| AbilityChannelTime | 1 / 1.75 / 2.5 / 3.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L431) |
| duration | 1 / 1.75 / 2.5 / 3.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L443) |
| shard_bonus_damage | — | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L448) |

### Ethereal Jaunt
- ID: `puck_ethereal_jaunt` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3374)
- Режим: NoTarget / NotLearnable / RootDisables; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; —; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Puck#Ethereal_Jaunt).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L301) |

### Puckish
- ID: `puck_puckish` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3385)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Caster/Single; base; 3 (mana_and_health_restore_pct); **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; 3 (mana_and_health_restore_pct); **contradicted**; AbilityDescription.
- Heal; Caster/Single; base; 3 (mana_and_health_restore_pct); **untested**; AbilityDescription.
- ManaRestore; Caster/Single; base; 3 (mana_and_health_restore_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| mana_and_health_restore_pct | 3 % | Talent special_bonus_unique_puck_5: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L320) |
| dodged_spell_multiplier | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L325) |

### Dream Coil
- ID: `puck_dream_coil` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3365)
- Режим: Aoe / Point; цель: — / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 80 / 75 / 70; mana: 125 / 175 / 225; range: 750; cast point: 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 175 / 250 / 325 (coil_initial_damage); area=375 [coil_radius]; **verified**; AbilityDescription.
- Leash; Enemy/Area; base; 5 / 5.5 / 6 (coil_duration); area=375 [coil_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 1.5 / 2 / 2.5 (coil_stun_duration); area=375 [coil_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 200 / 300 / 400 (coil_break_damage); area=375 [coil_radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Puck#Dream_Coil).
- ExtraAttack; Enemy/Area; {'kind': 'Scepter'}; 90 (attack_rate_pct); area=375 [coil_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=375 [coil_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 75 / 70 | Talent special_bonus_unique_puck: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L499) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L488) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L479) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L480) |
| coil_duration | 5 / 5.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L505) |
| coil_break_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L506) |
| stun_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L507) |
| coil_initial_damage | 175 / 250 / 325 | Talent special_bonus_unique_puck_coil_damage: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L508) |
| coil_stun_duration | 1.5 / 2 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L513) |
| coil_break_damage | 200 / 300 / 400 | Talent special_bonus_unique_puck_coil_damage: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L517) |
| coil_radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L522) |
| coil_rapid_fire_rate | 0 | Scepter : Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L527) |
| coil_rapid_fire_z_offset | 0 | Scepter : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L532) |
| attack_rate_pct | 0 % | Scepter : Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_puck.txt#L537) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
