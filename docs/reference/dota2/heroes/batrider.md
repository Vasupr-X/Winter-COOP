# Batrider

ID: 65 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=65), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Batrider). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Накопление угрозы и принудительное изменение позиции; полёт создаёт альтернативные маршруты.
- **Свобода применения и контригра:** Разгоняться через Napalm или инициировать сразу; избегать накопления, спасать захваченную цель.
- **Урок для кастомок:** Следы огня могут превратить движение в создание территории.

## Исходные параметры (Valve API)
- STR 23 + 2.9; AGI 13 + 2; INT 23 + 3.2.
- HP 660; mana 351; атака 12–16; броня 3.1666667; MR 25; MS 310; BAT 1.7; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +5% Firefly Max Movement Speed Bonus — `special_bonus_unique_batrider_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L55)).
- Уровень 10: +1s Smoldering Resin Duration — `special_bonus_unique_batrider_smoldering_resin_ticks` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L56)).
- Уровень 15: +30 Firefly Damage Per Second — `special_bonus_unique_batrider_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L57)).
- Уровень 15: +2% Sticky Napalm Movement Slow Per Stack — `special_bonus_unique_batrider_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L58)).
- Уровень 20: Attacks apply 1 Stack of Sticky Napalm — `special_bonus_unique_batrider_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L59)).
- Уровень 20: -6s Flamebreak Cooldown — `special_bonus_unique_batrider_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L60)).
- Уровень 25: +0.75s Flaming Lasso Duration — `special_bonus_unique_batrider_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L61)).
- Уровень 25: Flamebreak applies 3 Sticky Napalm Stacks — `special_bonus_unique_batrider_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L62)).

## Способности и дополнительные действия

### Sticky Napalm
- ID: `batrider_sticky_napalm` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5956)
- Режим: Aoe / Point / DontProcOtherAbilities; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 4; mana: 25; range: 600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Enemy/Area; base; 6 / 12 / 18 / 24 (damage); duration=7 [duration]; area=375 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 7 / 14 / 21 / 28 (application_damage); area=375 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 2 / 4 / 6 / 8 (movement_speed_pct); duration=7 [duration]; area=375 [radius]; **verified**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Shard'}; 20 (building_damage_pct); **verified**; AbilityDescription.
- AttackModifier; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_batrider_6'} / 20; 1 (napalm_stacks_on_attack); **contradicted**; AbilityDescription.
- TurnRate; Enemy/Area; base; 10 / 25 / 40 / 55 (turn_rate_pct); duration=7 [duration]; area=375 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L277) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L257) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L281) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L253) |
| max_level | 4 | Facet special_bonus_facet_batrider_arsonist: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L268) |
| stacks_per_cast | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L285) |
| damage | 6 / 12 / 18 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L289) |
| radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L294) |
| duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L299) |
| movement_speed_pct | 2 / 4 / 6 / 8 % | Talent special_bonus_unique_batrider_7: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L300) |
| turn_rate_pct | 10 / 25 / 40 / 55 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L305) |
| max_stacks | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L306) |
| unlimited_stacks | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L307) |
| creep_damage_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L312) |
| application_damage | 7 / 14 / 21 / 28 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L313) |
| building_damage_pct | 0 % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L314) |
| napalm_stacks_on_attack | 0 | Talent special_bonus_unique_batrider_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L319) |

### Flamebreak
- ID: `batrider_flamebreak` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5976)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 19 / 16 / 13; mana: 110; range: 1300; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Batrider#Flamebreak).
- Nuke / Magical; Enemy/Area; base; 30 / 60 / 90 / 120 (damage_impact); area=400 [explosion_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 25 / 30 / 35 / 40 (damage_per_second); duration=2 / 3 / 4 / 5 [damage_duration]; area=400 [explosion_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 6 / 12 / 18 / 24 (slow); duration=2 / 3 / 4 / 5 [damage_duration]; area=400 [explosion_radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 250 (knockback_distance); duration=0.35 [knockback_duration]; area=400 [explosion_radius]; **verified**; AbilityDescription.
- TriggersAbility / batrider_sticky_napalm; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_batrider_2'} / 25; 3 (napalm_stacks); area=400 [explosion_radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Batrider#Flamebreak).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 19 / 16 / 13 | Talent special_bonus_unique_batrider_5: Delta -6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L471) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L418) |
| AbilityCastRange | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L410) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L411) |
| damage_impact | 30 / 60 / 90 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L431) |
| damage_per_second | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L436) |
| damage_duration | 2 / 3 / 4 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L441) |
| explosion_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L447) |
| collision_radius | 100 / 100 / 100 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L452) |
| stun_duration | 0.5 / 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L457) |
| speed | 1700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L458) |
| knockback_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L459) |
| knockback_height | 100 / 100 / 100 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L464) |
| knockback_duration | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L465) |
| napalm_stacks | 0 | Talent special_bonus_unique_batrider_2: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L466) |
| slow | 6 / 12 / 18 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L476) |

### Firefly
- ID: `batrider_firefly` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5985)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 48 / 42 / 36 / 30; mana: 100; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (damage_per_second); duration=15 [duration]; area=250 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 12 / 18 / 24 / 30 (movement_speed_pct_total); duration=15 [duration]; **verified**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; duration=15 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=15 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 48 / 42 / 36 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L503) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L507) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L499) |
| damage_per_second | 20 / 40 / 60 / 80 | Talent special_bonus_unique_batrider_4: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L513) |
| radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L519) |
| duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L524) |
| tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L528) |
| tree_radius | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L529) |
| movement_speed_pct_total | 12 / 18 / 24 / 30 % | Talent special_bonus_unique_batrider_3: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L534) |

### APPLICATION DAMAGE:
- ID: `batrider_sticky_napalm_application_damage` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5969)
- Режим: NotLearnable; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Smoldering Resin
- ID: `batrider_smoldering_resin` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6018)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- DamageOverTime / Physical; Enemy/Single; base; 20 (tick_attack_damage_pct); duration=2 [total_ticks]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Batrider#Smoldering_Resin).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| total_ticks | 2 | Talent special_bonus_unique_batrider_smoldering_resin_ticks: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L347) |
| tick_rate | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L352) |
| tick_attack_damage_pct | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L353) |

### Flaming Lasso
- ID: `batrider_flaming_lasso` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5997)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 90 / 75 / 60; mana: 125 / 150 / 175; range: 200; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 2.25 / 2.75 / 3.25 (duration); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 125 / 250 / 375 (damage); duration=2.25 / 2.75 / 3.25 [duration]; **contradicted**; AbilityDescription.
- Pull; Enemy/Single; base; 300 / 300 / 300 (drag_distance); duration=2.25 / 2.75 / 3.25 [duration]; **untested**; AbilityDescription.
- Phase; Enemy/Single; base; —; duration=2.25 / 2.75 / 3.25 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Batrider#Flaming_Lasso).
- Disarm; Caster/Single; base; 2.25 / 2.75 / 3.25 (duration); **verified**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Scepter'}; 2.25 / 2.75 / 3.25 (duration); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; {'kind': 'Scepter'}; 125 / 250 / 375 (damage); duration=2.25 / 2.75 / 3.25 [duration]; **contradicted**; AbilityDescription.
- Pull; Enemy/Single; {'kind': 'Scepter'}; 300 / 300 / 300 (drag_distance); duration=2.25 / 2.75 / 3.25 [duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 75 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L597) |
| AbilityManaCost | 125 / 150 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L574) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L569) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L564) |
| duration | 2.25 / 2.75 / 3.25 | Talent special_bonus_unique_batrider_1: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L580) |
| drag_distance | 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L585) |
| break_distance | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L586) |
| damage | 125 / 250 / 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L587) |
| grab_radius_scepter | — | Scepter : Delta 650 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L592) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_batrider.txt#L601) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
