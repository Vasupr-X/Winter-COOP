# Juggernaut

ID: 8 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=8), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Juggernaut). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Чередование защитного вращения, поддержки и автоматических атак укладывается в окна боя.
- **Свобода применения и контригра:** Выбор момента Blade Fury и изоляции для Omnislash; уничтожать Ward, менять плотность.
- **Урок для кастомок:** Лечащая сущность создаёт отдельный объект взаимной защиты.

## Исходные параметры (Valve API)
- STR 20 + 2; AGI 32 + 2.8; INT 14 + 1.4.
- HP 600; mana 243; атака 54–56; броня 5.3333335; MR 25; MS 305; BAT 1.4; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Escape. Facets в API: 0.

## Таланты
- Уровень 10: -12s Healing Ward Cooldown — `special_bonus_unique_juggernaut_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L57)).
- Уровень 10: -1s Bladeform Stack Gain Interval — `special_bonus_unique_juggernaut_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L58)).
- Уровень 15: -15s Omnislash Cooldown — `special_bonus_unique_juggernaut_omnislash_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L59)).
- Уровень 15: 45 Movement Speed During Blade Fury — `special_bonus_unique_juggernaut_blade_fury_movespeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L60)).
- Уровень 20: +15% Blade Dance Crit Damage — `special_bonus_unique_juggernaut_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L61)).
- Уровень 20: -3s Blade Fury Cooldown — `special_bonus_unique_juggernaut_blade_fury_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L62)).
- Уровень 25: +1s Omnislash Duration — `special_bonus_unique_juggernaut_omnislash_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L63)).
- Уровень 25: +40% Blade Dance Lifesteal — `special_bonus_unique_juggernaut_blade_dance_lifesteal` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L64)).

## Способности и дополнительные действия

### Blade Fury
- ID: `juggernaut_blade_fury` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1615)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 26 / 22 / 18; mana: 110; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 85 / 115 / 145 / 175 (blade_fury_damage); duration=5 [duration]; area=260 [blade_fury_radius]; **verified**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; duration=5 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 80 (immunity_resist); duration=5 [duration]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_juggernaut_blade_fury_movespeed'} / 15; 45 (bonus_movespeed); duration=5 [duration]; **untested**; AbilityDescription.
- Disarm; Caster/Single; base; 5 (duration); **untested**; External.
- AttackWhileMoving; Caster/Single; {'kind': 'Scepter'}; —; duration=5 [duration]; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Scepter'}; 75 (scepter_attack_damage_pct); duration=5 [duration]; **untested**; AbilityDescription.
- ItemPotency; Caster/Single; {'kind': 'Scepter'}; 75 (scepter_attack_damage_pct); duration=5 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 26 / 22 / 18 | Talent special_bonus_unique_juggernaut_blade_fury_cooldown: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L432) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L408) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L400) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L401) |
| blade_fury_damage | 85 / 115 / 145 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L414) |
| blade_fury_damage_tick | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L418) |
| blade_fury_radius | 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L423) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L428) |
| bonus_movespeed | 0 | Talent special_bonus_unique_juggernaut_blade_fury_movespeed: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L437) |
| scepter_attack_damage_pct | 0 | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L455) |
| immunity_resist | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L462) |

### Healing Ward
- ID: `juggernaut_healing_ward` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1628)
- Режим: Aoe / Point; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 60; mana: 110; range: 350; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=18 / 20 / 22 / 24 [AbilityDuration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; base; 2 / 3 / 4 / 5 (healing_ward_heal_amount); duration=18 / 20 / 22 / 24 [AbilityDuration]; area=400 [healing_ward_aura_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | Talent special_bonus_unique_juggernaut_5: Delta -12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L503) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L491) |
| AbilityCastRange | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L482) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L483) |
| AbilityDuration | 18 / 20 / 22 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L487) |
| healing_ward_heal_amount | 2 / 3 / 4 / 5 % | Shard : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L497) |
| healing_ward_aura_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L509) |
| healing_ward_movespeed_tooltip | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L515) |
| healing_ward_bonus_health | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L519) |
| healing_ward_hits_to_kill_tooltip | 1 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L525) |

### Blade Dance
- ID: `juggernaut_blade_dance` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1637)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 140 / 160 / 180 / 200 (blade_dance_crit_mult); **verified**; AbilityDescription.
- Lifesteal; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_juggernaut_blade_dance_lifesteal'} / 25; 40 (blade_dance_lifesteal); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| blade_dance_crit_chance | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L370) |
| blade_dance_crit_mult | 140 / 160 / 180 / 200 % | Talent special_bonus_unique_juggernaut_4: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L371) |
| blade_dance_lifesteal | 0 | Talent special_bonus_unique_juggernaut_blade_dance_lifesteal: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L376) |

### Bladeform
- ID: `juggernaut_bladeform` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1661)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Agility; Caster/Single; base; 2.5 (agi_bonus_pct_per_stack); **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 1 (movement_speed_pct_per_stack); **untested**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| max_stacks | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L677) |
| stack_gain_time | 2 | Talent special_bonus_unique_juggernaut_3: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L678) |
| agi_bonus_pct_per_stack | 2.5 % | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L685) |
| movement_speed_pct_per_stack | 1 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L691) |
| linger_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L692) |

### Omnislash
- ID: `juggernaut_omni_slash` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1642)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 120; mana: 200 / 275 / 350; range: 450; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invulnerability; Caster/Single; base; —; duration=3 / 3.25 / 3.5 [duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 40 (bonus_attack_speed); duration=3 / 3.25 / 3.5 [duration]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 25 / 30 / 35 (bonus_damage); duration=3 / 3.25 / 3.5 [duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Juggernaut#Omnislash).
- ExtraAttack; Enemy/Area; base; —; duration=3 / 3.25 / 3.5 [duration]; area=425 [omni_slash_radius]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=3 / 3.25 / 3.5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Juggernaut#Omnislash).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Juggernaut#Omnislash).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 | Talent special_bonus_unique_juggernaut_omnislash_cooldown: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L594) |
| AbilityManaCost | 200 / 275 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L564) |
| AbilityCastRange | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L586) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L555) |
| attack_rate_multiplier | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L574) |
| bonus_damage | 25 / 30 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L575) |
| bonus_attack_speed | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L576) |
| duration | 3 / 3.25 / 3.5 | Talent special_bonus_unique_juggernaut_omnislash_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L577) |
| omni_slash_radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_juggernaut.txt#L582) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
