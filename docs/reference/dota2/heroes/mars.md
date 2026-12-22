# Mars

ID: 129 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=129), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Mars). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Арена временно меняет правила пространства, а копьё использует столкновения.
- **Свобода применения и контригра:** Выбрать точку стены и ориентацию защиты; не попадать в выгодную геометрию.
- **Урок для кастомок:** Создание препятствий выразительнее обычного массового оглушения.

## Исходные параметры (Valve API)
- STR 23 + 3.7; AGI 18 + 1.7; INT 21 + 2.4.
- HP 660; mana 327; атака 49–57; броня 3; MR 25; MS 310; BAT 1.8; range 250. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Initiator, Disabler, Durable. Facets в API: 0.

## Таланты
- Уровень 10: +10%/+5% Bulwark Front/Side Damage Reduction — `special_bonus_unique_mars_bulwark_damage_reduction` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L49)).
- Уровень 10: +1.5 Mana Regen — `special_bonus_mp_regen_150` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L50)).
- Уровень 15: -1.5s God's Rebuke Cooldown — `special_bonus_unique_mars_rebuke_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L51)).
- Уровень 15: +100 Spear Of Mars Damage — `special_bonus_unique_mars_spear_bonus_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L52)).
- Уровень 20: +70 Arena Of Blood Spear Damage — `special_bonus_unique_mars_arena_of_blood_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L53)).
- Уровень 20: +0.5s Spear of Mars Stun — `special_bonus_unique_mars_spear_stun_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L54)).
- Уровень 25: God's Rebuke +65% Crit — `special_bonus_unique_mars_gods_rebuke_extra_crit` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L55)).
- Уровень 25: Arena Of Blood Grants Team +180 HP Regen — `special_bonus_unique_mars_arena_of_blood_hp_regen` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L56)).

## Способности и дополнительные действия

### Spear of Mars
- ID: `mars_spear` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11153)
- Режим: Point / Directional; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 90 / 100 / 110 / 120; range: 0; cast point: 0.25; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Mars#Spear_of_Mars).
- Nuke / Magical; Enemy/Area; base; 100 / 175 / 250 / 325 (damage); area=125 [spear_width]; **verified**; AbilityDescription.
- Knockback; Enemy/Single; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#Spear_of_Mars).
- Stun; Enemy/Single; base; 1.3 / 1.6 / 1.9 / 2.2 (stun_duration); **contradicted**; AbilityDescription.
- Knockback; Enemy/Area; base; 75 (knockback_distance); duration=0.25 [knockback_duration]; area=125 [spear_width]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#Spear_of_Mars).
- TrueSight; Enemy/Single; base; —; **verified**; AbilityDescription.
- Vision; —/Area; base; —; area=300 [spear_vision]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#Spear_of_Mars).
- DamageOverTime / Magical; Enemy/Area; {'kind': 'Shard'}; — (shard_dps); duration=— [shard_trail_duration]; area=— [shard_trail_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; {'kind': 'Shard'}; — (shard_move_slow_pct); duration=— [shard_trail_duration]; area=— [shard_trail_radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L252) |
| AbilityManaCost | 90 / 100 / 110 / 120 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L256) |
| AbilityCastPoint | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L248) |
| damage | 100 / 175 / 250 / 325 | Talent special_bonus_unique_mars_spear_bonus_damage: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L262) |
| spear_speed | 1400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L267) |
| spear_width | 125 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L268) |
| spear_vision | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L273) |
| max_impale_targets | 1 | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L278) |
| spear_range | 900 / 1000 / 1100 / 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L283) |
| activity_duration | 1.7 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L284) |
| stun_duration | 1.3 / 1.6 / 1.9 / 2.2 | Talent special_bonus_unique_mars_spear_stun_duration: Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L285) |
| knockback_duration | 0.25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L290) |
| knockback_distance | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L291) |
| shard_trail_duration | — | Shard : Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L292) |
| shard_trail_radius | — | Shard : Delta 200 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L296) |
| shard_dps | — | Shard : Delta 40 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L301) |
| shard_move_slow_pct | — % | Shard : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L306) |
| shard_debuff_linger_duration | — | Shard : Delta 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L310) |
| shard_interval | — | Shard : Delta 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L314) |

### God's Rebuke
- ID: `mars_gods_rebuke` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11174)
- Режим: Point / NormalWhenStolen; цель: Enemy / Hero / Basic; тип урона: Physical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 14 / 12 / 10 / 8; mana: 90; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- ExtraAttack; Enemy/Area; base; 160 / 200 / 240 / 280 (crit_mult); area=500 / 525 / 550 / 575 [radius]; **verified**; AbilityDescription.
- Critical; Caster/Single; base; 160 / 200 / 240 / 280 (crit_mult); **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 5 / 10 / 15 / 20 (bonus_damage_vs_heroes); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Mars#God's_Rebuke).
- TrueStrike; Caster/Single; base; —; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; 150 (knockback_distance); duration=0.3 [knockback_duration]; area=500 / 525 / 550 / 575 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 40 (knockback_slow); duration=2.5 [knockback_slow_duration]; area=500 / 525 / 550 / 575 [radius]; **verified**; AbilityDescription.
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#God's_Rebuke).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 12 / 10 / 8 | Talent special_bonus_unique_mars_rebuke_cooldown: Delta -1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L371) |
| AbilityManaCost | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L343) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L339) |
| crit_mult | 160 / 200 / 240 / 280 % | Talent special_bonus_unique_mars_gods_rebuke_extra_crit: Delta 65 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L349) |
| angle | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L355) |
| radius | 500 / 525 / 550 / 575 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L356) |
| knockback_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L362) |
| knockback_distance | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L363) |
| knockback_slow | 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L364) |
| knockback_slow_duration | 2.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L365) |
| activity_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L369) |
| bonus_damage_vs_heroes | 5 / 10 / 15 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L370) |

### Bulwark
- ID: `mars_bulwark` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11187)
- Режим: Point / Immediate; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageReduction / Physical; Caster/Single; base; 40 / 50 / 60 / 70 (physical_damage_reduction); **verified**; AbilityDescription.
- DamageReduction / Physical; Caster/Single; base; 20 / 25 / 30 / 35 (physical_damage_reduction_side); **contradicted**; AbilityDescription.
- Phase; Caster/Single; base; —; **verified**; AbilityDescription.
- Disarm; Caster/Single; base; —; **untested**; AbilityDescription.
- TurnRate; Caster/Single; base; —; **untested**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 18 (redirect_speed_penatly); **untested**; AbilityDescription.
- NeedsKind; Ally/Area; base; 70 (redirect_chance); area=200 [redirect_close_range]; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| physical_damage_reduction | 40 / 50 / 60 / 70 % | Talent special_bonus_unique_mars_bulwark_damage_reduction: Delta 10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L436) |
| forward_angle | 140 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L441) |
| physical_damage_reduction_side | 20 / 25 / 30 / 35 % | Talent special_bonus_unique_mars_bulwark_damage_reduction: Delta 5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L442) |
| side_angle | 240 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L447) |
| redirect_chance | 70 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L448) |
| redirect_range | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L454) |
| redirect_speed_penatly | 18 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L455) |
| redirect_close_range | 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L459) |

### Dauntless
- ID: `mars_dauntless` | слот 4 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11149)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealAmplification; Caster/Single; base; 50 (health_regen_per_enemy); **untested**; [Liquipedia](https://liquipedia.net/dota2/Mars#Dauntless).
- Stackable / Unbounded; —/—; base; —; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Mars#Dauntless).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| health_regen_per_enemy | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L393) |
| radius | 900 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L399) |

### Arena Of Blood
- ID: `mars_arena_of_blood` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L11221)
- Режим: Point / Aoe; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 105 / 95 / 85; mana: 150 / 200 / 250; range: 400; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DestroysTrees; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#Arena_of_Blood).
- Wall; Enemy/Area; base; —; duration=5.5 [duration]; area=550 [radius]; **untested**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 80 / 170 / 260 (spear_damage); duration=5.5 [duration]; area=550 [radius]; **verified**; AbilityDescription.
- Knockback; Enemy/Area; base; —; area=550 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; —; duration=5.5 [duration]; area=550 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Mars#Arena_of_Blood).
- Vision; —/Area; base; —; duration=5.5 [duration]; area=550 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Mars#Arena_of_Blood).
- HealthRegen; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_mars_arena_of_blood_hp_regen'} / 25; — (health_regen); duration=5.5 [duration]; area=550 [radius]; **verified**; AbilityDescription.
- Heal; Ally/Area; {'kind': 'Scepter'}; 35 (arena_kill_buff_heal_pct); area=550 [radius]; **contradicted**; AbilityDescription.
- ManaRestore; Ally/Area; {'kind': 'Scepter'}; 35 (arena_kill_buff_heal_pct); area=550 [radius]; **contradicted**; AbilityDescription.
- AttackDamage; Ally/Area; {'kind': 'Scepter'}; 45 (arena_kill_buff_damage_pct); duration=20 [arena_kill_buff_duration]; area=550 [radius]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; {'kind': 'Scepter'}; —; **contradicted**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=550 [radius]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Leash#Sources).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 105 / 95 / 85 | Scepter : Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L542) |
| AbilityManaCost | 150 / 200 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L536) |
| AbilityCastRange | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L526) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L527) |
| duration | 5.5 | Scepter : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L547) |
| radius | 550 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L554) |
| width | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L560) |
| spear_damage | 80 / 170 / 260 | Talent special_bonus_unique_mars_arena_of_blood_damage: Delta 70 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L561) |
| formation_time | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L566) |
| spear_distance_from_wall | 160 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L567) |
| spear_attack_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L568) |
| warrior_count | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L569) |
| warrior_fade_min_dist | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L571) |
| warrior_fade_max_dist | 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L572) |
| arena_kill_buff_duration | 0 | Scepter : Delta 20 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L581) |
| arena_kill_buff_damage_pct | 0 % | Scepter : Delta 45 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L586) |
| arena_kill_buff_heal_pct | 0 % | Scepter : Delta 35 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L592) |
| allied_reduction_pct | 0 | Scepter : Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L597) |
| health_regen | — | Talent special_bonus_unique_mars_arena_of_blood_hp_regen: Delta 180 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_mars.txt#L603) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.41f / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
