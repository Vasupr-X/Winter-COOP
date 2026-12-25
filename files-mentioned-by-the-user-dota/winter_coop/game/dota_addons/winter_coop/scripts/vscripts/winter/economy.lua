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
-- Zero-heart players get 0% gold.
function Economy.computeFightReward(fightIndex, stars, killRatio, heartsLeft, hasHeritage)
 local budget = Economy.CFG.fightBudgets[fightIndex] or Economy.CFG.fightBudgets[#Economy.CFG.fightBudgets]
 stars = math.max(0, math.min(3, math.floor(tonumber(stars) or 0)))
 killRatio = math.max(0, math.min(1, tonumber(killRatio) or 1))
 local completionGold = budget * Economy.CFG.completionShare
 local killGold = budget * Economy.CFG.killShare * killRatio
 local starGold = budget * (Economy.CFG.starShares[stars] or 0)
 local gross = math.floor(completionGold + killGold + starGold + 0.5)
 if (heartsLeft or 0) <= 0 then
  return 0, { gross = gross, zeroHeartPenalty = true, heritageSaved = false }
 end
 return gross, { gross = gross, completion = completionGold, kills = killGold, stars = starGold }
end

-- Exact R6 §4.5 Reroll Formula: B + 30*n + 10*n^2 (B = 100/250/400).
function Economy.computeRerollCost(act, rerollIndex, freeRerollsLeft)
 if (freeRerollsLeft or 0) > 0 then return 0 end
 local B = Economy.CFG.rerollBaseByAct[act] or 100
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

-- Exact R6 §4.7 Special Offer Probability Table with STRICT 3% Scepter Invariant!
-- Base weights: 45% snowflake / 25% passive amp / 15% defect remover / 12% shard / 3% scepter.
-- If hero owns Shard, 12% redistributes ONLY to first 3 categories (45:25:15 -> total 97%), keeping Scepter STRICTLY 3%!
function Economy.getSpecialOfferWeights(ownsShard)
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

local function rollSpecialSlot(heroCtx, rng, discountPct)
 local weights = Economy.getSpecialOfferWeights(heroCtx and heroCtx.ownsShard == true)
 local pick = rng:weightedPick(weights, function(w) return w.weight end)
 local kind = pick and pick.kind or "snowflake"
 if kind == "snowflake" then
  local pool = Snowflakes.getEligiblePool(heroCtx)
  local def = (#pool > 0) and rng:pick(pool) or Snowflakes.Data.PERSONAL[1]
  local rar = Snowflakes.rollRarity(rng)
  return {
   kind = "snowflake",
   flakeId = def.id,
   rarity = rar.id,
   label = def.label .. " [" .. rar.label .. "]",
   price = math.floor(rar.price * (1 - (discountPct or 0)) + 0.5),
   locked = false,
   purchased = false,
  }
 elseif kind == "passive_amp" then
  local rar = Snowflakes.rollRarity(rng)
  return {
   kind = "passive_amp",
   rarity = rar.id,
   ampPct = rar.ampPct,
   label = "Усилитель пассивки +" .. tostring(rar.ampPct) .. "%",
   price = math.floor(rar.price * (1 - (discountPct or 0)) + 0.5),
   locked = false,
   purchased = false,
  }
 elseif kind == "defect_remover" then
  return {
   kind = "defect_remover",
   label = "Снятие дефекта",
   price = math.floor(Economy.CFG.defectRemoverCost * (1 - (discountPct or 0)) + 0.5),
   locked = false,
   purchased = false,
  }
 elseif kind == "shard" then
  return {
   kind = "shard",
   itemName = "item_aghanims_shard",
   label = "Aghanim's Shard",
   price = math.floor(Economy.CFG.shardCost * (1 - (discountPct or 0)) + 0.5),
   locked = false,
   purchased = false,
  }
 else
  -- Scepter: 5-10% discount => 3780..3990g
  local sDisc = rng:floatRange(0.05, 0.10)
  local cost = math.floor(Economy.CFG.scepterBaseCost * (1 - sDisc) + 0.5)
  return {
   kind = "scepter",
   itemName = "item_ultimate_scepter",
   label = "Aghanim's Scepter (скидка)",
   price = cost,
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

function Economy.generateShop(playerId, act, heroCtx, ownedRecipes, rng, hero)
 rng = rng or RNG.stream("economy")
 act = math.max(1, math.min(3, math.floor(tonumber(act) or 1)))
 local prevShop = Economy.shops[playerId]
 local mergedRecipes = mergeRecipes(prevShop and prevShop.ownedRecipes, ownedRecipes)
 local discount, bhPct, hasFavor = resolveDiscount(playerId, heroCtx, hero)
 local shop = {
  playerId = playerId,
  act = act,
  rerolls = 0,
  freeRerollsLeft = hasFavor and CommonGifts.BY_ID.merchants_favor.freeRerolls or 0,
  discountPct = discount,
  bhDiscountPct = bhPct,
  extraSpecialSlots = 0,
  ownedRecipes = mergedRecipes,
  purchasedSnowflakes = {},
  columns = {},
  specials = {},
 }
 for c = 1, 3 do
  shop.columns[c] = rollComponentSlot(act, heroCtx, mergedRecipes, rng, discount)
 end
 for s = 1, 3 do
  shop.specials[s] = rollSpecialSlot(heroCtx, rng, discount)
 end
 Economy.shops[playerId] = shop
 Trace.log("economy", 2, "SHOP_GEN", "player=" .. tostring(playerId), "act=" .. act, "bhDisc=" .. tostring(bhPct))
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
 if (goldAvailable or 0) < cost then return nil, "not_enough_gold", cost end
 rng = rng or RNG.stream("economy")
 if shop.freeRerollsLeft > 0 then
  shop.freeRerollsLeft = shop.freeRerollsLeft - 1
 else
  shop.rerolls = shop.rerolls + 1
 end
 if (heroCtx and heroCtx.bhDiscountPct ~= nil) or hero or (heroCtx and heroCtx.heroEntity) then
  shop.discountPct, shop.bhDiscountPct = resolveDiscount(playerId, heroCtx, hero)
 end
 shop.ownedRecipes = mergeRecipes(shop.ownedRecipes, ownedRecipes)
 for c = 1, 3 do
  if not shop.columns[c] or not shop.columns[c].locked then
   shop.columns[c] = rollComponentSlot(shop.act, heroCtx, shop.ownedRecipes, rng, shop.discountPct)
  end
 end
 local specialCount = 3 + (shop.extraSpecialSlots or 0)
 for s = 1, specialCount do
  if not shop.specials[s] or not shop.specials[s].locked then
   shop.specials[s] = rollSpecialSlot(heroCtx, rng, shop.discountPct)
  end
 end
 Trace.log("economy", 2, "SHOP_REROLL", "player=" .. tostring(playerId), "cost=" .. cost)
 return shop, nil, cost
end

function Economy.purchaseShopSlot(pid, slotIndex, hero, section)
 local shop = Economy.shops[pid]
 if not shop then return { ok = false, reason = "no_shop" } end
 local list = (section == "specials") and shop.specials or shop.columns
 local offer = list and list[slotIndex]
 if not offer then return { ok = false, reason = "invalid_slot" } end
 if offer.purchased then return { ok = false, reason = "already_purchased" } end
 if not hero or (hero.IsNull and hero:IsNull()) then return { ok = false, reason = "no_hero" } end
 local price = math.max(0, math.floor(tonumber(offer.price) or 0))
 local gold = hero.GetGold and hero:GetGold() or 0
 if gold < price then
  return { ok = false, reason = "not_enough_gold", price = price, gold = gold }
 end
 local itemName = offer.itemName or offer.itemId
 local targetFlakeItem = nil
 local targetSocketIdx = nil
 if not itemName and (offer.kind == "passive_amp" or offer.kind == "defect_remover") then
  local pItems = Snowflakes.playerItems and Snowflakes.playerItems[pid] or {}
  local uids = {}
  for uid in pairs(pItems) do uids[#uids + 1] = uid end
  table.sort(uids)
  for _, uid in ipairs(uids) do
   local rec = pItems[uid]
   if offer.kind == "defect_remover" then
    if rec and rec.sockets then
     for sIdx, sock in ipairs(rec.sockets) do
      if sock and sock.defect ~= nil then
       targetFlakeItem = rec
       targetSocketIdx = sIdx
       break
      end
     end
    end
    if targetFlakeItem then break end
   else
    if rec and (not targetFlakeItem or (rec.passiveAmpPct or 0) < (targetFlakeItem.passiveAmpPct or 0)) then
     targetFlakeItem = rec
    end
   end
  end
  if not targetFlakeItem then
   return { ok = false, reason = (offer.kind == "defect_remover") and "no_defect_to_remove" or "no_eligible_item" }
  end
 end

 local spendReason = rawget(_G, "DOTA_ModifyGold_PurchaseItem") or rawget(_G, "DOTA_ModifyGold_Unspecified") or 0
 local spentVia = nil
 if hero.SpendGold then
  hero:SpendGold(price, spendReason)
  spentVia = "spend"
 elseif hero.ModifyGold then
  hero:ModifyGold(-price, false, spendReason)
  spentVia = "modify"
 else
  return { ok = false, reason = "cannot_spend_gold" }
 end

 local grantedItem = nil
 local flakeRec = nil
 if itemName and hero.AddItemByName then
  grantedItem = hero:AddItemByName(itemName)
  if not grantedItem then
   if hero.ModifyGold and price > 0 then
    hero:ModifyGold(price, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
   end
   return { ok = false, reason = "inventory_full" }
  end
 end
 if itemName then
  flakeRec = Snowflakes.registerItem(pid, itemName, offer.socket)
  local comp = findComponentById(itemName)
  if comp and comp.recipes then
   shop.ownedRecipes = shop.ownedRecipes or {}
   for _, rName in ipairs(comp.recipes) do
    shop.ownedRecipes[rName] = true
   end
  end
 elseif offer.kind == "passive_amp" and targetFlakeItem then
  if Snowflakes.applyPassiveAmplifier and offer.rarity then
   Snowflakes.applyPassiveAmplifier(pid, targetFlakeItem.uid, offer.rarity)
  else
   targetFlakeItem.passiveAmpPct = (targetFlakeItem.passiveAmpPct or 0) + (tonumber(offer.ampPct) or 10)
  end
  flakeRec = targetFlakeItem
 elseif offer.kind == "defect_remover" and targetFlakeItem and targetSocketIdx then
  Snowflakes.removeDefect(pid, targetFlakeItem.uid, targetSocketIdx)
  flakeRec = targetFlakeItem
 elseif offer.kind == "snowflake" and offer.flakeId then
  shop.purchasedSnowflakes = shop.purchasedSnowflakes or {}
  shop.purchasedSnowflakes[#shop.purchasedSnowflakes + 1] = {
   flakeId = offer.flakeId,
   rarity = offer.rarity,
   label = offer.label,
  }
 end
 offer.purchased = true
 Trace.log("economy", 1, "SHOP_PURCHASE", "player=" .. tostring(pid), "slot=" .. tostring(slotIndex), "item=" .. tostring(itemName or offer.kind), "price=" .. tostring(price), "via=" .. tostring(spentVia))
 return { ok = true, offer = offer, item = grantedItem, snowflakeItem = flakeRec }
end

return Economy
