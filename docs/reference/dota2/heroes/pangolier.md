# Pangolier

ID: 120 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=120), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Pangolier). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Траектория, столкновения и смена направления превращают движение в оружие.
- **Свобода применения и контригра:** Выбирать поверхности и курс Rolling Thunder; не попадать в коридоры.
- **Урок для кастомок:** Физическое управление должно давать потенциал мастерства без чрезмерного AoE.

## Исходные параметры (Valve API)
- STR 20 + 2.7; AGI 17 + 3.2; INT 16 + 2.5.
- HP 600; mana 267; атака 26–32; броня 3.8333335; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Disabler, Durable, Escape, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +2 Lucky Shot Armor Reduction — `special_bonus_unique_pangolier_luckyshot_armor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L53)).
- Уровень 10: +200 Swashbuckle Slash Range — `special_bonus_unique_pangolier` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L54)).
- Уровень 15: -2s Swashbuckle Cooldown — `special_bonus_unique_pangolier_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L55)).
- Уровень 15: +125 Shield Crash Barrier — `special_bonus_unique_pangolier_shield_crash_herostacks` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L56)).
- Уровень 20: +2s Rolling Thunder Duration — `special_bonus_unique_pangolier_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L57)).
- Уровень 20: -1.5s Shield Crash Cooldown — `special_bonus_unique_pangolier_shield_crash_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L58)).
- Уровень 25: +20% Attack Damage as Swashbuckle Damage — `special_bonus_unique_pangolier_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L59)).
- Уровень 25: -15s Rolling Thunder Cooldown — `special_bonus_unique_pangolier_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L60)).

## Способности и дополнительные действия

### Swashbuckle
- ID: `pangolier_swashbuckle` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10960)
- Режим: Point / RootDisables / VectorTargeting; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 19 / 16 / 13 / 10; mana: 85 / 90 / 95 / 100; range: 575 / 650 / 725 / 800; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 25 / 50 / 75 / 100 (damage); area=155 [start_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (slow_percent); duration=0.6 [slow_duration]; area=155 [start_radius]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_pangolier_3'} / 25; 20 (attack_damage); area=155 [start_radius]; **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 60 (potency); **untested**; AbilityDescription.
- Dash; Caster/Single; base; 575 / 650 / 725 / 800 (dash_range); **untested**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pangolier#Swashbuckle).
- AttackModifier; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pangolier#Swashbuckle).
- TriggersAbility / pangolier_lucky_shot; Enemy/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 / 16 / 13 / 10 | Talent special_bonus_unique_pangolier_4: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L270) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L264) |
| AbilityCastRange | 575 / 650 / 725 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L257) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L256) |
| dash_range | 575 / 650 / 725 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L275) |
| range | 850 | Talent special_bonus_unique_pangolier: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L276) |
| damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L281) |
| potency | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L287) |
| attack_damage | 0 | Talent special_bonus_unique_pangolier_3: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L289) |
| dash_speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L294) |
| attack_interval | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L295) |
| start_radius | 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L296) |
| end_radius | 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L301) |
| strikes | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L306) |
| procs_onhit_effects | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L310) |
| slow_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L311) |
| slow_percent | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L312) |
| damage_penalty | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L314) |

### Shield Crash
- ID: `pangolier_shield_crash` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10973)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 75; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 60 / 120 / 180 / 240 (damage); area=500 [radius]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; base; 60 / 120 / 180 / 240 (hero_shield); duration=6 [duration]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 225 (jump_horizontal_distance); duration=0.4 [jump_duration]; **verified**; AbilityDescription.
- TriggersAbility / pangolier_swashbuckle; Enemy/—; {'kind': 'Scepter'}; 75 (scepter_damage_outgoing_tooltip); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | Talent special_bonus_unique_pangolier_shield_crash_cooldown: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L376) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L346) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L337) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L338) |
| damage | 60 / 120 / 180 / 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L352) |
| hero_shield | 60 / 120 / 180 / 240 | Talent special_bonus_unique_pangolier_shield_crash_herostacks: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L359) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L364) |
| radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L365) |
| jump_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L401) |
| jump_duration_gyroshell | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L402) |
| jump_height | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L403) |
| jump_height_gyroshell | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L404) |
| jump_horizontal_distance | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L405) |
| scepter_damage_outgoing_tooltip | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L407) |

