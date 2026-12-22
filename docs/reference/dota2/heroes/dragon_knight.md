# Dragon Knight

ID: 49 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=49), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Dragon_Knight). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Предсказуемая смена боевой формы превращает устойчивость в осадное окно.
- **Свобода применения и контригра:** Распределять ресурсы между фармом и драконьим давлением; пережить форму.
- **Урок для кастомок:** Простой герой полезен как эталон читаемости.

## Исходные параметры (Valve API)
- STR 21 + 3.2; AGI 14 + 2; INT 18 + 1.7.
- HP 620; mana 291; атака 55–61; броня 2.3333335; MR 25; MS 310; BAT 1.6; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Carry, Pusher, Durable, Disabler, Initiator, Nuker. Facets в API: 0.

## Таланты
- Уровень 10: +12 Damage — `special_bonus_attack_damage_12` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L56)).
- Уровень 10: -2s Breathe Fire Cooldown — `special_bonus_unique_dragon_knight_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L57)).
- Уровень 15: +0.3s Dragon Tail Stun — `special_bonus_unique_dragon_knight_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L58)).
- Уровень 15: +300 Health — `special_bonus_hp_300` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L59)).
- Уровень 20: +125 Elder Dragon Form Attack Range — `special_bonus_unique_dragon_knight_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L60)).
- Уровень 20: +180 Breathe Fire Damage — `special_bonus_unique_dragon_knight_9` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L61)).
- Уровень 25: +12 Dragon Blood HP Regen/Armor — `special_bonus_unique_dragon_knight` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L62)).
- Уровень 25: +50% Wyrm's Wrath Bonuses — `special_bonus_unique_dragon_knight_wyrms_wrath_damage` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L63)).

## Способности и дополнительные действия

### Breathe Fire
- ID: `dragon_knight_breathe_fire` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L4999)
- Режим: Directional / Point / UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Basic.
- Valve API: присутствует.
- API CD: 14 / 13 / 12 / 11; mana: 90 / 95 / 100 / 105; range: 1000; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 80 / 160 / 240 / 320 (damage); area=750 [range]; **verified**; AbilityDescription.
- AttackDamage; Enemy/Area; base; 20 / 24 / 28 / 32 (reduction); duration=8 / 9 / 10 / 11 [duration]; area=750 [range]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 14 / 13 / 12 / 11 | Talent special_bonus_unique_dragon_knight_3: Delta -2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L500) |
| AbilityManaCost | 90 / 95 / 100 / 105 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L481) |
| AbilityCastRange | 1000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L498) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L473) |
| start_radius | 150 / 150 / 150 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L487) |
| end_radius | 250 / 250 / 250 / 250 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L492) |
| range | 750 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L497) |
| speed | 1050 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L505) |
| damage | 80 / 160 / 240 / 320 | Talent special_bonus_unique_dragon_knight_9: Delta 180 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L506) |
| reduction | 20 / 24 / 28 / 32 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L512) |
| duration | 8 / 9 / 10 / 11 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L522) |

### Dragon Tail
- ID: `dragon_knight_dragon_tail` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5009)
- Режим: UnitTarget; цель: Enemy / Hero / Basic; тип урона: Magical; immunity: EnemiesNo; dispel: Strong.
- Valve API: присутствует.
- API CD: 16 / 14 / 12 / 10; mana: 70 / 80 / 90 / 100; range: 150; cast point: 0 / 0 / 0 / 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Stun; Enemy/Area; base; 1.8 / 2 / 2.2 / 2.4 (stun_duration); area=50 [aoe]; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Area; base; 60 / 90 / 120 / 150 (damage); area=50 [aoe]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=50 [aoe]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 16 / 14 / 12 / 10 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L551) |
| AbilityManaCost | 70 / 80 / 90 / 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L557) |
| AbilityCastRange | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L546) |
| AbilityCastPoint | 0 / 0 / 0 / 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L547) |
| stun_duration | 1.8 / 2 / 2.2 / 2.4 | Talent special_bonus_unique_dragon_knight_2: Delta 0.3 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L563) |
| damage | 60 / 90 / 120 / 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L568) |
| dragon_cast_range | 150 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L570) |
| projectile_speed | 1600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L571) |
| aoe | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L572) |

### Wyrm's Wrath
- ID: `dragon_knight_wyrms_wrath` | слот 3 | breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5028)
- Режим: Passive; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- AreaOfEffect; Caster/Single; base; 40 / 60 / 80 / 100 (bonus_aoe); **untested**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- Nuke / Magical; Enemy/Single; base; 10 / 20 / 30 / 40 (magic_damage); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| magic_damage | 10 / 20 / 30 / 40 | Talent special_bonus_unique_dragon_knight_wyrms_wrath_damage: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L639) |
| bonus_aoe | 40 / 60 / 80 / 100 | Talent special_bonus_unique_dragon_knight_wyrms_wrath_damage: Percent 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L644) |

### Fireball
- ID: `dragon_knight_fireball` | слот 4 | granted_by_shard | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5073)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20; mana: 80; range: 600; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Area; base; 85 (damage); duration=6 [duration]; area=275 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L424) |
| AbilityManaCost | 80 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L428) |
| AbilityCastRange | 600 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L430) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L420) |
| radius | 275 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L436) |
| damage | 85 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L441) |
| duration | 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L446) |
| burn_interval | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L447) |
| linger_duration | 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L448) |

### Dragon Blood
- ID: `dragon_knight_dragon_blood` | слот 5 | innate, breakable | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5017)
- Режим: Passive / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- HealthRegen; Caster/Single; base; 2 (health_regen); **verified**; AbilityDescription.
- Armor; Caster/Single; base; 2 (armor); **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| health_regen | 2 | HeroLevel : Delta 0.5; Talent special_bonus_unique_dragon_knight: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L599) |
| armor | 2 | HeroLevel : Delta 0.5; Talent special_bonus_unique_dragon_knight: Delta 12 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L605) |
| regen_and_armor_multiplier_during_dragon_form | 50 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L611) |

### Elder Dragon Form
- ID: `dragon_knight_elder_dragon_form` | слот 6 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L5055)
- Режим: NoTarget; цель: — / —; тип урона: Magical; immunity: EnemiesYes; dispel: None.
- Valve API: присутствует.
- API CD: 100; mana: 50; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Transformation; Caster/Single; base; —; duration=60 [duration]; **verified**; AbilityDescription.
- MoveSpeed; Caster/Single; base; 25 / 30 / 35 / 40 (bonus_movement_speed); duration=60 [duration]; **verified**; AbilityDescription.
- AttackRange; Caster/Single; base; 350 (bonus_attack_range); duration=60 [duration]; **verified**; AbilityDescription.
- CastRange; Caster/Single; base; 350 (bonus_ability_cast_range); duration=60 [duration]; **verified**; AbilityDescription.
- AttackModifier; —/—; base; —; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; base; 25 / 25 / 25 / 35 (corrosive_damage_per_second); duration=3 / 3 / 3 / 3 [corrosive_duration]; **verified**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Area; base; 25 / 25 / 25 / 35 (corrosive_damage_per_second); duration=3 / 3 / 3 / 3 [corrosive_duration]; area=0 / 275 / 275 / 350 [ranged_splash_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dragon_Knight#Elder_Dragon_Form).
- AffectsBuildings; —/—; base; —; **verified**; AbilityDescription.
- Cleave; Enemy/Area; base; 0 / 75 / 75 / 100 (ranged_splash_damage_pct); duration=60 [duration]; area=0 / 275 / 275 / 350 [ranged_splash_radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 0 / 0 / 30 / 45 (frost_bonus_movement_speed); duration=0 / 0 / 3 / 3 [frost_duration]; area=0 / 275 / 275 / 350 [ranged_splash_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dragon_Knight#Elder_Dragon_Form).
- AttackSpeed; Enemy/Area; base; 0 / 0 / 50 / 65 (frost_bonus_attack_speed); duration=0 / 0 / 3 / 3 [frost_duration]; area=0 / 275 / 275 / 350 [ranged_splash_radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Dragon_Knight#Elder_Dragon_Form).
- AbilityLevel; Caster/Single; {'kind': 'Scepter'}; 1 (scepter_bonus_levels); **contradicted**; AbilityDescription.
- UnobstructedMovement; Caster/Single; {'kind': 'Scepter'}; —; duration=60 [duration]; **verified**; AbilityDescription.
- MagicResistance; Caster/Single; {'kind': 'Scepter'}; 0 / 0 / 0 / 20 (magic_resistance); duration=60 [duration]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 100 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L681) |
| AbilityManaCost | 50 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L685) |
| duration | 60 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L695) |
| bonus_movement_speed | 25 / 30 / 35 / 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L696) |
| bonus_attack_range | 350 | Talent special_bonus_unique_dragon_knight_7: Delta 125 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L697) |
| bonus_ability_cast_range | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L702) |
| model_scale | 10 / 15 / 20 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L704) |
| corrosive_duration | 3 / 3 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L706) |
| corrosive_damage_per_second | 25 / 25 / 25 / 35 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L707) |
| ranged_splash_damage_pct | 0 / 75 / 75 / 100 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L709) |
| ranged_splash_radius | 0 / 275 / 275 / 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L710) |
| health_bar_offset | 300 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L715) |
| magic_resistance | 0 / 0 / 0 / 20 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L716) |
| flying_movement | 0 / 0 / 0 / 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L717) |
| frost_duration | 0 / 0 / 3 / 3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L719) |
| frost_bonus_movement_speed | 0 / 0 / 30 / 45 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L720) |
| frost_bonus_attack_speed | 0 / 0 / 50 / 65 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L721) |
| scepter_bonus_levels | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_dragon_knight.txt#L724) |

## История
Патчи в сравнимом машинном архиве: 7.41a / 7.41c / 7.41d / 7.41e / 7.42. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
