# Primal Beast

ID: 137 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=137), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Primal_Beast). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Инерция и движение создают урон, полученный урон влияет на ответный потенциал.
- **Свобода применения и контригра:** Выбирать маршрут Onslaught/Trample, приоритет захвата; избегать траекторий.
- **Урок для кастомок:** Движение как наступательное действие, а не только позиционирование.

## Исходные параметры (Valve API)
- STR 26 + 4.3; AGI 15 + 1; INT 16 + 1.7.
- HP 720; mana 267; атака 62–74; броня 4.5; MR 25; MS 305; BAT 1.9; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Initiator, Durable, Disabler. Facets в API: 0.

## Таланты
- Уровень 10: +25 Damage — `special_bonus_attack_damage_25` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L46)).
- Уровень 10: +25% Magic Resistance During Trample — `special_bonus_unique_primal_beast_trample_magic_resist` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L47)).
- Уровень 15: -5s Trample Cooldown — `special_bonus_unique_primal_beast_trample_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L48)).
- Уровень 15: +6 Uproar Armor Per Stack — `special_bonus_unique_primal_beast_uproar_armor` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L49)).
- Уровень 20: +20% Trample Attack Multiplier — `special_bonus_unique_primal_beast_trample_attack_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L50)).
- Уровень 20: Basic Self-Dispel on Uproar Cast — `special_bonus_unique_primal_beast_roar_dispells` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L51)).
- Уровень 25: Colossal 2x Bonuses During Trample — `special_bonus_unique_primal_beast_colossal_trample` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L52)).
- Уровень 25: +67% Pulverize Duration — `special_bonus_unique_primal_beast_pulverize_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L53)).

## Способности и дополнительные действия

### Onslaught
- ID: `primal_beast_onslaught` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11889)
- Режим: Point / RootDisables; цель: Enemy / Basic / Hero; тип урона: Physical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 25 / 22 / 19 / 16; mana: 120; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Knockback; Enemy/Area; base; 200 (knockback_distance); duration=0.2 [knockback_duration]; area=190 [knockback_radius]; **contradicted**; AbilityDescription.
- Knockback; Ally/Area; base; 200 (knockback_distance); duration=0.2 [knockback_duration]; area=190 [knockback_radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 75 / 170 / 265 / 360 (knockback_damage); area=190 [knockback_radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.7 / 1 / 1.3 / 1.6 (stun_duration); area=190 [knockback_radius]; **verified**; AbilityDescription.
- Dash; Caster/Single; base; 2000 (max_distance); **contradicted**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Onslaught).
- Interrupt; Enemy/Area; base; —; area=190 [knockback_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- UnobstructedMovement; Caster/Single; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Onslaught).
- TurnRate; Caster/Single; base; 50 (movement_turn_rate); **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Onslaught).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 / 22 / 19 / 16 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L282) |
| AbilityManaCost | 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L286) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L275) |
| charge_speed | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L292) |
| chargeup_time | 2.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L293) |
| knockback_radius | 190 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L294) |
| max_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L300) |
| knockback_distance | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L301) |
| knockback_damage | 75 / 170 / 265 / 360 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L306) |
| knockback_duration | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L311) |
| max_charge_time | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L312) |
| turn_rate | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L313) |
| base_power | 0.05 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L314) |
| movement_turn_rate | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L315) |
| stun_duration | 0.7 / 1 / 1.3 / 1.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L316) |

### Trample
- ID: `primal_beast_trample` | слот 2 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11861)
- Режим: NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: None.
- Valve API: присутствует.
- API CD: 30 / 27 / 24 / 21; mana: 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 15 / 30 / 45 / 60 (base_damage); duration=5.5 [duration]; area=200 [effect_radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 35 (attack_damage); duration=5.5 [duration]; area=200 [effect_radius]; **untested**; AbilityDescription.
- Disarm; Caster/Single; base; 5.5 (duration); **untested**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_primal_beast_trample_magic_resist'} / 10; 25 (bonus_magic_resistance); duration=5.5 [duration]; **untested**; AbilityDescription.
- DestroysTrees; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Trample).
- Phase; Caster/Single; base; —; duration=5.5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Trample).
- UnobstructedMovement; Caster/Single; base; —; duration=5.5 [duration]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Trample).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 30 / 27 / 24 / 21 | Talent special_bonus_unique_primal_beast_trample_cooldown: Delta -5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L398) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L357) |
| effect_radius | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L375) |
| step_distance | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L380) |
| base_damage | 15 / 30 / 45 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L381) |
| duration | 5.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L386) |
| attack_damage | 35 % | Talent special_bonus_unique_primal_beast_trample_attack_damage: Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L387) |
| bonus_magic_resistance | 0 | Talent special_bonus_unique_primal_beast_trample_magic_resist: Delta 25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L392) |

### Uproar
- ID: `primal_beast_uproar` | слот 3 | breakable, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11924)
- Режим: NoTarget / IgnoreChannel / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Caster/Single; base; 10 / 20 / 30 / 40 (bonus_damage_per_stack); duration=7 [roar_duration]; **contradicted**; AbilityDescription.
- Armor; Caster/Single; base; 2 / 3 / 4 / 5 (roared_bonus_armor); duration=7 [roar_duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 4 / 6 / 8 / 10 (move_slow_per_stack); duration=3 [slow_duration]; area=900 [radius]; **contradicted**; AbilityDescription.
- Stackable / Max:stack_limit; —/—; base; —; **contradicted**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_primal_beast_roar_dispells'} / 20; —; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; — (projectile_damage); area=— [projectile_width]; **contradicted**; AbilityDescription.
- Break; Enemy/Area; {'kind': 'Scepter'}; — (projectile_break_duration); area=— [projectile_width]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L425) |
| bonus_damage_per_stack | 10 / 20 / 30 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L435) |
| stack_limit | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L439) |
| damage_limit | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L443) |
| stack_duration | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L444) |
| move_slow_per_stack | 4 / 6 / 8 / 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L445) |
| slow_duration | 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L446) |
| damage_min | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L447) |
| damage_max | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L448) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L449) |
| roared_bonus_armor | 2 / 3 / 4 / 5 | Talent special_bonus_unique_primal_beast_uproar_armor: Delta 6 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L455) |
| roar_duration | 7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L461) |
| should_dispell | — | Talent special_bonus_unique_primal_beast_roar_dispells: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L462) |
| projectiles_per_stack | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L466) |
| projectile_distance | — | Scepter : Delta 1400 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L470) |
| projectile_width | — | Scepter : Delta 75 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L475) |
| projectile_damage | — | Scepter : Delta 85 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L480) |
| projectile_speed | — | Scepter : Delta 500 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L486) |
| splinter_angle | — | Scepter : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L490) |
| max_split_amount | — | Scepter : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L494) |
| split_delay | — | Scepter : Delta 1.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L498) |
| projectile_break_duration | — | Scepter : Delta 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L502) |
| projectile_waves | — | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L506) |

### Rock Throw
- ID: `primal_beast_rock_throw` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11900)
- Режим: Point / Aoe; цель: Both / Hero / Basic; тип урона: Physical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20; mana: 85; range: 1800; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Physical; Enemy/Area; base; 300 (base_damage); area=225 [impact_radius]; **contradicted**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 100 (damage_str_pct); area=225 [impact_radius]; **untested**; AbilityDescription.
- Stun; Enemy/Area; base; 1.4 (stun_duration); area=225 [impact_radius]; **untested**; AbilityDescription.
- Nuke / Physical; Enemy/Area; base; 300 (base_damage); area=185 [fragment_impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Rock_Throw).
- Stun; Enemy/Area; base; 1.4 (stun_duration); area=185 [fragment_impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Rock_Throw).
- Interrupt; Enemy/Area; base; —; area=225 [impact_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).
- NeedsKind; Caster/Single; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L599) |
| AbilityManaCost | 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L600) |
| AbilityCastRange | 1800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L602) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L601) |
| base_damage | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L619) |
| damage_str_pct | 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L624) |
| impact_radius | 225 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L625) |
| min_range | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L630) |
| min_travel_time | 0.65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L631) |
| max_travel_time | 1.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L632) |
| bounce_travel_time | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L633) |
| stun_duration | 1.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L634) |
| fragment_impact_distance | 525 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L635) |
| fragment_impact_radius | 185 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L636) |

### Begin Onslaught
- ID: `primal_beast_onslaught_release` | слот 5 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11897)
- Режим: Immediate / NoTarget / NotLearnable / IgnoreChannel; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Категоризация отсутствует: смотреть источник и тестировать.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L338) |
| AbilityCastRange | 999999 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L332) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L331) |

### Pulverize
- ID: `primal_beast_pulverize` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11878)
- Режим: Channelled / UnitTarget / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 45 / 40 / 35; mana: 100; range: 200; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Single; base; 2.3 (channel_time); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Pulverize).
- Reposition; Enemy/Single; base; 200 (cast_range); **verified**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Pulverize).
- Nuke / Magical; Enemy/Single; base; 100 / 175 / 250 (damage); duration=2.3 [channel_time]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.2 (ministun); area=575 [splash_radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 100 / 175 / 250 (damage); duration=2.3 [channel_time]; area=575 [splash_radius]; **verified**; AbilityDescription.
- TrueSight; Enemy/Single; base; —; duration=2.3 [channel_time]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Pulverize).
- Vision; Enemy/Single; base; —; duration=2.3 [channel_time]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Primal_Beast#Pulverize).
- Interrupt; Enemy/Area; base; —; area=575 [splash_radius]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 / 40 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L542) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L547) |
| AbilityCastRange | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L541) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L535) |
| splash_radius | 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L553) |
| interval | 0.75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L558) |
| ministun | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L559) |
| cast_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L560) |
| animation_rate | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L561) |
| damage | 100 / 175 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L562) |
| channel_time | 2.3 | Talent special_bonus_unique_primal_beast_pulverize_duration: Percent 67 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L566) |
| bonus_damage_per_hit | 20 / 40 / 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L575) |

### Colossal
- ID: `primal_beast_colossal` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11974)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- SlowResistance; Caster/Single; base; 10 (base_slow_resist); **contradicted**; AbilityDescription.
- SlowResistance; Caster/Single; base; 0.75 (slow_resistance_per_threshold); **untested**; AbilityDescription.
- AreaOfEffect; Caster/Single; base; 0.5 (aoe_per_threshold); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| hp_per_threshold | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L660) |
| base_slow_resist | 10 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L661) |
| slow_resistance_per_threshold | 0.75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L663) |
| aoe_per_threshold | 0.5 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L664) |
| trample_bonus | 0 | Talent special_bonus_unique_primal_beast_colossal_trample: Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L673) |
| model_scale_per_stack | 1.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_primal_beast.txt#L678) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41b / 7.41c / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
