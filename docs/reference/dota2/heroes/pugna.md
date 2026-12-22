# Pugna

ID: 45 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=45), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Pugna). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Эфирное состояние меняет допустимый тип урона, Ward наказывает применение заклинаний.
- **Свобода применения и контригра:** Выбирать защиту или магическое окно; разрушать Ward, учитывать расход маны.
- **Урок для кастомок:** Инструменты должны влиять на решения противника, не только его HP.

## Исходные параметры (Valve API)
- STR 19 + 2; AGI 16 + 1.5; INT 29 + 4.5.
- HP 580; mana 423; атака 50–57; броня 2.6666667; MR 25; MS 325; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Nuker, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: -1s Nether Blast Cooldown — `special_bonus_unique_pugna_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L52)).
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L53)).
- Уровень 15: +30% Decrepify Movement Speed To Allies — `special_bonus_unique_pugna_decrepify_ally_movespeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L54)).
- Уровень 15: -3s Life Drain Cooldown — `special_bonus_unique_pugna_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L55)).
- Уровень 20: +50 Life Drain Drain Per Second — `special_bonus_unique_pugna_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L56)).
- Уровень 20: +1.5s Decrepify Duration — `special_bonus_unique_pugna_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L57)).
- Уровень 25: +200 Nether Blast Damage — `special_bonus_unique_pugna_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L58)).
- Уровень 25: +1.9 Nether Ward Damage Per Mana — `special_bonus_unique_pugna_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L59)).

## Способности и дополнительные действия

### Nether Blast
- ID: `pugna_nether_blast` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4692)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 5; mana: 100 / 115 / 130 / 145; range: 600; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 95 / 170 / 245 / 320 (blast_damage); area=400 [radius]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; 65 (structure_damage_mod); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | Talent special_bonus_unique_pugna_4: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L447) |
| AbilityManaCost | 100 / 115 / 130 / 145 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L441) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L432) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L433) |
| structure_damage_mod | 65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L453) |
| delay | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L454) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L455) |
| blast_damage | 95 / 170 / 245 / 320 | Talent special_bonus_unique_pugna_2: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L460) |

### Decrepify
- ID: `pugna_decrepify` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4699)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 13 / 10 / 7; mana: 50 / 60 / 70 / 80; range: 550 / 600 / 650 / 700; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ethereal; Enemy/Single; base; —; duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- Ethereal; Ally/Single; base; —; duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -45 / -50 / -55 / -60 (bonus_movement_speed); duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_pugna_decrepify_ally_movespeed'} / 15; 30 (bonus_movement_speed_allies); duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; base; -16 / -24 / -32 / -40 (bonus_spell_damage_pct); duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- HealAmplification; Ally/Single; base; 10 / 15 / 20 / 25 (bonus_heal_amp_pct_allies); duration=3.5 [AbilityDuration]; **verified**; AbilityDescription.
- HealAmplification; Ally/Single; base; 10 / 15 / 20 / 25 (bonus_heal_amp_pct_allies); duration=3.5 [AbilityDuration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 13 / 10 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L490) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L494) |
| AbilityCastRange | 550 / 600 / 650 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L485) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L486) |
| bonus_heal_amp_pct_allies | 10 / 15 / 20 / 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L500) |
| bonus_movement_speed_allies | 0 | Talent special_bonus_unique_pugna_decrepify_ally_movespeed: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L501) |
| bonus_spell_damage_pct | -16 / -24 / -32 / -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L506) |
| bonus_movement_speed | -45 / -50 / -55 / -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L511) |
| AbilityDuration | 3.5 | Talent special_bonus_unique_pugna_5: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L512) |

### Nether Ward
- ID: `pugna_nether_ward` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4709)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 40; mana: 75 / 100 / 125 / 150; range: 175; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 50 / 70 / 90 / 110 (base_damage); area=1400 [radius]; **untested**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=21 / 24 / 27 / 30 [AbilityDuration]; **untested**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=21 / 24 / 27 / 30 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Pugna#Nether_Ward).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L540) |
| AbilityManaCost | 75 / 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L545) |
| AbilityCastRange | 175 | Shard : Replace 375 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L585) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L536) |
| AbilityDuration | 21 / 24 / 27 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L541) |
| radius | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L551) |
| base_damage | 50 / 70 / 90 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L556) |
| mana_multiplier | 1 / 1.2 / 1.4 / 1.6 | Talent special_bonus_unique_pugna_3: Delta 1.9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L557) |
| attacks_to_destroy | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L575) |
| nether_ward_gold_bounty | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L590) |
| self_restoration_range | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L591) |

### Oblivion Savant
- ID: `pugna_oblivion_savant` | слот 4 | innate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4730)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SpellAmplification; Caster/Single; base; 1.5 (tower_scale); **untested**; AbilityDescription.
- ActsWhileChannelling; —/—; base; —; **untested**; AbilityDescription.
- NeedsKind; Caster/Single; {'kind': 'Scepter'}; — (AbilityCharges); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCharges | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L691) |
| AbilityChargeRestoreTime | — | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L696) |
| tower_scale | 1.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L685) |
| recast_min_cooldown | — | Scepter : Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L701) |

### Life Drain
- ID: `pugna_life_drain` | слот 5 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4724)
- Режим: UnitTarget / Channelled; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 7; mana: 100 / 150 / 200; range: 700; cast point: 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 150 / 250 / 350 (life_drain); duration=10 [AbilityDuration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 150 / 250 / 350 (life_drain); duration=10 [AbilityDuration]; **verified**; AbilityDescription.
- HealthCost / Magical; Caster/Single; base; 150 / 250 / 350 (life_drain); duration=10 [AbilityDuration]; **contradicted**; AbilityDescription.
- HealthRegen; Ally/Single; base; 150 / 250 / 350 (life_drain); duration=10 [AbilityDuration]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=10 [AbilityDuration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Pugna#Life_Drain).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Shard'}; 150 / 250 / 350 (life_drain); duration=10 [AbilityDuration]; area=700 [AbilityCastRange]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 7 | Talent special_bonus_unique_pugna_6: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L665) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L631) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L620) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L621) |
| AbilityDuration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L626) |
| life_drain | 150 / 250 / 350 | Talent special_bonus_unique_pugna_1: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L641) |
| tick_rate | 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L654) |
| drain_buffer | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L655) |
| shard_damage_pct_from_ward | — % | Shard : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_pugna.txt#L656) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
