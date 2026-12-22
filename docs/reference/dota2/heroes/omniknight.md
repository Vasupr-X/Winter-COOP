# Omniknight

ID: 57 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=57), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Omniknight). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Защитные эффекты меняют допустимый способ нанесения урона.
- **Свобода применения и контригра:** Сохранять защиту под угрозу, выбирать союзника; менять источник урона, развеивать если возможно.
- **Урок для кастомок:** Защита с ясной специализацией лучше общей неуязвимости.

## Исходные параметры (Valve API)
- STR 22 + 3.1; AGI 15 + 1.5; INT 18 + 2.1.
- HP 640; mana 291; атака 53–63; броня 4.5; MR 25; MS 310; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +200 Repel Cast Range — `special_bonus_unique_omniknight_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L52)).
- Уровень 10: +30 Base Damage — `special_bonus_attack_base_damage_30` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L53)).
- Уровень 15: -0.5s Hammer of Purity Cooldown — `special_bonus_unique_omniknight_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L54)).
- Уровень 15: -20s Guardian Angel Cooldown — `special_bonus_unique_omniknight_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L55)).
- Уровень 20: +150 Degen Aura Radius — `special_bonus_unique_omniknight_degen_aura_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L56)).
- Уровень 20: -3s Purification Cooldown — `special_bonus_unique_omniknight_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L57)).
- Уровень 25: +160 Purification Damage/Heal — `special_bonus_unique_omniknight_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L58)).
- Уровень 25: +75% Hammer of Purity Bonus Base Damage — `special_bonus_unique_omniknight_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L59)).

## Способности и дополнительные действия

### Purification
- ID: `omniknight_purification` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5364)
- Режим: UnitTarget / Aoe; цель: Friendly / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 90 / 105 / 120 / 135; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Single; base; 90 / 160 / 230 / 300 (heal); **verified**; AbilityDescription.
- Nuke / Pure; Enemy/Area; base; 90 / 160 / 230 / 300 (heal); area=260 [radius]; **verified**; AbilityDescription.
- Heal; Ally/Single; {'kind': 'Shard'}; 90 / 160 / 230 / 300 (heal); **contradicted**; AbilityDescription.
- Nuke / Pure; Enemy/Area; {'kind': 'Shard'}; 90 / 160 / 230 / 300 (heal); area=260 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | Talent special_bonus_unique_omniknight_6: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L432) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L419) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L411) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L412) |
| heal | 90 / 160 / 230 / 300 | Talent special_bonus_unique_omniknight_1: Delta 160 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L425) |
| radius | 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L437) |
| recast_delay | 0 | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L442) |
| recast_effectiveness_pct | 0 % | Shard : Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L447) |

### Repel
- ID: `omniknight_martyr` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5390)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: —; immunity: AlliesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 40 / 35 / 30 / 25; mana: 90 / 105 / 120 / 135; range: 700; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DebuffImmunity; Ally/Single; base; —; duration=5 [duration]; **verified**; AbilityDescription.
- MagicResistance; Ally/Single; base; 60 (magic_resist); duration=5 [duration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; base; 8 / 12 / 16 / 20 (base_hpregen); duration=5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L637) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L641) |
| AbilityCastRange | 700 | Talent special_bonus_unique_omniknight_2: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L647) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L633) |
| base_hpregen | 8 / 12 / 16 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L652) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L653) |
| magic_resist | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L658) |

### Hammer of Purity
- ID: `omniknight_hammer_of_purity` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5403)
- Режим: UnitTarget / Autocast / Attack / IgnoreSilence; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 0 / 0 / 0 / 0; range: 150; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 75 (attack_range_bonus); **contradicted**; AbilityDescription.
- Nuke / Pure; Enemy/Single; base; 25 / 45 / 65 / 85 (bonus_damage); **contradicted**; AbilityDescription.
- Nuke / Pure; Enemy/Single; base; 30 / 50 / 70 / 90 (base_damage); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 75 (movement_slow); duration=0.2 [duration]; **untested**; AbilityDescription.
- SpellLifesteal; Caster/Single; base; 40 (heal_pct); duration=4 [heal_duration]; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Omniknight#Hammer_of_Purity).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | Talent special_bonus_unique_omniknight_3: Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L361) |
| AbilityManaCost | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L355) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L342) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L343) |
| base_damage | 30 / 50 / 70 / 90 % | Talent special_bonus_unique_omniknight_4: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L367) |
| bonus_damage | 25 / 45 / 65 / 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L372) |
| heal_pct | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L374) |
| heal_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L378) |
| total_ticks | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L379) |
| attack_cooldown | -1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L381) |
| attack_range_bonus | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L385) |
| duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L386) |
| movement_slow | 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L387) |

### Degen Aura
- ID: `omniknight_degen_aura` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5381)
- Режим: Passive / Aura / NotLearnable; цель: Enemy / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 11 (speed_bonus); area=325 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| speed_bonus | 11 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L571) |
| radius | 325 | Talent special_bonus_unique_omniknight_degen_aura_radius: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L576) |
| linger_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L594) |

### Guardian Angel
- ID: `omniknight_guardian_angel` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5396)
- Режим: NoTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 100 / 90 / 80; mana: 125 / 175 / 225; range: 0; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageNegation / Physical; Ally/Area; base; —; duration=4 / 4.75 / 5.5 [duration]; area=700 [radius]; **verified**; AbilityDescription.
- DamageNegation / Physical; Ally/Global; {'kind': 'Scepter'}; —; duration=4 / 4.75 / 5.5 [duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Scepter'}; —; **verified**; AbilityDescription.
- HealAmplification; Ally/Global; {'kind': 'Scepter'}; 50 (heal_and_regen_amp); duration=4 / 4.75 / 5.5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 90 / 80 | Talent special_bonus_unique_omniknight_7: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L715) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L693) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L688) |
| duration | 4 / 4.75 / 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L699) |
| radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L705) |
| is_global | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L710) |
| affects_buildings | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L720) |
| heal_and_regen_amp | 0 % | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L725) |
| model_scale | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_omniknight.txt#L730) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
