# Anti-Mage

ID: 1 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=1), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Anti-Mage). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мана противника превращается в ресурс урона; Blink связывает экономику с мобильностью.
- **Свобода применения и контригра:** Выбирать цели по запасу маны и возможности отхода; контроль и физическое давление ограничивают Blink.
- **Урок для кастомок:** Создать угрозу расходу ресурса без полного запрета пользоваться способностями.

## Исходные параметры (Valve API)
- STR 21 + 1.6; AGI 25 + 2.8; INT 12 + 1.8.
- HP 620; mana 219; атака 54–58; броня 6.166667; MR 25; MS 315; BAT 1.4; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +25% Counterspell Reflected Spell Debuff Duration — `special_bonus_unique_antimage_counterspell_reflect_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L72)).
- Уровень 10: +10% Mana Break Mana Burned As Damage — `special_bonus_unique_antimage_mana_break_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L73)).
- Уровень 15: +9%/18% Persecutor Min/Max Movement Slow — `special_bonus_unique_antimage_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L74)).
- Уровень 15: +10% Counterspell Magic Resistance — `special_bonus_unique_antimage_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L75)).
- Уровень 20: +125 Blink Cast Range — `special_bonus_unique_antimage_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L76)).
- Уровень 20: +0.8s Mana Void Stun — `special_bonus_unique_antimage_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L77)).
- Уровень 25: -1s Blink Cooldown — `special_bonus_unique_antimage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L78)).
- Уровень 25: -50s Mana Void Cooldown — `special_bonus_unique_antimage_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L79)).

## Способности и дополнительные действия

### Mana Break
- ID: `antimage_mana_break` | слот 1 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L754)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaBurn; Enemy/Single; base; 25 / 30 / 35 / 40 (mana_per_hit); **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Single; base; 65 (percent_damage_per_burn); **untested**; AbilityDescription.
- ManaBurn; Enemy/Single; base; 1.8 / 2.7 / 3.6 / 4.5 (mana_per_hit_pct); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| percent_damage_per_burn | 65 | Talent special_bonus_unique_antimage_mana_break_damage: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L418) |
| mana_per_hit | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L424) |
| mana_per_hit_pct | 1.8 / 2.7 / 3.6 / 4.5 | Scepter : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L428) |
| illusion_percentage | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L434) |
| empowered_max_burn_pct | 0 | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L435) |
| empowered_mana_break_debuff_duration | 0 | Scepter : Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L440) |

### Blink
- ID: `antimage_blink` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L790)
- Режим: Point / RootDisables / Overshoot; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 10.5 / 9 / 7.5 / 6; mana: 60 / 55 / 50 / 45; range: 875 / 950 / 1025 / 1100; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 875 / 950 / 1025 / 1100 (AbilityCastRange); **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- ManaBurn; Enemy/Single; {'kind': 'Scepter'}; 20 (empowered_max_burn_pct_tooltip); duration=5 [empowered_mana_break_duration]; **contradicted**; AbilityDescription.
- ManaRegenPrevention; Enemy/Single; {'kind': 'Scepter'}; —; duration=6 [empowered_mana_break_debuff_duration_tooltip]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10.5 / 9 / 7.5 / 6 | Talent special_bonus_unique_antimage: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L511) |
| AbilityManaCost | 60 / 55 / 50 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L502) |
| AbilityCastRange | 875 / 950 / 1025 / 1100 | Talent special_bonus_unique_antimage_3: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L516) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L494) |
| min_blink_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L521) |
| empowered_mana_break_duration | 0 | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L522) |
| empowered_max_burn_pct_tooltip | 0 % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L527) |
| empowered_mana_break_debuff_duration_tooltip | 0 | Scepter : Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L532) |

### Counterspell
- ID: `antimage_counterspell` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L804)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 11 / 7 / 3; mana: 50; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MagicResistance; Caster/Single; base; 14 / 21 / 28 / 35 (magic_resistance); **verified**; AbilityDescription.
- SpellReflect; Caster/Single; base; —; duration=1.3 [duration]; **untested**; AbilityDescription.
- Illusion / Controllable; Caster/Single; {'kind': 'Shard'}; —; duration=4 [duration_illusion]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Anti-Mage#Counterspell).
- StatusResistance; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_antimage_counterspell_reflect_duration'} / 10; 25 (reflected_debuff_duration_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 11 / 7 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L612) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L587) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L579) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L580) |
| magic_resistance | 14 / 21 / 28 / 35 | Talent special_bonus_unique_antimage_4: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L593) |
| duration | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L599) |
| duration_illusion | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L600) |
| incoming_damage | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L602) |
| does_reflect | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L603) |
| reflected_debuff_duration_pct | 0 % | Talent special_bonus_unique_antimage_counterspell_reflect_duration: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L620) |

### Persecutor
- ID: `antimage_persectur` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L775)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 24 (move_slow_max); duration=0.75 [slow_duration]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| move_slow_min | 12 % | HeroLevel : Delta 0.5; Talent special_bonus_unique_antimage_5: Delta 9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L464) |
| move_slow_max | 24 % | HeroLevel : Delta 1; Talent special_bonus_unique_antimage_5: Delta 18 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L470) |
| mana_threshold | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L476) |
| slow_duration | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L477) |

### Mana Void
- ID: `antimage_mana_void` | слот 5 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L812)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 100 / 85 / 70; mana: 100 / 150 / 200; range: 600; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 1 (mana_void_damage_per_mana); area=400 / 450 / 500 [mana_void_aoe_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 0.3 (mana_void_ministun); **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 85 / 70 | Talent special_bonus_unique_antimage_2: Delta -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L723) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L713) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L704) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L705) |
| mana_void_damage_per_mana | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L728) |
| mana_void_ministun | 0.3 | Talent special_bonus_unique_antimage_8: Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L732) |
| mana_void_aoe_radius | 400 / 450 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_antimage.txt#L737) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
