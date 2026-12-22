# Lone Druid

ID: 80 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=80), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lone_Druid). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Два постоянных тела, отдельное оснащение и распределённый риск.
- **Свобода применения и контригра:** Балансировать развитие и позиционирование героя и медведя; давить на слабый узел.
- **Урок для кастомок:** Разные тела и инвентари создают асимметричное управление.

## Исходные параметры (Valve API)
- STR 20 + 2.7; AGI 22 + 2.8; INT 13 + 1.4.
- HP 600; mana 231; атака 44–48; броня 3.6666667; MR 25; MS 300; BAT 1.6; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +5s True Form Duration — `special_bonus_unique_lone_druid_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L44)).
- Уровень 10: +20 Entangle Root Damage Per Second — `special_bonus_unique_lone_druid_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L45)).
- Уровень 15: -4s Savage Roar Cooldown — `special_bonus_unique_lone_druid_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L46)).
- Уровень 15: +12 Agility — `special_bonus_agility_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L47)).
- Уровень 20: +125 Savage Roar Radius — `special_bonus_unique_lone_druid_savage_roar_aoe` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L48)).
- Уровень 20: +55 Attack Speed — `special_bonus_attack_speed_55` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L49)).
- Уровень 25: True Form provides 70% Slow Resistance — `special_bonus_unique_lone_druid_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L50)).
- Уровень 25: +0.6s Entangle Root Duration — `special_bonus_unique_lone_druid_entangle_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L51)).

## Способности и дополнительные действия

### Entangle
- ID: `lone_druid_entangle` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7387)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 20 / 19 / 18 / 17; mana: 60; range: 700; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Single; base; 1.2 / 1.6 / 2 / 2.4 (entangle_duration); **verified**; AbilityDescription.
- Root; Enemy/Area; {'kind': 'Scepter'}; 1.2 / 1.6 / 2 / 2.4 (entangle_duration); area=450 [active_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 90 (damage); duration=1.2 / 1.6 / 2 / 2.4 [entangle_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Scepter'}; 90 (damage); duration=1.2 / 1.6 / 2 / 2.4 [entangle_duration]; area=450 [active_radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=1.2 / 1.6 / 2 / 2.4 [entangle_duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=450 [active_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 19 / 18 / 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L965) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L954) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L945) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L946) |
| active_radius | 350 | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L969) |
| counter_duration | 7 / 8 / 9 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L977) |
| lone_druid_counters_applied_tooltip | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L978) |
| hits_required | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L979) |
| hits_incremented_on_active | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L983) |
| lone_druid_buff_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L987) |
| nostack_protection | 1 | Scepter : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L991) |
| root_heroes_on_cast | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L996) |
| entangle_duration | 1.2 / 1.6 / 2 / 2.4 | Talent special_bonus_unique_lone_druid_entangle_duration: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L1003) |
| damage | 90 | Talent special_bonus_unique_lone_druid_1: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L1008) |

### Spirit Link
- ID: `lone_druid_spirit_link` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7400)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 15 / 30 / 45 / 60 (bonus_movement_speed_druid); **verified**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 20 / 40 / 60 / 80 (bonus_movement_speed_bear); **verified**; AbilityDescription.
- Lifesteal; Caster/Single; base; 15 / 30 / 45 / 60 (lifesteal_percent); **contradicted**; AbilityDescription.
- Lifesteal; Owned/Single; base; 15 / 30 / 45 / 60 (lifesteal_percent); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L469) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L473) |
| bonus_movement_speed_druid | 15 / 30 / 45 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L452) |
| bonus_movement_speed_bear | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L456) |
| lifesteal_percent | 15 / 30 / 45 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L460) |
| creep_lifesteal_penalty | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L464) |
| lifesteal_both_ways | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L465) |
| duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L467) |
| active_bonus | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L468) |

