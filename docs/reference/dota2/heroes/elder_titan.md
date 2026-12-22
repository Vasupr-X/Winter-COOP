# Elder Titan

ID: 103 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=103), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Elder_Titan). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Две позиции тела и духа, пересечение аур и накопление преимуществ от маршрута.
- **Свобода применения и контригра:** Планировать путь духа и момент возвращения; разрывать контакт с зоной ауры.
- **Урок для кастомок:** Двойное присутствие без полноценного клона.

## Исходные параметры (Valve API)
- STR 26 + 3; AGI 16 + 1.8; INT 23 + 1.6.
- HP 720; mana 351; атака 49–59; броня 2.6666667; MR 25; MS 305; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Disabler, Nuker, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +40% Cleave — `special_bonus_cleave_40` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L44)).
- Уровень 10: +65 Echo Stomp Damage — `special_bonus_unique_elder_titan_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L45)).
- Уровень 15: +3.5% Astral Spirit Bonus Move Speed Per Hero — `special_bonus_unique_elder_titan_bonus_spirit_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L46)).
- Уровень 15: +210 Echo Stomp Wake Damage — `special_bonus_unique_elder_titan_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L47)).
- Уровень 20: +30 Astral Spirit Bonus Damage per Hero — `special_bonus_unique_elder_titan` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L48)).
- Уровень 20: +150 Natural Order Radius — `special_bonus_unique_elder_titan_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L49)).
- Уровень 25: -60s Earth Splitter Cooldown — `special_bonus_unique_elder_titan_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L50)).
- Уровень 25: 40% of Bonus Movement Speed as Attack Speed — `special_bonus_unique_elder_titan_momentum_attack_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L51)).

## Способности и дополнительные действия

### Echo Stomp
- ID: `elder_titan_echo_stomp` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9751)
- Режим: NoTarget / Channelled; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 100; range: 500; cast point: 0.4; channel: 1.3.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Sleep; Enemy/Area; base; 2 / 2.8 / 3.6 / 4.4 (sleep_duration); area=475 [radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 65 / 110 / 155 / 200 (stomp_damage); area=475 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; —; area=475 [radius]; **verified**; AbilityDescription.
- Teleport; Caster/Single; {'kind': 'Shard'}; —; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=475 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | Shard : Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L282) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L254) |
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L248) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L247) |
| AbilityChannelTime | 1.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L249) |
| cast_time | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L260) |
| radius | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L261) |
| sleep_duration | 2 / 2.8 / 3.6 / 4.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L266) |
| stomp_damage | 65 / 110 / 155 / 200 | Talent special_bonus_unique_elder_titan_2: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L267) |
| initial_stun_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L273) |
| wake_damage_limit | 100 / 150 / 200 / 250 | Talent special_bonus_unique_elder_titan_4: Delta 210 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L275) |
| can_swap_places | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L287) |

### Astral Spirit
- ID: `elder_titan_ancestral_spirit` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9772)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 23 / 21 / 19 / 17; mana: 80 / 90 / 100 / 110; range: 1200; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Controllable; Caster/Single; base; —; duration=10 [spirit_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Elder_Titan#Astral_Spirit).
- Nuke / Magical; Enemy/Area; base; 50 (pass_damage); area=275 [radius]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 17 / 38 / 59 / 80 (damage_heroes); duration=10 [buff_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 4 / 5 / 6 / 7 (move_pct_heroes); duration=10 [buff_duration]; **contradicted**; AbilityDescription.
- DebuffImmunity; Caster/Single; {'kind': 'Scepter'}; —; duration=— [scepter_magic_immune_per_hero]; **contradicted**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Scepter'}; 50 (immunity_resist); duration=— [scepter_magic_immune_per_hero]; **contradicted**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Scepter'}; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Elder_Titan#Astral_Spirit).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 / 21 / 19 / 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L377) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L381) |
| AbilityCastRange | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L387) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L373) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L391) |
| pass_damage | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L396) |
| spirit_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L401) |
| buff_duration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L405) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L409) |
| controllable | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L410) |
| move_pct_creeps | 1.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L414) |
| move_pct_heroes | 4 / 5 / 6 / 7 % | Talent special_bonus_unique_elder_titan_bonus_spirit_speed: Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L415) |
| damage_creeps | 3 / 7 / 11 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L420) |
| damage_heroes | 17 / 38 / 59 / 80 | Talent special_bonus_unique_elder_titan: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L426) |
| move_pct_cap | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L438) |
| scepter_magic_immune_per_hero | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L439) |
| immunity_resist | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L444) |

