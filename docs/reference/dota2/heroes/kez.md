# Kez

ID: 145 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=145), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Kez). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Два боевых дисциплинарных набора: переключение меняет доступные действия и ритм.
- **Свобода применения и контригра:** Подготовить нужный стиль под дистанцию и угрозу; реагировать на выбранное состояние.
- **Урок для кастомок:** Смена формы интересна не количеством кнопок, а разными способами решения задач.

## Исходные параметры (Valve API)
- STR 20 + 2.8; AGI 27 + 3.5; INT 18 + 1.9.
- HP 600; mana 291; атака 49–55; броня 5.5; MR 25; MS 310; BAT 1.9; range 225. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +6% Switch Discipline Swap Bonuses — `special_bonus_unique_kez_switch_weapons_swap_bonus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L39)).
- Уровень 10: +50 Raptor Dance Radius — `special_bonus_unique_kez_raptor_dance_radius` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L40)).
- Уровень 15: +2s Falcon Rush Duration — `special_bonus_unique_kez_falcon_rush_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L41)).
- Уровень 15: +1 Raptor Dance Strike — `special_bonus_unique_kez_raptor_dance_strikes` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L42)).
- Уровень 20: +3.5% Kazurai Katana Damage Per Second — `special_bonus_unique_kez_kazura_katana_bleed_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L43)).
- Уровень 20: 40 Bonus Attack Speed During Falcon Rush — `special_bonus_unique_kez_falcon_rush_attack_speed` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L44)).
- Уровень 25: +80% Shodo Sai Critical Strike — `special_bonus_unique_kez_mark_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L45)).
- Уровень 25: +1 Echo Slash Attack — `special_bonus_unique_kez_echo_slash_strike_count` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L46)).

## Способности и дополнительные действия

### Echo Slash
- ID: `kez_echo_slash` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12276)
- Режим: NoTarget; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 75 / 90 / 105 / 120; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 30 / 45 / 60 / 75 (katana_echo_damage); area=200 [katana_radius]; **verified**; AbilityDescription.
- ExtraAttack; Enemy/Area; base; 40 / 70 / 100 / 130 (echo_base_damage); area=200 [katana_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 100 (tag_slow); duration=0.25 [tag_slow_duration]; area=200 [katana_radius]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Echo_Slash).
- Blink; Caster/Single; base; 250 (travel_distance); **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Echo_Slash).
- TriggersAbility / kez_falcon_rush; Enemy/Area; base; —; area=200 [katana_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Echo_Slash).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L290) |
| AbilityManaCost | 75 / 90 / 105 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L294) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L286) |
| katana_echo_damage | 30 / 45 / 60 / 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L300) |
| echo_base_damage | 40 / 70 / 100 / 130 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L306) |
| katana_strikes | 2 | Talent special_bonus_unique_kez_echo_slash_strike_count: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L312) |
| strike_interval | 1.2 | Talent special_bonus_unique_kez_echo_slash_strike_count: Delta -0.6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L317) |
| katana_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L322) |
| katana_distance | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L327) |
| travel_distance | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L328) |
| tag_slow | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L329) |
| tag_slow_duration | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L330) |

### Grappling Claw
- ID: `kez_grappling_claw` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12289)
- Режим: UnitTarget / RootDisables; цель: Enemy / Hero / Basic / Tree; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 11 / 9 / 7; mana: 40; range: 650 / 750 / 850 / 950; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Grappling_Claw).
- Dash; Caster/Single; base; 650 / 750 / 850 / 950 (AbilityCastRange); **verified**; AbilityDescription.
- MoveSpeed; Enemy/Single; base; 70 / 80 / 90 / 100 (katana_ms_slow_pct); duration=0.7 / 0.8 / 0.9 / 1 [debuff_duration]; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Grappling_Claw).
- Stun; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Grappling_Claw).
- ExtraAttack; Enemy/Single; base; —; **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Grappling_Claw).
- TriggersAbility / kez_falcon_rush; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Grappling_Claw).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 11 / 9 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L362) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L361) |
| AbilityCastRange | 650 / 750 / 850 / 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L357) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L354) |
| land_distance | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L369) |
| projectile_speed | 3000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L370) |
| grapple_speed | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L371) |
| max_distance_break | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L372) |
| debuff_duration | 0.7 / 0.8 / 0.9 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L373) |
| katana_ms_slow_pct | 70 / 80 / 90 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L374) |

