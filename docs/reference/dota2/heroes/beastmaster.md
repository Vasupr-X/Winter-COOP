# Beastmaster

ID: 38 • Universal • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=38), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Beastmaster). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Охотник и управляемые существа расширяют присутствие на карте, давление и разведку.
- **Свобода применения и контригра:** Распределять внимание между героем, зверями и целью Roar; уничтожать призыв, ограничивать обзор.
- **Урок для кастомок:** Призывы должны иметь задачи кроме автоатаки.

## Исходные параметры (Valve API)
- STR 24 + 2.9; AGI 19 + 2.3; INT 16 + 1.9.
- HP 680; mana 267; атака 23–27; броня 2.1666667; MR 25; MS 305; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Durable, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +4 Armor — `special_bonus_armor_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L44)).
- Уровень 10: +1.5% Wild Axes Damage Amp Per Stack — `special_bonus_unique_beastmaster_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L45)).
- Уровень 15: +15 Movespeed to Beastmaster and his summons — `special_bonus_unique_beastmaster_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L46)).
- Уровень 15: +200 Primal Roar Cast Range — `special_bonus_unique_beastmaster_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L47)).
- Уровень 20: +30 Damage to Beastmaster and his summons — `special_bonus_unique_beastmaster_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L48)).
- Уровень 20: +300 Health to Beastmaster and his summons — `special_bonus_unique_beastmaster_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L49)).
- Уровень 25: No Wild Axes Cooldown — `special_bonus_unique_beastmaster_wild_axe_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L50)).
- Уровень 25: -20s Primal Roar Cooldown — `special_bonus_unique_beastmaster_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L51)).

## Способности и дополнительные действия

### Wild Axes
- ID: `beastmaster_wild_axes` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4319)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 8; mana: 65; range: 1500; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 45 / 85 / 125 / 165 (axe_damage); area=175 [radius]; **contradicted**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 4 / 5 / 6 / 7 (damage_amp); duration=10 / 11 / 12 / 13 [duration]; area=175 [radius]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Beastmaster#Wild_Axes).
- AttackModifier; —/—; {'kind': 'Shard'}; —; **contradicted**; AbilityDescription.
- DamageAmplification; Enemy/Single; {'kind': 'Shard'}; 4 / 5 / 6 / 7 (damage_amp); duration=10 / 11 / 12 / 13 [duration]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Beastmaster#Wild_Axes).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 | Talent special_bonus_unique_beastmaster_wild_axe_cooldown: Delta -8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L346) |
| AbilityManaCost | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L314) |
| AbilityCastRange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L306) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L307) |
| radius | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L320) |
| spread | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L325) |
| range | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L330) |
| axe_damage | 45 / 85 / 125 / 165 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L331) |
| duration | 10 / 11 / 12 / 13 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L336) |
| damage_amp | 4 / 5 / 6 / 7 % | Talent special_bonus_unique_beastmaster_9: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L341) |
| min_throw_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L351) |
| max_throw_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L352) |
| apply_debuff_on_attack | — | Shard : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L353) |

### Summon Razorback
- ID: `beastmaster_summon_razorback` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4328)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 30; mana: 60; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=60 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 10 / 18 / 26 / 34 (boar_moveslow_tooltip); duration=3 [boar_poison_duration_tooltip]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; —; duration=3 [boar_poison_duration_tooltip]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L419) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L393) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L386) |
| duration | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L400) |
| boar_base_max_health | 300 / 450 / 600 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L401) |
| boar_base_damage | 24 / 41 / 58 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L402) |
| boar_total_damage_tooltip | 24 / 41 / 58 / 75 | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L403) |
| boar_bonus_damage | 0 | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L409) |
| boar_base_xp_bounty | 60 / 70 / 80 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L414) |
| boar_base_movespeed | 320 / 330 / 340 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L415) |
| boar_moveslow_tooltip | 10 / 18 / 26 / 34 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L416) |
| boar_poison_duration_tooltip | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L417) |

