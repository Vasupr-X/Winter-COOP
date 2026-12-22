# Grimstroke

ID: 121 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=121), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Grimstroke). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Связывает две цели так, что отдельные воздействия меняют ценность друг друга.
- **Свобода применения и контригра:** Выбор пары Soulbind и носителя Ink Swell; разорвать позиционную связку.
- **Урок для кастомок:** Дублирование направленных инструментов порождает комбинаторику.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 18 + 1.9; INT 25 + 3.8.
- HP 620; mana 375; атака 49–53; броня 3; MR 25; MS 290; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +65 Phantom's Embrace DPS — `special_bonus_unique_grimstroke_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L58)).
- Уровень 10: -4s Ink Swell Cooldown — `special_bonus_unique_grimstroke_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L59)).
- Уровень 15: +25% Soulbind Spell Damage — `special_bonus_unique_grimstroke_soul_chain_reflect_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L60)).
- Уровень 15: +15% Ink Swell Movement Speed — `special_bonus_unique_grimstroke_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L61)).
- Уровень 20: +70% Stroke of Fate Damage — `special_bonus_unique_grimstroke_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L62)).
- Уровень 20: +1 Phantom Pip Health — `special_bonus_unique_grimstroke_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L63)).
- Уровень 25: +150 Ink Swell Radius — `special_bonus_unique_grimstroke_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L64)).
- Уровень 25: +70% Stroke of Fate Speed and Travel Range — `special_bonus_unique_grimstroke_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L65)).

## Способности и дополнительные действия

### Stroke of Fate
- ID: `grimstroke_dark_artistry` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11065)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 11 / 9 / 7 / 5; mana: 100 / 110 / 120 / 130; range: 1400; cast point: 0.6; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 110 / 160 / 210 / 260 (damage); area=160 [end_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 50 / 60 / 70 / 80 (movement_slow_pct); duration=1.75 [slow_duration]; area=160 [end_radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=2 [vision_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Stroke_of_Fate).
- Vision; —/Area; base; —; area=120 [start_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Stroke_of_Fate).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 9 / 7 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L257) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L258) |
| AbilityCastRange | 1400 | Talent special_bonus_unique_grimstroke_3: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L305) |
| AbilityCastPoint | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L254) |
| start_radius | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L274) |
| end_radius | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L279) |
| damage | 110 / 160 / 210 / 260 | Talent special_bonus_unique_grimstroke_2: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L284) |
| bonus_damage_per_hero | 20 / 40 / 60 / 80 | Talent special_bonus_unique_grimstroke_2: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L289) |
| bonus_damage_per_creep | 10 / 20 / 30 / 40 | Talent special_bonus_unique_grimstroke_2: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L294) |
| movement_slow_pct | 50 / 60 / 70 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L299) |
| slow_duration | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L300) |
| vision_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L304) |
| projectile_speed | 2000 | Talent special_bonus_unique_grimstroke_3: Percent 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L310) |
| vector_min_cos_facing_angle | -0.99 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L315) |
| vector_strength | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L319) |
| vector_max_travel_time_multiplier | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L323) |
| vector_acceptable_radian_to_snap_velocity | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L327) |
| vector_distance_to_start_force_turning | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L331) |
| vector_deg_turn_divisor | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L335) |
| vector_deg_turn_max | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L339) |
| vector_reticle_distance | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L343) |
| vector_reticle_radius | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L347) |

### Phantom's Embrace
- ID: `grimstroke_ink_creature` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11083)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 26 / 22 / 18; mana: 80 / 100 / 120 / 140; range: 900; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; —; duration=5 [latch_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 10 / 20 / 30 / 40 (damage_per_second); duration=5 [latch_duration]; **contradicted**; AbilityDescription.
- Silence; Enemy/Single; base; 5 (latch_duration); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 120 / 200 / 280 / 360 (pop_damage); **contradicted**; AbilityDescription.
- CooldownReset; Caster/Single; base; —; **verified**; AbilityDescription.
- Vision; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Phantom's_Embrace).
- DebuffImmunity; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Phantom's_Embrace).
- Phase; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Phantom's_Embrace).
- Untargetable; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Phantom's_Embrace).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 26 / 22 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L379) |
| AbilityManaCost | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L383) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L374) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L375) |
| speed | 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L392) |
| latch_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L393) |
| destroy_attacks | 2 / 2 / 3 / 3 | Talent special_bonus_unique_grimstroke_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L394) |
| damage_per_second | 10 / 20 / 30 / 40 | Talent special_bonus_unique_grimstroke_8: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L399) |
| enemy_vision_time | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L404) |
| tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L405) |
| infection_search_radius | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L406) |
| pop_damage | 120 / 200 / 280 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L411) |
| return_projectile_speed | 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L412) |
| latched_unit_offset | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L413) |
| latched_unit_offset_short | 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L414) |

### Ink Swell
- ID: `grimstroke_spirit_walk` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11099)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: Magical; immunity: AlliesYesEnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 27 / 24 / 21 / 18; mana: 120 / 130 / 140 / 150; range: 650 / 700 / 750 / 800; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Single; base; 20 (movespeed_bonus_pct); duration=3 [buff_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 30 / 45 / 60 / 75 (tick_dps_tooltip); duration=3 [buff_duration]; area=375 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 120 / 200 / 280 / 360 (max_damage); area=375 [radius]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; base; 1.6 / 2 / 2.4 / 2.8 (max_stun); area=375 [radius]; **verified**; AbilityDescription.
- Dispel / Basic; Ally/Single; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Heal; Ally/Single; {'kind': 'Shard'}; — (shard_heal_pct); **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=375 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 27 / 24 / 21 / 18 | Talent special_bonus_unique_grimstroke_7: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L613) |
| AbilityManaCost | 120 / 130 / 140 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L562) |
| AbilityCastRange | 650 / 700 / 750 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L557) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L558) |
| buff_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L573) |
| movespeed_bonus_pct | 20 % | Talent special_bonus_unique_grimstroke_6: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L577) |
| radius | 375 | Talent special_bonus_unique_grimstroke_1: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L582) |
| max_damage | 120 / 200 / 280 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L588) |
| max_stun | 1.6 / 2 / 2.4 / 2.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L592) |
| damage_per_tick | 6 / 9 / 12 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L593) |
| tick_rate | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L594) |
| tick_dps_tooltip | 30 / 45 / 60 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L595) |
| max_threshold_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L596) |
| shard_bonus_damage_pct | — % | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L601) |
| shard_heal_pct | — % | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L605) |
| shard_creep_penalty | — | Shard : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L609) |

### Dark Portrait
- ID: `grimstroke_dark_portrait` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11123)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 40; mana: 200; range: 1200; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; —; duration=25 [illusion_duration]; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; base; 50 (illusion_effectiveness); **untested**; AbilityDescription.
- MagicResistance; Owned/Single; base; 90 (immunity_resist); duration=25 [illusion_duration]; **untested**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 25 (images_movespeed_bonus); duration=25 [illusion_duration]; **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; 125 (images_do_damage_percent_tooltip); duration=25 [illusion_duration]; **untested**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=25 [illusion_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L443) |
| AbilityManaCost | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L447) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L438) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L439) |
| illusion_duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L452) |
| images_do_damage_percent | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L456) |
| illusion_effectiveness | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L460) |
| images_do_damage_percent_tooltip | 125 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L464) |
| images_take_damage_percent | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L468) |
| images_take_damage_percent_tooltip | 275 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L472) |
| images_movespeed_bonus | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L476) |
| immunity_resist | 90 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L481) |

### Soulbind
- ID: `grimstroke_soul_chain` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11115)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 70 / 65 / 60; mana: 150 / 200 / 250; range: 800; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Leash; Enemy/Area; base; 6 / 7 / 8 (chain_duration); area=600 [chain_latch_radius]; **untested**; AbilityDescription.
- Multicast; Enemy/Area; base; —; duration=6 / 7 / 8 [chain_duration]; area=600 [chain_latch_radius]; **untested**; AbilityDescription.
- Vision; Enemy/Single; base; —; duration=6 / 7 / 8 [chain_duration]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_grimstroke_soul_chain_reflect_damage'} / 15; 25 (bonus_reflected_spell_damage); duration=6 / 7 / 8 [chain_duration]; area=600 [chain_latch_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Grimstroke#Soulbind).
- Interrupt; Enemy/Area; base; —; area=600 [chain_latch_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Leash#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 / 65 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L672) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L675) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L673) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L674) |
| chain_duration | 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L683) |
| chain_latch_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L684) |
| chain_break_distance | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L689) |
| leash_limit_multiplier | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L690) |
| leash_radius_buffer | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L691) |
| creep_duration_pct | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L692) |
| bonus_reflected_spell_damage | 0 | Talent special_bonus_unique_grimstroke_soul_chain_reflect_damage: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L693) |

### Ink Trail
- ID: `grimstroke_ink_trail` | слот 6 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11132)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Caster/Single; base; 5 (damage_reduction); duration=4 [debuff_duration]; **verified**; AbilityDescription.
- Vision; Enemy/Single; base; —; duration=4 [debuff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| debuff_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L717) |
| damage_reduction | 5 % | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_grimstroke.txt#L718) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
