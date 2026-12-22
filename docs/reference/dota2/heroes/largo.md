# Largo

ID: 155 • Strength • Melee • версия среза 22.12.2026.
Источники: [Valve API](https://www.dota2.com/datafeed/herodata?language=english&hero_id=155), [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L3), [Liquipedia](https://liquipedia.net/dota2/Largo). Ссылка Liquipedia поисковая по имени; конкретные ссылки на проверенные теги ниже.

## Геймдизайн (авторская интерпретация)
- **Ядро:** Музыкальный исполнитель с режимом ритмических действий и поддержкой команды.
- **Свобода применения и контригра:** Выбирать мелодию и момент исполнения; давление на музыканта и разрыв взаимодействия.
- **Урок для кастомок:** Ритм как отдельная грамматика управления; проверять доступность и читаемость ввода.

## Исходные параметры (Valve API)
- STR 24 + 3.6; AGI 14 + 1.3; INT 21 + 2.6.
- HP 680; mana 327; атака 61–67; броня 4.3333335; MR 25; MS 290; BAT 1.7; range 150. Значения API, не итоговые характеристики с предметами.
- Роли Valve: Durable, Disabler, Support. Facets в API: 0.

## Таланты
- Уровень 10: +15 Frogstomp Damage — `special_bonus_unique_largo_1` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L49)).
- Уровень 10: 2.5x Catchy Lick Health Regen — `special_bonus_unique_largo_2` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L50)).
- Уровень 15: 1% Croak of Genius Max Health DPS — `special_bonus_unique_largo_3` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L51)).
- Уровень 15: +100 Catchy Lick Cast Range / +50 Pull Distance — `special_bonus_unique_largo_4` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L52)).
- Уровень 20: 2 Catchy Lick Charges — `special_bonus_unique_largo_8` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L53)).
- Уровень 20: 50% Groovin' Armor Aura — `special_bonus_unique_largo_6` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L54)).
- Уровень 25: +30% Amphibian Rhapsody Song Effects — `special_bonus_unique_largo_7` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L55)).
- Уровень 25: 2x Frogstomp Stomps/Interval — `special_bonus_unique_largo_5` ([KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L56)).

## Способности и дополнительные действия

### Catchy Lick
- ID: `largo_catchy_lick` | слот 1 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12501)
- Режим: UnitTarget / RuneTarget; цель: FriendlyAndEnemy / Hero / Creep / Custom; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 15 / 12 / 9 / 6; mana: 80 / 85 / 90 / 95; range: 700; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Single; base; 85 / 170 / 255 / 340 (damage); **verified**; AbilityDescription.
- Dispel / Basic; Enemy/Single; base; —; **verified**; AbilityDescription.
- Dispel / Basic; Ally/Single; base; —; **verified**; AbilityDescription.
- Pull; Enemy/Single; base; 235 / 265 / 295 / 325 (pull_distance); duration=0.3 [pull_duration]; **verified**; AbilityDescription.
- Pull; Ally/Single; base; 375 (pull_distance_ally); duration=0.3 [pull_duration]; **verified**; AbilityDescription.
- HealthRegen; Caster/Single; base; 2.5 / 5 / 7.5 / 10 (dispel_hp_regen); duration=8 [buff_duration]; **contradicted**; AbilityDescription.
- Stackable / Unbounded; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Largo#Catchy_Lick).
- ManaRestore; Caster/Single; base; 80 / 85 / 90 / 95 (AbilityManaCost); **untested**; [Liquipedia](https://liquipedia.net/dota2/Largo#Catchy_Lick).
- RuneControl; —/—; base; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 15 / 12 / 9 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L665) |
| AbilityManaCost | 80 / 85 / 90 / 95 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L669) |
| AbilityCastRange | 700 | Talent special_bonus_unique_largo_4: Delta 100 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L675) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L661) |
| AbilityCharges | 0 | Talent special_bonus_unique_largo_8: Replace 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L680) |
| damage | 85 / 170 / 255 / 340 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L685) |
| pull_distance | 235 / 265 / 295 / 325 | Talent special_bonus_unique_largo_4: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L689) |
| pull_distance_ally | 375 | Talent special_bonus_unique_largo_4: Delta 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L694) |
| pull_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L699) |
| dispel_hp_regen | 2.5 / 5 / 7.5 / 10 | Talent special_bonus_unique_largo_2: Multiply 2.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L703) |
| buff_duration | 8 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L708) |

