# Troll Warlord

ID: 95 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=95), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Переключение дистанции и возрастающий темп атак сосуществуют с потерей свободы выбора в Battle Trance.
- **Свобода применения и контригра:** Оценивать момент обязательства; менять цель и дистанцию, переживать ультимейт.
- **Урок для кастомок:** Сила с потерей контроля — более содержательная цена, чем расход маны.

## Исходные параметры (Valve API)
- STR 21 + 2.5; AGI 24 + 3.3; INT 13 + 1.
- HP 620; mana 231; атака 51–59; броня 3; MR 25; MS 290; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Disabler, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +2.5s Whirling Axes Debuff Duration — `special_bonus_unique_troll_warlord_whirling_axes_debuff_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L40)).
- Уровень 10: +20 Berserker's Rage Movement Speed — `special_bonus_unique_troll_warlord_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L41)).
- Уровень 15: +4 Fervor Attack Speed — `special_bonus_unique_troll_warlord_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L42)).
- Уровень 15: +1s Battle Trance Duration — `special_bonus_unique_troll_warlord` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L43)).
- Уровень 20: Allies Receive Battle Trance Attack Speed — `special_bonus_unique_troll_warlord_battle_trance_movespeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L44)).
- Уровень 20: +160 Whirling Axes Damage — `special_bonus_unique_troll_warlord_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L45)).
- Уровень 25: Whirling Axes Pierce Magic Immunity — `special_bonus_unique_troll_warlord_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L46)).
- Уровень 25: Battle Trance Strong Dispels — `special_bonus_unique_troll_warlord_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L47)).

## Способности и дополнительные действия

### Battle Stance
- ID: `troll_warlord_switch_stance` | слот 1 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9085)
- Режим: NoTarget / Toggle / Immediate / IgnoreSilence / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Caster/Single; base; 1 (armor_per_interval); **verified**; AbilityDescription.
- Transformation; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord#Battle_Stance_(Melee)).
- BaseAttackTime; Caster/Single; base; 1.4 (base_attack_time); **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 350 (bonus_range); **untested**; [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord#Battle_Stance_(Melee)).
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord#Battle_Stance_(Melee)).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L325) |
| bonus_range | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L331) |
| base_attack_time | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L332) |
| armor_per_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L333) |
| attack_speed_interval | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L334) |

### Whirling Axes (Ranged)
- ID: `troll_warlord_whirling_axes_ranged` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9090)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9; mana: 50; range: 950; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 80 / 100 / 120 (axe_damage); area=950 [axe_range]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (movement_speed); duration=2.5 / 3 / 3.5 / 4 [axe_slow_duration]; area=950 [axe_range]; **verified**; AbilityDescription.
- Dispel / Basic; Enemy/Area; {'kind': 'Scepter'}; —; area=950 [axe_range]; **verified**; AbilityDescription.
- PiercesDebuffImmunity; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_troll_warlord_6'} / 25; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 | Scepter : Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L414) |
| AbilityCastRange | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L381) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L382) |
| axe_width | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L388) |
| axe_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L393) |
| axe_range | 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L397) |
| axe_damage | 60 / 80 / 100 / 120 | Talent special_bonus_unique_troll_warlord_3: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L401) |
| axe_slow_duration | 2.5 / 3 / 3.5 / 4 | Talent special_bonus_unique_troll_warlord_whirling_axes_debuff_duration: Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L406) |
| movement_speed | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L411) |
| axe_spread | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L412) |
| axe_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L413) |
| AbilityManacost | 50 | Scepter : Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L419) |
| pierces_magic_immunity | — | Talent special_bonus_unique_troll_warlord_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L424) |

### Whirling Axes (Melee)
- ID: `troll_warlord_whirling_axes_melee` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9101)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 75 / 120 / 165 / 210 (damage); area=450 [max_range]; **verified**; AbilityDescription.
- Blind; Enemy/Area; base; 60 (blind_pct); duration=5 [blind_duration]; area=450 [max_range]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- PiercesDebuffImmunity; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_troll_warlord_6'} / 25; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 | Scepter : Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L482) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L452) |
| damage | 75 / 120 / 165 / 210 | Talent special_bonus_unique_troll_warlord_3: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L459) |
| hit_radius | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L464) |
| max_range | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L469) |
| axe_movement_speed | 1250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L474) |
| blind_duration | 5 | Talent special_bonus_unique_troll_warlord_whirling_axes_debuff_duration: Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L475) |
| blind_pct | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L480) |
| whirl_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L481) |
| AbilityManacost | 50 | Scepter : Delta -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L487) |
| pierces_magic_immunity | 0 | Talent special_bonus_unique_troll_warlord_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L492) |

### Fervor
- ID: `troll_warlord_fervor` | слот 4 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9113)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 15 / 20 / 25 / 30 (attack_speed); **verified**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Shard'}; — (base_chance); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| attack_speed | 15 / 20 / 25 / 30 | Talent special_bonus_unique_troll_warlord_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L560) |
| max_stacks | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L565) |
| extra_attack_chance_per_stack | — % | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L574) |
| base_chance | — % | Shard : Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L578) |
| range_buffer | — | Shard : Replace 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L586) |

### Berserker's Rage
- ID: `troll_warlord_berserkers_rage` | слот 5 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9073)
- Режим: Passive; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 15 / 20 / 25 / 30 (bonus_move_speed); **verified**; AbilityDescription.
- Root; Enemy/Single; base; 0.8 / 1.2 / 1.6 / 2 (ensnare_duration); **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=0.8 / 1.2 / 1.6 / 2 [ensnare_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord#Berserker's_Rage).
- Nuke / Physical; Enemy/Single; base; 10 / 15 / 20 / 25 (maim_damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 8 / 16 / 24 / 32 (maim_slow); duration=0.8 / 1.2 / 1.6 / 2 [maim_duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 8 / 16 / 24 / 32 (maim_attack_slow); duration=0.8 / 1.2 / 1.6 / 2 [maim_duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_move_speed | 15 / 20 / 25 / 30 | Talent special_bonus_unique_troll_warlord_2: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L284) |
| bonus_range | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L295) |
| base_attack_time | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L296) |
| ensnare_chance | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L297) |
| ensnare_duration | 0.8 / 1.2 / 1.6 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L298) |
| maim_chance | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L299) |
| maim_duration | 0.8 / 1.2 / 1.6 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L300) |
| maim_slow | 8 / 16 / 24 / 32 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L301) |
| maim_attack_slow | 8 / 16 / 24 / 32 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L302) |
| maim_damage | 10 / 15 / 20 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L303) |

### Battle Trance
- ID: `troll_warlord_battle_trance` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9124)
- Режим: —; цель: Both / Hero; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 90 / 80 / 70; mana: 150; range: 525; cast point: 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Taunt; Caster/Single; base; 6.5 (trance_duration); **contradicted**; AbilityDescription.
- DeathPrevention; Caster/Single; base; —; duration=6.5 [trance_duration]; **verified**; AbilityDescription.
- Lifesteal; Caster/Single; base; 40 / 60 / 80 (lifesteal); duration=6.5 [trance_duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 140 / 170 / 200 (attack_speed); duration=6.5 [trance_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 30 (movement_speed); duration=6.5 [trance_duration]; **verified**; AbilityDescription.
- StatusResistance; Caster/Single; base; 15 / 20 / 25 (status_resistance); duration=6.5 [trance_duration]; **untested**; AbilityDescription.
- SlowResistance; Caster/Single; base; —; duration=6.5 [trance_duration]; **untested**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=6.5 [trance_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Troll_Warlord#Battle_Trance).
- Vision; —/—; base; —; duration=6.5 [trance_duration]; **untested**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Dispel / Strong; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_troll_warlord_4'} / 25; —; **untested**; AbilityDescription.
- AttackSpeed; Ally/Global; {'kind': 'Talent', 'name': 'special_bonus_unique_troll_warlord_battle_trance_movespeed'} / 20; 140 / 170 / 200 (attack_speed); duration=6.5 [trance_duration]; **untested**; ClientTest.
- CastableWhileDisabled; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_troll_warlord_4'} / 25; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 80 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L628) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L617) |
| AbilityCastRange | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L613) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L612) |
| trance_duration | 6.5 | Talent special_bonus_unique_troll_warlord: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L623) |
| lifesteal | 40 / 60 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L632) |
| attack_speed | 140 / 170 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L633) |
| attack_speed_share_percent | 0 | Talent special_bonus_unique_troll_warlord_battle_trance_movespeed: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L634) |
| movement_speed | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L639) |
| status_resistance | 15 / 20 / 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L643) |
| range | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L648) |
| strong_dispel | — | Talent special_bonus_unique_troll_warlord_4: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_troll_warlord.txt#L664) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
