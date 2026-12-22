# Winter Wyvern

ID: 112 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=112), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Вражеская команда может сама стать оружием; заморозка союзника меняет тип риска.
- **Свобода применения и контригра:** Выбирать плотность вокруг Curse и подходящий момент Embrace; рассредоточение, магическое давление.
- **Урок для кастомок:** Дружественный огонь создаёт контригру только при понятном контроле и сроке.

## Исходные параметры (Valve API)
- STR 22 + 2.5; AGI 16 + 1.7; INT 26 + 3.6.
- HP 640; mana 387; атака 42–49; броня 3.6666667; MR 25; MS 285; BAT 1.7; range 450. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +15 Cold Embrace Base Heal Per Second — `special_bonus_unique_winter_wyvern_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L56)).
- Уровень 10: +30 Damage — `special_bonus_attack_damage_30` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L57)).
- Уровень 15: +3s Arctic Burn Debuff Duration — `special_bonus_unique_winter_wyvern_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L58)).
- Уровень 15: +175 Splinter Blast Shatter Radius — `special_bonus_unique_winter_wyvern_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L59)).
- Уровень 20: +10% Arctic Burn Slow — `special_bonus_unique_winter_wyvern_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L60)).
- Уровень 20: +90 Splinter Blast Damage — `special_bonus_unique_winter_wyvern_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L61)).
- Уровень 25: +60 Winter's Curse Attack Speed  — `special_bonus_unique_winter_wyvern_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L62)).
- Уровень 25: Splinter Blast 1s Stun — `special_bonus_unique_winter_wyvern_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L63)).

## Способности и дополнительные действия

### Arctic Burn
- ID: `winter_wyvern_arctic_burn` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10628)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 29 / 26 / 23 / 20; mana: 100 / 105 / 110 / 115; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- UnobstructedMovement; Caster/Single; base; —; duration=7 / 8 / 9 / 10 [duration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 250 / 275 / 300 / 325 (attack_range_bonus); duration=7 / 8 / 9 / 10 [duration]; **verified**; AbilityDescription.
- CastSpeed; Caster/Single; base; 0.1 (attack_point); duration=7 / 8 / 9 / 10 [duration]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 4 / 6 / 8 / 10 (percent_damage); duration=3 [damage_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 15 / 20 / 25 / 30 (move_slow); duration=3 [damage_duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Scepter'}; — (movement_scepter); **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'Scepter'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Arctic_Burn).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Arctic_Burn).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 29 / 26 / 23 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L276) |
| AbilityManaCost | 100 / 105 / 110 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L280) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L272) |
| duration | 7 / 8 / 9 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L286) |
| attack_range_bonus | 250 / 275 / 300 / 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L287) |
| percent_damage | 4 / 6 / 8 / 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L288) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L289) |
| damage_duration | 3 | Talent special_bonus_unique_winter_wyvern_6: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L290) |
| move_slow | 15 / 20 / 25 / 30 % | Talent special_bonus_unique_winter_wyvern_1: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L297) |
| projectile_speed_bonus | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L302) |
| tree_destruction_radius | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L303) |
| attack_point | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L308) |
| max_attacks | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L309) |
| mana_cost_scepter | — | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L310) |
| movement_scepter | — % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L314) |

### Splinter Blast
- ID: `winter_wyvern_splinter_blast` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10643)
- Режим: UnitTarget / Aoe; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 6; mana: 105 / 115 / 125 / 135; range: 1150; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 160 / 240 / 320 (damage); area=500 [split_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 27 / 30 / 33 / 36 (movespeed_slow_tooltip); duration=4 [slow_duration]; area=500 [split_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_winter_wyvern_4'} / 25; 1 (stun_duration); area=500 [split_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_winter_wyvern_4'} / 25; —; area=500 [split_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L344) |
| AbilityManaCost | 105 / 115 / 125 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L348) |
| AbilityCastRange | 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L339) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L340) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L354) |
| projectile_max_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L355) |
| split_radius | 500 | Talent special_bonus_unique_winter_wyvern_2: Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L356) |
| bonus_movespeed | -27 / -30 / -33 / -36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L362) |
| movespeed_slow_tooltip | 27 / 30 / 33 / 36 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L363) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L364) |
| secondary_projectile_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L365) |
| damage | 80 / 160 / 240 / 320 | Talent special_bonus_unique_winter_wyvern_7: Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L366) |
| stun_duration | 0 | Talent special_bonus_unique_winter_wyvern_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L371) |

### Cold Embrace
- ID: `winter_wyvern_cold_embrace` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10652)
- Режим: UnitTarget; цель: Friendly / Hero / Creep; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 50 / 60 / 70 / 80; range: 850 / 900 / 950 / 1000; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Ally/Single; base; 32 / 40 / 48 / 56 (heal_additive); duration=4 [duration]; **contradicted**; AbilityDescription.
- HealthRegen; Ally/Single; base; 1.5 / 2.5 / 3.5 / 4.5 (heal_percentage); duration=4 [duration]; **untested**; AbilityDescription.
- DamageNegation / Physical; Ally/Single; base; —; duration=4 [duration]; **untested**; AbilityDescription.
- Stun; Ally/Single; base; 4 (duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Cold_Embrace).
- AttackDamage; Ally/Single; {'kind': 'Shard'}; 60 (damage_buff_pct); duration=6 [damage_buff_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L404) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L408) |
| AbilityCastRange | 850 / 900 / 950 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L399) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L400) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L414) |
| heal_additive | 32 / 40 / 48 / 56 | Talent special_bonus_unique_winter_wyvern_5: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L415) |
| heal_percentage | 1.5 / 2.5 / 3.5 / 4.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L420) |
| shard_cooldown_reduction | — | Shard : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L421) |
| tick_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L429) |
| damage_buff_pct | — % | Shard : Replace 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L434) |
| damage_buff_duration | — | Shard : Replace 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L438) |

### Eldwurm's Edda
- ID: `winter_wyvern_eldwurms_edda` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10712)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Intelligence; Caster/Single; base; 25 (tooltip_int_pct); **contradicted**; AbilityDescription.
- AbilityLevel; Caster/Single; base; —; **contradicted**; AbilityDescription.
- GrantsItem; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| tooltip_seconds | 420 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L539) |
| tooltip_int_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L540) |

### Winter's Curse
- ID: `winter_wyvern_winters_curse` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10663)
- Режим: UnitTarget / Aoe / DontProcOtherAbilities; цель: Enemy / Hero / Creep; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 150 / 200 / 250; range: 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Winter's_Curse).
- Stun; Enemy/Single; base; 2 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Winter's_Curse).
- DamageNegation / All; Enemy/Single; base; 100 (damage_reduction); duration=2 [duration]; **contradicted**; AbilityDescription.
- Taunt; Enemy/Area; base; 2 (duration); area=525 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Winter's_Curse).
- DamageNegation / All; Enemy/Area; base; 100 (damage_reduction); duration=2 [duration]; area=525 [radius]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 50 / 65 / 80 (bonus_attack_speed); duration=2 [duration]; area=525 [radius]; **contradicted**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=2 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Winter_Wyvern#Winter's_Curse).
- Interrupt; Enemy/Area; base; —; area=525 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L470) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L474) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L464) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L465) |
| radius | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L480) |
| damage_reduction | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L485) |
| bonus_attack_speed | 50 / 65 / 80 | Talent special_bonus_unique_winter_wyvern_3: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L486) |
| duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L491) |
| max_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L492) |
| bonus_duration_per_hero | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L493) |
| bonus_duration_per_creep | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_winter_wyvern.txt#L494) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