### Frogstomp
- ID: `largo_frogstomp` | слот 2 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12471)
- Режим: Point / Aoe; цель: — / —; тип урона: Magical; immunity: EnemiesNo; dispel: —.
- Valve API: присутствует.
- API CD: 20 / 18 / 16 / 14; mana: 85 / 95 / 105 / 115; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 36 / 48 / 60 / 72 (damage_per_stomp); area=350 [radius]; **verified**; AbilityDescription.
- Stun; Enemy/Area; base; 0.1 (stun_duration); area=350 [radius]; **verified**; AbilityDescription.
- MoveSpeed; Enemy/Area; base; 12 / 18 / 24 / 30 (slow); area=350 [radius]; **verified**; AbilityDescription.
- Interrupt; Enemy/Area; base; —; area=350 [radius]; **verified**; [Liquipedia](https://liquipedia.net/dota2/Channeling#Interrupting_Channeled_Abilities).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 20 / 18 / 16 / 14 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L527) |
| AbilityManaCost | 85 / 95 / 105 / 115 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L521) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L550) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L514) |
| damage_per_stomp | 36 / 48 / 60 / 72 | Talent special_bonus_unique_largo_1: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L531) |
| total_ticks | 4 / 5 / 6 / 7 | Talent special_bonus_unique_largo_5: Multiply 2 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L536) |
| slow | 12 / 18 / 24 / 30 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L541) |
| radius | 350 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L545) |
| stun_duration | 0.1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L554) |
| stomp_interval | 1 | Talent special_bonus_unique_largo_5: Multiply 0.5 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L558) |
| delay | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L563) |

### Croak of Genius
- ID: `largo_croak_of_genius` | слот 3 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12484)
- Режим: UnitTarget / DontProcOtherAbilities; цель: Friendly / Hero; тип урона: Magical; immunity: —; dispel: Basic.
- Valve API: присутствует.
- API CD: 25; mana: 40; range: 800; cast point: 0.2; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- DamageOverTime / Magical; Enemy/Single; base; 25 / 30 / 35 / 40 (damage_portion_pct); duration=5 [damage_duration]; **contradicted**; AbilityDescription.
- ManaCostReduction; Ally/Single; base; 15 (mana_cost_reduction); duration=15 / 20 / 25 / 30 [duration]; **contradicted**; AbilityDescription.
- DamageOverTime / Magical; Enemy/Single; {'kind': 'Talent', 'name': 'special_bonus_unique_largo_3'} / 15; 1 (damage_hp_pct); duration=5 [damage_duration]; **contradicted**; [Liquipedia](https://liquipedia.net/dota2/Largo#Croak_of_Genius).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 25 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L627) |
| AbilityManaCost | 40 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L592) |
| AbilityCastRange | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L583) |
| AbilityCastPoint | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L586) |
| damage_portion_pct | 25 / 30 / 35 / 40 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L603) |
| damage_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L607) |
| damage_hp_pct | 0 | Talent special_bonus_unique_largo_3: Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L611) |
| mana_cost_reduction | 15 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L616) |
| duration | 15 / 20 / 25 / 30 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L625) |
| duration_reduction | 0.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L626) |
| max_distance | 2000 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L636) |
| high_damage_speech_threshold | 70 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L641) |

### Encore
- ID: `largo_encore` | слот 4 | innate, breakable, has_shard_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12412)
- Режим: Passive; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- BuffDuration; Caster/Single; base; 15 (buff_amplification); **untested**; AbilityDescription.
- Multicast; Ally/Single; {'kind': 'Shard'}; —; **untested**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| buff_amplification | 15 % | HeroLevel : Delta 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L726) |
| repeat_buff | 0 | Shard : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L731) |

### Amphibian Rhapsody
- ID: `largo_amphibian_rhapsody` | слот 5 | ultimate, has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12420)
- Режим: Toggle / NoTarget / Immediate / IgnoreInvisible / IgnoreChannel / IgnoreSilence; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 1.5; mana: 0; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Disarm; Caster/Single; base; —; **contradicted**; AbilityDescription.
- Armor; Caster/Single; base; 2 / 3 / 4 (armor_per_stack); **contradicted**; AbilityDescription.
- ManaCostReduction; Caster/Single; base; 1 / 1.5 / 2 (song_cost_reduction_per_stack_tooltip); **untested**; AbilityDescription.
- Stackable / Max:max_stacks; —/—; base; —; **contradicted**; AbilityDescription.
- Armor; Ally/Area; {'kind': 'Talent', 'name': 'special_bonus_unique_largo_6'} / 20; 2 / 3 / 4 (armor_per_stack); area=800 [radius]; **contradicted**; AbilityDescription.
- CastableWhileDisabled; —/—; base; —; **verified**; [Liquipedia](https://liquipedia.net/dota2/Largo#Amphibian_Rhapsody).

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 1.5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L262) |
| AbilityManaCost | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L268) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L258) |
| radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L272) |
| rhythm_interval | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L277) |
| rhythm_grace_period | 0.4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L278) |
| max_stacks | 4 / 5 / 6 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L279) |
| armor_per_stack | 2 / 3 / 4 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L283) |
| song_cost_reduction_per_stack_tooltip | 1 / 1.5 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L284) |
| stack_duration | 5 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L285) |
| double_song | 0 | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L289) |
| armor_ally_pct | 0 | Talent special_bonus_unique_largo_6: Replace 50 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L294) |

