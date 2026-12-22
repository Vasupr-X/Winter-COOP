# Bex & Bogg

ID: 150 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=150), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Bex_%26_Bogg). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Безумие превращает противников в опасность друг для друга; призывы и поглощение развивают один ресурс.
- **Свобода применения и контригра:** Выбор накопления Madness или позиционного контроля; разрывать контакт, проверять развеивание и порог.
- **Урок для кастомок:** Угроза дружественного огня должна быть читаемой и не ломать кооператив.

## Исходные параметры (Valve API)
- STR 20 + 2.4; AGI 18 + 2.2; INT 26 + 3.6.
- HP 600; mana 387; атака 47–51; броня 2; MR 25; MS 295; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Disabler, Initiator, Pusher, Durable. Facets в API: 0.

## Таланты
- Уровень 10: -2s Cosmic Horrors Cooldown — `special_bonus_unique_bex_cosmic_horrors_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L51)).
- Уровень 10: +50 Eldritch Grasp Radius — `special_bonus_unique_bex_eldritch_grasp_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L52)).
- Уровень 15: +175 Cosmic Horror Health — `special_bonus_unique_bex_cosmic_horrors_health` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L53)).
- Уровень 15: -15s The Howling Mass Cooldown — `special_bonus_unique_bex_howling_mass_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L54)).
- Уровень 20: -0.2% Magic Resist per Madness stack — `special_bonus_unique_bex_madness_magic_resist_debuff_per_stack` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L55)).
- Уровень 20: Engorge adds 350 Howling Mass barrier per hero — `special_bonus_unique_bex_engorge_shield_per_hero` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L56)).
- Уровень 25: +100 Cosmic Horror Movespeed / +100 Attack Speed — `special_bonus_unique_bex_horror_haste` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L57)).
- Уровень 25: +1s Madness Duration — `special_bonus_unique_bex_madness_debuff_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L58)).

## Способности и дополнительные действия

### Cosmic Horrors
- ID: `bex_cosmic_horrors` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12556)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16; mana: 90 / 110 / 130 / 150; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Root; Enemy/Area; base; 1 / 1.5 / 2 / 2.5 (root_duration); area=275 [impact_radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=275 [impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).
- Nuke / Magical; Enemy/Area; base; 50 / 75 / 100 / 125 (impact_damage); area=275 [impact_radius]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 8 (impact_madness); area=275 [impact_radius]; **untested**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; duration=1 / 1.5 / 2 / 2.5 [root_duration]; area=275 [impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Cosmic_Horrors).
- Vision; —/Area; base; —; area=400 [projectile_vision]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Cosmic_Horrors).
- Summon / Uncontrollable; Caster/Single; base; 1 (horrors_per_hero); duration=14 [horror_lifetime]; **untested**; AbilityDescription.
- Summon / Uncontrollable; Caster/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 | Talent special_bonus_unique_bex_cosmic_horrors_cooldown: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L466) |
| AbilityManaCost | 90 / 110 / 130 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L460) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L455) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L456) |
| min_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L473) |
| projectile_travel_time | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L474) |
| secondary_projectile_time_min | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L475) |
| secondary_projectile_time_max | 0.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L476) |
| horror_split_range_min | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L477) |
| horror_split_range_max | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L478) |
| horror_eject_range_min | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L479) |
| horror_eject_range_max | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L480) |
| horror_overshoot_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L481) |
| projectile_vision | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L482) |
| impact_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L484) |
| impact_damage | 50 / 75 / 100 / 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L489) |
| impact_madness | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L490) |
| root_duration | 1 / 1.5 / 2 / 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L491) |
| horrors_per_hero | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L493) |
| horror_split_on_death | 0 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L499) |
| horror_health | 110 / 160 / 210 / 260 | Talent special_bonus_unique_bex_cosmic_horrors_health: Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L504) |
| horror_lesser_health_percent | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L509) |
| horror_resistance_share_percent | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L514) |
| horror_damage_tooltip | 18 / 24 / 30 / 36 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L516) |
| horror_damage_min | 16 / 22 / 28 / 34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L522) |
| horror_damage_max | 20 / 26 / 32 / 38 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L527) |
| horror_lesser_damage_percent | 0 | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L532) |
| horror_xp_bounty | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L539) |
| horror_gold_bounty_min | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L540) |
| horror_gold_bounty_max | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L541) |
| horror_lesser_bounty_percent | 0 | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L542) |
| horror_speed | 350 / 360 / 370 / 380 | Talent special_bonus_unique_bex_horror_haste: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L547) |
| horror_attack_speed | 0 | Talent special_bonus_unique_bex_horror_haste: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L552) |
| horror_lifetime | 14 | Shard : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L557) |
| horror_search_radius | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L563) |
| madness_on_hit | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L565) |
| horror_lesser_madness_on_hit | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L566) |
| building_damage_multiplier | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L568) |

