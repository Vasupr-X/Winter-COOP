# Huskar

ID: 59 • Strength • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=59), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Huskar). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Здоровье заменяет часть традиционной стоимости и определяет боевое состояние.
- **Свобода применения и контригра:** Балансировать опасный порог и восстановление; использовать антихил, контроль.
- **Урок для кастомок:** Низкое здоровье как осознанное состояние, не просто наказание.

## Исходные параметры (Valve API)
- STR 22 + 3.4; AGI 10 + 1.8; INT 18 + 0.
- HP 640; mana 216; атака 43–48; броня 1.6666667; MR 25; MS 290; BAT 1.6; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +0.75s Inner Fire Duration — `special_bonus_unique_huskar_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L51)).
- Уровень 10: +2s Life Break Slow Duration — `special_bonus_unique_huskar_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L52)).
- Уровень 15: +5 Burning Spear Burn Damage — `special_bonus_unique_huskar_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L53)).
- Уровень 15: +12% Lifesteal — `special_bonus_lifesteal_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L54)).
- Уровень 20: +30% Berserker's Blood Regen — `special_bonus_unique_huskar_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L55)).
- Уровень 20: -5s Life Break Cooldown — `special_bonus_unique_huskar_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L56)).
- Уровень 25: +6s Burning Spear Duration — `special_bonus_unique_huskar_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L57)).
- Уровень 25: +22% Life Break Damage — `special_bonus_unique_huskar` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L58)).

## Способности и дополнительные действия

### Inner Fire
- ID: `huskar_inner_fire` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5428)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 0; range: 500; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Huskar#Inner_Fire).
- HealthCost / Magical; Caster/Single; base; 75 / 100 / 125 / 150 (health_cost); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 110 / 180 / 250 / 320 (damage); area=500 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 400 (knockback_distance); duration=1 [knockback_duration]; area=500 [radius]; **contradicted**; AbilityDescription.
- Silence; Enemy/Area; base; 1.5 / 2 / 2.5 / 3 (disarm_duration); area=500 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L400) |
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L364) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L365) |
| health_cost | 75 / 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L379) |
| damage | 110 / 180 / 250 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L380) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L385) |
| disarm_duration | 1.5 / 2 / 2.5 / 3 | Talent special_bonus_unique_huskar_3: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L390) |
| knockback_distance | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L396) |
| min_knockback_distance | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L397) |
| knockback_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L398) |
| min_knockback_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L399) |

### Burning Spear
- ID: `huskar_burning_spear` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5440)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 0 / 0 / 0 / 0; mana: 0 / 0 / 0 / 0; range: 450; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 4 / 8 / 12 / 16 (burn_damage); duration=9 [duration]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 0.6 (burn_damage_max_pct); duration=9 [duration]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- HealthCost / Magical; Caster/Single; base; 2 (max_health_cost); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L444) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L448) |
| AbilityCastRange | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L439) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L440) |
| max_health_cost | 2 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L454) |
| burn_damage | 4 / 8 / 12 / 16 | Talent special_bonus_unique_huskar_2: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L459) |
| burn_damage_max_pct | 0.6 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L464) |
| duration | 9 | Talent special_bonus_unique_huskar_5: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L469) |

### Berserker's Blood
- ID: `huskar_berserkers_blood` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5457)
- Режим: Passive; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 170 / 220 / 270 / 320 (maximum_attack_speed); **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 15 / 20 / 25 / 30 (maximum_magic_resist); **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 25 / 40 / 55 / 70 (maximum_health_regen); **verified**; AbilityDescription.
- HealthCost / Magical; Caster/Single; {'kind': 'Shard'}; 30 (activation_healthcost_pct); **contradicted**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Shard'}; 3 (activation_heal_pct_per_debuff); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L490) |
| maximum_attack_speed | 170 / 220 / 270 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L498) |
| maximum_health_regen | 25 / 40 / 55 / 70 % | Talent special_bonus_unique_huskar_6: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L499) |
| maximum_magic_resist | 15 / 20 / 25 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L512) |
| hp_threshold_max | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L513) |
| activatable | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L515) |
| activation_healthcost_pct | 0 % | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L520) |
| activation_cooldown | 0 | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L525) |
| activation_delay | 0 | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L530) |
| activation_heal_pct_per_debuff | 0 % | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L535) |

### Blood Magic
- ID: `huskar_blood_magic` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5454)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MaxMana; Caster/Single; base; —; **verified**; AbilityDescription.
- HealthCost / Magical; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Life Break
- ID: `huskar_life_break` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5472)
- Режим: UnitTarget; цель: Enemy / Hero / Creep; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 13 / 11; mana: 0 / 0 / 0; range: 550; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthCost / Magical; Caster/Single; base; 32 / 38 / 44 (tooltip_health_cost_percent); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 32 / 38 / 44 (tooltip_health_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -60 / -60 / -60 (movespeed); duration=3 / 4 / 5 [slow_duration_tooltip]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 60 / 100 / 140 (attack_speed); duration=3 / 4 / 5 [slow_duration_tooltip]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 1200 (charge_speed); **verified**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 80 (immunity_resist); **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Huskar#Life_Break).
- Taunt; Enemy/Single; {'kind': 'Scepter'}; 3 (taunt_duration); **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; ClientTest.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 13 / 11 | Talent special_bonus_unique_huskar_7: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L641) |
| AbilityManaCost | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L577) |
| AbilityCastRange | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L581) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L572) |
| health_cost_percent | 0.32 / 0.38 / 0.44 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L587) |
| health_damage | 0.32 / 0.38 / 0.44 | Talent special_bonus_unique_huskar: Delta 0.22 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L588) |
| charge_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L593) |
| tooltip_health_damage | 32 / 38 / 44 % | Talent special_bonus_unique_huskar: Delta 22 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L594) |
| tooltip_health_cost_percent | 32 / 38 / 44 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L599) |
| movespeed | -60 / -60 / -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L605) |
| attack_speed | 60 / 100 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L606) |
| AbilityDuration | 3 / 4 / 5 | Talent special_bonus_unique_huskar_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L607) |
| slow_duration_tooltip | 3 / 4 / 5 | Talent special_bonus_unique_huskar_4: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L612) |
| taunt_duration | 0 | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L617) |
| cast_range_bonus | 0 | Scepter : Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L622) |
| immunity_resist | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_huskar.txt#L647) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
