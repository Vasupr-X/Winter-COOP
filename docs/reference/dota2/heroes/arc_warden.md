# Arc Warden

ID: 113 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=113), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Arc_Warden). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Два управляемых экземпляра с независимым применением инструментов; пространственный контроль поля и изоляция.
- **Свобода применения и контригра:** Фарм или совместный бой; давить на настоящего героя, учитывать время и расположение двойника.
- **Урок для кастомок:** Дублирование предметов требует аудита каждого активного эффекта и рекурсии.

## Исходные параметры (Valve API)
- STR 20 + 2.2; AGI 22 + 2.7; INT 24 + 2.6.
- HP 600; mana 363; атака 23–29; броня 3.6666667; MR 25; MS 300; BAT 1.7; range 625. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +200 Flux Cast Range — `special_bonus_unique_arc_warden_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L48)).
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L49)).
- Уровень 15: +20% Flux Slow — `special_bonus_unique_arc_warden_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L50)).
- Уровень 15: +25 Magnetic Field Attack Speed — `special_bonus_unique_arc_warden_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L51)).
- Уровень 20: +30s Spark Wraith Duration — `special_bonus_unique_arc_warden_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L52)).
- Уровень 20: +7 All Attributes — `special_bonus_all_stats_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L53)).
- Уровень 25: -4s Magnetic Field Cooldown — `special_bonus_unique_arc_warden_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L54)).
- Уровень 25: +240 Spark Wraith Damage — `special_bonus_unique_arc_warden` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L55)).

## Способности и дополнительные действия

### Flux
- ID: `arc_warden_flux` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10717)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16; mana: 75; range: 625 / 700 / 775 / 850; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 15 / 30 / 45 / 60 (damage_per_second); duration=6 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 20 / 25 / 30 / 35 (move_speed_slow_pct); duration=6 [duration]; **verified**; AbilityDescription.
- Silence; Enemy/Single; {'kind': 'Scepter'}; 8 (duration); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Arc_Warden#Flux).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L339) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L343) |
| AbilityCastRange | 625 / 700 / 775 / 850 | Talent special_bonus_unique_arc_warden_5: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L366) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L335) |
| duration | 6 | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L349) |
| search_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L354) |
| think_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L355) |
| damage_per_second | 15 / 30 / 45 / 60 | Scepter : Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L356) |
| move_speed_slow_pct | 20 / 25 / 30 / 35 % | Talent special_bonus_unique_arc_warden_4: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L361) |
| applies_silence | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L371) |

### Magnetic Field
- ID: `arc_warden_magnetic_field` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10727)
- Режим: Point / Aoe / CanSelfCast; цель: — / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 19 / 18 / 17; mana: 60 / 70 / 80 / 90; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Ally/Area; base; 30 / 60 / 90 / 120 (attack_speed_bonus); duration=4 / 5 / 6 / 7 [duration]; area=300 [radius]; **verified**; AbilityDescription.
- Evasion; Ally/Area; base; 100 (evasion_chance); duration=4 / 5 / 6 / 7 [duration]; area=300 [radius]; **contradicted**; AbilityDescription.
- RuneControl; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 19 / 18 / 17 | Talent special_bonus_unique_arc_warden_9: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L434) |
| AbilityManaCost | 60 / 70 / 80 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L402) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L406) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L396) |
| radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L412) |
| duration | 4 / 5 / 6 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L421) |
| attack_speed_bonus | 30 / 60 / 90 / 120 | Talent special_bonus_unique_arc_warden_3: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L425) |
| evasion_chance | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L430) |
| rune_pull_strength | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L444) |
| rune_pull_max_speed_as_multiplier_of_pull_strength | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L448) |
| rune_pull_falloff_multiplier | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L452) |
| rune_pull_radius | 800 / 1200 / 1600 / 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L456) |
| rune_activate_radius_buffer | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L460) |

### Spark Wraith
- ID: `arc_warden_spark_wraith` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10740)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 4 / 4 / 4 / 4; mana: 80; range: 2000; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 100 / 170 / 240 / 310 (spark_damage_base); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (move_speed_slow_pct); duration=0.7 / 0.8 / 0.9 / 1 [ministun_duration]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=300 [wraith_vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Arc_Warden#Spark_Wraith).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4 / 4 / 4 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L487) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L491) |
| AbilityCastRange | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L480) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L481) |
| radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L497) |
| duration | 16 | Talent special_bonus_unique_arc_warden_7: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L502) |
| move_speed_slow_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L507) |
| base_activation_delay | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L509) |
| spark_damage_base | 100 / 170 / 240 / 310 | Talent special_bonus_unique_arc_warden: Delta 240 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L514) |
| wraith_speed_base | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L521) |
| ministun_duration | 0.7 / 0.8 / 0.9 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L526) |
| think_interval | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L531) |
| wraith_vision_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L532) |
| wraith_vision_duration | 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L537) |
| maximum_targets | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L539) |

### Runic Infusion
- ID: `arc_warden_runic_infusion` | слот 4 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10774)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AllAttributes; Caster/Single; base; 1.5 (all_attribute_bonus_per_stack); **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| water_bounty_rune_duration_pct | 67 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L688) |
| bonus_stacks_per_rune_pickup | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L689) |
| all_attribute_bonus_per_stack | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L693) |

### Tempest Double
- ID: `arc_warden_tempest_double` | слот 5 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10753)
- Режим: Point; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 60 / 55 / 50; mana: 0; range: 700; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=18 / 21 / 24 [duration]; **verified**; AbilityDescription.
- Bounty; Enemy/Single; base; 100 (bounty_gold); **untested**; [Liquipedia](https://liquipedia.net/dota2/Arc_Warden#Tempest_Double).
- MoveSpeed; Owned/Single; base; 35 (max_slow); duration=18 / 21 / 24 [duration]; **untested**; AbilityDescription.
- Blind; Owned/Single; base; 35 (max_blind_chance); duration=18 / 21 / 24 [duration]; **untested**; AbilityDescription.
- Invisibility; Owned/Single; {'kind': 'Shard'}; —; duration=12 [rune_duration]; **contradicted**; AbilityDescription.
- Haste; Owned/Single; {'kind': 'Shard'}; —; duration=12 [rune_duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 / 55 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L589) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L585) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L573) |
| bounty_gold | 100 | HeroLevel : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L594) |
| bounty_xp | 100 | HeroLevel : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L600) |
| duration | 18 / 21 / 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L606) |
| max_blind_chance | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L607) |
| max_slow | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L608) |
| has_debuff | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L609) |
| rune_duration | 0 | Shard : Replace 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L614) |
| invis_rune | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L620) |
| arcane_rune | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L626) |
| haste_rune | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_arc_warden.txt#L632) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
