# Bane

ID: 3 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=3), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Bane). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Точечное исключение участников боя: сон, ослабление и длительное удержание; действия команды влияют на контроль.
- **Свобода применения и контригра:** Выбирать сохранение сна или пробуждение; прерывать Grip, использовать подходящее развеивание.
- **Урок для кастомок:** Кастомная числовая симметрия — отдельная система, не свойство стандартного Бейна.

## Исходные параметры (Valve API)
- STR 23 + 2.5; AGI 23 + 2.5; INT 23 + 2.5.
- HP 660; mana 351; атака 24–30; броня 3.8333335; MR 25; MS 305; BAT 1.7; range 425. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +125 Brain Sap Cast Range — `special_bonus_unique_bane_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L63)).
- Уровень 10: +20% Enfeeble Cast Range Reduction — `special_bonus_unique_bane_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L64)).
- Уровень 15: +13 Enfeeble Damage Per Second — `special_bonus_unique_bane_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L65)).
- Уровень 15: +5% Fiend's Grip Max Mana Drain — `special_bonus_unique_bane_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L66)).
- Уровень 20: -3s Nightmare Cooldown — `special_bonus_unique_bane_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L67)).
- Уровень 20: +30 Movement Speed — `special_bonus_movement_speed_30` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L68)).
- Уровень 25: +275 Brain Sap Damage/Heal — `special_bonus_unique_bane_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L69)).
- Уровень 25: +3s Fiend's Grip Duration — `special_bonus_unique_bane_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L70)).

## Способности и дополнительные действия

### Enfeeble
- ID: `bane_enfeeble` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1771)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 22 / 17 / 12 / 7; mana: 100 / 110 / 120 / 130; range: 700 / 800 / 900 / 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Pure; Enemy/Single; base; 12 / 18 / 24 / 30 (enfeeble_tick_damage); duration=9 [duration]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Single; base; 55 / 60 / 65 / 70 (damage_reduction); duration=9 [duration]; **verified**; AbilityDescription.
- CastRange; Enemy/Single; base; 30 (cast_reduction); duration=9 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 22 / 17 / 12 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L304) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L309) |
| AbilityCastRange | 700 / 800 / 900 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L299) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L298) |
| damage_reduction | 55 / 60 / 65 / 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L316) |
| cast_reduction | 30 % | Talent special_bonus_unique_bane_11: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L326) |
| duration | 9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L331) |
| enfeeble_tick_damage | 12 / 18 / 24 / 30 | Talent special_bonus_unique_bane_10: Delta 13 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L332) |
| damage_tick_rate | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L342) |

### Brain Sap
- ID: `bane_brain_sap` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1778)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 105 / 120 / 135 / 150; range: 625; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Pure; Enemy/Single; base; 90 / 160 / 230 / 300 (brain_sap_damage); **verified**; AbilityDescription.
- Heal; Caster/Single; base; 90 / 160 / 230 / 300 (brain_sap_damage); **verified**; AbilityDescription.
- Nuke / Pure; Enemy/Area; {'kind': 'Shard'}; 90 / 160 / 230 / 300 (brain_sap_damage); area=— [shard_radius]; **verified**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Shard'}; 90 / 160 / 230 / 300 (brain_sap_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | Shard : Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L378) |
| AbilityManaCost | 105 / 120 / 135 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L370) |
| AbilityCastRange | 625 | Talent special_bonus_unique_bane_8: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L392) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L364) |
| brain_sap_damage | 90 / 160 / 230 / 300 | Talent special_bonus_unique_bane_2: Delta 275 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L373) |
| shard_radius | — | Shard : Delta 550 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L383) |
| shard_secondary_target_heal_pct | — % | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L388) |

### Nightmare
- ID: `bane_nightmare` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1784)
- Режим: UnitTarget; цель: Both / Hero / Creep; тип урона: —; immunity: AlliesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 25 / 22 / 19 / 16; mana: 120 / 130 / 140 / 150; range: 550 / 600 / 650 / 700; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Sleep; Enemy/Single; base; 3 / 4 / 5 / 6 (AbilityDuration); **verified**; AbilityDescription.
- Sleep; Ally/Single; base; 3 / 4 / 5 / 6 (AbilityDuration); **verified**; AbilityDescription.
- Invulnerability; Enemy/Single; base; —; duration=1 [nightmare_invuln_time]; **verified**; AbilityDescription.
- Invulnerability; Ally/Single; base; —; duration=1 [nightmare_invuln_time]; **verified**; AbilityDescription.
- VisionRange; Enemy/Single; base; —; duration=3 / 4 / 5 / 6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bane#Nightmare).
- VisionRange; Ally/Single; base; —; duration=3 / 4 / 5 / 6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bane#Nightmare).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 / 22 / 19 / 16 | Talent special_bonus_unique_bane_5: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L506) |
| AbilityManaCost | 120 / 130 / 140 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L493) |
| AbilityCastRange | 550 / 600 / 650 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L484) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L485) |
| AbilityDuration | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L489) |
| nightmare_invuln_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L504) |
| animation_rate | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L505) |
| vector_render_radius | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L515) |
| walk_speed | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L516) |
| turn_rate | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L520) |

### Fiend's Grip
- ID: `bane_fiends_grip` | слот 4 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1816)
- Режим: UnitTarget / Channelled; цель: Enemy / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 125 / 110 / 95; mana: 200 / 300 / 400; range: 625; cast point: 0.2; channel: 4.75 / 5.25 / 5.75.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 4.75 / 5.25 / 5.75 (AbilityChannelTime); **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Single; base; 70 / 110 / 150 (fiend_grip_damage); duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **verified**; AbilityDescription.
- ManaBurn; Enemy/Single; base; 5 (fiend_grip_mana_drain); duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; 5 (fiend_grip_mana_drain); duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Bane#Fiend's_Grip).
- HealthRegen; Caster/Single; base; 70 / 110 / 150 (fiend_grip_damage); duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Bane#Fiend's_Grip).
- TrueSight; Enemy/Single; base; —; duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bane#Fiend's_Grip).
- Vision; —/—; base; —; duration=4.75 / 5.25 / 5.75 [AbilityChannelTime]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bane#Fiend's_Grip).
- Illusion / Uncontrollable; Caster/Single; {'kind': 'Scepter'}; — (illusion_count); **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 125 / 110 / 95 | Scepter : Delta -35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L451) |
| AbilityManaCost | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L429) |
| AbilityCastRange | 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L423) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L424) |
| AbilityChannelTime | 4.75 / 5.25 / 5.75 | Talent special_bonus_unique_bane_3: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L441) |
| fiend_grip_tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L435) |
| fiend_grip_mana_drain | 5 % | Talent special_bonus_unique_bane_9: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L436) |
| fiend_grip_damage | 70 / 110 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L446) |
| illusion_count | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L456) |
| scepter_incoming_illusion_damage | — % | Scepter : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L460) |

### Nightmare End
- ID: `bane_nightmare_end` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1795)
- Режим: NoTarget / Toggle; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Bane#Nightmare_End).

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Ichor of Nyctasha
- ID: `bane_ichor_of_nyctasha` | слот 6 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L1799)
- Режим: Passive; цель: — / —; тип урона: Pure; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- StatusResistance; Enemy/Single; base; 4 (status_resistance); **untested**; AbilityDescription.
- Stackable / Max:max_terrors; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_tick_rate | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L550) |
| max_terrors | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L552) |
| status_resistance | 4 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bane.txt#L553) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
