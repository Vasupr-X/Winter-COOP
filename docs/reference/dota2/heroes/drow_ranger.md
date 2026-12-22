# Drow Ranger

ID: 6 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=6), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дистанция и недопущение контакта поддерживают стрелковую эффективность.
- **Свобода применения и контригра:** Выбирать позицию и направление Multishot; сокращать дистанцию и вынуждать двигаться.
- **Урок для кастомок:** Урон зависит от положения, а не только от набора характеристик.

## Исходные параметры (Valve API)
- STR 16 + 1.9; AGI 24 + 2.8; INT 15 + 1.7.
- HP 520; mana 255; атака 51–58; броня 4; MR 25; MS 310; BAT 1.7; range 625. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: -18% Frost Arrows Mana Cost — `special_bonus_unique_drow_ranger_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L56)).
- Уровень 10: +1 Multishot Arrow Per Wave — `special_bonus_unique_drow_ranger_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L57)).
- Уровень 15: +75 Attack Range — `special_bonus_attack_range_75` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L58)).
- Уровень 15: -6s Multishot Cooldown — `special_bonus_unique_drow_ranger_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L59)).
- Уровень 20: 50% Gust Self Movement Speed — `special_bonus_unique_drow_ranger_gust_selfmovespeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L60)).
- Уровень 20: +25% Multishot Damage — `special_bonus_unique_drow_ranger_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L61)).
- Уровень 25: +8% Marksmanship Chance — `special_bonus_unique_drow_ranger_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L62)).
- Уровень 25: +2 Multishot Waves — `special_bonus_unique_drow_ranger_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L63)).

## Способности и дополнительные действия

### Frost Arrows
- ID: `drow_ranger_frost_arrows` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2325)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0 / 0 / 0 / 0; mana: 9 / 10 / 11 / 12; range: 625; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Single; base; 12 / 18 / 24 / 30 (damage); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -15 / -25 / -35 / -45 (frost_arrows_movement_speed); duration=1.5 [AbilityDuration]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Single; {'kind': 'Scepter'}; — (shard_bonus_damage_per_stack); duration=— [shard_stack_duration]; **contradicted**; AbilityDescription.
- HealReduction; Enemy/Single; {'kind': 'Scepter'}; — (shard_regen_reduction_pct_per_stack); duration=— [shard_stack_duration]; **verified**; AbilityDescription.
- Stackable / Max:shard_max_stacks; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; — (shard_burst_damage_per_stack); area=— [shard_burst_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; — (shard_burst_move_slow_pct); duration=— [shard_burst_slow_duration]; area=— [shard_burst_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L385) |
| AbilityManaCost | 9 / 10 / 11 / 12 | Talent special_bonus_unique_drow_ranger_7: Percent -18 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L439) |
| AbilityCastRange | 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L380) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L381) |
| AbilityDuration | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L386) |
| frost_arrows_movement_speed | -15 / -25 / -35 / -45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L399) |
| damage | 12 / 18 / 24 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L400) |
| shard_regen_reduction_pct_per_stack | — % | Scepter : Delta 13 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L405) |
| shard_bonus_damage_per_stack | — | Scepter : Delta 22 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L409) |
| shard_stack_duration | — | Scepter : Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L413) |
| shard_burst_radius | — | Scepter : Delta 650 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L417) |
| shard_burst_damage_per_stack | — | Scepter : Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L422) |
| shard_burst_move_slow_pct | — % | Scepter : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L427) |
| shard_burst_slow_duration | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L431) |
| shard_max_stacks | — | Scepter : Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L435) |

### Gust
- ID: `drow_ranger_wave_of_silence` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2351)
- Режим: Point; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 55; range: 900; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Gust).
- Silence; Enemy/Area; base; 3 / 4 / 5 / 6 (silence_duration); area=250 [wave_width]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 450 (knockback_distance_max); duration=0.6 / 0.7 / 0.8 / 0.9 [knockback_duration]; area=250 [wave_width]; **untested**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=3 / 4 / 5 / 6 [silence_duration]; area=250 [wave_width]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_drow_ranger_gust_selfmovespeed'} / 20; 50 (bonus_movespeed); duration=3 / 4 / 5 / 6 [silence_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L594) |
| AbilityManaCost | 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L598) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L565) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L566) |
| wave_speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L577) |
| wave_width | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L578) |
| silence_duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L583) |
| knockback_distance_max | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L584) |
| knockback_duration | 0.6 / 0.7 / 0.8 / 0.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L585) |
| knockback_duration_min | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L586) |
| wave_length | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L588) |
| bonus_movespeed | 0 | Talent special_bonus_unique_drow_ranger_gust_selfmovespeed: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L589) |
| gust_reveals_invis | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L607) |

### Multishot
- ID: `drow_ranger_multishot` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2341)
- Режим: Point / Directional / Channelled; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 70 / 85 / 100 / 115; range: 0; cast point: 0; channel: 1.75.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 80 / 100 / 120 / 140 (arrow_damage_pct); duration=1.75 [AbilityChannelTime]; area=475 [arrow_range_base]; **verified**; AbilityDescription.
- TriggersAbility / drow_ranger_frost_arrows; Enemy/Area; base; —; area=475 [arrow_range_base]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 35 (multishot_movespeed); duration=1.75 [AbilityChannelTime]; **contradicted**; AbilityDescription.
- ActsWhileChannelling; —/—; base; —; **untested**; AbilityDescription.
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Multishot).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | Talent special_bonus_unique_drow_ranger_6: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L502) |
| AbilityManaCost | 70 / 85 / 100 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L474) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L467) |
| AbilityChannelTime | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L468) |
| wave_count | 3 | Talent special_bonus_unique_drow_ranger_8: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L480) |
| arrow_count_per_wave | 4 | Talent special_bonus_unique_drow_ranger_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L485) |
| arrow_damage_pct | 80 / 100 / 120 / 140 % | Talent special_bonus_unique_drow_ranger_1: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L491) |
| arrow_width | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L496) |
| arrow_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L497) |
| arrow_range_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L498) |
| arrow_range_base | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L499) |
| arrow_angle | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L500) |
| bypass_block | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L501) |
| multishot_movespeed | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L507) |

### Glacier
- ID: `drow_ranger_glacier` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2377)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 25; mana: 50; range: 400; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Knockback; Enemy/—; base; 225 (knockback_distance); duration=0.1 [knockback_duration]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Glacier).
- Wall; —/—; base; —; duration=8 [shard_duration]; **untested**; AbilityDescription.
- Vision; —/—; base; —; duration=8 [shard_duration]; **verified**; AbilityDescription.
- Evasion; —/—; base; —; duration=8 [shard_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Glacier).
- AttackRange; Caster/Single; base; 200 (attack_range_bonus); duration=8 [shard_duration]; **verified**; AbilityDescription.
- AttackRange; Ally/Area; base; 200 (attack_range_bonus); duration=8 [shard_duration]; area=180 [shard_width]; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 25 (damage_bonus); duration=8 [shard_duration]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=8 [shard_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Glacier).
- UnobstructedMovement; Caster/Single; base; —; duration=8 [shard_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Drow_Ranger#Glacier).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L703) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L708) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L698) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L699) |
| shard_width | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L714) |
| shard_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L715) |
| shard_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L716) |
| shard_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L717) |
| shard_angle_step | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L718) |
| shard_distance | 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L719) |
| end_height | 128 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L721) |
| hilltop_offset | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L722) |
| ramp_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L723) |
| attack_range_bonus | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L724) |
| knockback_duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L726) |
| knockback_distance | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L727) |
| knockback_height | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L728) |
| z_speed_override | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L729) |
| damage_bonus | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L730) |

### Precision Aura
- ID: `drow_ranger_trueshot` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2358)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Agility; Caster/Single; base; 10 (trueshot_agi_bonus); **contradicted**; AbilityDescription.
- Agility; Ally/Area; base; 10 (trueshot_agi_bonus); area=1200 [radius]; **contradicted**; ClientTest.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L631) |
| trueshot_agi_bonus | 10 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L636) |
| trueshot_agi_bonus_allies_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L641) |

### Marksmanship
- ID: `drow_ranger_marksmanship` | слот 6 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2363)
- Режим: Passive; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 60 / 75 / 90 (bonus_damage); **contradicted**; AbilityDescription.
- ArmorPiercing; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| chance | 30 / 35 / 40 % | Talent special_bonus_unique_drow_ranger_3: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L669) |
| bonus_damage | 60 / 75 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L674) |
| disable_range | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_drow_ranger.txt#L675) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