### Kazurai Katana
- ID: `kez_kazurai_katana` | слот 3 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12299)
- Режим: Attack / UnitTarget; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: Basic.
- Valve API: присутствует.
- API CD: 24 / 18 / 12 / 6; mana: 40; range: 200; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Physical; Enemy/Single; base; 3 / 6 / 9 / 12 (katana_bleed_attack_damage_pct); duration=7 [katana_bleed_duration]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- HealReduction; Enemy/Single; base; —; duration=7 [katana_bleed_duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Kazurai_Katana).
- Root; Enemy/Single; base; 0.5 (impale_duration); **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Single; base; 50 (bleed_as_rupture_pct); **untested**; AbilityDescription.
- Stun; Caster/Single; base; 0.5 (impale_duration); **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Kazurai_Katana).
- Lifesteal; Caster/Single; {'kind': 'Shard'}; 100 (lifesteal_pct); **contradicted**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Shard'}; 0.5 (impale_duration); **verified**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Kazurai_Katana).
- Interrupt; Enemy/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Town_Portal_Scroll#Teleport).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 18 / 12 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L411) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L410) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L407) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L406) |
| katana_bleed_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L417) |
| katana_bleed_attack_damage_pct | 3 / 6 / 9 / 12 % | Talent special_bonus_unique_kez_kazura_katana_bleed_damage: Delta 3.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L418) |
| impale_duration | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L425) |
| bleed_as_rupture_pct | 50 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L426) |
| lifesteal_pct | 0 % | Shard : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L432) |
| creep_lifesteal_reduction_pct | 0 | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L437) |
| max_stacks | 500 | Shard : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L442) |
| backstab_angle | 0 | Shard : Delta 105 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L447) |

### Switch Discipline
- ID: `kez_switch_weapons` | слот 4 | innate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12253)
- Режим: NoTarget / Immediate / IgnoreInvisible / IgnoreSilence; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 8; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 225 (katana_attack_range); **untested**; AbilityDescription.
- BaseAttackTime; Caster/Single; base; 1.9 (katana_base_attack_time); **untested**; AbilityDescription.
- AttackRange; Caster/Single; base; 150 (sai_attack_range); **untested**; AbilityDescription.
- BaseAttackTime; Caster/Single; base; 1.5 (sai_base_attack_time); **untested**; AbilityDescription.
- DamageAmplification; Caster/Single; base; 12 (katana_swap_bonus_damage); **untested**; AbilityDescription.
- AttackDamage; Caster/Single; base; 12 (katana_agility_bonus_base_damage); **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 12 (sai_swap_bonus_movement_speed); duration=2 [sai_swap_duration]; **untested**; AbilityDescription.
- CooldownReset; Caster/Single; {'kind': 'Scepter'}; —; **untested**; AbilityDescription.
- CooldownReduction; Caster/Single; {'kind': 'Scepter'}; —; duration=3 [scepter_cooldown_timer]; **untested**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Switch_Discipline).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 8 | HeroLevel : Delta -0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L260) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L229) |
| katana_attack_range | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L235) |
| katana_base_attack_time | 1.9 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L236) |
| katana_agility_bonus_base_damage | 12 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L237) |
| katana_swap_bonus_damage | 12 % | Talent special_bonus_unique_kez_switch_weapons_swap_bonus: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L243) |
| sai_attack_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L250) |
| sai_base_attack_time | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L251) |
| sai_swap_bonus_movement_speed | 12 % | Talent special_bonus_unique_kez_switch_weapons_swap_bonus: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L252) |
| sai_swap_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L257) |
| scepter_cooldown_timer | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L265) |

