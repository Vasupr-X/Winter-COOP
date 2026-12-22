# Techies

ID: 105 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=105), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Techies). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Современный набор соединяет локальные мины, риск входа и защитную реакцию; исторический — долгосрочное проектирование карты.
- **Свобода применения и контригра:** Выбирать зоны и прыжок; избегать подготовленной территории, уничтожать мины по правилам.
- **Урок для кастомок:** Различать создание ситуации заранее и мгновенный комбо-прокаст; старый Stasis Trap — референс.

## Исходные параметры (Valve API)
- STR 19 + 2.6; AGI 16 + 1.8; INT 25 + 2.7.
- HP 580; mana 375; атака 20–22; броня 4.666667; MR 25; MS 310; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +1 Proximity Mines Max Charges — `special_bonus_unique_techies_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L48)).
- Уровень 10: +150 Mana — `special_bonus_mp_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L49)).
- Уровень 15: +175 Blast Off! Damage — `special_bonus_unique_techies` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L50)).
- Уровень 15: +25% Reactive Tazer Buff and Disarm Duration — `special_bonus_unique_techies_tazer_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L51)).
- Уровень 20: +160 Sticky Bomb Damage — `special_bonus_unique_techies_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L52)).
- Уровень 20: -15s Blast Off! Cooldown — `special_bonus_unique_techies_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L53)).
- Уровень 25: +253 Damage — `special_bonus_attack_damage_253` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L54)).
- Уровень 25: Sticky Bomb 1.5s Stun on Explosion — `special_bonus_unique_techies_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L55)).

## Способности и дополнительные действия

### Sticky Bomb
- ID: `techies_sticky_bomb` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10524)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 13 / 10 / 7; mana: 100 / 115 / 130 / 145; range: 1000; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 95 / 170 / 245 / 320 (damage); area=350 [explosion_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 25 / 35 / 45 / 55 (slow); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 15 / 25 / 35 / 45 (secondary_slow); duration=3 [secondary_slow_duration]; area=350 [explosion_radius]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_techies_4'} / 25; 1.5 (explosion_stun_duration); area=350 [explosion_radius]; **untested**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#Sticky_Bomb).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#Sticky_Bomb).
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_techies_4'} / 25; —; area=350 [explosion_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 13 / 10 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L611) |
| AbilityManaCost | 100 / 115 / 130 / 145 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L615) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L606) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L607) |
| duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L625) |
| countdown | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L626) |
| radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L631) |
| damage | 95 / 170 / 245 / 320 | Talent special_bonus_unique_techies_2: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L636) |
| slow | 25 / 35 / 45 / 55 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L641) |
| secondary_slow | 15 / 25 / 35 / 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L646) |
| secondary_slow_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L651) |
| explosion_radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L652) |
| stun_on_explosion | 0 | Talent special_bonus_unique_techies_4: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L657) |
| explosion_stun_duration | 0 | Talent special_bonus_unique_techies_4: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L662) |
| speed | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L667) |
| acceleration | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L668) |
| pre_chase_time | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L669) |
| max_chase_time | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L670) |

### Reactive Tazer
- ID: `techies_reactive_tazer` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10534)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 26 / 22 / 18 / 14; mana: 60; range: 600; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Single; base; 18 / 22 / 26 / 30 (bonus_ms); duration=6 [duration]; **verified**; AbilityDescription.
- DamageReflection; Enemy/Single; base; 60 / 110 / 160 / 210 (damage); **verified**; AbilityDescription.
- Disarm; Enemy/Single; base; 2.25 / 2.5 / 2.75 / 3 (disarm_duration); **contradicted**; AbilityDescription.
- Dispel / Basic; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 110 / 160 / 210 (damage); area=400 [explosion_radius]; **verified**; AbilityDescription.
- Disarm; Enemy/Area; base; 2.25 / 2.5 / 2.75 / 3 (disarm_duration); area=400 [explosion_radius]; **verified**; AbilityDescription.
- Dispel / Basic; Enemy/Area; base; —; area=400 [explosion_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Techies#Reactive_Tazer).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 22 / 18 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L698) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L702) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L693) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L692) |
| duration | 6 | Talent special_bonus_unique_techies_tazer_duration: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L712) |
| disarm_duration | 2.25 / 2.5 / 2.75 / 3 | Talent special_bonus_unique_techies_tazer_duration: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L717) |
| bonus_ms | 18 / 22 / 26 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L722) |
| explosion_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L727) |
| damage | 60 / 110 / 160 / 210 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L733) |

