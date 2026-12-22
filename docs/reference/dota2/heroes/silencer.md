# Silencer

ID: 75 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=75), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Silencer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Запрет применения способностей и наказание за их использование формируют психологическое давление.
- **Свобода применения и контригра:** Выбрать момент глобального молчания; развеивание, смена темпа.
- **Урок для кастомок:** Контроль ресурса действий должен быть читаемым, не тотальным.

## Исходные параметры (Valve API)
- STR 19 + 2.2; AGI 22 + 2.2; INT 25 + 2.9.
- HP 580; mana 375; атака 48–55; броня 3.6666667; MR 25; MS 300; BAT 1.6; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Disabler, Initiator, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +25 Attack Speed — `special_bonus_attack_speed_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L49)).
- Уровень 10: +7% Suffer In Silence Silenced Target Damage — `special_bonus_unique_silencer_brain_drain_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L50)).
- Уровень 15: -15s Global Silence Cooldown — `special_bonus_unique_silencer_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L51)).
- Уровень 15: +2s/+1s Arcane Curse Base/Penalty Duration — `special_bonus_unique_silencer_arcane_curse_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L52)).
- Уровень 20: +40s Glaives of Wisdom Int Steal Duration — `special_bonus_unique_silencer_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L53)).
- Уровень 20: 250 AoE Last Word — `special_bonus_unique_silencer_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L54)).
- Уровень 25: +30% Glaives of Wisdom Damage — `special_bonus_unique_silencer_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L55)).
- Уровень 25: +2s Global Silence Duration — `special_bonus_unique_silencer_global_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L56)).

## Способности и дополнительные действия

### Arcane Curse
- ID: `silencer_curse_of_the_silent` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7036)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 120 / 130 / 140 / 150; range: 850; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (application_damage); area=350 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 16 / 24 / 32 / 40 (damage); duration=6 [duration]; area=350 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -16 / -19 / -22 / -25 (movespeed); duration=6 [duration]; area=350 [radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Silencer#Arcane_Curse).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L306) |
| AbilityManaCost | 120 / 130 / 140 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L290) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L282) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L283) |
| damage | 16 / 24 / 32 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L300) |
| application_damage | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L305) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L315) |
| duration | 6 | Talent special_bonus_unique_silencer_arcane_curse_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L321) |
| movespeed | -16 / -19 / -22 / -25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L327) |
| penalty_duration | 2 | Talent special_bonus_unique_silencer_arcane_curse_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L333) |
| penalty_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L338) |

### Glaives of Wisdom
- ID: `silencer_glaives_of_wisdom` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7069)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 12 / 14 / 16 / 18; range: 600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 35 / 50 / 65 / 80 (intellect_damage_pct); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Intelligence; Enemy/Single; base; 2 / 3 / 4 / 5 (int_steal); duration=10 / 20 / 30 / 40 [int_steal_duration]; **verified**; AbilityDescription.
- Intelligence; Caster/Single; base; 2 / 3 / 4 / 5 (int_steal); duration=10 / 20 / 30 / 40 [int_steal_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Silencer#Glaives_of_Wisdom).
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; 35 / 50 / 65 / 80 (intellect_damage_pct); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Silencer#Glaives_of_Wisdom).
- Intelligence; Enemy/Single; {'kind': 'Shard'}; 4 / 5 / 6 / 7 (int_steal); duration=10 / 20 / 30 / 40 [int_steal_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Silencer#Glaives_of_Wisdom).
- ExtraAttack; Enemy/Single; {'kind': 'Shard'}; — (bounce_count); **verified**; [Liquipedia](https://liquipedia.net/dota2/Silencer#Glaives_of_Wisdom).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L370) |
| AbilityManaCost | 12 / 14 / 16 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L374) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L366) |
| intellect_damage_pct | 35 / 50 / 65 / 80 % | Talent special_bonus_unique_silencer_3: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L380) |
| int_steal | 2 / 3 / 4 / 5 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L385) |
| int_steal_duration | 10 / 20 / 30 / 40 | Talent special_bonus_unique_silencer_5: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L390) |
| bounce_range | — | Shard : Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L395) |
| bounce_count | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L400) |
| silence_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L409) |
| debuff_linger_duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L413) |

### Last Word
- ID: `silencer_last_word` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7080)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 18 / 14 / 10; mana: 100 / 105 / 110 / 115; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 120 / 160 / 200 / 240 (damage); **contradicted**; AbilityDescription.
- Silence; Enemy/Single; base; 3 / 4 / 5 / 6 (duration); **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=4 [debuff_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_silencer_4'} / 20; 120 / 160 / 200 / 240 (damage); area=250 [radius]; **contradicted**; AbilityDescription.
- Silence; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_silencer_4'} / 20; 3 / 4 / 5 / 6 (duration); area=250 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 18 / 14 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L447) |
| AbilityManaCost | 100 / 105 / 110 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L448) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L443) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L442) |
| damage | 120 / 160 / 200 / 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L459) |
| int_multiplier | 1 / 1.5 / 2 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L460) |
| debuff_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L464) |
| duration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L468) |
| radius | 0 | Talent special_bonus_unique_silencer_4: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L469) |

### Suffer In Silence
- ID: `silencer_brain_drain` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7061)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Caster/Single; base; 5 (damage_pct); **contradicted**; AbilityDescription.
- DamageReduction; Caster/Single; base; 5 (damage_pct); **contradicted**; AbilityDescription.
- Intelligence; Caster/Single; base; 1 (permanent_int_steal_amount); **verified**; AbilityDescription.
- Intelligence; Enemy/Single; base; 1 (permanent_int_steal_amount); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| permanent_int_steal_range | 925 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L558) |
| permanent_int_steal_amount | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L563) |
| silenced_bonus_int_steal_amount | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L564) |
| damage_pct | 5 % | HeroLevel : Delta 0.5; Talent special_bonus_unique_silencer_brain_drain_damage: Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L565) |

### Global Silence
- ID: `silencer_global_silence` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7091)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 120; mana: 300 / 450 / 600; range: 0; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Silence; Enemy/Global; base; 4.5 / 5.25 / 6 (AbilityDuration); **verified**; AbilityDescription.
- TriggersAbility / silencer_curse_of_the_silent; Enemy/Global; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 | Talent special_bonus_unique_silencer_7: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L536) |
| AbilityManaCost | 300 / 450 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L501) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L496) |
| AbilityDuration | 4.5 / 5.25 / 6 | Talent special_bonus_unique_silencer_global_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L512) |
| applies_curse | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_silencer.txt#L532) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
