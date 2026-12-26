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

 -- 2. Evacuation & Greevils invariants (Package 5 §21: constant 440 u/s drag for 1..4 Greevils)
 assert(Evac.computeDragSpeed(0) == 0 and Evac.computeDragSpeed(1) == 440 and Evac.computeDragSpeed(2) == 440 and Evac.computeDragSpeed(4) == 440,
  "Package 5 §21: Greevil drag must be constant 440 u/s regardless of count (1..4)")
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
 for s = 1, 20 do
  local ok, _, cost = NPCs.timberBuyStack(0, 99999)
  assert(ok)
  if s == 1 then assert(cost == 0, "1st Timbersaw stack must be free") end
  totalTimber = totalTimber + cost
 end
 assert(totalTimber <= 5200, "Timbersaw 20 stacks total spend must not exceed 5200g")
 assert(not string.find(NPCs.OGRE_SWAP_WARNING, "%d"), "Ogre Magi STR<->INT warning must NOT contain numeric examples!")
 local ph = NPCs.phoenixStart(0)
 assert(ph.hitsLeft == 20 and ph.burnDps == 0, "Phoenix egg must require 20 hits with zero burn DoT")

 -- 7. 3-Act Progression
 local camp = Progression.buildCampaign()
 assert(#camp.stages == 14 and camp.stages[14].encounterId == "boss_mirror_copies", "Campaign must have 14 stages ending in Mirror Copies")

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
 gifts.playerState,flakes.playerItems,shop.shops,rng.streams={},{},{},{}
 local ok,err=pcall(run)
 gifts.playerState,flakes.playerItems,flakes.nextUid,shop.shops,npcs.state,campaign.state,rng.streams=a,b,c,d,e,f,g
 if not ok then error(err) end
end
