# Enchantress

ID: 58 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=58), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Enchantress). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дистанция, приручение и замедление атак формируют противоречивый риск приближения.
- **Свобода применения и контригра:** Выбирать крипов и расстояние, противник может использовать магический урон и Break.
- **Урок для кастомок:** Несимметричная защита интереснее общего снижения урона.

## Исходные параметры (Valve API)
- STR 17 + 2; AGI 19 + 2.1; INT 22 + 4.
- HP 540; mana 339; атака 43–53; броня 4.166667; MR 25; MS 320; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Pusher, Durable, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +5 Armor for Enchantress and her units — `special_bonus_unique_enchantress_enchant_armor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L56)).
- Уровень 10: +30 Movespeed during Nature's Attendants — `special_bonus_unique_enchantress_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L57)).
- Уровень 15: +30 Attack Speed for Enchantress and her units — `special_bonus_unique_enchantress_enchant_attackspeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L58)).
- Уровень 15: +8 Nature's Attendants Heal — `special_bonus_unique_enchantress_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L59)).
- Уровень 20: +9 Nature's Attendants Wisps — `special_bonus_unique_enchantress_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L60)).
- Уровень 20: +200 Health / +30 Damage for Enchantress and her units — `special_bonus_unique_enchantress_enchant_health_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L61)).
- Уровень 25: +6.5% Impetus Damage — `special_bonus_unique_enchantress_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L62)).
- Уровень 25: +80 Untouchable Attack Slow — `special_bonus_unique_enchantress_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L63)).

## Способности и дополнительные действия

### Impetus
- ID: `enchantress_impetus` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5311)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 6 / 4 / 2 / 0; mana: 40 / 45 / 50 / 55; range: 575; cast point: 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 5 / 10 / 15 / 20 (distance_damage_pct); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 6 / 4 / 2 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L556) |
| AbilityManaCost | 40 / 45 / 50 / 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L561) |
| AbilityCastRange | 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L550) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L551) |
| AbilityDuration | 1.5 / 1.5 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L557) |
| distance_damage_pct | 5 / 10 / 15 / 20 % | Talent special_bonus_unique_enchantress_4: Delta 6.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L567) |
| distance_cap | 1750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L572) |
| illusion_damage_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L573) |

### Enchant
- ID: `enchantress_enchant` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5288)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 24 / 18 / 12; mana: 70; range: 500 / 600 / 700 / 800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Enemy/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -30 / -40 / -50 / -60 (slow_movement_speed); duration=3.5 / 4 / 4.5 / 5 [slow_duration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 50 / 100 / 150 / 200 (attack_range_bonus); duration=3.5 / 4 / 4.5 / 5 [slow_duration]; **contradicted**; AbilityDescription.
- AttackRange; Owned/Single; base; 50 / 100 / 150 / 200 (attack_range_bonus); duration=3.5 / 4 / 4.5 / 5 [slow_duration]; **untested**; AbilityDescription.
- Conversion; Enemy/Single; base; —; duration=45 / 70 / 95 / 120 [dominate_duration]; **verified**; AbilityDescription.
- Bounty; Caster/Single; base; 40 (xp_gain_pct); **untested**; AbilityDescription.
- MaxHealth; Owned/Single; base; 175 / 250 / 325 / 400 (enchant_health); duration=45 / 70 / 95 / 120 [dominate_duration]; **verified**; AbilityDescription.
- AttackDamage; Owned/Single; base; 0 / 20 / 40 / 60 (enchant_damage); duration=45 / 70 / 95 / 120 [dominate_duration]; **verified**; AbilityDescription.
- Armor; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_armor'} / 10; 5 (bonus_armor); **contradicted**; AbilityDescription.
- Armor; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_armor'} / 10; 5 (bonus_armor); **contradicted**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_attackspeed'} / 15; 30 (bonus_attackspeed); **contradicted**; AbilityDescription.
- AttackSpeed; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_attackspeed'} / 15; 30 (bonus_attackspeed); **contradicted**; AbilityDescription.
- MaxHealth; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_health_damage'} / 20; 200 (bonus_health); **contradicted**; AbilityDescription.
- MaxHealth; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_health_damage'} / 20; 200 (bonus_health); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_health_damage'} / 20; 30 (bonus_damage); **contradicted**; AbilityDescription.
- AttackDamage; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_enchant_health_damage'} / 20; 30 (bonus_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 24 / 18 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L389) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L393) |
| AbilityCastRange | 500 / 600 / 700 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L385) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L384) |
| slow_movement_speed | -30 / -40 / -50 / -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L400) |
| slow_duration | 3.5 / 4 / 4.5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L401) |
| attack_range_bonus | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L402) |
| dominate_duration | 45 / 70 / 95 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L410) |
| enchant_health | 175 / 250 / 325 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L411) |
| enchant_damage | 0 / 20 / 40 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L415) |
| xp_gain_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L420) |
| level_req | 4 / 5 / 6 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L421) |
| max_creeps | 1 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L422) |
| bonus_armor | 0 | Talent special_bonus_unique_enchantress_enchant_armor: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L428) |
| bonus_health | 0 | Talent special_bonus_unique_enchantress_enchant_health_damage: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L433) |
| bonus_damage | 0 | Talent special_bonus_unique_enchantress_enchant_health_damage: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L438) |
| bonus_attackspeed | 0 | Talent special_bonus_unique_enchantress_enchant_attackspeed: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L443) |

### Nature's Attendants
- ID: `enchantress_natures_attendants` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5300)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 35; mana: 140; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Area; base; 4 / 8 / 12 / 16 (heal); duration=7 / 9 / 11 / 13 [heal_duration]; area=275 / 275 / 275 / 275 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_enchantress_6'} / 10; 30 (movespeed); duration=7 / 9 / 11 / 13 [heal_duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L472) |
| AbilityManaCost | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L476) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L468) |
| heal_duration | 7 / 9 / 11 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L482) |
| heal_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L483) |
| heal | 4 / 8 / 12 / 16 | Talent special_bonus_unique_enchantress_5: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L484) |
| radius | 275 / 275 / 275 / 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L489) |
| wisp_count | 9 | Talent special_bonus_unique_enchantress_2: Delta 9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L494) |
| movespeed | 0 | Talent special_bonus_unique_enchantress_6: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L499) |

### Sproink
- ID: `enchantress_bunny_hop` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5332)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 10; mana: 60; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 500 (hop_distance); duration=0.4 [hop_duration]; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 2 (attack_targets); area=100 [bonus_attack_range]; **verified**; AbilityDescription.
- TriggersAbility / enchantress_impetus; Enemy/Single; base; 2 (attack_targets); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L296) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L300) |
| hop_distance | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L306) |
| hop_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L307) |
| hop_height | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L308) |
| attack_targets | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L309) |
| bonus_attack_range | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L310) |

### Little Friends
- ID: `enchantress_little_friends` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5317)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 20; mana: 75; range: 750; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Single; base; 2 (root_base_duration); **verified**; AbilityDescription.
- AttackSpeed; Ally/Area; base; 70 (bonus_attack_speed); duration=6 [duration]; area=1200 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Area; base; 100 (bonus_move_speed); duration=6 [duration]; area=1200 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 70 (bonus_attack_speed); duration=6 [duration]; area=1200 [radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (bonus_move_speed); duration=6 [duration]; area=1200 [radius]; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=6 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Enchantress#Little_Friends).
- TriggersAbility / enchantress_rabblerouser; Ally/Area; base; —; area=1200 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Enchantress#Little_Friends).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L338) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L342) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L339) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L348) |
| bonus_attack_speed | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L349) |
| bonus_move_speed | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L350) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L351) |
| root_base_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L356) |
| root_per_target | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L357) |
| max_root | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L358) |

### Untouchable
- ID: `enchantress_untouchable` | слот 6 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5281)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Enemy/Single; base; -110 / -160 / -210 (slow_attack_speed); duration=4 [slow_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| slow_attack_speed | -110 / -160 / -210 | Talent special_bonus_unique_enchantress_3: Delta -80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L261) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L268) |

### Rabble-Rouser
- ID: `enchantress_rabblerouser` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5355)
- Режим: Passive / Aura; цель: Enemy / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Ally/Global; base; — (damage_amp); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_amp | — % | HeroLevel : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_enchantress.txt#L593) |

## История
Патчи в сравнимом машинном архиве: 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
