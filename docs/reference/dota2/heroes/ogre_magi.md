# Ogre Magi

ID: 84 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=84), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Ogre_Magi). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Вероятностное усиление заклинаний и предметов при простом базовом исполнении.
- **Свобода применения и контригра:** Выбирать цели и инструменты, учитывать неопределённый результат; не зависеть от удачи.
- **Урок для кастомок:** Случайность должна повышать разнообразие, не обнуляя планирование.

## Исходные параметры (Valve API)
- STR 26 + 4; AGI 14 + 1.5; INT 0 + 0.
- HP 720; mana 120; атака 71–77; броня 6.3333335; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Durable, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +10 Ignite Burn Damage — `special_bonus_unique_ogre_magi_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L43)).
- Уровень 10: +3/0.01 Dumb Luck Mana/Mana Regen Per Strength — `special_bonus_unique_ogre_magi_dumb_luck_mana` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L44)).
- Уровень 15: +80 Damage — `special_bonus_attack_damage_80` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L45)).
- Уровень 15: +20/35 Bloodlust / Self Attack Speed — `special_bonus_unique_ogre_magi` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L46)).
- Уровень 20: +25 Strength — `special_bonus_strength_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L47)).
- Уровень 20: +125 Fireblast Damage — `special_bonus_unique_ogre_magi_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L48)).
- Уровень 25: 17% Fireblast chance on attack — `special_bonus_unique_ogre_magi_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L49)).
- Уровень 25: +10% Multicast Chance — `special_bonus_unique_ogre_magi_multicast_chance` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L50)).

## Способности и дополнительные действия

### Fireblast
- ID: `ogre_magi_fireblast` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7866)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 85 / 95 / 105 / 115; range: 525; cast point: 0.45; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 150 / 200 / 250 (fireblast_damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1.2 (stun_duration); **verified**; AbilityDescription.
- CastSpeed; Caster/Single; {'kind': 'Scepter'}; 25 (bonus_cast_speed); **verified**; AbilityDescription.
- Bash; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ogre_magi_3'} / 25; — (fireblast_proc); duration=1.2 [stun_duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_ogre_magi_3'} / 25; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | Scepter : Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L331) |
| AbilityManaCost | 85 / 95 / 105 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L324) |
| AbilityCastRange | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L316) |
| AbilityCastPoint | 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L317) |
| stun_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L336) |
| multicast_delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L337) |
| fireblast_damage | 100 / 150 / 200 / 250 | Talent special_bonus_unique_ogre_magi_2: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L339) |
| fireblast_proc | — | Talent special_bonus_unique_ogre_magi_3: Delta 17 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L345) |
| bonus_cast_speed | 0 % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L350) |

### Ignite
- ID: `ogre_magi_ignite` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7879)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17; mana: 80 / 90 / 100 / 110; range: 700 / 800 / 900 / 1000; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 10 / 25 / 40 / 55 (burn_damage); duration=7 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -25 (slow_movement_speed_pct); duration=7 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L490) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L494) |
| AbilityCastRange | 700 / 800 / 900 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L485) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L486) |
| duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L500) |
| burn_damage | 10 / 25 / 40 / 55 | Talent special_bonus_unique_ogre_magi_4: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L501) |
| slow_movement_speed_pct | -25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L506) |
| projectile_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L507) |
| multicast_delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L508) |
| ignite_multicast_aoe | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L509) |

### Bloodlust
- ID: `ogre_magi_bloodlust` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7887)
- Режим: UnitTarget / Autocast; цель: Friendly / Hero / Basic / Building; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 40 / 50 / 60 / 70; range: 650; cast point: 0.45; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Single; base; 6 / 8 / 10 / 12 (bonus_movement_speed); duration=30 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Ally/Single; base; 35 / 50 / 65 / 80 (bonus_attack_speed); duration=30 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 40 / 60 / 80 / 100 (self_bonus); duration=30 [duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L540) |
| AbilityManaCost | 40 / 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L544) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L535) |
| AbilityCastPoint | 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L536) |
| modelscale | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L550) |
| bonus_movement_speed | 6 / 8 / 10 / 12 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L551) |
| bonus_attack_speed | 35 / 50 / 65 / 80 | Talent special_bonus_unique_ogre_magi: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L552) |
| self_bonus | 40 / 60 / 80 / 100 | Talent special_bonus_unique_ogre_magi: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L557) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L562) |
| multicast_bloodlust_aoe | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L563) |

### Unrefined Fireblast
- ID: `ogre_magi_unrefined_fireblast` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7873)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 7; mana: 400; range: 525; cast point: 0.45; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 150 (base_damage); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 1.5 (str_multiplier); **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 1.2 (stun_duration); **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L448) |
| AbilityManaCost | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L441) |
| AbilityCastRange | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L432) |
| AbilityCastPoint | 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L433) |
| stun_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L454) |
| multicast_delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L455) |
| scepter_mana | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L456) |
| base_damage | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L457) |
| str_multiplier | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L458) |

### Fire Shield
- ID: `ogre_magi_smash` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7902)
- Режим: UnitTarget; цель: Friendly / Hero / Basic / Building; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15; mana: 50; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Ally/Single; base; 85 (damage_absorb_pct); duration=25 [duration]; **untested**; AbilityDescription.
- DamageReflection; Enemy/Single; base; 160 (damage); **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L387) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L391) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L380) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L381) |
| damage | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L397) |
| attacks | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L398) |
| duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L399) |
| multicast_fireshield_aoe | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L400) |
| projectile_speed | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L405) |
| damage_absorb_pct | 85 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L406) |

### Dumb Luck
- ID: `ogre_magi_dumb_luck` | слот 6 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7861)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MaxMana; Caster/Single; base; 6 (mana_per_str); **contradicted**; AbilityDescription.
- ManaRegen; Caster/Single; base; 0.02 (mana_regen_per_str); **verified**; AbilityDescription.
- Intelligence; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| mana_per_str | 6 | Talent special_bonus_unique_ogre_magi_dumb_luck_mana: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L260) |
| mana_regen_per_str | 0.02 | Talent special_bonus_unique_ogre_magi_dumb_luck_mana: Delta 0.01 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L266) |
| level_one_ability_points | 1 | Facet special_bonus_facet_ogre_magi_learning_curve: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L273) |
| level_two_ability_points | 1 | Facet special_bonus_facet_ogre_magi_learning_curve: Replace 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L279) |

### Multicast
- ID: `ogre_magi_multicast` | слот 7 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7895)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Multicast; Caster/Single; base; 75 (multicast_2_times); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| multicast_2_times | 75 % | Talent special_bonus_unique_ogre_magi_multicast_chance: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L588) |
| multicast_3_times | 0 / 30 / 30 % | Talent special_bonus_unique_ogre_magi_multicast_chance: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L595) |
| multicast_4_times | 0 / 0 / 15 % | Talent special_bonus_unique_ogre_magi_multicast_chance: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L602) |
| strength_for_one_pct | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L609) |
| one_tooltip | 1 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L614) |
| multicast_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L616) |
| ability_draft_multicast_delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ogre_magi.txt#L617) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
