# Sniper

ID: 35 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=35), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Sniper). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Большая дальность меняет требования к геометрии и защите героя.
- **Свобода применения и контригра:** Определять позицию до боя; противник сокращает дистанцию и закрывает линию.
- **Урок для кастомок:** Простой набор полезен для проверки качества карты и позиционирования.

## Исходные параметры (Valve API)
- STR 19 + 2; AGI 27 + 3.2; INT 15 + 2.6.
- HP 580; mana 255; атака 40–46; броня 4.5; MR 25; MS 285; BAT 1.7; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +50 Take Aim Passive Attack Range — `special_bonus_unique_sniper_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L53)).
- Уровень 10: +30 Headshot Damage — `special_bonus_unique_sniper_headshot_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L54)).
- Уровень 15: +45 Attack Speed During Take Aim — `special_bonus_unique_sniper_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L55)).
- Уровень 15: +150 Assassinate Damage — `special_bonus_unique_sniper_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L56)).
- Уровень 20: +2s Take Aim Duration — `special_bonus_unique_sniper_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L57)).
- Уровень 20: +30% Shrapnel Damage — `special_bonus_unique_sniper_shrapnel_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L58)).
- Уровень 25: -30s Shrapnel Charge Restore Time — `special_bonus_unique_sniper_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L59)).
- Уровень 25: +50 Max Headshot Knockback Distance — `special_bonus_unique_sniper_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L60)).

## Способности и дополнительные действия

### Shrapnel
- ID: `sniper_shrapnel` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4096)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 75; range: 1800; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 / 45 / 60 / 75 (shrapnel_damage); duration=10 [duration]; area=400 / 425 / 450 / 475 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -10 / -15 / -20 / -25 (slow_movement_speed); duration=2 [slow_duration]; area=400 / 425 / 450 / 475 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=10 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L407) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L411) |
| AbilityCastRange | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L402) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L403) |
| AbilityCharges | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L457) |
| AbilityChargeRestoreTime | 35 | Talent special_bonus_unique_sniper_2: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L421) |
| slow_movement_speed | -10 / -15 / -20 / -25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L426) |
| radius | 400 / 425 / 450 / 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L430) |
| shrapnel_damage | 30 / 45 / 60 / 75 | Facet special_bonus_facet_sniper_scattershot: PerLevel —; Talent special_bonus_unique_sniper_shrapnel_damage: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L435) |
| duration | 10 | Facet special_bonus_facet_sniper_scattershot: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L442) |
| damage_delay | 1.2 | Facet special_bonus_facet_sniper_scattershot: Replace 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L447) |
| slow_duration | 2 | Facet special_bonus_facet_sniper_scattershot: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L452) |

### Headshot
- ID: `sniper_headshot` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4107)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 20 / 50 / 80 / 110 (damage); **contradicted**; AbilityDescription.
- Knockback; Enemy/Single; base; 50 (knockback_distance); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -100 (slow); duration=0.2 / 0.3 / 0.4 / 0.5 [slow_duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; -100 (slow); duration=0.2 / 0.3 / 0.4 / 0.5 [slow_duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Headshot).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage | 20 / 50 / 80 / 110 | Talent special_bonus_unique_sniper_headshot_damage: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L488) |
| proc_chance | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L493) |
| knockback_distance | 50 | Talent special_bonus_unique_sniper_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L498) |
| slow | -100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L503) |
| slow_duration | 0.2 / 0.3 / 0.4 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L504) |

### Take Aim
- ID: `sniper_take_aim` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4115)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 50; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackRange; Caster/Single; base; 160 / 240 / 320 / 400 (passive_attack_range_bonus); **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 75 / 150 / 225 / 300 (active_attack_range_bonus); duration=3 [duration]; **contradicted**; AbilityDescription.
- VisionRange; Caster/Single; base; 500 / 750 / 1000 / 1250 (bonus_vision); duration=3 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 65 (slow); duration=3 [duration]; **verified**; AbilityDescription.
- TriggersAbility / sniper_headshot; Enemy/Single; base; 100 (headshot_chance); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_sniper_6'} / 15; 45 (attack_speed); duration=3 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L534) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L539) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L529) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L530) |
| duration | 3 | Talent special_bonus_unique_sniper_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L545) |
| slow | 65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L551) |
| headshot_chance | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L555) |
| active_attack_range_bonus | 75 / 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L556) |
| passive_attack_range_bonus | 160 / 240 / 320 / 400 | Talent special_bonus_unique_sniper_5: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L561) |
| bonus_vision | 500 / 750 / 1000 / 1250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L567) |
| view_restrict | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L568) |
| attack_speed | 0 | Talent special_bonus_unique_sniper_6: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L580) |

### Concussive Grenade
- ID: `sniper_concussive_grenade` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4146)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 10; mana: 50; range: 600; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 200 (damage); area=375 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 475 (knockback_distance); duration=0.4 [knockback_duration]; area=375 [radius]; **verified**; AbilityDescription.
- Knockback; Caster/Single; base; 475 (knockback_distance); duration=0.4 [knockback_duration]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.4 (knockback_duration); area=375 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Concussive_Grenade).
- Disarm; Enemy/Area; base; 3 (debuff_duration); area=375 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 50 (slow); duration=3 [debuff_duration]; area=375 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Concussive_Grenade).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Concussive_Grenade).
- Interrupt; Enemy/Area; base; —; area=375 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L344) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L348) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L360) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L338) |
| damage | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L355) |
| radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L364) |
| slow | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L369) |
| debuff_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L370) |
| knockback_height | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L371) |
| knockback_distance | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L372) |
| knockback_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L377) |
| self_push | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L378) |

### Keen Scope
- ID: `sniper_keen_scope` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4139)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 1.5 (bonus_damage_for_range); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage_for_range | 1.5 % | HeroLevel : Delta 0.05 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L703) |
| bonus_damage_distance | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L709) |

### Assassinate
- ID: `sniper_assassinate` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4127)
- Режим: UnitTarget / NormalWhenStolen; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 20 / 15 / 10; mana: 175; range: 3000; cast point: 2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 300 / 400 / 500 (damage); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; 100 / 100 / 100 (attack_factor_tooltip); **untested**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Assassinate).
- ItemPotency; Caster/Single; base; 20 / 35 / 50 (bonus_potency); **untested**; AbilityDescription.
- Stun / Mini; Enemy/Single; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Scepter'}; — (scepter_stun_duration); **untested**; AbilityDescription.
- CastSpeed; Caster/Single; {'kind': 'Scepter'}; — (scepter_cast_point); **untested**; AbilityDescription.
- CooldownReset; Caster/Single; base; —; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Assassinate).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Sniper#Assassinate).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 15 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L633) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L640) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L626) |
| AbilityCastPoint | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L628) |
| damage | 300 / 400 / 500 | Talent special_bonus_unique_sniper_1: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L650) |
| projectile_speed | 2500 / 2500 / 2500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L656) |
| scepter_stun_duration | — | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L657) |
| scepter_cast_point | — | Scepter : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L665) |
| bonus_potency | 20 / 35 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L682) |
| cooldown_reduction_on_kill | 0 / 5 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L684) |
| attack_factor_tooltip | 100 / 100 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_sniper.txt#L686) |

## История
Патчи в сравнимом машинном архиве: 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
