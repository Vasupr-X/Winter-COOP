# Tidehunter

ID: 29 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=29), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Tidehunter). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Устойчивость и массовый контроль как стратегический резерв команды.
- **Свобода применения и контригра:** Выбирать момент Ravage и позицию; растягивать команду и вынудить раннее использование.
- **Урок для кастомок:** Большой эффект ценен, когда доступность и подготовка меняют всё столкновение.

## Исходные параметры (Valve API)
- STR 25 + 3.7; AGI 15 + 1.5; INT 20 + 1.7.
- HP 700; mana 315; атака 50–56; броня 2.5; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Durable, Disabler, Nuker, Carry. Facets в API: 0.

## Таланты
- Уровень 10: +10% Anchor Smash Damage Reduction — `special_bonus_unique_tidehunter_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L59)).
- Уровень 10: +20% Gush Slow — `special_bonus_unique_tidehunter_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L60)).
- Уровень 15: +90 Gush Damage — `special_bonus_unique_tidehunter_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L61)).
- Уровень 15: -15s Ravage Cooldown — `special_bonus_unique_tidehunter_ravage_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L62)).
- Уровень 20: Kraken Shell Cleanse triggers Anchor Smash — `special_bonus_unique_tidehunter_smash_on_blubber` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L63)).
- Уровень 20: -4 Gush Armor — `special_bonus_unique_tidehunter` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L64)).
- Уровень 25: +1s Ravage Stun Duration — `special_bonus_unique_tidehunter_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L65)).
- Уровень 25: Anchor Smash affects buildings — `special_bonus_unique_tidehunter_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L66)).

## Способности и дополнительные действия

### Gush
- ID: `tidehunter_gush` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3687)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 12; mana: 100; range: 700; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 160 / 220 / 280 (gush_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -40 / -40 / -40 / -40 (movement_speed); duration=4 [AbilityDuration]; **verified**; AbilityDescription.
- Armor; Enemy/Single; base; 3 / 4 / 5 / 6 (negative_armor); duration=4 [AbilityDuration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 100 / 160 / 220 / 280 (gush_damage); area=— [aoe_scepter]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; -40 / -40 / -40 / -40 (movement_speed); duration=4 [AbilityDuration]; area=— [aoe_scepter]; **verified**; AbilityDescription.
- Armor; Enemy/Area; {'kind': 'Scepter'}; 3 / 4 / 5 / 6 (negative_armor); duration=4 [AbilityDuration]; area=— [aoe_scepter]; **verified**; AbilityDescription.
- Vision; —/—; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tidehunter#Gush).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L515) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L520) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L510) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L511) |
| AbilityDuration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L516) |
| gush_damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_tidehunter_2: Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L526) |
| projectile_speed | 2500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L531) |
| movement_speed | -40 / -40 / -40 / -40 % | Talent special_bonus_unique_tidehunter_5: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L532) |
| negative_armor | 3 / 4 / 5 / 6 | Talent special_bonus_unique_tidehunter: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L537) |
| speed_scepter | — | Scepter : Delta 1500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L542) |
| aoe_scepter | — | Scepter : Delta 260 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L546) |
| cooldown_scepter | — | Scepter : Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L551) |
| cast_range_scepter | — | Scepter : Delta 2200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L555) |

### Kraken Shell
- ID: `tidehunter_kraken_shell` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3698)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 30; mana: 45; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageBlock / Physical; Caster/Single; base; 15 / 35 / 55 / 75 (damage_reduction); **untested**; AbilityDescription.
- DamageBlock / Physical; Caster/Single; base; 15 / 35 / 55 / 75 (damage_reduction); duration=4 [active_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 40 (active_move_speed_penalty_pct); duration=4 [active_duration]; **untested**; AbilityDescription.
- Dispel / Strong; Caster/Single; base; —; **untested**; AbilityDescription.
- TriggersAbility / tidehunter_anchor_smash; Enemy/—; {'kind': 'Talent', 'name': 'special_bonus_unique_tidehunter_smash_on_blubber'} / 20; — (smash_on_purge); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L588) |
| AbilityManaCost | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L582) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L577) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L578) |
| damage_reduction | 15 / 35 / 55 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L592) |
| creep_reduction_penalty_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L601) |
| active_pct_effectiveness | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L602) |
| active_move_speed_penalty_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L603) |
| active_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L604) |
| damage_cleanse | 600 / 550 / 500 / 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L606) |
| damage_reset_interval | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L607) |
| smash_on_purge | — | Talent special_bonus_unique_tidehunter_smash_on_blubber: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L608) |

### Anchor Smash
- ID: `tidehunter_anchor_smash` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3708)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 7 / 6 / 5 / 4; mana: 40 / 45 / 50 / 55; range: 0; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 50 / 100 / 150 / 200 (attack_damage); area=225 [additional_range]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Area; base; -25 / -30 / -35 / -40 (damage_reduction); duration=6 / 6 / 6 / 6 [reduction_duration]; area=225 [additional_range]; **verified**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tidehunter#Anchor_Smash).
- AffectsBuildings; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_tidehunter_10'} / 25; 50 (building_pct_damage); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 / 6 / 5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L637) |
| AbilityManaCost | 40 / 45 / 50 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L641) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L633) |
| attack_damage | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L647) |
| damage_reduction | -25 / -30 / -35 / -40 % | Talent special_bonus_unique_tidehunter_3: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L653) |
| reduction_duration | 6 / 6 / 6 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L661) |
| targets_buildings | 0 | Talent special_bonus_unique_tidehunter_10: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L663) |
| building_pct_damage | 0 | Talent special_bonus_unique_tidehunter_10: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L668) |
| additional_range | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L677) |

### Dead in the Water
- ID: `tidehunter_dead_in_the_water` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3730)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 35; mana: 110; range: 350; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Leash; Enemy/Single; base; 10 (duration); **untested**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=10 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (max_movement_speed); duration=10 [duration]; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=10 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tidehunter#Dead_in_the_Water).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Leash#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L816) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L824) |
| AbilityCastRange | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L809) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L810) |
| attacks_to_destroy | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L830) |
| max_movement_speed | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L831) |
| chain_length | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L832) |
| duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L833) |
| projectile_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L834) |

### Ravage
- ID: `tidehunter_ravage` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3717)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 150 / 145 / 140; mana: 125 / 225 / 325; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 275 / 365 / 455 (AbilityDamage); area=1250 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 2 / 2.2 / 2.4 (duration); area=1250 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=1250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 150 / 145 / 140 | Talent special_bonus_unique_tidehunter_ravage_cooldown: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L726) |
| AbilityManaCost | 125 / 225 / 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L720) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L707) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L708) |
| AbilityDamage | 275 / 365 / 455 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L716) |
| radius | 1250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L731) |
| speed | 725 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L736) |
| duration | 2 / 2.2 / 2.4 | Talent special_bonus_unique_tidehunter_7: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L737) |

### Leviathan's Catch
- ID: `tidehunter_leviathans_catch` | слот 6 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3772)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 2 (fish_attack_range); **verified**; AbilityDescription.
- DamageBlock / Physical; Caster/Single; base; 1 (fish_damage_block); **verified**; AbilityDescription.
- MaxHealth; Caster/Single; base; 5 (fish_health_bonus); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| fish_duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L868) |
| fish_attack_range | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L870) |
| fish_damage_block | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L871) |
| fish_health_bonus | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L872) |
| fish_model_scale | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L873) |
| max_fish_spawn_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L874) |
| health_bar_offset_base | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L876) |
| health_bar_offset_per_level | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tidehunter.txt#L877) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
