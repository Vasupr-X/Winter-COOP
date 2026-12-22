# Clockwerk

ID: 51 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=51), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Clockwerk). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Клетка, разведка и дальний вход превращают изоляцию цели в тактическую задачу.
- **Свобода применения и контригра:** Отрезать противника или спасти союзника; разрушать/обходить Cogs с учётом правил.
- **Урок для кастомок:** Препятствие должно допускать манипуляции обеих сторон.

## Исходные параметры (Valve API)
- STR 26 + 3.2; AGI 13 + 2.3; INT 18 + 1.7.
- HP 720; mana 291; атака 50–52; броня 3.1666667; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +2.5s Battery Assault Duration — `special_bonus_unique_clockwerk_battery_assault_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L54)).
- Уровень 10: +75 Hookshot Damage — `special_bonus_unique_clockwerk_hookshot_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L55)).
- Уровень 15: -8s Hookshot Cooldown — `special_bonus_unique_clockwerk_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L56)).
- Уровень 15: +25 Battery Assault Damage — `special_bonus_unique_clockwerk_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L57)).
- Уровень 20: Rocket Flare True Sight — `special_bonus_unique_clockwerk_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L58)).
- Уровень 20: +80 Power Cogs Mana Burn — `special_bonus_unique_clockwerk_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L59)).
- Уровень 25: 3 Rocket Flare Charges — `special_bonus_unique_clockwerk_rocket_flare_charges` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L60)).
- Уровень 25: -0.25s Battery Assault Interval — `special_bonus_unique_clockwerk` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L61)).

## Способности и дополнительные действия

### Battery Assault
- ID: `rattletrap_battery_assault` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3478)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 24 / 22 / 20 / 18; mana: 70 / 75 / 80 / 85; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 20 / 45 / 70 / 95 (damage); duration=10.5 [duration]; area=275 / 275 / 275 / 275 [radius]; **verified**; AbilityDescription.
- Stun / Mini; Enemy/Area; base; —; area=275 / 275 / 275 / 275 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=275 / 275 / 275 / 275 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 22 / 20 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L407) |
| AbilityManaCost | 70 / 75 / 80 / 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L411) |
| radius | 275 / 275 / 275 / 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L425) |
| overclocking_radius | 330 / 330 / 330 / 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L430) |
| duration | 10.5 | Talent special_bonus_unique_clockwerk_battery_assault_duration: Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L435) |
| interval | 0.7 / 0.7 / 0.7 / 0.7 | Talent special_bonus_unique_clockwerk: Delta -0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L442) |
| damage | 20 / 45 / 70 / 95 | Talent special_bonus_unique_clockwerk_3: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L447) |
| creep_damage_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L452) |

### Power Cogs
- ID: `rattletrap_power_cogs` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3487)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 19 / 17 / 15; mana: 90; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Wall; —/Area; base; —; duration=5 / 6 / 7 / 8 [duration]; area=215 [cogs_radius]; **untested**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=5 / 6 / 7 / 8 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Clockwerk#Power_Cogs).
- Knockback; Enemy/Single; base; 300 (push_length); duration=0.7 [push_duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 55 / 110 / 165 / 220 (damage); **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 50 (mana_burn_as_damage_pct); **untested**; AbilityDescription.
- ManaBurn; Enemy/Single; base; 40 / 75 / 110 / 145 (mana_burn); **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Clockwerk#Power_Cogs).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Forced_Movement#Fully_Disabling_Forced_Movement).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 19 / 17 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L514) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L479) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L471) |
| duration | 5 / 6 / 7 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L485) |
| damage | 55 / 110 / 165 / 220 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L486) |
| mana_burn | 40 / 75 / 110 / 145 | Talent special_bonus_unique_clockwerk_2: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L491) |
| mana_burn_as_damage_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L496) |
| attacks_to_destroy | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L501) |
| push_length | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L506) |
| push_duration | 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L507) |
| cogs_radius | 215 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L508) |
| trigger_distance | 185 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L509) |
| inside_cogs_distance_reduction | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L510) |
| extra_pull_buffer | -10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L512) |
| projectile_distance | 850 / 900 / 950 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L520) |
| projectile_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L521) |
| push_duration_overclock | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L528) |
| cogs_radius_overclock | 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L529) |
| trigger_distance_overclock | 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L530) |

