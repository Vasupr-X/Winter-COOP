# Windranger

ID: 21 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=21), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Windranger). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Угол между целью и окружением даёт контроль, скорость и направленная атака поддерживают позицию.
- **Свобода применения и контригра:** Искать угол Shackleshot, переключать цель; избегать линии и учитывать evasion.
- **Урок для кастомок:** Геометрическая проверка делает контроль не автоматическим.

## Исходные параметры (Valve API)
- STR 18 + 2.6; AGI 20 + 2.1; INT 18 + 3.2.
- HP 560; mana 291; атака 24–36; броня 3.3333335; MR 25; MS 285; BAT 1.5; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Disabler, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1s Powershot Slow Duration — `special_bonus_unique_windranger_powershot_slow` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L56)).
- Уровень 10: +0.75s Windrun Duration — `special_bonus_unique_windranger_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L57)).
- Уровень 15: +40 Tailwind Max Movespeed — `special_bonus_unique_windranger_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L58)).
- Уровень 15: -15% Powershot Reduction — `special_bonus_unique_windranger_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L59)).
- Уровень 20: +0.75s Shackleshot Duration — `special_bonus_unique_windranger_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L60)).
- Уровень 20: -8% Focus Fire Damage Reduction — `special_bonus_unique_windranger_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L61)).
- Уровень 25: Powershot Executes Enemy Heroes Under 16% Max HP — `special_bonus_unique_windranger_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L62)).
- Уровень 25: Focus Fire Kills Advance Cooldown by 16s — `special_bonus_unique_windranger_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L63)).

## Способности и дополнительные действия

### Shackleshot
- ID: `windrunner_shackleshot` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1269)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 70 / 80 / 90 / 100; range: 800; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.75 / 2.25 / 2.75 / 3.25 (stun_duration); area=575 [shackle_distance]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Windranger#Shackleshot).
- Interrupt; Enemy/Area; base; —; area=575 [shackle_distance]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L412) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L408) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L399) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L400) |
| fail_stun_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L416) |
| stun_duration | 1.75 / 2.25 / 2.75 / 3.25 | Talent special_bonus_unique_windranger_6: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L420) |
| shackle_distance | 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L425) |
| arrow_speed | 1650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L429) |
| shackle_count | 1 | Facet special_bonus_facet_windrunner_tangled: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L433) |
| shackle_angle | 23 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L438) |

### Powershot
- ID: `windrunner_powershot` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1258)
- Режим: Point / Channelled; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12 / 11 / 10 / 9; mana: 90 / 100 / 110 / 120; range: 3000; cast point: 0; channel: 1.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 170 / 270 / 370 / 470 (powershot_damage); area=125 / 125 / 125 / 125 [arrow_width]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 22 / 28 / 34 / 40 (slow); duration=3 [slow_duration]; area=125 / 125 / 125 / 125 [arrow_width]; **verified**; AbilityDescription.
- Execute; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_windranger_7'} / 25; 16 (max_execute_threshold); area=125 / 125 / 125 / 125 [arrow_width]; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; duration=3.34 / 3.34 / 3.34 / 3.34 [vision_duration]; area=400 [vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Windranger#Powershot).
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 11 / 10 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L480) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L486) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L475) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L476) |
| AbilityChannelTime | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L481) |
| powershot_damage | 170 / 270 / 370 / 470 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L492) |
| slow | 22 / 28 / 34 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L497) |
| slow_duration | 3 | Talent special_bonus_unique_windranger_powershot_slow: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L501) |
| damage_reduction | 15 % | Talent special_bonus_unique_windranger_3: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L506) |
| arrow_width | 125 / 125 / 125 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L513) |
| arrow_range | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L518) |
| arrow_speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L523) |
| tree_width | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L524) |
| vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L529) |
| vision_duration | 3.34 / 3.34 / 3.34 / 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L535) |
| min_execute_threshold | 0 | Talent special_bonus_unique_windranger_7: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L537) |
| max_execute_threshold | 0 | Talent special_bonus_unique_windranger_7: Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L543) |

### Windrun
- ID: `windrunner_windrun` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1281)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 50; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 50 (movespeed_bonus_pct); duration=3 / 4 / 5 / 6 [AbilityDuration]; **contradicted**; AbilityDescription.
- Evasion; Caster/Single; base; 100 (evasion_pct_tooltip); duration=3 / 4 / 5 / 6 [AbilityDuration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L591) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L570) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L566) |
| movespeed_bonus_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L580) |
| evasion_pct_tooltip | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L581) |
| AbilityDuration | 3 / 4 / 5 / 6 | Talent special_bonus_unique_windranger_4: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L586) |

### Gale Force
- ID: `windrunner_gale_force` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1307)
- Режим: Point / VectorTargeting; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 25; mana: 125; range: 1200; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Knockback; Enemy/Area; base; —; duration=3 [duration]; area=900 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L361) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L365) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L357) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L356) |
| duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L371) |
| wind_strength | 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L372) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L373) |

### Focus Fire Cancel
- ID: `windrunner_focusfire_cancel` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1255)
- Режим: NoTarget / Toggle; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L710) |

### Focus Fire
- ID: `windrunner_focusfire` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1242)
- Режим: UnitTarget; цель: Enemy / Hero / Basic / Building; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 50 / 40 / 30; mana: 75 / 100 / 125; range: 600; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackWhileMoving; Caster/Single; base; —; duration=20 / 20 / 20 [AbilityDuration]; **untested**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 350 / 425 / 500 (bonus_attack_speed); duration=20 / 20 / 20 [AbilityDuration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; -18 (focusfire_damage_reduction); duration=20 / 20 / 20 [AbilityDuration]; **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 75 (focusfire_attack_effectiveness); duration=20 / 20 / 20 [AbilityDuration]; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- CooldownReset; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_windranger_2'} / 25; — (cooldown_reduction_per_kill); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 40 / 30 | Facet special_bonus_facet_windrunner_whirlwind: PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L638) |
| AbilityManaCost | 75 / 100 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L632) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L622) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L623) |
| AbilityDuration | 20 / 20 / 20 | Facet special_bonus_facet_windrunner_whirlwind: Replace 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L644) |
| bonus_attack_speed | 350 / 425 / 500 | Facet special_bonus_facet_windrunner_whirlwind: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L649) |
| focusfire_damage_reduction | -18 % | Talent special_bonus_unique_windranger_8: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L658) |
| focusfire_fire_on_the_move | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L667) |
| focusfire_attack_effectiveness | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L668) |
| process_procs | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L669) |
| cooldown_reduction_per_kill | — | Talent special_bonus_unique_windranger_2: Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L685) |
| unfocused_cancel_initial_cooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L695) |

### Tailwind
- ID: `windrunner_tailwind` | слот 7 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1316)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 35 (movespeed_bonus); duration=2.5 [duration]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 600 (max_movespeed); **verified**; AbilityDescription.
- AttackModifier; —/—; {'kind': 'Scepter'}; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| movespeed_bonus | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L761) |
| duration | 2.5 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L765) |
| max_movespeed | 600 | Talent special_bonus_unique_windranger_5: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L770) |
| applies_on_attack | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L775) |
| undispellable | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_windrunner.txt#L780) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