### Eldritch Grasp
- ID: `bex_eldritch_grasp` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12588)
- Режим: UnitTarget / Aoe; цель: Friendly / Hero / Basic / Building / Other; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 26 / 22 / 18 / 14; mana: 80 / 90 / 100 / 110; range: 700; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Area; base; 25 / 30 / 35 / 40 (slow_pct); duration=3 [duration]; area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 10 / 15 / 20 / 25 (damage_per_second); duration=3 [duration]; area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- Vision; Enemy/Area; base; —; duration=3 [duration]; area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 4 (madness_per_second); area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 14 (pull_madness); area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- Pull; Enemy/Area; base; 1800 (pull_speed); area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 90 / 120 / 150 (pull_damage); area=425 / 475 / 525 / 575 [tentacle_range]; **untested**; AbilityDescription.
- AffectsBuildings; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 26 / 22 / 18 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L625) |
| AbilityManaCost | 80 / 90 / 100 / 110 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L611) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L615) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L605) |
| think_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L631) |
| duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L632) |
| tentacle_range | 425 / 475 / 525 / 575 | Talent special_bonus_unique_bex_eldritch_grasp_radius: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L633) |
| latch_range | 650 / 700 / 750 / 800 | Talent special_bonus_unique_bex_eldritch_grasp_radius: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L639) |
| damage_per_second | 10 / 15 / 20 / 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L645) |
| madness_per_second | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L646) |
| latch_first_tick_delay | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L647) |
| latch_tick_count | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L648) |
| tentacle_pull_to_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L649) |
| pull_speed | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L650) |
| pull_damage | 60 / 90 / 120 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L651) |
| pull_madness | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L652) |
| max_pull_time | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L653) |
| slow_pct | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L665) |
| pull_break_distance | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L667) |

### Shriek of Shuggoth
- ID: `bex_shriek` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12574)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 100 / 110 / 120 / 130; range: 1100; cast point: 0.3; channel: 4.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 50 / 100 / 150 / 200 (damage_per_second_tooltip); duration=4 [AbilityDuration]; area=300 [projectile_width_end]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 20 (madness_per_second_tooltip); area=300 [projectile_width_end]; **untested**; AbilityDescription.
- Disarm; Caster/Single; base; 4 (AbilityDuration); **untested**; AbilityDescription.
- TurnRate; Caster/Single; base; 70 (turn_rate); duration=4 [AbilityDuration]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=200 [projectile_vision]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Shriek_of_Shuggoth).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 50 / 100 / 150 / 200 (damage_per_second_tooltip); duration=4 [AbilityDuration]; area=550 [radial_blast_radius]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 20 (madness_per_second_tooltip); area=550 [radial_blast_radius]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L172) |
| AbilityManaCost | 100 / 110 / 120 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L166) |
| AbilityCastRange | 1100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L151) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L152) |
| AbilityChannelTime | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L162) |
| AbilityDuration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L161) |
| projectile_count | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L177) |
| projectile_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L178) |
| projectile_width_start | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L179) |
| projectile_width_end | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L183) |
| damage | 10 / 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L188) |
| damage_per_second_tooltip | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L193) |
| madness | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L194) |
| madness_per_second_tooltip | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L199) |
| projectile_vision | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L201) |
| turn_rate | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L202) |
| radial_blast_speed | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L214) |
| radial_blast_radius | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L215) |
| radial_blast_wave_thickness | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L220) |
| shuffle_parameter_blend_per_second | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L222) |

