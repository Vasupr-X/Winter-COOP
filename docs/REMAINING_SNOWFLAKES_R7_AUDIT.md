# Remaining Personal Snowflakes R7 Technical Audit (Excluding BH & Faceless Void)

> **Scope & Status (27 Dec 2026, `dev/r7-pkg8-l3fixes` @ `41a155d`):**
> - **Bounty Hunter** and **Faceless Void** are strictly untouched (owner is actively reviewing their design).
> - Out of `253` active R7 personal snowflakes (`267` historical minus `14` `R7_EXCLUDED`):
>   - **`206 / 253` (~81.4%)** are now wired in runtime code (`188` in Package 8 Batches 1–3 + **`18`** added in `dev/r7-pkg8-l3fixes`: `juggernaut_9`, `pudge_11`, `primal_beast_1/2/4/5`, `sven_10/11/12/13/14/16`, `lycan_1/2`, `drow_ranger_2`, `puck_4`, `lich_5`, `chen_12`).
>   - **0 keys are proven impossible.** The remaining **`43`** non-(BH/Void) keys (plus `wisp_12`/`wisp_13` footnotes) have concrete Source 2 mechanisms (`MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL` + `CustomTransmitterData`, `SetModifierGainedFilter`, `SetDamageFilter`, or pure-Lua mirrors) that require one compact **L3 probe** in live Dota 2 / Workshop Tools to verify Valve's patch-7052 modifier/KV names before coding.

---

## 1. Compact L3 Probe for Codex (Unlocks All 43 Remaining Keys)

Run a single technical probe in live Source 2 / Workshop Tools checking:
1. **`MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL` + `_VALUE` (with `CustomTransmitterData`) on 5 representative Valve ability types:**
   - Passive ability: `sven_great_cleave` (`cleave_distance`) / `drow_ranger_marksmanship` (`chance`, `bonus_damage`)
   - Innate passive: `templar_assassin_inner_peace` (`max_hp_regen`, `max_mana_regen`) / `drow_ranger_trueshot` (`trueshot_agi_bonus`) / `primal_beast_colossal`
   - Channel KV header: `pudge_dismember` (`AbilityChannelTime`) / `primal_beast_pulverize` (`channel_time`) / `lich_sinister_gaze` (`AbilityChannelTime`, `channel_duration`)
   - Charge restore KV header: `techies_land_mines` (`AbilityChargeRestoreTime`)
   - Spawned ward/mine NPC: `techies_land_mines` (`radius`, `damage`) / `templar_assassin_psionic_trap` (`trap_bonus_damage`, `movement_speed_min/max`)
2. **Exact patch-7052 modifier & KV names dump (runtime `FindAllModifiers()` + `GetAbilityName()`):**
   - `pudge_meat_shield` vs `pudge_flesh_heap` active buff modifier name
   - `primal_beast_onslaught` stun debuff modifier name & `primal_beast_uproar` roared self-buff modifier name
   - `lycan_howl` enemy debuff modifier name & `lycan_shapeshift` filter participation
   - `templar_assassin_refraction_damage` vs `_absorb` + `templar_assassin_meld` armor debuff modifier name + trap slow modifier name
   - `techies_reactive_tazer` buff modifier name & `brewmaster_drunken_brawler` stance / `brewed_up` modifier names
   - `lich_frost_shield` (`interval` KV key + damage attacker attribution) & `chen_hand_of_god` (`hot_duration` KV key)

---

## 2. Design Flags Requiring Owner Clarification (2 Keys)

- **`techies_5` (`W Reactive Tazer · Скорость передвижения, п.п. {3,4,5,6}`):** When Techies Gift 2 (`wc_techies_reactive_tazer` in `pack_tech.lua:123`) is ON, `B.tazer` currently grants no move-speed buff. Needs ruling: add `forbidsGift = 2` OR add a move-speed buff to Gift 2 Tazer.
- **`lich_11` (`E Sinister Gaze · Эффективность восстановления маны, % {5,10,15,20}`):** Conflicts conceptually with Gift 4 Vital Mana (`second_lich.lua:33` overwrites mana from HP) and zero-mana `winterFoe` creeps.

