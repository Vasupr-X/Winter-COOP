# Marci

ID: 136 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=136), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Marci). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мобильность зависит от расположения других сущностей, позволяет спасать и инициировать.
- **Свобода применения и контригра:** Выбирать опору Rebound и направление Dispose; мешать удобной геометрии.
- **Урок для кастомок:** Другие игроки становятся частью системы движения.

## Исходные параметры (Valve API)
- STR 23 + 3.2; AGI 22 + 2.2; INT 19 + 1.9.
- HP 660; mana 303; атака 29–33; броня 3.6666667; MR 25; MS 315; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Carry, Initiator, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +1.5s Dispose Slow Duration — `special_bonus_unique_marci_dispose_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L51)).
- Уровень 10: +50 Rebound Landing Radius — `special_bonus_unique_marci_rebound_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L52)).
- Уровень 15: +115 Dispose Damage — `special_bonus_unique_marci_grapple_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L53)).
- Уровень 15: +12% Bodyguard Damage — `special_bonus_unique_marci_guardian_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L54)).
- Уровень 20: +0.75s Rebound Stun Duration — `special_bonus_unique_marci_grapple_stun_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L55)).
- Уровень 20: +15% Unleash Movement Speed — `special_bonus_unique_marci_unleash_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L56)).
- Уровень 25: Unleash Duration Extended By 6s On Kill — `special_bonus_unique_marci_unleash_extend_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L57)).
- Уровень 25: Bodyguard Strong Dispels — `special_bonus_unique_marci_guardian_strong_dispel` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L58)).

## Способности и дополнительные действия

### Dispose
- ID: `marci_grapple` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11735)
- Режим: UnitTarget; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 80; range: 175; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Dispose).
- Nuke / Magical; Enemy/Single; base; 60 / 150 / 240 / 330 (impact_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 20 / 30 / 40 / 50 (movement_slow_pct); duration=3 [debuff_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 150 / 240 / 330 (impact_damage); area=300 [landing_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 20 / 30 / 40 / 50 (movement_slow_pct); duration=3 [debuff_duration]; area=300 [landing_radius]; **verified**; AbilityDescription.
- Reposition; Enemy/Single; base; 250 (throw_distance_behind); duration=0.5 [air_duration]; **verified**; AbilityDescription.
- Reposition; Ally/Single; base; 250 (throw_distance_behind); duration=0.5 [air_duration]; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.5 (air_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Dispose).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L307) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L311) |
| AbilityCastRange | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L301) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L300) |
| landing_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L317) |
| air_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L322) |
| air_height | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L323) |
| pull_offset | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L324) |
| throw_distance_behind | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L325) |
| pull_angle | 230 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L329) |
| debuff_duration | 3 | Talent special_bonus_unique_marci_dispose_slow: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L330) |
| impact_damage | 60 / 150 / 240 / 330 | Talent special_bonus_unique_marci_grapple_damage: Delta 115 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L335) |
| movement_slow_pct | 20 / 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L340) |

### Rebound
- ID: `marci_companion_run` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11772)
- Режим: UnitTarget / VectorTargeting / RootDisables; цель: Friendly / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 70 / 80 / 90 / 100; range: 450 / 550 / 650 / 750; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Rebound).
- Dash; Caster/Single; base; 450 / 550 / 650 / 750 (max_jump_distance); **contradicted**; AbilityDescription.
- Reposition; Ally/Single; base; 450 / 550 / 650 / 750 (max_jump_distance); **untested**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Marci#Rebound).
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (impact_damage); area=300 [landing_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 / 1.1 / 1.4 / 1.7 (debuff_duration); area=300 [landing_radius]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 25 (ally_movespeed_pct); duration=4 [ally_buff_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 25 (ally_movespeed_pct); **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=300 [landing_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L466) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L460) |
| AbilityCastRange | 450 / 550 / 650 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L479) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L452) |
| move_speed | 1700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L472) |
| max_jump_distance | 450 / 550 / 650 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L474) |
| landing_radius | 300 | Talent special_bonus_unique_marci_rebound_radius: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L484) |
| impact_damage | 75 / 150 / 225 / 300 | Shard : Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L490) |
| debuff_duration | 0.8 / 1.1 / 1.4 / 1.7 | Talent special_bonus_unique_marci_grapple_stun_duration: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L495) |
| min_lob_travel_time | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L500) |
| max_lob_travel_time | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L501) |
| min_height_above_lowest | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L502) |
| min_height_above_highest | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L503) |
| min_acceleration | 6000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L504) |
| max_acceleration | 6000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L505) |
| vector_preview_radius | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L506) |
| ally_buff_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L507) |
| ally_movespeed_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L508) |
| impact_position_offset | 64 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L512) |
| target_abort_distance | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L513) |
| scepter_heal | — | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L514) |
| scepter_armor | — | Scepter : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L518) |
| ally_arc_offset | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L522) |
| max_level | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L530) |
| can_jump_off_allies | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L542) |

### Bodyguard
- ID: `marci_bodyguard` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11803)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: Physical; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 21 / 20 / 19 / 18; mana: 60; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Lifesteal; Caster/Single; base; 12 / 18 / 24 / 30 (lifesteal_pct); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 12 / 18 / 24 / 30 (bonus_damage); **verified**; AbilityDescription.
- Lifesteal; Ally/Single; base; 12 / 18 / 24 / 30 (lifesteal_pct); duration=7 [bodyguard_duration]; **verified**; AbilityDescription.
- AttackDamage; Ally/Single; base; 12 / 18 / 24 / 30 (bonus_damage); duration=7 [bodyguard_duration]; **verified**; AbilityDescription.
- Barrier / All; Ally/Single; base; 120 / 180 / 240 / 300 (shared_barrier); duration=7 [bodyguard_duration]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; base; 120 / 180 / 240 / 300 (shared_barrier); duration=7 [bodyguard_duration]; **verified**; AbilityDescription.
- Dispel / Strong; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_marci_guardian_strong_dispel'} / 25; —; **verified**; AbilityDescription.
- Dispel / Strong; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_marci_guardian_strong_dispel'} / 25; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Bodyguard).
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 20 / 19 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L632) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L636) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L625) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L626) |
| bodyguard_duration | 7 | Facet special_bonus_facet_marci_buddy_system: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L642) |
| lifesteal_pct | 12 / 18 / 24 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L647) |
| bonus_damage | 12 / 18 / 24 / 30 % | Talent special_bonus_unique_marci_guardian_damage: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L652) |
| creep_lifesteal_reduction_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L657) |
| bodyguard_attack_range_buffer | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L658) |
| max_partner_penalty | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L663) |
| counter_cooldown | 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L664) |
| shared_barrier | 120 / 180 / 240 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L670) |
| strong_dispel | 0 | Talent special_bonus_unique_marci_guardian_strong_dispel: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L675) |
| shared_barrier_replenish_amount | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L681) |

### Special Delivery
- ID: `marci_special_delivery` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11786)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 200; mana: 0; range: 0; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Owned/Single; base; —; **untested**; AbilityDescription.
- MaxHealth; Ally/Global; base; 1 (bonus_hp_tooltip); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 200 | HeroLevel : Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L704) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L699) |
| bonus_levels | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L710) |
| courier_max_level | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L711) |
| bonus_hp | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L712) |
| bonus_hp_tooltip | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L713) |

### Unleash
- ID: `marci_unleash` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11743)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 80 / 70 / 60; mana: 100 / 125 / 150; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 700 / 925 / 1150 (flurry_bonus_attack_speed); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 15 (bonus_movespeed); duration=16 [duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 50 / 100 / 150 (pulse_damage); area=800 [pulse_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 30 (pulse_move_slow_pct); duration=2 [pulse_debuff_duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 60 / 80 / 100 (pulse_attack_slow_pct); duration=2 [pulse_debuff_duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 30 (pulse_move_slow_pct); duration=2 [pulse_debuff_duration]; area=800 [pulse_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Unleash).
- AttackSpeed; Enemy/Area; base; 60 / 80 / 100 (pulse_attack_slow_pct); duration=2 [pulse_debuff_duration]; area=800 [pulse_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Marci#Unleash).
- Dispel / Basic; Caster/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- Silence; Enemy/Area; {'kind': 'Scepter'}; — (pulse_silence_duration); area=800 [pulse_radius]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; 1.5 (time_between_flurries); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 70 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L420) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L424) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L361) |
| duration | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L372) |
| charges_per_flurry | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L376) |
| flurry_bonus_attack_speed | 700 / 925 / 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L377) |
| time_between_flurries | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L378) |
| pulse_radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L379) |
| pulse_debuff_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L384) |
| pulse_damage | 50 / 100 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L385) |
| pulse_move_slow_pct | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L390) |
| pulse_attack_slow_pct | 60 / 80 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L391) |
| max_time_window_per_hit | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L392) |
| bonus_movespeed | 15 % | Talent special_bonus_unique_marci_unleash_speed: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L393) |
| recovery_fixed_attack_rate | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L398) |
| shard_push_length | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L399) |
| scepter_cooldown_reduction | — | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L404) |
| dispel | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L408) |
| pulse_silence_duration | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L412) |
| extend_duration | — | Talent special_bonus_unique_marci_unleash_extend_duration: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_marci.txt#L416) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
