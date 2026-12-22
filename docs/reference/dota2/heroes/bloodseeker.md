# Bloodseeker

ID: 4 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=4), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Bloodseeker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Здоровье других влияет на преследование; Rupture делает движение рискованным.
- **Свобода применения и контригра:** Гнаться или удерживать позицию, учитывать собственное здоровье; не двигаться без необходимости при Rupture.
- **Урок для кастомок:** Инверсия привычного уклонения создаёт интересный тип босса.

## Исходные параметры (Valve API)
- STR 24 + 2.7; AGI 24 + 3.1; INT 17 + 2.
- HP 680; mana 279; атака 59–65; броня 6; MR 25; MS 290; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Nuker, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L58)).
- Уровень 10: +30 Bloodrage Attack Speed — `special_bonus_unique_bloodseeker_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L59)).
- Уровень 15: -0.7% Bloodrage Max Health DPS — `special_bonus_unique_bloodseeker` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L60)).
- Уровень 15: +100 Blood Rite Damage — `special_bonus_unique_bloodseeker_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L61)).
- Уровень 20: +400 Rupture Cast Range — `special_bonus_unique_bloodseeker_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L62)).
- Уровень 20: +15 Agility — `special_bonus_agility_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L63)).
- Уровень 25: +3s Blood Rite Silence Duration — `special_bonus_unique_bloodseeker_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L64)).
- Уровень 25: +15% Max Thirst Move Speed — `special_bonus_unique_bloodseeker_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L65)).

## Способности и дополнительные действия

### Bloodrage
- ID: `bloodseeker_bloodrage` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2508)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 55 / 80 / 105 / 130 (attack_speed); duration=8 [duration]; **verified**; AbilityDescription.
- SpellAmplification; Caster/Single; base; 12 / 16 / 20 / 24 (spell_amp); duration=8 [duration]; **verified**; AbilityDescription.
- HealthCost / Pure; Caster/Single; base; 1.2 (damage_pct); duration=8 [duration]; **untested**; AbilityDescription.
- Nuke / Pure; Enemy/Single; {'kind': 'Shard'}; 1.5 (max_health_dmg_pct); **contradicted**; AbilityDescription.
- AttackModifier; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L357) |
| AbilityManaCost | 0 | Facet special_bonus_facet_bloodseeker_old_blood: Replace 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L405) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L370) |
| attack_speed | 55 / 80 / 105 / 130 | Talent special_bonus_unique_bloodseeker_5: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L371) |
| spell_amp | 12 / 16 / 20 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L376) |
| damage_pct | 1.2 % | Talent special_bonus_unique_bloodseeker: Delta -0.7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L380) |
| max_health_dmg_pct | 0 % | Shard : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L386) |

### Blood Rite
- ID: `bloodseeker_blood_bath` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2519)
- Режим: Aoe / Point; цель: — / —; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 90 / 100 / 110 / 120; range: 1500; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Area; base; 100 / 155 / 210 / 265 (damage); area=600 [radius]; **verified**; AbilityDescription.
- Silence; Enemy/Area; base; 3 / 4 / 5 / 6 (silence_duration); area=600 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=600 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bloodseeker#Blood_Rite).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L445) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L438) |
| AbilityCastRange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L430) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L431) |
| radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L449) |
| silence_duration | 3 / 4 / 5 / 6 | Talent special_bonus_unique_bloodseeker_7: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L454) |
| damage | 100 / 155 / 210 / 265 | Talent special_bonus_unique_bloodseeker_2: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L459) |
| delay | 2.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L472) |
| delay_plus_castpoint_tooltip | 2.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L473) |

### Thirst
- ID: `bloodseeker_thirst` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2527)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 12 / 20 / 28 / 36 (bonus_movement_speed); **verified**; AbilityDescription.
- Vision; Enemy/Global; base; —; **verified**; AbilityDescription.
- TrueSight; Enemy/Global; base; —; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityManaCost | 0 | Facet special_bonus_facet_bloodseeker_bloodrush: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L501) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L486) |
| min_bonus_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L507) |
| bonus_movement_speed | 12 / 20 / 28 / 36 % | Talent special_bonus_unique_bloodseeker_4: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L508) |
| max_bonus_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L533) |
| visibility_threshold_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L534) |
| invis_threshold_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L535) |
| linger_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L536) |

### Sanguivore
- ID: `bloodseeker_sanguivore` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2540)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Caster/Single; base; 30 (base_heal); **contradicted**; AbilityDescription.
- Heal; Caster/Single; base; — (heal_hp_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L688) |
| base_heal | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L698) |
| heal_hp_pct | — % | HeroLevel : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L699) |
| creep_lifesteal_reduction_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L704) |
| half_bonus_aoe | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L707) |

### Rupture
- ID: `bloodseeker_rupture` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2560)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 75 / 70 / 65; mana: 125 / 175 / 225; range: 800; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 10 (hp_pct); **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Single; base; 45 / 50 / 55 (movement_damage_pct); duration=7 / 9 / 11 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 75 / 70 / 65 | Scepter : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L622) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L571) |
| AbilityCastRange | 800 | Talent special_bonus_unique_bloodseeker_3: Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L612) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L563) |
| AbilityCharges | 0 | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L617) |
| duration | 7 / 9 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L581) |
| movement_damage_pct | 45 / 50 / 55 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L582) |
| hp_pct | 10 % | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L587) |
| damage_cap_amount | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bloodseeker.txt#L594) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
