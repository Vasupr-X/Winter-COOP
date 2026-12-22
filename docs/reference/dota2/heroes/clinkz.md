# Clinkz

ID: 56 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=56), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Clinkz). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мобильный охотник превращает подготовку позиции и скелетов в огневое преимущество.
- **Свобода применения и контригра:** Засада или давление на строения; раскрывать невидимость, выходить из линии огня.
- **Урок для кастомок:** Призыв стрелков интересен через направление и распределение огневых линий.

## Исходные параметры (Valve API)
- STR 18 + 2; AGI 25 + 2.7; INT 21 + 2.2.
- HP 560; mana 327; атака 44–50; броня 4.166667; MR 25; MS 285; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +1s Strafe Duration — `special_bonus_unique_clinkz_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L53)).
- Уровень 10: -4s Skeleton Walk Cooldown — `special_bonus_unique_clinkz_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L54)).
- Уровень 15: +50 Attack Range — `special_bonus_attack_range_50` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L55)).
- Уровень 15: +300 Death Pact Bonus Health — `special_bonus_unique_clinkz_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L56)).
- Уровень 20: +40 Strafe Attack Speed — `special_bonus_unique_clinkz_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L57)).
- Уровень 20: +2 Skeleton Walk Skeletons — `special_bonus_unique_clinkz_skeletons` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L58)).
- Уровень 25: -9s Strafe Cooldown — `special_bonus_unique_clinkz_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L59)).
- Уровень 25: Searing Arrows Multishot — `special_bonus_unique_clinkz_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L60)).

## Способности и дополнительные действия

### Strafe
- ID: `clinkz_strafe` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5207)
- Режим: NoTarget / Immediate; цель: Enemy / Hero / Basic / Building; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 55 / 60 / 65 / 70; range: 1200; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 120 / 160 / 200 / 240 (attack_speed_bonus); duration=3.5 [duration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 200 (attack_range_bonus); duration=3.5 [duration]; **verified**; AbilityDescription.
- AttackRange; Owned/Area; base; 200 (attack_range_bonus); duration=3.5 [duration]; area=1200 [strafe_skeleton_radius]; **verified**; AbilityDescription.
- AttackSpeed; Owned/Area; base; 120 / 160 / 200 / 240 (attack_speed_bonus); duration=3.5 [duration]; area=1200 [strafe_skeleton_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | Talent special_bonus_unique_clinkz_4: Delta -9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L305) |
| AbilityManaCost | 55 / 60 / 65 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L283) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L273) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L274) |
| attack_speed_bonus | 120 / 160 / 200 / 240 | Talent special_bonus_unique_clinkz_7: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L289) |
| duration | 3.5 | Talent special_bonus_unique_clinkz_1: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L295) |
| attack_range_bonus | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L301) |
| strafe_skeleton_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L310) |
| archer_attack_speed_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L315) |

### Searing Arrows
- ID: `clinkz_searing_arrows` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5190)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic / Building; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0 / 0 / 0 / 0; mana: 10; range: 600; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 20 / 35 / 50 / 65 (damage_bonus); **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Single; base; 20 / 35 / 50 / 65 (damage_bonus); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_clinkz_3'} / 25; —; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L402) |
| AbilityManaCost | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L406) |
| AbilityCastRange | 600 | Talent special_bonus_attack_range_50: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L419) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L398) |
| damage_bonus | 20 / 35 / 50 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L410) |
| has_multishot | — | Talent special_bonus_unique_clinkz_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L414) |
| skeleton_damage_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L418) |

### Death Pact
- ID: `clinkz_death_pact` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5227)
- Режим: UnitTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 50; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- InstantKill; Enemy/Single; base; 4 / 5 / 6 / 6 (creep_level); **verified**; AbilityDescription.
- InstantKill; Owned/Single; base; —; **untested**; AbilityDescription.
- Heal; Caster/Single; base; 175 / 250 / 325 / 400 (health_gain); **untested**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Death_Pact).
- MaxHealth; Caster/Single; base; 175 / 250 / 325 / 400 (health_gain); duration=45 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L575) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L579) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L569) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L570) |
| AbilityCharges | 1 / 1 / 2 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L586) |
| AbilityChargeRestoreTime | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L590) |
| duration | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L585) |
| health_gain | 175 / 250 / 325 / 400 | Talent special_bonus_unique_clinkz_8: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L596) |
| creep_level | 4 / 5 / 6 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L611) |

### Burning Barrage
- ID: `clinkz_burning_barrage` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5181)
- Режим: Point / Directional / Channelled; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 17; mana: 75; range: 0; cast point: 0.2; channel: 2.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 75 (damage_pct); duration=2 [AbilityChannelTime]; area=200 [projectile_width]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- TriggersAbility / clinkz_searing_arrows; Enemy/Area; base; —; area=200 [projectile_width]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Burning_Barrage).
- TrueStrike; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Burning_Barrage).
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Burning_Barrage).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L357) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L361) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L349) |
| AbilityChannelTime | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L350) |
| wave_count | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L367) |
| range | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L368) |
| damage_pct | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L369) |
| projectile_width | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L370) |

### Burning Army
- ID: `clinkz_burning_army` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5256)
- Режим: Point / VectorTargeting; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 70; mana: 150; range: 600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; 6 (count); **contradicted**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Skeleton_Walk).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L520) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L524) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L514) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L515) |
| range | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L530) |
| count | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L531) |
| spawn_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L532) |

### Skeleton Walk
- ID: `clinkz_wind_walk` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5215)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 21 / 18; mana: 80 / 105 / 130; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=35 / 40 / 45 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=35 / 40 / 45 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 25 / 35 / 45 (move_speed_bonus_pct); duration=35 / 40 / 45 [duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; 2 / 3 / 4 (skeleton_count); duration=20 / 25 / 30 [skeleton_duration]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=20 / 25 / 30 [skeleton_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Clinkz#Skeleton_Walk).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 | Talent special_bonus_unique_clinkz_10: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L464) |
| AbilityManaCost | 80 / 105 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L450) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L446) |
| duration | 35 / 40 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L456) |
| fade_time | 0.6 / 0.6 / 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L457) |
| move_speed_bonus_pct | 25 / 35 / 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L458) |
| skeleton_count | 2 / 3 / 4 | Talent special_bonus_unique_clinkz_skeletons: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L459) |
| skeleton_offset | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L469) |
| skeleton_offset_min | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L470) |
| skeleton_duration | 20 / 25 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L472) |
| skeleton_health | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L477) |
| skeleton_health_tooltip | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L482) |
| skeleton_building_damage_reduction | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L487) |
| attack_rate | 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L488) |
| damage_percent | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L489) |

### Infernal Shred
- ID: `clinkz_infernal_shred` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5273)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ArmorPiercing; Enemy/Single; base; 20 (max_armor_piercing_pct); duration=5 [duration]; **verified**; AbilityDescription.
- Stackable / Max:max_armor_piercing_pct; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L772) |
| hero_stacks | 3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L773) |
| skeleton_stacks | 1 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L774) |
| max_armor_piercing_pct | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_clinkz.txt#L775) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