### Tendril from Beyond
- ID: `bex_tendril` | слот 4 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12634)
- Режим: Point / Aoe / NotLearnable; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 60; mana: 250; range: 900; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; —; duration=22 [AbilityDuration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 350 (damage); area=800 [attack_range]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 15 (madness_on_hit); area=800 [attack_range]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -100 (slow_pct); duration=0.25 [slow_duration]; area=800 [attack_range]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L774) |
| AbilityManaCost | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L779) |
| AbilityCastRange | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L780) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L770) |
| AbilityDuration | 22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L775) |
| tentacle_health | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L787) |
| hits_to_destroy_tooltip | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L788) |
| initial_cooldown | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L789) |
| attack_rate_tooltip | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L790) |
| damage | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L791) |
| attack_range | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L792) |
| madness_on_hit | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L793) |
| slow_duration | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L794) |
| slow_pct | -100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L795) |
| spawn_projectile_speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L796) |

### Stop Shriek
- ID: `bex_shriek_stop` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12585)
- Режим: NoTarget / NotLearnable / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L243) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L238) |

### The Howling Mass
- ID: `bex_howling_mass` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12610)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 110 / 100 / 90; mana: 200 / 275 / 350; range: 0; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / All; Caster/Single; base; 600 / 1200 / 1800 (shield_base); duration=12 / 13 / 14 [duration]; **untested**; AbilityDescription.
- UnobstructedMovement; Caster/Single; base; —; duration=12 / 13 / 14 [duration]; **untested**; AbilityDescription.
- SlowResistance; Caster/Single; base; 100 (slow_resistance); duration=12 / 13 / 14 [duration]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 100 / 140 / 180 (damage_per_second); duration=12 / 13 / 14 [duration]; area=250 [damage_radius]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; base; 18 / 20 / 22 (madness_per_second); area=250 [damage_radius]; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; KeyNames.
- TriggersAbility / bex_cosmic_horrors; Caster/Single; {'kind': 'Shard'}; 300 (horror_release_threshold); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 100 / 90 | Talent special_bonus_unique_bex_howling_mass_cooldown: Delta -15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L286) |
| AbilityManaCost | 200 / 275 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L273) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L277) |
| transform_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L292) |
| duration | 12 / 13 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L294) |
| shield_base | 600 / 1200 / 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L300) |
| slow_resistance | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L310) |
| max_velocity | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L312) |
| constant_movement_force | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L313) |
| tentacle_cooldown | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L314) |
| tentacle_min_distance | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L315) |
| tentacle_max_distance | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L316) |
| tentacle_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L317) |
| tentacle_pull_delay | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L318) |
| tentacle_strength_ramp_time | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L319) |
| tentacle_spring_k | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L320) |
| tentacle_initial_rest_length_mult | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L321) |
| resistance_coefficient | 0.01 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L322) |
| resistance_coefficient_while_engorging | 0.08 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L323) |
| resistance_power | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L324) |
| mass_while_engorging | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L325) |
| break_distance | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L327) |
| horror_release_interval | 0 | Shard : Delta 0.05 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L329) |
| horror_release_threshold | 0 | Shard : Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L334) |
| knockback_self_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L340) |
| knockback_self_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L341) |
| damage_tick_rate | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L344) |
| damage_per_second | 100 / 140 / 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L345) |
| damage_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L346) |
| madness_per_second | 18 / 20 / 22 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L351) |
| tree_destroy_radius | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L353) |
| model_scale_animate_time | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L361) |

