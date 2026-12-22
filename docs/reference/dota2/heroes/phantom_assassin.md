# Phantom Assassin

ID: 44 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=44), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Phantom_Assassin). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Доступ к цели и ожидание мощного попадания создают риск внезапного убийства.
- **Свобода применения и контригра:** Выбирать жертву и момент входа; точность, защита, контроль.
- **Урок для кастомок:** Высокая дисперсия урона требует предсказуемых окон и средств ответа.

## Исходные параметры (Valve API)
- STR 19 + 2.2; AGI 22 + 3.4; INT 15 + 1.7.
- HP 580; mana 255; атака 57–59; броня 4.666667; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +0.5s Phantom Strike Duration — `special_bonus_unique_phantom_assassin_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L55)).
- Уровень 10: -2.5s Stifling Dagger Cooldown — `special_bonus_unique_phantom_assassin_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L56)).
- Уровень 15: +15% Immaterial Evasion — `special_bonus_unique_phantom_assassin_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L57)).
- Уровень 15: +20% Stifling Dagger Damage — `special_bonus_unique_phantom_assassin_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L58)).
- Уровень 20: +200 Phantom Strike Cast Range — `special_bonus_unique_phantom_assassin_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L59)).
- Уровень 20: +60 Phantom Strike Attack Speed — `special_bonus_unique_phantom_assassin_strike_aspd` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L60)).
- Уровень 25: +10% Coup de Grace chance — `special_bonus_unique_phantom_assassin_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L61)).
- Уровень 25: Triple Strike Stifling Dagger — `special_bonus_unique_phantom_assassin` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L62)).

## Способности и дополнительные действия

### Stifling Dagger
- ID: `phantom_assassin_stifling_dagger` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2156)
- Режим: UnitTarget; цель: Enemy / Hero / Creep; тип урона: Physical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 6; mana: 30; range: 700 / 850 / 1000 / 1150; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 65 / 70 / 75 / 80 (base_damage); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -50 (move_slow); duration=2.1 / 2.4 / 2.7 / 3 [duration]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_phantom_assassin'} / 25; 65 / 70 / 75 / 80 (base_damage); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; 25 / 40 / 55 / 70 (attack_factor_tooltip); **untested**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Assassin#Stifling_Dagger).
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Assassin#Stifling_Dagger).
- Vision; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 6 | Talent special_bonus_unique_phantom_assassin_7: Delta -2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L493) |
| AbilityManaCost | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L487) |
| AbilityCastRange | 700 / 850 / 1000 / 1150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L479) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L480) |
| move_slow | -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L499) |
| dagger_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L500) |
| duration | 2.1 / 2.4 / 2.7 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L501) |
| base_damage | 65 / 70 / 75 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L502) |
| attack_factor | -75 / -60 / -45 / -30 | Talent special_bonus_unique_phantom_assassin_5: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L503) |
| attack_factor_tooltip | 25 / 40 / 55 / 70 % | Talent special_bonus_unique_phantom_assassin_5: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L509) |
| extra_daggers | — | Talent special_bonus_unique_phantom_assassin: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L526) |

### Phantom Strike
- ID: `phantom_assassin_phantom_strike` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2166)
- Режим: UnitTarget / RootDisables; цель: Custom / Custom; тип урона: —; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 0.1; mana: 35 / 40 / 45 / 50; range: 650 / 750 / 850 / 950; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 650 / 750 / 850 / 950 (AbilityCastRange); **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 75 / 100 / 125 / 150 (bonus_attack_speed); duration=3 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L554) |
| AbilityManaCost | 35 / 40 / 45 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L561) |
| AbilityCastRange | 650 / 750 / 850 / 950 | Talent special_bonus_unique_phantom_assassin_6: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L578) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L550) |
| AbilityCharges | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L555) |
| AbilityChargeRestoreTime | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L556) |
| bonus_attack_speed | 75 / 100 / 125 / 150 | Talent special_bonus_unique_phantom_assassin_strike_aspd: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L567) |
| duration | 3 | Talent special_bonus_unique_phantom_assassin_4: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L573) |
| creep_lifesteal_penalty | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L584) |

### Blur
- ID: `phantom_assassin_blur` | слот 3 | innate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2172)
- Режим: NoTarget / NotLearnable; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 45; mana: 40; range: 600; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=20 [duration]; **contradicted**; AbilityDescription.
- Untargetable; Caster/Single; base; —; duration=20 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Phantom_Assassin#Blur).
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 12 (active_movespeed_bonus); duration=20 [duration]; **verified**; AbilityDescription.
- CooldownReset; Caster/Single; {'kind': 'Shard'}; — (cooldown_refund_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | Shard : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L683) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L644) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L636) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L640) |
| duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L650) |
| radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L651) |
| fade_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L652) |
| break_on_attack | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L653) |
| active_movespeed_bonus | 12 % | HeroLevel : Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L666) |
| cooldown_refund_pct | — % | Shard : Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L679) |

### Fan of Knives
- ID: `phantom_assassin_fan_of_knives` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2196)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 14; mana: 80; range: 0; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 30 (pct_health_damage_initial); area=550 [radius]; **verified**; AbilityDescription.
- Break; Enemy/Area; base; 4 (duration); area=550 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L438) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L442) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L433) |
| pct_health_damage_initial | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L448) |
| pct_health_damage | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L449) |
| degen | -50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L450) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L451) |
| radius | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L452) |
| projectile_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L457) |
| max_damage_initial | -1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L458) |

### Immaterial
- ID: `phantom_assassin_immaterial` | слот 5 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2152)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Evasion; Caster/Single; base; 20 / 30 / 40 / 50 (evasion); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| evasion | 20 / 30 / 40 / 50 % | Talent special_bonus_unique_phantom_assassin_3: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L605) |

### Coup de Grace
- ID: `phantom_assassin_coup_de_grace` | слот 6 | ultimate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2187)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 200 / 325 / 450 (crit_bonus); duration=6 / 8 / 10 [duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| crit_chance | 17 % | Talent special_bonus_unique_phantom_assassin_2: Delta 10; Facet special_bonus_facet_phantom_assassin_methodical: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L717) |
| dagger_crit_chance | 34 % | Talent special_bonus_unique_phantom_assassin_2: Delta 10; Facet special_bonus_facet_phantom_assassin_methodical: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L723) |
| crit_bonus | 200 / 325 / 450 % | Facet special_bonus_facet_phantom_assassin_methodical: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L730) |
| duration | 6 / 8 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_phantom_assassin.txt#L751) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
