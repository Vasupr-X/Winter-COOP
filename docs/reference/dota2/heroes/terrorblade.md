# Terrorblade

ID: 109 • Agility • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=109), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Terrorblade). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Иллюзии, временная дальнобойная форма и обмен здоровьем.
- **Свобода применения и контригра:** Распределять копии и беречь окно Sunder; ограничивать возможность обмена.
- **Урок для кастомок:** Инверсия здоровья допускает рискованное возвращение в бой.

## Исходные параметры (Valve API)
- STR 18 + 2; AGI 23 + 4; INT 19 + 1.6.
- HP 560; mana 303; атака 49–55; броня 9.833334; MR 25; MS 315; BAT 1.5; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +1s Reflection Duration — `special_bonus_unique_terrorblade_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L44)).
- Уровень 10: -2s Conjure Image Cooldown — `special_bonus_unique_terrorblade_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L45)).
- Уровень 15: -10s Metamorphosis Cooldown — `special_bonus_unique_terrorblade_metamorphosis_cooldown` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L46)).
- Уровень 15: -25% Sunder Minimum HP Swap — `special_bonus_unique_terrorblade_sunder_hp_threshold` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L47)).
- Уровень 20: +10 All Attributes — `special_bonus_all_stats_10` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L48)).
- Уровень 20: +8s Conjure Image Duration — `special_bonus_unique_terrorblade_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L49)).
- Уровень 25: -30s Sunder Cooldown — `special_bonus_unique_terrorblade` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L50)).
- Уровень 25: +30s Metamorphosis Duration — `special_bonus_unique_terrorblade_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L51)).

## Способности и дополнительные действия

### Reflection
- ID: `terrorblade_reflection` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10307)
- Режим: Point / Aoe; цель: — / —; тип урона: —; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 23 / 20 / 17 / 14; mana: 60 / 65 / 70 / 75; range: 700; cast point: 0.3; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Uncontrollable; Enemy/Area; base; —; duration=5 [illusion_duration]; area=400 [range]; **verified**; AbilityDescription.
- ItemPotency; Owned/Single; base; 25 (illusion_effectiveness); **untested**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 15 / 20 / 25 / 30 (move_slow); duration=5 [illusion_duration]; area=400 [range]; **untested**; AbilityDescription.
- AttackSpeed; Enemy/Area; base; 15 / 20 / 25 / 30 (attack_slow); duration=5 [illusion_duration]; area=400 [range]; **untested**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **untested**; [Liquipedia](https://liquipedia.net/dota2/Terrorblade#Reflection).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 23 / 20 / 17 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L295) |
| AbilityManaCost | 60 / 65 / 70 / 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L291) |
| AbilityCastRange | 700 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L282) |
| AbilityCastPoint | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L281) |
| illusion_duration | 5 | Talent special_bonus_unique_terrorblade_2: Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L299) |
| illusion_outgoing_damage | -70 / -55 / -40 / -25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L305) |
| illusion_effectiveness | 25 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L310) |
| illusion_outgoing_tooltip | 30 / 45 / 60 / 75 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L311) |
| move_slow | 15 / 20 / 25 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L317) |
| attack_slow | 15 / 20 / 25 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L322) |
| range | 400 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L327) |

### Conjure Image
- ID: `terrorblade_conjure_image` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10318)
- Режим: NoTarget; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 16; mana: 50 / 60 / 70 / 80; range: 0; cast point: 0.15; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Illusion / Controllable; Caster/Single; base; —; duration=34 [illusion_duration]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 | Talent special_bonus_unique_terrorblade_4: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L383) |
| AbilityManaCost | 50 / 60 / 70 / 80 | Facet special_bonus_facet_terrorblade_soul_fragment: Percent -100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L412) |
| AbilityCastPoint | 0.15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L356) |
| illusion_duration | 34 | Talent special_bonus_unique_terrorblade_5: Delta 8 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L368) |
| illusion_outgoing_damage | -75 / -70 / -65 / -60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L373) |
| illusion_outgoing_tooltip | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L378) |
| illusion_incoming_damage | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L390) |
| illusion_incoming_damage_total_tooltip | 250 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L391) |
| show_particle_effect | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L396) |
| appear_as_illusion | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L400) |

