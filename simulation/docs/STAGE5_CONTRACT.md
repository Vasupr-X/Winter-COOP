# Stage 5 Contract — Full Release-Rules Campaign, Economy, Shop, Snowflakes, NPCs & All Encounters/Bosses

**Branch:** `experiment/wc-simulation` (isolated worktree `E:\Projects\tempdoner\.worktrees\wc-simulation`)
**Pinned Base:** `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (Package 8c)
**Isolation Rule:** Zero edits to `files-mentioned-by-the-user-dota/`, `tools/`, `handoff/`, or root checkout.

---

## 1. Stage 5A — Release Economy, Shop, Items, Snowflakes & Rest NPCs

### 1.1 Exact Reused Winter Coop Modules
- `winter/economy.lua` (`Economy.CFG`, `COMPONENTS`, `computeFightReward`, `generateShop`, `rerollShop`, `purchaseHeart`, `purchaseShopSlot`, `sellItem`)
- `winter/snowflakes.lua` + `winter/snowflakes_data.lua` + `winter/modifier_wc_snowflakes.lua` (`reconcileInventory`, `registerItem`, `craftInherit`, `applyPassiveAmplifier`, `removeDefect`, `aggregateStats`, `applyToHero`)
- `winter/npcs.lua` + `winter/npc_modifiers.lua` (`getRestNpcsForStage`, `oraclePredict`, `oracleResolve`, `applyOracleCard`, `oracleOnFightComplete`, `rollMephistoVisit`, `acceptMephistoDeal`, `yaykinTakeEgg`, `yaykinSettle`, `yaykinOnHeroDeath`, `master*`)
- `winter/common_gifts.lua` (`onFightStart`, `onDeath`, `getExtraBackpackSlots`, `has`)
- `winter/run.lua` + `winter/progression.lua` + `winter/mode_cfg.lua` (`Mode.current = "game"` semantics inside simulation)

### 1.2 Required `s2_adapter.lua` Extensions (Stage 5A)
1. **15-Slot Inventory & Item Handles:**
   - Slots `0..5` active, `6..8` backpack, `9..14` stash, `16` neutral (`DOTA_ITEM_NEUTRAL_SLOT = 16`).
   - `hero:AddItemByName(itemName)` -> returns item handle (with `entindex()`, `GetEntityIndex()`, `GetAbilityName()`, `GetName()`, `GetCost()`, `IsStackable()`, `IsNull()`, `EndCooldown()`, `StartCooldown()`, `GetCooldownTimeRemaining()`, `IsCooldownReady()`, `IsFullyCastable()`, `GetBehavior()`, `GetBehaviorInt()`, `GetCastRange()`, `GetAbilityTargetTeam()`, `GetSpecialValueFor()`).
   - Automatic recipe combining for standard Winter Coop recipes built from `Economy.COMPONENTS` (e.g. Power Treads, Phase Boots, Blade Mail, Vanguard, Crystalys, Daedalus, Armlet, Desolator, Black King Bar, Force Staff, Glimmer Cape, Pipe, Heart, Kaya/Sange/Yasha, Butterfly, Monkey King Bar, Assault Cuirass, Shiva's Guard, Aghanim's Scepter, etc.) emitting `dota_item_combined` so `Snowflakes.craftInherit` / `reconcileInventory` runs authentically!
   - `hero:RemoveItem(itemHandle)`, `hero:SwapItems(slotA, slotB)`, `hero:FindItemInInventory(itemName)`.
   - Passive item stats (HP, mana, armor, magic resist, attack damage, attack speed, move speed, STR/AGI/INT, lifesteal, spell amp) dynamically aggregated on `hero` whenever inventory changes or `CalculateStatBonus` is called.
2. **Gold & Ownership:**
   - `hero:SpendGold(amount, reason)`, `hero:HasScepter()`, `hero:HasShard()`, `DOTA_ModifyGold_PurchaseItem`.
3. **Hero Base Stat Mutation & Refresh:**
   - `GetBaseStrength`/`SetBaseStrength`, `GetBaseAgility`/`SetBaseAgility`, `GetBaseIntellect`/`SetBaseIntellect`, `GetIntellect`, `GetBaseDamageMin`/`SetBaseDamageMin`, `GetBaseDamageMax`/`SetBaseDamageMax`, `GetPhysicalArmorBaseValue`/`SetPhysicalArmorBaseValue`, `GetBaseMagicalResistanceValue`/`SetBaseMagicalResistanceValue`, `CalculateStatBonus(bForce)`.
   - Modifier `ApplyPayload`, `SetHasCustomTransmitterData`, `SendBuffRefreshToClients`, `ForceRefresh`, `SetDuration`.
4. **Trees & GridNav Spatial Queries (Timbersaw + Treant):**
   - `CreateTempTree(pos, dur)` / `CreateTempTreeWithModel(pos, dur, model)` returning tracked tree entity with `entindex()`, `GetAbsOrigin()`, `IsStanding()`, `CutDown(team)`.
   - `GridNav:GetAllTreesAroundPoint(pos, radius, bFullCollision)` and `GridNav:DestroyTreesAroundPoint(pos, radius, bFullCollision)` marking trees non-standing and firing `tree_cut`.
   - Stateful `CustomNetTables` + `PlayerResource:GetPlayer(pid)` / `GetSelectedHeroEntity(pid)`.

### 1.3 Autonomous Rest-Phase Economy Driver (`simulation/lua/rest_economy_driver.lua`)
- Runs during every `REST_NORMAL` and `REST_BOSS` in release campaigns (and optionally in multi-stage training).
- Executes strictly legal player actions via real `Economy` / `Snowflakes` / `NPCs` APIs:
  1. Settles previous fight's Oracle prediction (`oracleResolve` + `applyOracleCard`) and Yaykin egg (`yaykinSettle` on boss clear).
  2. Generates per-player shop (`Economy.generateShop(pid, act, heroCtx, ownedRecipes, rng, hero, NPCs.state)`).
  3. Buys hearts (`Economy.purchaseHeart`) if `hearts < 3` and `gold >= 800`.
  4. Evaluates & purchases legal special offers (`scepter`, `shard`, `defect_remover` if defects exist, `passive_amp`, `snowflake`) and tier-1..3 components (`Economy.purchaseShopSlot`), rerolling at most once when budget permits (`Economy.rerollShop`).
  5. Interacts with scheduled rest NPCs (`NPCs.getRestNpcsForStage(normalIdx, act)`): Oracle next-fight star prediction (`oraclePredict`), Mephistopheles deals (`rollMephistoVisit` / `acceptMephistoDeal` when favorable), Yaykin Act I/II egg when team is healthy.
  6. Calls `Snowflakes.reconcileInventory` + `Snowflakes.applyToHero` so all snowflake positives, defects, standalone negatives, and passive amplifiers apply directly in combat!
  7. Emits structured `shop` / `npc` / `snowflake` events into traces for full visibility in the browser viewer.

---

## 2. Stage 5B — Complete 14-Stage Campaign (All 9 Encounters, 7 Bosses, Evacuation, Duels, Mirror Copies)

### 2.1 Remaining Encounters & Bosses Wired into `wc_runtime.lua`
- **All 9 Normal Encounters:** `trolls`, `forest`, `bears`, `mechanical` (Stage 4) + `wolf`, `ghost` (`Registry.registerDefaults` + 30 Hz `Combat.tick`), `stone` (`Stone.init()`), `winged` (`Winged.init()`), `meepo` (`Meepo.init()`).
- **All 7 Regular Bosses:** `ogre_duo`, `boss_enigma`, `boss_razor` (Stage 4) + `treant` (`TreantBoss.init()`), `boss_jakiro` (`Jakiro.init()`), `boss_ancient_apparition` (`AA.init()`), `boss_elder_titan` (`ET.init()` with 64 Hammer `et_tile_0_0..7_7` `func_brush` entities in `s2_adapter.lua`).
- **Special Phases & Final Boss:**
  - `winter/evacuation.lua` + `winter/old_year.lua` + `winter/ai/greevil_ai.lua` (safe room selection via `director:selectSafeRoom`, 16 Greevils, 1-hit auto-attack detach, Old Year North-gate delivery kill).
  - `winter/duels.lua` (Act II 3-round PvP tournament feeding `PlayerProfiler`, zero heart loss).
  - `winter/ai/mirror_copies.lua` (`boss_mirror_copies` Act III final boss with 1-retry cap).

### 2.2 Stage 5 Verification & Continuity Targets
- Full 14-stage Act I -> Act II -> Act III release-rules autonomous playthroughs (`--full-campaign`) completing cleanly (VICTORY or LEGITIMATE_WIPE, zero `SOFTLOCK_HANG`, zero Lua runtime errors).
- Itemized `v2_core` (`sven, drow_ranger, wisp, pudge`) naturally overcomes `ogre_duo` `heal_beam` using bought items & snowflakes (no test-mode buffs!).
- Multi-seed continuity sweep across all 9 encounters + 7 bosses + evacuation + duels + mirror copies, logging any real main-game bugs into `simulation/docs/CONFIRMED_GAME_FINDINGS.md`.
