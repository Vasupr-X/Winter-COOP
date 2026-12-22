# Jakiro

ID: 64 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=64), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Jakiro). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Линейные зоны с разными временными эффектами формируют маршруты боя.
- **Свобода применения и контригра:** Удерживать цели на полосах, выбирать угол; выходить поперёк зон.
- **Урок для кастомок:** Несколько простых пространственных правил могут образовать цельный комплект.

## Исходные параметры (Valve API)
- STR 25 + 2.8; AGI 15 + 1.2; INT 26 + 3.3.
- HP 700; mana 387; атака 53–61; броня 3.5; MR 25; MS 290; BAT 1.7; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Pusher, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +30 Liquid Fire Attack Speed Slow — `special_bonus_unique_jakiro_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L59)).
- Уровень 10: +100 Ice Path Damage — `special_bonus_unique_jakiro_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L60)).
- Уровень 15: +175 Attack Range — `special_bonus_attack_range_175` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L61)).
- Уровень 15: -3.5s Dual Breath Cooldown — `special_bonus_unique_jakiro_dualbreath_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L62)).
- Уровень 20: +0.4s Ice Path Stun Duration — `special_bonus_unique_jakiro` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L63)).
- Уровень 20: +25 Macropyre Damage — `special_bonus_unique_jakiro_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L64)).
- Уровень 25: +100% Dual Breath Damage and Range — `special_bonus_unique_jakiro_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L65)).
- Уровень 25: +3.5% Liquid Frost and Fire Max Health Damage — `special_bonus_unique_jakiro_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L66)).

## Способности и дополнительные действия

### Dual Breath
- ID: `jakiro_dual_breath` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5864)
- Режим: Point / UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 12 / 11 / 10 / 9; mana: 135 / 150 / 165 / 180; range: 850; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; -25 / -30 / -35 / -40 (slow_movement_speed_pct); duration=5 [AbilityDuration]; area=275 [end_radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -25 / -30 / -35 / -40 (slow_attack_speed_pct); duration=5 [AbilityDuration]; area=275 [end_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 20 / 40 / 60 / 80 (burn_damage); duration=5 [AbilityDuration]; area=275 [end_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 / 11 / 10 / 9 | Talent special_bonus_unique_jakiro_dualbreath_cooldown: Delta -3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L380) |
| AbilityManaCost | 135 / 150 / 165 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L370) |
| AbilityCastRange | 850 | Talent special_bonus_unique_jakiro_2: Percent 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L397) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L356) |
| AbilityDuration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L361) |
| start_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L387) |
| end_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L392) |
| speed | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L402) |
| fire_delay | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L403) |
| burn_damage | 20 / 40 / 60 / 80 | Talent special_bonus_unique_jakiro_2: Percent 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L404) |
| slow_movement_speed_pct | -25 / -30 / -35 / -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L409) |
| slow_attack_speed_pct | -25 / -30 / -35 / -40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L414) |
| speed_fire | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L418) |

### Ice Path
- ID: `jakiro_ice_path` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5877)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 100; range: 1100; cast point: 0.65; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.25 / 1.5 / 1.75 / 2 (stun_duration); area=150 [path_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 50 (damage); area=150 [path_radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=3 / 3.5 / 4 / 4.5 [path_duration]; area=150 [path_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Jakiro#Ice_Path).
- Interrupt; Enemy/Area; base; —; area=150 [path_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L484) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L454) |
| AbilityCastRange | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L441) |
| AbilityCastPoint | 0.65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L442) |
| path_delay | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L460) |
| stun_duration | 1.25 / 1.5 / 1.75 / 2 | Talent special_bonus_unique_jakiro: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L461) |
| path_duration | 3 / 3.5 / 4 / 4.5 | Talent special_bonus_unique_jakiro: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L466) |
| path_radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L473) |
| damage | 50 | Talent special_bonus_unique_jakiro_6: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L478) |

### Liquid Fire
- ID: `jakiro_liquid_fire` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5896)
- Режим: UnitTarget / Autocast / Attack / Aoe; цель: Enemy / Hero / Basic / Building; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 20; range: 600; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 12 / 24 / 36 / 48 (damage); duration=5 [AbilityDuration]; area=300 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_jakiro_3'} / 25; 3.5 (pct_health_damage); duration=5 [AbilityDuration]; area=300 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -30 / -40 / -50 / -60 (slow_attack_speed_pct); duration=5 [AbilityDuration]; area=300 [radius]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; 75 (building_dmg_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L552) |
| AbilityManaCost | 20 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L565) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L554) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L555) |
| AbilityDuration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L553) |
| slow_attack_speed_pct | -30 / -40 / -50 / -60 | Talent special_bonus_unique_jakiro_4: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L570) |
| radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L575) |
| damage | 12 / 24 / 36 / 48 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L580) |
| pct_health_damage | 0 | Talent special_bonus_unique_jakiro_3: Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L585) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L590) |
| building_dmg_pct | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L591) |
| shares_cooldown | 1 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L596) |

### Liquid Frost
- ID: `jakiro_liquid_ice` | слот 4 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5907)
- Режим: UnitTarget / Autocast / Attack / DontProcOtherAbilities; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 20; range: 600; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 15 / 20 / 25 / 30 (movement_slow); duration=5 [duration]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Single; base; 8 / 16 / 24 / 32 (bonus_instance_damage_from_other_abilities); duration=5 [duration]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 8 / 16 / 24 / 32 (damage); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_jakiro_3'} / 25; 3.5 (pct_health_damage); duration=5 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L626) |
| AbilityManaCost | 20 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L638) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L627) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L628) |
| movement_slow | 15 / 20 / 25 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L643) |
| damage | 8 / 16 / 24 / 32 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L648) |
| bonus_instance_damage_from_other_abilities | 8 / 16 / 24 / 32 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L652) |
| pct_health_damage | 0 | Talent special_bonus_unique_jakiro_3: Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L656) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L661) |
| tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L667) |
| shares_cooldown | 1 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L672) |

### Double Trouble
- ID: `jakiro_double_trouble` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5948)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Single; base; —; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 50 (attack_damage_reduction); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| second_attack_delay | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L789) |
| attack_damage_reduction | 50 % | HeroLevel : Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L790) |

### Macropyre
- ID: `jakiro_macropyre` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5915)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 90 / 80 / 70; mana: 225 / 325 / 425; range: 1400; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 100 / 140 / 180 (damage); duration=10 [duration]; area=500 [path_width]; **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Area; {'kind': 'Scepter'}; 100 / 140 / 180 (damage); duration=15 [duration]; area=500 [path_width]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; 60 (ice_edge_movement_slow); duration=15 [duration]; area=50 [ice_edge_path_radius]; **contradicted**; AbilityDescription.
- PiercesDebuffImmunity; —/—; {'kind': 'Scepter'}; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Jakiro#Macropyre).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 80 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L708) |
| AbilityManaCost | 225 / 325 / 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L712) |
| AbilityCastRange | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L733) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L703) |
| damage | 100 / 140 / 180 | Talent special_bonus_unique_jakiro_7: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L718) |
| path_width | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L723) |
| duration | 10 | Scepter : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L728) |
| burn_interval | 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L738) |
| linger_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L739) |
| pure_damage_type | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L740) |
| pierces_magic_immunity | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L745) |
| ice_edge_path_radius | 0 | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L750) |
| ice_edge_path_offset | 0 | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L755) |
| ice_edge_linger_duration | 0 | Scepter : Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L760) |
| ice_edge_movement_slow | 0 % | Scepter : Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_jakiro.txt#L765) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