### Savage Roar
- ID: `lone_druid_savage_roar` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7430)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 29 / 26 / 23 / 20; mana: 50; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Fear; Enemy/Area; base; 1.1 / 1.4 / 1.7 / 2 (duration); area=350 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 20 (bonus_speed); duration=1.1 / 1.4 / 1.7 / 2 [duration]; area=350 [radius]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Shard'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#Savage_Roar).
- Dispel / Basic; Owned/Single; {'kind': 'Shard'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#Savage_Roar).
- MoveSpeed; Ally/Area; {'kind': 'Shard'}; — (shard_movement_speed_pct); duration=— [shard_duration]; area=— [shard_radius]; **verified**; AbilityDescription.
- AttackSpeed; Ally/Area; {'kind': 'Shard'}; — (shard_attack_speed); duration=— [shard_duration]; area=— [shard_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=350 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).
- CastableWhileDisabled; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 29 / 26 / 23 / 20 | Talent special_bonus_unique_lone_druid_4: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L587) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L555) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L546) |
| radius | 350 | Talent special_bonus_unique_lone_druid_savage_roar_aoe: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L561) |
| bonus_speed | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L567) |
| duration | 1.1 / 1.4 / 1.7 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L568) |
| only_affects_player_units | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L569) |
| shard_radius | — | Shard : Delta 700 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L570) |
| shard_movement_speed_pct | — % | Shard : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L575) |
| shard_attack_speed | — | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L579) |
| shard_duration | — | Shard : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L583) |

### Summon Spirit Bear
- ID: `lone_druid_spirit_bear` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7341)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 120; mana: 100; range: 0; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; **verified**; AbilityDescription.
- Nuke / Pure; Caster/Single; base; 20 (backlash_damage); **untested**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#Summon_Spirit_Bear).
- Disarm; Owned/Single; base; —; **untested**; AbilityDescription.
- Heal; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#Summon_Spirit_Bear).
- ManaRestore; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#Summon_Spirit_Bear).
- GrantsItem; Owned/Single; base; —; **untested**; AbilityDescription.
- Teleport; Owned/Single; base; —; **untested**; External.
- AffectsBuildings; —/—; base; —; **untested**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L333) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L327) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L319) |
| bear_hp | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L341) |
| bear_regen_tooltip | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L342) |
| bear_bat | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L343) |
| bear_armor | -1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L347) |
| backlash_damage | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L352) |
| bear_movespeed | 310 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L356) |
| bear_magic_resistance | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L360) |
| scepter_gained_cooldown | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L374) |
| bear_attack_leash_range | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L376) |
| strength_gain_tooltip | 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L381) |
| agility_gain_tooltip | 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L382) |
| intelligence_gain_tooltip | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L383) |

### True Form
- ID: `lone_druid_true_form` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7449)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 60 / 55 / 50; mana: 80; range: 0; cast point: 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=25 [duration]; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 1.933 (transformation_time); **verified**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#True_Form).
- Armor; Caster/Single; base; 10 / 15 / 20 (bonus_armor); duration=25 [duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 50 / 90 / 130 (bonus_attack_damage); duration=25 [duration]; **verified**; AbilityDescription.
- MaxHealth; Caster/Single; base; 500 / 1000 / 1500 (bonus_hp); duration=25 [duration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; —; duration=25 [duration]; **verified**; AbilityDescription.
- SlowResistance; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_lone_druid_8'} / 25; 70 (bonus_slow_resistance); duration=25 [duration]; **verified**; AbilityDescription.
- CooldownReset; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lone_Druid#True_Form).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 / 55 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L692) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L659) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L655) |
| bonus_armor | 10 / 15 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L665) |
| bonus_hp | 500 / 1000 / 1500 | Facet special_bonus_facet_lone_druid_unbearable: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L670) |
| bonus_attack_damage | 50 / 90 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L675) |
| duration | 25 | Talent special_bonus_unique_lone_druid_2: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L685) |
| transformation_time | 1.933 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L691) |
| bonus_slow_resistance | 0 | Talent special_bonus_unique_lone_druid_8: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lone_druid.txt#L701) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
