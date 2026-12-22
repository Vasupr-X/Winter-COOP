# Outworld Devourer

ID: 76 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=76), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Outworld_Devourer). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Мана используется как масштаб урона, изгнание меняет состав боя.
- **Свобода применения и контригра:** Выбирать спасение или изоляцию, очередность; давление на ресурсы и позицию.
- **Урок для кастомок:** Временное исключение сущности должно иметь цену для обеих сторон.

## Исходные параметры (Valve API)
- STR 21 + 2.7; AGI 17 + 1.6; INT 30 + 4.2.
- HP 620; mana 435; атака 53–62; броня 2.8333335; MR 25; MS 315; BAT 1.9; range 450. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +100 Astral Imprisonment Cast Range — `special_bonus_unique_outworld_devourer_astral_castrange` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L54)).
- Уровень 10: +200 Mana — `special_bonus_mp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L55)).
- Уровень 15: +5% Essence Flux Mana Restored — `special_bonus_unique_outworld_devourer_flux_restore` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L56)).
- Уровень 15: +0.8% of Current Mana as Movement Speed — `special_bonus_unique_outworld_devourer_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L57)).
- Уровень 20: -7s Objurgation Cooldown — `special_bonus_unique_outworld_devourer_barrier` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L58)).
- Уровень 20: +12% Astral Imprisonment Mana Capacity Steal — `special_bonus_unique_outworld_devourer_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L59)).
- Уровень 25: +1.5% Arcane Orb Damage — `special_bonus_unique_outworld_devourer` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L60)).
- Уровень 25: -60s Sanity's Eclipse Cooldown — `special_bonus_unique_outworld_devourer_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L61)).

## Способности и дополнительные действия

### Arcane Orb
- ID: `obsidian_destroyer_arcane_orb` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7133)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 4.5 / 3 / 1.5 / 0; mana: 0; range: 450; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 9 / 10 / 11 / 12 (mana_pool_damage_pct); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4.5 / 3 / 1.5 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L245) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L244) |
| AbilityCastRange | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L240) |
| mana_pool_damage_pct | 9 / 10 / 11 / 12 % | Talent special_bonus_unique_outworld_devourer: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L251) |
| mana_cost_percentage | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L256) |

### Astral Imprisonment
- ID: `obsidian_destroyer_astral_imprisonment` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7142)
- Режим: UnitTarget / Aoe; цель: FriendlyAndEnemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 150; range: 650; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Banish; Enemy/Single; base; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; AbilityDescription.
- Banish; Ally/Single; base; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; AbilityDescription.
- Banish; Caster/Single; base; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Nuke / Magical; Enemy/Single; base; 90 / 180 / 270 / 360 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Shard'}; 90 / 180 / 270 / 360 (damage); area=— [damage_radius]; **verified**; AbilityDescription.
- MaxMana; Enemy/Single; base; 16 / 19 / 22 / 25 (mana_capacity_steal); duration=30 / 40 / 50 / 60 [mana_capacity_duration]; **verified**; AbilityDescription.
- MaxMana; Caster/Single; base; 16 / 19 / 22 / 25 (mana_capacity_steal); duration=30 / 40 / 50 / 60 [mana_capacity_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- MoveSpeed; Ally/Single; {'kind': 'Shard'}; 70 (allied_movement_speed_pct); duration=1.75 / 2.5 / 3.25 / 4 [prison_duration]; **contradicted**; AbilityDescription.
- Invulnerability; Ally/Single; {'kind': 'Shard'}; —; duration=1.75 / 2.5 / 3.25 / 4 [prison_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Silence; Ally/Single; {'kind': 'Shard'}; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Disarm; Ally/Single; {'kind': 'Shard'}; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Mute; Ally/Single; {'kind': 'Shard'}; 1.75 / 2.5 / 3.25 / 4 (prison_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Phase; Ally/Single; {'kind': 'Shard'}; —; duration=1.75 / 2.5 / 3.25 / 4 [prison_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Astral_Imprisonment).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L319) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L308) |
| AbilityCastRange | 650 | Talent special_bonus_unique_outworld_devourer_astral_castrange: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L356) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L304) |
| prison_duration | 1.75 / 2.5 / 3.25 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L323) |
| damage | 90 / 180 / 270 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L327) |
| has_mana_steal | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L331) |
| mana_capacity_steal | 16 / 19 / 22 / 25 % | Talent special_bonus_unique_outworld_devourer_4: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L335) |
| mana_capacity_duration | 30 / 40 / 50 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L341) |
| allied_movement_speed_pct | 0 % | Shard : Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L346) |
| damage_radius | — | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L351) |

### Objurgation
- ID: `obsidian_destroyer_objurgation` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7163)
- Режим: NoTarget / Immediate; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 36 / 33 / 30 / 27; mana: 175; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MaxMana; Caster/Single; base; 80 / 160 / 240 / 320 (bonus_mana); **verified**; AbilityDescription.
- Barrier / All; Caster/Single; base; 150 / 200 / 250 / 300 (barrier_flat); duration=10 [barrier_duration]; **verified**; AbilityDescription.
- Barrier / All; Caster/Single; base; 9 / 10 / 11 / 12 (mana_to_barrier); duration=10 [barrier_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Outworld_Destroyer#Objurgation).
- DamageNegation / All; Caster/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- Dispel / Strong; Caster/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 36 / 33 / 30 / 27 | Talent special_bonus_unique_outworld_devourer_barrier: Delta -7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L525) |
| AbilityManaCost | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L518) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L517) |
| barrier_flat | 150 / 200 / 250 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L531) |
| mana_to_barrier | 9 / 10 / 11 / 12 % | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L532) |
| bonus_mana | 80 / 160 / 240 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L537) |
| barrier_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L538) |
| all_damage | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L539) |
| automatic_trigger_threshold | — % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L544) |
| automatic_trigger_cd | — | Scepter : Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L549) |

### Essence Flux
- ID: `obsidian_destroyer_equilibrium` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7157)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.75; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRestore; Caster/Single; base; 40 (mana_restore); **untested**; AbilityDescription.
- ManaRestore; Caster/Single; base; 25 (mana_restore_attack); **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_outworld_devourer_3'} / 15; 0.8 (mana_as_ms); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L410) |
| proc_chance | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L416) |
| mana_restore | 40 % | HeroLevel : Delta 5; Talent special_bonus_unique_outworld_devourer_flux_restore: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L418) |
| mana_restore_attack | 25 % | HeroLevel : Delta 5; Talent special_bonus_unique_outworld_devourer_flux_restore: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L426) |
| mana_as_ms | — | Talent special_bonus_unique_outworld_devourer_3: Replace 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L434) |

### Sanity's Eclipse
- ID: `obsidian_destroyer_sanity_eclipse` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7175)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 140 / 130 / 120; mana: 200 / 300 / 400; range: 700; cast point: 0.25 / 0.25 / 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 180 / 270 / 360 (base_damage); area=500 / 525 / 550 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 140 / 130 / 120 | Talent special_bonus_unique_outworld_devourer_5: Delta -60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L495) |
| AbilityManaCost | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L460) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L450) |
| AbilityCastPoint | 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L451) |
| base_damage | 180 / 270 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L466) |
| radius | 500 / 525 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L467) |
| cast_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L472) |
| damage_multiplier | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_obsidian_destroyer.txt#L473) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
