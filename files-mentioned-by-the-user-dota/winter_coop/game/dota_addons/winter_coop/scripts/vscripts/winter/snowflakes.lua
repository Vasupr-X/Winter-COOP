-- R6 Snowflakes Runtime Engine:
--   - Compatibility checks (isCompatible)
--   - Automatic in-place transformation when hero acquires a gift (§13.22)
--   - Component socket rolls (55% empty / 25% clean / 15% flake+defect / 5% standalone negative)
--   - Item Passive Amplifiers (+10/20/30/40%)
--   - Crafting socket inheritance & Master services (Extract, Delete, Replace, Destroy, Copy, Fill)
local Data = require("winter.snowflakes_data")
local RNG = require("winter.rng")
local Trace = require("winter.trace")

local Snowflakes = {}
Snowflakes.Data = Data

Snowflakes.playerItems = {} -- [playerId] = { [itemUid] = { uid, itemName, sockets = { ... }, passiveAmp = 0 } }
Snowflakes.nextUid = 1

function Snowflakes.reset()
 Snowflakes.playerItems = {}
 Snowflakes.nextUid = 1
end

function Snowflakes.getById(flakeId)
 return Data.PERSONAL_BY_ID[flakeId] or Data.COMMON_BY_ID[flakeId]
end

function Snowflakes.computeValue(flakeDef, rarityId)
 local r = Data.RARITY_BY_ID[rarityId or "common"] or Data.RARITIES[1]
 if flakeDef and flakeDef.levels then return flakeDef.levels[r.tier] end
 return (flakeDef and flakeDef.baseValue or 0) * r.mult
end

-- R7 §17.6 Conflict Map R6 -> R7: cancelled snowflakes excluded from active drop/compatibility
-- while keeping historical 267 R6 IDs intact in snowflakes_data.lua.
Snowflakes.R7_EXCLUDED = {
 sf_faceless_void_5=true, sf_faceless_void_7=true,
 sf_faceless_void_14=true, sf_faceless_void_15=true,
 sf_wisp_10=true, sf_pudge_17=true,
 -- Brewmaster R7 §17.3.16 / §17.6: cancelled leap Q, legacy R Primal Split, and E drunk-attack rebind pending
 sf_brewmaster_4=true, sf_brewmaster_11=true,
 sf_brewmaster_12=true, sf_brewmaster_13=true, sf_brewmaster_14=true, sf_brewmaster_15=true,

 sf_faceless_void_dilation_slow = true,
 sf_faceless_void_g2_dilation_debt_amp = true,
 sf_drow_ranger_g3_heavy_arrow_pierce = true,
 sf_drow_ranger_g3_heavy_arrow_crit = true,
 sf_pudge_heap_str = true,
 sf_pudge_g2_rot_frost_slow = true,
 sf_wisp_overcharge_growth = true,
 sf_wisp_relocate_charges = true,
 sf_techies_g4_nuclear_wave = true,
}

function Snowflakes.isExcludedInR7(flakeId)
 return Snowflakes.R7_EXCLUDED[flakeId] == true
end

-- Check whether a snowflake is compatible with a hero's current hero kind, personal gifts, and common gifts.
function Snowflakes.isCompatible(flakeId, heroCtx)
 if Snowflakes.isExcludedInR7(flakeId) then return false, "excluded_in_r7" end
 local def = Snowflakes.getById(flakeId)
 if not def then return false, "unknown_snowflake" end
 heroCtx = heroCtx or {}
 if heroCtx.personalGifts and heroCtx.personalGifts[4] and (flakeId=="sf_wisp_11" or flakeId=="sf_wisp_12") then return false,"portal_rebind_pending" end
 if def.pending then return false,"pending_spec" end
 if def.scope == "personal" then
  if heroCtx.hero and def.hero ~= heroCtx.hero then
   return false, "wrong_hero"
  end
  if def.requiresGift then
   local gifts = heroCtx.personalGifts or {}
   if not gifts[def.requiresGift] then
    return false, "missing_personal_gift"
   end
  end
  -- If hero already owns a gift that replaces this base snowflake, prefer the replacement!
  local repMap = Data.AUTO_REPLACE[flakeId]
  if repMap and heroCtx.personalGifts then
   for gIdx in pairs(repMap) do
    if heroCtx.personalGifts[gIdx] and not Snowflakes.isExcludedInR7(repMap[gIdx]) then
     return false, "superseded_by_gift"
    end
   end
  end
  return true, nil
 elseif def.scope == "common" then
  local cGifts = heroCtx.commonGifts or {}
  if not cGifts[def.commonGift] then
   return false, "missing_common_gift"
  end
  return true, nil
 end
 return false, "invalid_scope"
