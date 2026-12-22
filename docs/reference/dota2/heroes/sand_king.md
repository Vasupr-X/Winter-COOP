# Sand King

ID: 16 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=16), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Sand_King). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Зона песка, подземное перемещение и отложенный массовый эффект.
- **Свобода применения и контригра:** Выбирать момент подготовки и направление входа; обнаружение, прерывание, выход из области.
- **Урок для кастомок:** Мощная зона интересна через предупреждение и маршрут обхода.

## Исходные параметры (Valve API)
- STR 23 + 2.5; AGI 19 + 2; INT 17 + 2.
- HP 660; mana 279; атака 19–29; броня 4.166667; MR 25; MS 290; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Support, Nuker, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +12% Stinger Slow — `special_bonus_unique_sand_king_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L51)).
- Уровень 10: +100 Caustic Finale Radius — `special_bonus_unique_sand_king_caustic_finale_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L52)).
- Уровень 15: +25 Sand Storm Damage Per Second — `special_bonus_unique_sand_king_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L53)).
- Уровень 15: -15s Epicenter Cooldown — `special_bonus_unique_sand_king_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L54)).
- Уровень 20: -3s Burrowstrike Cooldown — `special_bonus_unique_sand_king_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L55)).
- Уровень 20: +6 Epicenter Pulses — `special_bonus_unique_sand_king` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L56)).
- Уровень 25: +125 Stinger Damage — `special_bonus_unique_sand_king_scorpion_strike_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L57)).
- Уровень 25: 35% Sand Storm Slow and Blind — `special_bonus_unique_sand_king_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L58)).

## Способности и дополнительные действия

### Burrowstrike
- ID: `sandking_burrowstrike` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1904)
- Режим: Point / RootDisables; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 100 / 110 / 120 / 130; range: 550 / 625 / 700 / 775; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 150 / 220 / 290 (AbilityDamage); area=150 [burrow_width]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 / 1.4 / 1.6 / 1.8 (burrow_duration); area=150 [burrow_width]; **verified**; AbilityDescription.
- TriggersAbility / sandking_caustic_finale; Enemy/Area; base; —; area=150 [burrow_width]; **verified**; AbilityDescription.
- Blink; Caster/Single; base; 550 / 625 / 700 / 775 (AbilityCastRange); **verified**; [Liquipedia](https://liquipedia.net/dota2/Sand_King#Burrowstrike).
- Interrupt; Enemy/Area; base; —; area=150 [burrow_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- TriggersAbility / sandking_scorpion_strike; Enemy/Area; {'kind': 'Scepter'}; — (spine_damage_pct); area=175 [spine_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | Talent special_bonus_unique_sand_king_7: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L343) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L335) |
| AbilityCastRange | 550 / 625 / 700 / 775 | Scepter : Delta 425 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L367) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L331) |
| AbilityDamage | 80 / 150 / 220 / 290 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L337) |
| burrow_width | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L350) |
| burrow_duration | 1.2 / 1.4 / 1.6 / 1.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L355) |
| burrow_speed | 2000 | Scepter : Delta 1000 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L359) |
| burrow_anim_time | 0.52 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L366) |
| spine_radius | 0 | Scepter : Replace 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L372) |
| spine_duration | — | Scepter : Replace 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L378) |
| spine_damage_pct | — % | Scepter : Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L382) |

### Sand Storm
- ID: `sandking_sand_storm` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1912)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 40 / 34 / 28 / 22; mana: 85; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 / 50 / 70 / 90 (sand_storm_damage); duration=16 / 20 / 24 / 28 [AbilityDuration]; area=475 / 550 / 625 / 700 [sand_storm_radius]; **verified**; AbilityDescription.
- Invisibility; Caster/Single; base; —; duration=16 / 20 / 24 / 28 [AbilityDuration]; **verified**; AbilityDescription.
- Blind; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_sand_king_4'} / 25; — (blind_pct); duration=16 / 20 / 24 / 28 [AbilityDuration]; area=475 / 550 / 625 / 700 [sand_storm_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_sand_king_4'} / 25; — (sand_storm_slow); duration=16 / 20 / 24 / 28 [AbilityDuration]; area=475 / 550 / 625 / 700 [sand_storm_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 34 / 28 / 22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L413) |
| AbilityManaCost | 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L418) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L409) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L414) |
| damage_tick_rate | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L424) |
| AbilityDuration | 16 / 20 / 24 / 28 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L425) |
| sand_storm_radius | 475 / 550 / 625 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L429) |
| sand_storm_damage | 30 / 50 / 70 / 90 | Talent special_bonus_unique_sand_king_2: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L434) |
| fade_delay | 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L439) |
| blind_pct | — % | Talent special_bonus_unique_sand_king_4: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L443) |
| sand_storm_slow | — | Talent special_bonus_unique_sand_king_4: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L450) |

### Stinger
- ID: `sandking_scorpion_strike` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1938)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 35 / 40 / 45 / 50; range: 200; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 50 / 80 / 110 / 140 (attack_damage); area=230 / 250 / 270 / 290 [radius]; **verified**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sand_King#Stinger).
- MoveSpeed; Enemy/Area; base; 10 / 12 / 14 / 16 (strike_slow); duration=5 [debuff_duration]; area=230 / 250 / 270 / 290 [radius]; **verified**; AbilityDescription.
- TriggersAbility / sandking_caustic_finale; Enemy/Area; base; —; area=230 / 250 / 270 / 290 [radius]; **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 60 (potency); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L614) |
| AbilityManaCost | 35 / 40 / 45 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L609) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L606) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L608) |
| radius | 230 / 250 / 270 / 290 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L621) |
| inner_radius | 120 / 140 / 160 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L626) |
| inner_radius_bonus_damage_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L631) |
| attack_damage | 50 / 80 / 110 / 140 | Talent special_bonus_unique_sand_king_scorpion_strike_damage: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L639) |
| debuff_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L644) |
| strike_slow | 10 / 12 / 14 / 16 % | Talent special_bonus_unique_sand_king_3: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L645) |
| potency | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L654) |

### Caustic Finale
- ID: `sandking_caustic_finale` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1927)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 17 (caustic_finale_damage_flat); area=400 [caustic_finale_radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 2.5 (caustic_finale_damage_pct); area=400 [caustic_finale_radius]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| caustic_finale_radius | 400 | Talent special_bonus_unique_sand_king_caustic_finale_radius: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L478) |
| caustic_finale_damage_flat | 17 | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L484) |
| caustic_finale_damage_pct | 2.5 % | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L489) |
| caustic_finale_duration | 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L494) |

### Epicenter
- ID: `sandking_epicenter` | слот 5 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1934)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 120 / 110 / 100; mana: 150 / 225 / 300; range: 0; cast point: 2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 70 / 80 (epicenter_damage); duration=6 [AbilityDuration]; area=450 [epicenter_radius_base]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -30 / -40 / -50 (epicenter_slow); duration=3 [linger_duration]; area=450 [epicenter_radius_base]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -30 / -40 / -50 (epicenter_slow_as); duration=3 [linger_duration]; area=450 [epicenter_radius_base]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 60 / 70 / 80 (epicenter_damage); area=425 [shard_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; -30 / -40 / -50 (epicenter_slow); duration=3 [linger_duration]; area=425 [shard_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sand_King#Epicenter).
- AttackSpeed; Enemy/Area; {'kind': 'Shard'}; -30 / -40 / -50 (epicenter_slow_as); duration=3 [linger_duration]; area=425 [shard_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sand_King#Epicenter).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 / 110 / 100 | Talent special_bonus_unique_sand_king_8: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L537) |
| AbilityManaCost | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L527) |
| AbilityCastPoint | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L521) |
| AbilityDuration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L520) |
| epicenter_pulses | 12 / 16 / 20 | Talent special_bonus_unique_sand_king: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L544) |
| epicenter_damage | 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L549) |
| epicenter_radius_base | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L554) |
| epicenter_radius_increment | 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L559) |
| epicenter_slow | -30 / -40 / -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L563) |
| epicenter_slow_as | -30 / -40 / -50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L567) |
| proc_passively | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L572) |
| shard_radius | 0 | Shard : Delta 425 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L577) |
| shard_interval | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L583) |
| linger_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sand_king.txt#L584) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
