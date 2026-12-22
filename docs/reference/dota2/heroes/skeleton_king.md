# Wraith King

ID: 42 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=42), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Wraith_King). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Смерть перестаёт быть окончательным условием поражения; призывы поддерживают давление.
- **Свобода применения и контригра:** Выбирать размен жизни и позицию возрождения; исчерпывать доступные жизни и отступать.
- **Урок для кастомок:** Альтернативное состояние поражения позволяет выделить танка без голых HP.

## Исходные параметры (Valve API)
- STR 22 + 2.8; AGI 16 + 1.5; INT 16 + 1.4.
- HP 640; mana 267; атака 62–64; броня 2.6666667; MR 25; MS 310; BAT 1.8; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Support, Durable, Disabler, Initiator. Facets в API: 0.

## Таланты
- Уровень 10: +8% Vampiric Spirit Lifesteal — `special_bonus_unique_wraith_king_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L46)).
- Уровень 10: +2s Wraithfire Blast Slow Duration — `special_bonus_unique_wraith_king_facet_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L47)).
- Уровень 15: +0.4s Wraithfire Blast Stun Duration — `special_bonus_unique_wraith_king_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L48)).
- Уровень 15: +300 Health — `special_bonus_hp_300` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L49)).
- Уровень 20: +40 Attack Speed — `special_bonus_attack_speed_40` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L50)).
- Уровень 20: +5 Bone Guard Skeletons Spawned — `special_bonus_unique_wraith_king_facet_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L51)).
- Уровень 25: -2s Mortal Strike Cooldown — `special_bonus_unique_wraith_king_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L52)).
- Уровень 25: Reincarnation Casts Wraithfire Blast — `special_bonus_unique_wraith_king_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L53)).

## Способности и дополнительные действия

### Wraithfire Blast
- ID: `skeleton_king_hellfire_blast` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2233)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 95 / 110 / 125 / 140; range: 525; cast point: 0.35 / 0.35 / 0.35 / 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 80 / 100 / 120 / 140 (damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 1.2 / 1.4 / 1.6 / 1.8 (blast_stun_duration); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 20 / 40 / 60 / 80 (blast_dot_damage); duration=2 [blast_dot_duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; -20 (blast_slow); duration=2 [blast_dot_duration]; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L392) |
| AbilityManaCost | 95 / 110 / 125 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L399) |
| AbilityCastRange | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L387) |
| AbilityCastPoint | 0.35 / 0.35 / 0.35 / 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L388) |
| blast_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L410) |
| blast_stun_duration | 1.2 / 1.4 / 1.6 / 1.8 | Talent special_bonus_unique_wraith_king_11: Delta 0.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L411) |
| blast_dot_duration | 2 | Talent special_bonus_unique_wraith_king_facet_1: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L417) |
| blast_slow | -20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L423) |
| damage | 80 / 100 / 120 / 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L425) |
| blast_dot_damage | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L430) |

### Bone Guard
- ID: `skeleton_king_bone_guard` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2243)
- Режим: NoTarget; цель: Friendly / —; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 45; mana: 70 / 85 / 100 / 115; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; —; duration=40 [skeleton_duration]; **contradicted**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L468) |
| AbilityManaCost | 70 / 85 / 100 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L455) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L454) |
| skeleton_duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L463) |
| max_skeleton_charges | 3 / 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L473) |
| min_skeleton_spawn | 0 | Talent special_bonus_unique_wraith_king_facet_3: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L474) |
| spawn_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L479) |
| reincarnate_time | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L480) |
| gold_bounty | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L481) |
| xp_bounty | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L482) |
| skeleton_damage_tooltip | 34 / 39 / 43 / 49 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L484) |
| talent_skeleton_damage | 0 / 5 / 10 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L490) |
| skeleton_building_damage_reduction | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L496) |
| skeleton_bonus_hero_damage | 24 / 28 / 32 / 36 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L497) |
| skeleton_charges_per_hero_multiplier | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L499) |

### Mortal Strike
- ID: `skeleton_king_mortal_strike` | слот 3 | breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2263)
- Режим: Passive; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 5; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 160 / 200 / 240 / 280 (crit_mult); **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Pure; Enemy/Single; {'kind': 'Shard'}; — (curse_damage_pct); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 5 | Talent special_bonus_unique_wraith_king_10: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L584) |
| crit_mult | 160 / 200 / 240 / 280 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L579) |
| wraith_cd_mult | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L580) |
| curse_damage_pct | — % | Shard : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L590) |
| curse_delay | — | Shard : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L595) |

### Vampiric Spirit
- ID: `skeleton_king_vampiric_spirit` | слот 4 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2286)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Lifesteal; Caster/Single; base; 20 (vampiric_aura); **contradicted**; AbilityDescription.
- Lifesteal; Owned/Single; base; 20 (vampiric_aura); **untested**; [Liquipedia](https://liquipedia.net/dota2/Wraith_King#Vampiric_Spirit).
- DeathPrevention; Caster/Single; base; —; duration=4.25 [duration]; **untested**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; duration=4.25 [duration]; **untested**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 55 (scepter_attack_speed); duration=4.25 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 20 (scepter_move_speed_pct); duration=4.25 [duration]; **untested**; AbilityDescription.
- DeathPrevention; Ally/Area; {'kind': 'Scepter'}; —; duration=5.25 [duration]; area=— [scepter_aura_radius]; **untested**; AbilityDescription.
- Phase; Ally/Area; {'kind': 'Scepter'}; —; duration=5.25 [duration]; area=— [scepter_aura_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Wraith_King#Vampiric_Spirit).
- UnobstructedMovement; Ally/Area; {'kind': 'Scepter'}; —; duration=5.25 [duration]; area=— [scepter_aura_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Wraith_King#Vampiric_Spirit).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| vampiric_aura | 20 % | HeroLevel : Delta 0.5; Talent special_bonus_unique_wraith_king_2: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L693) |
| duration | 4.25 | HeroLevel : Delta 0.25; Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L699) |
| scepter_attack_speed | 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L706) |
| scepter_move_speed_pct | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L710) |
| scepter_aura_radius | — | Scepter : Delta 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L714) |

### Reincarnation
- ID: `skeleton_king_reincarnation` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2268)
- Режим: UnitTarget / CanSelfCast; цель: Friendly / Hero; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 180 / 150 / 120; mana: 220 / 110 / 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reincarnation; Caster/Single; base; 3 / 3 / 3 (reincarnate_time); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -75 (movespeed); duration=4 [slow_duration]; area=600 [slow_radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -75 (attackslow); duration=4 [slow_duration]; area=600 [slow_radius]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; 2 / 3 / 4 (shard_skeleton_count); **contradicted**; AbilityDescription.
- TriggersAbility / skeleton_king_hellfire_blast; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_wraith_king_4'} / 25; —; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=3 / 3 / 3 [reincarnate_time]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Wraith_King#Reincarnation).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 180 / 150 / 120 | Scepter : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L666) |
| AbilityManaCost | 220 / 110 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L650) |
| reincarnate_time | 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L641) |
| slow_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L642) |
| movespeed | -75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L647) |
| attackslow | -75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L648) |
| slow_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L649) |
| shard_skeleton_count | 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L661) |
| trigger_wraithfire_blast | — | Talent special_bonus_unique_wraith_king_4: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_skeleton_king.txt#L671) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41d / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