end

function Snowflakes.getEligiblePool(heroCtx)
 local out = {}
 local hero = heroCtx and heroCtx.hero
 if hero and Data.PERSONAL_BY_HERO[hero] then
  for _, def in ipairs(Data.PERSONAL_BY_HERO[hero]) do
   if Snowflakes.isCompatible(def.id, heroCtx) then
    out[#out + 1] = def
   end
  end
 end
 for _, def in ipairs(Data.COMMON) do
  if Snowflakes.isCompatible(def.id, heroCtx) then
   out[#out + 1] = def
  end
 end
 return out
end

function Snowflakes.rollRarity(rng)
 rng = rng or RNG.stream("snowflakes")
 local pick = rng:weightedPick(Data.RARITIES, function(r) return r.weight end)
 return pick or Data.RARITIES[1]
end

function Snowflakes.createInstance(flakeId, rarityId, defectId)
 if Snowflakes.isExcludedInR7(flakeId) then return nil end
 local def = Snowflakes.getById(flakeId)
 if not def then return nil end
 local r = Data.RARITY_BY_ID[rarityId or "common"] or Data.RARITIES[1]
 local defect = nil
 if defectId then
  for _, d in ipairs(Data.DEFECTS) do
   if d.id == defectId then defect = d break end
  end
 end
 return {
  kind = "snowflake",
  flakeId = def.id,
  rarity = r.id,
  value = Snowflakes.computeValue(def, r.id),
  secondary=def.secondary and def.secondary[r.tier],
  statKey = def.statKey,
  label = def.label,
  defect = defect,
 }
end

-- R6 §4.8 Component Socket Roll: 55% empty / 25% clean / 15% snowflake+defect / 5% standalone negative.
function Snowflakes.rollComponentSocket(heroCtx, rng)
 rng = rng or RNG.stream("snowflakes")
 local roll = rng:float()
 if roll < 0.55 then
  return nil, "empty"
 elseif roll < 0.95 then
  local pool = Snowflakes.getEligiblePool(heroCtx)
  if #pool == 0 then return nil, "empty_no_pool" end
  local def = rng:pick(pool)
  local rarity = Snowflakes.rollRarity(rng)
  local defectId = nil
  local tag = "clean"
  if roll >= 0.80 then
   local d = rng:pick(Data.DEFECTS)
   defectId = d and d.id or nil
   tag = "snowflake_with_defect"
  end
  return Snowflakes.createInstance(def.id, rarity.id, defectId), tag
 else
  local neg = rng:pick(Data.STANDALONE_NEGATIVES)
  return {
   kind = "negative",
   negativeId = neg.id,
   stat = neg.stat,
   value = neg.value,
   label = neg.label,
  }, "standalone_negative"
 end
end

function Snowflakes.registerItem(playerId, itemName, initialSocket)
 Snowflakes.playerItems[playerId] = Snowflakes.playerItems[playerId] or {}
 local uid = "it_" .. tostring(Snowflakes.nextUid)
 Snowflakes.nextUid = Snowflakes.nextUid + 1
 local rec = {
  uid = uid,
  itemName = itemName,
  sockets = {},
  passiveAmpPct = 0,
 }
 if initialSocket then rec.sockets[1] = initialSocket end
 Snowflakes.playerItems[playerId][uid] = rec
 return rec
end

-- Crafting socket inheritance: merges sockets & passive amplifiers from consumed components into crafted item.
function Snowflakes.craftInherit(playerId, targetItemName, componentUids)
 local inv = Snowflakes.playerItems[playerId] or {}
 local crafted = Snowflakes.registerItem(playerId, targetItemName, nil)
 for _, uid in ipairs(componentUids or {}) do
  local comp = inv[uid]
  if comp then
   for _, sock in ipairs(comp.sockets or {}) do
    crafted.sockets[#crafted.sockets + 1] = sock
   end
   crafted.passiveAmpPct = crafted.passiveAmpPct + (comp.passiveAmpPct or 0)
   inv[uid] = nil
  end
 end
 return crafted
end

-- R6 §13.22 Automatic In-Place Transformation when hero acquires a personal gift!
-- Preserves exact rarity and any attached defect while swapping to the gift-aligned snowflake.
function Snowflakes.onGiftAcquired(playerId, giftIndex, hero)
 local inv = Snowflakes.playerItems[playerId]
 if not inv then return 0 end
 local transformed = 0
 for _, item in pairs(inv) do
  for _, sock in ipairs(item.sockets or {}) do
   if sock.kind == "snowflake" and sock.flakeId then
    local repMap = Data.AUTO_REPLACE[sock.flakeId]
    local newId = repMap and repMap[giftIndex]
    if newId then
     local newDef = Snowflakes.getById(newId)
     if newDef and not Snowflakes.isExcludedInR7(newId) and (not hero or newDef.hero==hero) then
      local oldId = sock.flakeId
      sock.flakeId = newDef.id
      sock.statKey = newDef.statKey
      sock.label = newDef.label
      sock.value = Snowflakes.computeValue(newDef, sock.rarity)
      transformed = transformed + 1
      Trace.log("economy", 1, "SNOWFLAKE_AUTO_REPLACE", "player=" .. tostring(playerId), oldId .. "->" .. newId, "rarity=" .. sock.rarity)
     end
    end
   end
  end
 end
 return transformed
end

function Snowflakes.removeDefect(playerId, itemUid, socketIdx)
 local inv = Snowflakes.playerItems[playerId]
 local item = inv and inv[itemUid]
 local sock = item and item.sockets[socketIdx or 1]
 if not sock or not sock.defect then return false end
 sock.defect = nil
 return true
end

function Snowflakes.applyPassiveAmplifier(playerId, itemUid, rarityId)
 local inv = Snowflakes.playerItems[playerId]
 local item = inv and inv[itemUid]
 if not item then return false end
 local r = Data.RARITY_BY_ID[rarityId or "common"] or Data.RARITIES[1]
 item.passiveAmpPct = (item.passiveAmpPct or 0) + r.ampPct
 return true, item.passiveAmpPct
end

function Snowflakes.aggregateStats(playerId)
 local totals = { stats = {}, defects = {}, passiveAmpPct = 0, snowflakeCount = 0 }
 local inv = Snowflakes.playerItems[playerId] or {}
 for _, item in pairs(inv) do
  totals.passiveAmpPct = totals.passiveAmpPct + (item.passiveAmpPct or 0)
  for _, sock in ipairs(item.sockets or {}) do
   if sock.kind == "snowflake" and not Snowflakes.isExcludedInR7(sock.flakeId) then
    totals.snowflakeCount = totals.snowflakeCount + 1
    totals.stats[sock.statKey] = (totals.stats[sock.statKey] or 0) + (sock.value or 0)
    if sock.secondary then totals.stats[sock.statKey.."_secondary"]=(totals.stats[sock.statKey.."_secondary"] or 0)+sock.secondary end
    if sock.defect then
     totals.defects[sock.defect.stat] = (totals.defects[sock.defect.stat] or 0) + (sock.defect.value or 0)
    end
   elseif sock.kind == "negative" then
    totals.defects[sock.stat] = (totals.defects[sock.stat] or 0) + (sock.value or 0)
   end
  end
 end
 return totals
end

return Snowflakes
