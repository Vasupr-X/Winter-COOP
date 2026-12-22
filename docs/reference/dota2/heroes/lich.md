# Lich

ID: 31 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=31), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lich). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Замедление и защита создают условия для рикошетирующего ультимейта.
- **Свобода применения и контригра:** Выбирать плотность целей, защищать нужного союзника; разойтись или изменить путь отскока.
- **Урок для кастомок:** Рикошет превращает соседство в правило.

## Исходные параметры (Valve API)
- STR 20 + 2.1; AGI 17 + 1.7; INT 28 + 3.4.
- HP 600; mana 411; атака 52–61; броня 1.8333335; MR 25; MS 290; BAT 1.7; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +10% Frost Shield Damage Reduction — `special_bonus_unique_lich_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L56)).
- Уровень 10: +125 Frost Blast Radius and Area Damage — `special_bonus_unique_lich_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L57)).
- Уровень 15: +0.3s Sinister Gaze Duration — `special_bonus_unique_lich_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L58)).
- Уровень 15: -3.5s Frost Blast Cooldown — `special_bonus_unique_lich_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L59)).
- Уровень 20: 2 Frost Shield Charges — `special_bonus_unique_lich_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L60)).
- Уровень 20: Chain Frost on Death — `special_bonus_unique_lich_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L61)).
- Уровень 25: Frost Shield Provides +50 HP Regen — `special_bonus_unique_lich_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L62)).
- Уровень 25: Chain Frost Unlimited Bounces — `special_bonus_unique_lich_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L63)).

## Способности и дополнительные действия

### Frost Blast
- ID: `lich_frost_nova` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3582)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 7; mana: 105 / 120 / 135 / 150; range: 650; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 40 / 80 / 120 / 160 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 80 / 120 / 160 / 200 (aoe_damage); area=200 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -25 (slow_movement_speed); duration=4 [AbilityDuration]; area=200 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; -30 / -40 / -50 / -60 (slow_attack_speed_primary); duration=4 [AbilityDuration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 | Talent special_bonus_unique_lich_3: Delta -3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L527) |
| AbilityManaCost | 105 / 120 / 135 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L517) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L508) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L509) |
| AbilityDuration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L513) |
| radius | 200 | Talent special_bonus_unique_lich_6: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L532) |
| slow_movement_speed | -25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L538) |
| slow_attack_speed_primary | -30 / -40 / -50 / -60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L539) |
| damage | 40 / 80 / 120 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L540) |
| aoe_damage | 80 / 120 / 160 / 200 | Talent special_bonus_unique_lich_6: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L541) |

### Frost Shield
- ID: `lich_frost_shield` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3608)
- Режим: UnitTarget; цель: Friendly / Hero / Basic / Building; тип урона: Magical; immunity: AlliesYesEnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 25 / 20 / 15; mana: 100 / 110 / 120 / 130; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Ally/Single; base; 45 / 50 / 55 / 60 (damage_reduction); duration=4 / 5 / 6 / 7 [duration]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 18 / 32 / 46 / 60 (damage); duration=4 / 5 / 6 / 7 [duration]; area=600 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 21 / 24 / 27 / 30 (movement_slow); duration=0.5 [slow_duration]; area=600 [radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_lich_1'} / 25; — (health_regen); duration=4 / 5 / 6 / 7 [duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L798) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L802) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L793) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L794) |
| AbilityCharges | 0 | Talent special_bonus_unique_lich_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L844) |
| AbilityChargeRestoreTime | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L849) |
| damage_reduction | 45 / 50 / 55 / 60 % | Talent special_bonus_unique_lich_8: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L808) |
| movement_slow | 21 / 24 / 27 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L815) |
| slow_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L816) |
| damage | 18 / 32 / 46 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L817) |
| interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L822) |
| radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L823) |
| duration | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L828) |
| health_regen | — | Talent special_bonus_unique_lich_1: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L832) |