### Natural Order
- ID: `elder_titan_natural_order` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9804)
- Режим: Passive / Aura; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Enemy/Area; base; 40 / 60 / 80 / 100 (armor_reduction_pct); area=375 [radius]; **verified**; AbilityDescription.
- MagicResistance; Enemy/Area; base; 40 / 60 / 80 / 100 (magic_resistance_pct); area=375 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 375 | Talent special_bonus_unique_elder_titan_5: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L614) |
| armor_reduction_pct | 40 / 60 / 80 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L620) |
| magic_resistance_pct | 40 / 60 / 80 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L621) |

### Move Astral Spirit
- ID: `elder_titan_move_spirit` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9802)
- Режим: Immediate / Point / NotLearnable / IgnoreChannel / IgnoreSilence / Unrestricted / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastableWhileDisabled; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Stun#Abilities_Castable_When_Stunned).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L593) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L588) |

### Momentum
- ID: `elder_titan_momentum` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9791)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Armor; Caster/Single; base; 7 (armor_from_movespeed); **contradicted**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_elder_titan_momentum_attack_speed'} / 25; — (attack_speed_from_movespeed); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| armor_from_movespeed | 7 % | HeroLevel : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L739) |
| attack_speed_from_movespeed | — | Talent special_bonus_unique_elder_titan_momentum_attack_speed: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L745) |

### Earth Splitter
- ID: `elder_titan_earth_splitter` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9823)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 100 / 95 / 90; mana: 125 / 175 / 225; range: 2400; cast point: 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 34 / 42 / 50 (damage_pct); area=315 [crack_width]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 34 / 42 / 50 (damage_pct); area=315 [crack_width]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 / 45 / 50 (slow_pct); duration=3 / 4 / 5 [slow_duration]; area=315 [crack_width]; **verified**; AbilityDescription.
- Reposition; Enemy/Area; base; —; area=315 [crack_width]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Elder_Titan#Earth_Splitter).
- Vision; —/Area; base; —; duration=4 [vision_duration]; area=500 [vision_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Elder_Titan#Earth_Splitter).
- Interrupt; Enemy/Area; base; —; area=315 [crack_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Elder_Titan#Earth_Splitter).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 / 95 / 90 | Talent special_bonus_unique_elder_titan_3: Delta -60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L687) |
| AbilityManaCost | 125 / 175 / 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L681) |
| AbilityCastRange | 2400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L672) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L673) |
| crack_time | 2.7182 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L693) |
| crack_width | 315 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L694) |
| crack_distance | 2400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L699) |
| slow_pct | 40 / 45 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L703) |
| slow_duration | 3 / 4 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L704) |
| speed | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L705) |
| damage_pct | 34 / 42 / 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L706) |
| vision_width | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L711) |
| vision_interval | 0.22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L716) |
| vision_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L717) |
| vision_step | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L718) |
| total_steps | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L719) |

### Return Astral Spirit
- ID: `elder_titan_return_spirit` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L9800)
- Режим: Immediate / NoTarget / NotLearnable / IgnoreChannel / IgnoreSilence / Unrestricted / IgnoreInvisible; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastableWhileDisabled; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Stun#Abilities_Castable_When_Stunned).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L573) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_elder_titan.txt#L568) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
