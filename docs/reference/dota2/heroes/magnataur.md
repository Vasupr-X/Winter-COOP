# Magnus

ID: 97 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=97), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Magnus). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Принудительное перемещение и концентрация врагов в одной точке.
- **Свобода применения и контригра:** Выбирать направление Skewer, а не просто максимальное число целей; рассредоточение.
- **Урок для кастомок:** Позиционирование союзников и врагов как основной продукт героя.

## Исходные параметры (Valve API)
- STR 24 + 3.1; AGI 14 + 2.2; INT 20 + 2.1.
- HP 680; mana 315; атака 31–39; броня 3.3333335; MR 25; MS 305; BAT 1.8; range 200. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Nuker, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L50)).
- Уровень 10: +1.25s Skewer Slow Duration — `special_bonus_unique_magnus_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L51)).
- Уровень 15: +14 All Attributes per hero hit with Reverse Polarity — `special_bonus_unique_magnus_reverse_polarity_stats` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L52)).
- Уровень 15: -5s Skewer Cooldown — `special_bonus_unique_magnus_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L53)).
- Уровень 20: +125 Shockwave Damage — `special_bonus_unique_magnus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L54)).
- Уровень 20: +15% Skewer Damage Per Distance Travelled — `special_bonus_unique_magnus_skewer_damage_distance` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L55)).
- Уровень 25: Shockwave Returns to Magnus — `special_bonus_unique_magnus_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L56)).
- Уровень 25: +0.8s Reverse Polarity Stun Duration — `special_bonus_unique_magnus_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L57)).

## Способности и дополнительные действия

### Shockwave
- ID: `magnataur_shockwave` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9243)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 12 / 11 / 10; mana: 85 / 90 / 95 / 100; range: 1200; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Shockwave).
- Nuke / Magical; Enemy/Area; base; 90 / 160 / 230 / 300 (shock_damage); area=200 [shock_width]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 75 (movement_slow); duration=0.55 / 0.7 / 0.85 / 1 [basic_slow_duration]; area=200 [shock_width]; **verified**; AbilityDescription.
- Pull; Enemy/Area; base; 150 (pull_distance); duration=0.2 [pull_duration]; area=200 [shock_width]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_magnus_2'} / 25; 90 / 160 / 230 / 300 (shock_damage); area=200 [shock_width]; **untested**; AbilityDescription.
- Knockback; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_magnus_2'} / 25; —; area=200 [shock_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Shockwave).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 12 / 11 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L325) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L331) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L370) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L321) |
| AbilityDuration | 0.6875 / 0.6875 / 0.6875 / 0.6875 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L326) |
| shock_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L337) |
| shock_width | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L342) |
| shock_damage | 90 / 160 / 230 / 300 | Talent special_bonus_unique_magnus: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L347) |
| movement_slow | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L352) |
| slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L353) |
| pull_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L354) |
| pull_distance | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L355) |
| max_level | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L356) |
| basic_slow_duration | 0.55 / 0.7 / 0.85 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L360) |
| return_damage_pct | 0 | Talent special_bonus_unique_magnus_2: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L365) |
| return_shockwave_bonus_distance | 0 | Talent special_bonus_unique_magnus_2: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L374) |

### Empower
- ID: `magnataur_empower` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9255)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 8; mana: 45 / 55 / 65 / 75; range: 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Ally/Single; base; 16 / 24 / 32 / 40 (bonus_damage_pct); duration=30 / 33 / 36 / 39 [empower_duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 16 / 24 / 32 / 40 (bonus_damage_pct); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 16 / 24 / 32 / 40 (bonus_damage_pct); **untested**; AbilityDescription.
- Cleave; Enemy/Area; base; 16 / 24 / 32 / 40 (cleave_damage_pct); area=650 [cleave_distance]; **untested**; AbilityDescription.
- Cleave; Enemy/Area; base; 16 / 24 / 32 / 40 (cleave_damage_pct); area=650 [cleave_distance]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L444) |
| AbilityManaCost | 45 / 55 / 65 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L448) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L458) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L440) |
| empower_duration | 30 / 33 / 36 / 39 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L468) |
| bonus_damage_pct | 16 / 24 / 32 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L473) |
| cleave_damage_pct | 16 / 24 / 32 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L477) |
| cleave_starting_width | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L481) |
| cleave_ending_width | 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L486) |
| cleave_distance | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L492) |
| self_multiplier | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L502) |
| always_on | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L504) |
| self_multiplier_bonus_max_stacks | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L506) |
| self_multiplier_bonus_per_stack | 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L507) |

### Skewer
- ID: `magnataur_skewer` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9269)
- Режим: Point / RootDisables; цель: — / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 80 / 80 / 80 / 80; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Skewer).
- Dash; Caster/Single; base; 800 / 900 / 1000 / 1100 (range); **verified**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Skewer).
- Pull; Enemy/Area; base; 800 / 900 / 1000 / 1100 (range); area=145 [skewer_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; —; area=145 [skewer_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Skewer).
- Nuke / Magical; Enemy/Area; base; 80 / 160 / 240 / 320 (skewer_damage); area=145 [skewer_radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 6 / 9 / 12 / 15 (damage_distance_pct); area=145 [skewer_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 20 / 30 / 40 / 50 (slow_pct); duration=3.25 [slow_duration]; area=145 [skewer_radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 40 (tree_hit_damage); area=145 [skewer_radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 150 (cliff_hit_damage); area=145 [skewer_radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=145 [skewer_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | Talent special_bonus_unique_magnus_7: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L543) |
| AbilityManaCost | 80 / 80 / 80 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L537) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L530) |
| skewer_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L548) |
| range | 800 / 900 / 1000 / 1100 | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L549) |
| slow_pct | 20 / 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L554) |
| skewer_radius | 145 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L558) |
| slow_duration | 3.25 | Talent special_bonus_unique_magnus_6: Delta 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L563) |
| skewer_damage | 80 / 160 / 240 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L568) |
| damage_distance_pct | 6 / 9 / 12 / 15 % | Talent special_bonus_unique_magnus_skewer_damage_distance: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L569) |
| tree_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L574) |
| tree_hit_damage | 0 | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L579) |
| cliff_hit_damage | 0 | Shard : Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L585) |
| terrain_hit_cooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L591) |

### Horn Toss
- ID: `magnataur_horn_toss` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9289)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30; mana: 100; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Horn_Toss).
- Nuke / Magical; Enemy/Area; base; 325 (damage); area=325 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.75 (stun_duration); area=325 [radius]; **contradicted**; AbilityDescription.
- Reposition; Enemy/Area; base; —; duration=0.6 [air_duration]; area=325 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=325 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L277) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L281) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L271) |
| damage | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L287) |
| radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L288) |
| air_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L293) |
| air_height | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L294) |
| slow_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L295) |
| pull_offset | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L296) |
| destination_offset | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L297) |
| pull_angle | 230 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L298) |
| horn_toss_slow_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L299) |
| stun_duration | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L300) |

### Solid Core
- ID: `magnataur_solid_core` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9296)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SlowResistance; Caster/Single; base; 24 (slow_resistance); **verified**; AbilityDescription.
- KnockbackResistance; Caster/Single; base; 50 (knockback_reduction); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| knockback_reduction | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L723) |
| slow_resistance | 24 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L724) |

### Reverse Polarity
- ID: `magnataur_reverse_polarity` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9283)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 115; mana: 150 / 225 / 300; range: 410 / 410 / 410; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Pull; Enemy/Area; base; —; area=430 [pull_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 100 / 200 / 300 (polarity_damage); area=430 [pull_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 2.5 / 3 / 3.5 (hero_stun_duration); area=430 [pull_radius]; **verified**; AbilityDescription.
- AllAttributes; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_magnus_reverse_polarity_stats'} / 15; 14 (stats_per_stack); duration=20 [stat_buff_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_magnus_reverse_polarity_stats'} / 15; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Magnus#Reverse_Polarity).
- Interrupt; Enemy/Area; base; —; area=430 [pull_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 115 | Facet special_bonus_facet_magnataur_reverse_reverse_polarity: Replace 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L634) |
| AbilityManaCost | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L623) |
| AbilityCastRange | 410 / 410 / 410 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L624) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L620) |
| pull_radius | 430 | Facet special_bonus_facet_magnataur_reverse_reverse_polarity: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L640) |
| polarity_damage | 100 / 200 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L663) |
| hero_stun_duration | 2.5 / 3 / 3.5 | Talent special_bonus_unique_magnus_5: Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L668) |
| stat_buff_duration | 0 | Talent special_bonus_unique_magnus_reverse_polarity_stats: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L679) |
| stats_per_stack | 0 | Talent special_bonus_unique_magnus_reverse_polarity_stats: Delta 14 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_magnataur.txt#L684) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
