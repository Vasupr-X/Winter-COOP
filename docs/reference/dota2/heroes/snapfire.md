# Snapfire

ID: 128 • Universal • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=128), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Snapfire). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Поддержка перемещения других сущностей, дистанционный обстрел и характерная баллистика.
- **Свобода применения и контригра:** Использовать Cookie для союзника или атаки, выбирать траекторию; выходить из зоны.
- **Урок для кастомок:** Одна способность может быть одновременно мобильностью и контролем.

## Исходные параметры (Valve API)
- STR 21 + 3.5; AGI 16 + 1.9; INT 21 + 2.2.
- HP 620; mana 327; атака 27–33; броня 3.6666667; MR 25; MS 300; BAT 1.8; range 400. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Support, Nuker, Disabler, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +70 Scatterblast Damage — `special_bonus_unique_snapfire_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L43)).
- Уровень 10: +30 Mortimer Kisses Burn DPS — `special_bonus_unique_snapfire_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L44)).
- Уровень 15: +2 Lil' Shredder Attacks — `special_bonus_unique_snapfire_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L45)).
- Уровень 15: +125 Cast Range — `special_bonus_cast_range_125` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L46)).
- Уровень 20: +2 Lil' Shredder Targets — `special_bonus_unique_snapfire_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L47)).
- Уровень 20: +1s Scatterblast Base Slow and Knockback — `special_bonus_unique_snapfire_scatterblast_knockback` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L48)).
- Уровень 25: +60% Lil' Shredder Attack Damage — `special_bonus_unique_snapfire_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L49)).
- Уровень 25: +6 Mortimer Kisses Launched — `special_bonus_unique_snapfire_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L50)).

## Способности и дополнительные действия

### Scatterblast
- ID: `snapfire_scatterblast` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11357)
- Режим: Point; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 17 / 14 / 11 / 8; mana: 85 / 90 / 95 / 100; range: 800; cast point: 0.4; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 100 / 160 / 220 / 280 (damage); area=800 [AbilityCastRange]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (movement_slow_pct); duration=1 [debuff_duration]; area=800 [AbilityCastRange]; **verified**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 100 (attack_slow_pct); duration=1 [debuff_duration]; area=800 [AbilityCastRange]; **verified**; AbilityDescription.
- Stun; Enemy/Area; {'kind': 'Shard'}; — (shard_stun_duration); area=800 [AbilityCastRange]; **contradicted**; KeyNames.
- Knockback; Enemy/Area; {'kind': 'Shard'}; — (shard_knockback_distance); duration=— [shard_knockback_duration]; area=800 [AbilityCastRange]; **contradicted**; KeyNames.
- Knockback; Enemy/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_snapfire_scatterblast_knockback'} / 20; —; duration=0.3 [knockback_duration]; area=450 [point_blank_range]; **untested**; AbilityDescription.
- Interrupt; Enemy/Area; {'kind': 'Shard'}; —; area=800 [AbilityCastRange]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 14 / 11 / 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L263) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L267) |
| AbilityCastRange | 800 | Facet special_bonus_facet_snapfire_full_bore: Replace 1200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L273) |
| AbilityCastPoint | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L257) |
| damage | 100 / 160 / 220 / 280 | Talent special_bonus_unique_snapfire_7: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L278) |
| blast_speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L283) |
| blast_width_initial | 250 | Facet special_bonus_facet_snapfire_full_bore: Replace 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L284) |
| blast_width_end | 400 | Facet special_bonus_facet_snapfire_full_bore: Replace 270 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L289) |
| debuff_duration | 1 | Talent special_bonus_unique_snapfire_scatterblast_knockback: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L295) |
| movement_slow_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L300) |
| attack_slow_pct | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L301) |
| point_blank_range | 450 | Facet special_bonus_facet_snapfire_full_bore: Replace 650 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L302) |
| point_blank_dmg_bonus_pct | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L307) |
| point_blank_debuff_duration_pct | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L308) |
| shard_knockback_distance | — | Shard : Delta 250 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L315) |
| shard_knockback_duration | — | Shard : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L320) |
| shard_stun_duration | — | Shard : Delta 1.4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L324) |
| shard_bonus_point_blank_dmg_pct | — | Shard : Delta 85 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L328) |
| knockback_duration | 0 | Talent special_bonus_unique_snapfire_scatterblast_knockback: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L332) |

### Firesnap Cookie
- ID: `snapfire_firesnap_cookie` | слот 2 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11370)
- Режим: UnitTarget; цель: Friendly / Hero / Creep; тип урона: Magical; immunity: —; dispel: Strong.
- Valve API: присутствует.
- API CD: 17 / 16 / 15 / 14; mana: 105; range: 650; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Reposition; Ally/Single; base; 425 (jump_horizontal_distance); duration=0.484 [jump_duration]; **contradicted**; AbilityDescription.
- Dash; Caster/Single; base; 425 (jump_horizontal_distance); duration=0.484 [jump_duration]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 130 / 200 / 270 (impact_damage); area=300 [impact_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 1 / 1.4 / 1.8 / 2.2 (impact_stun_duration); area=300 [impact_radius]; **verified**; AbilityDescription.
- Heal; Ally/Single; {'kind': 'Shard'}; 175 (target_heal); **verified**; AbilityDescription.
- Heal; Caster/Single; {'kind': 'Shard'}; 175 (target_heal); **verified**; AbilityDescription.
- TriggersAbility / snapfire_mortimer_kisses; Enemy/—; {'kind': 'Shard'}; 40 (shard_damage_multiplier_tooltip); **verified**; AbilityDescription.
- Vision; —/—; {'kind': 'Shard'}; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Firesnap_Cookie).
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Firesnap_Cookie).
- Interrupt; Enemy/Area; base; —; area=300 [impact_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 17 / 16 / 15 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L579) |
| AbilityManaCost | 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L573) |
| AbilityCastRange | 650 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L564) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L565) |
| AbilityChargeRestoreTime | 21 / 19 / 17 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L591) |
| projectile_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L597) |
| jump_duration | 0.484 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L599) |
| jump_height | 257 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L603) |
| jump_horizontal_distance | 425 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L607) |
| pre_land_anim_time | 0.14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L611) |
| landing_gesture_duration | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L612) |
| impact_radius | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L613) |
| impact_damage | 60 / 130 / 200 / 270 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L618) |
| impact_stun_duration | 1 / 1.4 / 1.8 / 2.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L623) |
| self_cast_delay | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L627) |
| target_heal | 0 | Shard : Delta 175 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L628) |
| shard_damage_multiplier_tooltip | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L634) |

### Lil' Shredder
- ID: `snapfire_lil_shredder` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11402)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 60 / 65 / 70 / 75; range: 800; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 20 / 35 / 50 / 65 (damage); duration=6 [AbilityDuration]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 35 (damage_pct); duration=6 [AbilityDuration]; **untested**; AbilityDescription.
- BaseAttackTime; Caster/Single; base; 1 (base_attack_time); duration=6 [AbilityDuration]; **untested**; AbilityDescription.
- Armor; Enemy/Single; base; 0.5 (armor_reduction_per_attack); duration=5 [armor_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; AbilityDescription.
- AttackRange; Caster/Single; base; 160 / 240 / 320 / 400 (attack_range_bonus); duration=6 [AbilityDuration]; **untested**; AbilityDescription.
- AttackSpeed; Caster/Single; base; 300 (attack_speed_bonus); duration=6 [AbilityDuration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Lil'_Shredder).
- AttackModifier; —/—; base; —; **untested**; AbilityDescription.
- ExtraAttack; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_snapfire_8'} / 20; 2 (extra_targets); **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Lil'_Shredder).
- AffectsBuildings; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Lil'_Shredder).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L680) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L685) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L675) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L674) |
| AbilityDuration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L681) |
| damage | 20 / 35 / 50 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L691) |
| buffed_attacks | 5 | Talent special_bonus_unique_snapfire_2: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L692) |
| damage_pct | 35 % | Talent special_bonus_unique_snapfire_6: Delta 60 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L697) |
| attack_speed_bonus | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L702) |
| attack_range_bonus | 160 / 240 / 320 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L703) |
| buff_duration_tooltip | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L704) |
| base_attack_time | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L705) |
| armor_reduction_per_attack | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L706) |
| armor_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L707) |
| extra_targets | — | Talent special_bonus_unique_snapfire_8: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L708) |

### Gobble Up
- ID: `snapfire_gobble_up` | слот 4 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11437)
- Режим: UnitTarget; цель: Custom / Custom; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 40; mana: 120; range: 150; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Hidden; Ally/Single; base; —; duration=— [max_time_in_belly]; **verified**; AbilityDescription.
- Hidden; Enemy/Single; base; —; duration=— [max_time_in_belly]; **verified**; AbilityDescription.
- Bounty; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L465) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L460) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L464) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L456) |
| max_time_in_belly | — | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L469) |

### Spit Out
- ID: `snapfire_spit_creep` | слот 5 | has_scepter_upgrade, granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11448)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 3000; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; —; area=400 [impact_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 1.2 (stun_duration); area=400 [impact_radius]; **untested**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 100 (burn_damage); duration=3 [burn_ground_duration]; area=400 [impact_radius]; **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 25 (move_slow_pct); duration=3 [burn_ground_duration]; area=400 [impact_radius]; **untested**; AbilityDescription.
- Vision; —/Area; base; —; area=500 [projectile_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Spit_Out).
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Spit_Out).
- Reposition; Ally/Single; base; —; **untested**; AbilityDescription.
- Reposition; Enemy/Single; base; —; **untested**; AbilityDescription.
- InstantKill; Ally/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Spit_Out).
- InstantKill; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Spit_Out).
- Interrupt; Enemy/Area; base; —; area=400 [impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L506) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L496) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L497) |
| projectile_speed | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L512) |
| projectile_width | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L513) |
| impact_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L518) |
| projectile_vision | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L523) |
| burn_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L528) |
| burn_damage | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L529) |
| move_slow_pct | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L530) |
| burn_ground_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L534) |
| min_lob_travel_time | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L535) |
| max_lob_travel_time | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L536) |
| burn_linger_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L537) |
| stun_duration | 1.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L538) |
| min_height_above_lowest | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L539) |
| min_height_above_highest | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L540) |
| min_acceleration | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L541) |
| max_acceleration | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L542) |

### Mortimer Kisses
- ID: `snapfire_mortimer_kisses` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11419)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 120 / 110 / 100; mana: 125 / 150 / 175; range: 3000; cast point: 0.5; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 180 / 250 / 320 (damage_per_impact); area=275 [impact_radius]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 60 / 80 / 100 (burn_damage); duration=3.5 [burn_ground_duration]; area=275 [impact_radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 15 / 20 / 25 (move_slow_pct); duration=3.5 [burn_ground_duration]; area=275 [impact_radius]; **contradicted**; AbilityDescription.
- Disarm; Caster/Single; base; 5.5 (AbilityDuration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Mortimer_Kisses).
- MoveSpeed; Caster/Single; base; —; duration=5.5 [AbilityDuration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Mortimer_Kisses).
- Vision; —/Area; base; —; area=500 [projectile_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Mortimer_Kisses).
- Vision; —/Area; base; —; duration=5.5 [AbilityDuration]; area=275 [impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Snapfire#Mortimer_Kisses).
- TurnRate; Caster/Single; base; 75 (turn_rate); duration=5.5 [AbilityDuration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 120 / 110 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L375) |
| AbilityManaCost | 125 / 150 / 175 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L380) |
| AbilityCastRange | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L365) |
| AbilityCastPoint | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L366) |
| AbilityDuration | 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L376) |
| projectile_count | 8 | Talent special_bonus_unique_snapfire_1: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L386) |
| has_bonus_projectile | — | Talent special_bonus_unique_snapfire_1: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L391) |
| projectile_speed | 1300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L395) |
| projectile_width | 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L396) |
| impact_radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L401) |
| damage_per_impact | 180 / 250 / 320 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L406) |
| duration_tooltip | 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L410) |
| projectile_vision | 500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L411) |
| turn_rate | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L416) |
| burn_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L417) |
| burn_damage | 60 / 80 / 100 | Talent special_bonus_unique_snapfire_5: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L418) |
| move_slow_pct | 15 / 20 / 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L424) |
| burn_ground_duration | 3.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L428) |
| dist_change_speed | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L429) |
| min_range | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L430) |
| min_lob_travel_time | 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L431) |
| max_lob_travel_time | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L432) |
| delay_after_last_projectile | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L433) |
| burn_linger_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L434) |

### Boomstick
- ID: `snapfire_boomstick` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11384)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageAmplification; Caster/Single; base; 35 (damage_amp_max); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| damage_amp_max | 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L736) |
| distance_threshold_max | 495 | HeroLevel : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L737) |
| distance_threshold_min | 50 | HeroLevel : Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_snapfire.txt#L742) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
