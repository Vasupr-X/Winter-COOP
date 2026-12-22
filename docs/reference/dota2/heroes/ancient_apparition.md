# Ancient Apparition

ID: 68 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=68), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Ancient_Apparition). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Запрет восстановления меняет ценность здоровья и глобально наказывает уязвимые цели.
- **Свобода применения и контригра:** Ice Blast требует прогнозирования траектории; избегать попадания, не рассчитывать на лечение.
- **Урок для кастомок:** Антихил как смена правил этапа, но нужен ясный сигнал.

## Исходные параметры (Valve API)
- STR 20 + 1.9; AGI 20 + 2; INT 23 + 3.1.
- HP 600; mana 351; атака 44–54; броня 2.3333335; MR 25; MS 285; BAT 1.7; range 675. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +300 Chilling Touch Attack Range — `special_bonus_unique_ancient_apparition_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L57)).
- Уровень 10: +150 Cold Feet Break Distance — `special_bonus_unique_ancient_apparition_cold_feet_distance` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L58)).
- Уровень 15: Bone Chill Slows by 2% — `special_bonus_unique_ancient_apparition_bone_chill` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L59)).
- Уровень 15: +65 Chilling Touch Damage — `special_bonus_unique_ancient_apparition_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L60)).
- Уровень 20: +4s Ice Blast Frostbitten Duration — `special_bonus_unique_ancient_apparition_ice_vortex_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L61)).
- Уровень 20: Cold Feet Leashes — `special_bonus_unique_ancient_apparition_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L62)).
- Уровень 25: 450 AoE Cold Feet — `special_bonus_unique_ancient_apparition_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L63)).
- Уровень 25: +4% Ice Blast Kill Threshold — `special_bonus_unique_ancient_apparition_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L64)).

## Способности и дополнительные действия

### Cold Feet
- ID: `ancient_apparition_cold_feet` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6287)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 15 / 13 / 11 / 9; mana: 110 / 115 / 120 / 125; range: 700 / 800 / 900 / 1000; cast point: 0.01 / 0.01 / 0.01 / 0.01; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 25 / 45 / 65 / 85 (damage_per_second); duration=4 / 4 / 4 / 4 [AbilityDuration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 4 / 6 / 8 / 10 (movement_slow); duration=4 / 4 / 4 / 4 [AbilityDuration]; **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 1.8 / 2.2 / 2.6 / 3 (stun_duration); **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_1'} / 25; 25 / 45 / 65 / 85 (damage_per_second); duration=4 / 4 / 4 / 4 [AbilityDuration]; area=450 [area_of_effect]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_1'} / 25; 4 / 6 / 8 / 10 (movement_slow); duration=4 / 4 / 4 / 4 [AbilityDuration]; area=450 [area_of_effect]; **untested**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_1'} / 25; 1.8 / 2.2 / 2.6 / 3 (stun_duration); area=450 [area_of_effect]; **untested**; AbilityDescription.
- Leash; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_3'} / 20; —; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_1'} / 25; —; area=450 [area_of_effect]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 13 / 11 / 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L260) |
| AbilityManaCost | 110 / 115 / 120 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L265) |
| AbilityCastRange | 700 / 800 / 900 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L255) |
| AbilityCastPoint | 0.01 / 0.01 / 0.01 / 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L256) |
| AbilityDuration | 4 / 4 / 4 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L261) |
| damage_per_second | 25 / 45 / 65 / 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L275) |
| movement_slow | 4 / 6 / 8 / 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L281) |
| break_distance | 725 / 750 / 775 / 800 | Talent special_bonus_unique_ancient_apparition_cold_feet_distance: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L282) |
| stun_duration | 1.8 / 2.2 / 2.6 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L288) |
| leash | 0 | Talent special_bonus_unique_ancient_apparition_3: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L289) |
| area_of_effect | 0 | Talent special_bonus_unique_ancient_apparition_1: Delta 450 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L294) |

### Ice Vortex
- ID: `ancient_apparition_ice_vortex` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6296)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 10 / 8 / 6 / 4; mana: 40 / 55 / 70 / 85; range: 1200 / 1200 / 1200 / 1200; cast point: 0.01 / 0.01 / 0.01 / 0.01; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; -10 / -15 / -20 / -25 (movement_speed_pct); duration=6 / 8 / 10 / 12 [vortex_duration]; area=275 [radius]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 10 / 20 / 30 / 40 (damage_per_second); duration=6 / 8 / 10 / 12 [vortex_duration]; area=275 [radius]; **contradicted**; AbilityDescription.
- MagicResistance; Enemy/Area; base; -14 / -16 / -18 / -20 (spell_resist_pct); duration=6 / 8 / 10 / 12 [vortex_duration]; area=275 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=6 / 8 / 10 / 12 [vortex_duration]; area=200 / 220 / 240 / 260 [vision_aoe]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 / 8 / 6 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L337) |
| AbilityManaCost | 40 / 55 / 70 / 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L331) |
| AbilityCastRange | 1200 / 1200 / 1200 / 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L321) |
| AbilityCastPoint | 0.01 / 0.01 / 0.01 / 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L322) |
| AbilityDuration | 6 / 8 / 10 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L327) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L338) |
| drag_speed | 40 / 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L343) |
| movement_speed_pct | -10 / -15 / -20 / -25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L344) |
| spell_resist_pct | -14 / -16 / -18 / -20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L350) |
| vision_aoe | 200 / 220 / 240 / 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L356) |
| damage_per_second | 10 / 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L361) |
| vortex_duration | 6 / 8 / 10 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L366) |