### Blast Off!
- ID: `techies_suicide` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10513)
- Режим: Point / Aoe / NormalWhenStolen / RootDisables; цель: Enemy / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 40 / 35 / 30 / 25; mana: 100 / 125 / 150 / 175; range: 1000; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 200 / 300 / 400 / 500 (damage); area=400 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 / 1 / 1.2 / 1.4 (stun_duration); area=400 [radius]; **verified**; AbilityDescription.
- HealthCost / Pure; Caster/Single; base; 20 (hp_cost); **untested**; AbilityDescription.
- Dash; Caster/Single; base; 1000 (AbilityCastRange); duration=0.75 [duration]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=400 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 / 25 | Talent special_bonus_unique_techies_5: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L553) |
| AbilityManaCost | 100 / 125 / 150 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L547) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L539) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L540) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L558) |
| damage | 200 / 300 / 400 / 500 | Talent special_bonus_unique_techies: Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L563) |
| stun_duration | 0.8 / 1 / 1.2 / 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L568) |
| hp_cost | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L569) |
| duration | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L584) |

### M.A.D.
- ID: `techies_mutually_assured_destruction` | слот 4 | innate, breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10574)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRegen; Caster/Single; base; 0.1 (bonus_mana_as_mana_regen); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 30 (max_mana_pct_as_damage); area=400 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 50 (base_damage); area=400 [radius]; **untested**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=1.5 [explosion_delay]; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- Invisibility; Owned/Single; {'kind': 'Shard'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#M.A.D.).
- Invulnerability; Owned/Single; base; —; duration=1.5 [explosion_delay]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#M.A.D.).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#M.A.D.).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1032) |
| AbilityCastRange | 0 | Shard : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1037) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L992) |
| bonus_mana_as_mana_regen | 0.1 % | HeroLevel : Delta 0.01 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L999) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1005) |
| base_damage | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1010) |
| max_mana_pct_as_damage | 30 % | Shard : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1011) |
| explosion_delay | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1025) |
| tooltip_health_pips | — | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L1043) |

### Minefield Sign
- ID: `techies_minefield_sign` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10566)
- Режим: Point / Aoe / NotLearnable; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 60; mana: 0; range: 10; cast point: 1.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; —; duration=240 [lifetime]; **untested**; AbilityDescription.
- Invulnerability; Owned/Area; base; —; duration=240 [lifetime]; area=1000 [aura_radius]; **untested**; AbilityDescription.
- DamageAmplification; Owned/Area; base; 15 (bonus_mine_damage_pct); duration=240 [lifetime]; area=1000 [aura_radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 300 (scepter_move_damage); duration=10 [minefield_duration]; area=1000 [aura_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L906) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L905) |
| AbilityCastRange | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L899) |
| AbilityCastPoint | 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L900) |
| aura_radius | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L912) |
| lifetime | 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L918) |
| minefield_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L923) |
| trigger_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L924) |
| scepter_move_damage | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L929) |
| scepter_move_amt | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L934) |
| bonus_mine_damage_pct | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L935) |

### Proximity Mines
- ID: `techies_land_mines` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10475)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0.25; mana: 125 / 175 / 225; range: 450; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 400 / 550 / 700 (damage); area=500 [radius]; **untested**; AbilityDescription.
- MagicResistance; Enemy/Area; base; 12 / 16 / 20 (mres_reduction); duration=4 [burn_duration]; area=500 [radius]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; **verified**; AbilityDescription.
- Invisibility; Owned/Single; base; —; **verified**; AbilityDescription.
- Bounty; Enemy/Single; base; —; **untested**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#Proximity_Mines).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Techies#Proximity_Mines).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L348) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L352) |
| AbilityCastRange | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L343) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L344) |
| AbilityCharges | 3 | Talent special_bonus_unique_techies_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L383) |
| AbilityChargeRestoreTime | 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L388) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L358) |
| proximity_threshold | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L364) |
| damage | 400 / 550 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L365) |
| building_damage_pct | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L369) |
| activation_delay | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L374) |
| cast_range_scepter_bonus | — | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L379) |
| outer_damage | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L392) |
| min_distance | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L393) |
| placement_radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L394) |
| mres_reduction | 12 / 16 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L395) |
| burn_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L400) |
| tooltip_health_pips | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L401) |

### Detonate Tazer
- ID: `techies_reactive_tazer_stop` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10542)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / techies_reactive_tazer; Enemy/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L754) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L752) |

### Detonate M.A.D.
- ID: `techies_focused_detonate` | слот 8 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10559)
- Режим: NoTarget / Aoe / NotLearnable / Unrestricted / Immediate; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / techies_mutually_assured_destruction; Enemy/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L852) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L848) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_techies.txt#L855) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