### Bullbelly Blitz
- ID: `largo_song_fight_song` | слот 6 | has_scepter_upgrade | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12433)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: Magical; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.2; mana: 25 / 35 / 45; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Nuke / Magical; Enemy/Area; base; 24 / 37 / 50 (burst_damage); area=800 [radius]; **contradicted**; AbilityDescription.
- SpellAmplification; Ally/Area; base; 6 / 8 / 10 (spell_amp_bonus); duration=1 [battle_burst_duration]; area=800 [radius]; **verified**; AbilityDescription.
- AttackDamage; Ally/Area; base; 20 / 25 / 30 (magic_damage_bonus); duration=1 [battle_burst_duration]; area=800 [radius]; **contradicted**; AbilityDescription.
- Nuke / Magical; Enemy/Area; {'kind': 'Scepter'}; 6 / 10 / 14 (damage_per_stack); area=800 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L326) |
| AbilityManaCost | 25 / 35 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L374) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L322) |
| double_song | 0 | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L337) |
| song_cost_reduction_per_stack | 1 / 1.5 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L342) |
| radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L343) |
| burst_damage | 24 / 37 / 50 | Talent special_bonus_unique_largo_7: Delta 15 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L348) |
| damage_per_stack | 0 | Scepter : PerLevel —; Talent special_bonus_unique_largo_7: Delta 4 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L353) |
| magic_damage_bonus | 20 / 25 / 30 % | Talent special_bonus_unique_largo_7: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L359) |
| spell_amp_bonus | 6 / 8 / 10 % | Talent special_bonus_unique_largo_7: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L364) |
| battle_burst_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L369) |

### Hotfeet Hustle
- ID: `largo_song_double_time` | слот 7 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12444)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.2; mana: 25 / 35 / 45; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- MoveSpeed; Ally/Area; base; 16 / 20 / 24 (movespeed_bonus_burst); duration=1 [movement_burst_duration]; area=800 [radius]; **verified**; AbilityDescription.
- SlowResistance; Ally/Area; base; 70 / 75 / 80 (slow_resistance); duration=0.3 [slow_resistance_burst_duration]; area=800 [radius]; **contradicted**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L401) |
| AbilityManaCost | 25 / 35 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L440) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L397) |
| double_song | 0 | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L412) |
| song_cost_reduction_per_stack | 1 / 1.5 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L417) |
| radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L418) |
| movespeed_bonus_burst | 16 / 20 / 24 % | Talent special_bonus_unique_largo_7: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L423) |
| slow_resistance | 70 / 75 / 80 % | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L428) |
| movement_burst_duration | 1 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L432) |
| slow_resistance_burst_duration | 0.3 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L436) |

### Island Elixir
- ID: `largo_song_good_vibrations` | слот 8 | обычная/служебная запись | [источник](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/resource/localization/abilities_english.txt#L12453)
- Режим: NoTarget / Immediate / NotLearnable; цель: — / —; тип урона: —; immunity: —; dispel: —.
- Valve API: присутствует.
- API CD: 0.2; mana: 25 / 35 / 45; range: 0; cast point: 0; channel: 0.

**Механические теги** (статус сторонних тестов; contradicted не считать фактом):
- Heal; Ally/Area; base; 30 / 55 / 80 (heal_burst); area=800 [radius]; **verified**; AbilityDescription.

**Числовые параметры и улучшения:**
| Параметр KV | База | Модификаторы | Источник |
|---|---|---|---|
| AbilityCooldown | 0.2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L467) |
| AbilityManaCost | 25 / 35 / 45 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L494) |
| AbilityCastPoint | 0 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L463) |
| double_song | 0 | Scepter : Replace 1 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L478) |
| song_cost_reduction_per_stack | 1 / 1.5 / 2 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L483) |
| radius | 800 | — | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L484) |
| heal_burst | 30 / 55 / 80 | Talent special_bonus_unique_largo_7: Percent 30 | [KV](https://github.com/dotabuff/d2vpkr/blob/27297a6387a3d3f1974523018a3a18bf1e4cfc6b/dota/scripts/npc/heroes/npc_dota_hero_largo.txt#L489) |

## История
Патчи в сравнимом машинном архиве: 7.41b / 7.41c / 7.41d / 7.41e / 7.41f / 7.42 / 7.42a. [Числовой журнал](../04_История_данных.md). Исторические версии не смешивать с текущей.