### Chilling Touch
- ID: `ancient_apparition_chilling_touch` | слот 3 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6305)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 10 / 7.5 / 5 / 2.5; mana: 30; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 40 / 80 / 120 / 160 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (slow); duration=0.7 / 0.8 / 0.9 / 1 [slow_duration]; **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 60 / 90 / 120 / 150 (attack_range_bonus); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 / 7.5 / 5 / 2.5 | Scepter : Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L425) |
| AbilityManaCost | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L424) |
| damage | 40 / 80 / 120 / 160 | Talent special_bonus_unique_ancient_apparition_2: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L403) |
| duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L409) |
| slow | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L410) |
| slow_duration | 0.7 / 0.8 / 0.9 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L415) |
| attack_range_bonus | 60 / 90 / 120 / 150 | Talent special_bonus_unique_ancient_apparition_7: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L419) |

### Bone Chill
- ID: `ancient_apparition_bone_chill` | слот 4 | innate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6326)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ancient_apparition_bone_chill'} / 15; 2 (movement_slow_pct); duration=4 [str_reduction_duration]; **untested**; AbilityDescription.
- Strength; Enemy/Single; base; 0.2 (str_reduction); duration=4 [str_reduction_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| str_reduction | 0.2 | HeroLevel : Delta 0.1; Scepter : Delta 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L579) |
| tooltip_scepter_bonus | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L586) |
| str_reduction_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L587) |
| movement_slow_pct | 0 | Talent special_bonus_unique_ancient_apparition_bone_chill: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L592) |

### Ice Blast
- ID: `ancient_apparition_ice_blast` | слот 5 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6335)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 50 / 45 / 40; mana: 175; range: 0; cast point: 0.01 / 0.01 / 0.01; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 200 / 300 / 400 (AbilityDamage); area=1000 [radius_max]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 12 / 24 / 36 (damage_per_second); duration=10 / 11 / 12 [frostbite_duration]; area=1000 [radius_max]; **verified**; AbilityDescription.
- HealReduction; Enemy/Area; base; —; duration=10 / 11 / 12 [frostbite_duration]; area=1000 [radius_max]; **verified**; AbilityDescription.
- Execute; Enemy/Area; base; 12 / 13 / 14 (kill_pct); duration=10 / 11 / 12 [frostbite_duration]; area=1000 [radius_max]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 12 / 24 / 36 (damage_per_second); duration=10 / 11 / 12 [frostbite_duration]; area=300 [path_radius]; **contradicted**; AbilityDescription.
- HealReduction; Enemy/Area; base; —; duration=10 / 11 / 12 [frostbite_duration]; area=300 [path_radius]; **verified**; AbilityDescription.
- Execute; Enemy/Area; base; 12 / 13 / 14 (kill_pct); duration=10 / 11 / 12 [frostbite_duration]; area=300 [path_radius]; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; area=500 [target_sight_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ancient_Apparition#Ice_Blast).
- Stun; Enemy/Area; {'kind': 'Shard'}; —; area=1000 [radius_max]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Shard'}; —; area=1000 [radius_max]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 50 / 45 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L463) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L467) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L458) |
| AbilityCastPoint | 0.01 / 0.01 / 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L457) |
| AbilityDamage | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L471) |
| radius_min | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L477) |
| radius_grow | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L482) |
| radius_max | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L486) |
| path_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L491) |
| frostbite_duration | 10 / 11 / 12 | Talent special_bonus_unique_ancient_apparition_ice_vortex_duration: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L496) |
| speed | 1500 / 1500 / 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L502) |
| kill_pct | 12 / 13 / 14 | Talent special_bonus_unique_ancient_apparition_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L503) |
| cold_feet_stun_duration_pct | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L509) |
| target_sight_radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L514) |
| damage_per_second | 12 / 24 / 36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L519) |

### Release
- ID: `ancient_apparition_ice_blast_release` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6349)
- Режим: NoTarget / IgnoreSilence / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 / 1 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L619) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ancient_apparition.txt#L614) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
