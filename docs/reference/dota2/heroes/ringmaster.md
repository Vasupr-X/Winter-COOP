# Ringmaster

ID: 131 • Intelligence • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=131), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Ringmaster). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Цирковой арсенал сочетает спасение, вынужденное движение и меняемые сувениры.
- **Свобода применения и контригра:** Выбирать инструмент и направление воздействия; реагировать на сценические угрозы.
- **Урок для кастомок:** Случайные инструменты полезны, если каждый даёт отдельную функцию.

## Исходные параметры (Valve API)
- STR 21 + 2.1; AGI 11 + 1.6; INT 25 + 3.
- HP 620; mana 375; атака 48–58; броня 2.8333335; MR 25; MS 310; BAT 1.7; range 575. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +1 Impalement Arts Charge — `special_bonus_unique_ringmaster_dagger_charge` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L51)).
- Уровень 10: +75 Tame the Beasts Radius — `special_bonus_unique_ringmaster_whip_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L52)).
- Уровень 15: Impalement Arts Penetrates One Target — `special_bonus_unique_ringmaster_dagger_penetrates` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L53)).
- Уровень 15: Debuff Immunity While Channeling Tame the Beasts — `special_bonus_unique_ringmaster_whip_debuff_immunity` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L54)).
- Уровень 20: +2s Impalement Arts Bleed and Slow Duration — `special_bonus_unique_ringmaster_dagger_bleed_and_slow_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L55)).
- Уровень 20: +75/+300 Tame the Beasts Min/Max Damage — `special_bonus_unique_ringmaster_whip_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L56)).
- Уровень 25: +150 Wheel of Wonder Radius and Range — `special_bonus_unique_ringmaster_wheel_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L57)).
- Уровень 25: Escape Act Grants Strong Dispel and Flying — `special_bonus_unique_ringmaster_the_box_strong_dispel_and_flying` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L58)).

## Способности и дополнительные действия

### Tame the Beasts
- ID: `ringmaster_tame_the_beasts` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12111)
- Режим: Point / Aoe / Channelled; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 90 / 105 / 120 / 135; range: 700; cast point: 0; channel: 1.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 50 / 75 / 100 / 125 (damage_min); area=450 [start_width]; **verified**; ClientTest.
- Fear; Enemy/Area; base; 0.6 / 0.8 / 1 / 1.2 (fear_duration_max); area=450 [start_width]; **verified**; AbilityDescription.
- Phase; Enemy/Area; base; —; duration=0.6 / 0.8 / 1 / 1.2 [fear_duration_max]; area=450 [start_width]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Tame_the_Beasts).
- DebuffImmunity; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ringmaster_whip_debuff_immunity'} / 15; —; duration=1 [AbilityChannelTime]; **untested**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ringmaster_whip_debuff_immunity'} / 15; 50 (magic_resist); duration=1 [AbilityChannelTime]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=450 [start_width]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L373) |
| AbilityManaCost | 90 / 105 / 120 / 135 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L374) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L367) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L365) |
| AbilityChannelTime | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L366) |
| start_width | 450 | Talent special_bonus_unique_ringmaster_whip_radius: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L380) |
| end_width | 200 | Talent special_bonus_unique_ringmaster_whip_radius: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L386) |
| damage_min | 50 / 75 / 100 / 125 | Talent special_bonus_unique_ringmaster_whip_damage: Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L392) |
| damage_max | 180 / 280 / 380 / 480 | Talent special_bonus_unique_ringmaster_whip_damage: Delta 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L397) |
| crack_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L402) |
| max_multiplier | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L403) |
| magic_resist | 0 | Talent special_bonus_unique_ringmaster_whip_debuff_immunity: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L412) |
| has_debuff_immunity | 0 | Talent special_bonus_unique_ringmaster_whip_debuff_immunity: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L417) |
| fear_duration_min | 0.1 / 0.2 / 0.3 / 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L422) |
| fear_duration_max | 0.6 / 0.8 / 1 / 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L423) |