### Metamorphosis
- ID: `terrorblade_metamorphosis` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10327)
- Режим: NoTarget / Immediate; цель: — / —; тип урона: Physical; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 145 / 140 / 135 / 130; mana: 100; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=35 / 40 / 45 / 50 [duration]; **contradicted**; AbilityDescription.
- Transformation; Owned/Area; base; —; duration=35 / 40 / 45 / 50 [duration]; area=1200 [metamorph_aura_tooltip]; **contradicted**; AbilityDescription.
- AttackRange; Caster/Single; base; 300 / 350 / 400 / 450 (bonus_range); duration=35 / 40 / 45 / 50 [duration]; **contradicted**; AbilityDescription.
- AttackRange; Owned/Area; base; 300 / 350 / 400 / 450 (bonus_range); duration=35 / 40 / 45 / 50 [duration]; area=1200 [metamorph_aura_tooltip]; **contradicted**; AbilityDescription.
- AttackDamage; Caster/Single; base; 20 / 40 / 60 / 80 (bonus_damage); duration=35 / 40 / 45 / 50 [duration]; **contradicted**; AbilityDescription.
- AttackDamage; Owned/Area; base; 20 / 40 / 60 / 80 (bonus_damage); duration=35 / 40 / 45 / 50 [duration]; area=1200 [metamorph_aura_tooltip]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Terrorblade#Metamorphosis).
- BaseAttackTime; Caster/Single; base; 1.5 (base_attack_time); duration=35 / 40 / 45 / 50 [duration]; **untested**; AbilityDescription.
- Stun; Caster/Single; base; 0.35 (transformation_time); **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Terrorblade#Metamorphosis).
- Stun; Owned/Area; base; 0.35 (transformation_time); area=1200 [metamorph_aura_tooltip]; **untested**; [Liquipedia](https://liquipedia.net/dota2/Terrorblade#Metamorphosis).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 145 / 140 / 135 / 130 | Talent special_bonus_unique_terrorblade_metamorphosis_cooldown: Delta -10 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L472) |
| AbilityManaCost | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L449) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L441) |
| duration | 35 / 40 / 45 / 50 | Talent special_bonus_unique_terrorblade_3: Delta 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L455) |
| transformation_time | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L460) |
| base_attack_time | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L461) |
| bonus_range | 300 / 350 / 400 / 450 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L462) |
| tooltip_attack_range | 450 / 500 / 550 / 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L463) |
| bonus_damage | 20 / 40 / 60 / 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L464) |
| metamorph_aura_tooltip | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L466) |

### Demon Zeal
- ID: `terrorblade_demon_zeal` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10352)
- Режим: NoTarget; цель: — / Hero / Basic; тип урона: —; immunity: —; dispel: None.
- Valve API: присутствует.
- API CD: 45; mana: 0; range: 0; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackSpeed; Caster/Single; base; 90 (berserk_bonus_attack_speed); duration=25 [duration]; **contradicted**; AbilityDescription.
- AttackSpeed; Owned/Area; base; 90 (berserk_bonus_attack_speed); duration=25 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 60 (berserk_bonus_movement_speed); duration=25 [duration]; **contradicted**; AbilityDescription.
- MoveSpeed; Owned/Area; base; 60 (berserk_bonus_movement_speed); duration=25 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- HealthRegen; Caster/Single; base; 20 (hp_regen); duration=25 [duration]; **contradicted**; AbilityDescription.
- HealthRegen; Owned/Area; base; 20 (hp_regen); duration=25 [duration]; area=1200 [radius]; **contradicted**; AbilityDescription.
- HealthCost / Pure; Caster/Single; base; 20 (health_cost_pct); **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L550) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L554) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L544) |
| berserk_bonus_attack_speed | 90 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L560) |
| berserk_bonus_movement_speed | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L561) |
| duration | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L562) |
| hp_regen | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L563) |
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L564) |
| health_cost_pct | 20 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L569) |

### Terror Wave
- ID: `terrorblade_terror_wave` | слот 5 | granted_by_scepter | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10344)
- Режим: NoTarget / Immediate; цель: — / Hero / Basic; тип урона: Magical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 85; mana: 75; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 250 (damage); area=1600 [scepter_radius]; **verified**; AbilityDescription.
- Fear; Enemy/Area; base; 2 (fear_duration); area=1600 [scepter_radius]; **verified**; AbilityDescription.
- TriggersAbility / terrorblade_metamorphosis; Caster/Single; base; 15 (scepter_meta_duration); **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=1600 [scepter_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Fear_(Game_Mechanic)#Mechanics).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L503) |
| AbilityManaCost | 75 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L507) |
| fear_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L513) |
| scepter_radius | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L514) |
| damage | 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L519) |
| scepter_speed | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L520) |
| scepter_spawn_delay | 0.6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L521) |
| scepter_meta_duration | 15 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L522) |

### Sunder
- ID: `terrorblade_sunder` | слот 6 | ultimate | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10337)
- Режим: UnitTarget; цель: Both / Custom; тип урона: —; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 110 / 75 / 40; mana: 100 / 75 / 50; range: 475; cast point: 0.35; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthSwap; Enemy/Single; base; 35 / 30 / 25 (hit_point_minimum_pct); **verified**; AbilityDescription.
- HealthSwap; Caster/Single; base; 35 / 30 / 25 (hit_point_minimum_pct); **verified**; AbilityDescription.
- HealthSwap; Ally/Single; base; 35 / 30 / 25 (hit_point_minimum_pct); **verified**; [Liquipedia](https://liquipedia.net/dota2/Terrorblade#Sunder).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 110 / 75 / 40 | Talent special_bonus_unique_terrorblade: Delta -30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L629) |
| AbilityManaCost | 100 / 75 / 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L607) |
| AbilityCastRange | 475 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L601) |
| AbilityCastPoint | 0.35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L602) |
| hit_point_minimum_pct | 35 / 30 / 25 % | Talent special_bonus_unique_terrorblade_sunder_hp_threshold: Delta -25 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L613) |
| ignore_minimum_pct_for_enemies_tooltip | 1 | Facet special_bonus_facet_terrorblade_condemned: Replace 0 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L624) |

### Dark Unity
- ID: `terrorblade_dark_unity` | слот 7 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L10361)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AttackDamage; Owned/Area; base; 60 (inside_radius_bonus_damage_pct); area=1200 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| radius | 1200 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L650) |
| inside_radius_bonus_damage_pct | 60 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_terrorblade.txt#L655) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
