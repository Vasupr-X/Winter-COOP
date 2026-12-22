# Necrophos

ID: 36 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=36), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Necrophos). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Присутствие истощает здоровье, а порог добивания делает ослабленных врагов особой целью.
- **Свобода применения и контригра:** Решать, когда выдерживать бой и когда завершать; антихил, разрыв контакта.
- **Урок для кастомок:** Пороговый финишер должен быть предсказуемым.

## Исходные параметры (Valve API)
- STR 18 + 2.3; AGI 12 + 1.3; INT 23 + 2.7.
- HP 560; mana 351; атака 49–53; броня 4; MR 25; MS 280; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Nuker, Durable, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: -2.5s Ghost Shroud Cooldown — `special_bonus_unique_necrophos_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L53)).
- Уровень 10: +2s Sadist Stack Duration — `special_bonus_unique_necrophos_heartstopper_regen_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L54)).
- Уровень 15: +15% Ghost Shroud Movement Slow — `special_bonus_unique_necrophos_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L55)).
- Уровень 15: +60 Death Pulse Heal — `special_bonus_unique_necrophos_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L56)).
- Уровень 20: +50 Spell Area of Effect — `special_bonus_spell_aoe_50` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L57)).
- Уровень 20: +20% Heartstopper Regen Reduction — `special_bonus_unique_necrophos_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L58)).
- Уровень 25: +0.3 Reaper's Scythe Damage Per Missing HP — `special_bonus_unique_necrophos_reaper_scythe_damage_per_health` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L59)).
- Уровень 25: -2.5s Death Pulse Cooldown — `special_bonus_unique_necrophos` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L60)).

## Способности и дополнительные действия

### Death Pulse
- ID: `necrolyte_death_pulse` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4175)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: AlliesYesEnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 8 / 7 / 6 / 5; mana: 115 / 130 / 145 / 160; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (AbilityDamage); area=500 [area_of_effect]; **verified**; AbilityDescription.
- Heal; Ally/Area; base; 70 / 90 / 110 / 130 (heal); area=500 [area_of_effect]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 / 7 / 6 / 5 | Talent special_bonus_unique_necrophos: Delta -2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L426) |
| AbilityManaCost | 115 / 130 / 145 / 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L409) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L400) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L401) |
| AbilityDamage | 100 / 160 / 220 / 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L405) |
| area_of_effect | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L415) |
| heal | 70 / 90 / 110 / 130 | Talent special_bonus_unique_necrophos_4: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L420) |
| projectile_speed | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L425) |

### Ghost Shroud
- ID: `necrolyte_ghost_shroud` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4205)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 28 / 24 / 20 / 16; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ethereal; Caster/Single; base; —; duration=3 / 3.5 / 4 / 4.5 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; base; -20 (bonus_damage); duration=3 / 3.5 / 4 / 4.5 [duration]; **verified**; AbilityDescription.
- HealAmplification; Caster/Single; base; 45 / 55 / 65 / 75 (heal_bonus); duration=3 / 3.5 / 4 / 4.5 [duration]; **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 45 / 55 / 65 / 75 (heal_bonus); duration=3 / 3.5 / 4 / 4.5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Necrophos#Ghost_Shroud).
- MoveSpeed; Enemy/Area; base; 16 / 19 / 22 / 25 (movement_speed); duration=3 / 3.5 / 4 / 4.5 [duration]; area=700 [slow_aoe]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 28 / 24 / 20 / 16 | Talent special_bonus_unique_necrophos_6: Delta -2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L577) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L541) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L534) |
| duration | 3 / 3.5 / 4 / 4.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L546) |
| heal_bonus | 45 / 55 / 65 / 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L547) |
| movement_speed | 16 / 19 / 22 / 25 % | Talent special_bonus_unique_necrophos_3: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L556) |
| slow_aoe | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L566) |
| bonus_damage | -20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L571) |

### Heartstopper Aura
- ID: `necrolyte_heartstopper_aura` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4182)
- Режим: Passive / Aura; цель: Enemy / —; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 0.8 / 1.3 / 1.8 / 2.3 (aura_damage); area=700 [aura_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Scepter'}; 45 (heal_regen_to_damage); area=700 [aura_radius]; **contradicted**; AbilityDescription.
- HealReduction; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_necrophos_5'} / 20; 20 (heal_reduction_pct); area=700 [aura_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| aura_radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L455) |
| aura_damage | 0.8 / 1.3 / 1.8 / 2.3 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L460) |
| heal_reduction_pct | 0 | Talent special_bonus_unique_necrophos_5: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L468) |
| heal_regen_to_damage | 0 % | Scepter : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L474) |

### Death Seeker
- ID: `necrolyte_death_seeker` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4225)
- Режим: UnitTarget / RootDisables; цель: FriendlyAndEnemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20; mana: 160; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 600 (AbilityCastRange); **contradicted**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Necrophos#Death_Seeker).
- Ethereal; Caster/Single; base; —; duration=2.5 [ethereal_duration]; **contradicted**; AbilityDescription.
- MagicResistance; Caster/Single; base; 25 (magic_resistance_reduction); duration=2.5 [ethereal_duration]; **contradicted**; AbilityDescription.
- TriggersAbility / necrolyte_death_pulse; Enemy/—; base; —; **verified**; AbilityDescription.
- TriggersAbility / necrolyte_death_pulse; Ally/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L357) |
| AbilityManaCost | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L361) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L350) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L351) |
| projectile_multiplier | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L364) |
| ethereal_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L368) |
| magic_resistance_reduction | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L372) |

### Sadist
- ID: `necrolyte_sadist` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4196)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 3.3 (regen); duration=8 [regen_duration]; **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 3.3 (regen); duration=8 [regen_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| regen | 3.3 | HeroLevel : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L498) |
| hero_multiplier | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L508) |
| regen_duration | 8 | Talent special_bonus_unique_necrophos_heartstopper_regen_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L509) |

### Reaper's Scythe
- ID: `necrolyte_reapers_scythe` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4216)
- Режим: UnitTarget; цель: Enemy / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 95; mana: 250 / 375 / 500; range: 600; cast point: 0.45; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 1.5 / 1.5 / 1.5 (stun_duration); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 0.7 / 0.8 / 0.9 (damage_per_health); **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 1 / 2 / 3 (hp_per_kill); **contradicted**; AbilityDescription.
- ManaRegen; Caster/Single; base; 1 / 2 / 3 (mana_per_kill); **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L625) |
| AbilityManaCost | 250 / 375 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L629) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L648) |
| AbilityCastPoint | 0.45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L620) |
| damage_per_health | 0.7 / 0.8 / 0.9 | Talent special_bonus_unique_necrophos_reaper_scythe_damage_per_health: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L639) |
| stun_duration | 1.5 / 1.5 / 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L645) |
| hp_per_kill | 1 / 2 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L646) |
| mana_per_kill | 1 / 2 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_necrolyte.txt#L647) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
