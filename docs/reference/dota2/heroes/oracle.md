# Oracle

ID: 111 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=111), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Oracle). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Один эффект может быть полезным и вредным в зависимости от последовательности и адресата.
- **Свобода применения и контригра:** Различать магическую защиту, disarm и отложенное здоровье; учитывать окна.
- **Урок для кастомок:** Способности с двойным назначением — сильная модель системного саппорта.

## Исходные параметры (Valve API)
- STR 20 + 2.2; AGI 15 + 1.7; INT 26 + 3.6.
- HP 600; mana 387; атака 39–45; броня 3.5; MR 25; MS 295; BAT 1.7; range 625. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +0.5s Fortune's End Duration — `special_bonus_unique_oracle_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L54)).
- Уровень 10: +8 Armor False Promise — `special_bonus_unique_oracle_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L55)).
- Уровень 15: +100 Fortune's End Radius — `special_bonus_unique_oracle_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L56)).
- Уровень 15: +25% Purifying Flames Enemy Damage — `special_bonus_unique_oracle_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L57)).
- Уровень 20: -20s False Promise Cooldown — `special_bonus_unique_oracle_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L58)).
- Уровень 20: -1s Purifying Flames Cooldown — `special_bonus_unique_oracle_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L59)).
- Уровень 25: Fortune's End constantly Dispels — `special_bonus_unique_oracle_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L60)).
- Уровень 25: +1.5s False Promise Duration — `special_bonus_unique_oracle` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L61)).

## Способности и дополнительные действия

### Fortune's End
- ID: `oracle_fortunes_end` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10391)
- Режим: UnitTarget / Aoe / Channelled / DontCancelChannel; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18 / 14 / 10 / 6; mana: 80; range: 850; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (damage); area=350 [radius]; **verified**; AbilityDescription.
- Root; Enemy/Area; base; 2.75 (maximum_purge_duration); area=350 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=2.75 [maximum_purge_duration]; area=350 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Oracle#Fortune's_End).
- Dispel / Basic; Enemy/Area; base; —; area=350 [radius]; **verified**; AbilityDescription.
- Dispel / Basic; Ally/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Oracle#Fortune's_End).
- Dispel / Basic; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_oracle_7'} / 25; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Oracle#Fortune's_End).
- Interrupt; Enemy/Area; base; —; area=350 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 14 / 10 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L447) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L451) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L442) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L443) |
| channel_time | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L457) |
| damage | 100 / 160 / 220 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L461) |
| bolt_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L465) |
| minimum_purge_duration | 0.75 | Talent special_bonus_unique_oracle_2: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L466) |
| maximum_purge_duration | 2.75 | Talent special_bonus_unique_oracle_2: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L471) |
| radius | 350 | Talent special_bonus_unique_oracle_3: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L476) |
| purge_constantly | — | Talent special_bonus_unique_oracle_7: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L490) |

### Fate's Edict
- ID: `oracle_fates_edict` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10400)
- Режим: UnitTarget; цель: FriendlyAndEnemy / Hero / Basic; тип урона: —; immunity: AlliesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 70; range: 700; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Disarm; Enemy/Single; base; 3.5 / 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- Disarm; Ally/Single; base; 3.5 / 4 / 4.5 / 5 (duration); **verified**; AbilityDescription.
- MagicResistance; Enemy/Single; base; 100 (magic_damage_resistance_pct_tooltip); duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- MagicResistance; Ally/Single; base; 100 (magic_damage_resistance_pct_tooltip); duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L521) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L525) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L516) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L517) |
| duration | 3.5 / 4 / 4.5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L529) |
| magic_damage_resistance_pct_tooltip | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L533) |