### Summon Raptors
- ID: `beastmaster_summon_raptor` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4344)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 25; mana: 50; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; 2 (hawk_count); duration=25 [duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 70 / 110 / 150 / 190 (dive_damage); **contradicted**; AbilityDescription.
- Root; Enemy/Single; base; 0.4 / 0.6 / 0.8 / 1 (dive_root_duration); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L618) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L602) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L597) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L598) |
| duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L608) |
| hawk_spawn_interval | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L612) |
| hawk_base_max_health | 200 / 325 / 450 / 625 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L613) |
| hawk_base_gold_bounty | 30 / 40 / 50 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L614) |
| hawk_base_vision_range | 600 / 650 / 700 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L615) |
| hawk_base_xp_bounty | 40 / 50 / 60 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L616) |
| hawk_base_magic_resist | 30 / 40 / 50 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L617) |
| attack_radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L622) |
| hawk_count | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L627) |
| dive_damage | 70 / 110 / 150 / 190 | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L631) |
| dive_root_duration | 0.4 / 0.6 / 0.8 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L636) |
| roaming_radius | 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L637) |
| roaming_seconds_per_rotation | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L638) |
| hawk_base_attack_interval | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L639) |
| min_move_speed | 455 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L640) |
| max_move_speed | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L641) |

### Inner Beast
- ID: `beastmaster_inner_beast` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4357)
- Режим: Passive; цель: Friendly / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 7 (bonus_attack_speed); **verified**; AbilityDescription.
- AttackSpeed; Owned/Area; base; 7 (bonus_attack_speed); area=1200 [radius]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_beastmaster_2'} / 20; — (bonus_damage); **verified**; AbilityDescription.
- AttackDamage; Owned/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_beastmaster_2'} / 20; — (bonus_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L834) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L842) |
| bonus_attack_speed | 7 | HeroLevel : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L847) |
| bonus_damage | — | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L856) |

### Summon Ancient Thunderhide
- ID: `beastmaster_summon_thunderhide` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4336)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 60; mana: 100; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/—; base; —; **untested**; External.
- MoveSpeed; Enemy/—; base; —; duration=2 [thunderhide_slam_duration]; **untested**; AbilityDescription.
- AttackSpeed; Enemy/—; base; —; duration=2 [thunderhide_slam_duration]; **untested**; External.
- AttackDamage; Caster/Single; base; —; **untested**; AbilityDescription.
- AttackDamage; Owned/Single; base; —; **untested**; AbilityDescription.
- MaxHealth; Caster/Single; base; —; **untested**; AbilityDescription.
- MaxHealth; Owned/Single; base; —; **untested**; AbilityDescription.
- Bounty; Enemy/Single; base; 124 (thunderhide_base_xp_bounty); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L445) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L449) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L441) |
| thunderhide_base_max_health | 2100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L455) |
| thunderhide_base_damage | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L456) |
| thunderhide_total_damage_tooltip | 90 | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L457) |
| thunderhide_bonus_damage | 0 | Talent special_bonus_unique_beastmaster_2: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L463) |
| thunderhide_base_xp_bounty | 124 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L468) |
| thunderhide_base_movespeed | 355 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L469) |
| thunderhide_slam_spawn_cooldown | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L470) |
| thunderhide_slam_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L471) |

### Primal Roar
- ID: `beastmaster_primal_roar` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4371)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 90 / 75 / 60; mana: 100 / 125 / 150; range: 600; cast point: 0.5 / 0.5 / 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Beastmaster#Primal_Roar).
- Stun; Enemy/Single; base; 3 / 3.5 / 4 (duration); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 150 / 225 / 300 (damage); **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 150 / 225 / 300 (side_damage); area=300 [damage_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1 (push_duration); area=300 [damage_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Beastmaster#Primal_Roar).
- MoveSpeed; Enemy/Area; base; -60 (slow_movement_speed_pct); duration=3 / 3.5 / 4 [slow_duration]; area=300 [damage_radius]; **contradicted**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -60 (slow_attack_speed_pct); duration=3 / 3.5 / 4 [slow_duration]; area=300 [damage_radius]; **contradicted**; AbilityDescription.
- Knockback; Enemy/Area; base; 450 (push_distance); area=300 [damage_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 40 (movement_speed); duration=2 [movement_speed_duration]; **verified**; AbilityDescription.
- MoveSpeed; Owned/Single; base; 40 (movement_speed); duration=2 [movement_speed_duration]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=300 [damage_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 75 / 60 | Talent special_bonus_unique_beastmaster_7: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L945) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L896) |
| AbilityCastRange | 600 | Talent special_bonus_unique_beastmaster_4: Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L939) |
| AbilityCastPoint | 0.5 / 0.5 / 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L887) |
| duration | 3 / 3.5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L910) |
| damage | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L911) |
| side_damage | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L916) |
| damage_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L921) |
| slow_movement_speed_pct | -60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L928) |
| slow_attack_speed_pct | -60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L929) |
| push_distance | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L930) |
| push_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L935) |
| slow_duration | 3 / 3.5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L936) |
| movement_speed | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L937) |
| movement_speed_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_beastmaster.txt#L938) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
