# Undying

ID: 85 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=85), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Undying). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Временное перераспределение силы и Tombstone превращают толпу в давление.
- **Свобода применения и контригра:** Выбирать место призыва, затягивать контакт; уничтожать Tombstone и выходить.
- **Урок для кастомок:** Один ключевой объект даёт противнику осмысленный приоритет.

## Исходные параметры (Valve API)
- STR 22 + 2.4; AGI 13 + 1.2; INT 27 + 2.8.
- HP 640; mana 399; атака 55–63; броня 2.1666667; MR 25; MS 295; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Durable, Disabler, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +30 Decay Damage — `special_bonus_unique_undying_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L53)).
- Уровень 10: -15s Tombstone Cooldown — `special_bonus_unique_undying_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L54)).
- Уровень 15: +12 Soul Rip Damage/Heal — `special_bonus_unique_undying_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L55)).
- Уровень 15: +20 Zombie Damage — `special_bonus_unique_undying` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L56)).
- Уровень 20: -2s Decay Cooldown — `special_bonus_unique_undying_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L57)).
- Уровень 20: +4 Tombstone Pip Health — `special_bonus_unique_undying_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L58)).
- Уровень 25: +50% Flesh Golem Strength Bonus — `special_bonus_unique_undying_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L59)).
- Уровень 25: Tombstone On Death — `special_bonus_unique_undying_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L60)).

## Способности и дополнительные действия

### Decay
- ID: `undying_decay` | слот 1 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8264)
- Режим: Aoe / Point; цель: — / Hero / Creep; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 13 / 10 / 7 / 4; mana: 110; range: 650; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 20 / 60 / 100 / 140 (decay_damage); area=325 [radius]; **verified**; AbilityDescription.
- Strength; Enemy/Area; base; 4 (str_steal); duration=35 [decay_duration]; area=325 [radius]; **verified**; AbilityDescription.
- Strength; Caster/Single; base; 4 (str_steal); duration=35 [decay_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 10 / 7 / 4 | Talent special_bonus_unique_undying_2: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L311) |
| AbilityManaCost | 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L280) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L271) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L272) |
| AbilityDuration | 21 / 24 / 27 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L276) |
| decay_damage | 20 / 60 / 100 / 140 | Talent special_bonus_unique_undying_8: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L286) |
| str_steal | 4 | Scepter : Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L292) |
| decay_duration | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L298) |
| radius | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L303) |
| str_scale_up | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L308) |
| creep_damage_multiplier | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L309) |
| shard_buff_duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L310) |

### Soul Rip
- ID: `undying_soul_rip` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8276)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 80 / 90 / 100 / 110; range: 750; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Single; base; 14 / 26 / 38 / 50 (damage_per_unit); **contradicted**; AbilityDescription.
- Heal; Caster/Single; base; 14 / 26 / 38 / 50 (damage_per_unit); **verified**; [Liquipedia](https://liquipedia.net/dota2/Undying#Soul_Rip).
- Nuke / Magical; Enemy/Single; base; 14 / 26 / 38 / 50 (damage_per_unit); **verified**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.
- Nuke / HpRemoval; Enemy/Area; base; 14 / 26 / 38 / 50 (damage_per_unit); area=1300 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Undying#Soul_Rip).
- Nuke / HpRemoval; Ally/Area; base; 14 / 26 / 38 / 50 (damage_per_unit); area=1300 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Undying#Soul_Rip).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L343) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L347) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L339) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L338) |
| damage_per_unit | 14 / 26 / 38 / 50 | Talent special_bonus_unique_undying_6: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L357) |
| max_units | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L362) |
| radius | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L363) |
| tombstone_heal | 1 / 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L368) |

### Tombstone
- ID: `undying_tombstone` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8289)
- Режим: Point; цель: Friendly / Hero; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 80; mana: 125 / 150 / 175 / 200; range: 500; cast point: 0.6; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; —; duration=30 [duration]; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_undying_3'} / 25; —; duration=30 [duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Owned/Single; base; —; **untested**; AbilityDescription.
- AttackSpeed; Owned/Single; base; —; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Undying#Tombstone).
- DebuffImmunity; Owned/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 80 | Talent special_bonus_unique_undying_7: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L406) |
| AbilityManaCost | 125 / 150 / 175 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L400) |
| AbilityCastRange | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L391) |
| AbilityCastPoint | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L392) |
| tombstone_health | 5 / 6 / 7 / 8 | Talent special_bonus_unique_undying_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L411) |
| hits_to_destroy_tooltip | 5 / 6 / 7 / 8 | Talent special_bonus_unique_undying_5: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L417) |
| duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L423) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L424) |
| health_threshold_pct_tooltip | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L429) |
| zombie_interval | 4 / 3.6 / 3.2 / 2.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L430) |
| zombie_damage_tooltip | 34 | Talent special_bonus_unique_undying: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L435) |
| zombie_bonus_damage | — | Talent special_bonus_unique_undying: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L441) |
| zombie_health | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L445) |

### Zombie Bite
- ID: `undying_bite` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8309)
- Режим: UnitTarget / Attack; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 18; mana: 70; range: 400; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 250 (damage); **untested**; AbilityDescription.
- Heal; Caster/Single; base; —; **untested**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; AbilityDescription.
- AttackRange; Caster/Single; base; 250 (bonus_attack_range); **untested**; AbilityDescription.
- Dash; Caster/Single; base; 250 (lunge_distance); duration=0.2 [lunge_duration]; **untested**; KeyNames.
- Silence; Enemy/Single; base; 3 (zombie_duration); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 25 (zombie_slow); duration=3 [zombie_duration]; **untested**; AbilityDescription.
- AttackRange; Enemy/Single; base; —; duration=3 [zombie_duration]; **untested**; AbilityDescription.
- NeedsKind; Enemy/Single; base; 40 (zombie_damage_reduction); duration=3 [zombie_duration]; **untested**; AbilityDescription.
- InstantKill; Enemy/Single; base; —; **untested**; AbilityDescription.
- Summon / Controllable; Caster/Single; base; —; duration=20 [creep_zombie_duration]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; —; **untested**; External.
- MoveSpeed; Owned/Single; base; —; **untested**; External.
- AttackSpeed; Owned/Single; base; —; **untested**; External.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L623) |
| AbilityManaCost | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L627) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L619) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L618) |
| bonus_attack_range | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L633) |
| miss_distance | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L634) |
| lunge_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L635) |
| lunge_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L636) |
| damage | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L637) |
| zombie_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L638) |
| zombie_damage_reduction | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L639) |
| zombie_slow | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L640) |
| creep_zombie_duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L641) |
| zombie_health | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L642) |
| zombie_bonus_damage | — | Talent special_bonus_unique_undying: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L643) |

### Ceaseless Dirge
- ID: `undying_ceaseless_dirge` | слот 5 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8321)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 480; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reincarnation; Caster/Single; base; 2 (respawn_delay); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 480 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L709) |
| respawn_delay | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L713) |

### Flesh Golem
- ID: `undying_flesh_golem` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8330)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 140; mana: 100 / 125 / 150; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=40 [duration]; **verified**; AbilityDescription.
- Strength; Caster/Single; base; 40 / 50 / 60 (str_percentage); duration=40 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 25 (movement_bonus); duration=40 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 30 / 35 / 40 (slow); duration=3 [slow_duration]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Single; base; 20 / 25 / 30 (damage_amp); duration=3 [slow_duration]; **verified**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; base; —; duration=15 [zombie_duration]; **contradicted**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L566) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L560) |
| slow | 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L571) |
| damage_amp | 20 / 25 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L572) |
| slow_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L577) |
| str_percentage | 40 / 50 / 60 % | Talent special_bonus_unique_undying_4: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L578) |
| duration | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L583) |
| movement_bonus | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L584) |
| spawn_zombie_on_attack | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L585) |
| zombie_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L589) |
| zombie_spawn_padding | 36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_undying.txt#L593) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
