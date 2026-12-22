# Alchemist

ID: 73 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=73), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Alchemist). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Экономическое преимущество становится временем: более ранние предметы важнее равного обмена в поздней игре.
- **Свобода применения и контригра:** Фарм против раннего давления; мешать доступу к ресурсам, пережить пик Chemical Rage.
- **Урок для кастомок:** Ускоренное накопление ресурсов с альтернативой передаче силы союзникам.

## Исходные параметры (Valve API)
- STR 23 + 2.7; AGI 19 + 1.5; INT 25 + 1.8.
- HP 660; mana 375; атака 50–56; броня 3.1666667; MR 25; MS 290; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Durable, Disabler, Initiator, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1% Corrosive Weaponry Slow / Damage Reduction Per Stack — `special_bonus_unique_alchemist_weaponry_power` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L44)).
- Уровень 10: +150 Unstable Concoction Radius — `special_bonus_unique_alchemist` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L45)).
- Уровень 15: +1 Acid Spray Armor Reduction — `special_bonus_unique_alchemist_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L46)).
- Уровень 15: Greevil's Greed provides +3 Damage per stack — `special_bonus_unique_alchemist_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L47)).
- Уровень 20: -0.1s Chemical Rage Base Attack Time — `special_bonus_unique_alchemist_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L48)).
- Уровень 20: +400 Unstable Concoction Max Damage — `special_bonus_unique_alchemist_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L49)).
- Уровень 25: +50 Chemical Rage Movement Speed — `special_bonus_unique_alchemist_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L50)).
- Уровень 25: +50 Chemical Rage Regeneration — `special_bonus_unique_alchemist_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L51)).

## Способности и дополнительные действия

### Acid Spray
- ID: `alchemist_acid_spray` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6621)
- Режим: Point / Aoe; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 21; mana: 120; range: 900; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Physical; Enemy/Area; base; 25 / 30 / 35 / 40 (damage); duration=15 [duration]; area=350 / 400 / 450 / 500 [radius]; **verified**; AbilityDescription.
- Armor; Enemy/Area; base; 3 / 4 / 5 / 6 (armor_reduction); duration=15 [duration]; area=350 / 400 / 450 / 500 [radius]; **verified**; AbilityDescription.
- TriggersAbility / alchemist_corrosive_weaponry; Enemy/Area; base; —; area=350 / 400 / 450 / 500 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Acid_Spray).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L346) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L350) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L342) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L341) |
| radius | 350 / 400 / 450 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L356) |
| duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L361) |
| damage | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L362) |
| armor_reduction | 3 / 4 / 5 / 6 | Talent special_bonus_unique_alchemist_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L367) |
| tick_rate | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L377) |

### Unstable Concoction
- ID: `alchemist_unstable_concoction` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6631)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 17; mana: 100; range: 775; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 150 / 220 / 290 / 360 (max_damage); area=250 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1.7 / 2.2 / 2.7 / 3.2 (max_stun); area=250 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 4 / 8 / 12 / 16 (move_speed); **verified**; AbilityDescription.
- Nuke / Physical; Caster/Single; base; 150 / 220 / 290 / 360 (max_damage); **verified**; AbilityDescription.
- Stun; Caster/Single; base; 1.7 / 2.2 / 2.7 / 3.2 (max_stun); **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Unstable_Concoction).
- TriggersAbility / alchemist_corrosive_weaponry; Enemy/Area; base; —; area=250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Unstable_Concoction).
- Interrupt; Enemy/Area; base; —; area=250 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L404) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L408) |
| AbilityCastRange | 775 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L399) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L400) |
| brew_time | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L414) |
| brew_explosion | 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L419) |
| min_stun | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L424) |
| max_stun | 1.7 / 2.2 / 2.7 / 3.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L429) |
| max_damage | 150 / 220 / 290 / 360 | Talent special_bonus_unique_alchemist_2: Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L435) |
| radius | 250 | Talent special_bonus_unique_alchemist: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L441) |
| move_speed | 4 / 8 / 12 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L447) |

