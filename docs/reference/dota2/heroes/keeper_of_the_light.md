# Keeper of the Light

ID: 90 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=90), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Управляет маной, временем доступности навыков и линиями света.
- **Свобода применения и контригра:** Распределять Chakra и угол Illuminate; прерывать или уходить с траектории.
- **Урок для кастомок:** Саппорт как управляющий темпом чужих действий.

## Исходные параметры (Valve API)
- STR 18 + 2.3; AGI 15 + 1.6; INT 24 + 3.3.
- HP 560; mana 363; атака 44–51; броня 2.5; MR 25; MS 310; BAT 1.7; range 600. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +40% Blinding Light Miss — `special_bonus_unique_keeper_of_the_light_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L53)).
- Уровень 10: -2s Illuminate Cooldown — `special_bonus_unique_keeper_of_the_light_illuminate_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L54)).
- Уровень 15: +25% Spirit Form Bright Speed Bonus — `special_bonus_unique_keeper_of_the_light_11` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L55)).
- Уровень 15: +90 Blinding Light Damage — `special_bonus_unique_keeper_of_the_light_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L56)).
- Уровень 20: +15s Spirit Form Duration — `special_bonus_unique_keeper_of_the_light_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L57)).
- Уровень 20: +8% Solar Bind Magic Resistance Reduction — `special_bonus_unique_keeper_of_the_light_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L58)).
- Уровень 25: Chakra Magic Strong Dispels — `special_bonus_unique_keeper_of_the_light_14` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L59)).
- Уровень 25: +175 Illuminate Damage — `special_bonus_unique_keeper_of_the_light` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L60)).

## Способности и дополнительные действия

### Illuminate
- ID: `keeper_of_the_light_illuminate` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8712)
- Режим: Point / Channelled; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 13; mana: 100 / 125 / 150 / 175; range: 1800; cast point: 0; channel: 3.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 185 / 290 / 395 / 500 (total_damage); area=400 [radius]; **verified**; AbilityDescription.
- Heal; Ally/Area; {'kind': 'While', 'ability': 'keeper_of_the_light_spirit_form', 'ability_name': 'Spirit Form'}; —; area=400 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light#Illuminate).
- Vision; —/Area; base; —; duration=3.34 / 3.34 / 3.34 / 3.34 [vision_duration]; area=800 / 800 / 800 / 800 [vision_radius]; **verified**; AbilityDescription.
- Vision; —/Area; base; —; duration=10.34 [channel_vision_duration]; area=400 [channel_vision_radius]; **verified**; AbilityDescription.
- ActsWhileChannelling; —/—; {'kind': 'While', 'ability': 'keeper_of_the_light_spirit_form', 'ability_name': 'Spirit Form'}; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light#Spirit_Form).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 | Talent special_bonus_unique_keeper_of_the_light_illuminate_cooldown: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L290) |
| AbilityManaCost | 100 / 125 / 150 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L265) |
| AbilityCastRange | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L255) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L256) |
| AbilityChannelTime | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L261) |
| total_damage | 185 / 290 / 395 / 500 | Talent special_bonus_unique_keeper_of_the_light: Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L271) |
| max_channel_time | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L276) |
| radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L277) |
| range | 1550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L282) |
| speed | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L283) |
| vision_radius | 800 / 800 / 800 / 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L284) |
| vision_duration | 3.34 / 3.34 / 3.34 / 3.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L289) |
| channel_vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L295) |
| channel_vision_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L300) |
| channel_vision_duration | 10.34 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L301) |
| channel_vision_step | 150 / 180 / 210 / 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L302) |

### Blinding Light
- ID: `keeper_of_the_light_blinding_light` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8766)
- Режим: Aoe / Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 21 / 18 / 15; mana: 120 / 130 / 140 / 150; range: 500 / 575 / 650 / 725; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 90 / 140 / 190 / 240 (damage); area=425 / 450 / 475 / 500 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 175 (knockback_distance); duration=0.6 [knockback_duration]; area=425 / 450 / 475 / 500 [radius]; **contradicted**; AbilityDescription.
- Blind; Enemy/Area; base; 45 (miss_rate); duration=4 [duration]; area=425 / 450 / 475 / 500 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 21 / 18 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L730) |
| AbilityManaCost | 120 / 130 / 140 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L696) |
| AbilityCastRange | 500 / 575 / 650 / 725 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L687) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L688) |
| miss_rate | 45 % | Talent special_bonus_unique_keeper_of_the_light_8: Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L706) |
| duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L711) |
| radius | 425 / 450 / 475 / 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L712) |
| knockback_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L717) |
| knockback_distance | 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L718) |
| damage | 90 / 140 / 190 / 240 | Talent special_bonus_unique_keeper_of_the_light_5: Delta 90 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L723) |

### Chakra Magic
- ID: `keeper_of_the_light_chakra_magic` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8731)
- Режим: UnitTarget; цель: Friendly / Hero / Basic; тип урона: —; immunity: AlliesYes; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 17 / 14 / 11; mana: 0; range: 900 / 900 / 900 / 900; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ManaRestore; Ally/Single; base; 105 / 170 / 235 / 300 (mana_restore); **contradicted**; AbilityDescription.
- CooldownReduction; Ally/Single; base; 2.5 / 3.5 / 4.5 / 5.5 (cooldown_reduction); **contradicted**; AbilityDescription.
- Dispel / Strong; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_keeper_of_the_light_14'} / 25; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 17 / 14 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L523) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L505) |
| AbilityCastRange | 900 / 900 / 900 / 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L497) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L498) |
| mana_restore | 105 / 170 / 235 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L516) |
| cooldown_reduction | 2.5 / 3.5 / 4.5 / 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L520) |
| mana_leak_pct | 4.5 / 5 / 5.5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L521) |
| duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L522) |
| self_bonus | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L528) |
| strong_dispel | — | Talent special_bonus_unique_keeper_of_the_light_14: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L529) |

### Solar Bind
- ID: `keeper_of_the_light_radiant_bind` | слот 4 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8724)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 14; mana: 120; range: 750; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Enemy/Single; {'kind': 'While', 'ability': 'keeper_of_the_light_spirit_form', 'ability_name': 'Spirit Form'}; 10 (slow); duration=6 [duration]; **contradicted**; AbilityDescription.
- MagicResistance; Enemy/Single; {'kind': 'While', 'ability': 'keeper_of_the_light_spirit_form', 'ability_name': 'Spirit Form'}; 16 / 24 / 32 (magic_resistance); duration=6 [duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | Shard : Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L404) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L383) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L387) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L375) |
| AbilityCharges | 0 | Shard : Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L414) |
| AbilityChargeRestoreTime | 0 | Shard : Replace 14 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L409) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L393) |
| slow | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L394) |
| magic_resistance | 16 / 24 / 32 % | Talent special_bonus_unique_keeper_of_the_light_3: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L395) |

### Will-O-Wisp
- ID: `keeper_of_the_light_will_o_wisp` | слот 5 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8737)
- Режим: Point / Aoe; цель: Enemy / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 55; mana: 150; range: 800; cast point: 0.1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light#Will-O-Wisp).
- Summon / Uncontrollable; Caster/Single; base; —; duration=13.4 [wisp_duration_tooltip]; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; duration=13.4 [wisp_duration_tooltip]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light#Will-O-Wisp).
- Stun; Enemy/Area; base; 1 (on_duration); area=725 [radius]; **untested**; AbilityDescription.
- Pull; Enemy/Area; base; —; duration=1 [on_duration]; area=725 [radius]; **untested**; AbilityDescription.
- UnobstructedMovement; Enemy/Area; base; —; duration=1 [on_duration]; area=725 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Keeper_of_the_Light#Will-O-Wisp).
- Nuke / Magical; Enemy/Area; base; 85 (wisp_damage); area=725 [radius]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=725 [radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 55 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L449) |
| AbilityManaCost | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L453) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L457) |
| AbilityCastPoint | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L445) |
| on_count | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L463) |
| radius | 725 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L464) |
| hit_count | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L469) |
| wisp_damage | 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L470) |
| off_duration | 1.85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L471) |
| on_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L472) |
| off_duration_initial | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L473) |
| fixed_movement_speed | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L474) |
| wisp_duration_tooltip | 13.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L475) |
| bounty | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L477) |

### Spirit Form
- ID: `keeper_of_the_light_spirit_form` | слот 6 | ultimate, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8747)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 85 / 80 / 75; mana: 75 / 125 / 175; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- CastRange; Caster/Single; base; 100 / 150 / 200 (cast_range); duration=40 / 45 / 50 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; —; duration=40 / 45 / 50 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 85 / 80 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L581) |
| AbilityManaCost | 75 / 125 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L585) |
| duration | 40 / 45 / 50 | Talent special_bonus_unique_keeper_of_the_light_2: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L595) |
| movement_speed | 50 % | Talent special_bonus_unique_keeper_of_the_light_11: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L600) |
| cast_range | 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L605) |
| illuminate_heal | 60 % | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L606) |

### Release Illuminate
- ID: `keeper_of_the_light_illuminate_end` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8721)
- Режим: NoTarget / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L749) |

### Bright Speed
- ID: `keeper_of_the_light_bright_speed` | слот 8 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L8780)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Vision; —/Area; base; —; duration=3 [vision_duration]; area=400 [vision_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| intelligence_per_speed | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L805) |
| movement_per_vision | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L806) |
| vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L807) |
| vision_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_keeper_of_the_light.txt#L808) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
