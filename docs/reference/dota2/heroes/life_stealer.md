# Lifestealer

ID: 54 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=54), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lifestealer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Вселение и атаки, зависящие от жертвы, меняют роль чужого тела.
- **Свобода применения и контригра:** Выбор носителя, засады или спасения; избегать изоляции и учитывать выход.
- **Урок для кастомок:** Вселение как временная совместная механика управления.

## Исходные параметры (Valve API)
- STR 23 + 2.4; AGI 15 + 1.9; INT 15 + 1.8.
- HP 660; mana 255; атака 46–52; броня 3.5; MR 25; MS 320; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +4 All Attributes — `special_bonus_all_stats_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L43)).
- Уровень 10: +15 Movement Speed — `special_bonus_movement_speed_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L44)).
- Уровень 15: +175 Infest Damage — `special_bonus_unique_lifestealer_infest_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L45)).
- Уровень 15: 50 Attack Speed on Open Wounds Target — `special_bonus_unique_lifestealer_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L46)).
- Уровень 20: +12% Infest Target Movespeed/Health — `special_bonus_unique_lifestealer_infest_target_bonus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L47)).
- Уровень 20: +25% Open Wounds Lifesteal — `special_bonus_unique_lifestealer_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L48)).
- Уровень 25: +1% Feast Heal and Damage — `special_bonus_unique_lifestealer_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L49)).
- Уровень 25: +1s Rage Duration — `special_bonus_unique_lifestealer` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L50)).

## Способности и дополнительные действия

### Rage
- ID: `life_stealer_rage` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1057)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 21 / 20 / 19 / 18; mana: 80 / 100 / 120 / 140; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; duration=3 / 4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 80 (magic_resist); duration=3 / 4 / 5 / 6 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 6 / 9 / 12 / 15 (movespeed_bonus); duration=3 / 4 / 5 / 6 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 20 / 19 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L440) |
| AbilityManaCost | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L444) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L436) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L435) |
| duration | 3 / 4 / 5 / 6 | Talent special_bonus_unique_lifestealer: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L452) |
| magic_resist | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L457) |
| debuff_immunity | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L465) |
| movespeed_bonus | 6 / 9 / 12 / 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L470) |

### Open Wounds
- ID: `life_stealer_open_wounds` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1088)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 25 / 20 / 15; mana: 90; range: 300 / 400 / 500 / 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 50 (slow_tooltip); duration=7 [duration]; **verified**; AbilityDescription.
- Lifesteal; Ally/Single; base; 20 / 30 / 40 / 50 (heal_percent); duration=7 [duration]; **verified**; AbilityDescription.
- SpellLifesteal; Ally/Single; base; 20 / 30 / 40 / 50 (heal_percent); duration=7 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Open_Wounds).
- AttackSpeed; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_lifestealer_4'} / 15; 50 (attack_speed_on_target); duration=7 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Open_Wounds).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 25 / 20 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L596) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L600) |
| AbilityCastRange | 300 / 400 / 500 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L591) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L590) |
| duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L606) |
| slow_steps | -50 / -50 / -40 / -30 / -20 / -10 / -10 / -10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L607) |
| heal_percent | 20 / 30 / 40 / 50 % | Talent special_bonus_unique_lifestealer_6: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L611) |
| spread_radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L617) |
| slow_step_pct_of_max | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L622) |
| slow_tooltip | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L623) |
| attack_speed_on_target | 0 | Talent special_bonus_unique_lifestealer_4: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L632) |

### Feast
- ID: `life_stealer_feast` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1070)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 1.45 / 2.05 / 2.65 / 3.25 (hp_damage_percent); **verified**; AbilityDescription.
- Heal; Caster/Single; base; 1.45 / 2.05 / 2.65 / 3.25 (hp_leech_percent); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- MaxHealth; Caster/Single; base; 10 (bonus_hp_per_hero); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| hp_leech_percent | 1.45 / 2.05 / 2.65 / 3.25 % | Talent special_bonus_unique_lifestealer_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L546) |
| hp_damage_percent | 1.45 / 2.05 / 2.65 / 3.25 % | Talent special_bonus_unique_lifestealer_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L551) |
| creep_deny_percent | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L557) |
| bonus_hp_per_hero | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L559) |
| bonus_hp_per_creep | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L560) |
| bonus_hp_per_creep_num_required | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L561) |

### Ghoul Frenzy
- ID: `life_stealer_ghoul_frenzy` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1083)
- Режим: Passive / NotLearnable; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; — (attack_speed_bonus); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| movement_speed_bonus | 0 | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L666) |
| attack_speed_bonus | — | HeroLevel : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L671) |

### Infest
- ID: `life_stealer_infest` | слот 5 | ultimate, has_shard_upgrade, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1098)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: Magical; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 80 / 65 / 50; mana: 100 / 125 / 150; range: 150; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Infest).
- Hidden; Caster/Single; base; —; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Infest).
- HealthRegen; Caster/Single; base; 2 / 3 / 4 (self_regen); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 150 / 275 / 400 (damage); area=600 [radius]; **verified**; AbilityDescription.
- Conversion; Enemy/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 15 / 20 / 25 (bonus_movement_speed); **verified**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 15 / 20 / 25 (bonus_movement_speed); **untested**; AbilityDescription.
- MaxHealth; Ally/Single; base; 400 / 800 / 1200 (bonus_health); **untested**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Infest).
- DamageOverTime / Pure; Owned/Single; base; 1.5 / 0.75 / 0 (creep_max_hp_drain_pct_per_second); **untested**; AbilityDescription.
- Hidden; Caster/Single; {'kind': 'Scepter'}; —; duration=4 [infest_duration_enemy]; **untested**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Scepter'}; —; duration=4 [infest_duration_enemy]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Consume).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Shard'}; 30 (dot_damage_as_pct_of_damage_dealt); duration=3 [dot_duration]; area=600 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Consume).
- TriggersAbility / life_stealer_open_wounds; Enemy/Area; {'kind': 'Shard'}; 3 (dot_duration); area=600 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 65 / 50 | Scepter : Replace 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L754) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L706) |
| AbilityCastRange | 150 | Scepter : Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L744) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L701) |
| radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L713) |
| damage | 150 / 275 / 400 | Talent special_bonus_unique_lifestealer_infest_damage: Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L718) |
| bonus_movement_speed | 15 / 20 / 25 % | Talent special_bonus_unique_lifestealer_infest_target_bonus: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L724) |
| bonus_health | 400 / 800 / 1200 | Talent special_bonus_unique_lifestealer_infest_target_bonus: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L729) |
| self_regen | 2 / 3 / 4 % | Scepter : Percent 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L734) |
| infest_duration_enemy | 0 | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L739) |
| attack_rate_enemy | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L749) |
| creep_max_hp_drain_pct_per_second | 1.5 / 0.75 / 0 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L759) |
| can_target_ancients | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L765) |
| dot_damage_as_pct_of_damage_dealt | 0 % | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L769) |
| dot_duration | 0 | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L775) |
| dot_tick_interval | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L780) |

### Consume
- ID: `life_stealer_consume` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1122)
- Режим: NoTarget / Unrestricted / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / life_stealer_infest; Enemy/—; base; —; **untested**; AbilityDescription.
- InstantKill; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lifestealer#Consume).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_life_stealer.txt#L882) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
