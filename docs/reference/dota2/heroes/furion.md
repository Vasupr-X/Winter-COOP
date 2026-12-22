# Nature's Prophet

ID: 53 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=53), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Nature's_Prophet). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Глобальный маршрут, деревья и призывы позволяют переносить давление по карте.
- **Свобода применения и контригра:** Выбирать место телепорта и цель пуша; отслеживать перемещения, блокировать уход.
- **Урок для кастомок:** Макроигра как собственная специализация, а не только боевая роль.

## Исходные параметры (Valve API)
- STR 19 + 2.6; AGI 14 + 2.6; INT 22 + 3.5.
- HP 580; mana 339; атака 20–26; броня 2.3333335; MR 25; MS 295; BAT 1.5; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Escape, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: -10s Nature's Call Cooldown — `special_bonus_unique_furion_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L52)).
- Уровень 10: +30 Wrath of Nature Base Damage — `special_bonus_unique_furion_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L53)).
- Уровень 15: +50 Treant Movement Speed — `special_bonus_unique_furion_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L54)).
- Уровень 15: +300 Health — `special_bonus_hp_300` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L55)).
- Уровень 20: -20s Wrath of Nature Cooldown — `special_bonus_unique_furion_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L56)).
- Уровень 20: +2 Nature's Call Treants — `special_bonus_unique_furion_force_of_nature_treants` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L57)).
- Уровень 25: Removed Teleportation Cooldown — `special_bonus_unique_furion_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L58)).
- Уровень 25: 3x Treant HP/Damage — `special_bonus_unique_furion` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L59)).

## Способности и дополнительные действия

### Sprout
- ID: `furion_sprout` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1141)
- Режим: UnitTarget / Point; цель: Both / Hero / Basic; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 70 / 80 / 90 / 100; range: 625 / 700 / 775 / 850; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 70 / 140 / 210 / 280 (sprout_damage); area=275 [sprout_damage_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Nature's_Prophet#Sprout).
- Vision; —/Area; base; —; duration=2.5 / 3 / 3.5 / 4 [duration]; area=400 [vision_range]; **verified**; AbilityDescription.
- Wall; —/—; base; —; duration=2.5 / 3 / 3.5 / 4 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L283) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L284) |
| AbilityCastRange | 625 / 700 / 775 / 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L281) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L282) |
| vision_range | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L290) |
| duration | 2.5 / 3 / 3.5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L295) |
| sprout_damage | 70 / 140 / 210 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L296) |
| sprout_damage_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L300) |

### Teleportation
- ID: `furion_teleportation` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1151)
- Режим: Point / Aoe / NormalWhenStolen / RootDisables; цель: — / Hero; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 80 / 60 / 40 / 20; mana: 50 / 60 / 70 / 80; range: 0; cast point: 3 / 3 / 3 / 3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=3 / 3 / 3 / 3 [AbilityCastPoint]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 / 60 / 40 / 20 | Talent special_bonus_unique_furion_3: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L378) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L372) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L370) |
| AbilityCastPoint | 3 / 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L371) |

### Nature's Call
- ID: `furion_force_of_nature` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1160)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 45 / 40 / 35 / 30; mana: 85 / 90 / 95 / 100; range: 750; cast point: 0.5 / 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Nature's_Prophet#Nature's_Call).
- Summon / Controllable; Caster/Single; base; 2 / 3 / 4 / 5 (max_treants); duration=50 [treant_duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 / 40 / 35 / 30 | Talent special_bonus_unique_furion_6: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L452) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L410) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L407) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L408) |
| area_of_effect | 150 / 225 / 300 / 375 | Talent special_bonus_unique_furion_force_of_nature_treants: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L416) |
| max_treants | 2 / 3 / 4 / 5 | Talent special_bonus_unique_furion_force_of_nature_treants: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L422) |
| treant_duration | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L427) |
| treant_health | 425 / 450 / 475 / 500 | Talent special_bonus_unique_furion: Multiply 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L428) |
| treant_damage | 15 / 25 / 35 / 45 | Talent special_bonus_unique_furion: Multiply 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L433) |
| treant_bonus_hero_damage | 5 / 10 / 15 / 20 | Talent special_bonus_unique_furion: Multiply 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L438) |
| treant_armor | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L443) |
| treant_movespeed | 300 / 315 / 330 / 345 | Talent special_bonus_unique_furion_2: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L444) |
| treant_vision_day | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L449) |
| treant_vision_night | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L450) |
| treant_gold_bounty_min | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L458) |
| treant_gold_bounty_max | 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L459) |
| treant_xp_bounty | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L460) |
| treewalking | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L462) |

### Curse of the Oldgrowth
- ID: `furion_curse_of_the_forest` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1179)
- Режим: Passive; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 24 (damage_per_second); duration=5 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 10 (slow); duration=5 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 12 (treant_damage_per_second); duration=5 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 5 (treant_slow); duration=5 [duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L571) |
| damage_per_second | 24 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L572) |
| slow | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L573) |
| treant_damage_per_second | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L574) |
| treant_slow | 5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L575) |

### Spirit of the Forest
- ID: `furion_spirit_of_the_forest` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1197)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 2 (damage_per_tree_pct); **contradicted**; AbilityDescription.
- AttackDamage; Owned/Single; base; 2 (damage_per_tree_pct); **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 2 (damage_per_tree_pct); **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; 2 (damage_per_tree_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_per_tree_pct | 2 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L713) |
| radius_base | 300 | HeroLevel : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L714) |
| multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L720) |

### Wrath of Nature
- ID: `furion_wrath_of_nature` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1187)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 85; mana: 130 / 160 / 190; range: 0; cast point: 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Global; base; 100 / 140 / 180 (damage); **verified**; AbilityDescription.
- Root; Enemy/Global; {'kind': 'Scepter'}; — (scepter_max_entangle_duration); **contradicted**; AbilityDescription.
- Disarm; Enemy/Global; {'kind': 'Scepter'}; — (scepter_max_entangle_duration); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Nature's_Prophet#Wrath_of_Nature).
- TrueSight; Enemy/Global; {'kind': 'Scepter'}; —; duration=— [scepter_max_entangle_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Nature's_Prophet#Wrath_of_Nature).
- Interrupt; Enemy/Global; {'kind': 'Scepter'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 85 | Talent special_bonus_unique_furion_7: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L530) |
| AbilityManaCost | 130 / 160 / 190 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L499) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L495) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L496) |
| max_targets | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L505) |
| damage | 100 / 140 / 180 | Talent special_bonus_unique_furion_5: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L506) |
| damage_percent_add | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L511) |
| jump_delay | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L517) |
| scepter_min_entangle_duration | — | Scepter : Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L535) |
| scepter_max_entangle_duration | — | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_furion.txt#L539) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
