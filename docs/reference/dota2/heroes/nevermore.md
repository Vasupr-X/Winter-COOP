# Shadow Fiend

ID: 11 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=11), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Зоны коротких/средних/дальних ударов и накопление душ делают дистанцию и прогрессию связанными.
- **Свобода применения и контригра:** Поддерживать запас душ и оптимальный диапазон; сбивать темп и менять дистанцию.
- **Урок для кастомок:** Разная геометрия одинакового действия формирует мастерство.

## Исходные параметры (Valve API)
- STR 19 + 2.7; AGI 25 + 3.6; INT 16 + 2.2.
- HP 580; mana 267; атака 41–47; броня 4.166667; MR 25; MS 305; BAT 1.6; range 525. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +30 Shadowraze Stack Damage — `special_bonus_unique_nevermore_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L49)).
- Уровень 10: +2 Feast of Souls Souls Collected Per Hero — `special_bonus_unique_nevermore_frenzy_max_collection_count` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L50)).
- Уровень 15: +1/2% Presence Armor/Resist Reduction — `special_bonus_unique_nevermore_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L51)).
- Уровень 15: Feast of Souls Heals 25 HP Per Soul — `special_bonus_unique_nevermore_frenzy_heal_per_soul` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L52)).
- Уровень 20: +5 Necromastery Max Souls — `special_bonus_unique_nevermore_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L53)).
- Уровень 20: +0.5s Requiem Fear and Slow Duration — `special_bonus_unique_nevermore_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L54)).
- Уровень 25: Feast of Souls Grants +30% Cast Speed — `special_bonus_unique_nevermore_frenzy_castspeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L55)).
- Уровень 25: Shadowraze Applies Attack Damage — `special_bonus_unique_nevermore_raze_procsattacks` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L56)).

## Способности и дополнительные действия

### Shadowraze
- ID: `nevermore_shadowraze1` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1991)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9; mana: 75; range: 0; cast point: 0.55; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 85 / 150 / 215 / 280 (shadowraze_damage); area=250 [shadowraze_radius]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 20 / 40 / 60 / 80 (stack_bonus_damage); duration=6 [duration]; area=250 [shadowraze_radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; 12 / 12 / 12 / 12 (movement_speed_debuff); area=250 [shadowraze_radius]; **verified**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Shard'}; 2 (cooldown_reduction_on_hero_hit); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; area=250 [shadowraze_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).
- TrueStrike; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L367) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L328) |
| AbilityCastPoint | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L319) |
| shadowraze_damage | 85 / 150 / 215 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L334) |
| shadowraze_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L339) |
| shadowraze_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L344) |
| shadowraze_cooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L345) |
| stack_bonus_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_nevermore_7: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L346) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L352) |
| procs_attack | 0 | Talent special_bonus_unique_nevermore_raze_procsattacks: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L356) |
| movement_speed_debuff | 0 / 0 / 0 / 0 % | Shard : Replace 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L361) |
| cooldown_reduction_on_hero_hit | 0 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L371) |
| damage_per_soul | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L376) |

### Shadowraze
- ID: `nevermore_shadowraze2` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2005)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 85 / 150 / 215 / 280 (shadowraze_damage); area=250 [shadowraze_radius]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 20 / 40 / 60 / 80 (stack_bonus_damage); duration=6 [duration]; area=250 [shadowraze_radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; 12 / 12 / 12 / 12 (movement_speed_debuff); area=250 [shadowraze_radius]; **verified**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Shard'}; 2 (cooldown_reduction_on_hero_hit); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; area=250 [shadowraze_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).
- TrueStrike; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L443) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L404) |
| AbilityCastPoint | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L400) |
| shadowraze_damage | 85 / 150 / 215 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L410) |
| shadowraze_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L415) |
| shadowraze_range | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L420) |
| shadowraze_cooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L421) |
| stack_bonus_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_nevermore_7: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L422) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L428) |
| procs_attack | 0 | Talent special_bonus_unique_nevermore_raze_procsattacks: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L432) |
| movement_speed_debuff | 0 / 0 / 0 / 0 % | Shard : Replace 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L437) |
| cooldown_reduction_on_hero_hit | 0 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L447) |
| damage_per_soul | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L452) |

### Shadowraze
- ID: `nevermore_shadowraze3` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2019)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 85 / 150 / 215 / 280 (shadowraze_damage); area=250 [shadowraze_radius]; **contradicted**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 20 / 40 / 60 / 80 (stack_bonus_damage); duration=6 [duration]; area=250 [shadowraze_radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; 12 / 12 / 12 / 12 (movement_speed_debuff); area=250 [shadowraze_radius]; **contradicted**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Shard'}; 2 (cooldown_reduction_on_hero_hit); **contradicted**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; area=250 [shadowraze_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).
- TrueStrike; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_raze_procsattacks'} / 25; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Shadowraze).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L520) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L481) |
| AbilityCastPoint | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L476) |
| shadowraze_damage | 85 / 150 / 215 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L487) |
| shadowraze_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L492) |
| shadowraze_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L497) |
| shadowraze_cooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L498) |
| stack_bonus_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_nevermore_7: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L499) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L505) |
| procs_attack | 0 | Talent special_bonus_unique_nevermore_raze_procsattacks: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L509) |
| movement_speed_debuff | 0 / 0 / 0 / 0 % | Shard : Replace 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L514) |
| cooldown_reduction_on_hero_hit | 0 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L524) |
| damage_per_soul | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L529) |

### Feast of Souls
- ID: `nevermore_frenzy` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2052)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 21; mana: 60 / 65 / 70 / 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 4 / 6 / 8 / 10 (bonus_move_speed); duration=8 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 35 / 50 / 65 / 80 (bonus_attack_speed); duration=8 [duration]; **verified**; AbilityDescription.
- CastSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_frenzy_castspeed'} / 25; 130 (cast_speed_pct); duration=8 [duration]; **verified**; AbilityDescription.
- NeedsKind; Caster/Single; base; 4 / 6 / 8 / 10 (max_collection_count); **untested**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_nevermore_frenzy_heal_per_soul'} / 15; 25 (heal_per_soul); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L655) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L656) |
| bonus_attack_speed | 35 / 50 / 65 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L662) |
| bonus_move_speed | 4 / 6 / 8 / 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L666) |
| cast_speed_pct | 100 | Talent special_bonus_unique_nevermore_frenzy_castspeed: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L670) |
| cast_speed_pct_tooltip | 0 | Talent special_bonus_unique_nevermore_frenzy_castspeed: Replace 140 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L675) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L680) |
| max_collection_count | 4 / 6 / 8 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L682) |
| soul_collection_per_interval | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L686) |
| soul_collection_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L687) |
| soul_collection_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L688) |
| soul_collection_per_hero | 3 | Talent special_bonus_unique_nevermore_frenzy_max_collection_count: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L689) |
| soul_collection_per_creep | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L694) |
| heal_per_soul | 0 | Talent special_bonus_unique_nevermore_frenzy_heal_per_soul: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L695) |
| linger_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L700) |

### Presence of the Dark Lord
- ID: `nevermore_dark_lord` | слот 5 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2043)
- Режим: Passive / Aura; цель: Enemy / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 1200; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Enemy/Area; base; -2.5 / -4 / -5.5 / -7 (presence_armor_reduction); area=1200 [presence_radius]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Area; base; -4 / -6 / -8 / -10 (presence_magic_resistance_reduction); area=1200 [presence_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L608) |
| presence_armor_reduction | -2.5 / -4 / -5.5 / -7 | Talent special_bonus_unique_nevermore_3: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L615) |
| presence_magic_resistance_reduction | -4 / -6 / -8 / -10 % | Talent special_bonus_unique_nevermore_3: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L620) |
| presence_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L625) |

### Requiem of Souls
- ID: `nevermore_requiem` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2062)
- Режим: NoTarget / NormalWhenStolen; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 120 / 110 / 100; mana: 150 / 175 / 200; range: 0; cast point: 1.67 / 1.67 / 1.67; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 120 / 160 (AbilityDamage); area=1000 [requiem_radius]; **verified**; AbilityDescription.
- Fear; Enemy/Area; base; 1.2 / 1.5 / 1.8 (requiem_fear_duration); area=1000 [requiem_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -20 / -25 / -30 (requiem_reduction_ms); duration=1.2 / 1.5 / 1.8 [requiem_slow_duration]; area=1000 [requiem_radius]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=1.67 / 1.67 / 1.67 [AbilityCastPoint]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Requiem_of_Souls).
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 80 / 120 / 160 (AbilityDamage); area=1000 [requiem_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Fiend#Requiem_of_Souls).
- Heal; Caster/Single; {'kind': 'Scepter'}; — (requiem_heal_pct_scepter); **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=1000 [requiem_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 / 110 / 100 | Scepter : Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L744) |
| AbilityManaCost | 150 / 175 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L734) |
| AbilityCastPoint | 1.67 / 1.67 / 1.67 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L722) |
| AbilityDamage | 80 / 120 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L730) |
| requiem_radius | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L750) |
| requiem_reduction_ms | -20 / -25 / -30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L755) |
| requiem_fear_duration | 1.2 / 1.5 / 1.8 | Talent special_bonus_unique_nevermore_6: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L756) |
| requiem_slow_duration | 1.2 / 1.5 / 1.8 | Talent special_bonus_unique_nevermore_6: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L761) |
| requiem_duration_per_soul | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L766) |
| requiem_soul_conversion | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L767) |
| requiem_line_width_start | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L768) |
| requiem_line_width_end | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L773) |
| requiem_line_speed | 700 | Scepter : Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L778) |
| soul_death_release | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L783) |
| requiem_heal_pct_scepter | — % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L784) |
| requiem_damage_pct_scepter | — | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L788) |
| max_soul_release | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L793) |

### Necromastery
- ID: `nevermore_necromastery` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2031)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 1 (necromastery_damage_per_soul); **verified**; AbilityDescription.
- Stackable / Max:necromastery_max_souls; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| necromastery_damage_per_soul | 1 | HeroLevel : Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L549) |
| necromastery_max_souls | 20 | Talent special_bonus_unique_nevermore_1: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L558) |
| souls_per_kill | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L563) |
| souls_per_hero_kill | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L564) |
| necromastery_soul_release | 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L565) |
| shard_souls_per_kill | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L567) |
| shard_crit_pct | — | Shard : Delta 190 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L571) |
| shard_fear_duration | — | Shard : Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L575) |
| soul_release_tooltip | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_nevermore.txt#L579) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
