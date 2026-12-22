# Queen of Pain

ID: 39 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=39), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Queen_of_Pain). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мобильность и давление через магический взрыв создают ритм входа и выхода.
- **Свобода применения и контригра:** Blink для атаки или отхода; переживать окно и ловить после расхода мобильности.
- **Урок для кастомок:** Подвижность ценна, когда есть альтернативные моменты использования.

## Исходные параметры (Valve API)
- STR 20 + 2.4; AGI 20 + 2.5; INT 25 + 3.7.
- HP 600; mana 375; атака 51–57; броня 3.3333335; MR 25; MS 290; BAT 1.5; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +35 Attack Speed against Shadow Striked units — `special_bonus_unique_queen_of_pain_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L53)).
- Уровень 10: +7 Strength — `special_bonus_strength_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L54)).
- Уровень 15: -1s Shadow Strike Damage Interval — `special_bonus_unique_queen_of_pain_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L55)).
- Уровень 15: +35 Damage — `special_bonus_attack_damage_35` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L56)).
- Уровень 20: +100 Scream of Pain Damage — `special_bonus_unique_queen_of_pain_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L57)).
- Уровень 20: -40s Sonic Wave Cooldown — `special_bonus_unique_queen_of_pain_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L58)).
- Уровень 25: -2s Blink Cooldown — `special_bonus_unique_queen_of_pain_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L59)).
- Уровень 25: +215 Sonic Wave Damage — `special_bonus_unique_queen_of_pain_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L60)).

## Способности и дополнительные действия

### Shadow Strike
- ID: `queenofpain_shadow_strike` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L826)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 11 / 9 / 7 / 5; mana: 100 / 105 / 110 / 115; range: 450 / 500 / 550 / 600; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 50 / 80 / 110 / 140 (strike_damage); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 25 / 50 / 75 / 100 (duration_damage); duration=13 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -25 / -35 / -45 / -55 (movement_slow); duration=13 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_queen_of_pain_1'} / 10; — (attack_speed); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 50 / 80 / 110 / 140 (strike_damage); area=300 [aoe_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Scepter'}; 25 / 50 / 75 / 100 (duration_damage); duration=13 [duration]; area=300 [aoe_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; -25 / -35 / -45 / -55 (movement_slow); duration=13 [duration]; area=300 [aoe_radius]; **verified**; AbilityDescription.
- TriggersAbility / queenofpain_scream_of_pain; Enemy/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 9 / 7 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L309) |
| AbilityManaCost | 100 / 105 / 110 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L313) |
| AbilityCastRange | 450 / 500 / 550 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L304) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L305) |
| strike_damage | 50 / 80 / 110 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L320) |
| duration_damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L324) |
| movement_slow | -25 / -35 / -45 / -55 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L325) |
| projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L326) |
| attack_speed | — | Talent special_bonus_unique_queen_of_pain_1: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L327) |
| damage_interval | 3 | Talent special_bonus_unique_queen_of_pain_4: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L331) |
| generate_scream | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L340) |
| aoe_radius | 0 | Scepter : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L345) |
| duration | 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L351) |

### Blink
- ID: `queenofpain_blink` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L836)
- Режим: Point / RootDisables / Overshoot; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 12 / 10 / 8 / 6; mana: 65; range: 1075 / 1150 / 1225 / 1300; cast point: 0.33 / 0.33 / 0.33 / 0.33; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 1075 / 1150 / 1225 / 1300 (AbilityCastRange); **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; — (shard_damage); area=— [shard_aoe]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Queen_of_Pain#Blink).
- Silence; Enemy/Area; {'kind': 'Shard'}; — (shard_duration); area=— [shard_aoe]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 10 / 8 / 6 | Talent special_bonus_unique_queen_of_pain_6: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L397) |
| AbilityManaCost | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L376) |
| AbilityCastRange | 1075 / 1150 / 1225 / 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L371) |
| AbilityCastPoint | 0.33 / 0.33 / 0.33 / 0.33 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L372) |
| min_blink_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L382) |
| shard_damage | — | Shard : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L383) |
| shard_duration | — | Shard : Delta 1.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L388) |
| shard_aoe | — | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L392) |

### Scream Of Pain
- ID: `queenofpain_scream_of_pain` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L841)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 7.5 / 7 / 6.5 / 6; mana: 120; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 90 / 175 / 260 / 345 (damage); area=600 [area_of_effect]; **verified**; AbilityDescription.
- Nuke / Magical; Caster/Single; base; 25 (damage_reflected_to_self); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7.5 / 7 / 6.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L432) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L426) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L418) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L419) |
| area_of_effect | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L436) |
| projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L441) |
| damage | 90 / 175 / 260 / 345 | Talent special_bonus_unique_queen_of_pain_2: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L442) |
| damage_reflected_to_self | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L447) |

### Succubus
- ID: `queenofpain_succubus` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L873)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SpellLifesteal; Caster/Single; base; 3 (spell_lifesteal); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| spell_lifesteal | 3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L553) |
| close_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L557) |
| max_radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L562) |
| spell_lifesteal_close | 17 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L567) |

### Sonic Wave
- ID: `queenofpain_sonic_wave` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L850)
- Режим: Directional / Point; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 105 / 90 / 75; mana: 250 / 400 / 550; range: 700; cast point: 0.452 / 0.452 / 0.452; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Pure; Enemy/Area; base; 325 / 455 / 585 (damage); duration=1.4 [knockback_duration]; area=900 [distance]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Queen_of_Pain#Sonic_Wave).
- Knockback; Enemy/Area; base; 350 (knockback_distance); duration=1.4 [knockback_duration]; area=900 [distance]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Queen_of_Pain#Sonic_Wave).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 105 / 90 / 75 | Talent special_bonus_unique_queen_of_pain_3: Delta -40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L511) |
| AbilityManaCost | 250 / 400 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L479) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L470) |
| AbilityCastPoint | 0.452 / 0.452 / 0.452 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L471) |
| starting_aoe | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L485) |
| distance | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L489) |
| final_aoe | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L493) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L498) |
| damage | 325 / 455 / 585 | Talent special_bonus_unique_queen_of_pain_7: Delta 215 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L499) |
| tick_rate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L504) |
| knockback_distance | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L505) |
| knockback_duration | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_queenofpain.txt#L510) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