### Raptor Dance
- ID: `kez_raptor_dance` | слот 5 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12317)
- Режим: NoTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 40 / 35 / 30; mana: 100 / 125 / 150; range: 0; cast point: 1; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- Stun; Caster/Single; base; 1 (AbilityCastPoint); **contradicted**; AbilityDescription.
- Invulnerability; Caster/Single; base; —; duration=0.2 [invuln_period]; **verified**; AbilityDescription.
- DebuffImmunity; Caster/Single; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raptor_Dance).
- Nuke / Physical; Enemy/Area; base; 50 / 100 / 150 (base_damage); area=425 [radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 2.75 / 3.25 / 3.75 (max_health_damage_pct); area=425 [radius]; **untested**; AbilityDescription.
- Lifesteal; Caster/Single; base; 100 (lifesteal_pct); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; External.
- TrueStrike; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raptor_Dance).
- Disarm; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raptor_Dance).
- Silence; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raptor_Dance).
- Mute; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raptor_Dance).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L489) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L483) |
| AbilityCastPoint | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L474) |
| strike_interval | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L494) |
| strikes | 4 | Talent special_bonus_unique_kez_raptor_dance_strikes: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L495) |
| radius | 425 | Talent special_bonus_unique_kez_raptor_dance_radius: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L500) |
| base_damage | 50 / 100 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L506) |
| max_health_damage_pct | 2.75 / 3.25 / 3.75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L511) |
| lifesteal_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L516) |
| illusion_lifesteal_pct | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L517) |
| invuln_period | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L519) |
| basic_dispel | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L522) |

### Falcon Rush
- ID: `kez_falcon_rush` | слот 6 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12329)
- Режим: NoTarget / Immediate; цель: Enemy / —; тип урона: —; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 21 / 18 / 15 / 12; mana: 85 / 90 / 95 / 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Dash; Caster/Single; base; 525 (rush_range); **contradicted**; AbilityDescription.
- Haste; Caster/Single; base; 850 (rush_speed); duration=3.75 / 4.5 / 5.25 / 6 [duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Falcon_Rush).
- ExtraAttack; Enemy/Single; base; 30 / 35 / 40 / 45 (base_echo_damage); **verified**; AbilityDescription.
- ItemPotency; Caster/Single; base; 30 / 35 / 40 / 45 (base_echo_damage); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Kez#Falcon_Rush).
- SlowResistance; Caster/Single; base; 15 / 30 / 45 / 60 (slow_resist); duration=3.75 / 4.5 / 5.25 / 6 [duration]; **untested**; AbilityDescription.
- Phase; Caster/Single; base; —; duration=3.75 / 4.5 / 5.25 / 6 [duration]; **untested**; AbilityDescription.
- AttackSpeed; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_kez_falcon_rush_attack_speed'} / 20; 40 (bonus_attack_speed); duration=3.75 / 4.5 / 5.25 / 6 [duration]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 21 / 18 / 15 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L550) |
| AbilityManaCost | 85 / 90 / 95 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L554) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L546) |
| rush_range | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L560) |
| rush_speed | 850 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L561) |
| base_echo_damage | 30 / 35 / 40 / 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L562) |
| slow_resist | 15 / 30 / 45 / 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L567) |
| duration | 3.75 / 4.5 / 5.25 / 6 | Talent special_bonus_unique_kez_falcon_rush_duration: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L568) |
| break_range | 825 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L574) |
| bonus_attack_speed | — | Talent special_bonus_unique_kez_falcon_rush_attack_speed: Replace 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L575) |

### Talon Toss
- ID: `kez_talon_toss` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12343)
- Режим: UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 13 / 11 / 9 / 7; mana: 60 / 65 / 70 / 75; range: 650 / 750 / 850 / 950; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Single; base; 80 / 140 / 200 / 260 (damage); **verified**; AbilityDescription.
- Silence; Enemy/Single; base; 2 / 2.25 / 2.5 / 2.75 (silence_duration); **verified**; AbilityDescription.
- TrueStrike; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 13 / 11 / 9 / 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L615) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L614) |
| AbilityCastRange | 650 / 750 / 850 / 950 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L609) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L608) |
| damage | 80 / 140 / 200 / 260 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L627) |
| speed | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L632) |
| silence_duration | 2 / 2.25 / 2.5 / 2.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L633) |

