-- Pure-Lua self-test suite for R6 Content & Mechanics:
-- Extra Bosses math, Evacuation/Greevils, 8 Common Gifts, 267+7 Snowflakes & Auto-Replace,
-- Economy 600g->45k & strict 3% Scepter invariant, all 9 NPCs, and 3-Act Progression.
local function run()
 local ET = require("winter.bosses.elder_titan")
 local AA = require("winter.bosses.ancient_apparition")
 local Razor = require("winter.bosses.razor")
 local Evac = require("winter.evacuation")
 local GreevilAI = require("winter.ai.greevil_ai")
 local CommonGifts = require("winter.common_gifts")
 local Snowflakes = require("winter.snowflakes")
 local Economy = require("winter.economy")
 local NPCs = require("winter.npcs")
 local Progression = require("winter.progression")

 -- 1. Extra Bosses invariants
 local effEtCfg = ET.effectiveCfg and ET.effectiveCfg(ET.CFG) or ET.CFG
 local expectedTiles = (2 * (effEtCfg.gridHalf or 2) + 1) ^ 2
 local grid = ET.buildTileGrid({ x = 0, y = 0, z = 0 }, effEtCfg)
 local tileCnt = 0
 for _ in pairs(grid) do tileCnt = tileCnt + 1 end
 assert(tileCnt == expectedTiles, "ET collapsible tile grid must match active profile (" .. tostring(expectedTiles) .. " tiles, got " .. tostring(tileCnt) .. ")")
 local split=require("winter.bosses.titan_splitter")
 local origin=Vector(0,0,128)
 assert(#split.build(effEtCfg,origin,origin,"single_line")==4*math.ceil(2*effEtCfg.north/effEtCfg.splitterLength))
 assert(#split.build(effEtCfg,origin,origin,"cross_split")==4)
 local expectedRadial=0
 for _,r in ipairs(effEtCfg.squareRadii) do
  expectedRadial=expectedRadial+4*math.ceil(2*r/effEtCfg.splitterLength)
 end
 assert(#split.build(effEtCfg,origin,origin,"radial_fissure")==expectedRadial)
 assert(AA.miniBlastCountForHp(95) == 1 and AA.miniBlastCountForHp(50) == 3 and AA.miniBlastCountForHp(10) == 5, "AA Mini Ice Blasts must scale 1..5")
 assert(Razor.computeChainDamage(400, 1) == 400 and Razor.computeChainDamage(400, 4) == 100, "Razor Chained Basic Attack must redistribute D / N")

 -- 2. Evacuation & Greevils invariants (R8 author ruling: full drag speed = 400 u/s)
 assert(Evac.computeDragSpeed(0) == 0 and Evac.computeDragSpeed(1) == 400 and Evac.computeDragSpeed(2) == 400 and Evac.computeDragSpeed(4) == 400,
  "R8 author ruling: Greevil drag must be 400 u/s regardless of count (1..4)")
 -- R8 author ruling: Mirror Copies 120% HP & 115% attack + 5 pp per remaining team heart
 do
  local Mirror = require("winter.ai.mirror_copies")
  local hp0, atk0 = Mirror.computeCopyMultipliers(0)
  local hp4, atk4 = Mirror.computeCopyMultipliers(4)
  local hp12, atk12 = Mirror.computeCopyMultipliers(12)
  assert(hp0 == 120 and atk0 == 115, "Mirror 0 hearts must be 120/115")
  assert(hp4 == 140 and atk4 == 135, "Mirror 4 hearts must be 140/135")
  assert(hp12 == 180 and atk12 == 175, "Mirror 12 hearts must be 180/175")
 end
 -- R8 author ruling: Chen may tame troll_healer, but NOT clockwerk/bear_large/troll_net/golem_granite/wildwing_ripper/walrus_large
 do
  local X = require("winter.pack_common")
  local function mk(uname, wc)
   return {
    winterFoe = true,
    wc = wc,
    IsNull = function() return false end,
    IsAlive = function() return true end,
    IsRealHero = function() return false end,
    IsAncient = function() return false end,
    GetUnitName = function() return uname end,
   }
  end
  assert(X.ordinary(mk("npc_winter_troll_healer", "troll_healer")) == true, "Chen must be allowed to tame troll_healer")
  for _, spec in ipairs({
   { "npc_winter_clockwerk", "clockwerk" },
   { "npc_winter_bear_large", "bear_large" },
   { "npc_winter_troll_net", "troll_net" },
   { "npc_winter_golem_granite", "golem_granite" },
   { "npc_winter_wildwing_ripper", "wildwing_ripper" },
   { "npc_winter_walrus_large", "walrus_large" },
  }) do
   assert(X.ordinary(mk(spec[1], spec[2])) == false, "Chen must NOT tame " .. spec[2])
  end
 end
 local gai = GreevilAI.new()
 for i = 1, 4 do
  local slot = gai:allocateLatchSlot("h0", "g" .. i)
  assert(slot == i, "Greevil latch slot 1..4 must allocate uniquely")
 end
 assert(gai:allocateLatchSlot("h0", "g5") == nil, "Hard cap of 4 latched Greevils per hero must hold")

 -- 3. 8 Common Gifts & 3-total / max-2-personal rules
 CommonGifts.reset()
 assert(#CommonGifts.CATALOG == 8, "Must have exactly 8 approved Common Gifts")
 assert(CommonGifts.canAcquirePersonal(0, 2, "game") == false, "Game mode must cap personal gifts at 2")
 assert(CommonGifts.grant(0, "merchants_favor", 2, "game") == true, "3rd total gift can be a Common Gift")
 assert(CommonGifts.grant(0, "flawless", 2, "game") == false, "Game mode must cap total gifts at 3")

 CommonGifts.reset()
 assert(CommonGifts.grant(0,"flawless",0,"game"))
 local team={[0]={}}
 CommonGifts.onFightStart(team)
 CommonGifts.onFightEnd(team)
 CommonGifts.onFightStart(team)
 CommonGifts.onDeath(team,0)
 CommonGifts.onFightEnd(team)
 assert(CommonGifts.ensure(0).amp==2)
 CommonGifts.reset()
 -- 4. Snowflakes: exact 267 personal + 7 common (1,096 variants) + Auto-Replace (§13.22)
 Snowflakes.reset()
 assert(#Snowflakes.Data.PERSONAL == 267, "Must have exact 267 personal snowflake types (got " .. #Snowflakes.Data.PERSONAL .. ")")
 assert(#Snowflakes.Data.COMMON == 7, "Must have exact 7 common-gift snowflake types")
 for _,def in ipairs(Snowflakes.Data.COMMON) do
  for i,r in ipairs(Snowflakes.Data.RARITIES) do assert(Snowflakes.computeValue(def,r.id)==def.levels[i]) end
 end
 assert(#Snowflakes.Data.PERSONAL_BY_HERO.sven==16)
 assert(Snowflakes.createInstance("sf_sven_3","legendary").value==-4)
 assert(Snowflakes.createInstance("sf_lich_12","epic").secondary==15)
 for _,def in ipairs(Snowflakes.Data.PERSONAL) do
  for i,r in ipairs(Snowflakes.Data.RARITIES) do assert(Snowflakes.computeValue(def,r.id)==def.levels[i]) end
 end
 local baseFlake = Snowflakes.createInstance("sf_lich_2", "epic", "def_fragile")
 local it = Snowflakes.registerItem(0, "item_broadsword", baseFlake)
 local replaced = Snowflakes.onGiftAcquired(0, 1)
 assert(replaced == 1, "Acquiring Lich Gift 1 must auto-replace sf_lich_2")
 assert(it.sockets[1].flakeId == "sf_lich_4", "Auto-replace must swap to gift-aligned snowflake")
 assert(it.sockets[1].rarity == "epic" and it.sockets[1].defect and it.sockets[1].defect.id == "def_fragile", "Auto-replace must preserve rarity & defect")

 -- 5. Economy: 600g -> 45,000g curve, reroll formula, strict 3% Scepter invariant
 local sumBudgets = Economy.CFG.startingGold
 for _, b in ipairs(Economy.CFG.fightBudgets) do sumBudgets = sumBudgets + b end
 assert(sumBudgets == 45000, "600g start + 11 fight budgets must total exactly 45,000g (got " .. sumBudgets .. ")")
 assert(Economy.computeFightReward(1, 3, 1.0, 3, false) == 1400)
 do
  local gNoDeath, bdNoDeath = Economy.computeFightReward(1, 3, 1.0, 3, false, true)
  assert(gNoDeath == 1610 and bdNoDeath.gross == 1400 and bdNoDeath.noDeathBonus == 210, "R8 §2.4: +15% no-death bonus on Fight 1 must be 1400+210=1610")
  local gPartialNoDeath, bdPartial = Economy.computeFightReward(1, 1, 0.5, 3, false, true)
  local expPartialGross = math.floor(1400 * (0.40 + 0.10 + 0.08) + 0.5)
  local expPartialBonus = math.floor(expPartialGross * 0.15 + 0.5)
  assert(bdPartial.gross == expPartialGross and bdPartial.noDeathBonus == expPartialBonus and gPartialNoDeath == expPartialGross + expPartialBonus, "R8 §2.4: +15% must apply to earned partial gross, not full budget")
  local gZeroNoDeath = Economy.computeFightReward(1, 3, 1.0, 0, false, true)
  assert(gZeroNoDeath == 0, "0 hearts must still give 0 gold even with noDeathBonus flag")
  local DensityCfg = require("winter.encounters.density_cfg")
  local s1, d1 = DensityCfg.getNormalEnemyScale(1)
  local s2, d2 = DensityCfg.getNormalEnemyScale(2)
  local s3 = DensityCfg.getNormalEnemyScale(3)
  local s4 = DensityCfg.getNormalEnemyScale(4)
  local s5 = DensityCfg.getNormalEnemyScale(5)
  local s7 = DensityCfg.getNormalEnemyScale(7)
  local s9 = DensityCfg.getNormalEnemyScale(9)
  local s12 = DensityCfg.getNormalEnemyScale(12)
  local sNaN = DensityCfg.getNormalEnemyScale(0/0)
  assert(math.abs(s1 - 1.0) < 1e-6 and d1.spellMult == 1.0, "Normal enemy scale slot 1 must be 1.0 and spellMult 1.0")
  assert(math.abs(s2 - 1.10) < 1e-6 and d2.spellMult == 1.0, "Normal enemy scale slot 2 must be 1.10")
  assert(math.abs(s3 - 1.21) < 1e-6, "Normal enemy scale slot 3 must be 1.21")
  assert(math.abs(s4 - 1.331) < 1e-6, "Normal enemy scale slot 4 must be 1.331")
  assert(math.abs(s5 - (1.331 * 1.15)) < 1e-6, "Normal enemy scale slot 5 must apply Act II +15% step")
  assert(math.abs(s7 - (1.331 * (1.15 ^ 3))) < 1e-5, "Normal enemy scale slot 7 must complete Act II steps")
  assert(math.abs(s9 - (1.331 * (1.15 ^ 3) * (1.17 ^ 2))) < 1e-5, "Normal enemy scale slot 9 must apply Act III +17% steps")
  assert(math.abs(s12 - s9) < 1e-6, "Normal enemy scale must clamp slots > 9")
  assert(math.abs(sNaN - 1.0) < 1e-6, "Normal enemy scale must guard NaN to slot 1")
  local EncMgr = require("winter.encounters.manager")
  local scaleMgr = EncMgr.new({ runState = { campaign = true, normalCount = 1, round = 2 }, traceEnabled = false })
  local function makeScalable(isBoss)
   local u = { boss = isBoss, hp = 1000, maxHp = 1000, dMin = 50, dMax = 60 }
   function u:GetBaseMaxHealth() return self.maxHp end
   function u:SetBaseMaxHealth(v) self.maxHp = v end
   function u:SetMaxHealth(v) self.maxHp = v end
   function u:SetHealth(v) self.hp = v end
   function u:GetBaseDamageMin() return self.dMin end
   function u:SetBaseDamageMin(v) self.dMin = v end
   function u:GetBaseDamageMax() return self.dMax end
   function u:SetBaseDamageMax(v) self.dMax = v end
   return u
  end
  local normU = makeScalable(false)
  local appliedM = scaleMgr:applyNormalEnemyScale(normU)
  assert(math.abs(appliedM - 1.10) < 1e-6 and normU.maxHp == 1100 and normU.dMin == 55 and normU.dMax == 66, "Slot 2 normal enemy must scale by 1.10x")
  scaleMgr:applyNormalEnemyScale(normU)
  assert(normU.maxHp == 1100, "applyNormalEnemyScale must be idempotent")
  local bossU = makeScalable(true)
  assert(scaleMgr:applyNormalEnemyScale(bossU) == 1.0 and bossU.maxHp == 1000, "Bosses must never be scaled by normal encounter multiplier")
  scaleMgr.active = { kind = "boss" }
  local bossAddU = makeScalable(false)
  assert(scaleMgr:applyNormalEnemyScale(bossAddU) == 1.0 and bossAddU.maxHp == 1000, "Boss-fight spawns must not be scaled by normal encounter multiplier")
  Progression.buildCampaign()
  local _, r0 = Progression.advanceStage(3, 1.0, { [0] = { hearts = 3 } }, false, { teamHeroDeaths = 0 })
  assert(r0.payouts[0] == 1610 and r0.noDeathBonuses and r0.noDeathBonuses[0] == 210, "Progression.advanceStage must apply +15% no-death bonus when teamHeroDeaths==0")
  local _, r1 = Progression.advanceStage(3, 1.0, { [0] = { hearts = 3 } }, false, { noDeathBonus = false, teamHeroDeaths = 0 })
  assert(r1.payouts[0] == 1900 and r1.noDeathBonuses == nil, "Explicit noDeathBonus=false must override teamHeroDeaths==0")
 end
 assert(Economy.computeFightReward(1, 0, 1.0, 3, false) == 840) -- 40% + 20% = 60% of 1400
 assert(Economy.computeFightReward(1, 3, 1.0, 0, false) == 0, "0 hearts must give 0 gold")
 assert(Economy.computeFightReward(1, 3, 1.0, 0, true) == 0, "Inheritance upgrades snowflakes, not payouts")
 assert(Economy.computeRerollCost(1, 0, 0) == 100 and Economy.computeRerollCost(1, 2, 0) == 200) -- 100 + 60 + 40
 local wNoShard = Economy.getSpecialOfferWeights(false)
 local wWithShard = Economy.getSpecialOfferWeights(true)
 local scepNo, scepYes, sumYes = 0, 0, 0
 for _, x in ipairs(wNoShard) do if x.kind == "scepter" then scepNo = x.weight end end
 for _, x in ipairs(wWithShard) do
  sumYes = sumYes + x.weight
  if x.kind == "scepter" then scepYes = x.weight end
 end
 assert(scepNo == 3.0 and scepYes == 3.0 and math.abs(sumYes - 100.0) < 0.001, "Scepter weight MUST remain strictly 3% when owning Shard!")

 -- 6. All 9 NPCs invariants
 NPCs.reset()
 assert(#NPCs.MEPHISTO_DEALS == 10, "Mephistopheles must have 10-deal pool")
 assert(#NPCs.ORACLE_CARDS == 5, "Oracle Diviner's Deck must have 5 cards")
 local visit = NPCs.rollMephistoVisit(0)
 assert(NPCs.acceptMephistoDeal(0, visit.offers[1].id) == true)
 assert(NPCs.acceptMephistoDeal(0, visit.offers[2].id) == false, "Mephistopheles max 1 deal per visit")
 NPCs.yaykinTakeEgg(0, 1, false)
 local y0Nil, y0Why = NPCs.yaykinSettle(0)
 assert(y0Nil == 0 and y0Why == "not_boss_stage", "yaykinSettle must fail closed when isBossStage is nil")
 assert(NPCs.yaykinSettle(0, true) == 3000)
 NPCs.yaykinTakeEgg(1, 2, true)
 NPCs.yaykinOnHeroDeath(1)
 local y1Nil, y1Why = NPCs.yaykinSettle(1)
 assert(y1Nil == 0 and y1Why == "not_boss_stage", "yaykinSettle must fail closed when isBossStage is nil")
 assert(NPCs.yaykinSettle(1, true) == -3000)
 local totalTimber = 0
 local expectedTimberMarks = { [1] = 0, [6] = 635, [11] = 1795, [16] = 3480, [20] = 5200 }
 for s = 1, 20 do
  local ok, _, cost = NPCs.timberBuyStack(0, 99999)
  assert(ok)
  if s == 1 then assert(cost == 0, "1st Timbersaw stack must be free") end
  if s >= 2 and s <= 19 then
   assert(cost == 85 + 21 * (s - 2), "Timbersaw paid stack " .. tostring(s - 1) .. " must match 85+21*(i-1)")
  end
  if s == 20 then assert(cost == 457, "Timbersaw 19th paid stack (total 20) must cost 457g") end
  totalTimber = totalTimber + cost
  if expectedTimberMarks[s] then
   assert(totalTimber == expectedTimberMarks[s], "Timbersaw cumulative cost at stack " .. tostring(s) .. " must equal " .. tostring(expectedTimberMarks[s]) .. " (got " .. tostring(totalTimber) .. ")")
  end
 end
 assert(totalTimber == 5200, "Timbersaw 20 stacks total spend must equal exactly 5200g (got " .. tostring(totalTimber) .. ")")
 assert(not string.find(NPCs.OGRE_SWAP_WARNING, "%d"), "Ogre Magi STR<->INT warning must NOT contain numeric examples!")
 local ph = NPCs.phoenixStart(0)
 assert(ph.hitsLeft == 20 and ph.burnDps == 0, "Phoenix egg must require 20 hits with zero burn DoT")

 -- 7. 3-Act Progression
 local camp = Progression.buildCampaign()
 assert(#camp.stages == 14 and camp.stages[14].encounterId == "boss_mirror_copies", "Campaign must have 14 stages ending in Mirror Copies")

 -- 8. Shop Deep Audit Regressions (C1, C2, H2, H3, H4, H5, H6, H8)
 local function makeShopHero(opts)
  opts = opts or {}
  local h = {
   _pid = opts.pid or 0,
   _gold = opts.gold or 0,
   _scepter = opts.scepter == true,
   _mods = {},
   _slots = {},
   _nextEnt = opts.startEnt or 500,
   _spent = 0,
  }
  if opts.consumedScepter then h._mods["modifier_item_ultimate_scepter_consumed"] = true end
  if opts.scepterMod then h._mods["modifier_item_ultimate_scepter"] = true end
  if opts.shard then h._mods["modifier_item_aghanims_shard"] = true end
  function h:IsNull() return false end
  function h:GetPlayerOwnerID() return self._pid end
  function h:GetGold() return self._gold end
  function h:SpendGold(amt) self._gold = math.max(0, self._gold - amt); self._spent = self._spent + amt end
  function h:ModifyGold(d) self._gold = math.max(0, self._gold + d) end
  function h:HasScepter() return self._scepter end
  function h:HasModifier(n) return self._mods[n] == true end
  function h:GetItemInSlot(slot) return self._slots[slot] end
  function h:AddItemByName(name)
   for slot = 0, 14 do
    if not self._slots[slot] then
     self._nextEnt = self._nextEnt + 1
     local ei = self._nextEnt
     local item = {
      _ent = ei,
      _name = name,
      IsNull = function() return false end,
      entindex = function() return ei end,
      GetAbilityName = function() return name end,
     }
     self._slots[slot] = item
     return item
    end
   end
   return nil
  end
  function h:RemoveItem(it)
   for slot = 0, 14 do
    if self._slots[slot] == it then self._slots[slot] = nil; return true end
   end
   return false
  end
  return h
 end

 -- H6: Every key in Snowflakes.R7_EXCLUDED must be a real sf_<hero>_<n> ID in Data.PERSONAL_BY_ID
 for id, flag in pairs(Snowflakes.R7_EXCLUDED) do
  if flag then
   assert(Snowflakes.Data.PERSONAL_BY_ID[id] ~= nil, "R7_EXCLUDED contains non-existent key: " .. tostring(id))
  end
 end

 -- C1: purchaseShopSlot passes entindex, reconcileInventory runs craftInherit on combine & prunes sold items
 do
 Snowflakes.reset()
 Economy.reset()
 local c1Hero = makeShopHero({ pid = 42, gold = 5000, startEnt = 100 })
 local c1Shop = Economy.generateShop(42, 1, { hero = "sven" }, {}, require("winter.rng").newStream(901, "eco"))
 c1Shop.columns[1] = { itemId = "item_blades_of_attack", itemName = "item_blades_of_attack", baseCost = 450, price = 400, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_1", "common"), socketTag = "clean", locked = false, purchased = false }
 c1Shop.columns[2] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_2", "rare"), socketTag = "clean", locked = false, purchased = false }
 local buyA = Economy.purchaseShopSlot(42, 1, c1Hero, "columns")
 local buyB = Economy.purchaseShopSlot(42, 2, c1Hero, "columns")
 assert(buyA.ok and buyB.ok and buyA.snowflakeItem.entindex ~= nil and buyB.snowflakeItem.entindex ~= nil, "C1: purchaseShopSlot must store live entindex")
 assert(buyA.snowflakeItem.maxSockets == 1 and buyB.snowflakeItem.maxSockets == 1, "C1/H5: basic components start with maxSockets=1")
 -- Add pre-existing untracked branch and scan once so it enters seenUntracked
 c1Hero:AddItemByName("item_branches")
 local scan0 = Snowflakes.reconcileInventory(42, c1Hero)
 assert(not scan0.changed, "C1: adding untracked item while tracked items exist must not trigger change")
 -- Simulate native Dota 2 combine: remove both components, add new item_blade_mail (entindex 999)
 c1Hero._slots[0] = nil
 c1Hero._slots[1] = nil
 c1Hero._slots[3] = { _ent = 999, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 999 end, GetAbilityName = function() return "item_blade_mail" end }
 local scanCombine = Snowflakes.reconcileInventory(42, c1Hero, { itemName = "item_blade_mail", allowCombine = true })
 assert(scanCombine.changed and scanCombine.crafted ~= nil, "C1: reconcileInventory must auto-call craftInherit on combine")
 assert(scanCombine.crafted.itemName == "item_blade_mail" and scanCombine.crafted.entindex == 999, "C1: crafted item must track combined name and entindex")
 assert(#scanCombine.crafted.sockets == 2 and scanCombine.crafted.maxSockets == 2, "C1: crafted item must inherit both sockets and sum maxSockets=2")
 assert(Snowflakes.playerItems[42][buyA.snowflakeItem.uid] == nil and Snowflakes.playerItems[42][buyB.snowflakeItem.uid] == nil, "C1: consumed component UIDs must be removed")
 -- Simulate removing item_blade_mail while pre-existing item_branches remains -> must hold in grace (inactive, zero stats, no mis-inherit),
 -- then prune cleanly after DROP_GRACE_SEC expires!
 c1Hero._slots[3] = nil
 local scanSellGrace = Snowflakes.reconcileInventory(42, c1Hero, { now = 100 })
 assert(scanSellGrace.changed and scanSellGrace.crafted == nil and #scanSellGrace.pruned == 0, "C1: removed item must enter drop grace without mis-inheriting onto pre-existing branch")
 assert(Snowflakes.getStat(42, "sven_1") == 0, "C1: dropped item in grace must contribute zero passive stats")
 local scanSell = Snowflakes.reconcileInventory(42, c1Hero, { now = 100 + Snowflakes.DROP_GRACE_SEC + 1 })
 assert(scanSell.changed and scanSell.crafted == nil and #scanSell.pruned == 1, "C1: removed item must prune cleanly once drop grace expires")
 assert(next(Snowflakes.playerItems[42]) == nil and Snowflakes.getStat(42, "sven_1") == 0, "C1: expired dropped item must leave zero ghost snowflake stats")

 -- S2-M2: Selling tracked item + buying unrelated item in same tick (allowCombine=false) must NOT transfer sockets (holds inactive in grace, prunes after grace);
 -- non-socketable consumables must be excluded even with allowCombine=true; allowCombine=true (dota_item_combined) inherits.
 Snowflakes.reset()
 local m2Hero = makeShopHero({ pid = 48, gold = 5000, startEnt = 200 })
 local m2Sold = m2Hero:AddItemByName("item_blades_of_attack")
 local m2Rec = Snowflakes.registerItem(48, "item_blades_of_attack", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = m2Sold:entindex(), maxSockets = 1 })
 -- Sell item_blades_of_attack and buy unrelated item_boots in the same tick
 m2Hero._slots[0] = nil
 m2Hero:AddItemByName("item_boots")
 local m2Grace = Snowflakes.reconcileInventory(48, m2Hero, { itemName = "item_boots", allowCombine = false, now = 100 })
 assert(m2Grace.changed and m2Grace.crafted == nil and #m2Grace.pruned == 0 and Snowflakes.getStat(48, "sven_1") == 0,
  "S2-M2: removing tracked item + buying item_boots with allowCombine=false must NOT craftInherit (holds inactive in grace)")
 local m2Tick = Snowflakes.reconcileInventory(48, m2Hero, { itemName = "item_boots", allowCombine = false, now = 111 })
 assert(m2Tick.changed and m2Tick.crafted == nil and #m2Tick.pruned == 1 and m2Tick.pruned[1].uid == m2Rec.uid,
  "S2-M2: selling tracked item + buying item_boots with allowCombine=false must prune after grace, not craftInherit")
 assert(next(Snowflakes.playerItems[48]) == nil and Snowflakes.getStat(48, "sven_1") == 0,
  "S2-M2: sold item sockets must NOT transfer to unrelated item_boots")
 -- Repeat with item_tango (non-socketable) even when allowCombine=true
 local m2Sold2 = m2Hero:AddItemByName("item_chainmail")
 local m2Rec2 = Snowflakes.registerItem(48, "item_chainmail", Snowflakes.createInstance("sf_sven_2", "rare"), { entindex = m2Sold2:entindex(), maxSockets = 1 })
 m2Hero._slots[1] = nil
 m2Hero:AddItemByName("item_tango")
 local m2TangoGrace = Snowflakes.reconcileInventory(48, m2Hero, { itemName = "item_tango", allowCombine = true, now = 120 })
 assert(m2TangoGrace.changed and m2TangoGrace.crafted == nil and #m2TangoGrace.pruned == 0 and Snowflakes.getStat(48, "sven_2") == 0,
  "S2-M2: non-socketable item_tango must never be selected as craftInherit target")
 local m2Tango = Snowflakes.reconcileInventory(48, m2Hero, { itemName = "item_tango", allowCombine = true, now = 131 })
 assert(m2Tango.changed and m2Tango.crafted == nil and #m2Tango.pruned == 1 and m2Tango.pruned[1].uid == m2Rec2.uid,
  "S2-M2: non-socketable item_tango must never be selected as craftInherit target and tracked item prunes after grace")
 -- Explicit dota_item_combined (allowCombine=true) DOES inherit into combined item
 local m2CompA = m2Hero:AddItemByName("item_blades_of_attack")
 local m2CompB = m2Hero:AddItemByName("item_chainmail")
 Snowflakes.registerItem(48, "item_blades_of_attack", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = m2CompA:entindex(), maxSockets = 1 })
 Snowflakes.registerItem(48, "item_chainmail", Snowflakes.createInstance("sf_sven_2", "rare"), { entindex = m2CompB:entindex(), maxSockets = 1 })
 m2Hero._slots[2] = nil
 m2Hero._slots[3] = nil
 m2Hero._slots[4] = { _ent = 950, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 950 end, GetAbilityName = function() return "item_blade_mail" end }
 local m2Combined = Snowflakes.reconcileInventory(48, m2Hero, { itemName = "item_blade_mail", allowCombine = true })
 assert(m2Combined.changed and m2Combined.crafted ~= nil and m2Combined.crafted.itemName == "item_blade_mail" and #m2Combined.crafted.sockets == 2,
  "S2-M2: allowCombine=true (dota_item_combined) must inherit sockets into combined item")
 end

 -- S2-M3: purchaseShopSlot auto-combine scopes strictly to vanished live component + tempRec and never returns pruned tempRec
 Snowflakes.reset()
 Economy.reset()
 local m3Hero = makeShopHero({ pid = 49, gold = 5000, startEnt = 300 })
 local m3Stale = Snowflakes.registerItem(49, "item_ogre_axe", Snowflakes.createInstance("sf_sven_1", "rare"), { entindex = 777, maxSockets = 1 }) -- already missing before AddItemByName
 local m3Live = m3Hero:AddItemByName("item_blades_of_attack")
 Snowflakes.registerItem(49, "item_blades_of_attack", Snowflakes.createInstance("sf_sven_2", "common"), { entindex = m3Live:entindex(), maxSockets = 1 })
 local m3Shop = Economy.generateShop(49, 1, { hero = "sven" }, {}, require("winter.rng").newStream(905, "eco"))
 m3Shop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_3", "common"), socketTag = "clean", locked = false, purchased = false }
 local origAddM3 = m3Hero.AddItemByName
 m3Hero.AddItemByName = function(self)
  self._slots[0] = nil
  local bm = { _ent = 960, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 960 end, GetAbilityName = function() return "item_blade_mail" end }
  self._slots[1] = bm
  return bm
 end
 local m3Buy = Economy.purchaseShopSlot(49, 1, m3Hero, "columns")
 m3Hero.AddItemByName = origAddM3
 assert(m3Buy.ok and m3Buy.snowflakeItem ~= nil and m3Buy.snowflakeItem.itemName == "item_blade_mail" and #m3Buy.snowflakeItem.sockets == 2,
  "S2-M3: auto-combine must merge only live component that vanished during AddItemByName + bought item")
 assert(Snowflakes.playerItems[49][m3Stale.uid] ~= nil,
  "S2-M3: previously missing tracked item outside AddItemByName must stay untouched by scoped auto-combine")
 -- When recRes.crafted is nil (e.g., returned combined item missing from slots), purchaseShopSlot must NOT return pruned tempRec
 m3Shop.columns[2] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_3", "common"), socketTag = "clean", locked = false, purchased = false }
 m3Hero.AddItemByName = function()
  return { _ent = 961, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 961 end, GetAbilityName = function() return "item_blade_mail" end }
 end
 local m3BuyNil = Economy.purchaseShopSlot(49, 2, m3Hero, "columns")
 m3Hero.AddItemByName = origAddM3
 assert(m3BuyNil.ok and m3BuyNil.snowflakeItem == nil,
  "S2-M3: purchaseShopSlot must return snowflakeItem=nil instead of a pruned tempRec when crafted is nil")

 -- S2-M4: Master destroy rolls back stash & keeps inv[uid] intact on addToStash failure;
 -- Master service rejects cleanly without mutating sockets when hero cannot deduct gold.
 Snowflakes.reset()
 NPCs.reset()
 local m4Hero = makeShopHero({ pid = 50, gold = 5000 })
 local m4Item = Snowflakes.registerItem(50, "item_blade_mail", Snowflakes.createInstance("sf_sven_1", "common"), { maxSockets = 2 })
 m4Item.sockets[2] = Snowflakes.createInstance("sf_sven_2", "rare")
 local m4BaseStash = Snowflakes.addToStash(50, { kind = "snowflake", flakeId = "sf_sven_3", rarity = "common" })
 assert(m4BaseStash ~= nil)
 local origAddToStash = Snowflakes.addToStash
 local stashCalls = 0
 Snowflakes.addToStash = function(pid, entry)
  stashCalls = stashCalls + 1
  if stashCalls == 2 then return nil, "forced_stash_fail" end
  return origAddToStash(pid, entry)
 end
 local okDestFail, errDestFail = NPCs.useMasterService(50, "destroy", { itemUid = m4Item.uid, hero = m4Hero })
 Snowflakes.addToStash = origAddToStash
 assert(not okDestFail and errDestFail == "forced_stash_fail", "S2-M4: destroy must fail when addToStash fails")
 assert(#Snowflakes.getStash(50) == 1 and Snowflakes.getStash(50)[1].stashUid == m4BaseStash.stashUid,
  "S2-M4: destroy must roll back newly inserted stash entries on partial addToStash failure")
 assert(Snowflakes.playerItems[50][m4Item.uid] == m4Item and #m4Item.sockets == 2 and m4Hero:GetGold() == 5000 and not (NPCs.state.masterUsed[50] and NPCs.state.masterUsed[50].destroy),
  "S2-M4: destroy failure must keep inv[uid] intact without deducting gold or marking service used")
 -- Hero with neither SpendGold nor ModifyGold must fail cleanly without mutating sockets or marking used
 local m4NoSpendHero = {
  IsNull = function() return false end,
  GetGold = function() return 5000 end,
 }
 local okNoSpend, errNoSpend = NPCs.useMasterService(50, "delete", { itemUid = m4Item.uid, socketIdx = 1, hero = m4NoSpendHero })
 assert(not okNoSpend and errNoSpend == "gold_deduct_failed" and #m4Item.sockets == 2 and not (NPCs.state.masterUsed[50] and NPCs.state.masterUsed[50].delete),
  "S2-M4: Master service must reject without mutating sockets or marking used when hero cannot deduct gold")
 -- Hero whose SpendGold throws must roll back sockets & item & stash
 local m4ThrowHero = makeShopHero({ pid = 50, gold = 5000 })
 m4ThrowHero.SpendGold = function() error("spend_boom") end
 local okThrow, errThrow = NPCs.useMasterService(50, "destroy", { itemUid = m4Item.uid, hero = m4ThrowHero })
 assert(not okThrow and errThrow == "gold_deduct_failed", "S2-M4: throwing SpendGold must return gold_deduct_failed")
 assert(Snowflakes.playerItems[50][m4Item.uid] == m4Item and #m4Item.sockets == 2 and #Snowflakes.getStash(50) == 1 and not (NPCs.state.masterUsed[50] and NPCs.state.masterUsed[50].destroy),
  "S2-M4: throwing SpendGold must roll back destroy item removal and stash additions without marking used")

 -- C2: passive_amp amplifies ONLY the item's positive passive stats, NEVER hero ability snowflakes
 Snowflakes.reset()
 local c2Item = Snowflakes.registerItem(43, "item_platemail", Snowflakes.createInstance("sf_chen_8", "legendary"))
 Snowflakes.applyPassiveAmplifier(43, c2Item.uid, "legendary") -- +40%
 local c2Agg = Snowflakes.aggregateStats(43)
 assert(c2Agg.passiveAmpPct == 40 and c2Agg.itemPassiveAmp[c2Item.uid] == 40, "C2: aggregateStats must track itemPassiveAmp per item")
 assert(c2Agg.itemPassiveBonus and c2Agg.itemPassiveBonus.armor == 4, "C2: item_platemail (+10 armor) * +40% must yield +4 itemPassiveBonus.armor")
 assert(Snowflakes.getStat(43, "chen_8") == 2, "C2: getStat must NOT inflate hero snowflake chen_8 by passiveAmpPct")
 local c2Payload = Snowflakes.computeModifierPayload(43)
 assert(c2Payload.armor == 6, "C2: computeModifierPayload must combine unamplified hero snowflake (+2) + amplified item_platemail bonus (+4) = 6")

 -- H2: inventory_full pre-check rejects BEFORE deducting gold
 Economy.reset()
 local h2Hero = makeShopHero({ pid = 44, gold = 2000 })
 for slot = 0, 14 do
  h2Hero._slots[slot] = { _ent = 800 + slot, _name = "item_branches", IsNull = function() return false end, entindex = function() return 800 + slot end, GetAbilityName = function() return "item_branches" end }
 end
 local h2Shop = Economy.generateShop(44, 1, { hero = "sven" }, {}, require("winter.rng").newStream(902, "eco"))
 local h2Res = Economy.purchaseShopSlot(44, 1, h2Hero, "columns")
 assert(h2Res.ok == false and h2Res.reason == "inventory_full" and h2Hero:GetGold() == 2000 and h2Hero._spent == 0 and not h2Shop.columns[1].purchased,
  "H2: full inventory 0..14 must reject purchase BEFORE calling SpendGold")

 -- H3: Scepter guard (HasScepter + consumed modifier) blocks offering & purchase, and applies discountPct
 local wOwnsScep = Economy.getSpecialOfferWeights(false, true)
 local wBoth = Economy.getSpecialOfferWeights(true, true)
 local sumOs, sumBoth = 0, 0
 for _, x in ipairs(wOwnsScep) do
  assert(x.kind ~= "scepter", "H3: scepter must never be offered when ownsScepter=true")
  sumOs = sumOs + x.weight
 end
 for _, x in ipairs(wBoth) do
  assert(x.kind ~= "scepter" and x.kind ~= "shard", "H3: neither scepter nor shard may be offered when both owned")
  sumBoth = sumBoth + x.weight
 end
 assert(math.abs(sumOs - 100.0) < 0.001 and math.abs(sumBoth - 100.0) < 0.001, "H3: redistributed weights must sum to 100")
 local h3HeroCons = makeShopHero({ pid = 45, gold = 5000, consumedScepter = true })
 local h3Shop = Economy.generateShop(45, 1, { hero = "sven", bhDiscountPct = 20 }, {}, require("winter.rng").newStream(903, "eco"))
 h3Shop.specials[1] = { kind = "scepter", itemName = "item_ultimate_scepter", label = "Scepter", price = 3100, locked = false, purchased = false }
 local h3Buy = Economy.purchaseShopSlot(45, 1, h3HeroCons, "specials")
 assert(h3Buy.ok == false and h3Buy.reason == "already_has_scepter" and h3HeroCons:GetGold() == 5000, "H3: consumed Scepter modifier must block duplicate purchase")
 local h3DiscShop = Economy.generateShop(45, 1, { hero = "sven", bhDiscountPct = 20 }, {}, require("winter.rng").newStream(904, "eco"))
 local baseScepRng = { floatRange = function(_, a) return a end, weightedPick = function() return { kind = "scepter" } end }
 local scepOffer = Economy.rollSpecialSlot({ hero = "sven", ownsScepter = false }, baseScepRng, 0.20)
 -- 4200 * (1 - 0.05) * (1 - 0.20) = 3192
 assert(scepOffer.kind == "scepter" and scepOffer.price == 3192, "H3: Scepter special offer must apply player discountPct consistently (got " .. tostring(scepOffer.price) .. ")")
 assert(h3DiscShop ~= nil)

 -- H5: onGiftAcquired transforms playerStash & socketFromStash enforces maxSockets cap
 Snowflakes.reset()
 local stLich = Snowflakes.addToStash(46, { kind = "snowflake", flakeId = "sf_lich_2", rarity = "epic", defect = "def_fragile" })
 assert(stLich ~= nil)
 local stReplaced = Snowflakes.onGiftAcquired(46, 1, "lich")
 assert(stReplaced == 1 and Snowflakes.playerStash[46][1].flakeId == "sf_lich_4" and Snowflakes.playerStash[46][1].rarity == "epic" and Snowflakes.playerStash[46][1].defect.id == "def_fragile",
  "H5: onGiftAcquired must auto-replace superseded snowflakes inside playerStash too")
 local capItem = Snowflakes.registerItem(46, "item_chainmail", Snowflakes.createInstance("sf_sven_1", "common"), { maxSockets = 1 })
 local stExtra = Snowflakes.addToStash(46, { kind = "snowflake", flakeId = "sf_sven_2", rarity = "common" })
 local okCap, errCap = Snowflakes.socketFromStash(46, stExtra.stashUid, capItem.uid)
 assert(not okCap and errCap == "socket_limit" and #capItem.sockets == 1 and #Snowflakes.getStash(46) == 2,
  "H5: socketFromStash must reject when item hits maxSockets without consuming stash")

 -- H4: Master services (gold deduction, stash routing, full-socket replace, copy secondary, fill maxSockets, 1x/visit)
 Snowflakes.reset()
 NPCs.reset()
 local mHero = makeShopHero({ pid = 47, gold = 5000 })
 local mItem = Snowflakes.registerItem(47, "item_sange", Snowflakes.createInstance("sf_lich_12", "epic", "def_fragile"), { maxSockets = 2 })
 mItem.sockets[2] = Snowflakes.createInstance("sf_sven_1", "rare")
 -- copy preserves secondary & deducts 75% of epic (1200 * 0.75 = 900)
 local okCopy, _, copyCost = NPCs.useMasterService(47, "copy", { itemUid = mItem.uid, socketIdx = 1, hero = mHero, heroCtx = { hero = "lich" } })
 assert(okCopy and copyCost == 900 and mHero:GetGold() == 4100 and #mItem.sockets == 3 and mItem.sockets[3].secondary == 15 and mItem.sockets[3].defect.id == "def_fragile",
  "H4: copy must preserve secondary & defect and deduct exact 75% rarity price from hero")
 -- 1x per visit blocks repeating copy, allows other services
 local okCopyDup, errCopyDup = NPCs.useMasterService(47, "copy", { itemUid = mItem.uid, socketIdx = 1, hero = mHero })
 assert(not okCopyDup and errCopyDup == "already_used_this_visit" and mHero:GetGold() == 4100, "H4: Master service must be 1x per service per visit")
 -- replace swaps ALL sockets (preserving rarities)
 local oldRar1, oldRar2, oldRar3 = mItem.sockets[1].rarity, mItem.sockets[2].rarity, mItem.sockets[3].rarity
 local okRep, _, repCost = NPCs.useMasterService(47, "replace", { itemUid = mItem.uid, hero = mHero, heroCtx = { hero = "sven" } })
 assert(okRep and repCost == 600 and mHero:GetGold() == 3500 and #mItem.sockets == 3, "H4: replace must succeed and deduct 600g")
 assert(mItem.sockets[1].rarity == oldRar1 and mItem.sockets[2].rarity == oldRar2 and mItem.sockets[3].rarity == oldRar3, "H4: replace must preserve rarity across ALL sockets")
 assert(Snowflakes.getById(mItem.sockets[2].flakeId).hero == "sven" and Snowflakes.getById(mItem.sockets[3].flakeId).hero == "sven", "H4: replace must swap ALL sockets, not just socket 1")
 -- extract routes snowflake into playerStash
 local stashBefore = #Snowflakes.getStash(47)
 local okExt, extFlake, extCost = NPCs.useMasterService(47, "extract", { itemUid = mItem.uid, socketIdx = 1, hero = mHero })
 assert(okExt and extCost == 300 and mHero:GetGold() == 3200 and #Snowflakes.getStash(47) == stashBefore + 1 and Snowflakes.getStash(47)[#Snowflakes.getStash(47)].flakeId == extFlake.flakeId,
  "H4: extract must store extracted snowflake in playerStash")
 -- fill enforces maxSockets
 local fullItem = Snowflakes.registerItem(47, "item_gloves", Snowflakes.createInstance("sf_sven_1", "common"), { maxSockets = 1 })
 local okFillBad, errFillBad = NPCs.useMasterService(47, "fill", { itemUid = fullItem.uid, hero = mHero, heroCtx = { hero = "sven" } })
 assert(not okFillBad and errFillBad == "socket_limit" and mHero:GetGold() == 3200, "H4: fill must reject when maxSockets reached without deducting gold")
 local emptyItem = Snowflakes.registerItem(47, "item_robe", nil, { maxSockets = 2 })
 local okFillOk, _, fillCost = NPCs.useMasterService(47, "fill", { itemUid = emptyItem.uid, hero = mHero, heroCtx = { hero = "sven" } })
 assert(okFillOk and fillCost == 800 and mHero:GetGold() == 2400 and #emptyItem.sockets == 2, "H4: fill must populate empty sockets up to maxSockets")
 -- destroy routes surviving snowflakes into stash and removes item
 local stashPreDest = #Snowflakes.getStash(47)
 local okDest, _, destCost = NPCs.useMasterService(47, "destroy", { itemUid = emptyItem.uid, hero = mHero })
 assert(okDest and destCost == 500 and mHero:GetGold() == 1900 and Snowflakes.playerItems[47][emptyItem.uid] == nil and #Snowflakes.getStash(47) == stashPreDest + 2,
  "H4: destroy must save snowflakes to stash and remove item")
 -- resetMasterVisit allows services again on next visit
 NPCs.getRestNpcsForStage(5, 2)
 assert(NPCs.state.masterUsed[47] == nil, "H4: new Master visit must reset per-visit usage flags")

 -- H8: Mephistopheles 10 deals match KB §15.5 numbers
 local mephById = {}
 for _, d in ipairs(NPCs.MEPHISTO_DEALS) do mephById[d.id] = d end
 assert(mephById.glass_cannon and mephById.glass_cannon.bonus.dmg_out_pct == 20 and mephById.glass_cannon.penalty.dmg_in_pct == 15)
 assert(mephById.spell_overclock and mephById.spell_overclock.bonus.spell_amp_pct == 20 and mephById.spell_overclock.penalty.magic_resist == -15)
 assert(mephById.titan_bulk and mephById.titan_bulk.bonus.max_hp_pct == 25 and mephById.titan_bulk.penalty.ms_pct == -15)
 assert(mephById.wide_reach and mephById.wide_reach.bonus.aoe_radius_pct == 30 and mephById.wide_reach.penalty.attack_speed == -25)
 assert(mephById.arcane_surge and mephById.arcane_surge.bonus.cdr_pct == 15 and mephById.arcane_surge.penalty.mana_cost_pct == 25)
 assert(mephById.frenzied_hands and mephById.frenzied_hands.bonus.attack_speed == 60 and mephById.frenzied_hands.penalty.attack_dmg_pct == -20)
 assert(mephById.heavy_blows and mephById.heavy_blows.bonus.attack_dmg_pct == 30 and mephById.heavy_blows.penalty.attack_speed == -40)
 assert(mephById.vital_mending and mephById.vital_mending.bonus.heal_amp_pct == 25 and mephById.vital_mending.penalty.max_hp_pct == -15)
 assert(mephById.iron_shell and mephById.iron_shell.bonus.armor == 25 and mephById.iron_shell.penalty.turn_rate_pct == -25)
 assert(mephById.magic_ward and mephById.magic_ward.bonus.magic_resist == 25 and mephById.magic_ward.penalty.heal_amp_pct == -30)

 -- 9. Shop/Snowflake/Common-Gift Polish Regressions (H9, Shard guard, copyHeroCtx, ownsScepter, ui_sync pcall, ward exact match, empty-pool fallback)
 -- H9: roomy_backpack active vs locked backpack slots (6..8) and stash (9..14), plus nil-entindex backward compatibility
 Snowflakes.reset()
 CommonGifts.reset()
 local h9Hero = makeShopHero({ pid = 51, gold = 5000 })
 local function putSlotItem(hero, slot, ent, name)
  local item = {
   _ent = ent,
   _name = name,
   IsNull = function() return false end,
   entindex = function() return ent end,
   GetAbilityName = function() return name end,
  }
  hero._slots[slot] = item
  return item
 end
 putSlotItem(h9Hero, 0, 1000, "item_blades_of_attack")
 putSlotItem(h9Hero, 6, 1006, "item_chainmail")
 putSlotItem(h9Hero, 7, 1007, "item_gloves")
 putSlotItem(h9Hero, 8, 1008, "item_robe")
 putSlotItem(h9Hero, 9, 1009, "item_belt_of_strength")
 Snowflakes.registerItem(51, "item_blades_of_attack", Snowflakes.createInstance("sf_chen_8", "common"), { entindex = 1000 }) -- +0.5 armor
 Snowflakes.registerItem(51, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "rare"), { entindex = 1006 })         -- +1.0 armor (slot 6)
 Snowflakes.registerItem(51, "item_gloves", Snowflakes.createInstance("sf_chen_8", "common"), { entindex = 1007 })          -- +0.5 armor (slot 7)
 Snowflakes.registerItem(51, "item_robe", Snowflakes.createInstance("sf_chen_8", "common"), { entindex = 1008 })            -- +0.5 armor (slot 8)
 Snowflakes.registerItem(51, "item_belt_of_strength", Snowflakes.createInstance("sf_chen_8", "common"), { entindex = 1009 })-- +0.5 armor (stash slot 9)
 Snowflakes.registerItem(51, "item_branches", Snowflakes.createInstance("sf_chen_8", "common"))                             -- nil entindex (+0.5 armor always active)
 local function checkH9Armor(expected, msg)
  local got = Snowflakes.aggregateStats(51, h9Hero).stats.chen_8 or 0
  assert(math.abs(got - expected) < 0.001, msg .. " (expected " .. tostring(expected) .. ", got " .. tostring(got) .. ")")
 end
 checkH9Armor(1.0, "H9: without roomy_backpack only slot 0..5 + nil-entindex must be active")
 assert(CommonGifts.grant(51, "roomy_backpack", 0, "game") == true)
 local origExtra = CommonGifts.CFG.extraBackpackSlots
 local okH9, errH9 = pcall(function()
  CommonGifts.CFG.extraBackpackSlots = 1
  checkH9Armor(2.0, "H9: extra=1 must unlock slot 6 only")
  CommonGifts.CFG.extraBackpackSlots = 2
  checkH9Armor(2.5, "H9: extra=2 must unlock slots 6..7 only")
  CommonGifts.CFG.extraBackpackSlots = 3
  checkH9Armor(3.0, "H9: extra=3 must unlock slots 6..8 and keep stash slot 9 inactive")
 end)
 CommonGifts.CFG.extraBackpackSlots = origExtra
 if not okH9 then error(errH9) end
 local refreshCalls = 0
 h9Hero.FindModifierByName = function() return { ApplyPayload = function() refreshCalls = refreshCalls + 1 end } end
 Snowflakes.applyToHero(51, h9Hero)
 refreshCalls = 0
 CommonGifts.revoke(51, "roomy_backpack")
 assert(refreshCalls == 1, "H9: revoking roomy_backpack must refresh bound hero modifier")
 checkH9Armor(1.0, "H9: after revoking roomy_backpack slots 6..8 must deactivate again")
 -- Move slot 0 item into stash slot 10 and confirm reconcileInventory reports changed=true and updates cached slot
 local moved = h9Hero._slots[0]
 h9Hero._slots[0] = nil
 h9Hero._slots[10] = moved
 local recOut = Snowflakes.reconcileInventory(51, h9Hero)
 assert(recOut.changed == true, "H9: moving tracked item from slot 0 to stash slot 10 must trigger changed=true")
 assert(Snowflakes.aggregateStats(51).stats.chen_8 == 0.5, "H9: moved-to-stash item must drop out of aggregateStats even without hero arg")
 h9Hero._slots[10] = nil
 h9Hero._slots[0] = moved
 local recIn = Snowflakes.reconcileInventory(51, h9Hero)
 assert(recIn.changed == true and Snowflakes.aggregateStats(51).stats.chen_8 == 1.0, "H9: moving tracked item back to slot 0 must restore active stats")

 -- Duplicate Shard guard (purchaseShopSlot + rollSpecialSlot)
 Economy.reset()
 local shardHero = makeShopHero({ pid = 52, gold = 5000, shard = true })
 local shardShop = Economy.generateShop(52, 1, { hero = "sven", heroEntity = shardHero }, {}, require("winter.rng").newStream(911, "eco"))
 shardShop.specials[1] = { kind = "shard", itemName = "item_aghanims_shard", label = "Shard", price = 1400, locked = false, purchased = false }
 local shardBuy = Economy.purchaseShopSlot(52, 1, shardHero, "specials")
 assert(shardBuy.ok == false and shardBuy.reason == "already_has_shard" and shardHero:GetGold() == 5000 and shardHero._spent == 0 and not shardShop.specials[1].purchased,
  "Shard guard: duplicate shard purchase must fail with already_has_shard before deducting gold")
 local seenShardWeights = false
 local spyShardRng = {
  floatRange = function(_, a) return a end,
  weightedPick = function(_, list)
   if list and list[1] and list[1].kind ~= nil then
    for _, w in ipairs(list) do if w.kind == "shard" then seenShardWeights = true end end
   end
   return list and list[1]
  end,
  pick = function(_, list) return list and list[1] end,
 }
 Economy.rollSpecialSlot({ hero = "sven", heroEntity = shardHero }, spyShardRng, 0)
 assert(not seenShardWeights, "Shard guard: rollSpecialSlot must inspect live heroEntity shard modifier even when ownsShard is omitted")

 -- copyHeroCtx completeness (heroEntity, bhDiscountPct, shopBonus cloned + used on unlockExtraSpecialSlots/rerollShop)
 Economy.reset()
 local ctxHero = makeShopHero({ pid = 53, gold = 5000 })
 local srcBonus = { extraSpecialSlots = 1, freeRerolls = 1 }
 local ctxShop = Economy.generateShop(53, 1, { hero = "sven", heroEntity = ctxHero, bhDiscountPct = 20, shopBonus = srcBonus }, {}, require("winter.rng").newStream(912, "eco"))
 srcBonus.extraSpecialSlots = 99
 assert(ctxShop.lastHeroCtx.heroEntity == ctxHero, "copyHeroCtx must preserve heroEntity")
 assert(ctxShop.lastHeroCtx.bhDiscountPct == 20, "copyHeroCtx must preserve bhDiscountPct")
 assert(type(ctxShop.lastHeroCtx.shopBonus) == "table" and ctxShop.lastHeroCtx.shopBonus.extraSpecialSlots == 1, "copyHeroCtx must clone shopBonus")
 ctxHero._scepter = true
 ctxHero._mods["modifier_item_aghanims_shard"] = true
 ctxShop.specials[4] = nil
 local scepSeenUnlock = false
 local unlockRng = {
  floatRange = function(_, a) return a end,
  weightedPick = function(_, list)
   if list and list[1] and list[1].kind ~= nil then
    for _, w in ipairs(list) do if w.kind == "scepter" or w.kind == "shard" then scepSeenUnlock = true end end
    return { kind = "passive_amp" }
   end
   return list and list[1]
  end,
  pick = function(_, list) return list and list[1] end,
 }
 local addedUnlock = Economy.unlockExtraSpecialSlots(53, nil, unlockRng)
 assert(addedUnlock == 1 and not scepSeenUnlock and ctxShop.specials[4] ~= nil, "unlockExtraSpecialSlots must see live heroEntity scepter/shard via lastHeroCtx")
 local rerollNil = Economy.rerollShop(53, 9999, nil, nil, require("winter.rng").newStream(913, "eco"))
 assert(rerollNil ~= nil and math.abs(rerollNil.discountPct - 0.20) < 1e-6 and rerollNil.bhDiscountPct == 20, "rerollShop(nil ctx) must preserve bhDiscountPct from lastHeroCtx")

 -- Exact ward exclusion in Snowflakes.isNonSocketableItem
 assert(Snowflakes.isNonSocketableItem("item_ward_observer") == true, "item_ward_observer must remain non-socketable")
 assert(Snowflakes.isNonSocketableItem("item_ward_sentry") == true, "item_ward_sentry must remain non-socketable")
 assert(Snowflakes.isNonSocketableItem("item_ward_dispenser") == true, "item_ward_dispenser must remain non-socketable")
 assert(Snowflakes.isNonSocketableItem("item_observer_ring") == false, "custom item_observer_ring must NOT be falsely excluded")
 assert(Snowflakes.isNonSocketableItem("item_sentry_blade") == false, "custom item_sentry_blade must NOT be falsely excluded")
 assert(Snowflakes.isNonSocketableItem("item_ward_shield_custom") == false, "custom item_ward_shield_custom must NOT be falsely excluded")

 -- Empty-pool fallback in Economy.rollSpecialSlot / generateShop must NOT fall back to sf_primal_beast_1
 local forcedSnowRng = {
  floatRange = function(_, a) return a end,
  weightedPick = function() return { kind = "snowflake" } end,
  pick = function(_, list) return list[1] end,
 }
 local emptyOffer = Economy.rollSpecialSlot({ hero = "no_such_hero" }, forcedSnowRng, 0)
 assert(emptyOffer == nil, "Empty snowflake pool in rollSpecialSlot must return nil instead of sf_primal_beast_1")
 local emptyShop = Economy.generateShop(54, 1, { hero = "no_such_hero" }, {}, require("winter.rng").newStream(914, "eco"))
 for sIdx = 1, 3 do
  local sp = emptyShop.specials[sIdx]
  assert(sp ~= nil and sp.flakeId ~= "sf_primal_beast_1", "Empty-pool shop special slot must be dense and never fall back to sf_primal_beast_1")
 end

 -- UISync ownsScepter consistency (modifier_item_ultimate_scepter) + pcall listener isolation
 local UISync = require("winter.ui_sync")
 local UIContract = require("winter.ui_contract")
 local oldCGEM = rawget(_G, "CustomGameEventManager")
 local oldCNT = rawget(_G, "CustomNetTables")
 local oldUiDeps, oldUiReg = UISync.deps, UISync._regManager
 local oldUiSpam, oldUiSigs = UISync.lastActionAt, UISync.lastSigs
 local oldShopPurchase = UISync.handleShopPurchase
 local capturedListeners = {}
 local capturedNet = {}
 local okUi, errUi = pcall(function()
  rawset(_G, "CustomGameEventManager", {
   RegisterListener = function(_, name, fn) capturedListeners[name] = fn end,
   Send_ServerToPlayer = function() end,
  })
  rawset(_G, "CustomNetTables", {
   SetTableValue = function(_, tbl, key, val) capturedNet[tbl .. ":" .. key] = val end,
  })
  local uiHero = makeShopHero({ pid = 55, gold = 1000, scepterMod = true })
  uiHero.GetUnitName = function() return "npc_dota_hero_sven" end
  uiHero.IsAlive = function() return true end
  Economy.generateShop(55, 1, { hero = "sven", heroEntity = uiHero }, {}, require("winter.rng").newStream(915, "eco"))
  UISync._regManager = nil
  UISync.init({ runState = { phase = "rest", act = 1 }, Economy = Economy, Snowflakes = Snowflakes, CommonGifts = CommonGifts, team = { [55] = uiHero } })
  UISync.syncPlayerHud(55)
  local hudKey = UIContract.NET_TABLES.HUD .. ":" .. UIContract.playerKey(55)
  local hudPayload = capturedNet[hudKey]
  assert(hudPayload and hudPayload.hero and hudPayload.hero.scepter == 1, "UISync.syncPlayerHud must detect modifier_item_ultimate_scepter")
  local rerollOk = UISync.handleShopReroll(55, {})
  assert(rerollOk == true and Economy.shops[55].lastHeroCtx.ownsScepter == true, "UISync buildHeroCtx must detect modifier_item_ultimate_scepter")
  local shopPurListener = capturedListeners[UIContract.EVENTS_C2S.SHOP_PURCHASE]
  assert(type(shopPurListener) == "function", "UISync.init must register wc_shop_purchase listener")
  -- Non-table payload and throwing __index payload must be isolated by pcall
  local okNonTable = pcall(shopPurListener, 0, "malformed_payload")
  assert(okNonTable, "UISync listener must survive non-table client payload")
  local badEv = setmetatable({}, { __index = function() error("boom_index") end })
  local okBadEv = pcall(shopPurListener, 0, badEv)
  assert(okBadEv, "UISync listener must catch throwing payload access via pcall")
  -- Throwing handler must also be caught by pcall
  UISync.handleShopPurchase = function() error("boom_bad_payload") end
  UISync._regManager = nil
  UISync.init({ runState = { phase = "rest", act = 1 }, Economy = Economy, Snowflakes = Snowflakes, CommonGifts = CommonGifts, team = { [55] = uiHero } })
  local okThrow = pcall(capturedListeners[UIContract.EVENTS_C2S.SHOP_PURCHASE], 0, { PlayerID = 55 })
  assert(okThrow, "UISync listener must catch throwing handler via pcall")
 end)
 UISync.handleShopPurchase = oldShopPurchase
 UISync.deps, UISync._regManager = oldUiDeps, oldUiReg
 UISync.lastActionAt, UISync.lastSigs = oldUiSpam, oldUiSigs
 rawset(_G, "CustomGameEventManager", oldCGEM)
 rawset(_G, "CustomNetTables", oldCNT)
 if not okUi then error(errUi) end

 -- 10. Package 8 Shop/Snowflake Hardening Regressions (C2 modifier stats, stashed Scepter/Shard, explicit slot gating, authoritative Master gold)
 -- (a) itemPassiveAmp boosts amplified item's positive passive stats through modifier_wc_snowflakes (Client-VM safe) without inflating hero snowflakes
 Snowflakes.reset()
 CommonGifts.reset()
 require("winter.modifier_wc_snowflakes")
 local function makeModStub(cls)
  local inst = setmetatable({}, { __index = cls })
  function inst:SetHasCustomTransmitterData(v) self._txEnabled = v end
  function inst:SendBuffRefreshToClients() self._txSent = (self._txSent or 0) + 1 end
  return inst
 end
 local c2ModHero = makeShopHero({ pid = 56, gold = 5000 })
 local c2ActiveMod = nil
 c2ModHero.FindModifierByName = function(_, n) if n == "modifier_wc_snowflakes" then return c2ActiveMod end return nil end
 c2ModHero.AddNewModifier = function(_, _, _, n, kv)
  if n == "modifier_wc_snowflakes" then
   c2ActiveMod = makeModStub(modifier_wc_snowflakes)
   c2ActiveMod:OnCreated(kv)
   return c2ActiveMod
  end
  return nil
 end
 c2ModHero.RemoveModifierByName = function(_, n) if n == "modifier_wc_snowflakes" then c2ActiveMod = nil end end
 local c2Plate = Snowflakes.registerItem(56, "item_platemail", Snowflakes.createInstance("sf_chen_8", "rare")) -- +1 armor snowflake
 Snowflakes.applyPassiveAmplifier(56, c2Plate.uid, "rare") -- +20% on 10 armor => +2 bonus armor
 local c2Reaver = Snowflakes.registerItem(56, "item_reaver", nil) -- no snowflake!
 Snowflakes.applyPassiveAmplifier(56, c2Reaver.uid, "rare") -- +20% on 25 STR => +5 STR
 local c2Eagle = Snowflakes.registerItem(56, "item_eagle", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Eagle.uid, "rare") -- +20% on 25 AGI => +5 AGI
 local c2Mystic = Snowflakes.registerItem(56, "item_mystic_staff", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Mystic.uid, "rare") -- +20% on 25 INT => +5 INT
 local c2Talisman = Snowflakes.registerItem(56, "item_talisman_of_evasion", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Talisman.uid, "rare") -- +20% on 15 evasion => +3 evasion
 local c2Ring = Snowflakes.registerItem(56, "item_ring_of_health", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Ring.uid, "rare") -- +20% on 4.5 hp_regen => +0.9 exact float
 local c2Cloak = Snowflakes.registerItem(56, "item_cloak", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Cloak.uid, "rare") -- +20% on 18 magic_resist => +3.6 exact float
 local c2Octarine = Snowflakes.registerItem(56, "item_octarine_core", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Octarine.uid, "rare") -- +20% on 450 hp => 90, 450 mana => 90, 6 mana_regen => 1.2 (CDR excluded while non-stacking)
 local c2Chain = Snowflakes.registerItem(56, "item_chainmail", nil)
 Snowflakes.applyPassiveAmplifier(56, c2Chain.uid, "common") -- +10% on 4 armor => +0.4 exact float (must not round to 0)
 local c2BackpackPlate = Snowflakes.registerItem(56, "item_platemail", nil, { slot = 6 })
 Snowflakes.applyPassiveAmplifier(56, c2BackpackPlate.uid, "legendary") -- inactive slot 6 => +0
 local c2Mod, c2Pay = Snowflakes.applyToHero(56, c2ModHero)
 assert(c2Mod ~= nil and c2Pay ~= nil, "C2: modifier_wc_snowflakes must be applied even when amplified items have no snowflakes")
 assert(Snowflakes.getStat(56, "chen_8") == 1, "C2: hero snowflake chen_8 must remain uninflated at 1")
 assert(math.abs(c2Mod:GetModifierPhysicalArmorBonus() - 3.4) < 1e-6, "C2: armor must be 1 (sf_chen_8) + 2 (item_platemail +20%) + 0.4 (item_chainmail +10%), excluding slot 6 backpack platemail")
 assert(c2Mod:GetModifierBonusStats_Strength() == 5, "C2: item_reaver +20% must grant +5 STR")
 assert(c2Mod:GetModifierBonusStats_Agility() == 5, "C2: item_eagle +20% must grant +5 AGI")
 assert(c2Mod:GetModifierBonusStats_Intellect() == 5, "C2: item_mystic_staff +20% must grant +5 INT")
 assert(c2Mod:GetModifierEvasion_Constant() == 3, "C2: item_talisman_of_evasion +20% must grant +3 evasion")
 assert(math.abs(c2Mod:GetModifierConstantHealthRegen() - 0.9) < 1e-6, "C2: item_ring_of_health +20% must preserve float +0.9 HP regen")
 assert(math.abs(c2Mod:GetModifierMagicalResistanceBonus() - 3.6) < 1e-6, "C2: item_cloak +20% must preserve float +3.6 magic resist")
 assert(c2Mod:GetModifierHealthBonus() == 90 and c2Mod:GetModifierManaBonus() == 90 and c2Mod:GetModifierPercentageCooldown() == 0 and math.abs(c2Mod:GetModifierConstantManaRegen() - 1.2) < 1e-6,
  "C2: item_octarine_core +20% must grant +90 HP, +90 mana, +1.2 mana regen, and 0 non-stacking CDR")
 -- Verify CustomTransmitterData round-trip carries the 4 new fields
 local c2Tx = c2Mod:AddCustomTransmitterData()
 local c2Client = makeModStub(modifier_wc_snowflakes)
 c2Client:HandleCustomTransmitterData(c2Tx)
 assert(c2Client:GetModifierBonusStats_Strength() == 5 and c2Client:GetModifierBonusStats_Agility() == 5
  and c2Client:GetModifierBonusStats_Intellect() == 5 and c2Client:GetModifierEvasion_Constant() == 3,
  "C2: Client transmitter round-trip must preserve strength/agility/intelligence/evasion")
 -- Verify zero-snowflake pure-amp item still applies modifier_wc_snowflakes
 Snowflakes.reset()
 local c2OnlyAmp = Snowflakes.registerItem(57, "item_platemail", nil)
 Snowflakes.applyPassiveAmplifier(57, c2OnlyAmp.uid, "rare")
 c2ActiveMod = nil
 local c2OnlyMod = Snowflakes.applyToHero(57, c2ModHero)
 assert(c2OnlyMod ~= nil and c2OnlyMod:GetModifierPhysicalArmorBonus() == 2, "C2: amplified item without snowflakes must still apply +2 armor modifier")

 -- (b) Stashed Scepter/Shard duplicate guard (slots 6..14) + copyHeroCtx live re-check after drop/sell
 Economy.reset()
 local stashHero = makeShopHero({ pid = 58, gold = 10000 })
 stashHero._slots[10] = { _ent = 1500, _name = "item_ultimate_scepter", IsNull = function() return false end, entindex = function() return 1500 end, GetAbilityName = function() return "item_ultimate_scepter" end }
 stashHero._slots[11] = { _ent = 1501, _name = "item_aghanims_shard", IsNull = function() return false end, entindex = function() return 1501 end, GetAbilityName = function() return "item_aghanims_shard" end }
 local stashShop = Economy.generateShop(58, 1, { hero = "sven", heroEntity = stashHero, ownsScepter = false, ownsShard = false }, {}, require("winter.rng").newStream(920, "eco"))
 assert(stashShop.lastHeroCtx.ownsScepter == true and stashShop.lastHeroCtx.ownsShard == true,
  "Stash guard: generateShop/copyHeroCtx must detect stashed Scepter (slot 10) and Shard (slot 11)")
 stashShop.specials[1] = { kind = "scepter", itemName = "item_ultimate_scepter", label = "Scepter", price = 3900, locked = false, purchased = false }
 stashShop.specials[2] = { kind = "shard", itemName = "item_aghanims_shard", label = "Shard", price = 1400, locked = false, purchased = false }
 local stBuyScep = Economy.purchaseShopSlot(58, 1, stashHero, "specials")
 local stBuyShard = Economy.purchaseShopSlot(58, 2, stashHero, "specials")
 assert(stBuyScep.ok == false and stBuyScep.reason == "already_has_scepter" and stBuyShard.ok == false and stBuyShard.reason == "already_has_shard" and stashHero:GetGold() == 10000,
  "Stash guard: stashed Scepter/Shard must block duplicate purchase before deducting gold")
 local sawStashedOffers = false
 local stashSpyRng = {
  floatRange = function(_, a) return a end,
  weightedPick = function(_, list)
   if list and list[1] and list[1].kind ~= nil then
    for _, w in ipairs(list) do if w.kind == "scepter" or w.kind == "shard" then sawStashedOffers = true end end
   end
   return list and list[1]
  end,
  pick = function(_, list) return list and list[1] end,
 }
 Economy.rollSpecialSlot({ hero = "sven", heroEntity = stashHero, ownsScepter = false, ownsShard = false }, stashSpyRng, 0)
 assert(not sawStashedOffers, "Stash guard: rollSpecialSlot must exclude Scepter/Shard when stashed in slots 6..14")
 -- Drop both items and verify copyHeroCtx + rollSpecialSlot clear stale latched true flags
 stashHero._slots[10] = nil
 stashHero._slots[11] = nil
 local droppedReroll = Economy.rerollShop(58, 10000, { hero = "sven", heroEntity = stashHero, ownsScepter = true, ownsShard = true }, nil, require("winter.rng").newStream(921, "eco"))
 assert(droppedReroll ~= nil and droppedReroll.lastHeroCtx.ownsScepter == false and droppedReroll.lastHeroCtx.ownsShard == false,
  "copyHeroCtx: live valid heroEntity must override stale ownsScepter=true / ownsShard=true after drop/sell")
 local sawScepAfterDrop, sawShardAfterDrop = false, false
 local dropSpyRng = {
  floatRange = function(_, a) return a end,
  weightedPick = function(_, list)
   if list and list[1] and list[1].kind ~= nil then
    for _, w in ipairs(list) do
     if w.kind == "scepter" then sawScepAfterDrop = true end
     if w.kind == "shard" then sawShardAfterDrop = true end
    end
   end
   return list and list[1]
  end,
  pick = function(_, list) return list and list[1] end,
 }
 Economy.rollSpecialSlot({ hero = "sven", heroEntity = stashHero, ownsScepter = true, ownsShard = true }, dropSpyRng, 0)
 assert(sawScepAfterDrop and sawShardAfterDrop, "rollSpecialSlot: live heroEntity without Scepter/Shard must override stale true flags")

 -- (c) Explicit item.slot gating in isItemActive when item.entindex == nil
 Snowflakes.reset()
 CommonGifts.reset()
 Snowflakes.registerItem(59, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "common")) -- entindex=nil, slot=nil (+0.5 active)
 Snowflakes.registerItem(59, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "rare"), { slot = 6 }) -- entindex=nil, slot=6 (+1.0 gated by backpack)
 Snowflakes.registerItem(59, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "common"), { slot = 9 }) -- entindex=nil, slot=9 (+0.5 stash always inactive)
 assert(math.abs((Snowflakes.aggregateStats(59).stats.chen_8 or 0) - 0.5) < 1e-6, "Explicit slot=6 without roomy_backpack must be inactive while slot=nil stays active")
 assert(CommonGifts.grant(59, "roomy_backpack", 0, "game") == true)
 local origExtra59 = CommonGifts.CFG.extraBackpackSlots
 local okSlot59, errSlot59 = pcall(function()
  CommonGifts.CFG.extraBackpackSlots = 1
  assert(math.abs((Snowflakes.aggregateStats(59).stats.chen_8 or 0) - 1.5) < 1e-6, "Explicit slot=6 must activate with roomy_backpack extra=1")
  CommonGifts.CFG.extraBackpackSlots = 3
  assert(math.abs((Snowflakes.aggregateStats(59).stats.chen_8 or 0) - 1.5) < 1e-6, "Explicit slot=9 (stash) must remain inactive even with extra=3")
 end)
 CommonGifts.CFG.extraBackpackSlots = origExtra59
 if not okSlot59 then error(errSlot59) end

 -- (d) NPCs.useMasterService must treat live hero:GetGold() as authoritative over spoofed opts.gold
 Snowflakes.reset()
 NPCs.reset()
 local poorHero = makeShopHero({ pid = 60, gold = 100 })
 local poorItem = Snowflakes.registerItem(60, "item_broadsword", Snowflakes.createInstance("sf_sven_1", "common"))
 local okSpoof, errSpoof = NPCs.useMasterService(60, "delete", { itemUid = poorItem.uid, socketIdx = 1, hero = poorHero, gold = 99999 })
 assert(not okSpoof and errSpoof == "not_enough_gold" and poorHero:GetGold() == 100 and #poorItem.sockets == 1,
  "Master gold guard: live hero:GetGold() must override opts.gold")

 -- (e) Lich G2 modifier_wc_rescue & modifier_wc_rescue_cocoon behavioral check
 do
  require("winter.modifier_wc_rescue")
  local rescueCls = rawget(_G, "modifier_wc_rescue")
  local cocoonCls = rawget(_G, "modifier_wc_rescue_cocoon")
  assert(type(rescueCls) == "table" and type(cocoonCls) == "table", "Lich G2: rescue & cocoon modifiers must be defined")
  local function makeRescueInst(parent, healPct)
   local inst = setmetatable({
    destroyed = false,
    GetParent = function() return parent end,
    GetCaster = function() return parent end,
    GetAbility = function() return nil end,
    Destroy = function(self) self.destroyed = true end,
   }, { __index = rescueCls })
   inst:OnCreated({ heal_pct = healPct or 25 })
   return inst
  end
  local addedCocoon = nil
  local heroHp = {
   _hp = 100, _maxHp = 1000, _mana = 100, _maxMana = 500, _blue = false, _healed = 0, _gaveMana = 0,
   IsNull = function() return false end,
   IsAlive = function() return true end,
   GetHealth = function(self) return self._hp end,
   GetMaxHealth = function(self) return self._maxHp end,
   SetHealth = function(self, v) self._hp = v end,
   Heal = function(self, amt) self._healed = self._healed + amt; self._hp = math.min(self._maxHp, self._hp + amt) end,
   GetMana = function(self) return self._mana end,
   GetMaxMana = function(self) return self._maxMana end,
   GiveMana = function(self, amt) self._gaveMana = self._gaveMana + amt; self._mana = math.min(self._maxMana, self._mana + amt) end,
   HasModifier = function(self, name) return name == "modifier_wc_blue" and self._blue end,
   FindModifierByName = function(self, name) return (name == "modifier_wc_blue" and self._blue) and { SyncVitalMana = function() end } or nil end,
   AddNewModifier = function(self, c, a, name, kv) addedCocoon = { name = name, kv = kv } return addedCocoon end,
  }
  local r1 = makeRescueInst(heroHp, 35)
  assert(r1:GetMinHealth() == 1, "Lich G2: GetMinHealth must return 1 while armed")
  -- damage <= 0 must not trigger rescue even at 1 HP
  heroHp._hp = 1
  r1:OnTakeDamage({ unit = heroHp, damage = 0 })
  assert(not r1._triggered and addedCocoon == nil, "Lich G2: damage <= 0 must not trigger rescue")
  -- Lethal hit triggers rescue: applies cocoon with 35% heal_pct + sets wcSavedAt
  r1:OnTakeDamage({ unit = heroHp, damage = 150 })
  assert(r1._triggered and r1.destroyed and addedCocoon and addedCocoon.name == "modifier_wc_rescue_cocoon" and addedCocoon.kv.heal_pct == 35,
   "Lich G2: lethal hit must trigger cocoon rescue with heal_pct=35")
  assert(heroHp._hp >= 1 and heroHp.wcSavedAt ~= nil, "Lich G2: rescue must preserve >=1 HP and mark wcSavedAt")
  -- Anti-double-save: second rescue within same tick must be skipped
  addedCocoon = nil
  local r2 = makeRescueInst(heroHp, 25)
  r2:OnTakeDamage({ unit = heroHp, damage = 150 })
  assert(not r2._triggered and addedCocoon == nil, "Lich G2: wcSavedAt must prevent double-save in same window")
  -- Cocoon tick: normal HP heal vs Vital Mana (modifier_wc_blue)
  local c1 = setmetatable({
   GetParent = function() return heroHp end,
   GetCaster = function() return heroHp end,
   GetAbility = function() return nil end,
   StartIntervalThink = function() end,
  }, { __index = cocoonCls })
  c1:OnCreated({ heal_pct = 35 })
  c1:OnIntervalThink()
  assert(heroHp._healed > 0 and heroHp._gaveMana == 0, "Lich G2 cocoon: must heal HP on normal hero")
  heroHp._blue = true
  heroHp._healed = 0
  c1:OnIntervalThink()
  assert(heroHp._gaveMana > 0 and heroHp._healed == 0, "Lich G2 cocoon: must restore Vital Mana when modifier_wc_blue is active")
 end

 print("[WC] R6 systems pure-Lua self-tests passed")
end

return function()
 local gifts=require("winter.common_gifts")
 local flakes=require("winter.snowflakes")
 local shop=require("winter.economy")
 local npcs=require("winter.npcs")
 local campaign=require("winter.progression")
 local rng=require("winter.rng")
 local a,b,c,d,e,f,g=gifts.playerState,flakes.playerItems,flakes.nextUid,shop.shops,npcs.state,campaign.state,rng.streams
 local h,i,j,k=flakes.playerStash,flakes.nextStashUid,flakes.playerHeroes,flakes.seenUntracked
 local pbs,lra=flakes.pendingBuySocket,flakes.lastReconcileAt
 local origExtra=gifts.CFG.extraBackpackSlots
 gifts.playerState,flakes.playerItems,flakes.playerStash,flakes.playerHeroes,flakes.seenUntracked,flakes.pendingBuySocket,flakes.lastReconcileAt,shop.shops,rng.streams={},{},{},{},{},{},{},{},{}
 local ok,err=pcall(run)
 gifts.CFG.extraBackpackSlots=origExtra
 gifts.playerState,flakes.playerItems,flakes.nextUid,flakes.playerStash,flakes.nextStashUid,flakes.playerHeroes,flakes.seenUntracked,flakes.pendingBuySocket,flakes.lastReconcileAt,shop.shops,npcs.state,campaign.state,rng.streams=a,b,c,h,i,j,k,pbs,lra,d,e,f,g
 if not ok then error(err) end
end
