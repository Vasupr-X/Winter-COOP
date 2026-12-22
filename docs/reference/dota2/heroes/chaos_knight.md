# Chaos Knight

ID: 81 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=81), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дисперсия случайных исходов и иллюзии формируют внезапный концентрированный физический урон.
- **Свобода применения и контригра:** Выбирать момент притяжения и Phantasm; распознавать оригинал, очищать иллюзии.
- **Урок для кастомок:** Случайность должна менять решения, а не только итоговое число.

## Исходные параметры (Valve API)
- STR 24 + 3.1; AGI 18 + 1.8; INT 18 + 1.2.
- HP 680; mana 291; атака 61–71; броня 5; MR 25; MS 325; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Durable, Pusher, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +30% Chaos Strike Lifesteal — `special_bonus_unique_chaos_knight_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L53)).
- Уровень 10: +225 Reality Rift Pull Distance — `special_bonus_unique_chaos_knight_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L54)).
- Уровень 15: -3s Chaos Bolt Cooldown — `special_bonus_unique_chaos_knight_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L55)).
- Уровень 15: +10 Strength — `special_bonus_strength_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L56)).
- Уровень 20: +0.6 Min/Max Chaos Bolt Duration — `special_bonus_unique_chaos_knight_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L57)).
- Уровень 20: Reality Rift Pierces Spell Immunity — `special_bonus_unique_chaos_knight` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L58)).
- Уровень 25: +10% Chaos Strike Chance — `special_bonus_unique_chaos_knight_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L59)).
- Уровень 25: -125% Phantasm Illusion Incoming Damage — `special_bonus_unique_chaos_knight_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L60)).

## Способности и дополнительные действия

### Chaos Bolt
- ID: `chaos_knight_chaos_bolt` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7758)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 13 / 12 / 11 / 10; mana: 110; range: 600; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 1.75 / 2.25 / 2.75 / 3.25 (stun_max); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 155 / 240 / 325 / 410 (damage_max); **contradicted**; AbilityDescription.
- Illusion / Controllable; Caster/Single; {'kind': 'Shard'}; —; duration=6 [illusion_duration]; **contradicted**; AbilityDescription.
- ItemPotency; Owned/Single; {'kind': 'Shard'}; 25 (illusion_effectiveness); **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 12 / 11 / 10 | Talent special_bonus_unique_chaos_knight_8: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L383) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L349) |
| AbilityCastRange | 600 | Shard : Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L378) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L343) |
| chaos_bolt_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L355) |
| stun_min | 1.25 / 1.5 / 1.75 / 2 | Talent special_bonus_unique_chaos_knight_3: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L356) |
| stun_max | 1.75 / 2.25 / 2.75 / 3.25 | Talent special_bonus_unique_chaos_knight_3: Delta 0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L361) |
| damage_min | 90 / 120 / 150 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L367) |
| damage_max | 155 / 240 / 325 / 410 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L371) |
| fake_bolt_distance | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L376) |
| illusion_duration | 0 | Shard : Replace 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L388) |
| illusion_effectiveness | 0 % | Shard : Replace 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L393) |

### Reality Rift
- ID: `chaos_knight_reality_rift` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7773)
- Режим: UnitTarget / RootDisables; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 50; range: 600 / 650 / 700 / 750; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; —; **verified**; AbilityDescription.
- Blink; Owned/Single; base; —; **untested**; AbilityDescription.
- Pull; Enemy/Single; base; 300 / 350 / 400 / 450 (pull_distance); **untested**; AbilityDescription.
- Armor; Enemy/Single; base; 4 / 5 / 6 / 7 (armor_reduction); duration=6 [duration]; **untested**; AbilityDescription.
- PiercesDebuffImmunity; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_chaos_knight'} / 20; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L435) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L439) |
| AbilityCastRange | 600 / 650 / 700 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L445) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L431) |
| pull_distance | 300 / 350 / 400 / 450 | Talent special_bonus_unique_chaos_knight_2: Delta 225 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L446) |
| armor_reduction | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L451) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L452) |
| pierces_immunity | 0 | Talent special_bonus_unique_chaos_knight: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L453) |

### Chaos Strike
- ID: `chaos_knight_chaos_strike` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7783)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 150 / 190 / 230 / 270 (crit_max); **verified**; AbilityDescription.
- Critical; Owned/Single; base; 150 / 190 / 230 / 270 (crit_max); **untested**; AbilityDescription.
- Lifesteal; Caster/Single; base; 30 / 40 / 50 / 60 (lifesteal); **untested**; AbilityDescription.
- Lifesteal; Owned/Single; base; 30 / 40 / 50 / 60 (lifesteal); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| chance | 33.33 % | Talent special_bonus_unique_chaos_knight_5: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L483) |
| crit_min | 120 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L488) |
| crit_max | 150 / 190 / 230 / 270 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L489) |
| lifesteal | 30 / 40 / 50 / 60 % | Talent special_bonus_unique_chaos_knight_6: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L490) |
| creep_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L496) |

### Ahead, Armageddon
- ID: `chaos_knight_armageddon` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7802)
- Режим: Point / Directional / RootDisables; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 30; mana: 50; range: 0; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 20 (max_bonus_speed); **untested**; AbilityDescription.
- Dash; Caster/Single; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; **untested**; AbilityDescription.
- Dash; Owned/Area; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; area=1300 [illusion_radius]; **untested**; AbilityDescription.
- UnobstructedMovement; Caster/Single; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight#Ahead,_Armageddon).
- UnobstructedMovement; Owned/Area; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; area=1300 [illusion_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight#Ahead,_Armageddon).
- Reposition; Owned/Area; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; area=1300 [illusion_radius]; **untested**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; area=150 [hit_radius]; **untested**; AbilityDescription.
- DestroysTrees; —/—; {'kind': 'While', 'ability': 'chaos_knight_phantasm', 'ability_name': 'Phantasm'}; —; **untested**; External.
- CooldownReset; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L672) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L676) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L666) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L667) |
| speed_per_second | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L682) |
| drain_rate_multiplier | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L683) |
| think_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L684) |
| max_bonus_speed | 20 | HeroLevel : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L685) |
| charge_speed_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L690) |
| charge_accel_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L696) |
| charge_decel_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L697) |
| illusion_radius | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L698) |
| turn_rate | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L699) |
| hit_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L700) |
| formation_spacing | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L705) |
| formation_jitter | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L706) |
| formation_width | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L707) |
| run_animation_rate | 1.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L708) |
| max_charge_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L709) |
| windup_turn_rate | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L710) |
| attack_while_charging | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L711) |
| jump_distance | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L712) |
| jump_height | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L713) |

### Phantasm
- ID: `chaos_knight_phantasm` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7790)
- Режим: NoTarget; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 85 / 80 / 75; mana: 100 / 200 / 300; range: 0; cast point: 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; 3 (images_count); duration=30 [illusion_duration]; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; base; 100 (illusion_effectiveness); **untested**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **untested**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=0.5 [invuln_duration]; **untested**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight#Phantasm).
- Vision; —/Area; base; —; area=400 [vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight#Phantasm).
- Illusion / Controllable; Caster/Single; {'kind': 'Scepter'}; 1 (bonus_illusion_count); **verified**; AbilityDescription.
- Illusion / Controllable; Ally/Global; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- Dispel / Basic; Ally/Global; {'kind': 'Scepter'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Chaos_Knight#Phantasm).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 85 / 80 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L526) |
| AbilityManaCost | 100 / 200 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L530) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L521) |
| images_count | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L536) |
| illusion_effectiveness | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L537) |
| illusion_duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L538) |
| outgoing_damage | -40 / -20 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L542) |
| outgoing_damage_tooltip | 60 / 80 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L543) |
| incoming_damage | 250 | Talent special_bonus_unique_chaos_knight_7: Delta -125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L551) |
| incoming_damage_tooltip | 350 % | Talent special_bonus_unique_chaos_knight_7: Delta -125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L558) |
| invuln_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L566) |
| vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L567) |
| bonus_illusion_chance | 0 % | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L573) |
| bonus_illusion_count | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L578) |

### Heel, Armageddon
- ID: `chaos_knight_armageddons_flank_end` | слот 6 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7848)
- Режим: Immediate / NoTarget / NotLearnable / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.3; mana: 0; range: 999999; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L804) |
| AbilityCastRange | 999999 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L795) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_chaos_knight.txt#L794) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