### Purifying Flames
- ID: `oracle_purifying_flames` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10404)
- Режим: UnitTarget; цель: FriendlyAndEnemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 2.5; mana: 60 / 65 / 70 / 75; range: 850; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 90 / 180 / 270 / 360 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Ally/Single; base; 90 / 180 / 270 / 360 (damage); **verified**; AbilityDescription.
- HealthRegen; Enemy/Single; base; 15 / 25 / 35 / 45 (heal_per_second); duration=10 [duration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; base; 15 / 25 / 35 / 45 (heal_per_second); duration=10 [duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_oracle_8'} / 15; 90 / 180 / 270 / 360 (damage); **verified**; ClientTest.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 2.5 | Talent special_bonus_unique_oracle_5: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L580) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L564) |
| AbilityCastRange | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L559) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L560) |
| damage | 90 / 180 / 270 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L570) |
| heal_per_second | 15 / 25 / 35 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L571) |
| total_heal_tooltip | 150 / 250 / 350 / 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L572) |
| duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L573) |
| tick_rate | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L574) |
| damage_modifier | 1 | Talent special_bonus_unique_oracle_8: Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L575) |

### Rain of Destiny
- ID: `oracle_rain_of_destiny` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10434)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 40; mana: 150; range: 650; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 30 (damage); duration=10 [duration]; area=650 [radius]; **verified**; AbilityDescription.
- HealReduction; Enemy/Area; base; 15 (heal_amp); duration=10 [duration]; area=650 [radius]; **verified**; AbilityDescription.
- HealAmplification; Ally/Area; base; 15 (heal_amp); duration=10 [duration]; area=650 [radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; base; 30 (damage); duration=10 [duration]; area=650 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Oracle#Rain_of_Destiny).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L673) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L677) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L669) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L668) |
| radius | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L683) |
| duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L688) |
| damage | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L689) |
| tick_rate | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L694) |
| heal_amp | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L695) |

### Diviner's Deck
- ID: `oracle_diviners_deck` | слот 5 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10449)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SpellAmplification; Caster/Single; {'kind': 'Scepter'}; 40 (spell_amplification); duration=90 [duration]; **verified**; AbilityDescription.
- Bounty; Caster/Single; {'kind': 'Scepter'}; 100 (gold_bonus_pct); duration=90 [duration]; **untested**; AbilityDescription.
- Intelligence; Caster/Single; {'kind': 'Scepter'}; 150 (int_bonus_pct); duration=90 [duration]; **verified**; AbilityDescription.
- HealAmplification; Caster/Single; {'kind': 'Scepter'}; 40 (heal_amplification); duration=90 [duration]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; {'kind': 'Scepter'}; 400 (barrier_amount); duration=90 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| enabled | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L730) |
| duration | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L736) |
| spell_amplification | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L737) |
| gold_bonus_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L738) |
| int_bonus_pct | 150 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L739) |
| heal_amplification | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L740) |
| barrier_amount | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L741) |
| barrier_restore_time | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L742) |

### False Promise
- ID: `oracle_false_promise` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10413)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 110 / 85 / 60; mana: 125 / 175 / 225; range: 800 / 850 / 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Ally/Single; base; —; **verified**; AbilityDescription.
- DeathPrevention; Ally/Single; base; —; duration=7 / 8.5 / 10 [duration]; **verified**; AbilityDescription.
- HealAmplification; Ally/Single; base; 100 (heal_amp_pct); duration=7 / 8.5 / 10 [duration]; **contradicted**; AbilityDescription.
- Armor; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_oracle_9'} / 10; — (bonus_armor); duration=7 / 8.5 / 10 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 85 / 60 | Talent special_bonus_unique_oracle_6: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L637) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L621) |
| AbilityCastRange | 800 / 850 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L612) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L613) |
| duration | 7 / 8.5 / 10 | Talent special_bonus_unique_oracle: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L627) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L632) |
| bonus_armor | — | Talent special_bonus_unique_oracle_9: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L642) |
| heal_amp_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_oracle.txt#L646) |

### Prognosticate
- ID: `oracle_prognosticate` | слот 7 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10444)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
