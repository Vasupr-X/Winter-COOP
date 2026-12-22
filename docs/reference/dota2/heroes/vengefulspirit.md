# Vengeful Spirit

ID: 20 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=20), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Vengeful_Spirit). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Обмен позициями превращает спасение и нападение в один инструмент.
- **Свобода применения и контригра:** Рисковать собственным телом ради союзника или захвата; учитывать обе позиции.
- **Урок для кастомок:** Взаимный перенос делает поддержку активной и рискованной.

## Исходные параметры (Valve API)
- STR 21 + 2.6; AGI 23 + 2.8; INT 19 + 1.5.
- HP 620; mana 303; атака 51–57; броня 3.8333335; MR 25; MS 300; BAT 1.5; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Initiator, Disabler, Nuker, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +150 Nether Swap Enemy Damage — `special_bonus_unique_vengeful_spirit_swap_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L56)).
- Уровень 10: +100 Magic Missile Cast Range — `special_bonus_unique_vengeful_spirit_missile_castrange` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L57)).
- Уровень 15: -3 Wave of Terror Armor — `special_bonus_unique_vengeful_spirit_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L58)).
- Уровень 15: +0.3s Magic Missile Stun Duration — `special_bonus_unique_vengeful_spirit_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L59)).
- Уровень 20: Wave Of Terror Steals 25% Of Reduced Damage And Armor — `special_bonus_unique_vengeful_spirit_wave_of_terror_steal` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L60)).
- Уровень 20: -2s Magic Missile Cooldown — `special_bonus_unique_vengeful_spirit_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L61)).
- Уровень 25: +16% Vengeance Aura Base Damage Bonus — `special_bonus_unique_vengeful_spirit_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L62)).
- Уровень 25: -18s Nether Swap Cooldown — `special_bonus_unique_vengeful_spirit_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L63)).

## Способности и дополнительные действия

### Magic Missile
- ID: `vengefulspirit_magic_missile` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1418)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 90 / 95 / 100 / 105; range: 650; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 180 / 260 / 340 (magic_missile_damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1.2 / 1.4 / 1.6 / 1.8 (magic_missile_stun); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Shard'}; 100 / 180 / 260 / 340 (magic_missile_damage); **contradicted**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Shard'}; 1.2 / 1.4 / 1.6 / 1.8 (magic_missile_stun); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | Talent special_bonus_unique_vengeful_spirit_5: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L369) |
| AbilityManaCost | 90 / 95 / 100 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L341) |
| AbilityCastRange | 650 | Talent special_bonus_unique_vengeful_spirit_missile_castrange: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L358) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L337) |
| magic_missile_speed | 1350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L347) |
| magic_missile_stun | 1.2 / 1.4 / 1.6 / 1.8 | Talent special_bonus_unique_vengeful_spirit_1: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L348) |
| magic_missile_damage | 100 / 180 / 260 / 340 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L353) |
| bounce_range_pct | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L363) |

### Wave of Terror
- ID: `vengefulspirit_wave_of_terror` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1425)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 50; range: 1400; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 80 / 100 / 120 (damage); area=325 [wave_width]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Area; base; 10 / 15 / 20 / 25 (attack_reduction); duration=8 [AbilityDuration]; area=325 [wave_width]; **verified**; AbilityDescription.
- Armor; Enemy/Area; base; -3 / -4 / -5 / -6 (armor_reduction); duration=8 [AbilityDuration]; area=325 [wave_width]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=4 [vision_duration]; area=350 [vision_aoe]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_vengeful_spirit_wave_of_terror_steal'} / 20; 10 / 15 / 20 / 25 (attack_reduction); duration=8 [AbilityDuration]; **contradicted**; AbilityDescription.
- Armor; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_vengeful_spirit_wave_of_terror_steal'} / 20; —; duration=8 [AbilityDuration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L474) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L479) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L469) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L470) |
| AbilityDuration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L475) |
| damage | 60 / 80 / 100 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L485) |
| wave_speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L486) |
| wave_width | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L487) |
| armor_reduction | -3 / -4 / -5 / -6 | Talent special_bonus_unique_vengeful_spirit_4: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L492) |
| attack_reduction | 10 / 15 / 20 / 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L497) |
| vision_aoe | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L501) |
| vision_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L506) |
| steal_pct | 0 | Talent special_bonus_unique_vengeful_spirit_wave_of_terror_steal: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L507) |

### Vengeance Aura
- ID: `vengefulspirit_command_aura` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1434)
- Режим: Passive / Aura; цель: Friendly / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 1200; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Ally/Area; base; 10 / 15 / 20 / 25 (bonus_base_damage); area=1200 [aura_radius]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 10 / 15 / 20 / 25 (bonus_base_damage); **contradicted**; AbilityDescription.
- Illusion / Controllable; Caster/Single; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; {'kind': 'Scepter'}; — (scepter_illusion_effectiveness); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L444) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L392) |
| bonus_base_damage | 10 / 15 / 20 / 25 % | Talent special_bonus_unique_vengeful_spirit_2: Delta 16 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L398) |
| self_multiplier | 25 % | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L407) |
| aura_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L412) |
| scepter_illusion_damage_out_pct | — | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L417) |
| scepter_illusion_effectiveness | — % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L421) |
| scepter_illusion_damage_in_pct | — % | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L425) |

### Retribution
- ID: `vengefulspirit_retribution` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1463)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Enemy/Single; base; 20 (bonus_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L604) |

### Nether Swap
- ID: `vengefulspirit_nether_swap` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1448)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 46 / 38 / 30; mana: 100 / 150 / 200; range: 850 / 975 / 1100; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blink; Caster/Single; base; 850 / 975 / 1100 (AbilityCastRange); **verified**; AbilityDescription.
- Reposition; Enemy/Single; base; —; **verified**; AbilityDescription.
- Reposition; Ally/Single; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 150 / 300 / 450 (damage); **verified**; AbilityDescription.
- Barrier / All; Caster/Single; base; 150 / 300 / 450 (damage); duration=10 [damage_reduction_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Vengeful_Spirit#Nether_Swap).
- Barrier / All; Ally/Single; base; 150 / 300 / 450 (damage); duration=10 [damage_reduction_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Vengeful_Spirit#Nether_Swap).
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Vengeful_Spirit#Nether_Swap).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 46 / 38 / 30 | Talent special_bonus_unique_vengeful_spirit_9: Delta -18 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L563) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L542) |
| AbilityCastRange | 850 / 975 / 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L536) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L537) |
| damage_reduction_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L553) |
| damage | 150 / 300 / 450 | Talent special_bonus_unique_vengeful_spirit_swap_damage: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_vengefulspirit.txt#L558) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
