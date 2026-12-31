-- R6 §4.1-§4.10 Economy & Component-Only Shop System.
-- 600g start -> 45,000g target across 11 pre-final fights, 40/20/40 reward split,
-- non-linear 0-3 star payouts, 3-column component shop with x3 owned-recipe weight,
-- price variance, slot locking, B+30n+10n^2 reroll, 800g Heart, and 3 special offer slots
-- preserving the strict 3% Aghanim's Scepter invariant when owning Shard.
local RNG = require("winter.rng")
local Snowflakes = require("winter.snowflakes")
local CommonGifts = require("winter.common_gifts")
local Trace = require("winter.trace")

local Economy = {}

Economy.CFG = {
 startingGold = 600,
 -- Exact 11 pre-final fight budgets: sum = 44,400 + 600 start = 45,000g target!
 fightBudgets = {
  1400, 1900, 2600, 3500, -- Act I (3 normal + Boss 1)
  3500, 4000, 4300, 5200, -- Act II (3 normal + Boss 2)
  5200, 6000, 6800,       -- Act III (3 normal before Final Mirror Boss)
 },
 starShares = { [0] = 0.00, [1] = 0.08, [2] = 0.20, [3] = 0.40 },
 completionShare = 0.40,
 killShare = 0.20,
 noDeathBonusPct = 0.15, -- R8 02_PROGRESSION.md §2.4 [У]: +15% team reward for 0 hero deaths (incl. evacuation)
 rerollBaseByAct = { [1] = 100, [2] = 250, [3] = 400 },
 heartCost = 800,
 maxHearts = 5,
 defectRemoverCost = 600,
 shardCost = 1400,
 scepterBaseCost = 4200, -- 5-10% discount => 3780..3990g
 bhDiscountCapPct = 25,  -- mirrors winter/third_cfg.lua discountCap
}

-- Component-only catalog tiered across Acts I-III with recipe groups for x3 synergy weighting.
Economy.COMPONENTS = {
 -- Act I Tier
 { id = "item_blades_of_attack", cost = 450, tier = 1, recipes = { "phase_boots", "armlet", "crystalys" } },
 { id = "item_chainmail", cost = 550, tier = 1, recipes = { "phase_boots", "blade_mail", "assault" } },
 { id = "item_gloves", cost = 450, tier = 1, recipes = { "power_treads", "armlet", "maelstrom" } },
 { id = "item_belt_of_strength", cost = 450, tier = 1, recipes = { "power_treads", "sange", "basher" } },
 { id = "item_boots_of_elves", cost = 450, tier = 1, recipes = { "power_treads", "yasha", "dragon_lance" } },
 { id = "item_robe", cost = 450, tier = 1, recipes = { "power_treads", "kaya", "witch_blade" } },
 { id = "item_broadsword", cost = 1000, tier = 1, recipes = { "blade_mail", "crystalys", "bfury" } },
 { id = "item_ogre_axe", cost = 1000, tier = 1, recipes = { "sange", "bkb", "dragon_lance" } },
 { id = "item_blade_of_alacrity", cost = 1000, tier = 1, recipes = { "yasha", "diffusal", "manta" } },
 { id = "item_staff_of_wizardry", cost = 1000, tier = 1, recipes = { "kaya", "force_staff", "eul" } },
 { id = "item_mithril_hammer", cost = 1600, tier = 1, recipes = { "bkb", "maelstrom", "desolator" } },
 -- Act II Tier
 { id = "item_javelin", cost = 900, tier = 2, recipes = { "maelstrom", "mkb", "gleipnir" } },
 { id = "item_claymore", cost = 1350, tier = 2, recipes = { "bfury", "shadow_blade", "silver_edge" } },
 { id = "item_platemail", cost = 1400, tier = 2, recipes = { "assault", "shivas_guard", "lotus_orb" } },
 { id = "item_hyperstone", cost = 2000, tier = 2, recipes = { "assault", "mjollnir", "moon_shard" } },
 { id = "item_demon_edge", cost = 2200, tier = 2, recipes = { "daedalus", "mkb", "rapier" } },
 { id = "item_mystic_staff", cost = 2800, tier = 2, recipes = { "shivas_guard", "sheepstick", "octarine" } },
 -- Act III Tier
 { id = "item_reaver", cost = 2800, tier = 3, recipes = { "heart", "satanic", "overwhelming_blink" } },
 { id = "item_eagle", cost = 2800, tier = 3, recipes = { "butterfly", "swift_blink" } },
 { id = "item_sacred_relic", cost = 3400, tier = 3, recipes = { "radiance", "nullifier", "rapier" } },
}

Economy.shops = {} -- [playerId] = { act, rerolls, freeRerollsLeft, columns = { col1, col2, col3 }, specials = { s1, s2, s3 } }

function Economy.reset()
 Economy.shops = {}
end

