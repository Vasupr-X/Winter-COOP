# Spectre

ID: 67 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=67), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Spectre). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Дистанционное подключение к цели и превращение получаемого урона в угрозу.
- **Свобода применения и контригра:** Выбирать момент глобального присутствия и изоляцию; поддерживаться рядом, контролировать цель.
- **Урок для кастомок:** Макро-дистанция и риск контакта связаны.

## Исходные параметры (Valve API)
- STR 22 + 2.3; AGI 29 + 2.3; INT 16 + 1.7.
- HP 640; mana 267; атака 52–56; броня 4.8333335; MR 25; MS 295; BAT 1.8; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable, Escape. Facets в API: 0.

## Таланты
- Уровень 10: -3s Spectral Dagger Cooldown — `special_bonus_unique_spectre` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L48)).
- Уровень 10: +10 Desolate Damage — `special_bonus_unique_spectre_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L49)).
- Уровень 15: +0.75s Shadow Step Duration — `special_bonus_unique_spectre_shadow_step_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L50)).
- Уровень 15: +80 Spectral Dagger Damage — `special_bonus_unique_spectre_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L51)).
- Уровень 20: +300 Health — `special_bonus_hp_300` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L52)).
- Уровень 20: +12% Spectral Dagger Slow/Bonus — `special_bonus_unique_spectre_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L53)).
- Уровень 25: +12% All Spectre Illusion Damage — `special_bonus_unique_spectre_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L54)).
- Уровень 25: +4% Dispersion — `special_bonus_unique_spectre_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L55)).

## Способности и дополнительные действия

### Spectral Dagger
- ID: `spectre_spectral_dagger` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6142)
- Режим: Point / UnitTarget; цель: Enemy / Hero; тип урона: Magical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 20 / 18 / 16; mana: 100 / 110 / 120 / 130; range: 1800; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 120 / 160 / 200 (damage); area=125 [dagger_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 14 / 16 / 18 / 20 (bonus_movespeed); area=175 [path_radius]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 14 / 16 / 18 / 20 (bonus_movespeed); **verified**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Spectral_Dagger).
- Vision; —/Area; base; —; area=200 [vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Spectral_Dagger).
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Spectral_Dagger).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 20 / 18 / 16 | Talent special_bonus_unique_spectre: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L300) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L256) |
| AbilityCastRange | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L251) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L252) |
| damage | 80 / 120 / 160 / 200 | Talent special_bonus_unique_spectre_6: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L266) |
| bonus_movespeed | 14 / 16 / 18 / 20 % | Talent special_bonus_unique_spectre_3: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L271) |
| dagger_path_duration | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L276) |
| hero_path_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L277) |
| buff_persistence | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L278) |
| dagger_radius | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L279) |
| path_radius | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L284) |
| vision_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L289) |
| speed | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L294) |
| dagger_grace_period | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L295) |

### Shadow Step
- ID: `spectre_shadow_step` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6187)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 60 / 65 / 70 / 75; range: 1000; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Uncontrollable; Caster/Single; base; —; duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- UnobstructedMovement; Owned/Single; base; —; duration=3.5 / 4 / 4.5 / 5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Shadow_Step).
- ItemPotency; Owned/Single; base; 25 (illusion_effectiveness); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L514) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L518) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L525) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L513) |
| duration | 3.5 / 4 / 4.5 / 5 | Talent special_bonus_unique_spectre_shadow_step_duration: Delta 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L529) |
| illusion_damage_incoming | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L534) |
| tooltip_illusion_total_damage_incoming | 175 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L535) |
| illusion_outgoing_damage | 35 / 40 / 45 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L543) |
| illusion_effectiveness | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L549) |
| move_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L551) |
| bonus_move_speed_illusion_pct | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L552) |

### Dispersion
- ID: `spectre_dispersion` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6160)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction / All; Caster/Single; base; 9 / 12 / 15 / 18 (damage_reflection_pct); **verified**; AbilityDescription.
- DamageReflection; Enemy/Area; base; 9 / 12 / 15 / 18 (damage_reflection_pct); area=700 [max_radius]; **contradicted**; AbilityDescription.
- DamageReduction / All; Caster/Single; {'kind': 'Shard'}; 50 (activation_bonus_pct); duration=5 [activation_duration]; **contradicted**; AbilityDescription.
- DamageReflection; Enemy/Area; {'kind': 'Shard'}; 50 (activation_bonus_pct); duration=5 [activation_duration]; area=700 [max_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_reflection_pct | 9 / 12 / 15 / 18 % | Talent special_bonus_unique_spectre_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L366) |
| min_radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L371) |
| max_radius | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L376) |
| activation_cooldown | 0 | Shard : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L381) |
| activation_manacost | 0 | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L386) |
| activation_bonus_pct | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L391) |
| activation_duration | 0 | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L396) |

### Reality
- ID: `spectre_reality` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6182)
- Режим: NotLearnable / Point / RootDisables; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=0.2 [travel_time]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Reality).
- Invulnerability; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Reality).
- InstantKill; Owned/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L590) |
| AbilityManaCost | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L574) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L570) |
| may_target_shadow_step | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L586) |
| travel_time | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L594) |
| min_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L595) |

### Desolate
- ID: `spectre_desolate` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6151)
- Режим: Passive; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 23.5 (bonus_damage); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.
- DamageAmplification; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_spectre_4'} / 25; — (illusion_damage_outgoing); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Spectre#Desolate).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage | 23.5 | HeroLevel : Delta 1.5; Talent special_bonus_unique_spectre_2: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L330) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L336) |
| illusion_damage_outgoing | — | Talent special_bonus_unique_spectre_4: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L338) |

### Haunt
- ID: `spectre_haunt` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6172)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 160 / 150 / 140; mana: 125 / 175 / 225; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Uncontrollable; Caster/Global; base; —; duration=6 [duration]; **verified**; AbilityDescription.
- UnobstructedMovement; Owned/Single; base; —; duration=6 [duration]; **untested**; AbilityDescription.
- ItemPotency; Owned/Single; base; 40 (illusion_effectiveness); **untested**; AbilityDescription.
- Fear; Enemy/Area; {'kind': 'Scepter'}; 2 (fear_duration); area=400 [fear_aoe]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Scepter'}; 50 (fear_movespeed_slow); duration=2 [fear_duration]; area=400 [fear_aoe]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Scepter'}; —; area=400 [fear_aoe]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 160 / 150 / 140 | Scepter : Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L441) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L435) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L426) |
| scepter_cooldown_reduction_tooltip | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L446) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L447) |
| illusion_damage_outgoing | -65 / -50 / -35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L448) |
| illusion_effectiveness | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L452) |
| tooltip_outgoing | 35 / 50 / 65 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L453) |
| illusion_damage_incoming | 100 / 100 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L457) |
| tooltip_illusion_total_damage_incoming | 200 / 200 / 200 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L458) |
| destroy_if_target_is_dead | 1 | Facet special_bonus_facet_spectre_twist_the_knife: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L467) |
| fear_duration | 0 | Scepter : Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L473) |
| fear_aoe | 0 | Scepter : Replace 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L478) |
| fear_movespeed_slow | 0 % | Scepter : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_spectre.txt#L483) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
