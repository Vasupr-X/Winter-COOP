# Muerta

ID: 138 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=138), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Muerta). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Изменение типа боевого взаимодействия, призрачная зона и рикошетные траектории.
- **Свобода применения и контригра:** Вести огонь в нужном состоянии и выбирать углы; пережидать форму и использовать подходящий тип урона.
- **Урок для кастомок:** Смена правил взаимодействия сильнее простого усиления урона.

## Исходные параметры (Valve API)
- STR 19 + 2; AGI 21 + 2.7; INT 23 + 3.6.
- HP 580; mana 351; атака 51–54; броня 3.5; MR 25; MS 295; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +300 Dead Shot Cast Range — `special_bonus_unique_muerta_dead_shot_range` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L58)).
- Уровень 10: +20 Attack Speed — `special_bonus_attack_speed_20` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L59)).
- Уровень 15: The Calling summons 2 additional revenants — `special_bonus_unique_muerta_the_calling_num_revenants` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L60)).
- Уровень 15: +15 Intelligence — `special_bonus_intelligence_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L61)).
- Уровень 20: +2s Pierce the Veil Duration — `special_bonus_unique_muerta_pierce_the_veil_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L62)).
- Уровень 20: +20% The Calling Movement Slow — `special_bonus_unique_muerta_the_calling_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L63)).
- Уровень 25: +15% Gunslinger Chance — `special_bonus_unique_muerta_gunslinger_double_shot_chance` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L64)).
- Уровень 25: 2 Dead Shot Charges — `special_bonus_unique_muerta_dead_shot_charges` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L65)).

## Способности и дополнительные действия

### Dead Shot
- ID: `muerta_dead_shot` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11991)
- Режим: UnitTarget / VectorTargeting; цель: Enemy / Hero / Basic / Tree; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 100 / 120 / 140 / 160; range: 1000; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 175 / 250 / 325 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 100 / 175 / 250 / 325 (damage); area=150 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -100 (impact_slow_percent); duration=1 [impact_slow_duration]; **verified**; AbilityDescription.
- Fear; Enemy/Single; base; 0.8 / 0.95 / 1.1 / 1.25 (ricochet_fear_duration); **verified**; AbilityDescription.
- SlowResistance; Enemy/Single; base; —; duration=0.8 / 0.95 / 1.1 / 1.25 [ricochet_fear_duration]; **untested**; AbilityDescription.
- Phase; Enemy/Single; base; —; duration=0.8 / 0.95 / 1.1 / 1.25 [ricochet_fear_duration]; **untested**; AbilityDescription.
- SlowResistance; Enemy/Area; {'kind': 'Scepter'}; —; duration=0.8 / 0.95 / 1.1 / 1.25 [ricochet_fear_duration]; area=150 [radius]; **untested**; AbilityDescription.
- Phase; Enemy/Area; {'kind': 'Scepter'}; —; duration=0.8 / 0.95 / 1.1 / 1.25 [ricochet_fear_duration]; area=150 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 225 / 300 / 375 / 450 (damage); area=150 [radius]; **untested**; AbilityDescription.
- Fear; Enemy/Area; {'kind': 'Scepter'}; 0.8 / 0.95 / 1.1 / 1.25 (ricochet_fear_duration); area=150 [radius]; **untested**; AbilityDescription.
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Muerta#Dead_Shot).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Muerta#Dead_Shot).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=150 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L263) |
| AbilityManaCost | 100 / 120 / 140 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L267) |
| AbilityCastRange | 1000 | Talent special_bonus_unique_muerta_dead_shot_range: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L273) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L259) |
| AbilityCharges | — | Talent special_bonus_unique_muerta_dead_shot_charges: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L313) |
| damage | 100 / 175 / 250 / 325 | Scepter : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L278) |
| speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L284) |
| radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L285) |
| ricochet_radius_start | 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L290) |
| ricochet_radius_end | 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L291) |
| ricochet_radius_expansion_per_second | — | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L292) |
| ricochet_distance_multiplier | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L296) |
| ricochet_fear_duration | 0.8 / 0.95 / 1.1 / 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L297) |
| impact_slow_percent | -100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L298) |
| impact_slow_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L299) |
| scepter_pierces | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L300) |

### The Calling
- ID: `muerta_the_calling` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12005)
- Режим: Point / Aoe / CanSelfCast; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 30 / 28 / 26 / 24; mana: 135 / 150 / 165 / 180; range: 600; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 45 / 90 / 135 / 180 (damage); area=120 [hit_radius]; **contradicted**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; 4 (num_revenants); duration=5 / 6 / 7 / 8 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -20 (aura_movespeed_slow); duration=5 / 6 / 7 / 8 [duration]; area=340 [dead_zone_distance]; **verified**; AbilityDescription.
- Silence; Enemy/Area; base; 1.5 / 2 / 2.5 / 3 (silence_duration); area=120 [hit_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 28 / 26 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L341) |
| AbilityManaCost | 135 / 150 / 165 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L345) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L335) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L336) |
| damage | 45 / 90 / 135 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L351) |
| duration | 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L352) |
| hit_radius | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L353) |
| dead_zone_distance | 340 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L358) |
| num_revenants | 4 | Talent special_bonus_unique_muerta_the_calling_num_revenants: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L363) |
| speed_initial | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L368) |
| speed_max | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L369) |
| acceleration | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L370) |
| aura_movespeed_slow | -20 % | Talent special_bonus_unique_muerta_the_calling_slow: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L373) |
| silence_duration | 1.5 / 2 / 2.5 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L378) |
| rotation_direction | -1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L379) |

### Gunslinger
- ID: `muerta_gunslinger` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12040)
- Режим: NoTarget / Toggle / Immediate / IgnoreSilence / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 20 / 30 / 40 / 50 (double_shot_chance); area=175 [target_search_bonus_range]; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Muerta#Gunslinger).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| double_shot_chance | 20 / 30 / 40 / 50 % | Talent special_bonus_unique_muerta_gunslinger_double_shot_chance: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L417) |
| target_search_bonus_range | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L422) |

### Spectral Slug
- ID: `muerta_spectral_slug` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12090)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 75; range: 575; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 125 (damage); **contradicted**; AbilityDescription.
- Knockback; Enemy/Single; base; 250 (knockback_distance); duration=0.2 [knockback_duration]; **verified**; AbilityDescription.
- Ethereal; Enemy/Single; base; —; duration=2.25 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -30 (slow_pct); duration=2.25 [duration]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; base; -20 (bonus_spell_damage_pct); duration=2.25 [duration]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Muerta#Spectral_Slug).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L576) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L569) |
| AbilityCastRange | 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L560) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L561) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L575) |
| AbilityChargeRestoreTime | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L577) |
| projectile_speed | 2500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L579) |
| damage | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L580) |
| knockback_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L581) |
| knockback_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L582) |
| duration | 2.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L583) |
| slow_pct | -30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L584) |
| bonus_spell_damage_pct | -20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L585) |

### Pierce the Veil
- ID: `muerta_pierce_the_veil` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12030)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 75 / 60 / 45; mana: 150 / 250 / 350; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ethereal; Caster/Single; base; —; duration=8 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=8 [duration]; **verified**; AbilityDescription.
- Transformation; Caster/Single; base; —; duration=8 [duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 70 / 85 / 100 (base_damage_percent); duration=8 [duration]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 0.35 (transform_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Muerta#Pierce_the_Veil).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 75 / 60 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L459) |
| AbilityManaCost | 150 / 250 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L463) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L449) |
| duration | 8 | Talent special_bonus_unique_muerta_pierce_the_veil_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L469) |
| transform_duration | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L474) |
| base_damage_percent | 70 / 85 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L475) |
| modelscale | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L476) |

### Supernatural
- ID: `muerta_supernatural` | слот 6 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12081)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SpellAmplification; Caster/Single; base; 1 (spell_amp_per_stack); **verified**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| stack_collection_range | 925 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L532) |
| spell_amp_per_stack | 1 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L533) |
| max_stacks | 5 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_muerta.txt#L534) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
