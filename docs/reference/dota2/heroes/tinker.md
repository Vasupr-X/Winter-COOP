# Tinker

ID: 34 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=34), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Tinker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Переиспользование действий и мобильность формируют темп, а не один большой удар.
- **Свобода применения и контригра:** Выбирать позицию и последовательность циклов; ловить в уязвимых окнах.
- **Урок для кастомок:** Сбросы требуют явных исключений, иначе универсальные предметы порождают рекурсию.

## Исходные параметры (Valve API)
- STR 20 + 2.3; AGI 17 + 1.4; INT 30 + 3.3.
- HP 600; mana 435; атака 52–58; броня 4.8333335; MR 25; MS 305; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: +1s March of the Machines Duration — `special_bonus_unique_tinker_march_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L44)).
- Уровень 10: +10% Manacost/Manaloss Reduction — `special_bonus_mana_reduction_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L45)).
- Уровень 15: +100 Deploy Turrets Tinker Knockback — `special_bonus_unique_tinker_deploy_turrets_knockback` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L46)).
- Уровень 15: +50 Laser Damage — `special_bonus_unique_tinker` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L47)).
- Уровень 20: +45 Deploy Turrets Missile Damage — `special_bonus_unique_tinker_deploy_turrets_missile_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L48)).
- Уровень 20: -0.5s Keen Conveyance Channel Time — `special_bonus_unique_tinker_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L49)).
- Уровень 25: 300 AoE Laser — `special_bonus_unique_tinker_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L50)).
- Уровень 25: -0.25s Time to Rearm — `special_bonus_unique_tinker_rearm_channel_time` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L51)).

## Способности и дополнительные действия

### Laser
- ID: `tinker_laser` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4007)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 19 / 18 / 17 / 16; mana: 95 / 105 / 115 / 125; range: 600; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 75 / 150 / 225 / 300 (laser_damage); **verified**; AbilityDescription.
- Blind; Enemy/Single; base; 100 (miss_rate); duration=3 / 3.5 / 4 / 4.5 [duration]; **verified**; AbilityDescription.
- Nuke / Pure; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_tinker_4'} / 25; 75 / 150 / 225 / 300 (laser_damage); area=300 [radius_explosion]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Laser).
- Blind; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_tinker_4'} / 25; 100 (miss_rate); duration=3 / 3.5 / 4 / 4.5 [duration]; area=300 [radius_explosion]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Laser).
- MaxHealth; Enemy/Single; {'kind': 'Scepter'}; — (scepter_reduction_pct); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 / 18 / 17 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L460) |
| AbilityManaCost | 95 / 105 / 115 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L465) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L455) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L456) |
| miss_rate | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L475) |
| duration | 3 / 3.5 / 4 / 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L476) |
| laser_damage | 75 / 150 / 225 / 300 | Talent special_bonus_unique_tinker: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L480) |
| radius_explosion | 0 | Talent special_bonus_unique_tinker_4: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L485) |
| splash_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L491) |
| scepter_reduction_pct | — % | Scepter : Delta 9 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L496) |

### March of the Machines
- ID: `tinker_march_of_the_machines` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4022)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 35 / 33 / 31 / 29; mana: 100 / 120 / 140 / 160; range: 300; cast point: 0.53; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 13 / 22 / 31 / 40 (damage); duration=6 [duration]; area=900 [radius]; **verified**; AbilityDescription.
- HealthRegen; Ally/Area; {'kind': 'Scepter'}; — (heal_per_second); duration=— [heal_duration]; area=900 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 35 / 33 / 31 / 29 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L647) |
| AbilityManaCost | 100 / 120 / 140 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L655) |
| AbilityCastRange | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L642) |
| AbilityCastPoint | 0.53 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L643) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L661) |
| collision_radius | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L666) |
| splash_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L667) |
| duration | 6 | Talent special_bonus_unique_tinker_march_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L668) |
| speed | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L673) |
| machines_per_sec | 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L674) |
| distance | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L675) |
| damage | 13 / 22 / 31 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L676) |
| heal_per_second | — | Scepter : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L678) |
| heal_duration | — | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L683) |

### Deploy Turrets
- ID: `tinker_deploy_turrets` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4077)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 24 / 22 / 20 / 18; mana: 100 / 120 / 140 / 160; range: 600; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 40 / 80 / 120 / 160 (drop_damage); area=250 [drop_aoe_radius]; **contradicted**; AbilityDescription.
- Knockback; Enemy/Area; base; 100 (drop_knockback_distance); duration=0.1 [drop_knockback_duration]; area=250 [drop_aoe_radius]; **verified**; AbilityDescription.
- Knockback; Caster/Single; base; 400 (drop_knockback_distance_tinker); duration=0.3 [drop_knockback_duration_tinker]; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; 3 (turrets_per_drop); duration=4.5 [turret_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 20 / 40 / 60 / 80 (missile_damage); duration=4.5 [turret_duration]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (missile_damage); duration=4.5 [turret_duration]; area=200 [radius_explosion]; **contradicted**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=4.5 [turret_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Deploy_Turrets).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Deploy_Turrets).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 22 / 20 / 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L883) |
| AbilityManaCost | 100 / 120 / 140 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L820) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L811) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L812) |
| drop_aoe_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L826) |
| turret_placement_radius | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L833) |
| drop_delay | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L839) |
| drop_knockback_duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L843) |
| drop_knockback_duration_tinker | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L847) |
| drop_knockback_distance | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L851) |
| drop_knockback_distance_tinker | 400 | Talent special_bonus_unique_tinker_deploy_turrets_knockback: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L855) |
| drop_count | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L861) |
| drop_interval | 0.22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L865) |
| drop_spread_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L869) |
| turrets_per_drop | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L873) |
| drop_damage | 40 / 80 / 120 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L889) |
| missile_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_tinker_deploy_turrets_missile_damage: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L893) |
| missile_speed | 1350 | Scepter : Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L898) |
| turret_hp | 40 / 80 / 120 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L904) |
| missile_target_range | 650 / 700 / 750 / 800 | Scepter : Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L909) |
| missile_range | 750 / 800 / 850 / 900 | Scepter : Percent 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L914) |
| missile_width | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L920) |
| turret_duration | 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L926) |
| missile_spawn_interval | 1.5 | Scepter : Delta -0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L931) |
| radius_explosion | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L938) |
| splash_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L944) |

### Warp Flare
- ID: `tinker_warp_grenade` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4015)
- Режим: UnitTarget / DontAlertTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15; mana: 80; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 150 (damage); **verified**; AbilityDescription.
- Knockback; Enemy/Single; base; —; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (movement_slow_pct); duration=3 [debuff_duration]; **untested**; AbilityDescription.
- AttackRange; Enemy/Single; base; 40 (range_reduction); duration=3 [debuff_duration]; **verified**; AbilityDescription.
- CastRange; Enemy/Single; base; 40 (range_reduction); duration=3 [debuff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L770) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L774) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L763) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L764) |
| damage | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L780) |
| max_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L781) |
| warp_distance_factor | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L784) |
| warp_distance_pct_tooltip | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L785) |
| range_reduction | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L787) |
| debuff_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L788) |
| movement_slow_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L789) |

### Keen Conveyance
- ID: `tinker_keen_teleport` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4048)
- Режим: Point / Channelled / DontCancelChannel / RootDisables / NotLearnable; цель: Friendly / Building; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=3 [channel_time_tooltip]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=3 [channel_time_tooltip]; area=200 [vision_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Keen_Conveyance).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Tinker#Keen_Conveyance).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L332) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L337) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L331) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L333) |
| AbilityChannelTime | 3 | Talent special_bonus_unique_tinker_5: Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L350) |
| minimun_distance | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L343) |
| maximum_distance | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L344) |
| vision_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L345) |
| channel_time_tooltip | 3 | Talent special_bonus_unique_tinker_5: Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L355) |
| additional_starting_cooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L360) |
| creep_teleport_level | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L361) |
| hero_teleport_level | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L362) |
| outpost_channel_time | 4 | Talent special_bonus_unique_tinker_5: Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L364) |
| jungle_outpost_channel_time | 4 | Talent special_bonus_unique_tinker_5: Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L369) |

### Rearm
- ID: `tinker_rearm` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4034)
- Режим: NoTarget / Channelled; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 5.5 / 5 / 4.5; mana: 100 / 150 / 200; range: 0; cast point: 0; channel: 2.75 / 2 / 1.25.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CooldownReset; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5.5 / 5 / 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L714) |
| AbilityManaCost | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L718) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L709) |
| AbilityChannelTime | 2.75 / 2 / 1.25 | Talent special_bonus_unique_tinker_rearm_channel_time: Delta -0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L724) |

### Eureka!
- ID: `tinker_eureka` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4069)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CooldownReduction; Caster/Single; base; 60 (max_cdr); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| int_per_one_cdr | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L393) |
| one_percent_tooltip | 1 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L394) |
| max_cdr | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_tinker.txt#L395) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