### Escape Act
- ID: `ringmaster_the_box` | слот 2 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12124)
- Режим: UnitTarget; цель: Friendly / Hero; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 38 / 32 / 26 / 20; mana: 120; range: 600; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Untargetable; Ally/Single; base; —; duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; AbilityDescription.
- Phase; Ally/Single; base; —; duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; AbilityDescription.
- Silence; Ally/Single; base; 2 / 2.4 / 2.8 / 3.2 (invis_duration); **verified**; AbilityDescription.
- Mute; Ally/Single; base; 2 / 2.4 / 2.8 / 3.2 (invis_duration); **verified**; AbilityDescription.
- Disarm; Ally/Single; base; 2 / 2.4 / 2.8 / 3.2 (invis_duration); **verified**; AbilityDescription.
- Transformation; Ally/Single; base; —; duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Escape_Act).
- Disjoint; Ally/Single; base; —; duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Escape_Act).
- MagicResistance; Ally/Single; base; 50 / 60 / 70 / 80 (magic_resist); duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; AbilityDescription.
- MoveSpeed; Ally/Single; base; 0 / 8 / 16 / 24 (move_speed); duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; AbilityDescription.
- SlowResistance; Ally/Single; base; 100 (slow_resist); duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **contradicted**; AbilityDescription.
- Dispel / Strong; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ringmaster_the_box_strong_dispel_and_flying'} / 25; —; **verified**; AbilityDescription.
- Flying; Ally/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_ringmaster_the_box_strong_dispel_and_flying'} / 25; —; duration=2 / 2.4 / 2.8 / 3.2 [invis_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 300 (explosion_damage); area=225 [explosion_radius]; **verified**; AbilityDescription.
- TriggersAbility / ringmaster_impalement; Enemy/Area; {'kind': 'Scepter'}; 8 (launch_daggers_count); area=1200 [launch_daggers_range]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 38 / 32 / 26 / 20 | Scepter : Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L525) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L481) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L487) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L474) |
| AbilityChargeRestoreTime | 0 / 0 / 0 / 0 | Scepter : PerLevel — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L530) |
| leash_radius | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L491) |
| invis_duration | 2 / 2.4 / 2.8 / 3.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L496) |
| move_speed | 0 / 8 / 16 / 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L497) |
| magic_resist | 50 / 60 / 70 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L498) |
| slow_resist | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L499) |
| transform_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L500) |
| model_scale_time | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L501) |
| leap_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L504) |
| leap_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L505) |
| leap_acceleration | 20000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L506) |
| strong_dispel | — | Talent special_bonus_unique_ringmaster_the_box_strong_dispel_and_flying: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L513) |
| grant_flying | — | Talent special_bonus_unique_ringmaster_the_box_strong_dispel_and_flying: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L517) |
| max_charges | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L521) |
| launch_daggers_count | — | Scepter : Replace 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L535) |
| launch_daggers_range | — | Scepter : Replace 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L539) |
| explosion_radius | — | Scepter : Replace 225 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L544) |
| explosion_damage | — | Scepter : Replace 300 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L549) |

### Impalement Arts
- ID: `ringmaster_impalement` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12146)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 1; mana: 50; range: 2400; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 20 / 40 / 60 / 80 (damage_impact); **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 3 / 4 / 5 / 6 (bleed_health_pct); duration=4 [bleed_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 60 / 75 / 90 / 105 (bleed_creep_dps); duration=4 [bleed_duration]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 100 (slow_percent); duration=0.5 / 0.6 / 0.7 / 0.8 [slow_duration]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=200 [dagger_vision]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Impalement_Arts).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L652) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L653) |
| AbilityCastRange | 2400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L646) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L645) |
| AbilityCharges | 3 | Talent special_bonus_unique_ringmaster_dagger_charge: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L686) |
| AbilityChargeRestoreTime | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L648) |
| damage_impact | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L659) |
| bleed_health_pct | 3 / 4 / 5 / 6 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L664) |
| bleed_creep_dps | 60 / 75 / 90 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L665) |
| bleed_duration | 4 | Talent special_bonus_unique_ringmaster_dagger_bleed_and_slow_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L666) |
| slow_percent | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L671) |
| slow_duration | 0.5 / 0.6 / 0.7 / 0.8 | Talent special_bonus_unique_ringmaster_dagger_bleed_and_slow_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L672) |
| dagger_speed | 1350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L677) |
| dagger_width | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L678) |
| dagger_vision | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L679) |
| tick_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L680) |
| dagger_pass_through | 0 | Talent special_bonus_unique_ringmaster_dagger_penetrates: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L681) |

