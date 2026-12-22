# Doom

ID: 69 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=69), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Doom). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Поглощение нейтрального навыка и выключение ключевой цели меняют доступный инструментарий.
- **Свобода применения и контригра:** Выбор крипа и приоритет Doom; рассредоточение и спасение до наложения.
- **Урок для кастомок:** Удаление возможностей цели требует сильной контригры, особенно в PvE.

## Исходные параметры (Valve API)
- STR 24 + 3.6; AGI 15 + 1.5; INT 15 + 2.1.
- HP 680; mana 255; атака 56–66; броня 3.5; MR 25; MS 290; BAT 1.9; range 175. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Disabler, Initiator, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +10% Magic Resistance — `special_bonus_magic_resistance_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L48)).
- Уровень 10: +0.2s Infernal Blade Stun Duration — `special_bonus_unique_doom_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L49)).
- Уровень 15: +7% Scorched Earth Movement Speed — `special_bonus_unique_doom_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L50)).
- Уровень 15: +1.5% Infernal Blade Max HP As Damage — `special_bonus_unique_doom_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L51)).
- Уровень 20: -10s Doom Cooldown — `special_bonus_unique_doom_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L52)).
- Уровень 20: +66 Damage — `special_bonus_attack_damage_66` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L53)).
- Уровень 25: Doom applies Mute — `special_bonus_unique_doom_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L54)).
- Уровень 25: Permanent Scorched Earth with 66 Damage — `special_bonus_unique_doom_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L55)).

## Способности и дополнительные действия

### Devour
- ID: `doom_bringer_devour` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6216)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 66; mana: 66; range: 300 / 300 / 300 / 300; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- InstantKill; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Doom#Devour).
- AcquiresAbility; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Bounty; Caster/Single; base; 35 / 70 / 105 / 140 (bonus_gold); **untested**; AbilityDescription.
- SpellAmplification; Caster/Single; {'kind': 'Shard'}; 40 (bonus_spell_amp_pct); **contradicted**; AbilityDescription.
- AreaOfEffect; Caster/Single; {'kind': 'Shard'}; 15 (bonus_aoe_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 66 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L351) |
| AbilityManaCost | 66 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L320) |
| AbilityCastRange | 300 / 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L316) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L312) |
| AbilityCharges | 0 | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L341) |
| AbilityChargeRestoreTime | 0 | Shard : Delta 66 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L346) |
| bonus_gold | 35 / 70 / 105 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L326) |
| creep_level | 4 / 5 / 6 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L331) |
| hero_ability_steal_time | 99999 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L336) |
| can_target_ancient | — | Shard : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L356) |
| bonus_aoe_pct | 0 % | Shard : Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L360) |
| bonus_spell_amp_pct | 0 % | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L365) |

### Scorched Earth
- ID: `doom_bringer_scorched_earth` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6242)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 45 / 42 / 39 / 36; mana: 60 / 70 / 80 / 90; range: 666 / 666 / 666 / 666; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 20 / 30 / 40 / 50 (damage_per_second); duration=10 / 12 / 14 / 16 [duration]; area=666 / 666 / 666 / 666 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 7 / 8 / 9 / 10 (bonus_movement_speed_pct); duration=10 / 12 / 14 / 16 [duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 6.66 (bonus_health_regen); duration=10 / 12 / 14 / 16 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 / 42 / 39 / 36 | Talent special_bonus_unique_doom_11: Replace 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L437) |
| AbilityManaCost | 60 / 70 / 80 / 90 | Talent special_bonus_unique_doom_11: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L442) |
| AbilityCastRange | 666 / 666 / 666 / 666 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L427) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L423) |
| damage_per_second | 20 / 30 / 40 / 50 | Talent special_bonus_unique_doom_11: Replace 66 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L448) |
| damage_per_second_talent_tooltip | — | Talent special_bonus_unique_doom_11: Replace 66 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L453) |
| bonus_health_regen | 6.66 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L457) |
| radius | 666 / 666 / 666 / 666 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L461) |
| bonus_movement_speed_pct | 7 / 8 / 9 / 10 % | Talent special_bonus_unique_doom_6: Delta 7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L466) |
| duration | 10 / 12 / 14 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L471) |
| is_permanent | 0 | Talent special_bonus_unique_doom_11: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L472) |

### Infernal Blade
- ID: `doom_bringer_infernal_blade` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6251)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 35; range: 200; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.66 (ministun_duration); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 18 / 34 / 50 / 66 (burn_damage); duration=4 [burn_duration]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 0.5 / 1.75 / 3 / 4.25 (burn_damage_pct); duration=4 [burn_duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Doom#Infernal_Blade).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L499) |
| AbilityManaCost | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L500) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L501) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L502) |
| burn_damage | 18 / 34 / 50 / 66 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L506) |
| burn_damage_pct | 0.5 / 1.75 / 3 / 4.25 % | Talent special_bonus_unique_doom_1: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L510) |
| burn_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L515) |
| ministun_duration | 0.66 | Talent special_bonus_unique_doom_4: Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L519) |

### Devoured Ability
- ID: `doom_bringer_empty1` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6266)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Devoured Ability
- ID: `doom_bringer_empty2` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6268)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Doom
- ID: `doom_bringer_doom` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6259)
- Режим: UnitTarget; цель: Both / Hero / Basic; тип урона: Pure; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 140 / 130 / 120; mana: 150 / 200 / 250; range: 400; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Enemy/Single; base; —; **verified**; AbilityDescription.
- Silence; Enemy/Single; base; 12 / 14 / 16 (duration); **verified**; AbilityDescription.
- HealReduction; Enemy/Single; base; —; duration=12 / 14 / 16 [duration]; **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Single; base; 22 / 44 / 66 (damage); duration=12 / 14 / 16 [duration]; **verified**; AbilityDescription.
- Break; Enemy/Single; {'kind': 'Scepter'}; 12 / 14 / 16 (duration); **verified**; AbilityDescription.
- Mute; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_doom_10'} / 25; 12 / 14 / 16 (duration); **verified**; AbilityDescription.
- Silence; Enemy/Area; {'kind': 'Scepter'}; 12 / 14 / 16 (duration); area=350 [scepter_aura_radius]; **verified**; AbilityDescription.
- HealReduction; Enemy/Area; {'kind': 'Scepter'}; —; duration=12 / 14 / 16 [duration]; area=350 [scepter_aura_radius]; **verified**; AbilityDescription.
- DamageOverTime / Pure; Enemy/Area; {'kind': 'Scepter'}; 22 / 44 / 66 (damage); duration=12 / 14 / 16 [duration]; area=350 [scepter_aura_radius]; **verified**; AbilityDescription.
- Break; Enemy/Area; {'kind': 'Scepter'}; 12 / 14 / 16 (duration); area=350 [scepter_aura_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_doom_10'} / 25; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 140 / 130 / 120 | Talent special_bonus_unique_doom_9: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L574) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L557) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L548) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L547) |
| duration | 12 / 14 / 16 | Talent special_bonus_unique_doom_11: Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L563) |
| damage | 22 / 44 / 66 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L569) |
| deniable_pct | 25 / 25 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L573) |
| does_break | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L580) |
| does_mute | 0 | Talent special_bonus_unique_doom_10: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L585) |
| scepter_aura_radius | 0 | Scepter : Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L590) |

### Lvl ? Pain
- ID: `doom_bringer_lvl_pain` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6236)
- Режим: Passive; цель: — / —; тип урона: None; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 10 (bonus_damage_pct_base); area=66 [spread_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Doom#Lvl_?_Pain).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_damage_pct_base | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L391) |
| damage_debuff_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L396) |
| spread_radius | 66 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L397) |
| level_multiplier | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L402) |
| bonus_at_level_pct | 66 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_doom_bringer.txt#L403) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
