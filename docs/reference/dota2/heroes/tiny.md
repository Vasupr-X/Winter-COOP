# Tiny

ID: 19 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=19), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Tiny). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Подбрасывание других сущностей и деревья дают разные способы применения физической силы.
- **Свобода применения и контригра:** Выбирать объект и точку Toss, осаду или комбинацию; избегать тесных позиций.
- **Урок для кастомок:** Перенос чужих тел и объектов повышает системную глубину.

## Исходные параметры (Valve API)
- STR 30 + 4.2; AGI 0 + 0; INT 19 + 2.4.
- HP 800; mana 303; атака 61–67; броня 0; MR 25; MS 275; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Pusher, Initiator, Durable, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +150 Avalanche Cast Range — `special_bonus_unique_tiny_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L55)).
- Уровень 10: +3 Tree Grab Attacks — `special_bonus_unique_tiny_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L56)).
- Уровень 15: +10 Strength — `special_bonus_strength_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L57)).
- Уровень 15: +90 Avalanche Damage — `special_bonus_unique_tiny` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L58)).
- Уровень 20: +60 Tree Grab Base Damage — `special_bonus_unique_tiny_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L59)).
- Уровень 20: Toss Requires No Target — `special_bonus_unique_tiny_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L60)).
- Уровень 25: -8s Avalanche Cooldown — `special_bonus_unique_tiny_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L61)).
- Уровень 25: 2 Toss Charges — `special_bonus_unique_tiny_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L62)).

## Способности и дополнительные действия

### Avalanche
- ID: `tiny_avalanche` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3232)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 23 / 20 / 17 / 14; mana: 105 / 120 / 135 / 150; range: 600; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 90 / 180 / 270 / 360 (avalanche_damage); duration=1.5 [total_duration]; area=325 / 340 / 355 / 370 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.5 (total_duration); area=325 / 340 / 355 / 370 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Avalanche).
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Avalanche).
- Interrupt; Enemy/Area; base; —; area=325 / 340 / 355 / 370 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 / 20 / 17 / 14 | Talent special_bonus_unique_tiny_3: Delta -8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L378) |
| AbilityManaCost | 105 / 120 / 135 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L345) |
| AbilityCastRange | 600 | Talent special_bonus_unique_tiny_4: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L351) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L341) |
| radius | 325 / 340 / 355 / 370 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L356) |
| tick_interval | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L361) |
| total_duration | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L362) |
| tick_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L363) |
| stun_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L364) |
| projectile_speed | 1500 | Talent special_bonus_unique_tiny_4: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L365) |
| avalanche_damage | 90 / 180 / 270 / 360 | Talent special_bonus_unique_tiny: Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L372) |

### Toss
- ID: `tiny_toss` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3246)
- Режим: UnitTarget / Aoe / RuneTarget; цель: Custom / Custom; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 125; range: 800 / 900 / 1000 / 1100; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reposition; Enemy/Single; base; —; duration=1.1 [duration]; **contradicted**; AbilityDescription.
- Reposition; Ally/Single; base; —; duration=1.1 [duration]; **contradicted**; AbilityDescription.
- Stun; Enemy/Single; base; 1.1 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Toss).
- Nuke / Magical; Enemy/Area; base; 90 / 180 / 270 / 360 (toss_damage); area=275 [radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 90 / 180 / 270 / 360 (toss_damage); **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Toss).
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Toss).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L409) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L413) |
| AbilityCastRange | 800 / 900 / 1000 / 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L404) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L405) |
| AbilityCharges | — | Talent special_bonus_unique_tiny_2: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L446) |
| duration | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L423) |
| grab_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L424) |
| radius | 275 | Shard : Replace 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L428) |
| toss_damage | 90 / 180 / 270 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L434) |
| toss_land_damage_pct | 0 % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L439) |

### Tree Grab
- ID: `tiny_tree_grab` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3277)
- Режим: UnitTarget; цель: Custom / Tree / Custom; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 16 / 13 / 10 / 7; mana: 40 / 35 / 30 / 25; range: 275; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 10 / 20 / 30 / 40 (bonus_damage); **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 300 (attack_range); **verified**; AbilityDescription.
- Cleave; Enemy/Area; base; 70 / 80 / 90 / 100 (splash_pct); area=400 [splash_range]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 13 / 10 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L519) |
| AbilityManaCost | 40 / 35 / 30 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L523) |
| AbilityCastRange | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L514) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L515) |
| attack_count | 5 / 6 / 7 / 8 | Talent special_bonus_unique_tiny_6: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L533) |
| bonus_damage | 10 / 20 / 30 / 40 | Talent special_bonus_unique_tiny_7: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L540) |
| bonus_damage_buildings | 30 / 40 / 50 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L545) |
| attack_range | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L549) |
| splash_width | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L550) |
| splash_range | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L554) |
| splash_pct | 70 / 80 / 90 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L559) |

### Tree Volley
- ID: `tiny_tree_channel` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3295)
- Режим: Channelled / Point / Aoe; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 17; mana: 150; range: 1200; cast point: 0.2; channel: 2.5.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / tiny_toss_tree; Enemy/Area; base; —; area=400 [splash_radius]; **contradicted**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Tree_Volley).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Tree_Volley).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L639) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L643) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L632) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L633) |
| AbilityChannelTime | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L631) |
| speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L649) |
| range | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L650) |
| splash_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L651) |
| tree_grab_radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L656) |
| interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L661) |

### Insurmountable
- ID: `tiny_insurmountable` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3307)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- StatusResistance; Caster/Single; base; 10 (str_to_status_resist_pct); **verified**; AbilityDescription.
- SlowResistance; Caster/Single; base; 15 (str_to_slow_resist_pct); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| str_to_slow_resist_pct | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L776) |
| str_to_status_resist_pct | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L777) |

### Grow
- ID: `tiny_grow` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3252)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 60 / 120 / 180 (bonus_damage); **verified**; AbilityDescription.
- Armor; Caster/Single; base; 5 / 10 / 15 (bonus_armor); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 10 / 20 / 30 (move_speed); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; -35 (attack_speed_reduction); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 50 / 200 / 350 (toss_bonus_damage); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Single; {'kind': 'Shard'}; — (land_tree_damage_tooltip); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; {'kind': 'Shard'}; — (land_movement_slow); duration=3 [land_debuff_duration]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Single; {'kind': 'Shard'}; — (land_attack_slow); duration=3 [land_debuff_duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_armor | 5 / 10 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L684) |
| bonus_damage | 60 / 120 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L685) |
| attack_speed_reduction | -35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L690) |
| toss_bonus_damage | 50 / 200 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L694) |
| move_speed | 10 / 20 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L699) |
| land_movement_slow | — % | Shard : Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L701) |
| land_attack_slow | — | Shard : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L706) |
| land_debuff_duration | — | Shard : Replace 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L713) |
| land_radius_tooltip | — | Shard : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L719) |
| land_toss_damage_tooltip | — % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L724) |
| land_tree_damage_tooltip | — | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L730) |

### Tree Throw
- ID: `tiny_toss_tree` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3285)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; —; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 10 / 20 / 30 / 40 (bonus_damage); **untested**; AbilityDescription.
- Cleave; Enemy/Area; base; —; area=275 [splash_radius]; **verified**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Tree_Throw).
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tiny#Tree_Throw).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L586) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L587) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L594) |
| range | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L595) |
| bonus_damage | 10 / 20 / 30 / 40 | Talent special_bonus_unique_tiny_7: Delta 60; Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L596) |
| splash_radius | 275 | Shard : Replace 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tiny.txt#L603) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