### Corrosive Weaponry
- ID: `alchemist_corrosive_weaponry` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6673)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 2.5 / 3 / 3.5 / 4 (slow_per_stack); duration=4 [debuff_duration]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Single; base; 2.5 / 3 / 3.5 / 4 (attack_dmg_per_stack); duration=4 [debuff_duration]; **verified**; ClientTest.
- Stackable / Max:max_stacks; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| max_stacks | 7 / 10 / 13 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L669) |
| debuff_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L670) |
| slow_per_stack | 2.5 / 3 / 3.5 / 4 | Talent special_bonus_unique_alchemist_weaponry_power: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L671) |
| attack_dmg_per_stack | 2.5 / 3 / 3.5 / 4 | Talent special_bonus_unique_alchemist_weaponry_power: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L677) |
| stacks_per_attack | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L683) |
| one_tooltip | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L684) |

### Berserk Potion
- ID: `alchemist_berserk_potion` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6684)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: None.
- Valve API: присутствует.
- API CD: 35; mana: 75; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Ally/Single; base; —; **verified**; AbilityDescription.
- AttackSpeed; Ally/Single; base; 50 (attack_speed); duration=15 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 30 (move_speed); duration=15 [duration]; **verified**; AbilityDescription.
- HealthRegen; Ally/Single; base; 40 (hp_regen); duration=15 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L304) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L308) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L297) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L298) |
| duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L314) |
| attack_speed | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L315) |
| hp_regen | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L316) |
| projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L317) |
| move_speed | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L318) |

### Greevil's Greed
- ID: `alchemist_goblins_greed` | слот 5 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6643)
- Режим: Passive; цель: Friendly / Hero / SelfUnit; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Bounty; Caster/Single; base; 2 (bonus_gold_tooltip); **untested**; AbilityDescription.
- Bounty; Caster/Single; base; 2 (bounty_multiplier); **untested**; AbilityDescription.
- Stackable / Max:bonus_gold_cap_tooltip; —/—; base; —; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_alchemist_7'} / 15; — (damage); **verified**; AbilityDescription.
- GrantsItem; Ally/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Scepter'}; 20 (scepter_bonus_damage); **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- Bounty; Caster/Single; base; 2 (bonus_bonus_gold); duration=40 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L525) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L526) |
| duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L534) |
| bonus_gold | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L536) |
| bonus_gold_tooltip | 2 | Scepter : Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L537) |
| bonus_bonus_gold | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L544) |
| bonus_gold_per_scepter | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L545) |
| bounty_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L546) |
| damage | — | Talent special_bonus_unique_alchemist_7: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L547) |
| bonus_gold_cap | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L552) |
| bonus_gold_cap_tooltip | 16 | Scepter : Delta 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L553) |
| scepter_bonus_damage | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L561) |

### Chemical Rage
- ID: `alchemist_chemical_rage` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6655)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 60; mana: 50 / 75 / 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Chemical_Rage).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Chemical_Rage).
- Transformation; Caster/Single; base; —; duration=30 [duration]; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 0.35 (transformation_time); **verified**; [Liquipedia](https://liquipedia.net/dota2/Alchemist#Chemical_Rage).
- BaseAttackTime; Caster/Single; base; 1.2 / 1.1 / 1 (base_attack_time); duration=30 [duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 50 / 85 / 120 (bonus_health_regen); duration=30 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 20 / 30 / 40 (bonus_movespeed); duration=30 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L618) |
| AbilityManaCost | 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L622) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L613) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L628) |
| transformation_time | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L629) |
| base_attack_time | 1.2 / 1.1 / 1 | Talent special_bonus_unique_alchemist_8: Delta -0.1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L630) |
| bonus_health_regen | 50 / 85 / 120 | Talent special_bonus_unique_alchemist_4: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L637) |
| bonus_movespeed | 20 / 30 / 40 | Talent special_bonus_unique_alchemist_6: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L643) |

### Unstable Concoction Throw
- ID: `alchemist_unstable_concoction_throw` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L6628)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 775 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L475) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L476) |
| brew_time | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L487) |
| min_stun | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L488) |
| max_stun | 1.75 / 2.25 / 2.75 / 3.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L489) |
| max_damage | 150 / 220 / 290 / 360 | Talent special_bonus_unique_alchemist_2: Delta 400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L491) |
| projectile_speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L496) |
| midair_explosion_radius | 250 | Talent special_bonus_unique_alchemist: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L497) |
| brew_explosion | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_alchemist.txt#L503) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
