# Remaining Personal Snowflakes R7 Technical Audit (Exact 253-Key Reconciliation)

> **Scope & Status (27 Dec 2026, `work/pkg8b-kb-sf-docs` atop `4f4799f`):**
> - **Bounty Hunter** and **Faceless Void** are strictly untouched (owner is actively reviewing their design).
> - **Historical catalog:** `267` personal snowflake IDs in `snowflakes_data.lua` minus **`14`** `R7_EXCLUDED` (`snowflakes.lua:328-348`: `faceless_void_5/7/14/15`, `wisp_10`, `pudge_17`, `brewmaster_4/11/12/13/14/15`, `techies_14/15`) = **`253` active R7 keys**.
> - **Reconciliation correction vs `4f4799f`:** The prior audit listed `42` table rows mislabelled as `43`, double-counted `primal_beast_2` (already wired in both `momentum.lua:145` for G1 ON and `addon_game_mode.lua:736` for G1 OFF, awaiting only L3 modifier-name confirmation), and mixed the `2` design-flag keys (`techies_5`, `lich_11`) into the L3-pending table.

---

## 1. Exact 253-Key Accounting

| Bucket | Baseline (`4f4799f`) | This Branch (`work/pkg8b-kb-sf-docs`) | After Track 2 Merge (`+earth_spirit_13`) | Notes |
|---|---:|---:|---:|---|
| **Wired in runtime code** | `206` | **`207`** | **`208`** | `203` in non-`snowflakes*.lua` files + `3` always-on passives (`lycan_8`, `chen_8`, `chen_9` in `snowflakes.lua:57-59`) + **`techies_12`** G4 pinball hook (`waves.lua:72-78`, tested in `check_snowflakes_r7.lua`) [+ `earth_spirit_13` from Track 2, not yet merged here]. |
| **Frozen Faceless Void** | `4` | **`4`** | **`4`** | `faceless_void_1`, `faceless_void_2`, `faceless_void_8`, `faceless_void_10` (untouched pending owner design review). |
| **Wisp compatibility / pending notes** | `2` | **`2`** | **`2`** | **`wisp_12`** & **`wisp_13`** (detailed explicitly in §2 below). |
| **Design flags awaiting owner ruling** | `2` | **`2`** | **`2`** | **`techies_5`** (G2 ON), **`lich_11`** (G4 Vital Mana + 0-mana creeps) — detailed in §3 below. |
| **Remaining L3-pending keys** | `39` | **`38`** | **`37`** | Table in §4 below (`38` rows on this branch; `earth_spirit_13` marked as Track 2 pending merge -> `37` once merged). |
| **TOTAL ACTIVE R7 KEYS** | **`253`** | **`253`** | **`253`** | `207 + 4 + 2 + 2 + 38 = 253` (this branch); `208 + 4 + 2 + 2 + 37 = 253` (post-Track-2 merge). |

### Status Footnotes Outside the 38-Row Table (Do Not Double-Count)
- **`primal_beast_2` (`Q · Оглушение, с {0.1,0.2,0.3,0.4}`):** Already counted inside the **`207`** wired keys (G1 ON in `momentum.lua:145`; G1 OFF in `addon_game_mode.lua:736` via `SetModifierGainedFilter`). **Still requires L3 check** confirming the native patch-7052 Onslaught stun modifier name and `ft.ability` (`primal_beast_onslaught` vs `_release`).
- **`techies_12` (`R · Радиус {25,50,75,100}`):** Counted inside the **`207`** wired keys on this branch via the Gift 4 Mine Pinball knockback radius hook in `winter/waves.lua:72-78` (`mineRadius`, Client-VM safe `sfStat`, asserted in `check_snowflakes_r7.lua`). **Native Proximity Mine explosion radius** still awaits L3 `OVERRIDE_ABILITY_SPECIAL` verification on `techies_land_mines` `radius` (if native override later feeds `GetSpecialValueFor("radius")`, remove `+sfStat(h,"techies_12")` in `waves.lua:77` to avoid double-counting).
- **`earth_spirit_13` (`R Magnetize · Урон/с {10,15,20,25}`):** **Not yet in this worktree** (still listed in §4 so this branch sums cleanly to `207 + 4 + 2 + 2 + 38 = 253`). Track 2 wires it in parallel (`+1`), moving the merged total to `208 + 4 + 2 + 2 + 37 = 253`.