### Lucky Shot
- ID: `pangolier_lucky_shot` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10988)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Enemy/Single; base; 35 / 70 / 105 / 140 (attack_slow); duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- Armor; Enemy/Single; base; 2 / 4 / 6 / 8 (armor); duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| chance_pct | 17 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L444) |
| duration | 3.5 / 4 / 4.5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L445) |
| attack_slow | 35 / 70 / 105 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L446) |
| armor | 2 / 4 / 6 / 8 | Talent special_bonus_unique_pangolier_luckyshot_armor: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L447) |

### Roll Up
- ID: `pangolier_rollup` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11052)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 40; mana: 75; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DebuffImmunity; Caster/Single; base; —; duration=2.25 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 80 (magic_resistance); duration=2.25 [duration]; **verified**; AbilityDescription.
- TurnRate; Caster/Single; base; —; duration=2.25 [duration]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 600 (forward_move_speed); duration=0.75 [rollup_bounce_duration]; **contradicted**; AbilityDescription.
- TriggersAbility / pangolier_gyroshell; Enemy/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L615) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L619) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L609) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L610) |
| cast_time_tooltip | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L631) |
| tick_interval | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L632) |
| forward_move_speed | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L633) |
| turn_rate_boosted | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L634) |
| turn_rate | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L635) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L636) |
| hit_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L641) |
| bounce_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L646) |
| stun_duration | 1 / 1.25 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L647) |
| knockback_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L648) |
| duration | 2.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L653) |
| jump_recover_time | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L654) |
| rollup_bounce_duration | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L655) |
| magic_resistance | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L656) |

### Rolling Thunder
- ID: `pangolier_gyroshell` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11016)
- Режим: NoTarget / RootDisables; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 100 / 125 / 150; range: 0; cast point: 1.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; duration=10 / 11 / 12 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; 80 (magic_resistance); duration=10 / 11 / 12 [duration]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 550 (forward_move_speed); duration=10 / 11 / 12 [duration]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 100 / 200 / 300 (AbilityDamage); area=150 [hit_radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 80 (damage_pct); area=150 [hit_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 (stun_duration); area=150 [hit_radius]; **untested**; AbilityDescription.
- Knockback; Enemy/Area; base; 150 (knockback_radius); duration=0.4 [bounce_duration]; area=150 [hit_radius]; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pangolier#Rolling_Thunder).
- UnobstructedMovement; Caster/Single; base; —; duration=10 / 11 / 12 [duration]; **untested**; AbilityDescription.
- TurnRate; Caster/Single; base; 120 (turn_rate); duration=10 / 11 / 12 [duration]; **untested**; AbilityDescription.
- TurnRate; Caster/Single; base; 165 (turn_rate_boosted); **untested**; [Liquipedia](https://liquipedia.net/dota2/Pangolier#Rolling_Thunder).
- Interrupt; Enemy/Area; base; —; area=150 [hit_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | Talent special_bonus_unique_pangolier_5: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L502) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L486) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L477) |
| AbilityCastPoint | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L478) |
| AbilityDamage | 100 / 200 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L490) |
| damage_pct | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L501) |
| cast_time_tooltip | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L507) |
| tick_interval | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L508) |
| forward_move_speed | 550 | Facet special_bonus_facet_pangolier_thunderbolt: Delta 115 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L509) |
| move_speed_ramp_up_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L514) |
| turn_rate_boosted | 165 | Facet special_bonus_facet_pangolier_thunderbolt: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L515) |
| turn_rate | 120 | Facet special_bonus_facet_pangolier_thunderbolt: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L520) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L525) |
| hit_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L530) |
| bounce_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L535) |
| stun_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L536) |
| knockback_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L537) |
| duration | 10 / 11 / 12 | Talent special_bonus_unique_pangolier_6: Delta 2; Facet special_bonus_facet_pangolier_thunderbolt: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L542) |
| jump_recover_time | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L548) |
| magic_resistance | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L549) |

### Stop Rolling
- ID: `pangolier_gyroshell_stop` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11032)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L588) |

### End Roll Up
- ID: `pangolier_rollup_stop` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11057)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L671) |

### Fortune Favors the Bold
- ID: `pangolier_fortune_favors_the_bold` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10996)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- NeedsKind; Enemy/Area; base; -50 (chance_reduce); area=1200 [aura_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L567) |
| chance_reduce | -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pangolier.txt#L572) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
