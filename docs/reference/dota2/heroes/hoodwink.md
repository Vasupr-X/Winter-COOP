# Hoodwink

ID: 123 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=123), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Hoodwink). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Деревья и пространственные условия — часть набора, а не фон.
- **Свобода применения и контригра:** Создавать или находить подходящее дерево, выбирать угол; уничтожать деревья и менять позиции.
- **Урок для кастомок:** Инструмент окружения делает одну способность многозначной.

## Исходные параметры (Valve API)
- STR 16 + 2; AGI 22 + 3.6; INT 21 + 2.9.
- HP 520; mana 327; атака 47–54; броня 3.6666667; MR 25; MS 315; BAT 2; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +50 Bushwhack Damage — `special_bonus_unique_hoodwink_bushwhack_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L48)).
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L49)).
- Уровень 15: +1 Scurry Ability Charge — `special_bonus_unique_hoodwink_scurry_charges` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L50)).
- Уровень 15: +15 Agility — `special_bonus_agility_15` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L51)).
- Уровень 20: Sharpshooter Provides Vision While Charging — `special_bonus_unique_hoodwink_sharpshooter_vision` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L52)).
- Уровень 20: +2 Acorn Shot Bounces — `special_bonus_unique_hoodwink_acorn_shot_bounces` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L53)).
- Уровень 25: +350 Sharpshooter Max Damage — `special_bonus_unique_hoodwink_sharpshooter_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L54)).
- Уровень 25: 2 Acorn Shot Charges — `special_bonus_unique_hoodwink_acorn_shot_charges` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L55)).

## Способности и дополнительные действия

### Acorn Shot
- ID: `hoodwink_acorn_shot` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11467)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Creep; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 19 / 16 / 13 / 10; mana: 70 / 80 / 90 / 100; range: 675 / 700 / 725 / 750; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 80 (base_damage_pct); area=525 [bounce_range]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 45 / 90 / 135 / 180 (acorn_shot_damage); area=525 [bounce_range]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (slow); duration=0.3 [debuff_duration]; area=525 [bounce_range]; **untested**; AbilityDescription.
- Wall; —/—; base; —; **untested**; AbilityDescription.
- Vision; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Acorn_Shot).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 19 / 16 / 13 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L352) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L355) |
| AbilityCastRange | 675 / 700 / 725 / 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L353) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L354) |
| AbilityCharges | — | Talent special_bonus_unique_hoodwink_acorn_shot_charges: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L396) |
| bonus_range | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L361) |
| acorn_shot_damage | 45 / 90 / 135 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L362) |
| base_damage_pct | 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L367) |
| bounce_count | 2 / 3 / 4 / 5 | Talent special_bonus_unique_hoodwink_acorn_shot_bounces: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L372) |
| bounce_range | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L377) |
| debuff_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L382) |
| slow | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L383) |
| bounce_delay | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L384) |
| projectile_speed | 2200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L385) |

### Bushwhack
- ID: `hoodwink_bushwhack` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11485)
- Режим: Point / Aoe; цель: — / Hero / Creep; тип урона: Magical; immunity: —; dispel: Strong.
- Valve API: присутствует.
- API CD: 15 / 14 / 13 / 12; mana: 90 / 100 / 110 / 120; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.4 / 1.6 / 1.8 / 2 (debuff_duration); area=275 [trap_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 90 / 180 / 270 / 360 (total_damage); duration=1.4 / 1.6 / 1.8 / 2 [debuff_duration]; area=275 [trap_radius]; **verified**; AbilityDescription.
- Pull; Enemy/Area; base; —; area=275 [trap_radius]; **contradicted**; AbilityDescription.
- VisionRange; Enemy/Area; base; —; duration=1.4 / 1.6 / 1.8 / 2 [debuff_duration]; area=275 [trap_radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=1.4 / 1.6 / 1.8 / 2 [debuff_duration]; area=275 [trap_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Bushwhack).
- Interrupt; Enemy/Area; base; —; area=275 [trap_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 14 / 13 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L446) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L424) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L418) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L419) |
| trap_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L430) |
| debuff_duration | 1.4 / 1.6 / 1.8 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L435) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L436) |
| total_damage | 90 / 180 / 270 / 360 | Talent special_bonus_unique_hoodwink_bushwhack_damage: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L437) |
| animation_rate | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L443) |
| visual_height | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L444) |

### Scurry
- ID: `hoodwink_scurry` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11497)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 35; range: 275; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 20 / 24 / 28 / 32 (movement_speed_pct); duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; duration=3.5 / 4 / 4.5 / 5 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L470) |
| AbilityManaCost | 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L476) |
| AbilityCastRange | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L466) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L465) |
| AbilityCharges | 2 | Talent special_bonus_unique_hoodwink_scurry_charges: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L489) |
| AbilityChargeRestoreTime | 30 / 24 / 18 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L472) |
| movement_speed_pct | 20 / 24 / 28 / 32 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L483) |
| duration | 3.5 / 4 / 4.5 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L484) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L494) |
| evasion_multiplier | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L499) |