---

## 2. Explicit Note on the 2 Wisp Keys (`wisp_12`, `wisp_13`)

- **`wisp_12` (`R · Задержка каста, с {-0.25,-0.5,-0.75,-1}`):** Gated off under **Gift 4** (`portal_rebind_pending` at `snowflakes.lua:360`, alongside `wisp_11`). When Gift 4 is **OFF**, requires L3 verification on native `wisp_relocate` (`cast_delay` / `OVERRIDE_ABILITY_SPECIAL`).
- **`wisp_13` (`Innate Equilibrium · Эффективность обоих направлений, % {5,10,15,20}`):** Under **Gift 3 ON**, Empathy uses the fixed **`70/15/15`** split (KB §17.6 / §17.10 — not scaled by `wisp_13`). When Gift 3 is **OFF**, requires L3 verification on native `wisp_equilibrium` (`OVERRIDE_ABILITY_SPECIAL` / patch-7052 KV keys).

---

## 3. Design Flags Requiring Owner Clarification (2 Keys)

- **`techies_5` (`W Reactive Tazer · Скорость передвижения, п.п. {3,4,5,6}`):** When Techies Gift 2 (`wc_techies_reactive_tazer` in `pack_tech.lua:123`) is ON, `B.tazer` currently grants no move-speed buff. Needs ruling: add `forbidsGift = 2` OR add a move-speed buff to Gift 2 Tazer (when G2 is OFF, L3 must confirm the patch-7052 Tazer buff modifier name).
- **`lich_11` (`E Sinister Gaze · Эффективность восстановления маны, % {5,10,15,20}`):** Conflicts conceptually with Gift 4 Vital Mana (and the 27.12.2026 KB §17.12 mana-source ruling) and zero-mana `winterFoe` creeps. Needs owner ruling before wiring.

---

## 4. Remaining 38 L3-Pending Keys (37 After Track 2 Merges `earth_spirit_13`)

> **0 keys are proven impossible.** Run the single compact probe in [docs/CODEX_L3_COMPACT_RUNBOOK.md](CODEX_L3_COMPACT_RUNBOOK.md) §3 to test 5 `MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL` cases + dump exact patch-7052 modifier/KV names before wiring these keys.

