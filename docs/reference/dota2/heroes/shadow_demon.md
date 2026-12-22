# Shadow Demon

ID: 79 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=79), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Изоляция, копии и накопление яда с ручным решением о детонации.
- **Свобода применения и контригра:** Спасение или атакующее изгнание, длительность накопления; разрывать контакт.
- **Урок для кастомок:** Неопределённость момента активации создаёт осмысленные решения.

## Исходные параметры (Valve API)
- STR 23 + 2.6; AGI 18 + 2.2; INT 22 + 3.6.
- HP 660; mana 339; атака 51–55; броня 3; MR 25; MS 290; BAT 1.7; range 500. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Initiator, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +15% Shadow Poison Damage — `special_bonus_unique_shadow_demon_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L46)).
- Уровень 10: +8 Strength — `special_bonus_strength_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L47)).
- Уровень 15: +20 Movement Speed — `special_bonus_movement_speed_20` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L48)).
- Уровень 15: -1s Shadow Poison Cooldown — `special_bonus_unique_shadow_demon_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L49)).
- Уровень 20: +15% Disseminate Shared Damage — `special_bonus_unique_shadow_demon_disseminate_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L50)).
- Уровень 20: -20s Demonic Purge Cooldown — `special_bonus_unique_shadow_demon_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L51)).
- Уровень 25: Demonic Purge Applies Shadow Poison — `special_bonus_unique_shadow_demon_purge_poison` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L52)).
- Уровень 25: 2 Charges of Disruption — `special_bonus_unique_shadow_demon_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L53)).

## Способности и дополнительные действия

### Disruption
- ID: `shadow_demon_disruption` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7678)
- Режим: UnitTarget; цель: FriendlyAndEnemy / Hero; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 26 / 24 / 22 / 20; mana: 120; range: 675; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Banish; Enemy/Single; base; 2.75 (disruption_duration); **verified**; AbilityDescription.
- Banish; Ally/Single; base; 2.75 (disruption_duration); **verified**; AbilityDescription.
- Banish; Caster/Single; base; 2.75 (disruption_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon#Disruption).
- Illusion / Controllable; Caster/Single; base; —; duration=8 / 10 / 12 / 14 [illusion_duration]; **verified**; AbilityDescription.
- TriggersAbility / shadow_demon_menace; Owned/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon#Disruption).
- Bounty; Enemy/Single; base; 2 (illusion_bounty_growth); **untested**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon#Disruption).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 24 / 22 / 20 | Talent special_bonus_unique_shadow_demon_7: Replace 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L279) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L258) |
| AbilityCastRange | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L253) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L254) |
| AbilityCharges | — | Talent special_bonus_unique_shadow_demon_7: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L284) |
| AbilityChargeRestoreTime | 26 / 24 / 22 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L289) |
| AbilityDuration | 2.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L249) |
| disruption_duration | 2.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L264) |
| illusion_duration | 8 / 10 / 12 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L268) |
| illusion_outgoing_damage | -80 / -70 / -60 / -50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L269) |
| illusion_outgoing_tooltip | 20 / 30 / 40 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L270) |
| illusion_flat_damage | 15 / 30 / 45 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L271) |
| illusion_incoming_damage | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L277) |
| tooltip_total_illusion_incoming_damage | 300 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L278) |
| illusion_bounty_growth | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L291) |

### Disseminate
- ID: `shadow_demon_disseminate` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7715)
- Режим: UnitTarget / Aoe; цель: Both / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 26 / 22 / 18 / 14; mana: 100; range: 700 / 775 / 850 / 925; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReflection; Enemy/Area; base; 16 / 24 / 32 / 40 (damage_reflection_pct); duration=6 [duration]; area=675 [radius]; **contradicted**; AbilityDescription.
- DamageAmplification; Enemy/Single; base; 16 / 24 / 32 / 40 (damage_reflection_pct); duration=6 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon#Disseminate).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 22 / 18 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L601) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L610) |
| AbilityCastRange | 700 / 775 / 850 / 925 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L605) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L606) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L616) |
| damage_reflection_pct | 16 / 24 / 32 / 40 % | Talent special_bonus_unique_shadow_demon_disseminate_damage: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L623) |
| radius | 675 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L628) |

### Shadow Poison
- ID: `shadow_demon_shadow_poison` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7687)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 2.5; mana: 40; range: 1500; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 24 / 36 / 48 / 60 (hit_damage); area=200 [radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 24 / 36 / 48 / 60 (stack_damage); area=200 [radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=300 [vision_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Shadow_Demon#Shadow_Poison).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 2.5 | Talent special_bonus_unique_shadow_demon_3: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L440) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L400) |
| AbilityCastRange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L395) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L396) |
| AbilityDuration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L391) |
| stack_damage | 24 / 36 / 48 / 60 | Talent special_bonus_unique_shadow_demon_4: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L413) |
| max_multiply_stacks | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L418) |
| bonus_stack_damage | 60 | Talent special_bonus_unique_shadow_demon_4: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L419) |
| radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L424) |
| vision_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L429) |
| speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L434) |
| hit_damage | 24 / 36 / 48 / 60 | Talent special_bonus_unique_shadow_demon_4: Percent 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L435) |

### Shadow Poison Release
- ID: `shadow_demon_shadow_poison_release` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7696)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L466) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L461) |

### Demonic Cleanse
- ID: `shadow_demon_demonic_cleanse` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7708)
- Режим: UnitTarget / NotLearnable; цель: Friendly / Hero / Basic; тип урона: —; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 40; mana: 150; range: 800; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Ally/Single; base; —; duration=5 [AbilityDuration]; **verified**; AbilityDescription.
- Heal; Ally/Single; base; 425 (purge_damage); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L562) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L573) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L567) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L568) |
| AbilityDuration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L561) |
| purge_damage | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L579) |

### Demonic Purge
- ID: `shadow_demon_demonic_purge` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7698)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 70 / 65 / 60; mana: 150 / 175 / 200; range: 800; cast point: 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Enemy/Single; base; —; duration=5 [AbilityDuration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (max_slow); duration=5 [AbilityDuration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 300 / 425 / 550 (purge_damage); **verified**; AbilityDescription.
- Break; Enemy/Single; {'kind': 'Scepter'}; 5 (AbilityDuration); **verified**; AbilityDescription.
- TriggersAbility / shadow_demon_shadow_poison; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_shadow_demon_purge_poison'} / 25; 1 (apply_poison_stacks); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 / 65 / 60 | Talent special_bonus_unique_shadow_demon_9: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L515) |
| AbilityManaCost | 150 / 175 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L504) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L498) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L499) |
| AbilityDuration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L494) |
| purge_damage | 300 / 425 / 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L507) |
| max_charges | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L511) |
| charge_restore_time | — | Scepter : PerLevel —; Talent special_bonus_unique_shadow_demon_9: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L520) |
| max_slow | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L525) |
| min_slow | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L529) |
| apply_poison_stacks | 0 | Talent special_bonus_unique_shadow_demon_purge_poison: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L533) |

### Menace
- ID: `shadow_demon_menace` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L7737)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Enemy/Single; base; 1.9 (stack); duration=8 [duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| stack | 1.9 % | HeroLevel : Delta 0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L652) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_shadow_demon.txt#L657) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
