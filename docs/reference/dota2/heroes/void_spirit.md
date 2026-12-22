# Void Spirit

ID: 126 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=126), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Void_Spirit). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Короткие перемещения между состояниями, уклонение и траекторный вход.
- **Свобода применения и контригра:** Резервировать выход или использовать все перемещения; ловить после их расхода.
- **Урок для кастомок:** Несколько движений полезны только при разных условиях применения.

## Исходные параметры (Valve API)
- STR 22 + 2.6; AGI 22 + 2.2; INT 24 + 3.1.
- HP 640; mana 363; атака 18–22; броня 2.6666667; MR 25; MS 290; BAT 1.7; range 200. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L49)).
- Уровень 10: +40 Resonant Pulse Damage — `special_bonus_unique_void_spirit_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L50)).
- Уровень 15: +20% Resonant Pulse Barrier — `special_bonus_unique_void_spirit_resonant_pulse_barrier` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L51)).
- Уровень 15: +65 Aether Remnant Damage — `special_bonus_unique_void_spirit_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L52)).
- Уровень 20: Outer Dissimilate Ring — `special_bonus_unique_void_spirit_dissimilate_outerring` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L53)).
- Уровень 20: -3s Astral Step Charge Restore Time — `special_bonus_unique_void_spirit_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L54)).
- Уровень 25: 140% Astral Step Crit — `special_bonus_unique_void_spirit_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L55)).
- Уровень 25: Dissimilate Roots for 2s — `special_bonus_unique_void_spirit_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L56)).

## Способности и дополнительные действия

### Aether Remnant
- ID: `void_spirit_aether_remnant` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11266)
- Режим: Point / VectorTargeting; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 75 / 80 / 85 / 90; range: 850; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 90 / 140 / 190 / 240 (impact_damage); **contradicted**; AbilityDescription.
- Pull; Enemy/Single; base; —; duration=1 / 1.2 / 1.4 / 1.6 [pull_duration]; **contradicted**; AbilityDescription.
- Stun; Enemy/Single; base; 1 / 1.2 / 1.4 / 1.6 (pull_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Aether_Remnant).
- TrueSight; Enemy/Single; base; —; duration=1 / 1.2 / 1.4 / 1.6 [pull_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Aether_Remnant).
- UnobstructedMovement; Enemy/Single; base; —; duration=1 / 1.2 / 1.4 / 1.6 [pull_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Aether_Remnant).
- Vision; —/Area; base; —; duration=17 [duration]; area=200 [watch_path_vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Aether_Remnant).
- TrueSight; Enemy/Area; {'kind': 'Shard'}; —; duration=17 [duration]; area=475 [truesight_range]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; {'kind': 'Shard'}; 90 / 140 / 190 / 240 (impact_damage); duration=17 [duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L331) |
| AbilityManaCost | 75 / 80 / 85 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L279) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L271) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L270) |
| start_radius | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L285) |
| end_radius | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L290) |
| radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L295) |
| projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L300) |
| remnant_watch_distance | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L301) |
| remnant_watch_radius | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L306) |
| watch_path_vision_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L311) |
| activation_delay | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L316) |
| impact_damage | 90 / 140 / 190 / 240 | Talent special_bonus_unique_void_spirit_2: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L317) |
| pull_duration | 1 / 1.2 / 1.4 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L322) |
| pull_destination | 44 / 50 / 56 / 62 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L323) |
| duration | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L324) |
| think_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L325) |
| pierces_creeps | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L326) |
| damage_tick_rate | 0 | Shard : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L335) |
| creep_damage_pct | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L340) |
| truesight_range | 0 | Shard : Delta 475 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L355) |
| rotation_speed | 0 | Shard : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L360) |

### Dissimilate
- ID: `void_spirit_dissimilate` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11280)
- Режим: NoTarget / RootDisables; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 110; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 105 / 185 / 265 / 345 (AbilityDamage); area=275 [damage_radius]; **verified**; AbilityDescription.
- Root; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_void_spirit_3'} / 25; — (root_duration); area=275 [damage_radius]; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=1.1 [phase_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Dissimilate).
- Teleport; Caster/Single; base; 520 (first_ring_distance_offset); duration=1.1 [phase_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Dissimilate).
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_void_spirit_3'} / 25; —; area=275 [damage_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L392) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L400) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L388) |
| AbilityDamage | 105 / 185 / 265 / 345 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L396) |
| phase_duration | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L406) |
| destination_fx_radius | 183 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L407) |
| portals_per_ring | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L412) |
| angle_per_ring_portal | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L413) |
| first_ring_distance_offset | 520 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L414) |
| damage_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L419) |
| has_outer_ring | 0 | Talent special_bonus_unique_void_spirit_dissimilate_outerring: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L424) |
| root_duration | — | Talent special_bonus_unique_void_spirit_3: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L449) |

### Resonant Pulse
- ID: `void_spirit_resonant_pulse` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11309)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18; mana: 115 / 120 / 125 / 130; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / Physical; Caster/Single; base; 40 / 60 / 80 / 100 (base_absorb_amount); duration=10 [buff_duration]; **untested**; AbilityDescription.
- Barrier / Physical; Caster/Single; base; 50 / 70 / 90 / 110 (absorb_per_hero_hit); duration=10 [buff_duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 110 / 160 / 210 (damage); area=500 [radius]; **untested**; AbilityDescription.
- Silence; Enemy/Area; {'kind': 'Scepter'}; — (silence_duration_scepter); area=500 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L558) |
| AbilityManaCost | 115 / 120 / 125 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L562) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L551) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L552) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L568) |
| speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L573) |
| damage | 60 / 110 / 160 / 210 | Talent special_bonus_unique_void_spirit_4: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L574) |
| buff_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L579) |
| base_absorb_amount | 40 / 60 / 80 / 100 | Talent special_bonus_unique_void_spirit_resonant_pulse_barrier: Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L583) |
| absorb_per_hero_hit | 50 / 70 / 90 / 110 | Talent special_bonus_unique_void_spirit_resonant_pulse_barrier: Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L588) |
| return_projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L599) |
| max_charges | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L600) |
| charge_restore_time | — | Scepter : Delta 18 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L604) |
| silence_duration_scepter | — | Scepter : Delta 1.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L608) |

### Intrinsic Edge
- ID: `void_spirit_intrinsic_edge` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11299)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 15 (damage_stat_bonus_pct); **contradicted**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 30 (secondary_stat_bonus_pct); **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 30 (secondary_stat_bonus_pct); **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 30 (secondary_stat_bonus_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| secondary_stat_bonus_pct | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L649) |
| damage_stat_bonus_pct | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L650) |

### Astral Step
- ID: `void_spirit_astral_step` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11289)
- Режим: Point / RootDisables; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 90; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Blink; Caster/Single; base; 800 / 900 / 1000 (max_travel_distance); **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; —; area=170 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Astral_Step).
- ItemPotency; Caster/Single; base; 25 (bonus_potency); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 / 60 / 80 (movement_slow_pct); duration=1.25 [pop_damage_delay]; area=170 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 130 / 230 / 330 (pop_damage); area=170 [radius]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Astral_Step).
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Void_Spirit#Astral_Step).
- Critical; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_void_spirit_8'} / 25; — (crit_damage); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L479) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L483) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L475) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L480) |
| AbilityChargeRestoreTime | 25 / 20 / 15 | Talent special_bonus_unique_void_spirit_1: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L494) |
| radius | 170 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L489) |
| min_travel_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L499) |
| max_travel_distance | 800 / 900 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L500) |
| pop_damage_delay | 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L501) |
| pop_damage | 130 / 230 / 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L506) |
| movement_slow_pct | 40 / 60 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L511) |
| crit_damage | — | Talent special_bonus_unique_void_spirit_8: Delta 140 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L521) |
| bonus_potency | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_void_spirit.txt#L526) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
