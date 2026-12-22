# Crystal Maiden

ID: 5 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=5), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L6), [Liquipedia](https://liquipedia.net/dota2/Crystal_Maiden). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Контроль и общий ресурс маны поддерживают команду, а мощная зона требует безопасного положения.
- **Свобода применения и контригра:** Компромисс между дистанцией и каналом; прерывать Freezing Field.
- **Урок для кастомок:** Саппорт может влиять на общий темп расходования ресурсов.

## Исходные параметры (Valve API)
- STR 17 + 2.2; AGI 16 + 1.8; INT 20 + 3.3.
- HP 540; mana 315; атака 48–54; броня 2.6666667; MR 25; MS 280; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L63)).
- Уровень 10: +12 Intelligence — `special_bonus_intelligence_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L64)).
- Уровень 15: +100 Frostbite Cast Range — `special_bonus_unique_crystal_maiden_frostbite_castrange` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L65)).
- Уровень 15: -4.5s Crystal Nova Cooldown — `special_bonus_unique_crystal_maiden_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L66)).
- Уровень 20: +20% Glacial Guard Mana Spent To Barrier — `special_bonus_unique_crystal_maiden_glacial_guard_mana_multiplier` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L67)).
- Уровень 20: +45 Freezing Field Damage — `special_bonus_unique_crystal_maiden_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L68)).
- Уровень 25: +1s Frostbite Duration — `special_bonus_unique_crystal_maiden_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L69)).
- Уровень 25: +300 Crystal Nova Damage — `special_bonus_unique_crystal_maiden_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L70)).

## Способности и дополнительные действия

### Crystal Nova
- ID: `crystal_maiden_crystal_nova` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2897)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 11 / 10 / 9 / 8; mana: 115 / 135 / 155 / 175; range: 700; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 110 / 160 / 210 / 260 (nova_damage); area=425 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -20 / -30 / -40 / -50 (movespeed_slow); duration=4 [duration]; area=425 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -30 / -45 / -60 / -75 (attackspeed_slow); duration=4 [duration]; area=425 [radius]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=6 [vision_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 10 / 9 / 8 | Talent special_bonus_unique_crystal_maiden_5: Delta -4.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L500) |
| AbilityManaCost | 115 / 135 / 155 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L505) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L498) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L499) |
| radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L506) |
| movespeed_slow | -20 / -30 / -40 / -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L511) |
| attackspeed_slow | -30 / -45 / -60 / -75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L512) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L513) |
| vision_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L514) |
| nova_damage | 110 / 160 / 210 / 260 | Talent special_bonus_unique_crystal_maiden_2: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L515) |

### Frostbite
- ID: `crystal_maiden_frostbite` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2910)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 9 / 8 / 7 / 6; mana: 125 / 135 / 145 / 155; range: 600; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 100 (damage_per_second); duration=1.5 / 2 / 2.5 / 3 [duration]; **verified**; AbilityDescription.
- Root; Enemy/Single; base; 1.5 / 2 / 2.5 / 3 (duration); **verified**; AbilityDescription.
- Disarm; Enemy/Single; base; 1.5 / 2 / 2.5 / 3 (duration); **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=1.5 / 2 / 2.5 / 3 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Crystal_Maiden#Frostbite).
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 8 / 7 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L573) |
| AbilityManaCost | 125 / 135 / 145 / 155 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L574) |
| AbilityCastRange | 600 | Talent special_bonus_unique_crystal_maiden_frostbite_castrange: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L567) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L572) |
| damage_per_second | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L575) |
| duration | 1.5 / 2 / 2.5 / 3 | Talent special_bonus_unique_crystal_maiden_1: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L580) |
| creep_multiplier | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L585) |
| tick_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L586) |

### Arcane Aura
- ID: `crystal_maiden_brilliance_aura` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2916)
- Режим: Passive; цель: Friendly / —; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRegen; Ally/Global; base; 0.4 / 0.6 / 0.8 / 1 (base_mana_regen); **contradicted**; AbilityDescription.
- ManaRegen; Ally/Area; base; 1.2 / 1.8 / 2.4 / 3 (proximity_mana_regen_tooltip); area=1200 [proximity_bonus_radius]; **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 20 / 40 / 60 / 80 (mana_regen_amp); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| base_mana_regen | 0.4 / 0.6 / 0.8 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L606) |
| proximity_mana_regen_tooltip | 1.2 / 1.8 / 2.4 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L611) |
| mana_regen_amp | 20 / 40 / 60 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L615) |
| proximity_bonus_factor | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L619) |
| proximity_bonus_radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L620) |

### Crystal Clone
- ID: `crystal_maiden_crystal_clone` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2950)
- Режим: Point / IgnoreChannel / Immediate; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 12; mana: 150; range: 4294967295; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Uncontrollable; Caster/Single; base; —; duration=5 [clone_duration]; **verified**; AbilityDescription.
- TriggersAbility / crystal_maiden_frostbite; Enemy/Area; base; —; area=425 [frostbite_radius]; **verified**; AbilityDescription.
- Untargetable; Owned/Single; base; —; duration=5 [clone_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Crystal_Maiden#Crystal_Clone).
- Dash; Caster/Single; base; 275 (hop_distance); duration=0.3 [hop_duration]; **untested**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L760) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L764) |
| AbilityCastRange | -1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L757) |
| hop_distance | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L770) |
| hop_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L771) |
| clone_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L772) |
| frostbite_radius | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L773) |
| anim_delay | 0.02 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L779) |
| clone_health | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L780) |

### Glacial Guard
- ID: `crystal_maiden_glacial_guard` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2957)
- Режим: Passive; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / Physical; Caster/Single; base; 30 (mana_multiplier); duration=8 [barrier_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Crystal_Maiden#Glacial_Guard).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| mana_multiplier | 30 % | HeroLevel : Delta 2; Talent special_bonus_unique_crystal_maiden_glacial_guard_mana_multiplier: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L802) |
| barrier_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L809) |

### Freezing Field
- ID: `crystal_maiden_freezing_field` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2930)
- Режим: NoTarget / Channelled; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 110 / 100 / 90; mana: 250 / 425 / 600; range: 0; cast point: 0; channel: 10.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 130 / 190 / 250 (damage); duration=10 [AbilityChannelTime]; area=320 [explosion_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -40 (movespeed_slow); duration=1 [slow_duration]; area=810 [radius]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; -80 / -120 / -160 (attack_slow); duration=1 [slow_duration]; area=810 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; {'kind': 'Scepter'}; — (shard_self_movement_speed_slow_pct); duration=10 [AbilityChannelTime]; **verified**; AbilityDescription.
- ActsWhileChannelling; —/—; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- TriggersAbility / crystal_maiden_frostbite; Enemy/Area; {'kind': 'Scepter'}; —; area=810 [radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 100 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L658) |
| AbilityManaCost | 250 / 425 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L660) |
| AbilityChannelTime | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L656) |
| AbilityDuration | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L659) |
| radius | 810 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L661) |
| explosion_radius | 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L666) |
| explosion_interval_tooltip | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L672) |
| num_explosions | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L673) |
| movespeed_slow | -40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L675) |
| attack_slow | -80 / -120 / -160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L676) |
| slow_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L677) |
| explosion_min_dist | 195 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L678) |
| explosion_max_dist | 785 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L679) |
| damage | 130 / 190 / 250 | Talent special_bonus_unique_crystal_maiden_3: Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L684) |
| frostbite_delay | -1 | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L689) |
| shard_bonus_explosion | — % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L694) |
| shard_self_movement_speed_slow_pct | — % | Scepter : Delta -75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L698) |
| can_move | — | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L702) |

### Stop Freezing Field
- ID: `crystal_maiden_freezing_field_stop` | слот 7 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L2944)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L736) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_crystal_maiden.txt#L731) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
