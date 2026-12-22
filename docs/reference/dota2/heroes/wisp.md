# Io

ID: 91 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=91), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Io). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Союзник — часть системы перемещения, усиления и распределения ресурсов.
- **Свобода применения и контригра:** Выбор партнёра и момента Relocate; разрывать связность и ловить возвращение.
- **Урок для кастомок:** Настоящий кооператив через взаимозависимость и общий риск.

## Исходные параметры (Valve API)
- STR 19 + 3; AGI 14 + 1.6; INT 21 + 1.7.
- HP 580; mana 327; атака 21–27; броня 3.3333335; MR 25; MS 320; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1s Overcharge Duration — `special_bonus_unique_wisp_overcharge_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L52)).
- Уровень 10: +8 Strength — `special_bonus_strength_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L53)).
- Уровень 15: +5% Tether Movement Speed — `special_bonus_unique_wisp_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L54)).
- Уровень 15: +40% Spirits Damage — `special_bonus_unique_wisp` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L55)).
- Уровень 20: +0.2% Overcharge Max HP Regen Bonus — `special_bonus_unique_wisp_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L56)).
- Уровень 20: -30s Relocate Cooldown — `special_bonus_unique_wisp_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L57)).
- Уровень 25: -2s Relocate Cast Delay — `special_bonus_unique_wisp_relocate_delay` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L58)).
- Уровень 25: Attack Tethered Ally's Target (50% damage) — `special_bonus_unique_wisp_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L59)).

## Способности и дополнительные действия

### Tether
- ID: `wisp_tether` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8816)
- Режим: UnitTarget; цель: Friendly / Custom; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 12; mana: 40 / 40 / 40 / 40; range: 1600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 6 / 8 / 10 / 12 (movespeed); **verified**; AbilityDescription.
- Heal; Ally/Single; base; 55 / 75 / 95 / 115 (tether_heal_amp); **untested**; AbilityDescription.
- ManaRestore; Ally/Single; base; 55 / 75 / 95 / 115 (tether_mana_amp); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 15 / 30 / 45 / 60 (slow); duration=0.2 [slow_duration]; area=1000 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 15 / 30 / 45 / 60 (slow); duration=0.2 [slow_duration]; area=1000 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Shard'}; 120 (damage); area=1000 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Io#Tether).
- SpellLifesteal; Caster/Single; {'kind': 'Shard'}; 50 (damage_to_heal); **contradicted**; AbilityDescription.
- Dash; Caster/Single; base; 1000 (latch_speed); **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_wisp_4'} / 25; 50 (tether_attack_damage_pct); **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Io#Tether).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L210) |
| AbilityManaCost | 40 / 40 / 40 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L214) |
| AbilityCastRange | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L218) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L205) |
| radius | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L224) |
| movespeed | 6 / 8 / 10 / 12 % | Talent special_bonus_unique_wisp_3: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L229) |
| latch_distance | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L234) |
| latch_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L238) |
| tether_heal_amp | 55 / 75 / 95 / 115 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L239) |
| tether_mana_amp | 55 / 75 / 95 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L240) |
| slow | 15 / 30 / 45 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L242) |
| slow_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L247) |
| damage | 0 | Shard : Delta 120 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L248) |
| damage_to_heal | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L253) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L258) |
| tether_attack_damage_pct | — | Talent special_bonus_unique_wisp_4: Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L259) |

### Spirits
- ID: `wisp_spirits` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8837)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 15; mana: 90 / 100 / 110 / 120; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; 5 (spirit_amount); duration=15 [spirit_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 30 / 50 / 70 / 90 (hero_damage); area=360 [explode_radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 12 / 18 / 24 / 30 (creep_damage); area=150 [hit_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; 25 (scepter_slow_pct); duration=0.3 [scepter_slow_duration]; area=360 [explode_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | Scepter : Percent -50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L347) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L343) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L286) |
| AbilityDuration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L291) |
| creep_damage | 12 / 18 / 24 / 30 | Talent special_bonus_unique_wisp: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L301) |
| hero_damage | 30 / 50 / 70 / 90 | Talent special_bonus_unique_wisp: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L306) |
| revolution_time | 5 / 5 / 5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L311) |
| min_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L312) |
| default_radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L313) |
| max_range | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L314) |
| hero_hit_radius | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L319) |
| explode_radius | 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L320) |
| hit_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L325) |
| spirit_movement_rate | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L330) |
| spirit_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L331) |
| spirit_amount | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L332) |
| scepter_slow_pct | 0 % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L333) |
| scepter_slow_duration | 0 | Scepter : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L338) |
| spirit_spawn_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L352) |

### Overcharge
- ID: `wisp_overcharge` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8854)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 25 / 22 / 19 / 16; mana: 40 / 60 / 80 / 100; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 35 / 60 / 85 / 110 (bonus_attack_speed); duration=7 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Ally/Single; base; 35 / 60 / 85 / 110 (bonus_attack_speed); duration=7 [duration]; **verified**; AbilityDescription.
- SpellAmplification; Caster/Single; base; 8 / 10 / 12 / 14 (bonus_spell_amp); duration=7 [duration]; **verified**; AbilityDescription.
- SpellAmplification; Ally/Single; base; 8 / 10 / 12 / 14 (bonus_spell_amp); duration=7 [duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 0.5 / 0.6 / 0.7 / 0.8 (hp_regen); duration=7 [duration]; **contradicted**; AbilityDescription.
- HealthRegen; Ally/Single; base; 0.5 / 0.6 / 0.7 / 0.8 (hp_regen); duration=7 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 / 22 / 19 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L373) |
| AbilityManaCost | 40 / 60 / 80 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L377) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L368) |
| bonus_attack_speed | 35 / 60 / 85 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L383) |
| bonus_spell_amp | 8 / 10 / 12 / 14 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L388) |
| hp_regen | 0.5 / 0.6 / 0.7 / 0.8 % | Talent special_bonus_unique_wisp_10: Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L400) |
| duration | 7 | Talent special_bonus_unique_wisp_overcharge_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L405) |

### Spirits In
- ID: `wisp_spirits_in` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8849)
- Режим: Toggle / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L499) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L494) |

### Spirits Out
- ID: `wisp_spirits_out` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8851)
- Режим: Toggle / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L514) |

### Relocate
- ID: `wisp_relocate` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8866)
- Режим: Point; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 90 / 80 / 70; mana: 175; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=3.5 / 3.25 / 3 [cast_delay]; **verified**; AbilityDescription.
- Teleport; Ally/Single; base; —; duration=3.5 / 3.25 / 3 [cast_delay]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=3.5 / 3.25 / 3 [cast_delay]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Io#Relocate).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Io#Relocate).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Io#Relocate).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 80 / 70 | Talent special_bonus_unique_wisp_6: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L454) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L442) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L437) |
| cast_delay | 3.5 / 3.25 / 3 | Talent special_bonus_unique_wisp_relocate_delay: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L445) |
| return_time | 12 / 12 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L450) |

### Break Tether
- ID: `wisp_tether_break` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8828)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L479) |
| AbilityCastPoint | 0 / 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L474) |

### Equilibrium
- ID: `wisp_equilibrium` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8804)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Caster/Single; base; 4 (damage_amplification); **verified**; AbilityDescription.
- HealAmplification; Caster/Single; base; 4 (heal_amplification); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_amplification | 4 % | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L549) |
| heal_amplification | 4 % | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_wisp.txt#L554) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
