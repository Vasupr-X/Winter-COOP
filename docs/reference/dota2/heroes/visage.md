# Visage

ID: 92 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=92), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Visage). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Герой и фамильяры — распределённый организм, связь защиты и нападения.
- **Свобода применения и контригра:** Выбирать разделение или близость, использовать каменную форму; атаковать уязвимые сущности.
- **Урок для кастомок:** Призывы с разной функцией и реальной ценой потери создают целостность.

## Исходные параметры (Valve API)
- STR 22 + 2.8; AGI 12 + 1.3; INT 22 + 2.6.
- HP 640; mana 339; атака 21–31; броня 2; MR 25; MS 285; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Durable, Disabler, Pusher. Facets в API: 0.

## Таланты
- Уровень 10: -1s Soul Assumption Cooldown — `special_bonus_unique_visage_soul_assumption_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L53)).
- Уровень 10: +6 Visage and Familiars Base Damage — `special_bonus_unique_visage_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L54)).
- Уровень 15: +2s Grave Chill Duration — `special_bonus_unique_visage_grave_chill_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L55)).
- Уровень 15: Soul Assumption Hits 3 Targets — `special_bonus_unique_visage_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L56)).
- Уровень 20: +30 Soul Assumption Damage Per Charge — `special_bonus_unique_visage_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L57)).
- Уровень 20: +1 Armor Corruption to Visage and Familiars — `special_bonus_unique_visage_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L58)).
- Уровень 25: -2s Gravekeeper's Cloak Recovery Time — `special_bonus_unique_visage_cloak_recovery_time` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L59)).
- Уровень 25: +1 Familiar — `special_bonus_unique_visage_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L60)).

## Способности и дополнительные действия

### Grave Chill
- ID: `visage_grave_chill` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8129)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 75; range: 625; cast point: 0.2 / 0.2 / 0.2 / 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 12 / 18 / 24 / 30 (movespeed_bonus); duration=5 [chill_duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 40 / 50 / 60 / 70 (attackspeed_bonus); duration=5 [chill_duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 12 / 18 / 24 / 30 (movespeed_bonus); duration=5 [chill_duration]; **verified**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 40 / 50 / 60 / 70 (attackspeed_bonus); duration=5 [chill_duration]; **verified**; AbilityDescription.
- MoveSpeed; Owned/Area; base; 12 / 18 / 24 / 30 (movespeed_bonus); duration=5 [chill_duration]; area=900 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Owned/Area; base; 40 / 50 / 60 / 70 (attackspeed_bonus); duration=5 [chill_duration]; area=900 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L249) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L239) |
| AbilityCastRange | 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L243) |
| AbilityCastPoint | 0.2 / 0.2 / 0.2 / 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L231) |
| chill_duration | 5 | Talent special_bonus_unique_visage_grave_chill_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L251) |
| movespeed_bonus | 12 / 18 / 24 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L256) |
| attackspeed_bonus | 40 / 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L257) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L258) |

### Soul Assumption
- ID: `visage_soul_assumption` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8140)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 4; mana: 110; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 20 (soul_base_damage); **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_visage_3'} / 15; 20 (soul_base_damage); **contradicted**; AbilityDescription.
- Stackable / Max:stack_limit; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 4 | Talent special_bonus_unique_visage_soul_assumption_cooldown: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L314) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L304) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L308) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L296) |
| bolt_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L319) |
| soul_base_damage | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L320) |
| soul_charge_damage | 70 | Talent special_bonus_unique_visage_4: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L321) |
| stack_limit | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L342) |
| stack_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L343) |
| damage_limit | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L344) |
| radius | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L349) |
| damage_min | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L354) |
| damage_max | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L355) |
| target_count | 1 | Talent special_bonus_unique_visage_3: Replace 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L356) |

### Gravekeeper's Cloak
- ID: `visage_gravekeepers_cloak` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8153)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction; Caster/Single; base; 8 / 12 / 16 / 20 (damage_reduction); **verified**; AbilityDescription.
- DamageReduction; Owned/Area; base; 8 / 12 / 16 / 20 (damage_reduction); area=900 [radius]; **untested**; AbilityDescription.
- Stackable / Max:max_layers; —/—; base; —; **contradicted**; AbilityDescription.
- TriggersAbility / visage_summon_familiars_stone_form; Enemy/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Invulnerability; Caster/Single; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.
- HealthRegen; Caster/Single; {'kind': 'Shard'}; — (shard_hp_restoration_pct); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Visage#Gravekeeper's_Cloak).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| max_layers | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L381) |
| damage_reduction | 8 / 12 / 16 / 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L385) |
| recovery_time | 7 / 6 / 5 / 4 | Talent special_bonus_unique_visage_cloak_recovery_time: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L389) |
| minimum_damage | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L394) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L396) |
| max_damage_reduction | 32 / 48 / 64 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L401) |
| shard_hp_restoration_pct | — % | Shard : Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L408) |
| shard_cooldown | — | Shard : Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L412) |
| shard_manacost | — | Shard : Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L416) |

### Stone Form
- ID: `visage_stone_form_self_cast` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8208)
- Режим: NotLearnable / NoTarget / Immediate / IgnoreChannel / IgnoreSilence / IgnoreInvisible; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 100 / 140 (stun_damage); area=375 [stun_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 / 1 / 1.2 (stun_duration); area=375 [stun_radius]; **verified**; AbilityDescription.
- Invulnerability; Owned/Single; base; —; duration=6 [stone_duration]; **verified**; AbilityDescription.
- HealthRegen; Owned/Single; base; 150 / 175 / 200 (hp_regen); duration=6 [stone_duration]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=375 [stun_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Visage#Stone_Form).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L641) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L645) |
| AbilityCastRange | 0 | Facet special_bonus_facet_visage_faithful_followers: Replace 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L661) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L637) |
| stun_radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L651) |
| stun_delay | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L656) |
| stun_damage | 60 / 100 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L657) |
| stun_duration | 0.8 / 1 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L658) |
| stone_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L659) |
| hp_regen | 150 / 175 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L660) |

### Silent as the Grave
- ID: `visage_silent_as_the_grave` | слот 5 | innate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8216)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 45.5; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 12 (movespeed_bonus); duration=20 [flight_duration]; **verified**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 12 (movespeed_bonus); duration=20 [flight_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Visage#Silent_as_the_Grave).
- Flying; Caster/Single; base; —; duration=20 [flight_duration]; **verified**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Visage#Silent_as_the_Grave).
- AttackDamage; Caster/Single; base; 10 (bonus_damage); duration=2 [bonus_duration]; **verified**; AbilityDescription.
- AttackDamage; Owned/Single; base; 10 (bonus_damage); duration=2 [bonus_duration]; **verified**; AbilityDescription.
- Invisibility; Caster/Single; {'kind': 'Scepter'}; —; duration=30 [flight_duration]; **verified**; AbilityDescription.
- Invisibility; Owned/Single; {'kind': 'Scepter'}; —; duration=30 [flight_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45.5 | HeroLevel : Delta -0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L580) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L573) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L566) |
| flight_duration | 20 | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L585) |
| movespeed_bonus | 12 % | Scepter : Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L590) |
| bonus_duration | 2 | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L596) |
| bonus_damage | 10 % | Scepter : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L601) |
| invis | 0 | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L607) |

### Summon Familiars
- ID: `visage_summon_familiars` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8171)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 120 / 110 / 100; mana: 150 / 150 / 150; range: 0; cast point: 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; 2 (familiar_count); **verified**; AbilityDescription.
- Bounty; Enemy/Single; base; 100 (familiar_bounty); **untested**; AbilityDescription.
- Teleport; Owned/Single; base; —; duration=4 [recall_duration]; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_visage_7'} / 10; 6 (visage_base_damage); **contradicted**; AbilityDescription.
- Armor; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_visage_1'} / 20; 1 (armor_reduction_per_hit); duration=10 [armor_reduction_duration]; **verified**; AbilityDescription.
- AffectsBuildings; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_visage_1'} / 20; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Visage#Hero_Model).
- CooldownReset; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Visage#Summon_Familiars).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 / 110 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L448) |
| AbilityManaCost | 150 / 150 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L452) |
| AbilityCastPoint | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L443) |
| familiar_hp | 450 / 600 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L458) |
| familiar_armor | 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L463) |
| familiar_attack_range | 180 | Facet special_bonus_facet_visage_faithful_followers: Delta 170 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L468) |
| familiar_base_movespeed | 430 | Facet special_bonus_facet_visage_faithful_followers: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L473) |
| familiar_bounty | 100 | Facet special_bonus_facet_visage_faithful_followers: Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L478) |
| familiar_attack_damage | 25 / 50 / 75 | Talent special_bonus_unique_visage_7: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L487) |
| visage_base_damage | 0 | Talent special_bonus_unique_visage_7: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L493) |
| familiar_count | 2 | Talent special_bonus_unique_visage_6: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L504) |
| armor_reduction_per_hit | 0 | Talent special_bonus_unique_visage_1: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L509) |
| armor_reduction_duration | 0 | Talent special_bonus_unique_visage_1: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L514) |
| back_distance | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L525) |
| side_distance | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L526) |
| return_distance | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L527) |
| recall_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L531) |
| max_distance | 3500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L532) |
| attack_range_buffer | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L537) |
| additional_target_search_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L538) |

### Stone Form
- ID: `visage_summon_familiars_stone_form` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8201)
- Режим: NotLearnable / NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 60 / 100 / 140 (stun_damage); area=375 [stun_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.8 / 1 / 1.2 (stun_duration); area=375 [stun_radius]; **verified**; AbilityDescription.
- Invulnerability; Owned/Single; base; —; duration=6 [stone_duration]; **contradicted**; AbilityDescription.
- HealthRegen; Owned/Single; base; 150 / 175 / 200 (hp_regen); duration=6 [stone_duration]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=375 [stun_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L688) |
| AbilityCastRange | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L680) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L681) |
| stun_radius | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L694) |
| stun_delay | 0.55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L699) |
| stun_damage | 60 / 100 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L700) |
| stun_duration | 0.8 / 1 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L701) |
| stone_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L702) |
| hp_regen | 150 / 175 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_visage.txt#L703) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