| # | Key | Label & Values | Gift Gate | Concrete Source 2 Mechanism | L3 Verification Needed |
|---:|---|---|---|---|---|
| 1 | `primal_beast_11` | E Uproar · Броня за стак `{0.5,0.75,1,1.25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `roared_bonus_armor` or companion `PHYSICAL_ARMOR_BONUS` reading roared stacks (`CustomTransmitterData`) | Confirm `OVERRIDE_ABILITY_SPECIAL` / roared buff modifier name |
| 2 | `primal_beast_12` | E · Длительность усиления, с `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` (`ability=="primal_beast_uproar"`, `parent==caster`) or `OVERRIDE_ABILITY_SPECIAL` `roar_duration` | Confirm exact self-buff modifier name (exclude enemy slow & stack counter) |
| 3 | `primal_beast_15` | R · Длительность, с `{0.25,0.5,0.75,1}` | `forbidsGift=4` | `OVERRIDE_ABILITY_SPECIAL` `channel_time` on `primal_beast_pulverize` | Confirm channel bar & slam count extend |
| 4 | `primal_beast_18` | Innate Colossal · Эффективность, % `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` on `primal_beast_colossal` (`base_slow_resist`, `slow_resistance_per_threshold`, `aoe_per_threshold`) | Confirm passive innate refreshes without re-adding |
| 5 | `sven_7` | W Great Cleave · Дальность `{50,75,100,125}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `cleave_distance` on `sven_great_cleave` | Confirm C++ cleave queries `cleave_distance` dynamically |
| 6 | `pudge_8` | E Meat Shield · Блок `{5,7.5,10,12.5}` | `nil` | `SetDamageFilter` / `TOTAL_CONSTANT_BLOCK` while Meat Shield active, or `OVERRIDE_ABILITY_SPECIAL` `damage_block` | Confirm `pudge_meat_shield` vs `pudge_flesh_heap` & active buff modifier name |
| 7 | `pudge_9` | E · Длительность, с `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` (`parent==caster`) or `0.03s` `SetDuration` | Same Meat Shield / Flesh Heap modifier name check |
| 8 | `pudge_12` | R Dismember · Множитель силы, п.п. `{5,7.5,10,12.5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `strength_damage` (`+pct/100`) or `SetDamageFilter` | Confirm per-second vs per-tick scaling & heal parity |
| 9 | `pudge_13` | R · Длительность, с `{0.25,0.5,0.75,1}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChannelTime` on `pudge_dismember` | Confirm `OVERRIDE_ABILITY_SPECIAL` intercepts KV header `AbilityChannelTime` |
| 10 | `lycan_4` | W Howl · Снижение брони `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` -> companion `PHYSICAL_ARMOR_BONUS` (`CustomTransmitterData` for `1.5/2.5`) | Confirm exact Howl enemy debuff modifier name |
| 11 | `lycan_5` | W · Снижение урона атаки, п.п. `{3,4,5,6}` | `nil` | Same companion debuff: `BASEDAMAGEOUTGOING_PERCENTAGE = -val` | Same Howl enemy debuff modifier name |
| 12 | `lycan_9` | R Shapeshift · Длительность, с `{2,3,4,5}` | `nil` | `SetModifierGainedFilter` (`modifier_lycan_shapeshift`) -> `ft.duration + val` | Confirm `modifier_lycan_shapeshift` passes through filter |
| 13 | `lycan_10` | R · Множитель крита, п.п. `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `crit_multiplier` on `lycan_shapeshift` | Confirm Lycan + wolfpack crit modifiers read dynamically |
| 14 | `earth_spirit_7` | W · Дальность `{50,100,150,200}` | `AUTO_REPLACE -> 8` on G4 | `OVERRIDE_ABILITY_SPECIAL` `distance` on `earth_spirit_rolling_boulder` | Confirm C++ reads `distance` after `0.6s` roll windup |
| 15 | `earth_spirit_13` | R Magnetize · Урон/с `{10,15,20,25}` | `nil` *(Track 2 `+1`)* | `SetDamageFilter` (`inflictor=="earth_spirit_magnetize"`) or `OVERRIDE_ABILITY_SPECIAL` `damage_per_second` | Confirm Magnetize tick interval (`1.0s` vs `0.5s`) & inflictor |
| 16 | `earth_spirit_14` | R · Исходный радиус `{25,50,75,100}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `cast_radius` on `earth_spirit_magnetize` | Confirm cast radius & VFX scale dynamically |
| 17 | `juggernaut_7` | E Blade Dance · Шанс крита, п.п. `{2,3,4,5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `blade_dance_crit_chance` (fallback: Lua `PREATTACK_CRITICALSTRIKE`) | Confirm passive `modifier_juggernaut_blade_dance` refresh |
| 18 | `juggernaut_8` | E · Множитель крита, п.п. `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `blade_dance_crit_mult` (paired with `juggernaut_7`) | Same as `juggernaut_7` |
| 19 | `juggernaut_12` | R · Длительность, с `{0.25,0.5,0.75,1}` | `AUTO_REPLACE -> 14` on G4 | `SetModifierGainedFilter` (`modifier_juggernaut_omnislash`) and/or `OVERRIDE_ABILITY_SPECIAL` `duration` | Confirm whether Omnislash caches duration on `OnCreated` |
| 20 | `templar_assassin_1` | Q Refraction · Доп. урон `{10,15,20,25}` | `nil` | Companion `PREATTACK_BONUS_DAMAGE` while Refraction dmg buff active or `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` | Confirm `modifier_templar_assassin_refraction_damage` name in 7052 |
| 21 | `templar_assassin_2` | Q · Защитные заряды `{1,2,3,4}` | `AUTO_REPLACE -> 4` on G1 | `OnAbilityExecuted` + `0.03s` `SetStackCount` on `modifier_templar_assassin_refraction_absorb` | Confirm `StackCount` controls barrier instances in 7052 |
| 22 | `templar_assassin_4` | Q · Эффективность случайного щита, % `{5,10,15,20}` | `requiresGift=1` | `OVERRIDE_ABILITY_SPECIAL` across 9 `shields` abilities + `SetModifierGainedFilter` duration scaling | Confirm exact 7052 special-value keys across the 9 Valve shield abilities |
| 23 | `templar_assassin_5` | W Meld · Доп. урон `{25,40,55,70}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` on `templar_assassin_meld` or `OnAttack` -> `PROCATTACK_BONUS_DAMAGE_PHYSICAL` | Confirm Meld invis timing during `OnAttack` & clone interaction |
| 24 | `templar_assassin_6` | W · Снижение брони `{1,1.5,2,2.5}` | `nil` | `SetModifierGainedFilter` -> `MODIFIER_ATTRIBUTE_MULTIPLE` companion `PHYSICAL_ARMOR_BONUS` or `OVERRIDE_ABILITY_SPECIAL` `bonus_armor` | Confirm Meld armor-debuff modifier name & stacking behavior |
| 25 | `templar_assassin_11` | R Psionic Trap · Урон `{40,60,80,100}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `trap_bonus_damage` (or `SetDamageFilter` `templar_assassin_psionic_trap`) | Confirm trap NPC queries TA's `OVERRIDE_ABILITY_SPECIAL` |
| 26 | `templar_assassin_12` | R · Замедление, п.п. `{3,4,5,6}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `movement_speed_min`/`_max` or companion slow debuff | Confirm trap slow modifier name & `OVERRIDE_ABILITY_SPECIAL` |
| 27 | `templar_assassin_14` | Innate Inner Peace · Эффективность, % `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `max_hp_regen`/`max_mana_regen` (or Lua stationary mirror) | Confirm innate refresh behavior |
| 28 | `drow_ranger_10` | R Marksmanship · Шанс, п.п. `{2,3,4,5}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `chance` on `drow_ranger_marksmanship` | Confirm passive Marksmanship reads `chance` dynamically |
| 29 | `drow_ranger_11` | R · Доп. урон `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_damage` on `drow_ranger_marksmanship` | Same as `drow_ranger_10` |
| 30 | `drow_ranger_13` | Innate Precision Aura · Эффективность, % `{5,10,15,20}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `trueshot_agi_bonus` (or Lua Agility + `50%` ally aura mirror) | Confirm innate refresh & `disable_range` behavior |
| 31 | `lich_2` | Q · Радиус `{25,50,75,100}` | `AUTO_REPLACE -> 4` on G1 | `OVERRIDE_ABILITY_SPECIAL` `radius` on `lich_frost_nova` (or `0.01s` outer-ring scan) | Confirm C++ Nova radius & VFX scale |
| 32 | `lich_9` | E Sinister Gaze · Длительность, с `{0.1,0.2,0.3,0.4}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChannelTime` & `channel_duration` | Confirm channel bar & Scepter AoE extend |
| 33 | `chen_2` | Q Penitence · Бонус скорости атаки `{10,15,20,25}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `bonus_attack_speed` on `chen_penitence` | Confirm `modifier_chen_penitence` reads dynamically for allies & tamed creeps |
| 34 | `techies_11` | R Proximity Mines · Урон `{50,75,100,125}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `damage` on `techies_land_mines` (or `SetDamageFilter`) | Confirm mine NPC reads `OVERRIDE_ABILITY_SPECIAL` & outer-damage falloff |
| 35 | `techies_13` | R · Восстановление заряда, с `{-1,-2,-3,-4}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `AbilityChargeRestoreTime` on `techies_land_mines` | Confirm KV header charge restore override without UI pip desync |
| 36 | `brewmaster_5` | W Cinder Brew · Урон горения `{30,45,60,75}` | `nil` | `OVERRIDE_ABILITY_SPECIAL` `total_ignite_damage` (or `SetDamageFilter` magical ticks) | Confirm `OVERRIDE_ABILITY_SPECIAL` scales variable ignite duration |
| 37 | `brewmaster_9` | E Drunken Brawler · Эффективность стоек, % `{5,10,15,20}` | `forbidsGift=3` | `OVERRIDE_ABILITY_SPECIAL` on `brewmaster_drunken_brawler` stance values | Confirm 7052 stance names, Void stance, & `Brewed Up` stacking |
| 38 | `brewmaster_10` | E · Длительность Brewed Up, с `{0.5,1,1.5,2}` | `forbidsGift=3` | `OVERRIDE_ABILITY_SPECIAL` `brewed_up_duration` or `SetModifierGainedFilter` on initial gain | Confirm `modifier_brewmaster_brewed_up` name & non-refresh rule |
