# Bounty Hunter

ID: 62 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=62), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Bounty_Hunter). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Информация и награды за охоту связывают невидимость с экономикой.
- **Свобода применения и контригра:** Выбирать маршрут, цели Track и момент раскрытия; обзор и защита отмеченных союзников.
- **Урок для кастомок:** Экономическая роль разведчика должна иметь содержательные боевые решения.

## Исходные параметры (Valve API)
- STR 19 + 2.5; AGI 21 + 2.6; INT 20 + 1.9.
- HP 580; mana 315; атака 54–62; броня 8.5; MR 25; MS 325; BAT 1.5; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +0.35s Shuriken Toss Slow — `special_bonus_unique_bounty_hunter_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L52)).
- Уровень 10: +30 Damage — `special_bonus_attack_damage_30` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L53)).
- Уровень 15: -20% Damage Taken in Shadow Walk — `special_bonus_unique_bounty_hunter_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L54)).
- Уровень 15: +50 Track Gold — `special_bonus_unique_bounty_hunter_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L55)).
- Уровень 20: +160 Shuriken Toss Damage — `special_bonus_unique_bounty_hunter_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L56)).
- Уровень 20: +50 Jinada Gold Steal — `special_bonus_unique_bounty_hunter` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L57)).
- Уровень 25: Track Grants Shared Vision — `special_bonus_unique_bounty_hunter_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L58)).
- Уровень 25: No Cooldown on Jinada — `special_bonus_unique_bounty_hunter_jinada_no_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L59)).

## Способности и дополнительные действия

### Shuriken Toss
- ID: `bounty_hunter_shuriken_toss` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5705)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 5; mana: 75 / 85 / 95 / 105; range: 375 / 425 / 475 / 525; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 170 / 240 / 310 (bonus_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (slow); duration=0.35 [slow_duration]; **verified**; AbilityDescription.
- TriggersAbility / bounty_hunter_jinada; Enemy/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L345) |
| AbilityManaCost | 75 / 85 / 95 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L346) |
| AbilityCastRange | 375 / 425 / 475 / 525 | Scepter : Replace 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L391) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L344) |
| bonus_damage | 100 / 170 / 240 / 310 | Talent special_bonus_unique_bounty_hunter_2: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L358) |
| speed | 1000 / 1000 / 1000 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L363) |
| bounce_aoe | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L364) |
| slow_duration | 0.35 | Talent special_bonus_unique_bounty_hunter_5: Delta 0.35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L368) |
| scepter_cooldown | — | Scepter : Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L373) |
| passthrough_width | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L382) |
| cast_range | 375 / 425 / 475 / 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L388) |
| slow | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L389) |

### Jinada
- ID: `bounty_hunter_jinada` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5714)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic / Building; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 9 / 7 / 5 / 3; mana: 0; range: 150; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 70 / 105 / 140 / 175 (bonus_damage); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Bounty; Caster/Single; base; 15 / 22 / 29 / 36 (gold_steal); **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bounty_Hunter#Jinada).
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bounty_Hunter#Jinada).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 7 / 5 / 3 | Talent special_bonus_unique_bounty_hunter_jinada_no_cooldown: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L434) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L413) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L414) |
| bonus_damage | 70 / 105 / 140 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L425) |
| gold_steal | 15 / 22 / 29 / 36 | Talent special_bonus_unique_bounty_hunter: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L429) |

### Shadow Walk
- ID: `bounty_hunter_wind_walk` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5719)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 18 / 17 / 16 / 15; mana: 50; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=20 / 25 / 30 / 35 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=20 / 25 / 30 / 35 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 9 / 12 / 15 / 18 (bonus_move_speed_pct); duration=20 / 25 / 30 / 35 [duration]; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.9 / 1.1 / 1.3 / 1.5 (stun_duration); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.
- DamageReduction; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_bounty_hunter_9'} / 15; 20 (damage_reduction_pct); duration=20 / 25 / 30 / 35 [duration]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 17 / 16 / 15 | Shard : Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L479) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L467) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L463) |
| AbilityChargeRestoreTime | — | Shard : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L484) |
| duration | 20 / 25 / 30 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L473) |
| fade_time | 1 / 0.75 / 0.5 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L474) |
| stun_duration | 0.9 / 1.1 / 1.3 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L475) |
| ally_fade_time | — | Shard : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L488) |
| damage_reduction_pct | 0 | Talent special_bonus_unique_bounty_hunter_9: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L492) |
| bonus_move_speed_pct | 9 / 12 / 15 / 18 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L497) |

### Friendly Shadow
- ID: `bounty_hunter_wind_walk_ally` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5728)
- Режим: UnitTarget / Immediate / IgnoreChannel / NotLearnable; цель: Friendly / Hero; тип урона: —; immunity: AlliesYesEnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 15; mana: 50; range: 650; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / bounty_hunter_wind_walk; Ally/Single; base; 0.5 (fade_time); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L528) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L527) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L520) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L523) |
| fade_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L533) |

### Big Game Hunter
- ID: `bounty_hunter_big_game_hunter` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5769)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Bounty; Caster/Single; base; 20 (kill_assist_gold_bonus_percent); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| kill_assist_gold_bonus_percent | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L676) |

### Track
- ID: `bounty_hunter_track` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5734)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 6 / 5 / 4; mana: 50; range: 1000; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TrueSight; Enemy/Single; base; —; duration=25 [duration]; **verified**; AbilityDescription.
- Vision; Enemy/Single; base; —; duration=25 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bounty_Hunter#Track).
- DamageAmplification; Enemy/Single; base; 6 / 10 / 14 (target_damage_amp); duration=25 [duration]; **verified**; AbilityDescription.
- Bounty; Caster/Single; base; 80 / 160 / 240 (bonus_gold_self); **untested**; AbilityDescription.
- Bounty; Ally/Area; base; 40 / 80 / 120 (bonus_gold); area=1200 [bonus_gold_radius]; **untested**; AbilityDescription.
- Vision; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_bounty_hunter_8'} / 25; —; duration=25 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 6 / 5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L566) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L567) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L562) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L563) |
| target_damage_amp | 6 / 10 / 14 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L573) |
| bonus_gold_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L574) |
| bonus_gold_self | 80 / 160 / 240 | Talent special_bonus_unique_bounty_hunter_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L579) |
| bonus_gold | 40 / 80 / 120 | Talent special_bonus_unique_bounty_hunter_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L584) |
| duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L589) |
| gold_steal | 0.3 / 0.4 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt#L590) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
