# Slark

ID: 93 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=93), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Slark). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Кража характеристик и скрытое восстановление вознаграждают короткие повторные контакты.
- **Свобода применения и контригра:** Прыгать, очищаться и отходить; ограничивать безопасное восстановление и побег.
- **Урок для кастомок:** Цикл вход–выход интереснее безусловного нарастания силы.

## Исходные параметры (Valve API)
- STR 20 + 2.1; AGI 21 + 1.5; INT 16 + 1.9.
- HP 600; mana 267; атака 56–62; броня 3.5; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: -0.75s Dark Pact Cooldown — `special_bonus_unique_slark_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L49)).
- Уровень 10: +0.5s Pounce Leash — `special_bonus_unique_slark` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L50)).
- Уровень 15: +70 Dark Pact Damage — `special_bonus_unique_slark_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L51)).
- Уровень 15: +30 Shadow Dance Regen — `special_bonus_unique_slark_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L52)).
- Уровень 20: +20s Essence Shift Duration — `special_bonus_unique_slark_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L53)).
- Уровень 20: +100 Shadow Dance Attack Speed — `special_bonus_unique_slark_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L54)).
- Уровень 25: +1.25s Shadow Dance Duration — `special_bonus_unique_slark_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L55)).
- Уровень 25: +1 Agility gain/stolen per Essence Shift Stack — `special_bonus_unique_slark_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L56)).

## Способности и дополнительные действия

### Dark Pact
- ID: `slark_dark_pact` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8893)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 9 / 8 / 7 / 6; mana: 65; range: 0; cast point: 0.001 / 0.001 / 0.001 / 0.001; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 75 / 150 / 225 / 300 (total_damage); duration=1 [pulse_duration]; area=325 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Caster/Single; base; 75 / 150 / 225 / 300 (total_damage); duration=1 [pulse_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 8 / 7 / 6 | Talent special_bonus_unique_slark_6: Delta -0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L384) |
| AbilityManaCost | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L363) |
| AbilityCastPoint | 0.001 / 0.001 / 0.001 / 0.001 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L359) |
| delay | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L369) |
| pulse_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L370) |
| radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L371) |
| total_damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_slark_2: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L376) |
| total_pulses | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L381) |
| pulse_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L382) |
| self_damage_pct | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L383) |

### Pounce
- ID: `slark_pounce` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8903)
- Режим: NoTarget / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 700 (pounce_distance); **verified**; AbilityDescription.
- Dash; Caster/Single; {'kind': 'Scepter'}; — (pounce_distance_scepter); **untested**; AbilityDescription.
- Leash; Enemy/Single; base; 2.5 / 2.75 / 3 / 3.25 (leash_duration); **untested**; AbilityDescription.
- TriggersAbility / slark_essence_shift; Enemy/Single; base; 1 / 2 / 3 / 4 (essence_stacks); **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Leash#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L458) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L412) |
| pounce_distance | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L419) |
| pounce_speed | 933.33 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L424) |
| pounce_acceleration | 7000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L428) |
| pounce_radius | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L429) |
| leash_duration | 2.5 / 2.75 / 3 / 3.25 | Talent special_bonus_unique_slark: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L433) |
| leash_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L438) |
| max_charges | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L442) |
| charge_restore_time | — | Scepter : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L446) |
| pounce_distance_scepter | — | Scepter : Delta 900 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L450) |
| essence_stacks | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L454) |

### Saltwater Shiv
- ID: `slark_saltwater_shiv` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8950)
- Режим: UnitTarget / Attack / Autocast; цель: Enemy / Hero; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 12 / 10.5 / 9 / 7.5; mana: 25 / 30 / 35 / 40; range: 150; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 4 / 8 / 12 / 16 (ms_steal); duration=12 [duration]; **verified**; AbilityDescription.
- HealthRegen; Enemy/Single; base; 4 / 8 / 12 / 16 (regen_steal); duration=12 [duration]; **contradicted**; AbilityDescription.
- HealReduction; Enemy/Single; base; 4 / 8 / 12 / 16 (health_rest_steal); duration=12 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 4 / 8 / 12 / 16 (ms_steal); duration=12 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Slark#Saltwater_Shiv).
- HealthRegen; Caster/Single; base; 4 / 8 / 12 / 16 (regen_steal); duration=12 [duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Slark#Saltwater_Shiv).
- HealAmplification; Caster/Single; base; 4 / 8 / 12 / 16 (health_rest_steal); duration=12 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Slark#Saltwater_Shiv).
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 10.5 / 9 / 7.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L581) |
| AbilityManaCost | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L582) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L583) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L584) |
| duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L589) |
| health_rest_steal | 4 / 8 / 12 / 16 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L592) |
| regen_steal | 4 / 8 / 12 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L593) |
| ms_steal | 4 / 8 / 12 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L594) |
| melee_range_buffer | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L595) |

### Depth Shroud
- ID: `slark_depth_shroud` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8960)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 75; mana: 75; range: 400; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Ally/Area; base; —; duration=2 [duration]; area=225 [radius]; **verified**; AbilityDescription.
- TriggersAbility / slark_shadow_dance; Ally/Area; base; —; area=225 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L321) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L325) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L314) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L315) |
| duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L331) |
| radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L335) |

### Essence Shift
- ID: `slark_essence_shift` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8918)
- Режим: Passive / Aura / NotLearnable; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AllAttributes; Enemy/Single; base; 1 (stat_loss); duration=10 [duration]; **verified**; AbilityDescription.
- Agility; Caster/Single; base; 3 (agi_gain); duration=10 [duration]; **verified**; AbilityDescription.
- Agility; Caster/Single; base; 1 (stat_loss); **verified**; AbilityDescription.
- Agility; Enemy/Single; base; 1 (stat_loss); **verified**; [Liquipedia](https://liquipedia.net/dota2/Slark#Essence_Shift).
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Slark#Essence_Shift).
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| agi_gain | 3 | Talent special_bonus_unique_slark_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L485) |
| stat_loss | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L490) |
| duration | 10 | HeroLevel : Delta 2.5; Talent special_bonus_unique_slark_4: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L491) |
| steal_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L497) |

### Shadow Dance
- ID: `slark_shadow_dance` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8943)
- Режим: Immediate / NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 50 / 40 / 30; mana: 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 20 / 30 / 40 (bonus_movement_speed); **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 60 / 90 / 120 (bonus_regen); **verified**; AbilityDescription.
- Invisibility; Caster/Single; base; —; duration=4 / 4.25 / 4.5 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_slark_7'} / 20; — (attack_speed); duration=4 / 4.25 / 4.5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 40 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L531) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L535) |
| bonus_movement_speed | 20 / 30 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L541) |
| bonus_regen | 60 / 90 / 120 | Talent special_bonus_unique_slark_8: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L542) |
| activation_delay | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L547) |
| neutral_disable | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L548) |
| duration | 4 / 4.25 / 4.5 | Talent special_bonus_unique_slark_3: Delta 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L549) |
| attack_speed | — | Talent special_bonus_unique_slark_7: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_slark.txt#L555) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