### Souvenir Slot
- ID: `ringmaster_empty_souvenir` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12156)
- Режим: Passive / NotLearnable / IsFakeItem; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
Числовые ключи отсутствуют в этой записи.

### Spotlight
- ID: `ringmaster_spotlight` | слот 5 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12102)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30; mana: 50; range: 1500; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Blind; Enemy/Area; base; 45 (miss_chance); area=275 [radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Area; base; —; area=275 [radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 30 (illusion_percent_damage); area=275 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L320) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L321) |
| AbilityCastRange | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L319) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L314) |
| AbilityDuration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L322) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L329) |
| illusion_percent_damage | 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L334) |
| pulse_interval | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L335) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L336) |
| miss_chance | 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L337) |
| initial_speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L338) |
| sweep_speed | 0.785 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L339) |
| sweep_radius | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L340) |
| linger_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L341) |
| spotlight_count | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L342) |

### Wheel of Wonder
- ID: `ringmaster_wheel` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12137)
- Режим: Point / Aoe; цель: — / Hero; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 90 / 80 / 70; mana: 150 / 225 / 300; range: 1400; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Knockback; Enemy/Area; base; 100 (knockback_distance); duration=0.35 [knockback_duration]; area=100 [knockback_radius]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 50 / 70 / 90 (aura_damage); area=500 [mesmerize_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -50 (aura_slow); area=500 [mesmerize_radius]; **verified**; AbilityDescription.
- Pull; Enemy/Area; base; —; duration=2.5 / 2.75 / 3 [wheel_stun]; area=500 [mesmerize_radius]; **verified**; AbilityDescription.
- Silence; Enemy/Area; base; 2.5 / 2.75 / 3 (wheel_stun); area=500 [mesmerize_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Mute; Enemy/Area; base; 2.5 / 2.75 / 3 (wheel_stun); area=500 [mesmerize_radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Disarm; Enemy/Area; base; 2.5 / 2.75 / 3 (wheel_stun); area=500 [mesmerize_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Phase; Enemy/Area; base; —; duration=2.5 / 2.75 / 3 [wheel_stun]; area=500 [mesmerize_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- UnobstructedMovement; Enemy/Area; base; —; duration=2.5 / 2.75 / 3 [wheel_stun]; area=500 [mesmerize_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Stun; Enemy/Area; base; 2.5 / 2.75 / 3 (wheel_stun); area=500 [mesmerize_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Nuke / Magical; Enemy/Single; base; 275 / 425 / 575 (explosion_damage); **untested**; AbilityDescription.
- Ward / Uncontrollable; Caster/Single; base; —; duration=4 [trap_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Vision; —/Area; base; —; area=400 [vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Wheel_of_Wonder).
- Interrupt; Enemy/Area; base; —; area=500 [mesmerize_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 90 / 80 / 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L585) |
| AbilityManaCost | 150 / 225 / 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L590) |
| AbilityCastRange | 1400 | Talent special_bonus_unique_ringmaster_wheel_radius: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L604) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L584) |
| min_range | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L596) |
| mesmerize_radius | 500 | Talent special_bonus_unique_ringmaster_wheel_radius: Delta 150 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L597) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L603) |
| trap_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L609) |
| wheel_stun | 2.5 / 2.75 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L610) |
| face_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L611) |
| aura_tick_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L612) |
| aura_damage | 50 / 70 / 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L613) |
| aura_slow | -50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L614) |
| explosion_damage | 275 / 425 / 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L615) |
| vision_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L616) |
| tick_rate | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L618) |
| vision_cone | 0.08715 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L619) |
| knockback_radius | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L620) |
| knockback_duration | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L621) |
| knockback_distance | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L622) |
| knockback_height | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L623) |

### Crack
- ID: `ringmaster_tame_the_beasts_crack` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12121)
- Режим: NoTarget / Immediate / NotLearnable / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L448) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L453) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L444) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L449) |

