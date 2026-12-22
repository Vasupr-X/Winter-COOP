# Dawnbreaker

ID: 135 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=135), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Локальный бой связан с глобальной реакцией на положение союзника.
- **Свобода применения и контригра:** Оставаться на другой линии или вмешиваться; разрывать группу и учитывать задержку приземления.
- **Урок для кастомок:** Глобальная помощь — хороший способ создать зависимость между аренами.

## Исходные параметры (Valve API)
- STR 25 + 3.4; AGI 14 + 1.7; INT 20 + 2.
- HP 700; mana 315; атака 55–59; броня 4.3333335; MR 25; MS 300; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +20% Luminosity Critical Strike Damage — `special_bonus_unique_dawnbreaker_luminosity_crit` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L51)).
- Уровень 10: Celestial Hammer Trail Grants Movement Speed to Allies — `special_bonus_unique_dawnbreaker_celestial_hammer_targets_allies` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L52)).
- Уровень 15: +40% Celestial Hammer Trail/Hammer Damage — `special_bonus_unique_dawnbreaker_celestial_hammer_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L53)).
- Уровень 15: -20s Solar Guardian Cooldown — `special_bonus_unique_dawnbreaker_solar_guardian_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L54)).
- Уровень 20: +150 Solar Guardian Radius — `special_bonus_unique_dawnbreaker_solar_guardian_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L55)).
- Уровень 20: -1 Luminosity Attacks Required — `special_bonus_unique_dawnbreaker_luminosity_attack_count` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L56)).
- Уровень 25: -4s Starbreaker Cooldown — `special_bonus_unique_dawnbreaker_fire_wreath_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L57)).
- Уровень 25: +80% Celestial Hammer Cast Range/Speed — `special_bonus_unique_dawnbreaker_celestial_hammer_cast_range` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L58)).

## Способности и дополнительные действия

### Starbreaker
- ID: `dawnbreaker_fire_wreath` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11627)
- Режим: Point / CanSelfCast; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 17 / 15 / 13 / 11; mana: 110; range: 0; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Starbreaker).
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 3 (total_attacks); area=300 [swipe_radius]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 20 / 35 / 50 / 65 (swipe_damage); area=300 [swipe_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -100 (swipe_slow); duration=0.12 [sweep_stun_duration]; area=300 [swipe_radius]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 20 / 35 / 50 / 65 (smash_damage); area=300 [smash_radius]; **contradicted**; AbilityDescription.
- Stun; Enemy/Area; base; 0.6 / 0.8 / 1 / 1.2 (smash_stun_duration); area=300 [smash_radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 215 (movement_speed); duration=1.1 [duration]; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 0.2 (self_stun_duration); **verified**; AbilityDescription.
- Disarm; Caster/Single; base; 1.1 (duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Starbreaker).
- TrueStrike; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Starbreaker).
- DebuffImmunity; Caster/Single; {'kind': 'Shard'}; —; duration=1.1 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Shard'}; — (immunity_resist); duration=1.1 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 35 (shard_movement_penalty); duration=1.1 [duration]; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Shard'}; 215 (movement_speed); duration=1.1 [duration]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=300 [smash_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 15 / 13 / 11 | Talent special_bonus_unique_dawnbreaker_fire_wreath_cooldown: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L275) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L268) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L262) |
| duration | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L280) |
| swipe_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L281) |
| swipe_damage | 20 / 35 / 50 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L286) |
| smash_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L291) |
| smash_damage | 20 / 35 / 50 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L296) |
| movement_speed | 215 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L300) |
| total_attacks | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L301) |
| smash_stun_duration | 0.6 / 0.8 / 1 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L302) |
| sweep_stun_duration | 0.12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L307) |
| self_stun_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L308) |
| swipe_slow | -100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L309) |
| smash_distance_from_hero | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L310) |
| turn_rate | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L312) |
| shard_cast_point | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L313) |
| shard_movement_penalty | 0 % | Shard : Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L317) |
| immunity_resist | — % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L343) |

### Celestial Hammer
- ID: `dawnbreaker_celestial_hammer` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11650)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18 / 16 / 14 / 12; mana: 100 / 110 / 120 / 130; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Celestial_Hammer).
- Nuke / Magical; Enemy/Area; base; 50 / 80 / 110 / 140 (hammer_damage); area=200 [projectile_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 20 / 30 / 40 / 50 (burn_damage); duration=2.5 / 3 / 3.5 / 4 [flare_debuff_duration]; area=200 [flare_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Celestial_Hammer).
- MoveSpeed; Enemy/Area; base; 24 / 28 / 32 / 36 (move_slow); duration=2.5 / 3 / 3.5 / 4 [flare_debuff_duration]; area=200 [flare_radius]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_dawnbreaker_celestial_hammer_targets_allies'} / 10; 24 / 28 / 32 / 36 (move_slow); duration=2.5 / 3 / 3.5 / 4 [flare_debuff_duration]; area=200 [flare_radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Celestial_Hammer).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 / 16 / 14 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L369) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L373) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L365) |
| hammer_damage | 50 / 80 / 110 / 140 | Talent special_bonus_unique_dawnbreaker_celestial_hammer_damage: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L379) |
| projectile_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L384) |
| projectile_speed | 1600 | Talent special_bonus_unique_dawnbreaker_celestial_hammer_cast_range: Percent 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L389) |
| flare_debuff_duration | 2.5 / 3 / 3.5 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L394) |
| flare_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L398) |
| move_slow | 24 / 28 / 32 / 36 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L403) |
| targets_allies | 0 | Talent special_bonus_unique_dawnbreaker_celestial_hammer_targets_allies: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L408) |
| burn_damage | 20 / 30 / 40 / 50 | Talent special_bonus_unique_dawnbreaker_celestial_hammer_damage: Percent 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L413) |
| burn_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L418) |
| pause_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L419) |
| hammer_aoe_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L424) |
| travel_speed_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L425) |
| return_anim_distance_threshold | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L426) |
| range | 700 / 900 / 1100 / 1300 | Talent special_bonus_unique_dawnbreaker_celestial_hammer_cast_range: Percent 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L427) |

