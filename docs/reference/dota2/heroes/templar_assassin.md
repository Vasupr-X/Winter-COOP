# Templar Assassin

ID: 46 • Agility • Ranged • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=46), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Templar_Assassin). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Геометрия Psi Blades, ограниченные щиты и сеть ловушек создают подготовку и точность.
- **Свобода применения и контригра:** Выбирать угол и момент Meld; мелкие повторные попадания/позиционирование против щитов по версии.
- **Урок для кастомок:** Призмы кастомки логично расширяют существующую геометрию.

## Исходные параметры (Valve API)
- STR 21 + 2.4; AGI 23 + 3.4; INT 20 + 2.2.
- HP 620; mana 315; атака 51–56; броня 3.8333335; MR 25; MS 315; BAT 1.6; range 250. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Escape. Facets в API: 0.

## Таланты
- Уровень 10: +1.5s Meld Debuff Duration — `special_bonus_unique_templar_assassin_meld_duration` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L43)).
- Уровень 10: +15% Psionic Trap Slow — `special_bonus_unique_templar_assassin_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L44)).
- Уровень 15: +225 Meld Attack Range — `special_bonus_unique_templar_assassin_meld_attack_range_bonus` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L45)).
- Уровень 15: +3 Psionic Traps — `special_bonus_unique_templar_assassin_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L46)).
- Уровень 20: Refraction Dispels — `special_bonus_unique_templar_assassin_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L47)).
- Уровень 20: +4 Meld Armor Reduction — `special_bonus_unique_templar_assassin_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L48)).
- Уровень 25: 0.8s Meld Hit Bash — `special_bonus_unique_templar_assassin_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L49)).
- Уровень 25: +4 Refraction Instances — `special_bonus_unique_templar_assassin` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L50)).

## Способности и дополнительные действия

### Refraction
- ID: `templar_assassin_refraction` | слот 1 | has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4758)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 14; mana: 95; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Barrier / All; Caster/Single; base; 30 (shield_per_instance); duration=17 [duration]; **verified**; AbilityDescription.
- AttackDamage; Caster/Single; base; 15 / 30 / 45 / 60 (bonus_damage); duration=17 [duration]; **contradicted**; AbilityDescription.
- Dispel / Basic; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_templar_assassin_4'} / 20; —; **verified**; AbilityDescription.
- CastableWhileDisabled; —/—; {'kind': 'Shard'}; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L260) |
| AbilityManaCost | 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L264) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L256) |
| instances | 3 / 4 / 5 / 6 | Talent special_bonus_unique_templar_assassin: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L270) |
| shield_per_instance | 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L277) |
| bonus_damage | 15 / 30 / 45 / 60 | Shard : Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L281) |
| duration | 17 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L290) |
| cast_while_disabled | — | Shard : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L295) |
| dispels | — | Talent special_bonus_unique_templar_assassin_4: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L299) |

### Meld
- ID: `templar_assassin_meld` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4768)
- Режим: NoTarget; цель: — / —; тип урона: Physical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 11 / 9 / 7 / 5; mana: 35 / 40 / 45 / 50; range: 0; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Invisibility; Caster/Single; base; —; **verified**; AbilityDescription.
- Phase; Caster/Single; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Templar_Assassin#Meld).
- Nuke / Physical; Enemy/Single; base; 50 / 100 / 150 / 200 (bonus_damage); **contradicted**; AbilityDescription.
- Armor; Enemy/Single; base; -2 / -4 / -6 / -8 (bonus_armor); duration=6 [debuff_duration]; **verified**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Templar_Assassin#Meld).
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Stun; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_templar_assassin_7'} / 25; 0.8 (bash_duration); **verified**; AbilityDescription.
- AttackRange; Caster/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_templar_assassin_meld_attack_range_bonus'} / 15; 225 (attack_range_bonus); **verified**; AbilityDescription.
- Interrupt; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_templar_assassin_7'} / 25; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 9 / 7 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L326) |
| AbilityManaCost | 35 / 40 / 45 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L331) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L322) |
| bonus_damage | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L335) |
| bonus_armor | -2 / -4 / -6 / -8 | Talent special_bonus_unique_templar_assassin_8: Delta -4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L339) |
| bash_duration | 0 | Talent special_bonus_unique_templar_assassin_7: Replace 0.8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L344) |
| attack_range_bonus | 0 | Talent special_bonus_unique_templar_assassin_meld_attack_range_bonus: Delta 225 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L349) |
| debuff_duration | 6 | Talent special_bonus_unique_templar_assassin_meld_duration: Delta 1.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L362) |

### Psi Blades
- ID: `templar_assassin_psi_blades` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4779)
- Режим: Passive; цель: — / —; тип урона: Pure; immunity: EnemiesYes; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Cleave; Enemy/Area; base; 70 / 80 / 90 / 100 (attack_spill_pct); area=400 / 500 / 600 / 700 [attack_spill_range]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 50 / 100 / 150 / 200 (bonus_attack_range); **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| bonus_attack_range | 50 / 100 / 150 / 200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L388) |
| attack_spill_range | 400 / 500 / 600 / 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L392) |
| attack_spill_width | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L396) |
| attack_spill_pct | 70 / 80 / 90 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L401) |
| meld_strike_spills | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L403) |

### Trap
- ID: `templar_assassin_trap` | слот 4 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4834)
- Режим: NotLearnable / NoTarget / Immediate / IgnoreChannel; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: нет отдельной публичной записи; KV/служебная.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- TriggersAbility / templar_assassin_psionic_trap; Enemy/—; base; —; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L571) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L575) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L566) |

### Psionic Projection
- ID: `templar_assassin_trap_teleport` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4839)
- Режим: Point / Channelled / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 10; mana: 50; range: 0; cast point: 0.2; channel: 2.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Teleport; Caster/Single; base; —; duration=2 [AbilityChannelTime]; **verified**; AbilityDescription.
- TriggersAbility / templar_assassin_psionic_trap; Enemy/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 400 (extra_damage); **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L602) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L606) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L596) |
| AbilityChannelTime | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L598) |
| extra_damage | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L612) |

### Psionic Trap
- ID: `templar_assassin_psionic_trap` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4818)
- Режим: Point; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 11 / 8 / 5; mana: 15 / 15 / 15; range: 1600 / 1800 / 2000; cast point: 0.3 / 0.3 / 0.3 / 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Ward / Uncontrollable; Caster/Single; base; 5 / 8 / 11 (max_traps); **contradicted**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 50 (movement_speed_max); duration=5 [trap_duration]; area=400 [trap_radius]; **verified**; ClientTest.
- DamageOverTime / Magical; Enemy/Area; base; 200 / 300 / 400 (trap_bonus_damage); duration=5 [trap_duration]; area=400 [trap_radius]; **verified**; AbilityDescription.
- Invisibility; Owned/Single; base; —; **verified**; AbilityDescription.
- DebuffImmunity; Owned/Single; base; —; **contradicted**; AbilityDescription.
- Vision; —/—; base; —; **verified**; AbilityDescription.
- Silence; Enemy/Area; {'kind': 'Scepter'}; — (max_silence_duration); area=400 [trap_radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 11 / 8 / 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L445) |
| AbilityManaCost | 15 / 15 / 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L449) |
| AbilityCastRange | 1600 / 1800 / 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L439) |
| AbilityCastPoint | 0.3 / 0.3 / 0.3 / 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L440) |
| trap_radius | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L455) |
| trap_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L460) |
| max_traps | 5 / 8 / 11 | Talent special_bonus_unique_templar_assassin_6: Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L461) |
| trap_fade_time | 2 / 2 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L466) |
| movement_speed_min | 20 % | Talent special_bonus_unique_templar_assassin_3: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L467) |
| movement_speed_max | 50 % | Talent special_bonus_unique_templar_assassin_3: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L472) |
| trap_bonus_damage | 200 / 300 / 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L477) |
| extra_damage | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L482) |
| damage_tick_rate | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L483) |
| trap_max_charge_duration | 3.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L484) |
| min_silence_duration | — | Scepter : Delta 0.25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L485) |
| max_silence_duration | — | Scepter : Delta 3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L489) |
| trap_health | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L498) |

### Inner Peace
- ID: `templar_assassin_inner_peace` | слот 7 | innate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4804)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 2.7 (max_hp_regen); **verified**; AbilityDescription.
- ManaRegen; Caster/Single; base; 2.2 (max_mana_regen); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L660) |
| max_hp_regen | 2.7 | HeroLevel : Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L677) |
| max_mana_regen | 2.2 | HeroLevel : Delta 0.2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L683) |
| time_until_meditation | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L688) |
| time_until_max_bonus | 1.85 | HeroLevel : Delta -0.05 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_templar_assassin.txt#L689) |

## История
Патчи в сравнимом машинном архиве: 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