### Engorge
- ID: `bex_engorge` | слот 7 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12621)
- Режим: NoTarget / NotLearnable; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30; mana: 100; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Hidden; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; —; duration=2 [engorge_duration]; area=350 [radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 2 (engorge_duration); area=350 [radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; —; area=350 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- Invulnerability; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; —; duration=2 [engorge_duration]; area=350 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 150 / 225 / 300 (engorge_damage); area=350 [radius]; **untested**; AbilityDescription.
- TriggersAbility / bex_madness; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 25 (engorge_madness); area=350 [radius]; **untested**; AbilityDescription.
- Knockback; Enemy/Area; {'kind': 'While', 'ability': 'bex_howling_mass', 'ability_name': 'The Howling Mass'}; 250 (knockback_enemy_distance); area=350 [radius]; **untested**; AbilityDescription.
- Barrier / All; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_bex_engorge_shield_per_hero'} / 20; 350 (shield_per_hero); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L388) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L387) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L384) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L394) |
| engorge_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L400) |
| engorge_damage | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L401) |
| engorge_madness | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L408) |
| knockback_reduction | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L410) |
| knockback_enemy_angle_variance | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L416) |
| knockback_enemy_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L417) |
| knockback_enemy_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L418) |
| knockback_enemy_height | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L419) |
| knockback_magnitude_variance | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L420) |
| modelscale | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L422) |
| break_distance | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L424) |
| shield_per_hero | 0 | Talent special_bonus_unique_bex_engorge_shield_per_hero: Delta 350 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L426) |

### Mouth of Madness
- ID: `bex_madness` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12529)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- Stackable / Max:max_madness; —/—; base; —; **untested**; AbilityDescription.
- Taunt; Enemy/Single; base; 2.5 (debuff_duration); **untested**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Taunt#Mechanics).
- Silence; Enemy/Single; base; 2.5 (debuff_duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Mouth_of_Madness).
- Mute; Enemy/Single; base; 2.5 (debuff_duration); **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Mouth_of_Madness).
- Phase; Enemy/Single; base; —; duration=2.5 [debuff_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Bex_&_Bogg#Mouth_of_Madness).
- AttackSpeed; Enemy/Single; base; 150 (attack_speed); duration=2.5 [debuff_duration]; **untested**; AbilityDescription.
- AttackRange; Enemy/Single; base; 150 (attack_range_bonus); duration=2.5 [debuff_duration]; **untested**; AbilityDescription.
- AttackRange; Enemy/Single; base; 600 (attack_range_min); duration=2.5 [debuff_duration]; **untested**; AbilityDescription.
- AttackDamage; Enemy/Single; base; 35 (attack_damage_pct); duration=2.5 [debuff_duration]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 20 (bonus_magic_damage); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 35 (movement_speed_pct); duration=2.5 [debuff_duration]; **untested**; AbilityDescription.
- MagicResistance; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_bex_madness_magic_resist_debuff_per_stack'} / 20; 0.2 (magic_resist_debuff_per_stack); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| max_madness | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L695) |
| debuff_duration | 2.5 | Talent special_bonus_unique_bex_madness_debuff_duration: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L696) |
| madness_recovery_delay | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L703) |
| madness_recovery_rate | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L704) |
| madness_on_hit | 5 | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L705) |
| victim_madness_on_hit | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L711) |
| force_attack_buffer | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L713) |
| attack_speed | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L715) |
| attack_range_bonus | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L721) |
| attack_damage_pct | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L722) |
| attack_range_min | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L723) |
| bonus_magic_damage | 20 | HeroLevel : Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L724) |
| movement_speed_pct | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L732) |
| tick_interval | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L737) |
| magic_resist_debuff_per_stack | 0 | Talent special_bonus_unique_bex_madness_magic_resist_debuff_per_stack: Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L739) |
| fake_self_attack_lifetime | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L745) |
| ability_draft_spell_damage_madness | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L747) |
| display_overhead_numbers | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L749) |
| display_health_bar_fx | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_bex.txt#L750) |

## История
Патчи в сравнимом машинном архиве: —. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
