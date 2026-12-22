# Abaddon

ID: 102 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=102), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Abaddon). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Перераспределение риска: щит, лечение ценой здоровья и превращение входящего урона в ресурс.
- **Свобода применения и контригра:** Выбор между спасением себя и союзника; не кормить Borrowed Time уроном, растягивать бой.
- **Урок для кастомок:** В PvE хорошо работает танк, который защищает других, а не только накапливает HP.

## Исходные параметры (Valve API)
- STR 21 + 2.6; AGI 22 + 1.5; INT 19 + 2.
- HP 620; mana 303; атака 22–32; броня 2.6666667; MR 25; MS 325; BAT 1.5; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Carry, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +20 Curse of Avernus DPS — `special_bonus_unique_abaddon_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L52)).
- Уровень 10: +125 Mist Coil Cast Range — `special_bonus_unique_abaddon_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L53)).
- Уровень 15: +10% Withering Mist Health Restoration Reduction — `special_bonus_unique_abaddon_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L54)).
- Уровень 15: -10s Borrowed Time Cooldown — `special_bonus_unique_abaddon_borrowed_time_cd` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L55)).
- Уровень 20: +80 Aphotic Shield Barrier Amount — `special_bonus_unique_abaddon` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L56)).
- Уровень 20: +2s Borrowed Time Duration — `special_bonus_unique_abaddon_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L57)).
- Уровень 25: +50 Curse of Avernus Attack Speed Bonus — `special_bonus_unique_abaddon_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L58)).
- Уровень 25: 2 Aphotic Shield Charges — `special_bonus_unique_abaddon_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L59)).

## Способности и дополнительные действия

### Mist Coil
- ID: `abaddon_death_coil` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9690)
- Режим: UnitTarget; цель: Both / Hero / Creep; тип урона: Magical; immunity: AlliesYesEnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 8 / 7 / 6 / 5; mana: 50 / 55 / 60 / 65; range: 625; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 95 / 170 / 245 / 320 (damage_heal); **verified**; AbilityDescription.
- Heal; Ally/Single; base; 95 / 170 / 245 / 320 (damage_heal); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 60 (movement_speed_pct); duration=0.7 / 0.8 / 0.9 / 1 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 60 (movement_speed_pct); duration=0.7 / 0.8 / 0.9 / 1 [duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 95 / 170 / 245 / 320 (damage_heal); area=400 [effect_radius]; **untested**; AbilityDescription.
- Heal; Ally/Area; {'kind': 'Scepter'}; 95 / 170 / 245 / 320 (damage_heal); area=400 [effect_radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; 60 (movement_speed_pct); duration=0.7 / 0.8 / 0.9 / 1 [duration]; area=400 [effect_radius]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Area; {'kind': 'Scepter'}; 60 (movement_speed_pct); duration=0.7 / 0.8 / 0.9 / 1 [duration]; area=400 [effect_radius]; **untested**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Scepter'}; 100 (damage_percentage_on_perform_attack); area=400 [effect_radius]; **untested**; AbilityDescription.
- ItemPotency; Caster/Single; {'kind': 'Scepter'}; 80 (potency); **untested**; AbilityDescription.
- HealthCost / HpRemoval; Caster/Single; base; 95 / 170 / 245 / 320 (damage_heal); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 / 7 / 6 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L278) |
| AbilityManaCost | 50 / 55 / 60 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L282) |
| AbilityCastRange | 625 | Talent special_bonus_unique_abaddon_7: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L288) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L274) |
| self_damage_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L293) |
| missile_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L297) |
| damage_heal | 95 / 170 / 245 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L298) |
| effect_radius | 0 | Scepter : Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L303) |
| perform_attack | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L310) |
| potency | 0 % | Scepter : Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L316) |
| damage_percentage_on_perform_attack | 0 % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L322) |
| duration | 0.7 / 0.8 / 0.9 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L328) |
| movement_speed_pct | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L332) |

### Aphotic Shield
- ID: `abaddon_aphotic_shield` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9700)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: Magical; immunity: AlliesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 11 / 9 / 7; mana: 110 / 120 / 130 / 140; range: 550; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Ally/Single; base; —; **verified**; AbilityDescription.
- Barrier / All; Ally/Single; base; 120 / 150 / 180 / 210 (damage_absorb); duration=12 [duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 120 / 150 / 180 / 210 (damage_absorb); area=675 [radius]; **verified**; AbilityDescription.
- DamageReflection; Enemy/Area; {'kind': 'Shard'}; 75 (absorb_to_damage); area=675 [absorb_damage_aoe]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 11 / 9 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L372) |
| AbilityManaCost | 110 / 120 / 130 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L365) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L360) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L361) |
| AbilityCharges | 0 | Talent special_bonus_unique_abaddon_2: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L408) |
| AbilityChargeRestoreTime | 12 / 10 / 8 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L414) |
| duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L377) |
| radius | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L382) |
| damage_absorb | 120 / 150 / 180 / 210 | Talent special_bonus_unique_abaddon: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L387) |
| absorb_to_damage | 0 % | Shard : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L393) |
| absorb_damage_aoe | 0 | Shard : Delta 675 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L399) |

### Curse of Avernus
- ID: `abaddon_frostmourne` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9714)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 10 / 15 / 20 / 25 (curse_slow); duration=3 [curse_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 12 / 20 / 28 / 36 (curse_dps); duration=3 [curse_duration]; **verified**; AbilityDescription.
- AttackSpeed; Ally/Single; base; 15 / 20 / 25 / 30 (curse_attack_speed); duration=3 [curse_duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 22.5 / 30 / 37.5 / 45 (curse_self_attack_speed); duration=3 [curse_duration]; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| curse_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L469) |
| curse_slow | 10 / 15 / 20 / 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L470) |
| curse_attack_speed | 15 / 20 / 25 / 30 | Talent special_bonus_unique_abaddon_3: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L471) |
| curse_self_attack_speed | 22.5 / 30 / 37.5 / 45 | Talent special_bonus_unique_abaddon_3: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L476) |
| curse_self_attack_speed_multiplier_tooltip_only | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L481) |
| curse_dps | 12 / 20 / 28 / 36 | Talent special_bonus_unique_abaddon_5: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L483) |
| tower_dps_penalty_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L488) |
| curse_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L489) |

### Withering Mist
- ID: `abaddon_withering_mist` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9711)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealReduction; Enemy/Single; base; 35 (max_heal_reduction_pct); duration=5 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| min_heal_reduction_pct | 10 % | Talent special_bonus_unique_abaddon_6: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L436) |
| max_heal_reduction_pct | 35 % | HeroLevel : Delta 1; Talent special_bonus_unique_abaddon_6: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L441) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L447) |

### Borrowed Time
- ID: `abaddon_borrowed_time` | слот 5 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9721)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 85 / 75 / 65; mana: 0 / 0 / 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- DamageNegation / All; Caster/Single; base; —; duration=4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- Heal; Caster/Single; base; —; duration=4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 85 / 75 / 65 | Talent special_bonus_unique_abaddon_borrowed_time_cd: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L525) |
| AbilityManaCost | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L519) |
| hp_threshold | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L530) |
| duration | 4 / 5 / 6 | Talent special_bonus_unique_abaddon_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_abaddon.txt#L531) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