### Sinister Gaze
- ID: `lich_sinister_gaze` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3591)
- Режим: UnitTarget / Channelled; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 22 / 20 / 18; mana: 25; range: 600; cast point: 0; channel: 1.1 / 1.4 / 1.7 / 2.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- Stun; Enemy/Single; base; 1.1 / 1.4 / 1.7 / 2 (AbilityChannelTime); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- Pull; Enemy/Single; base; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; **untested**; AbilityDescription.
- ManaBurn; Enemy/Single; base; 25 (mana_drain); duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; 25 (mana_drain); duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- TrueSight; Enemy/Single; base; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- Stun; Enemy/Area; {'kind': 'Scepter'}; 1.1 / 1.4 / 1.7 / 2 (AbilityChannelTime); area=— [aoe_scepter]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- Pull; Enemy/Area; {'kind': 'Scepter'}; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; area=— [aoe_scepter]; **untested**; AbilityDescription.
- ManaBurn; Enemy/Area; {'kind': 'Scepter'}; 25 (mana_drain); duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; area=— [aoe_scepter]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- ActsWhileChannelling; —/—; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- TrueSight; Enemy/Area; {'kind': 'Scepter'}; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; area=— [aoe_scepter]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- UnobstructedMovement; Enemy/Single; base; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- UnobstructedMovement; Enemy/Area; {'kind': 'Scepter'}; —; duration=1.1 / 1.4 / 1.7 / 2 [AbilityChannelTime]; area=— [aoe_scepter]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lich#Sinister_Gaze).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=— [aoe_scepter]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 22 / 20 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L656) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L664) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L652) |
| AbilityChannelTime | 1.1 / 1.4 / 1.7 / 2 | Talent special_bonus_unique_lich_2: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L669) |
| channel_duration | 1.1 / 1.4 / 1.7 / 2 | Talent special_bonus_unique_lich_2: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L674) |
| destination | 32 / 38 / 44 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L679) |
| mana_drain | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L680) |
| aoe_scepter | — | Scepter : Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L681) |

### Ice Spire
- ID: `lich_ice_spire` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3654)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 25; mana: 150; range: 750; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; —; duration=15 [duration]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=15 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lich#Ice_Spire).
- MoveSpeed; Enemy/Area; base; -25 (bonus_movespeed); duration=15 [duration]; area=550 [aura_radius]; **untested**; AbilityDescription.
- TriggersAbility / lich_frost_nova; Enemy/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L976) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L980) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L969) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L970) |
| bonus_movespeed | -25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L986) |
| aura_radius | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L987) |
| max_hero_attacks | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L992) |
| max_creep_attacks | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L993) |
| duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L994) |
| slow_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L995) |

### Sacrifice
- ID: `lich_death_charge` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3662)
- Режим: UnitTarget / NotLearnable; цель: Friendly / Basic; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 700; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRestore; Caster/Single; base; 42 (active_mana_restore_pct_of_health); **untested**; AbilityDescription.
- Bounty; Caster/Single; base; 69 (xp_pct); **untested**; AbilityDescription.
- InstantKill; Ally/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L607) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L600) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L601) |
| AbilityCharges | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L612) |
| AbilityChargeRestoreTime | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L617) |
| active_mana_restore_pct_of_health | 42 % | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L621) |
| xp_pct | 69 % | HeroLevel : Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L626) |

### Chain Frost
- ID: `lich_chain_frost` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3619)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 100 / 80 / 60; mana: 180 / 300 / 420; range: 750; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 250 / 375 / 500 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -65 (slow_movement_speed); duration=2.5 [slow_duration]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; -65 (slow_attack_speed); duration=2.5 [slow_duration]; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; area=800 [vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lich#Chain_Frost).
- TriggersAbility / lich_chain_frost; Enemy/—; {'kind': 'Talent', 'name': 'special_bonus_unique_lich_7'} / 20; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 80 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L887) |
| AbilityManaCost | 180 / 300 / 420 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L891) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L881) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L882) |
| damage | 250 / 375 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L901) |
| bonus_jump_damage | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L905) |
| jumps | 10 / 10 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L910) |
| jump_range | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L911) |
| slow_movement_speed | -65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L916) |
| slow_attack_speed | -65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L917) |
| slow_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L918) |
| initial_projectile_speed | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L919) |
| projectile_speed | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L920) |
| vision_radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L921) |
| has_unlimited_jumps | 0 | Talent special_bonus_unique_lich_5: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L926) |
| should_fire_chain_frost_on_death | — | Talent special_bonus_unique_lich_7: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L931) |
| frostbound_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lich.txt#L943) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
