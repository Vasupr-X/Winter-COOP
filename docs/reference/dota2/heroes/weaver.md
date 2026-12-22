# Weaver

ID: 63 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=63), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Weaver). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Время как ресурс выживания, прошлое состояние доступно для возврата.
- **Свобода применения и контригра:** Выбирать окно агрессии и возврата; контроль до Time Lapse.
- **Урок для кастомок:** Память состояния должна иметь чёткое определение того, что восстанавливается.

## Исходные параметры (Valve API)
- STR 16 + 2.1; AGI 17 + 3.3; INT 20 + 2.
- HP 520; mana 315; атака 54–60; броня 3.8333335; MR 25; MS 275; BAT 1.8; range 425. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +50 Shukuchi Movement Speed — `special_bonus_unique_weaver_shukuchi_movespeed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L53)).
- Уровень 10: +5% Threads of Fate Damage Per Thread — `special_bonus_unique_weaver_threads_of_fate_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L54)).
- Уровень 15: +90 Shukuchi Damage — `special_bonus_unique_weaver_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L55)).
- Уровень 15: +1 Swarm Pip Health — `special_bonus_unique_weaver_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L56)).
- Уровень 20: +60 Bonus Damage On Geminate — `special_bonus_unique_weaver_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L57)).
- Уровень 20: +0.5 Swarm Armor Reduction Per Attack — `special_bonus_unique_weaver_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L58)).
- Уровень 25: -3s Shukuchi Cooldown — `special_bonus_unique_weaver_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L59)).
- Уровень 25: +1 Geminate Attack — `special_bonus_unique_weaver_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L60)).

## Способности и дополнительные действия

### The Swarm
- ID: `weaver_the_swarm` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5777)
- Режим: Point; цель: — / —; тип урона: Physical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 44 / 36 / 28 / 20; mana: 110 / 105 / 100 / 95; range: 3000; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Summon / Uncontrollable; Caster/Single; base; 12 / 12 / 12 / 12 (count); duration=16 [duration]; **verified**; AbilityDescription.
- Nuke / Physical; Enemy/Single; base; 18 / 23 / 28 / 33 (damage); duration=16 [duration]; **verified**; AbilityDescription.
- Armor; Enemy/Single; base; 1 / 1 / 1 / 1 (armor_reduction); duration=16 [duration]; **verified**; AbilityDescription.
- Vision; —/—; base; —; duration=16 [duration]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=16 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 44 / 36 / 28 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L243) |
| AbilityManaCost | 110 / 105 / 100 / 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L244) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L242) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L241) |
| damage | 18 / 23 / 28 / 33 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L254) |
| attack_rate | 1.2 / 1.05 / 0.9 / 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L255) |
| count | 12 / 12 / 12 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L256) |
| armor_reduction | 1 / 1 / 1 / 1 | Talent special_bonus_unique_weaver_3: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L257) |
| duration | 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L262) |
| destroy_attacks | 3 / 4 / 4 / 5 | Talent special_bonus_unique_weaver_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L263) |
| radius | 100 / 100 / 100 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L268) |
| speed | 750 / 750 / 750 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L273) |
| spawn_radius | 300 / 300 / 300 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L274) |
| shard_cooldown_reduction | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L279) |

### Shukuchi
- ID: `weaver_shukuchi` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5791)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 65; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=4 / 4 / 4 / 4 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 550 (min_movespeed_override); duration=4 / 4 / 4 / 4 [duration]; **contradicted**; AbilityDescription.
- Haste; Caster/Single; base; —; duration=4 / 4 / 4 / 4 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Shukuchi).
- Phase; Caster/Single; base; —; duration=4 / 4 / 4 / 4 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Shukuchi).
- Disjoint; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Shukuchi).
- Nuke / Magical; Enemy/Area; base; 100 / 130 / 160 / 190 (damage); area=175 / 175 / 175 / 175 [radius]; **verified**; AbilityDescription.
- TriggersAbility / weaver_geminate_attack; Enemy/Area; {'kind': 'Shard'}; —; area=1200 [shukuchi_attack_mark_radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | Talent special_bonus_unique_weaver_6: Delta -3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L333) |
| AbilityManaCost | 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L309) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L302) |
| damage | 100 / 130 / 160 / 190 | Talent special_bonus_unique_weaver_1: Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L315) |
| speed | 200 / 230 / 260 / 290 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L320) |
| radius | 175 / 175 / 175 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L326) |
| fade_time | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L331) |
| duration | 4 / 4 / 4 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L332) |
| geminate_attack_mark_duration | 0 | Shard : Delta 4.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L338) |
| min_movespeed_override | 550 | Talent special_bonus_unique_weaver_shukuchi_movespeed: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L343) |
| shukuchi_attack_mark_radius | 0 | Shard : Delta 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L349) |
| shukuchi_attack_delay | 0 | Shard : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L355) |

### Geminate Attack
- ID: `weaver_geminate_attack` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5802)
- Режим: UnitTarget / Autocast / Attack; цель: Enemy / Hero / Basic / Building / Other; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 9 / 7 / 5 / 3; mana: 0; range: 425; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Single; base; 1 (extra_attack); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 20 / 35 / 50 / 65 (bonus_damage); **contradicted**; AbilityDescription.
- ItemPotency; Caster/Single; base; 15 (bonus_potency); **untested**; AbilityDescription.
- ExtraAttack; Enemy/Area; {'kind': 'Shard'}; —; area=— [shard_beetle_search_range]; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Geminate_Attack).
- AffectsBuildings; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Geminate_Attack).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 9 / 7 / 5 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L377) |
| AbilityCastRange | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L379) |
| delay | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L385) |
| extra_attack | 1 | Talent special_bonus_unique_weaver_5: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L389) |
| bonus_damage | 20 / 35 / 50 / 65 | Talent special_bonus_unique_weaver_2: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L394) |
| bonus_potency | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L399) |
| shard_beetle_search_range | — | Shard : Delta 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L404) |

### Time Lapse (Ally)
- ID: `weaver_time_lapse_ally` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5823)
- Режим: UnitTarget / NotLearnable; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 500; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Ally/Single; base; —; **untested**; AbilityDescription.
- Heal; Ally/Single; base; —; **untested**; AbilityDescription.
- ManaRestore; Ally/Single; base; —; **untested**; AbilityDescription.
- Reposition; Ally/Single; base; —; **untested**; AbilityDescription.
- Disjoint; Ally/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L459) |

### Time Lapse
- ID: `weaver_time_lapse` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5817)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 70 / 55 / 40; mana: 150 / 75 / 0; range: 0; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Strong; Caster/Single; base; —; **verified**; AbilityDescription.
- Heal; Caster/Single; base; —; **contradicted**; AbilityDescription.
- ManaRestore; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Blink; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Disjoint; Caster/Single; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 70 / 55 / 40 | Scepter : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L440) |
| AbilityManaCost | 150 / 75 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L437) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L433) |

### Threads of Fate
- ID: `weaver_threads_of_fate` | слот 6 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5847)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; base; 100 (slow_percent); duration=0.4 [slow_duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 10 (damage_per_thread_hero); duration=6 [established_thread_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Weaver#Threads_of_Fate).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| thread_setup_distance | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L504) |
| thread_setup_time | 1.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L505) |
| established_thread_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L506) |
| established_thread_break_distance | 890 | HeroLevel : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L507) |
| damage_per_thread_hero | 10 % | Talent special_bonus_unique_weaver_threads_of_fate_damage: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L513) |
| death_linger_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L520) |
| slow_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L521) |
| slow_percent | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_weaver.txt#L522) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
