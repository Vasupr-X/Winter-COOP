# Legion Commander

ID: 104 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=104), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Legion_Commander). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дуэль превращает выбор противника и победу в накопление постоянной силы.
- **Свобода применения и контригра:** Выбирать честную победную цель или спасение; поддержка союзников меняет исход.
- **Урок для кастомок:** Постоянная награда повышает ставки частного столкновения.

## Исходные параметры (Valve API)
- STR 25 + 2.8; AGI 18 + 1.7; INT 20 + 2.2.
- HP 700; mana 315; атака 58–62; броня 2; MR 25; MS 325; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Initiator, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +30 Overwhelming Odds Attack Speed — `special_bonus_unique_legion_commander_overwhelming_odds_attack_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L48)).
- Уровень 10: +1 Outfight Them! Armor — `special_bonus_unique_legion_commander_outfight_them_armor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L49)).
- Уровень 15: +40 Press The Attack HP Regen — `special_bonus_unique_legion_commander_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L50)).
- Уровень 15: +35 Overwhelming Odds Damage per Hero — `special_bonus_unique_legion_commander_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L51)).
- Уровень 20: +0.75s Duel Duration — `special_bonus_unique_legion_commander_duel_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L52)).
- Уровень 20: -1 Moment of Courage Attacks To Trigger — `special_bonus_unique_legion_commander_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L53)).
- Уровень 25: Moment of Courage Has a 180% Critical Strike — `special_bonus_unique_legion_commander_moment_of_courage_crit` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L54)).
- Уровень 25: Duel Advances Cooldown by 25s On Victory — `special_bonus_unique_legion_commander_duel_refresh_on_victory` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L55)).

## Способности и дополнительные действия

### Overwhelming Odds
- ID: `legion_commander_overwhelming_odds` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9858)
- Режим: Aoe / NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18; mana: 90 / 105 / 120 / 135; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 40 / 70 / 100 / 130 (damage); area=600 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 40 / 70 / 100 / 130 (damage_per_hero); area=600 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 14 / 16 / 18 / 20 (damage_per_unit); area=600 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (movement_slow); duration=0.3 [slow_duration]; area=600 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 50 / 75 / 100 / 125 (bonus_attack_speed); duration=6 [duration]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; {'kind': 'Shard'}; — (shield_per_damage_pct); duration=— [shield_duration]; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'While', 'ability': 'legion_commander_duel', 'ability_name': 'Duel'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Overwhelming_Odds).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L422) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L388) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L383) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L384) |
| radius | 600 | Shard : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L394) |
| damage | 40 / 70 / 100 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L400) |
| damage_per_hero | 40 / 70 / 100 / 130 | Talent special_bonus_unique_legion_commander_4: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L401) |
| damage_per_unit | 14 / 16 / 18 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L406) |
| bonus_attack_speed | 50 / 75 / 100 / 125 | Talent special_bonus_unique_legion_commander_overwhelming_odds_attack_speed: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L411) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L416) |
| slow_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L418) |
| movement_slow | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L419) |
| shield_per_damage_pct | — % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L429) |
| shield_duration | — | Shard : Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L434) |

### Press The Attack
- ID: `legion_commander_press_the_attack` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9874)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 15 / 14 / 13; mana: 90; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Ally/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 13 / 16 / 19 / 22 (move_speed); duration=5 [duration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; base; 24 / 36 / 48 / 60 (hp_regen); duration=5 [duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Press_the_Attack).
- MoveSpeed; Ally/Area; {'kind': 'Scepter'}; 25 / 28 / 31 / 34 (move_speed); duration=5 [duration]; area=500 [radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; {'kind': 'Scepter'}; 24 / 36 / 48 / 60 (hp_regen); duration=5 [duration]; area=500 [radius]; **verified**; AbilityDescription.
- Dispel / Strong; Ally/Area; {'kind': 'Scepter'}; —; area=500 [radius]; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'While', 'ability': 'legion_commander_duel', 'ability_name': 'Duel'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Press_the_Attack).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 15 / 14 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L466) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L470) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L461) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L462) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L482) |
| move_speed | 13 / 16 / 19 / 22 % | Scepter : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L486) |
| hp_regen | 24 / 36 / 48 / 60 | Talent special_bonus_unique_legion_commander_6: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L491) |
| radius | 0 | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L496) |

### Moment of Courage
- ID: `legion_commander_moment_of_courage` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9881)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.3; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- Lifesteal; Caster/Single; base; 55 / 65 / 75 / 85 (hp_leech_percent); **contradicted**; AbilityDescription.
- AttackSpeed; Caster/Single; base; —; duration=1 [buff_duration]; **contradicted**; AbilityDescription.
- Critical; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_legion_commander_moment_of_courage_crit'} / 25; 180 (crit_mult); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L527) |
| trigger_attacks | 7 / 6 / 5 / 4 | Talent special_bonus_unique_legion_commander_3: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L533) |
| buff_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L538) |
| secondary_attack_damage | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L539) |
| hp_leech_percent | 55 / 65 / 75 / 85 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L540) |
| crit_mult | 0 % | Talent special_bonus_unique_legion_commander_moment_of_courage_crit: Delta 180 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L544) |

### Outfight Them!
- ID: `legion_commander_outfight_them` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9927)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Caster/Single; base; 1 (armor); duration=6 [duration]; **verified**; AbilityDescription.
- Armor; Ally/Area; base; 1 (armor); duration=6 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L648) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L649) |
| armor | 1 | HeroLevel : Delta 0.1; Talent special_bonus_unique_legion_commander_outfight_them_armor: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L650) |
| ally_factor | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L656) |

### Duel
- ID: `legion_commander_duel` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9895)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 60 / 55 / 50; mana: 80 / 100 / 120; range: 200; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Taunt; Enemy/Single; base; 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- Taunt; Caster/Single; base; 4 / 4.5 / 5 (duration); **contradicted**; AbilityDescription.
- Mute; Caster/Single; base; 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- Mute; Enemy/Single; base; 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- Silence; Enemy/Single; base; 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- Leash; Enemy/Single; base; 4 / 4.5 / 5 (duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Duel).
- Leash; Caster/Single; base; 4 / 4.5 / 5 (duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Duel).
- TrueSight; Enemy/Single; base; —; duration=4 / 4.5 / 5 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Duel).
- UnobstructedMovement; Enemy/Single; base; —; duration=4 / 4.5 / 5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Duel).
- UnobstructedMovement; Caster/Single; base; —; duration=4 / 4.5 / 5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Legion_Commander#Duel).
- AttackDamage; Caster/Single; base; 10 / 20 / 30 (reward_damage); **verified**; AbilityDescription.
- AttackDamage; Enemy/Single; base; 10 / 20 / 30 (reward_damage); **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- TriggersAbility / legion_commander_press_the_attack; Caster/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_legion_commander_duel_refresh_on_victory'} / 25; 25 (duel_refresh_on_victory); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Taunt#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 / 55 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L614) |
| AbilityManaCost | 80 / 100 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L582) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L598) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L574) |
| duration | 4 / 4.5 / 5 | Talent special_bonus_unique_legion_commander_duel_duration: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L593) |
| reward_damage | 10 / 20 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L599) |
| trigger_pta_on_victory | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L600) |
| duel_refresh_on_victory | 0 | Talent special_bonus_unique_legion_commander_duel_refresh_on_victory: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_legion_commander.txt#L605) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