### Shodo Sai
- ID: `kez_shodo_sai` | слот 8 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12354)
- Режим: Point / Immediate; цель: — / —; тип урона: —; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 24 / 18 / 12 / 6; mana: 30 / 20 / 10 / 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Critical; Caster/Single; base; 125 / 150 / 175 / 200 (base_crit_pct); **verified**; AbilityDescription.
- Bash; Enemy/Single; base; —; duration=0.5 / 0.6 / 0.7 / 0.8 [stun_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Kez#Shodo_Sai).
- Stun; Enemy/Single; base; 0.5 / 0.6 / 0.7 / 0.8 (stun_duration); **verified**; AbilityDescription.
- Disarm; Caster/Single; base; 1.5 (parry_duration); **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 25 (speed_penalty); duration=1.5 [parry_duration]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Shodo_Sai).
- NeedsKind; Caster/Single; base; —; duration=1.5 [parry_duration]; **untested**; AbilityDescription.
- Stun; Enemy/Single; base; 0.4 (parry_stun_duration); **verified**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Shard'}; 0.2 (parry_bonus_stun_duration); **contradicted**; AbilityDescription.
- Critical; Caster/Single; {'kind': 'Shard'}; 50 (parry_bonus_crit); **contradicted**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 24 / 18 / 12 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L669) |
| AbilityManaCost | 30 / 20 / 10 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L668) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L664) |
| sai_proc_vuln_chance | 24 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L675) |
| base_crit_pct | 125 / 150 / 175 / 200 % | Talent special_bonus_unique_kez_mark_damage: Delta 80 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L678) |
| stun_duration | 0.5 / 0.6 / 0.7 / 0.8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L685) |
| vuln_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L687) |
| forward_angle | 180 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L689) |
| speed_penalty | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L690) |
| parry_duration | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L691) |
| parry_bonus_crit | 0 % | Shard : Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L692) |
| parry_bonus_stun_duration | 0 | Shard : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L697) |
| parry_stun_duration | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L702) |
| parry_only_heroes | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L703) |

### Raven's Veil
- ID: `kez_ravens_veil` | слот 9 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12374)
- Режим: NoTarget; цель: Enemy / Hero; тип урона: —; immunity: EnemiesYes; dispel: Strong.
- Valve API: присутствует.
- API CD: 40 / 35 / 30; mana: 100 / 125 / 150; range: 0; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / kez_shodo_sai; Enemy/Area; base; —; area=1500 [blast_radius]; **verified**; AbilityDescription.
- VisionRange; Enemy/Area; base; —; duration=4 [blind_duration]; area=1500 [blast_radius]; **verified**; AbilityDescription.
- Dispel / Basic; Caster/Single; base; —; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 15 / 25 / 35 (bonus_ms); duration=8 / 10 / 12 [buff_duration]; **verified**; AbilityDescription.
- Invisibility; Caster/Single; base; —; duration=8 / 10 / 12 [buff_duration]; **verified**; AbilityDescription.
- Vision; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Kez#Raven's_Veil).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 40 / 35 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L759) |
| AbilityManaCost | 100 / 125 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L753) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L749) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L748) |
| blast_radius | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L764) |
| blast_speed | 1500 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L769) |
| buff_duration | 8 / 10 / 12 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L770) |
| blind_duration | 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L774) |
| bonus_ms | 15 / 25 / 35 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L775) |
| basic_dispel | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L777) |
| mark_only_heroes | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L789) |

### Cancel
- ID: `kez_shodo_sai_parry_cancel` | слот 10 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12370)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L720) |
| AbilityCastRange | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L722) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_kez.txt#L721) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41d / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