---

## 3. Complete Technical Breakdown of the 43 L3-Pending Keys

| Key | Label & Values | Gift Gate | Concrete Source 2 Mechanism | L3 Verification Needed |
|---|---|---|---|---|
| `primal_beast_2` (G1 OFF) | Q · Оглушение, с `{0.1,0.2,0.3,0.4}` | `nil` *(G1 ON already wired!)* | `SetModifierGainedFilter` (`ability=="primal_beast_onslaught"`, enemy stun mod) or `OVERRIDE_ABILITY_SPECIAL` `stun_duration` | Confirm native Onslaught stun modifier name & `ft.ability` (`onslaught` vs `_release`) |
| `primal_beast_11` | E Uproar · Броня за стак `{0.5,0.75,1,1.25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `roared_bonus_armor` or companion `PHYSICAL_ARMOR_BONUS` reading roared stacks (`CustomTransmitterData`) | Confirm `OVERRIDE_ABILITY_SPECIAL` / roared buff modifier name |
| `primal_beast_12` | E · Длительность усиления, с `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` (`ability=="primal_beast_uproar"`, `parent==caster`) or `OVERRIDE_ABILITY_SPECIAL` `roar_duration` | Confirm exact self-buff modifier name (exclude enemy slow & stack counter) |
| `primal_beast_15` | R · Длительность, с `{0.25,0.5,0.75,1}` | `forbidsGift=4` | `OVERRIDE_ABILITY_SPECIAL` `channel_time` on `primal_beast_pulverize` | Confirm channel bar & slam count extend |
| `primal_beast_18` | Innate Colossal · Эффективность, % `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` on `primal_beast_colossal` (`base_slow_resist`, `slow_resistance_per_threshold`, `aoe_per_threshold`) | Confirm passive innate refreshes without re-adding |
| `sven_7` | W Great Cleave · Дальность `{50,75,100,125}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `cleave_distance` on `sven_great_cleave` | Confirm C++ cleave queries `cleave_distance` dynamically |
| `pudge_8` | E Meat Shield · Блок `{5,7.5,10,12.5}` | `nil` | `SetDamageFilter` / `TOTAL_CONSTANT_BLOCK` while Meat Shield active, or `OVERRIDE_ABILITY_SPECIAL` `damage_block` | Confirm `pudge_meat_shield` vs `pudge_flesh_heap` & active buff modifier name |
| `pudge_9` | E · Длительность, с `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` (`parent==caster`) or `0.03s` `SetDuration` | Same Meat Shield / Flesh Heap modifier name check |
| `pudge_12` | R Dismember · Множитель силы, п.п. `{5,7.5,10,12.5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `strength_damage` (`+pct/100`) or `SetDamageFilter` | Confirm per-second vs per-tick scaling & heal parity |
| `pudge_13` | R · Длительность, с `{0.25,0.5,0.75,1}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChannelTime` on `pudge_dismember` | Confirm `OVERRIDE_ABILITY_SPECIAL` intercepts KV header `AbilityChannelTime` |
| `lycan_4` | W Howl · Снижение брони `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` -> companion `PHYSICAL_ARMOR_BONUS` (`CustomTransmitterData` for `1.5/2.5`) | Confirm exact Howl enemy debuff modifier name |
| `lycan_5` | W · Снижение урона атаки, п.п. `{3,4,5,6}` | `nil` | Same companion debuff: `BASEDAMAGEOUTGOING_PERCENTAGE = -val` | Same Howl enemy debuff modifier name |
| `lycan_9` | R Shapeshift · Длительность, с `{2,3,4,5}` | `nil` | `SetModifierGainedFilter` (`modifier_lycan_shapeshift`) -> `ft.duration + val` | Confirm `modifier_lycan_shapeshift` passes through filter |
| `lycan_10` | R · Множитель крита, п.п. `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `crit_multiplier` on `lycan_shapeshift` | Confirm Lycan + wolfpack crit modifiers read dynamically |
| `earth_spirit_7` | W · Дальность `{50,100,150,200}` | `AUTO_REPLACE -> 8` on G4 | `OVERRIDE_ABILITY_SPECIAL` `distance` on `earth_spirit_rolling_boulder` | Confirm C++ reads `distance` after `0.6s` roll windup |
| `earth_spirit_13` | R Magnetize · Урон/с `{10,15,20,25}` | `nil` | `SetDamageFilter` (`inflictor=="earth_spirit_magnetize"`) or `OVERRIDE_ABILITY_SPECIAL` `damage_per_second` | Confirm Magnetize tick interval (`1.0s` vs `0.5s`) & inflictor |
| `earth_spirit_14` | R · Исходный радиус `{25,50,75,100}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `cast_radius` on `earth_spirit_magnetize` | Confirm cast radius & VFX scale dynamically |
| `juggernaut_7` | E Blade Dance · Шанс крита, п.п. `{2,3,4,5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `blade_dance_crit_chance` (fallback: Lua `PREATTACK_CRITICALSTRIKE`) | Confirm passive `modifier_juggernaut_blade_dance` refresh |
| `juggernaut_8` | E · Множитель крита, п.п. `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `blade_dance_crit_mult` (paired with `juggernaut_7`) | Same as `juggernaut_7` |
| `juggernaut_12` | R · Длительность, с `{0.25,0.5,0.75,1}` | `AUTO_REPLACE -> 14` on G4 | `SetModifierGainedFilter` (`modifier_juggernaut_omnislash`) and/or `OVERRIDE_ABILITY_SPECIAL` `duration` | Confirm whether Omnislash caches duration on `OnCreated` |
| `templar_assassin_1` | Q Refraction · Доп. урон `{10,15,20,25}` | `nil` | Companion `PREATTACK_BONUS_DAMAGE` while Refraction dmg buff active or `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` | Confirm `modifier_templar_assassin_refraction_damage` name in 7052 |
| `templar_assassin_2` | Q · Защитные заряды `{1,2,3,4}` | `AUTO_REPLACE -> 4` on G1 | `OnAbilityExecuted` + `0.03s` `SetStackCount` on `modifier_templar_assassin_refraction_absorb` | Confirm `StackCount` controls barrier instances in 7052 |
| `templar_assassin_4` | Q · Эффективность случайного щита, % `{5,10,15,20}` | `requiresGift=1` | `OVERRIDE_ABILITY_SPECIAL` across 9 `shields` abilities + `SetModifierGainedFilter` duration scaling | Confirm exact 7052 special-value keys across the 9 Valve shield abilities |
| `templar_assassin_5` | W Meld · Доп. урон `{25,40,55,70}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` on `templar_assassin_meld` or `OnAttack` -> `PROCATTACK_BONUS_DAMAGE_PHYSICAL` | Confirm Meld invis timing during `OnAttack` & clone interaction |
| `templar_assassin_6` | W · Снижение брони `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` -> `MODIFIER_ATTRIBUTE_MULTIPLE` companion `PHYSICAL_ARMOR_BONUS` or `OVERRIDE_ABILITY_SPECIAL` `bonus_armor` | Confirm Meld armor-debuff modifier name & stacking behavior |
| `templar_assassin_11` | R Psionic Trap · Урон `{40,60,80,100}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `trap_bonus_damage` (or `SetDamageFilter` `templar_assassin_psionic_trap`) | Confirm trap NPC queries TA's `OVERRIDE_ABILITY_SPECIAL` |
| `templar_assassin_12` | R · Замедление, п.п. `{3,4,5,6}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `movement_speed_min`/`_max` or companion slow debuff | Confirm trap slow modifier name & `OVERRIDE_ABILITY_SPECIAL` |
| `templar_assassin_14` | Innate Inner Peace · Эффективность, % `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `max_hp_regen`/`max_mana_regen` (or Lua stationary mirror) | Confirm innate refresh behavior |
| `drow_ranger_10` | R Marksmanship · Шанс, п.п. `{2,3,4,5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `chance` on `drow_ranger_marksmanship` | Confirm passive Marksmanship reads `chance` dynamically |
| `drow_ranger_11` | R · Доп. урон `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` on `drow_ranger_marksmanship` | Same as `drow_ranger_10` |
| `drow_ranger_13` | Innate Precision Aura · Эффективность, % `{5,10,15,20}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `trueshot_agi_bonus` (or Lua Agility + `50%` ally aura mirror) | Confirm innate refresh & `disable_range` behavior |
| `lich_2` | Q · Радиус `{25,50,75,100}` | `AUTO_REPLACE -> 4` on G1 | `OVERRIDE_ABILITY_SPECIAL` `radius` on `lich_frost_nova` (or `0.01s` outer-ring scan) | Confirm C++ Nova radius & VFX scale |
| `lich_9` | E Sinister Gaze · Длительность, с `{0.1,0.2,0.3,0.4}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChannelTime` & `channel_duration` | Confirm channel bar & Scepter AoE extend |
| `lich_11` | E · Восстановление маны, % `{5,10,15,20}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `mana_drain` (or `ON_MANA_GAINED`) | Design conflict with G4 Vital Mana & 0-mana creeps |
| `chen_2` | Q Penitence · Бонус скорости атаки `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_attack_speed` on `chen_penitence` | Confirm `modifier_chen_penitence` reads dynamically for allies & tamed creeps |
| `techies_5` | W Reactive Tazer · Скорость, п.п. `{3,4,5,6}` | `nil` *(G2 design flag!)* | `SetModifierGainedFilter` -> companion `MOVESPEED_BONUS_PERCENTAGE` (G2 OFF) | Confirm modifier name + owner ruling for G2 ON |
| `techies_11` | R Proximity Mines · Урон `{50,75,100,125}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `damage` on `techies_land_mines` (or `SetDamageFilter`) | Confirm mine NPC reads `OVERRIDE_ABILITY_SPECIAL` & outer-damage falloff |
| `techies_12` | R · Радиус `{25,50,75,100}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `radius` + `+sfStat` in `winter/waves.lua:61` (`mineRadius`) | Confirm mine NPC reads `radius` dynamically |
| `techies_13` | R · Восстановление заряда, с `{-1,-2,-3,-4}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChargeRestoreTime` on `techies_land_mines` | Confirm KV header charge restore override without UI pip desync |
| `brewmaster_5` | W Cinder Brew · Урон горения `{30,45,60,75}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `total_ignite_damage` (or `SetDamageFilter` magical ticks) | Confirm `OVERRIDE_ABILITY_SPECIAL` scales variable ignite duration |
| `brewmaster_9` | E Drunken Brawler · Эффективность стоек, % `{5,10,15,20}` | `forbidsGift=3` | `OVERRIDE_ABILITY_SPECIAL` on `brewmaster_drunken_brawler` stance values | Confirm 7052 stance names, Void stance, & `Brewed Up` stacking |
| `brewmaster_10` | E · Длительность Brewed Up, с `{0.5,1,1.5,2}` | `forbidsGift=3` | `OVERRIDE_ABILITY_SPECIAL` `brewed_up_duration` or `SetModifierGainedFilter` on initial gain | Confirm `modifier_brewmaster_brewed_up` name & non-refresh rule |

*(Footnotes outside the 43-key batch: `wisp_12` is gated off under G4 `portal_rebind_pending` at `snowflakes.lua:360` and maps to `wisp_relocate` `cast_delay` when G4 is OFF; `wisp_13` maps to `IoR7.computeEmpathySplit` under G3 or `OVERRIDE_ABILITY_SPECIAL` on `wisp_equilibrium` when G3 is OFF.)*
