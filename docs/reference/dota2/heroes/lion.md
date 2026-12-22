# Lion

ID: 26 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=26), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Lion). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Краткое точечное выключение, восстановление маны и сильное добивание.
- **Свобода применения и контригра:** Сохранять Hex для опасной цели или использовать для нападения; рассеивать контроль.
- **Урок для кастомок:** Завершение цепочки может быть ролью, но нельзя превращать её в автоматический казнитель.

## Исходные параметры (Valve API)
- STR 18 + 2.4; AGI 18 + 1.7; INT 19 + 3.5.
- HP 560; mana 303; атака 48–54; броня 3; MR 25; MS 290; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +10% Mana Drain Slow — `special_bonus_unique_lion_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L57)).
- Уровень 10: +20 Movement Speed — `special_bonus_movement_speed_20` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L58)).
- Уровень 15: -2s Hex Cooldown — `special_bonus_unique_lion_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L59)).
- Уровень 15: +45 Mana Drain Mana Per Second — `special_bonus_unique_lion_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L60)).
- Уровень 20: +20 Finger of Death Damage Per Kill — `special_bonus_unique_lion_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L61)).
- Уровень 20: Earth Spike affects a 30 degree cone — `special_bonus_unique_lion_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L62)).
- Уровень 25: +250 AoE Hex — `special_bonus_unique_lion_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L63)).
- Уровень 25: +600 Earth Spike cast range/travel distance — `special_bonus_unique_lion_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L64)).

## Способности и дополнительные действия

### Earth Spike
- ID: `lion_impale` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1339)
- Режим: Point / UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 90 / 110 / 130 / 150; range: 650; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.3 / 1.6 / 1.9 / 2.2 (duration); area=140 [width]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 105 / 170 / 235 / 300 (damage); area=140 [width]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=140 [width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L348) |
| AbilityManaCost | 90 / 110 / 130 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L339) |
| AbilityCastRange | 650 | Talent special_bonus_unique_lion_2: Delta 600 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L349) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L333) |
| damage | 105 / 170 / 235 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L355) |
| width | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L359) |
| duration | 1.3 / 1.6 / 1.9 / 2.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L364) |
| length_buffer | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L365) |
| speed | 2800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L366) |
| cone_shaped | 0 | Talent special_bonus_unique_lion_10: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L371) |

### Hex
- ID: `lion_voodoo` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1346)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 24 / 20 / 16 / 12; mana: 110 / 140 / 170 / 200; range: 575 / 600 / 625 / 650; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Hex; Enemy/Single; base; 2 / 2.4 / 2.8 / 3.2 (duration); **verified**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **verified**; AbilityDescription.
- Hex; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_lion_4'} / 25; 2 / 2.4 / 2.8 / 3.2 (duration); area=250 [radius]; **verified**; AbilityDescription.
- InstantKill; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_lion_4'} / 25; —; area=250 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_lion_4'} / 25; —; area=250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 20 / 16 / 12 | Talent special_bonus_unique_lion_5: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L409) |
| AbilityManaCost | 110 / 140 / 170 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L403) |
| AbilityCastRange | 575 / 600 / 625 / 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L397) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L398) |
| duration | 2 / 2.4 / 2.8 / 3.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L414) |
| movespeed | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L415) |
| radius | 0 | Talent special_bonus_unique_lion_4: Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L416) |

### Mana Drain
- ID: `lion_mana_drain` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1352)
- Режим: UnitTarget / Channelled; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 0; range: 850; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 5.1.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaBurn; Enemy/Single; base; 20 / 40 / 60 / 120 (mana_per_second); duration=5 [duration]; **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; 20 / 40 / 60 / 120 (mana_per_second); duration=5 [duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Lion#Mana_Drain).
- MoveSpeed; Enemy/Single; base; 15 / 20 / 25 / 30 (movespeed); duration=5 [duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 15 (movespeed_bonus_when_empty_pct); duration=5 [duration]; **untested**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Lion#Mana_Drain).
- ManaRestore; Ally/Single; base; 20 / 40 / 60 / 120 (mana_per_second); duration=5 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 15 / 20 / 25 / 30 (movespeed); duration=5 [duration]; **untested**; AbilityDescription.
- DebuffImmunity; Caster/Single; {'kind': 'Shard'}; —; duration=5 [duration]; **untested**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Shard'}; — (magic_resist); duration=5 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L450) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L454) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L444) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L445) |
| AbilityChannelTime | 5.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L446) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L464) |
| mana_per_second | 20 / 40 / 60 / 120 | Talent special_bonus_unique_lion_11: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L465) |
| break_distance | 1100 | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L470) |
| tick_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L475) |
| movespeed | 15 / 20 / 25 / 30 % | Talent special_bonus_unique_lion_6: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L476) |
| movespeed_bonus_when_empty_pct | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L481) |
| shard_bonus_targets | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L482) |
| magic_resist | — % | Shard : Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L490) |
| ally_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L494) |

### To Hell and Back
- ID: `lion_to_hell_and_back` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1406)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SpellAmplification; Caster/Single; base; 15 (spell_amp); duration=90 [duration]; **contradicted**; AbilityDescription.
- StatusResistance; Enemy/Single; base; 20 (debuff_amp); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L616) |
| damage_window | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L617) |
| spell_amp | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L618) |
| debuff_amp | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L622) |

### Finger of Death
- ID: `lion_finger_of_death` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1362)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 110 / 70 / 30; mana: 200 / 400 / 600; range: 900; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 570 / 685 / 800 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 670 / 785 / 900 (damage); area=— [splash_radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 20 (damage_per_kill); **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 20 (damage_per_kill); duration=20 [punch_duration]; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 20 / 30 / 40 (punch_bonus_damage_base); duration=20 [punch_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 30 (punch_bonus_movespeed); duration=20 [punch_duration]; **untested**; AbilityDescription.
- AttackRange; Caster/Single; base; 250 (punch_attack_range); duration=20 [punch_duration]; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- Cleave; Enemy/Area; base; 25 (cleave_damage); duration=20 [punch_duration]; area=650 [cleave_distance]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 70 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L524) |
| AbilityManaCost | 200 / 400 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L528) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L518) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L519) |
| damage | 570 / 685 / 800 | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L538) |
| damage_per_kill | 20 | Talent special_bonus_unique_lion_8: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L543) |
| grace_period | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L549) |
| damage_delay | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L550) |
| punch_duration | 20 | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L556) |
| punch_bonus_movespeed | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L561) |
| punch_attack_range | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L563) |
| punch_bonus_damage_base | 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L564) |
| cleave_damage | 25 % | Scepter : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L570) |
| cleave_starting_width | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L577) |
| cleave_ending_width | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L582) |
| cleave_distance | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L587) |
| splash_radius | — | Scepter : Delta 325 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_lion.txt#L593) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
