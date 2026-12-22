# Witch Doctor

ID: 30 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=30), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Witch_Doctor). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Отскоки, лечение и отсроченное наказание за накопление урона.
- **Свобода применения и контригра:** Выбирать плотность Cask, момент Maledict и канал Ward; разойтись, прерывать.
- **Урок для кастомок:** Короткое окно накопления награждает координацию.

## Исходные параметры (Valve API)
- STR 20 + 2.1; AGI 13 + 1.4; INT 22 + 3.1.
- HP 600; mana 339; атака 48–58; броня 2.1666667; MR 25; MS 300; BAT 1.7; range 550. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: -25% Voodoo Restoration Mana Per Second — `special_bonus_unique_witch_doctor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L54)).
- Уровень 10: +175 Health — `special_bonus_hp_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L55)).
- Уровень 15: -3s Paralyzing Cask Cooldown — `special_bonus_unique_witch_doctor_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L56)).
- Уровень 15: +4s Maledict Duration — `special_bonus_unique_witch_doctor_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L57)).
- Уровень 20: Maledict bursts deal 75% damage in a 800 AoE  — `special_bonus_unique_witch_doctor_maledict_spread` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L58)).
- Уровень 20: +1% Target Max Health Voodoo Restoration Heal — `special_bonus_unique_witch_doctor_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L59)).
- Уровень 25: +6 Paralyzing Cask Bounces — `special_bonus_unique_witch_doctor_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L60)).
- Уровень 25: +35 Death Ward Damage — `special_bonus_unique_witch_doctor_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L61)).

## Способности и дополнительные действия

### Paralyzing Cask
- ID: `witch_doctor_paralyzing_cask` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1487)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 80 / 100 / 120 / 140; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 55 / 70 / 85 / 100 (base_damage); area=575 / 575 / 575 / 575 [bounce_range]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 (hero_duration); area=575 / 575 / 575 / 575 [bounce_range]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=575 / 575 / 575 / 575 [bounce_range]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | Talent special_bonus_unique_witch_doctor_6: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L379) |
| AbilityManaCost | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L369) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L357) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L358) |
| hero_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L384) |
| creep_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L385) |
| base_damage | 55 / 70 / 85 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L386) |
| bounce_range | 575 / 575 / 575 / 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L391) |
| bounces | 3 / 4 / 5 / 6 | Talent special_bonus_unique_witch_doctor_3: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L396) |
| speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L401) |
| bounce_delay | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L402) |
| bounce_bonus_damage | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L403) |
| creep_damage_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L408) |

### Voodoo Restoration
- ID: `witch_doctor_voodoo_restoration` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1497)
- Режим: NoTarget / Toggle / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0 / 0 / 0 / 0; mana: 25; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Ally/Area; base; 20 / 30 / 40 / 50 (heal); area=650 [radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_witch_doctor_2'} / 20; — (bonus_heal_percent); area=650 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L428) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L432) |
| mana_per_second | 9 / 12 / 15 / 18 | Talent special_bonus_unique_witch_doctor_4: Multiply 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L438) |
| tooltip_mana_per_second | — | Talent special_bonus_unique_witch_doctor_4: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L443) |
| radius | 650 | Facet special_bonus_facet_witch_doctor_voodoo_festeration: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L447) |
| heal | 20 / 30 / 40 / 50 | Facet special_bonus_facet_witch_doctor_voodoo_festeration: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L453) |
| heal_interval | 0.33 / 0.33 / 0.33 / 0.33 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L459) |
| does_heal_all_allies | 1 | Facet special_bonus_facet_witch_doctor_voodoo_festeration: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L460) |
| bonus_heal_percent | — | Talent special_bonus_unique_witch_doctor_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L475) |

### Maledict
- ID: `witch_doctor_maledict` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1507)
- Режим: Aoe / Point; цель: — / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 26 / 22 / 18; mana: 105 / 110 / 115 / 120; range: 600; cast point: 0.35 / 0.35 / 0.35 / 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 18 / 22 / 26 / 30 (AbilityDamage); duration=12 [AbilityDuration]; area=200 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 16 / 24 / 32 / 40 (bonus_damage); duration=12 [AbilityDuration]; area=200 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_witch_doctor_maledict_spread'} / 20; 16 / 24 / 32 / 40 (bonus_damage); duration=12 [AbilityDuration]; area=— [spread_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 26 / 22 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L505) |
| AbilityManaCost | 105 / 110 / 115 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L513) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L500) |
| AbilityCastPoint | 0.35 / 0.35 / 0.35 / 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L501) |
| AbilityDamage | 18 / 22 / 26 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L509) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L519) |
| bonus_damage | 16 / 24 / 32 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L524) |
| bonus_damage_threshold | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L528) |
| ticks | 3 | Talent special_bonus_unique_witch_doctor_7: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L529) |
| AbilityDuration | 12 | Talent special_bonus_unique_witch_doctor_7: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L534) |
| spread_pct | — | Talent special_bonus_unique_witch_doctor_maledict_spread: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L540) |
| spread_radius | — | Talent special_bonus_unique_witch_doctor_maledict_spread: Delta 800 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L545) |
| spread_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L550) |

### Voodoo Switcheroo
- ID: `witch_doctor_voodoo_switcheroo` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1527)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 50; mana: 200; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Banish; Caster/Single; base; 2.5 (duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Witch_Doctor#Voodoo_Switcheroo).
- TriggersAbility / witch_doctor_death_ward; Caster/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Witch_Doctor#Voodoo_Switcheroo).
- Disjoint; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Witch_Doctor#Voodoo_Switcheroo).
- AttackSpeed; Owned/Single; base; 45 (attack_speed_reduction); duration=2.5 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L655) |
| AbilityManaCost | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L660) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L651) |
| duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L664) |
| attack_speed_reduction | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L668) |

### Gris-Gris
- ID: `witch_doctor_gris_gris` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1532)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Bounty; Caster/Single; base; 100 (death_gold_lost_reduction_pct_tooltip); **untested**; AbilityDescription.
- GrantsItem; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| death_gold_lost_reduction_pct_tooltip | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L702) |
| gold_tick_interval_tooltip | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L703) |

### Death Ward
- ID: `witch_doctor_death_ward` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1515)
- Режим: Point / Channelled; цель: — / Hero; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 200 / 250 / 300; range: 500; cast point: 0.35 / 0.35 / 0.35; channel: 8.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Controllable; Caster/Single; base; —; duration=8 [AbilityChannelTime]; **verified**; AbilityDescription.
- Invulnerability; Owned/Single; base; —; duration=8 [AbilityChannelTime]; **untested**; AbilityDescription.
- Nuke / Pure; Enemy/Single; base; 60 / 90 / 120 (damage); duration=8 [AbilityChannelTime]; **contradicted**; AbilityDescription.
- Nuke / Pure; Enemy/Area; {'kind': 'Scepter'}; 60 / 90 / 120 (damage); duration=8 [AbilityChannelTime]; area=— [bounce_radius]; **untested**; AbilityDescription.
- Lifesteal; Caster/Single; {'kind': 'Scepter'}; — (scepter_lifesteal); **untested**; KeyNames.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L586) |
| AbilityManaCost | 200 / 250 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L591) |
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L579) |
| AbilityCastPoint | 0.35 / 0.35 / 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L580) |
| AbilityChannelTime | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L587) |
| damage | 60 / 90 / 120 | Talent special_bonus_unique_witch_doctor_5: Delta 35; Facet special_bonus_facet_witch_doctor_cleft_death: PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L597) |
| attack_range_tooltip | 600 / 625 / 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L604) |
| bonus_attack_range | 0 / 25 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L609) |
| bounce_radius | — | Scepter : Delta 575 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L614) |
| scepter_lifesteal | — | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L619) |
| bonus_accuracy | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L623) |
| initial_target_count | 1 | Facet special_bonus_facet_witch_doctor_cleft_death: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_witch_doctor.txt#L624) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