-- Exact R6 §4.2 Fight Reward Calculation: 40% completion / 20% kills / 40% non-linear stars.
-- R8 02_PROGRESSION.md §2.4 [У]: optional +15% team no-death bonus on actually earned base reward.
-- Zero-heart players get 0% gold.
function Economy.computeFightReward(fightIndex, stars, killRatio, heartsLeft, hasHeritage, noDeathBonus)
 local budget = Economy.CFG.fightBudgets[fightIndex] or Economy.CFG.fightBudgets[#Economy.CFG.fightBudgets]
 stars = math.max(0, math.min(3, math.floor(tonumber(stars) or 0)))
 killRatio = math.max(0, math.min(1, tonumber(killRatio) or 1))
 local completionGold = budget * Economy.CFG.completionShare
 local killGold = budget * Economy.CFG.killShare * killRatio
 local starGold = budget * (Economy.CFG.starShares[stars] or 0)
 local gross = math.floor(completionGold + killGold + starGold + 0.5)
 if (heartsLeft or 0) <= 0 then
  return 0, { gross = gross, noDeathBonus = 0, zeroHeartPenalty = true, heritageSaved = false }
 end
 local bonusGold = 0
 if noDeathBonus == true then
  bonusGold = math.floor(gross * (Economy.CFG.noDeathBonusPct or 0.15) + 0.5)
 end
 return gross + bonusGold, { gross = gross, noDeathBonus = bonusGold, total = gross + bonusGold, completion = completionGold, kills = killGold, stars = starGold }
end

-- Exact R6 §4.5 Reroll Formula: B + 30*n + 10*n^2 (B = 100/250/400).
function Economy.computeRerollCost(act, rerollIndex, freeRerollsLeft)
 if (freeRerollsLeft or 0) > 0 then return 0 end
 local B = Economy.CFG.rerollBaseByAct[tonumber(act) or act] or 100
 local n = math.max(0, math.floor(tonumber(rerollIndex) or 0))
 return B + 30 * n + 10 * n * n
end

-- R6 §4.4 Price Variance: 50% normal (1.0), 35% markup (+5..+30%), 15% discount (-5..-25%).
function Economy.rollPriceVariance(baseCost, rng, discountPct)
 rng = rng or RNG.stream("economy")
 local r = rng:float()
 local mult = 1.0
 local tag = "normal"
 if r < 0.50 then
  mult = 1.0
  tag = "normal"
 elseif r < 0.85 then
  mult = 1.0 + rng:floatRange(0.05, 0.30)
  tag = "markup"
 else
  mult = 1.0 - rng:floatRange(0.05, 0.25)
  tag = "discount"
 end
 local final = math.floor(baseCost * mult * (1 - (discountPct or 0)) + 0.5)
 return math.max(50, final), tag, mult
end

local function heroHasItemByName(hero, targetName, startSlot, endSlot)
 if not hero or (hero.IsNull and hero:IsNull()) or type(hero.GetItemInSlot) ~= "function" then return false end
 for slot = (startSlot or 0), (endSlot or 14) do
  local okIt, it = pcall(hero.GetItemInSlot, hero, slot)
  if okIt and it and (not it.IsNull or not it:IsNull()) then
   local name = nil
   if it.GetAbilityName then
    local okN, v = pcall(it.GetAbilityName, it)
    if okN and type(v) == "string" then name = v end
   elseif it.GetName then
    local okN, v = pcall(it.GetName, it)
    if okN and type(v) == "string" then name = v end
   elseif type(it.name) == "string" then
    name = it.name
   end
   if name == targetName then return true end
  end
 end
 return false
end

local function heroHasScepter(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasScepter then
  local ok, v = pcall(hero.HasScepter, hero)
  if ok and v == true then return true end
 end
 if hero.HasModifier then
  local ok1, v1 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter_consumed")
  if ok1 and v1 == true then return true end
  local ok2, v2 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter")
  if ok2 and v2 == true then return true end
 end
 -- Also scan inactive backpack/stash slots (6..14) and active slots (0..5) for unequipped Scepter.
 if heroHasItemByName(hero, "item_ultimate_scepter", 0, 14) then return true end
 return false
end

local function heroHasShard(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasModifier then
  local ok, v = pcall(hero.HasModifier, hero, "modifier_item_aghanims_shard")
  if ok and v == true then return true end
 end
 -- Also scan inactive backpack/stash slots (6..14) and active slots (0..5) for unconsumed Shard.
 if heroHasItemByName(hero, "item_aghanims_shard", 0, 14) then return true end
 return false
end

local function hasFreeInventorySlot(hero, itemName)
 if not hero or type(hero.GetItemInSlot) ~= "function" then return true end
 for slot = 0, 14 do
  local it = hero:GetItemInSlot(slot)
  if not it then return true end
  if itemName and it.IsStackable then
   local okSt, stackable = pcall(it.IsStackable, it)
   if okSt and stackable == true then
    local itName = (it.GetAbilityName and it:GetAbilityName()) or it.name
    if itName == itemName then return true end
   end
  end
 end
 return false
end

-- Exact R6 §4.7 Special Offer Probability Table with STRICT 3% Scepter Invariant!
-- Base weights: 45% snowflake / 25% passive amp / 15% defect remover / 12% shard / 3% scepter.
-- If hero owns Shard, 12% redistributes ONLY to first 3 categories (45:25:15 -> total 97%), keeping Scepter STRICTLY 3%!
-- If hero already owns Scepter (H3), Scepter is excluded and its 3% redistributes proportionally to remaining categories.
function Economy.getSpecialOfferWeights(ownsShard, ownsScepter)
 if ownsScepter then
  if not ownsShard then
   local baseSum = 45.0 + 25.0 + 15.0 + 12.0 -- 97.0
   local scale = 100.0 / baseSum
   return {
    { kind = "snowflake", weight = 45.0 * scale },
    { kind = "passive_amp", weight = 25.0 * scale },
    { kind = "defect_remover", weight = 15.0 * scale },
    { kind = "shard", weight = 12.0 * scale },
   }
  end
  local baseSum = 45.0 + 25.0 + 15.0 -- 85.0
  local scale = 100.0 / baseSum
  return {
   { kind = "snowflake", weight = 45.0 * scale },
   { kind = "passive_amp", weight = 25.0 * scale },
   { kind = "defect_remover", weight = 15.0 * scale },
  }
 end
 if not ownsShard then
  return {
   { kind = "snowflake", weight = 45.0 },
   { kind = "passive_amp", weight = 25.0 },
   { kind = "defect_remover", weight = 15.0 },
   { kind = "shard", weight = 12.0 },
   { kind = "scepter", weight = 3.0 },
  }
 end
 local baseSum = 45.0 + 25.0 + 15.0 -- 85.0
 local targetSum = 97.0 -- 100 - 3 (Scepter MUST remain strictly 3.0%!)
 return {
  { kind = "snowflake", weight = 45.0 * (targetSum / baseSum) },
  { kind = "passive_amp", weight = 25.0 * (targetSum / baseSum) },
  { kind = "defect_remover", weight = 15.0 * (targetSum / baseSum) },
  { kind = "scepter", weight = 3.0 },
 }
end

local function makePassiveAmpOffer(rng, discountPct)
 local rar = Snowflakes.rollRarity(rng)
 return {
  kind = "passive_amp",
  rarity = rar.id,
  ampPct = rar.ampPct,
  label = "Усилитель пассивки +" .. tostring(rar.ampPct) .. "%",
  price = math.max(0, math.floor(rar.price * (1 - (discountPct or 0)) + 0.5)),
  locked = false,
  purchased = false,
 }
end

local function rollSpecialSlot(heroCtx, rng, discountPct)
 local liveHero = heroCtx and heroCtx.heroEntity
 local hasLiveHero = liveHero ~= nil and (not liveHero.IsNull or not liveHero:IsNull())
 local ownsShard, ownsScepter
 if hasLiveHero and (liveHero.HasModifier or liveHero.GetItemInSlot) then
  ownsShard = heroHasShard(liveHero)
 else
  ownsShard = heroCtx and heroCtx.ownsShard == true or false
 end
 if hasLiveHero and (liveHero.HasScepter or liveHero.HasModifier or liveHero.GetItemInSlot) then
  ownsScepter = heroHasScepter(liveHero)
 else
  ownsScepter = heroCtx and heroCtx.ownsScepter == true or false
 end
 local weights = Economy.getSpecialOfferWeights(ownsShard, ownsScepter)
 local pick = rng:weightedPick(weights, function(w) return w.weight end)
 local kind = pick and pick.kind or "snowflake"
 if kind == "snowflake" then
  local pool = Snowflakes.getEligiblePool(heroCtx)
  if #pool == 0 then
   return nil
  end
  local def = rng:pick(pool)
  local rar = Snowflakes.rollRarity(rng)
  return {
   kind = "snowflake",
   flakeId = def.id,
   rarity = rar.id,
   label = def.label .. " [" .. rar.label .. "]",
   price = math.max(0, math.floor(rar.price * (1 - (discountPct or 0)) + 0.5)),
   locked = false,
   purchased = false,
  }
 elseif kind == "passive_amp" then
  return makePassiveAmpOffer(rng, discountPct)
 elseif kind == "defect_remover" then
  return {
   kind = "defect_remover",
   label = "Снятие дефекта",
   price = math.max(0, math.floor(Economy.CFG.defectRemoverCost * (1 - (discountPct or 0)) + 0.5)),
   locked = false,
   purchased = false,
  }
 elseif kind == "shard" then
  return {
   kind = "shard",
   itemName = "item_aghanims_shard",
   label = "Aghanim's Shard",
   price = math.max(0, math.floor(Economy.CFG.shardCost * (1 - (discountPct or 0)) + 0.5)),
   locked = false,
   purchased = false,
  }
 else
  -- Scepter: 5-10% special discount => 3780..3990g, then apply player discountPct consistently (H3)
  local sDisc = rng:floatRange(0.05, 0.10)
  local cost = math.floor(Economy.CFG.scepterBaseCost * (1 - sDisc) * (1 - (discountPct or 0)) + 0.5)
  return {
   kind = "scepter",
   itemName = "item_ultimate_scepter",
   label = "Aghanim's Scepter (скидка)",
   price = math.max(50, cost),
   locked = false,
   purchased = false,
  }
 end
end

local function findComponentById(itemId)
 for _, comp in ipairs(Economy.COMPONENTS) do
  if comp.id == itemId then return comp end
 end
 return nil
end

local function mergeRecipes(a, b)
 local out = {}
 if a then
  for k, v in pairs(a) do if v then out[k] = true end end
 end
 if b then
  for k, v in pairs(b) do if v then out[k] = true end end
 end
 return out
end

local function resolveDiscount(playerId, heroCtx, hero)
 local hasFavor = CommonGifts.has(playerId, "merchants_favor")
 local favorFrac = hasFavor and (CommonGifts.BY_ID.merchants_favor.shopDiscount or 0) or 0
 local bhPct = 0
 local liveHero = hero or (heroCtx and heroCtx.heroEntity)
 if heroCtx and heroCtx.bhDiscountPct ~= nil then
  bhPct = tonumber(heroCtx.bhDiscountPct) or 0
 elseif liveHero then
  local okG, gifts = pcall(require, "winter.gifts")
  if okG and gifts and type(gifts.discount) == "function" then
   local okD, val = pcall(gifts.discount, liveHero)
   if okD and type(val) == "number" then bhPct = val end
  end
 end
 bhPct = math.max(0, math.min(Economy.CFG.bhDiscountCapPct, bhPct))
 local totalFrac = math.max(0, math.min(0.90, favorFrac + (bhPct / 100)))
 return totalFrac, bhPct, hasFavor
end

local function hasOwnedRecipeOverlap(comp, ownedComponents)
 if not ownedComponents then return false end
 for _, rName in ipairs(comp.recipes or {}) do
  if ownedComponents[rName] then return true end
 end
 return false
end

local function rollComponentSlot(act, heroCtx, ownedRecipes, rng, discountPct)
 local pool = {}
 for _, comp in ipairs(Economy.COMPONENTS) do
  if comp.tier <= (act or 1) then
   local w = hasOwnedRecipeOverlap(comp, ownedRecipes) and 3.0 or 1.0 -- R6 §4.3 x3 synergy weight
   pool[#pool + 1] = { comp = comp, weight = w }
  end
 end
 local pick = rng:weightedPick(pool, function(item) return item.weight end)
 local comp = pick and pick.comp or Economy.COMPONENTS[1]
 local price, varTag = Economy.rollPriceVariance(comp.cost, rng, discountPct)
 local socket, sockTag = Snowflakes.rollComponentSocket(heroCtx, rng)
 return {
  itemId = comp.id,
  itemName = comp.id,
  baseCost = comp.cost,
  price = price,
  varianceTag = varTag,
  socket = socket,
  socketTag = sockTag,
  locked = false,
  purchased = false,
 }
end

local function copyHeroCtx(heroCtx, fallbackHero)
 local src = heroCtx or {}
 local liveHero = src.heroEntity
 if liveHero == nil then liveHero = fallbackHero end
 local hasLiveHero = liveHero ~= nil and (not liveHero.IsNull or not liveHero:IsNull())
 local ownsShard, ownsScepter
 if hasLiveHero and (liveHero.HasModifier or liveHero.GetItemInSlot) then
  ownsShard = heroHasShard(liveHero)
 else
  ownsShard = src.ownsShard == true
 end
 if hasLiveHero and (liveHero.HasScepter or liveHero.HasModifier or liveHero.GetItemInSlot) then
  ownsScepter = heroHasScepter(liveHero)
 else
  ownsScepter = src.ownsScepter == true
 end
 local copy = {
  hero = src.hero,
  ownsShard = ownsShard,
  ownsScepter = ownsScepter,
  heroEntity = liveHero,
  bhDiscountPct = src.bhDiscountPct,
 }
 if type(src.shopBonus) == "table" then
  copy.shopBonus = {}
  for k, v in pairs(src.shopBonus) do copy.shopBonus[k] = v end
 end
 if type(src.personalGifts) == "table" then
  copy.personalGifts = {}
  for k, v in pairs(src.personalGifts) do copy.personalGifts[k] = v end
 end
 if type(src.commonGifts) == "table" then
  copy.commonGifts = {}
  for k, v in pairs(src.commonGifts) do copy.commonGifts[k] = v end
 end
 return copy
end

local function sortItemUids(uids)
 table.sort(uids, function(a, b)
  local na = tonumber(tostring(a):match("^it_(%d+)$"))
  local nb = tonumber(tostring(b):match("^it_(%d+)$"))
  if na and nb then return na < nb end
  return tostring(a) < tostring(b)
 end)
end

Economy.rollSpecialSlot = rollSpecialSlot

function Economy.unlockExtraSpecialSlots(playerId, heroCtx, rng)
 local shop = Economy.shops[playerId]
 if not shop then return 0 end
 rng = rng or RNG.stream("economy")
 local ctx = heroCtx or shop.lastHeroCtx or {}
 local target = 3 + (shop.extraSpecialSlots or 0)
 local added = 0
 for s = 1, target do
  if not shop.specials[s] then
   shop.specials[s] = rollSpecialSlot(ctx, rng, shop.discountPct) or makePassiveAmpOffer(rng, shop.discountPct)
   added = added + 1
  end
 end
 return added, target
end

function Economy.generateShop(playerId, act, heroCtx, ownedRecipes, rng, hero, npcState)
 rng = rng or RNG.stream("economy")
 act = math.max(1, math.min(3, math.floor(tonumber(act) or 1)))
 local prevShop = Economy.shops[playerId]
 local mergedRecipes = mergeRecipes(prevShop and prevShop.ownedRecipes, ownedRecipes)
 local discount, bhPct, hasFavor = resolveDiscount(playerId, heroCtx, hero)

 local bonusFreeRerolls = 0
 local bonusExtraSpecials = 0
 if heroCtx and type(heroCtx.shopBonus) == "table" then
  bonusFreeRerolls = bonusFreeRerolls + math.max(0, math.floor(tonumber(heroCtx.shopBonus.freeRerolls) or 0))
  bonusExtraSpecials = bonusExtraSpecials + math.max(0, math.floor(tonumber(heroCtx.shopBonus.extraSpecialSlots) or 0))
 end
 local oracleSt = nil
 if type(npcState) == "table" then
  if npcState.oracle and npcState.oracle[playerId] then
   oracleSt = npcState.oracle[playerId]
  elseif npcState.pendingFreeRerolls ~= nil or npcState.pendingExtraSpecialSlots ~= nil then
   oracleSt = npcState
  end
 else
  local okN, npcsMod = pcall(require, "winter.npcs")
  if okN and npcsMod and npcsMod.state and npcsMod.state.oracle then
   oracleSt = npcsMod.state.oracle[playerId]
  end
 end
 if oracleSt then
  if (oracleSt.pendingFreeRerolls or 0) > 0 then
   bonusFreeRerolls = bonusFreeRerolls + math.floor(oracleSt.pendingFreeRerolls)
   oracleSt.pendingFreeRerolls = 0
  end
  if (oracleSt.pendingExtraSpecialSlots or 0) > 0 then
   bonusExtraSpecials = bonusExtraSpecials + math.floor(oracleSt.pendingExtraSpecialSlots)
   oracleSt.pendingExtraSpecialSlots = 0
  end
 end

 local savedCtx = copyHeroCtx(heroCtx, hero)
 local shop = {
  playerId = playerId,
  act = act,
  rerolls = 0,
  freeRerollsLeft = (hasFavor and CommonGifts.BY_ID.merchants_favor.freeRerolls or 0) + bonusFreeRerolls,
  discountPct = discount,
  bhDiscountPct = bhPct,
  hasFavor = hasFavor == true,
  extraSpecialSlots = bonusExtraSpecials,
  lastHeroCtx = savedCtx,
  ownedRecipes = mergedRecipes,
  purchasedSnowflakes = {},
  columns = {},
  specials = {},
 }
 for c = 1, 3 do
  shop.columns[c] = rollComponentSlot(act, savedCtx, mergedRecipes, rng, discount)
 end
 local specialCount = 3 + shop.extraSpecialSlots
 for s = 1, specialCount do
  shop.specials[s] = rollSpecialSlot(savedCtx, rng, discount) or makePassiveAmpOffer(rng, discount)
 end
 Economy.shops[playerId] = shop
 Trace.log("economy", 2, "SHOP_GEN", "player=" .. tostring(playerId), "act=" .. act, "bhDisc=" .. tostring(bhPct), "extraSpec=" .. tostring(bonusExtraSpecials), "bonusRerolls=" .. tostring(bonusFreeRerolls))
 return shop
end

function Economy.toggleLock(playerId, section, idx)
 local shop = Economy.shops[playerId]
 if not shop then return false end
 local list = (section == "specials") and shop.specials or shop.columns
 local slot = list and list[idx]
 if not slot then return false end
 slot.locked = not slot.locked
 return slot.locked
end

function Economy.rerollShop(playerId, goldAvailable, heroCtx, ownedRecipes, rng, hero)
 local shop = Economy.shops[playerId]
 if not shop then return nil, "no_shop" end
 local cost = Economy.computeRerollCost(shop.act, shop.rerolls, shop.freeRerollsLeft)
 local gold = math.floor(tonumber(goldAvailable) or 0)
 if gold < cost then return nil, "not_enough_gold", cost end
 rng = rng or RNG.stream("economy")
 local effCtx = shop.lastHeroCtx or {}
 if heroCtx then
  local saved = copyHeroCtx(heroCtx, hero)
  shop.lastHeroCtx = saved
  effCtx = saved
 elseif shop.lastHeroCtx then
  local refreshed = copyHeroCtx(shop.lastHeroCtx, hero)
  shop.lastHeroCtx = refreshed
  effCtx = refreshed
 end
 if shop.freeRerollsLeft > 0 then
  shop.freeRerollsLeft = shop.freeRerollsLeft - 1
 else
  shop.rerolls = shop.rerolls + 1
 end
 if (effCtx and effCtx.bhDiscountPct ~= nil) or hero or (effCtx and effCtx.heroEntity) then
  shop.discountPct, shop.bhDiscountPct, shop.hasFavor = resolveDiscount(playerId, effCtx, hero)
 end
 shop.ownedRecipes = mergeRecipes(shop.ownedRecipes, ownedRecipes)
 for c = 1, 3 do
  if not shop.columns[c] or not shop.columns[c].locked then
   shop.columns[c] = rollComponentSlot(shop.act, effCtx, shop.ownedRecipes, rng, shop.discountPct)
  end
 end
 local specialCount = 3 + (shop.extraSpecialSlots or 0)
 for s = 1, specialCount do
  if not shop.specials[s] or not shop.specials[s].locked then
   shop.specials[s] = rollSpecialSlot(effCtx, rng, shop.discountPct) or makePassiveAmpOffer(rng, shop.discountPct)
  end
 end
 Trace.log("economy", 2, "SHOP_REROLL", "player=" .. tostring(playerId), "cost=" .. cost)
 return shop, nil, cost
end

local VALID_SPECIAL_KINDS = {
 snowflake = true,
 passive_amp = true,
 defect_remover = true,
 shard = true,
 scepter = true,
}

function Economy.purchaseHeart(pid, hero, runState, RunMod)
 if not hero or (hero.IsNull and hero:IsNull()) then
  return false, "no_hero"
 end
 if hero.GetPlayerOwnerID then
  local ownerId = hero:GetPlayerOwnerID()
  if ownerId ~= pid then
   return false, "wrong_hero_owner"
  end
 end
 if not runState or not RunMod or type(RunMod.hearts) ~= "function" or type(RunMod.addHeart) ~= "function" then
  return false, "no_run_state"
 end
 local maxHearts = (RunMod and RunMod.config and RunMod.config.maxHearts) or Economy.CFG.maxHearts or 5
 local curHearts = RunMod.hearts(runState, pid)
 if curHearts >= maxHearts then
  return false, "max_hearts"
 end
 local cost = math.max(0, math.floor(tonumber(Economy.CFG.heartCost) or 800))
 local gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0)
 if gold < cost then
  return false, "not_enough_gold"
 end
 if cost > 0 then
  local spendReason = rawget(_G, "DOTA_ModifyGold_PurchaseItem") or rawget(_G, "DOTA_ModifyGold_Unspecified") or 0
  if hero.SpendGold then
   hero:SpendGold(cost, spendReason)
  elseif hero.ModifyGold then
   hero:ModifyGold(-cost, false, spendReason)
  else
   return false, "cannot_spend_gold"
  end
 end
 local newHearts = RunMod.addHeart(runState, pid, 1)
 Trace.log("economy", 1, "BUY_HEART", "player=" .. tostring(pid), "cost=" .. tostring(cost), "hearts=" .. tostring(newHearts))
 return true, { hearts = newHearts, cost = cost }
end

function Economy.purchaseShopSlot(pid, arg2, arg3, arg4, arg5, arg6, arg7)
 -- Preserves legacy (pid, slotIndex, hero, section[, opts]) AND also accepts
 -- (pid, section, slotIndex, hero, snowMod, targetItemUid, targetSocketIdx).
 local slotIndex, hero, section, snowMod, targetItemUid, targetSocketIdx
 if type(arg2) == "string" then
  section = arg2
  slotIndex = tonumber(arg3)
  hero = arg4
  snowMod = arg5 or Snowflakes
  targetItemUid = arg6
  targetSocketIdx = arg7
 else
  slotIndex = tonumber(arg2)
  hero = arg3
  section = arg4
  local opts = (type(arg5) == "table") and arg5 or nil
  if opts and opts.playerItems == nil and opts.registerItem == nil then
   snowMod = opts.snowMod or Snowflakes
   targetItemUid = opts.targetItemUid
   targetSocketIdx = opts.targetSocketIdx
  else
   snowMod = opts or Snowflakes
   targetItemUid = arg6
   targetSocketIdx = arg7
  end
 end
 if section ~= nil and section ~= "columns" and section ~= "specials" then
  return { ok = false, reason = "invalid_section" }
 end
 local shop = Economy.shops[pid]
 if not shop then return { ok = false, reason = "no_shop" } end
 local list = (section == "specials") and shop.specials or shop.columns
 local offer = slotIndex and list and list[slotIndex]
 if not offer then return { ok = false, reason = "invalid_slot" } end
 if offer.purchased then return { ok = false, reason = "already_purchased" } end
 if not hero or (hero.IsNull and hero:IsNull()) then return { ok = false, reason = "no_hero" } end
 if hero.GetPlayerOwnerID then
  local ownerId = hero:GetPlayerOwnerID()
  if ownerId ~= pid then
   return { ok = false, reason = "wrong_hero_owner" }
  end
 end

 local itemName = offer.itemName or offer.itemId
 if section == "specials" then
  if not offer.kind or not VALID_SPECIAL_KINDS[offer.kind] then
   return { ok = false, reason = "unknown_offer_kind" }
  end
  if (offer.kind == "shard" or offer.kind == "scepter") and not itemName then
   return { ok = false, reason = "unknown_offer_kind" }
  end
  if offer.kind == "snowflake" and not offer.flakeId then
   return { ok = false, reason = "invalid_snowflake" }
  end
 elseif not itemName then
  return { ok = false, reason = "unknown_offer_kind" }
 end

 -- Pre-spend capability & target validation (Opus M1 + M3)
 local targetFlakeItem = nil
 local resolvedSocketIdx = nil
 if itemName then
  if type(hero.AddItemByName) ~= "function" then
   return { ok = false, reason = "cannot_grant_item" }
  end
  if section ~= "specials" and (not snowMod or type(snowMod.registerItem) ~= "function") then
   return { ok = false, reason = "missing_effect_handler" }
  end
  if section == "specials" and offer.kind == "scepter" and heroHasScepter(hero) then
   return { ok = false, reason = "already_has_scepter" }
  end
  if section == "specials" and offer.kind == "shard" and heroHasShard(hero) then
   return { ok = false, reason = "already_has_shard" }
  end
  -- H2: pre-check inventory/backpack/stash slots (0..14) BEFORE deducting gold.
  if not hasFreeInventorySlot(hero, itemName) then
   return { ok = false, reason = "inventory_full" }
  end
 elseif offer.kind == "passive_amp" or offer.kind == "defect_remover" then
  if offer.kind == "defect_remover" and (not snowMod or type(snowMod.removeDefect) ~= "function") then
   return { ok = false, reason = "missing_effect_handler" }
  end
  if offer.kind == "passive_amp" and (not snowMod or type(snowMod.applyPassiveAmplifier) ~= "function") then
   return { ok = false, reason = "missing_effect_handler" }
  end
  local pItems = snowMod and snowMod.playerItems and snowMod.playerItems[pid] or {}
  local reqSocketIdx = (targetSocketIdx ~= nil) and tonumber(targetSocketIdx) or nil
  if targetItemUid ~= nil then
   local rec = pItems[targetItemUid]
   if not rec then
    return { ok = false, reason = "invalid_target_item" }
   end
   if offer.kind == "defect_remover" then
    if rec.sockets then
     if reqSocketIdx ~= nil then
      if rec.sockets[reqSocketIdx] and rec.sockets[reqSocketIdx].defect ~= nil then
       targetFlakeItem = rec
       resolvedSocketIdx = reqSocketIdx
      end
     else
      for sIdx, sock in ipairs(rec.sockets) do
       if sock and sock.defect ~= nil then
        targetFlakeItem = rec
        resolvedSocketIdx = sIdx
        break
       end
      end
     end
    end
   else
    if rec.sockets and #rec.sockets > 0 then
     targetFlakeItem = rec
    end
   end
  else
   local uids = {}
   for uid in pairs(pItems) do uids[#uids + 1] = uid end
   sortItemUids(uids)
   for _, uid in ipairs(uids) do
    local rec = pItems[uid]
    if offer.kind == "defect_remover" then
     if rec and rec.sockets then
      if reqSocketIdx ~= nil then
       if rec.sockets[reqSocketIdx] and rec.sockets[reqSocketIdx].defect ~= nil then
        targetFlakeItem = rec
        resolvedSocketIdx = reqSocketIdx
        break
       end
      else
       for sIdx, sock in ipairs(rec.sockets) do
        if sock and sock.defect ~= nil then
         targetFlakeItem = rec
         resolvedSocketIdx = sIdx
         break
        end
       end
      end
     end
     if targetFlakeItem then break end
    else
     if rec and rec.sockets and #rec.sockets > 0 and (not targetFlakeItem or (rec.passiveAmpPct or 0) < (targetFlakeItem.passiveAmpPct or 0)) then
      targetFlakeItem = rec
     end
    end
   end
  end
  if not targetFlakeItem then
   return { ok = false, reason = (offer.kind == "defect_remover") and "no_defect_to_remove" or "no_eligible_item" }
  end
 end

 local price = math.max(0, math.floor(tonumber(offer.price) or 0))
 local gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0)
 if gold < price then
  return { ok = false, reason = "not_enough_gold", price = price, gold = gold }
 end

 local spendReason = rawget(_G, "DOTA_ModifyGold_PurchaseItem") or rawget(_G, "DOTA_ModifyGold_Unspecified") or 0
 local spentVia = nil
 if price <= 0 then
  spentVia = "free"
 elseif hero.SpendGold then
  hero:SpendGold(price, spendReason)
  spentVia = "spend"
 elseif hero.ModifyGold then
  hero:ModifyGold(-price, false, spendReason)
  spentVia = "modify"
 else
  return { ok = false, reason = "cannot_spend_gold" }
 end

 local function refundGold()
  if price > 0 and hero.ModifyGold then
   pcall(hero.ModifyGold, hero, price, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
  end
 end

 local grantedItem = nil
 local flakeRec = nil
 local stashEntry = nil
 local function scanLiveEntSlots()
  local liveEnts = {}
  if type(hero.GetItemInSlot) ~= "function" then return liveEnts end
  for slot = 0, 14 do
   local it = hero:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    local ei = nil
    if it.entindex then
     local okE, val = pcall(it.entindex, it)
     if okE and type(val) == "number" then ei = val end
    elseif it.GetEntityIndex then
     local okE, val = pcall(it.GetEntityIndex, it)
     if okE and type(val) == "number" then ei = val end
    end
    if ei ~= nil then liveEnts[ei] = slot end
   end
  end
  return liveEnts
 end

 local preLiveTrackedUids = {}
 if itemName and section ~= "specials" and type(hero.GetItemInSlot) == "function" and snowMod and type(snowMod.playerItems) == "table" then
  local pInv = snowMod.playerItems[pid]
  if pInv then
   local preEnts = scanLiveEntSlots()
   for uid, rec in pairs(pInv) do
    if rec and rec.entindex ~= nil and preEnts[rec.entindex] ~= nil then
     preLiveTrackedUids[uid] = rec.entindex
    end
   end
  end
 end

 local pendingBuy = nil
 local function clearPendingBuy()
  if pendingBuy and snowMod and type(snowMod.pendingBuySocket) == "table" and snowMod.pendingBuySocket[pid] == pendingBuy then
   snowMod.pendingBuySocket[pid] = nil
  end
 end

 local okCall, applyOk, applyInfo = pcall(function()
  if itemName then
   if section ~= "specials" and snowMod and type(snowMod) == "table" then
    snowMod.pendingBuySocket = snowMod.pendingBuySocket or {}
    local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
    pendingBuy = {
     itemName = itemName,
     socket = offer.socket,
     at = now,
     consumed = false,
     crafted = nil,
     stashed = false,
     stashEntry = nil,
    }
    snowMod.pendingBuySocket[pid] = pendingBuy
   end
   grantedItem = hero:AddItemByName(itemName)
   clearPendingBuy()
   if not grantedItem then
    return false, "inventory_full"
   end
   -- Opus M3 + C1: register bought components with live entindex (even with empty socket so stashed snowflakes can be socketed later),
   -- NEVER register consumable shard/scepter or specials as socketable items.
   if section ~= "specials" then
    if pendingBuy and pendingBuy.consumed then
     if pendingBuy.crafted then
      flakeRec = pendingBuy.crafted
     elseif pendingBuy.stashed then
      stashEntry = pendingBuy.stashEntry
      flakeRec = nil
     end
    else
     local entIdx = nil
     local grantedName = itemName
     if type(grantedItem) == "table" or type(grantedItem) == "userdata" then
      if grantedItem.entindex then
       local okE, val = pcall(grantedItem.entindex, grantedItem)
       if okE and type(val) == "number" then entIdx = val end
      elseif grantedItem.GetEntityIndex then
       local okE, val = pcall(grantedItem.GetEntityIndex, grantedItem)
       if okE and type(val) == "number" then entIdx = val end
      end
      if grantedItem.GetAbilityName then
       local okN, val = pcall(grantedItem.GetAbilityName, grantedItem)
       if okN and type(val) == "string" and val ~= "" then grantedName = val end
      end
     end
     if grantedName ~= itemName and type(hero.GetItemInSlot) == "function" and type(snowMod.reconcileInventory) == "function" then
      local postEnts = scanLiveEntSlots()
      local tempRec = snowMod.registerItem(pid, itemName, offer.socket, { entindex = -1, maxSockets = 1 })
      if not tempRec then
       if hero.RemoveItem then pcall(hero.RemoveItem, hero, grantedItem) end
       grantedItem = nil
       return false, "register_item_failed"
      end
      local vanishedUids = {}
      for uid, ei in pairs(preLiveTrackedUids) do
       if postEnts[ei] == nil then
        vanishedUids[#vanishedUids + 1] = uid
       end
      end
      sortItemUids(vanishedUids)
      local onlyUids = { tempRec.uid }
      for _, uid in ipairs(vanishedUids) do
       onlyUids[#onlyUids + 1] = uid
      end
      local recRes = snowMod.reconcileInventory(pid, hero, {
       itemName = grantedName,
       allowCombine = true,
       onlyUids = onlyUids,
      })
      if recRes and recRes.crafted then
       flakeRec = recRes.crafted
      else
       if snowMod.playerItems and snowMod.playerItems[pid] and snowMod.playerItems[pid][tempRec.uid] ~= nil then
        snowMod.playerItems[pid][tempRec.uid] = nil
       end
       local nonSocketable = snowMod.isNonSocketableItem and snowMod.isNonSocketableItem(grantedName)
       if entIdx == nil and not nonSocketable then
        flakeRec = snowMod.registerItem(pid, grantedName, offer.socket, { entindex = nil, maxSockets = 1 })
       else
        if offer.socket and offer.socket.kind == "snowflake" and type(snowMod.addToStash) == "function" then
         local okSt, stRec = pcall(snowMod.addToStash, pid, offer.socket)
         if okSt and stRec then
          stashEntry = (type(stRec) == "table") and stRec or offer.socket
         end
         flakeRec = nil
        elseif offer.socket and offer.socket.kind == "negative" then
         -- Preserve standalone negative on fallback combine (never silently cleanse!).
         flakeRec = snowMod.registerItem(pid, grantedName, offer.socket, { entindex = nonSocketable and nil or entIdx, maxSockets = 1 })
         if not flakeRec then
          if hero.RemoveItem then pcall(hero.RemoveItem, hero, grantedItem) end
          grantedItem = nil
          return false, "register_item_failed"
         end
        else
         flakeRec = nil
        end
       end
      end
     else
      local grantedSlot = nil
      if entIdx ~= nil then
       grantedSlot = scanLiveEntSlots()[entIdx]
      end
      flakeRec = snowMod.registerItem(pid, itemName, offer.socket, { entindex = entIdx, slot = grantedSlot, maxSockets = 1 })
      if not flakeRec then
       if hero.RemoveItem then pcall(hero.RemoveItem, hero, grantedItem) end
       grantedItem = nil
       return false, "register_item_failed"
      end
     end
    end
   end
   local comp = findComponentById(itemName)
   if comp and comp.recipes then
    shop.ownedRecipes = shop.ownedRecipes or {}
    for _, rName in ipairs(comp.recipes) do
     shop.ownedRecipes[rName] = true
    end
   end
   if flakeRec then
    -- hero stat refresh runs after commit so refresh error cannot refund an applied item
   end
   return true, nil
  elseif offer.kind == "passive_amp" and targetFlakeItem then
   local okAmp = snowMod.applyPassiveAmplifier(pid, targetFlakeItem.uid, offer.rarity)
   if okAmp == false then
    return false, "apply_amp_failed"
   end
   flakeRec = targetFlakeItem
   return true, nil
  elseif offer.kind == "defect_remover" and targetFlakeItem and resolvedSocketIdx then
   local okRem = snowMod.removeDefect(pid, targetFlakeItem.uid, resolvedSocketIdx)
   if not okRem then
    return false, "remove_defect_failed"
   end
   flakeRec = targetFlakeItem
   return true, nil
  elseif offer.kind == "snowflake" and offer.flakeId then
   local entry = {
    flakeId = offer.flakeId,
    rarity = offer.rarity,
    label = offer.label,
    price = price,
   }
   if snowMod and type(snowMod.addToStash) == "function" then
    local built = entry
    if type(snowMod.createInstance) == "function" then
     local inst = snowMod.createInstance(offer.flakeId, offer.rarity, nil)
     if inst then
      inst.price = price
      built = inst
     end
    end
    local okAdd = snowMod.addToStash(pid, built)
    if okAdd == false or okAdd == nil then
     return false, "stash_add_failed"
    end
    stashEntry = (type(okAdd) == "table") and okAdd or built
   else
    stashEntry = entry
   end
   shop.purchasedSnowflakes = shop.purchasedSnowflakes or {}
   shop.purchasedSnowflakes[#shop.purchasedSnowflakes + 1] = entry
   return true, nil
  end
  return false, "unknown_offer_kind"
 end)

 clearPendingBuy()
 local function rollbackPendingBuy()
  if not (pendingBuy and pendingBuy.consumed and snowMod) then return end
  if pendingBuy.crafted and pendingBuy.crafted.uid and snowMod.playerItems and snowMod.playerItems[pid] then
   if pendingBuy.inheritedExisting then
    -- Preserve pre-existing components/snowflakes on inherited crafted item; undo ONLY the appended pending socket.
    local rec = snowMod.playerItems[pid][pendingBuy.crafted.uid] or pendingBuy.crafted
    if rec and type(rec.sockets) == "table" and pendingBuy.prevSocketCount ~= nil then
     while #rec.sockets > pendingBuy.prevSocketCount do
      table.remove(rec.sockets)
     end
    end
    if rec and pendingBuy.prevMaxSockets ~= nil then
     rec.maxSockets = pendingBuy.prevMaxSockets
    end
   else
    snowMod.playerItems[pid][pendingBuy.crafted.uid] = nil
   end
   if type(snowMod.applyToHero) == "function" then
    pcall(snowMod.applyToHero, pid, hero)
   end
  end
  if pendingBuy.stashEntry and snowMod.playerStash and type(snowMod.playerStash[pid]) == "table" then
   local stList = snowMod.playerStash[pid]
   for i = #stList, 1, -1 do
    local e = stList[i]
    if e == pendingBuy.stashEntry or (pendingBuy.stashEntry.stashUid and e and e.stashUid == pendingBuy.stashEntry.stashUid) then
     table.remove(stList, i)
    end
   end
  end
 end
 if not okCall then
  rollbackPendingBuy()
  if grantedItem and not (pendingBuy and pendingBuy.inheritedExisting) and hero.RemoveItem then pcall(hero.RemoveItem, hero, grantedItem) end
  refundGold()
  return { ok = false, reason = "apply_error", error = tostring(applyOk) }
 end
 if applyOk ~= true then
  rollbackPendingBuy()
  refundGold()
  return { ok = false, reason = tostring(applyInfo or "apply_failed") }
 end

 offer.purchased = true
 if flakeRec and snowMod and type(snowMod.applyToHero) == "function" then
  local okSync, syncErr = pcall(snowMod.applyToHero, pid, hero)
  if not okSync then
   Trace.log("economy", 1, "SNOW_APPLY_ERR", "player=" .. tostring(pid), tostring(syncErr))
  end
 end
 Trace.log("economy", 1, "SHOP_PURCHASE", "player=" .. tostring(pid), "slot=" .. tostring(slotIndex), "item=" .. tostring(itemName or offer.kind), "price=" .. tostring(price), "via=" .. tostring(spentVia))
 return { ok = true, offer = offer, item = grantedItem, snowflakeItem = flakeRec, stashEntry = stashEntry, price = price }
end

local UNSELLABLE_ITEMS = {
 item_wc_yaykin_egg = true,
 item_wc_yaykin_egg_slot = true,
}

-- Server-authoritative 50% refund item sale with anti-dupe and Yaykin egg protection.
function Economy.sellItem(playerId, itemUid, hero, snowMod)
 if playerId == nil or type(itemUid) ~= "string" or itemUid == "" then
  return { ok = false, reason = "invalid_item" }
 end
 if not hero or (hero.IsNull and hero:IsNull()) then
  return { ok = false, reason = "no_hero" }
 end
 if hero.GetPlayerOwnerID then
  local okOwner, ownerId = pcall(hero.GetPlayerOwnerID, hero)
  if not okOwner or ownerId ~= playerId then
   return { ok = false, reason = "wrong_hero_owner" }
  end
 end
 snowMod = snowMod or Snowflakes
 local inv = snowMod and snowMod.playerItems and snowMod.playerItems[playerId]
 local rec = inv and inv[itemUid] or nil
 if not rec then
  return { ok = false, reason = "item_not_found" }
 end
 if rec._wcSold then
  return { ok = false, reason = "already_sold" }
 end
 if rec.missingSince ~= nil then
  return { ok = false, reason = "item_not_in_inventory" }
 end
 local itemName = tostring(rec.itemName or "")
 if UNSELLABLE_ITEMS[itemName] then
  return { ok = false, reason = "unsellable_item" }
 end

 -- Locate live inventory handle if present (verify not Yaykin egg)
 local liveItem = nil
 if type(hero.GetItemInSlot) == "function" then
  for slot = 0, 14 do
   local it = hero:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    local ei = nil
    if it.entindex then
     local okE, v = pcall(it.entindex, it)
     if okE and type(v) == "number" then ei = v end
    elseif it.GetEntityIndex then
     local okE, v = pcall(it.GetEntityIndex, it)
     if okE and type(v) == "number" then ei = v end
    end
    local nm = (it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
    if rec.entindex ~= nil and ei == rec.entindex then
     if nm and UNSELLABLE_ITEMS[nm] then
      return { ok = false, reason = "unsellable_item" }
     end
     liveItem = it
     break
    elseif rec.entindex == nil and liveItem == nil and nm == itemName then
     liveItem = it
    end
   end
  end
 end

 local comp = findComponentById(itemName)
 local baseCost = tonumber(rec.baseCost) or (comp and comp.cost) or tonumber(rec.price) or 0
 if baseCost <= 0 and liveItem and liveItem.GetCost then
  local okC, cVal = pcall(liveItem.GetCost, liveItem)
  if okC and tonumber(cVal) and tonumber(cVal) > 0 then baseCost = tonumber(cVal) end
 end
 local refund = math.max(0, math.floor(baseCost * 0.5 + 0.5))

 if rec.entindex ~= nil then
  if not liveItem then
   return { ok = false, reason = "item_not_in_inventory" }
  end
  if not hero.RemoveItem then
   return { ok = false, reason = "remove_item_failed" }
  end
 end
 if liveItem then
  if hero.RemoveItem then
   local okRem, remRes = pcall(hero.RemoveItem, hero, liveItem)
   if not okRem or remRes == false then
    return { ok = false, reason = "remove_item_failed" }
   end
  elseif UTIL_Remove then
   local okRem = pcall(UTIL_Remove, liveItem)
   if not okRem then
    return { ok = false, reason = "remove_item_failed" }
   end
  end
 end

 -- Mark & remove tracking state ONLY after physical item removal succeeded.
 -- Explicitly purge immediately (bypassing Snowflakes.DROP_GRACE_SEC).
 rec._wcSold = true
 if snowMod and type(snowMod.removeItem) == "function" then
  snowMod.removeItem(playerId, itemUid, { skipRefresh = true })
 else
  inv[itemUid] = nil
 end

 if refund > 0 and hero.ModifyGold then
  pcall(hero.ModifyGold, hero, refund, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
 end
 if snowMod and type(snowMod.applyToHero) == "function" then
  pcall(snowMod.applyToHero, playerId, hero)
 end
 Trace.log("economy", 1, "SHOP_SELL", "player=" .. tostring(playerId), "uid=" .. itemUid, "item=" .. itemName, "refund=" .. tostring(refund))
 return { ok = true, itemUid = itemUid, itemName = itemName, refund = refund }
end

return Economy
