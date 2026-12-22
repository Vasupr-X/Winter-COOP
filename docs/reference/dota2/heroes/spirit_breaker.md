# Spirit Breaker

ID: 71 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=71), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Глобальное намерение превращается в видимый маршрут нападения.
- **Свобода применения и контригра:** Выбирать траекторию через карту и время Charge; предупреждение и уклонение/контроль.
- **Урок для кастомок:** Долгая навигация может быть частью боевой механики.

## Исходные параметры (Valve API)
- STR 28 + 3.3; AGI 17 + 1.7; INT 14 + 1.8.
- HP 760; mana 243; атака 62–72; броня 3.8333335; MR 25; MS 295; BAT 1.9; range 170. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Initiator, Disabler, Durable, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +500 Night Vision — `special_bonus_night_vision_500` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L51)).
- Уровень 10: +4 Armor — `special_bonus_armor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L52)).
- Уровень 15: -3s Bulldoze Cooldown — `special_bonus_unique_spirit_breaker_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L53)).
- Уровень 15: +50 Charge of Darkness Bonus Speed — `special_bonus_unique_spirit_breaker_increased_charge_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L54)).
- Уровень 20: +8%/+2% Empowering Haste Movespeed Bonus — `special_bonus_unique_bull_rush_movement_increase` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L55)).
- Уровень 20: Bulldoze 375 All Damage Barrier — `special_bonus_unique_spirit_breaker_shield` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L56)).
- Уровень 25: +20% Greater Bash Damage — `special_bonus_unique_spirit_breaker_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L57)).
- Уровень 25: -4s Charge of Darkness Cooldown — `special_bonus_unique_spirit_breaker_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L58)).

## Способности и дополнительные действия

### Charge of Darkness
- ID: `spirit_breaker_charge_of_darkness` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6523)
- Режим: UnitTarget / DontAlertTarget / RootDisables; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 22 / 19 / 16 / 13; mana: 80 / 90 / 100 / 110; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 275 / 325 / 375 / 425 (movement_speed); **contradicted**; AbilityDescription.
- Dash; Caster/Single; base; 275 / 325 / 375 / 425 (movement_speed); **contradicted**; AbilityDescription.
- Phase; Caster/Single; base; —; **verified**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; **untested**; AbilityDescription.
- Vision; —/—; base; —; **untested**; AbilityDescription.
- TriggersAbility / spirit_breaker_greater_bash; Enemy/Area; base; —; area=275 / 275 / 275 / 275 [bash_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 1.3 / 1.6 / 1.9 / 2.2 (stun_duration); **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Charge_of_Darkness).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 19 / 16 / 13 | Talent special_bonus_unique_spirit_breaker_4: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L291) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L264) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L257) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L256) |
| movement_speed | 275 / 325 / 375 / 425 | Talent special_bonus_unique_spirit_breaker_increased_charge_speed: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L274) |
| stun_duration | 1.3 / 1.6 / 1.9 / 2.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L279) |
| bash_radius | 275 / 275 / 275 / 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L280) |
| vision_radius | 400 / 400 / 400 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L285) |
| vision_duration | 0.94 / 0.94 / 0.94 / 0.94 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L290) |
| windup_time | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L301) |
| min_movespeed_bonus_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L302) |

### Bulldoze
- ID: `spirit_breaker_bulldoze` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6536)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 30 / 40 / 50 / 60; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 8 / 12 / 16 / 20 (movement_speed); duration=7 [duration]; **verified**; AbilityDescription.
- StatusResistance; Caster/Single; base; 40 / 50 / 60 / 70 (status_resistance); duration=7 [duration]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_spirit_breaker_shield'} / 20; 375 (damage_barrier); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | Talent special_bonus_unique_spirit_breaker_2: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L338) |
| AbilityManaCost | 30 / 40 / 50 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L325) |
| movement_speed | 8 / 12 / 16 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L330) |
| status_resistance | 40 / 50 / 60 / 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L331) |
| duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L332) |
| damage_barrier | 0 | Talent special_bonus_unique_spirit_breaker_shield: Delta 375 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L333) |

### Greater Bash
- ID: `spirit_breaker_greater_bash` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6543)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 1.2; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 0.9 / 1.1 / 1.3 / 1.5 (duration); **verified**; AbilityDescription.
- Bash; Enemy/Single; base; 17 (chance_pct); duration=0.9 / 1.1 / 1.3 / 1.5 [duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 24 / 28 / 32 / 36 (damage); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Knockback; Enemy/Single; base; 143 / 152 / 158 / 162 (knockback_distance); duration=0.5 [knockback_duration]; **verified**; AbilityDescription.
- Knockback; Enemy/Single; base; 143 / 152 / 158 / 162 (knockback_distance); duration=0.5 [knockback_duration]; **untested**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Scepter'}; 0.9 / 1.1 / 1.3 / 1.5 (duration); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Scepter'}; 24 / 28 / 32 / 36 (damage); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Scepter'}; 24 / 28 / 32 / 36 (damage); **untested**; AbilityDescription.
- Knockback; Enemy/Single; {'kind': 'Scepter'}; 193 / 202 / 208 / 212 (knockback_distance); duration=0.5 [knockback_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Greater_Bash).
- Nuke / Magical; Enemy/Single; {'kind': 'Scepter'}; 24 / 28 / 32 / 36 (damage); **untested**; AbilityDescription.
- Vision; —/—; {'kind': 'Scepter'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Greater_Bash).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Greater_Bash).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L416) |
| chance_pct | 17 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L421) |
| damage | 24 / 28 / 32 / 36 % | Talent special_bonus_unique_spirit_breaker_3: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L435) |
| duration | 0.9 / 1.1 / 1.3 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L440) |
| knockback_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L442) |
| cascading_bash_cooldown | 0 | Scepter : Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L447) |
| cascading_bashes_damage_multiplier | 0 % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L453) |
| cascading_bashes_creep_penalty | 0 % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L459) |
| cascading_bashes_nether_strike_additional_cooldown | 0 | Scepter : Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L465) |
| cascading_bashes_hero_hitbox | 0 | Scepter : Delta 185 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L471) |
| cascading_bashes_creep_hitbox | 0 | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L477) |
| knockback_distance | 143 / 152 / 158 / 162 | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L483) |
| knockback_height | 50 | Scepter : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L489) |
| bonus_knockback_multiplier | 2 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L495) |
| bonus_movespeed_pct | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L501) |
| movespeed_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L502) |
| creep_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L503) |

### Planar Pocket
- ID: `spirit_breaker_planar_pocket` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6567)
- Режим: UnitTarget / Immediate; цель: Both / Hero; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 30; mana: 100; range: 700; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MagicResistance; Caster/Single; base; 50 (magic_resistance); duration=6 [duration]; **verified**; AbilityDescription.
- SpellBlock; Ally/Single; base; —; duration=6 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Planar_Pocket).
- SpellBlock; Enemy/Single; base; —; duration=6 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spirit_Breaker#Planar_Pocket).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L607) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L611) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L606) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L602) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L617) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L622) |
| magic_resistance | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L623) |
| break_distance | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L624) |

### Empowering Haste
- ID: `spirit_breaker_bull_rush` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6606)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 8 (hero_movespeed_percent); duration=2 [hero_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 2 (creep_movespeed_percent); duration=1 [creep_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| hero_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L679) |
| creep_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L680) |
| hero_movespeed_percent | 8 % | Talent special_bonus_unique_bull_rush_movement_increase: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L681) |
| creep_movespeed_percent | 2 % | Talent special_bonus_unique_bull_rush_movement_increase: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L686) |

### Nether Strike
- ID: `spirit_breaker_nether_strike` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6556)
- Режим: UnitTarget / RootDisables; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 75 / 55 / 35; mana: 125 / 150 / 175; range: 700; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 700 (AbilityCastRange); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 150 / 250 / 350 (damage); **verified**; AbilityDescription.
- TriggersAbility / spirit_breaker_greater_bash; Enemy/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 75 / 55 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L542) |
| AbilityManaCost | 125 / 150 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L546) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L536) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L535) |
| damage | 150 / 250 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L552) |
| fade_time | 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spirit_breaker.txt#L557) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