### Decoy
- ID: `hoodwink_decoy` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11542)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 30; mana: 60; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; duration=6 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 15 (movement_speed); duration=6 [duration]; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=6 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Decoy).
- Illusion / Uncontrollable; Caster/Single; base; —; duration=6 [duration]; **verified**; AbilityDescription.
- TriggersAbility / hoodwink_sharpshooter; Enemy/Single; base; 60 (sharpshooter_damage_pct); **untested**; AbilityDescription.
- TriggersAbility / hoodwink_bushwhack; Enemy/Area; base; 1.6 (decoy_stun_duration); area=250 [decoy_detonate_radius]; **contradicted**; AbilityDescription.
- Wall; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Decoy).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L306) |
| AbilityManaCost | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L310) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L314) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L302) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L320) |
| decoy_detonate_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L321) |
| decoy_stun_duration | 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L326) |
| images_do_damage_percent | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L327) |
| images_take_damage_percent | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L328) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L329) |
| movement_speed | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L330) |
| sharpshooter_damage_pct | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L331) |

### Hunter's Boomerang
- ID: `hoodwink_hunters_boomerang` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11555)
- Режим: Point / UnitTarget / NotLearnable; цель: Both / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 20; mana: 125; range: 1100; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 200 (damage); area=150 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 25 (slow_pct); duration=6 [mark_duration]; area=150 [radius]; **verified**; AbilityDescription.
- DamageAmplification; Enemy/Area; base; 15 (spell_amp); duration=6 [mark_duration]; area=150 [radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=150 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Hunter's_Boomerang).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L255) |
| AbilityManaCost | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L259) |
| AbilityCastRange | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L250) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L251) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L265) |
| radius | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L266) |
| damage | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L271) |
| mark_duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L272) |
| slow_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L273) |
| spell_amp | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L274) |
| spread | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L276) |
| min_throw_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L281) |
| max_throw_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L282) |

### Sharpshooter
- ID: `hoodwink_sharpshooter` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11521)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 45; mana: 150 / 200 / 250; range: 3000; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 550 / 875 / 1200 (max_damage); **verified**; AbilityDescription.
- Break; Enemy/Single; base; 5 (max_slow_debuff_duration); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 30 / 40 / 50 (slow_move_pct); duration=5 [max_slow_debuff_duration]; **verified**; AbilityDescription.
- Knockback; Caster/Single; base; 350 (recoil_distance); duration=0.4 [recoil_duration]; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; —; **verified**; AbilityDescription.
- Root; Caster/Single; base; —; **contradicted**; AbilityDescription.
- TurnRate; Caster/Single; base; 60 (turn_rate); **verified**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Sharpshooter).
- Vision; —/Area; base; —; area=350 [arrow_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Hoodwink#Sharpshooter).
- Vision; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_hoodwink_sharpshooter_vision'} / 20; —; **verified**; AbilityDescription.
- TrueSight; —/—; {'kind': 'Talent', 'name': 'special_bonus_unique_hoodwink_sharpshooter_vision'} / 20; —; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; {'kind': 'Scepter'}; 50 / 60 / 70 (slow_move_pct); duration=5 [max_slow_debuff_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | Facet special_bonus_facet_hoodwink_hipshot: Multiply 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L545) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L539) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L530) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L531) |
| arrow_speed | 2200 | Scepter : Percent 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L550) |
| arrow_width | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L556) |
| arrow_range | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L562) |
| arrow_vision | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L563) |
| max_charge_time | 3 | Facet special_bonus_facet_hoodwink_hipshot: Multiply 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L568) |
| max_damage | 550 / 875 / 1200 | Talent special_bonus_unique_hoodwink_sharpshooter_damage: Delta 350; Facet special_bonus_facet_hoodwink_hipshot: Multiply 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L573) |
| recoil_distance | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L579) |
| recoil_height | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L583) |
| recoil_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L584) |
| max_slow_debuff_duration | 5 | Facet special_bonus_facet_hoodwink_hipshot: Multiply 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L585) |
| misfire_time | 5 | Facet special_bonus_facet_hoodwink_hipshot: Multiply 0.75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L590) |
| slow_move_pct | 30 / 40 / 50 % | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L595) |
| turn_rate | 60 | Facet special_bonus_facet_hoodwink_hipshot: Multiply 1.33 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L600) |
| vision_along_indicator | 0 | Talent special_bonus_unique_hoodwink_sharpshooter_vision: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L609) |
| vision_radius_buffer | 0 | Talent special_bonus_unique_hoodwink_sharpshooter_vision: Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L614) |
| base_power | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L619) |

### End Sharpshooter
- ID: `hoodwink_sharpshooter_release` | слот 7 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11533)
- Режим: Immediate / NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastRange | 999999 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L653) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L652) |

### Mistwoods Wayfarer
- ID: `hoodwink_mistwoods_wayfarer` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11511)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Evasion; Caster/Single; base; 10 (redirect_chance); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L673) |
| redirect_chance | 10 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_hoodwink.txt#L679) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