### Rocket Flare
- ID: `rattletrap_rocket_flare` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3497)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 35 / 40 / 45 / 50; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 120 / 160 / 200 (damage); area=600 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (slow_pct); duration=0.4 [slow_duration]; area=600 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=6 [duration]; area=600 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=1 [projectile_vision_duration]; area=250 [projectile_vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Clockwerk#Rocket_Flare).
- TrueSight; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_clockwerk_4'} / 20; —; area=600 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L599) |
| AbilityManaCost | 35 / 40 / 45 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L562) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L552) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L551) |
| AbilityCharges | 0 | Talent special_bonus_unique_clockwerk_rocket_flare_charges: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L604) |
| AbilityChargeRestoreTime | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L610) |
| radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L572) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L577) |
| speed | 2250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L578) |
| damage | 80 / 120 / 160 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L579) |
| slow_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L585) |
| slow_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L586) |
| projectile_vision_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L592) |
| projectile_vision_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L593) |
| projectile_vision_tick_rate | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L594) |
| true_sight | — | Talent special_bonus_unique_clockwerk_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L595) |

### Overclocking
- ID: `rattletrap_overclocking` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3515)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 45; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Caster/Single; base; 25 (bonus_armor_pct); duration=18 [buff_duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; —; duration=3 [debuff_duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; —; duration=3 [debuff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L355) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L359) |
| buff_duration | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L365) |
| debuff_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L368) |
| bonus_armor_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L369) |
| battery_assault_radius | 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L370) |
| cogs_radius | 330 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L371) |
| hookshot_radius_bonus_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L374) |
| hookshot_duration_bonus_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L375) |
| rocket_flare_interval | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L376) |
| rocket_flare_offset_pct | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L377) |
| rocket_flare_rockets | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L378) |
| rocket_flare_duration_pct | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L380) |
| rocket_flare_damage_pct | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L381) |
| jetpack_bonus_speed | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L383) |
| jetpack_turn_rate | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L384) |

### Jetpack
- ID: `rattletrap_jetpack` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3538)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 16; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 20 (bonus_speed); duration=6 [duration]; **verified**; AbilityDescription.
- Flying; Caster/Single; base; —; duration=6 [duration]; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; 6 (duration); **verified**; AbilityDescription.
- TurnRate; Caster/Single; base; 75 (turn_rate); duration=6 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L264) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L268) |
| bonus_speed | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L271) |
| turn_rate | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L275) |
| height | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L279) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L283) |

### Hookshot
- ID: `rattletrap_hookshot` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3504)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 60 / 45 / 30; mana: 100 / 125 / 150; range: 2000 / 2500 / 3000; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 2000 / 2500 / 3000 (AbilityCastRange); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 75 / 175 / 275 (damage); area=175 [stun_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 / 1.4 / 1.6 (duration); area=175 [stun_radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Clockwerk#Hookshot).
- Interrupt; Enemy/Area; base; —; area=175 [stun_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 / 45 / 30 | Talent special_bonus_unique_clockwerk_5: Delta -8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L692) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L654) |
| AbilityCastRange | 2000 / 2500 / 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L645) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L644) |
| latch_radius | 125 / 125 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L660) |
| stun_radius | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L661) |
| radius_ally | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L666) |
| duration | 1.2 / 1.4 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L684) |
| speed | 4000 / 5000 / 6000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L685) |
| damage | 75 / 175 / 275 | Talent special_bonus_unique_clockwerk_hookshot_damage: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L686) |

### Armor Power
- ID: `rattletrap_armor_power` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3572)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Caster/Single; base; 0.55845 (damage_per_armor); **contradicted**; AbilityDescription.
- Armor; Caster/Single; base; 4 (armor_per_chainmail); **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_per_armor | 0.55845 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L716) |
| can_consume_chainmail | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L723) |
| armor_per_chainmail | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L728) |
| model_scale_per_chainmail | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L733) |
| model_scale_maximum | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L738) |
| health_bar_offset_per_stack | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L743) |

### Jetpack Toggle
- ID: `rattletrap_jetpack_toggle` | слот 8 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3534)
- Режим: NoTarget / Toggle / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L308) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_rattletrap.txt#L303) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