### Dark Carnival Barker
- ID: `ringmaster_dark_carnival_souvenirs` | слот 8 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12159)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| souvenir_collection_range | 925 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L723) |
| use_souvenir_set_1 | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L724) |

### Funhouse Mirror
- ID: `ringmaster_funhouse_mirror` | слот 9 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12164)
- Режим: NoTarget / IgnoreSilence / AffectedByMute / IsFakeItem / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 3; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; 1 (images_count); duration=18 [illusion_duration]; **untested**; AbilityDescription.
- ItemPotency; Owned/Single; base; 25 (illusion_effectiveness); **untested**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=0.2 [invuln_duration]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; duration=0.2 [invuln_duration]; area=1000 [vision_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Funhouse_Mirror).
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Funhouse_Mirror).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L744) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L746) |
| AbilityCharges | 99 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L748) |
| AbilityChargeRestoreTime | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L749) |
| images_count | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L756) |
| illusion_effectiveness | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L757) |
| illusion_duration | 18 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L758) |
| images_do_damage_percent_melee | -67 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L759) |
| tooltip_damage_outgoing_melee | 33 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L760) |
| images_take_damage_percent | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L761) |
| tooltip_damage_incoming_total_pct | 300 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L762) |
| tooltip_damage_outgoing_ranged | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L764) |
| invuln_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L765) |
| vision_radius | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L766) |
| num_scale_sets | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L767) |
| model_scale_animate_time | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L768) |
| illusion_model_scale_3 | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L771) |
| health_bar_offset_1 | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L772) |
| health_bar_offset_2 | 220 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L773) |
| health_bar_offset_3 | 280 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L774) |

### Strongman Tonic
- ID: `ringmaster_strongman_tonic` | слот 10 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12172)
- Режим: UnitTarget / IgnoreSilence / AffectedByMute / IsFakeItem / NotLearnable; цель: Friendly / Hero; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 3; mana: 0; range: 750; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Strength; Ally/Single; base; 5 (strength_bonus_base); duration=8 [duration]; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Strongman_Tonic).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L829) |
| AbilityCastRange | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L828) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L831) |
| AbilityCharges | 99 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L834) |
| AbilityChargeRestoreTime | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L835) |
| projectile_speed | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L842) |
| strength_bonus_base | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L843) |
| strength_bonus_per_level | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L844) |
| model_scale | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L845) |
| model_scale_animate_time | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L846) |
| duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L847) |
| effect_strength_max_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L848) |

### Whoopee Cushion
- ID: `ringmaster_whoopee_cushion` | слот 11 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12169)
- Режим: NoTarget / IgnoreSilence / AffectedByMute / IsFakeItem / RootDisables / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 3; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 400 (leap_distance); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; -35 (fart_cloud_slow); duration=3 [fart_cloud_duration]; area=300 [fart_cloud_radius]; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Whoopee_Cushion).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L790) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L792) |
| AbilityCharges | 99 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L794) |
| AbilityChargeRestoreTime | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L795) |
| leap_distance | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L802) |
| leap_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L803) |
| leap_acceleration | 10000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L804) |
| fart_cloud_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L805) |
| fart_cloud_slow | -35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L806) |
| fart_cloud_aura_linger_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L807) |
| fart_cloud_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L808) |

### Unicycle
- ID: `ringmaster_summon_unicycle` | слот 12 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12178)
- Режим: NoTarget / IgnoreSilence / AffectedByMute / IsFakeItem / RootDisables / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 3; mana: 0; range: 0; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Caster/Single; base; 750 (max_speed); duration=15 [mount_duration]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Ringmaster#Unicycle).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L867) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L869) |
| AbilityCharges | 99 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L871) |
| AbilityChargeRestoreTime | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L872) |
| mount_cast_point | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L879) |
| mount_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L880) |
| tree_impact_speed_divisor | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L881) |
| max_speed | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L882) |
| acceleration | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L883) |
| turn_rate_min | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L884) |
| turn_rate_max | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L885) |
| impact_radius | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L886) |
| knockback_distance | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L887) |
| damage_grace_period | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L888) |
| damage_threshold | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_ringmaster.txt#L889) |

## История
Патчи в сравнимом машинном архиве: 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
