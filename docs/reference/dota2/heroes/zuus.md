# Zeus

ID: 22 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=22), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Zeus). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Глобальная информация и урон связывают локальное использование заклинаний с картой.
- **Свобода применения и контригра:** Выбирать момент глобального вмешательства и разведки; защита и давление на позицию.
- **Урок для кастомок:** Глобальное воздействие не должно устранять важность локального решения.

## Исходные параметры (Valve API)
- STR 21 + 2.1; AGI 11 + 1.2; INT 23 + 3.3.
- HP 620; mana 351; атака 52–68; броня 2.8333335; MR 25; MS 305; BAT 1.7; range 365. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Nuker, Carry. Facets в API: 0.

## Таланты
- Уровень 10: +1 Heavenly Jump Target — `special_bonus_unique_zeus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L49)).
- Уровень 10: +200 Health — `special_bonus_hp_200` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L50)).
- Уровень 15: +65 Thundergod's Wrath Damage — `special_bonus_unique_zeus_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L51)).
- Уровень 15: -20% Arc Lightning Mana Cost / Cooldown — `special_bonus_unique_zeus_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L52)).
- Уровень 20: +60 Arc Lightning Damage — `special_bonus_unique_zeus_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L53)).
- Уровень 20: +0.5s Lightning Bolt Ministun — `special_bonus_unique_zeus_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L54)).
- Уровень 25: 325 AoE Lightning Bolt — `special_bonus_unique_zeus_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L55)).
- Уровень 25: 3 Heavenly Jump Charges — `special_bonus_unique_zeus_jump_charges` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L56)).

## Способности и дополнительные действия

### Arc Lightning
- ID: `zuus_arc_lightning` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3154)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 1.6; mana: 85 / 90 / 95 / 100; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 105 / 130 / 155 / 180 (arc_damage); area=450 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1.6 | Talent special_bonus_unique_zeus_6: Percent -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L417) |
| AbilityManaCost | 85 / 90 / 95 / 100 | Talent special_bonus_unique_zeus_6: Percent -20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L422) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L404) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L405) |
| arc_damage | 105 / 130 / 155 / 180 | Talent special_bonus_unique_zeus_2: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L427) |
| radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L432) |
| jump_count | 5 / 7 / 9 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L437) |
| jump_delay | 0.25 / 0.25 / 0.25 / 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L442) |

### Lightning Bolt
- ID: `zuus_lightning_bolt` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3161)
- Режим: UnitTarget / Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 6 / 6 / 6 / 6; mana: 120 / 125 / 130 / 135; range: 700 / 750 / 800 / 850; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 140 / 220 / 300 / 380 (damage); **verified**; AbilityDescription.
- Stun; Enemy/Single; base; 0.35 (ministun_duration); **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=5 [sight_duration]; area=600 [sight_radius_night]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=5 [sight_duration]; area=600 [true_sight_radius]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_zeus_5'} / 25; 140 / 220 / 300 / 380 (damage); area=— [aoe_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_zeus_5'} / 25; 0.35 (ministun_duration); area=— [aoe_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Interrupt; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_zeus_5'} / 25; —; area=— [aoe_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 6 / 6 / 6 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L474) |
| AbilityManaCost | 120 / 125 / 130 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L478) |
| AbilityCastRange | 700 / 750 / 800 / 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L466) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L467) |
| damage | 140 / 220 / 300 / 380 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L490) |
| true_sight_radius | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L497) |
| sight_radius_day | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L502) |
| sight_radius_night | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L507) |
| sight_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L512) |
| spread_aoe | 325 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L513) |
| ministun_duration | 0.35 | Talent special_bonus_unique_zeus_3: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L518) |
| aoe_radius | — | Talent special_bonus_unique_zeus_5: Delta 325 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L524) |

### Heavenly Jump
- ID: `zuus_heavenly_jump` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3208)
- Режим: NoTarget / Immediate / RootDisables; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 26 / 22 / 18 / 14; mana: 50 / 60 / 70 / 80; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 25 / 50 / 75 / 100 (damage); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 80 (move_slow); duration=1.4 [duration]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Single; base; 100 (aspd_slow); duration=1.4 [duration]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=3 [vision_duration]; area=900 [vision_radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 375 / 450 / 525 / 600 (hop_distance); duration=0.5 [hop_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 22 / 18 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L364) |
| AbilityManaCost | 50 / 60 / 70 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L323) |
| AbilityCharges | 0 | Talent special_bonus_unique_zeus_jump_charges: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L369) |
| AbilityChargeRestoreTime | 26 / 22 / 18 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L375) |
| damage | 25 / 50 / 75 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L330) |
| hop_distance | 375 / 450 / 525 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L335) |
| hop_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L336) |
| hop_height | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L337) |
| range | 700 / 800 / 900 / 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L338) |
| vision_radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L343) |
| vision_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L348) |
| duration | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L349) |
| move_slow | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L350) |
| aspd_slow | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L355) |
| targets | 1 | Talent special_bonus_unique_zeus: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L359) |

### Nimbus
- ID: `zuus_cloud` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3197)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 45; mana: 275; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / zuus_lightning_bolt; Enemy/Area; base; —; area=450 [cloud_radius]; **verified**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=30 [cloud_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Zeus#Nimbus).
- Bounty; Enemy/Single; base; 125 (cloud_bounty_tooltip); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L557) |
| AbilityManaCost | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L561) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L551) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L552) |
| cloud_duration | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L572) |
| cloud_bolt_interval | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L573) |
| cloud_radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L574) |
| cloud_bounty_tooltip | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L579) |
| tooltip_fragile_pips | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L580) |

### Lightning Hands
- ID: `zuus_lightning_hands` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3225)
- Режим: Toggle / Attack / IgnoreSilence / IgnoreInvisible; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 20 (attack_speed_bonus); **verified**; AbilityDescription.
- TriggersAbility / zuus_arc_lightning; Enemy/—; base; 50 (arc_lightning_damage_pct); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **contradicted**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Abilities#Toggle).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L692) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L696) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L688) |
| attack_speed_bonus | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L702) |
| arc_lightning_damage_pct | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L703) |

### Thundergod's Wrath
- ID: `zuus_thundergods_wrath` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3187)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 130; mana: 250 / 375 / 500; range: 0; cast point: 0.4 / 0.4 / 0.4 / 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Global; base; 275 / 425 / 575 (damage); **verified**; AbilityDescription.
- Vision; Enemy/Global; base; —; duration=3 / 3 / 3 / 3 [sight_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Zeus#Thundergod's_Wrath).
- TrueSight; Enemy/Global; base; —; duration=3 / 3 / 3 / 3 [sight_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L639) |
| AbilityManaCost | 250 / 375 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L643) |
| AbilityCastPoint | 0.4 / 0.4 / 0.4 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L634) |
| sight_radius_day | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L649) |
| sight_radius_night | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L654) |
| sight_duration | 3 / 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L659) |
| damage | 275 / 425 / 575 | Talent special_bonus_unique_zeus_4: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L660) |

### Static Field
- ID: `zuus_static_field` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L3170)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 3.45 (damage_health_pct); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_health_pct | 3.45 | HeroLevel : Delta 0.05 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_zuus.txt#L604) |

## История
Патчи в сравнимом машинном архиве: 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