### Luminosity
- ID: `dawnbreaker_luminosity` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11667)
- Режим: Passive; цель: Friendly / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 125 / 150 / 175 / 200 (bonus_damage); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Lifesteal; Caster/Single; base; 35 / 40 / 45 / 50 (heal_pct); **verified**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Luminosity).
- Heal; Ally/Area; base; 35 / 40 / 45 / 50 (heal_pct); area=650 [heal_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L487) |
| attack_count | 3 | Talent special_bonus_unique_dawnbreaker_luminosity_attack_count: Delta -1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L496) |
| heal_radius | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L502) |
| heal_pct | 35 / 40 / 45 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L507) |
| heal_from_creeps | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L508) |
| bonus_damage | 125 / 150 / 175 / 200 % | Talent special_bonus_unique_dawnbreaker_luminosity_crit: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L509) |
| allied_healing_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L519) |

### Converge
- ID: `dawnbreaker_converge` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11643)
- Режим: NoTarget / NotLearnable / Immediate / RootDisables; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: None.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L469) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L470) |
| AbilityCastRange | 375 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L468) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L457) |

### Break of Dawn
- ID: `dawnbreaker_break_of_dawn` | слот 5 | innate, breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11606)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 8 (max_dmg_pct); **verified**; AbilityDescription.
- VisionRange; Caster/Single; base; 15 (max_vision_pct); **verified**; AbilityDescription.
- HealAmplification; Caster/Single; {'kind': 'Scepter'}; 8 (max_dmg_pct); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| day_threshold | 0.006 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L659) |
| max_dmg_pct | 8 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L660) |
| max_vision_pct | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L665) |
| heal_amp | 0 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L676) |

### Solar Guardian
- ID: `dawnbreaker_solar_guardian` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11599)
- Режим: Point / Channelled; цель: Friendly / Hero; тип урона: Magical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 110 / 100 / 90; mana: 150 / 200 / 250; range: 0; cast point: 0.1 / 0.1 / 0.1 / 0.1; channel: 1.7.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Solar_Guardian).
- TimeOfDay; —/—; base; —; duration=6 [daytime_duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 30 / 50 / 70 (base_damage); area=500 [radius]; **untested**; AbilityDescription.
- Heal; Ally/Area; base; 45 / 70 / 95 (base_heal); area=500 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 130 / 160 / 190 (land_damage); area=500 [radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 / 1.4 / 1.6 (land_stun_duration); area=500 [radius]; **untested**; AbilityDescription.
- Teleport; Caster/Single; base; —; **untested**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; duration=0.8 [airtime_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Solar_Guardian).
- Untargetable; Caster/Single; base; —; duration=0.8 [airtime_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Solar_Guardian).
- Disarm; Caster/Single; base; 0.8 (airtime_duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Dawnbreaker#Solar_Guardian).
- Interrupt; Enemy/Area; base; —; area=500 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 100 / 90 | Talent special_bonus_unique_dawnbreaker_solar_guardian_cooldown: Delta -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L570) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L560) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L551) |
| AbilityCastPoint | 0.1 / 0.1 / 0.1 / 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L552) |
| AbilityChannelTime | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L553) |
| scepter_aura_duration | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L576) |
| base_heal | 45 / 70 / 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L584) |
| radius | 500 | Talent special_bonus_unique_dawnbreaker_solar_guardian_radius: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L588) |
| base_damage | 30 / 50 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L594) |
| pulse_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L599) |
| land_damage | 130 / 160 / 190 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L600) |
| land_stun_duration | 1.2 / 1.4 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L605) |
| max_offset_distance | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L606) |
| scepter_channel_time | — | Scepter : Delta 1.7 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L607) |
| airtime_scepter_bonus | — | Scepter : Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L611) |
| airtime_scepter_movement_speed | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L615) |
| airtime_duration | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L616) |
| daytime_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L620) |

### dawnbreaker_land
- ID: `dawnbreaker_land` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L640)
- Режим: NoTarget / Immediate / Unrestricted / IgnoreSilence; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L640) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dawnbreaker.txt#L639) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
