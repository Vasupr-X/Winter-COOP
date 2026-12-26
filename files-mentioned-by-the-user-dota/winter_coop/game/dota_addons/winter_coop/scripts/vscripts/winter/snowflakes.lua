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

if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_snowflakes", "winter/modifier_wc_snowflakes", LUA_MODIFIER_MOTION_NONE or 0)
end

local MOD_FIELDS = {
 "armor",
 "health",
 "mana",
 "move_speed",
 "attack_speed",
 "damage",
 "spell_amp",
 "cooldown_pct",
 "hp_regen",
 "mana_regen",
 "magic_resist",
 "outgoing_dmg_pct",
 "mana_cost_pct",
}

local STAT_TO_MOD_FIELD = {
 armor = "armor",
 health = "health",
 mana = "mana",
 move_speed = "move_speed",
 attack_speed = "attack_speed",
 damage = "damage",
 spell_amp = "spell_amp",
 cooldown_pct = "cooldown_pct",
 hp_regen = "hp_regen",
 mana_regen = "mana_regen",
 magic_resist = "magic_resist",
 outgoing_dmg_pct = "outgoing_dmg_pct",
 mana_cost_pct = "mana_cost_pct",
 -- Unambiguous always-on passive hero snowflakes (not active-ability-gated)
 lycan_8 = "hp_regen",
 chen_8 = "armor",
 chen_9 = "hp_regen",
}

Snowflakes.playerItems = {} -- [playerId] = { [itemUid] = { uid, itemName, sockets = { ... }, passiveAmpPct = 0 } }
Snowflakes.playerStash = {} -- [playerId] = { { stashUid="st_N", kind="snowflake"|"passive_amp", ... } }
Snowflakes.playerHeroes = {} -- [playerId] = hero entity (optional binding for automatic modifier refresh)
Snowflakes.nextUid = 1
Snowflakes.nextStashUid = 1

local function isValidHero(hero)
 return hero ~= nil and (not hero.IsNull or not hero:IsNull())
end

local function hasGift(gifts, idx)
 if not gifts or idx == nil then return false end
 local v = gifts[idx]
 if v == nil then v = gifts[tostring(idx)] end
 return v == true or v == 1
end

local function sortItemUids(inv)
 local uids = {}
 for uid in pairs(inv or {}) do uids[#uids + 1] = uid end
 table.sort(uids, function(a, b)
  local na = tonumber(tostring(a):match("^it_(%d+)$"))
  local nb = tonumber(tostring(b):match("^it_(%d+)$"))
  if na and nb then return na < nb end
  return tostring(a) < tostring(b)
 end)
 return uids
end

local function refreshBoundHero(pid)
 local hero = Snowflakes.playerHeroes[pid]
 if isValidHero(hero) then
  Snowflakes.applyToHero(pid, hero)
 end
end

function Snowflakes.resetPlayer(playerId)
 local hero = Snowflakes.playerHeroes[playerId]
 if isValidHero(hero) and hero.RemoveModifierByName then
  hero:RemoveModifierByName("modifier_wc_snowflakes")
 end
 Snowflakes.playerItems[playerId] = nil
 Snowflakes.playerStash[playerId] = nil
 Snowflakes.playerHeroes[playerId] = nil
end

function Snowflakes.reset()
 for _, hero in pairs(Snowflakes.playerHeroes) do
  if isValidHero(hero) and hero.RemoveModifierByName then
   hero:RemoveModifierByName("modifier_wc_snowflakes")
  end
 end
 Snowflakes.playerItems = {}
 Snowflakes.playerStash = {}
 Snowflakes.playerHeroes = {}
 Snowflakes.nextUid = 1
 Snowflakes.nextStashUid = 1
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
 -- Techies R7: unimplemented M.A.D. / barrel snowflakes excluded until reworked
 sf_techies_14=true, sf_techies_15=true,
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
 if hasGift(heroCtx.personalGifts, 4) and (flakeId=="sf_wisp_11" or flakeId=="sf_wisp_12") then return false,"portal_rebind_pending" end
 if def.pending then return false,"pending_spec" end
 if def.scope == "personal" then
  if heroCtx.hero and def.hero ~= heroCtx.hero then
   return false, "wrong_hero"
  end
  if def.requiresGift then
   if not hasGift(heroCtx.personalGifts, def.requiresGift) then
    return false, "missing_personal_gift"
   end
  end
  if def.forbidsGift and hasGift(heroCtx.personalGifts, def.forbidsGift) then
   return false, "forbidden_by_gift"
  end
  -- If hero already owns a gift that replaces this base snowflake, prefer the replacement!
  local repMap = Data.AUTO_REPLACE[flakeId]
  if repMap and heroCtx.personalGifts then
   for gIdx in pairs(repMap) do
    if hasGift(heroCtx.personalGifts, gIdx) and not Snowflakes.isExcludedInR7(repMap[gIdx]) then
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
 refreshBoundHero(playerId)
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
      local r = Data.RARITY_BY_ID[sock.rarity or "common"] or Data.RARITIES[1]
      sock.flakeId = newDef.id
      sock.statKey = newDef.statKey
      sock.label = newDef.label
      sock.value = Snowflakes.computeValue(newDef, sock.rarity)
      sock.secondary = newDef.secondary and newDef.secondary[r.tier] or nil
      transformed = transformed + 1
      Trace.log("economy", 1, "SNOWFLAKE_AUTO_REPLACE", "player=" .. tostring(playerId), oldId .. "->" .. newId, "rarity=" .. sock.rarity)
     end
    end
   end
  end
 end
 if transformed > 0 then
  refreshBoundHero(playerId)
 end
 return transformed
end

function Snowflakes.removeDefect(playerId, itemUid, socketIdx)
 local inv = Snowflakes.playerItems[playerId]
 local item = inv and inv[itemUid]
 local sock = item and item.sockets[socketIdx or 1]
 if not sock or not sock.defect then return false end
 sock.defect = nil
 refreshBoundHero(playerId)
 return true
end

function Snowflakes.applyPassiveAmplifier(playerId, itemUid, rarityId)
 local inv = Snowflakes.playerItems[playerId]
 local item = inv and inv[itemUid]
 if not item then return false end
 local r = Data.RARITY_BY_ID[rarityId or "common"] or Data.RARITIES[1]
 item.passiveAmpPct = (item.passiveAmpPct or 0) + r.ampPct
 refreshBoundHero(playerId)
 return true, item.passiveAmpPct
end

function Snowflakes.addToStash(pid, entry)
 if type(entry) ~= "table" then return nil, "invalid_entry" end
 local kind = entry.kind
 if not kind then
  kind = (entry.ampPct ~= nil and not entry.flakeId) and "passive_amp" or "snowflake"
 end
 if kind ~= "snowflake" and kind ~= "passive_amp" then
  return nil, "invalid_kind"
 end
 local r = Data.RARITY_BY_ID[entry.rarity or "common"] or Data.RARITIES[1]
 local rec
 if kind == "passive_amp" then
  local ampPct = tonumber(entry.ampPct) or r.ampPct
  rec = {
   stashUid = "st_" .. tostring(Snowflakes.nextStashUid),
   kind = "passive_amp",
   flakeId = nil,
   rarity = r.id,
   label = entry.label or ("Усилитель пассивки +" .. tostring(ampPct) .. "%"),
   value = nil,
   secondary = nil,
   statKey = nil,
   ampPct = ampPct,
  }
 else
  local flakeId = entry.flakeId
  if not flakeId then return nil, "missing_flake_id" end
  if Snowflakes.isExcludedInR7(flakeId) then return nil, "excluded_in_r7" end
  local def = Snowflakes.getById(flakeId)
  if not def then return nil, "unknown_snowflake" end
  local defect = entry.defect
  if type(defect) == "string" then
   defect = nil
   for _, d in ipairs(Data.DEFECTS) do
    if d.id == entry.defect then defect = d break end
   end
  end
  rec = {
   stashUid = "st_" .. tostring(Snowflakes.nextStashUid),
   kind = "snowflake",
   flakeId = def.id,
   rarity = r.id,
   label = entry.label or def.label,
   value = entry.value ~= nil and entry.value or Snowflakes.computeValue(def, r.id),
   secondary = entry.secondary ~= nil and entry.secondary or (def.secondary and def.secondary[r.tier] or nil),
   statKey = entry.statKey or def.statKey,
   ampPct = nil,
   defect = defect,
  }
 end
 Snowflakes.nextStashUid = Snowflakes.nextStashUid + 1
 Snowflakes.playerStash[pid] = Snowflakes.playerStash[pid] or {}
 local list = Snowflakes.playerStash[pid]
 list[#list + 1] = rec
 return rec
end

function Snowflakes.getStash(pid)
 local list = Snowflakes.playerStash[pid]
 if not list then return {} end
 local out = {}
 for i, e in ipairs(list) do out[i] = e end
 return out
end

function Snowflakes.socketFromStash(pid, stashUid, targetItemUid, heroCtx)
 local stash = Snowflakes.playerStash[pid]
 if not stash or not stashUid then return false, "stash_entry_not_found" end
 local idx, entry = nil, nil
 for i, e in ipairs(stash) do
  if e.stashUid == stashUid then
   idx, entry = i, e
   break
  end
 end
 if not entry then return false, "stash_entry_not_found" end
 local inv = Snowflakes.playerItems[pid]
 local rec = inv and targetItemUid and inv[targetItemUid] or nil
 if not rec then return false, "target_item_not_found" end

 if entry.kind == "passive_amp" then
  local ok = Snowflakes.applyPassiveAmplifier(pid, targetItemUid, entry.rarity)
  if not ok then return false, "apply_amp_failed" end
  local r = Data.RARITY_BY_ID[entry.rarity or "common"] or Data.RARITIES[1]
  if entry.ampPct ~= nil and tonumber(entry.ampPct) and tonumber(entry.ampPct) ~= r.ampPct then
   rec.passiveAmpPct = (rec.passiveAmpPct or 0) + (tonumber(entry.ampPct) - r.ampPct)
   refreshBoundHero(pid)
  end
  table.remove(stash, idx)
  Trace.log("economy", 1, "SNOWFLAKE_SOCKET_AMP", "player=" .. tostring(pid), targetItemUid, tostring(entry.rarity))
  return true, "ok"
 elseif entry.kind == "snowflake" then
  if not entry.flakeId then return false, "unknown_snowflake" end
  if Snowflakes.isExcludedInR7(entry.flakeId) then return false, "excluded_in_r7" end
  local def = Snowflakes.getById(entry.flakeId)
  if not def then return false, "unknown_snowflake" end
  if def.pending then return false, "pending_spec" end
  if heroCtx ~= nil then
   local ok, reason = Snowflakes.isCompatible(entry.flakeId, heroCtx)
   if not ok then return false, reason end
  end
  local sock = Snowflakes.createInstance(entry.flakeId, entry.rarity, entry.defect and entry.defect.id or nil)
  if not sock then return false, "cannot_create_instance" end
  if entry.value ~= nil then sock.value = entry.value end
  if entry.secondary ~= nil then sock.secondary = entry.secondary end
  rec.sockets = rec.sockets or {}
  rec.sockets[#rec.sockets + 1] = sock
  table.remove(stash, idx)
  refreshBoundHero(pid)
  Trace.log("economy", 1, "SNOWFLAKE_SOCKET", "player=" .. tostring(pid), entry.flakeId, targetItemUid, tostring(entry.rarity))
  return true, "ok"
 end
 return false, "invalid_kind"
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

function Snowflakes.getStat(pid, statKey)
 if not statKey then return 0 end
 local agg = Snowflakes.aggregateStats(pid)
 local raw = agg.stats[statKey]
 if raw == nil then return 0 end
 local ampMult = 1 + ((agg.passiveAmpPct or 0) / 100)
 return raw * ampMult
end

function Snowflakes.computeModifierPayload(pid)
 local agg = Snowflakes.aggregateStats(pid)
 local ampMult = 1 + ((agg.passiveAmpPct or 0) / 100)
 local payload = { flakeCount = agg.snowflakeCount or 0 }
 for _, field in ipairs(MOD_FIELDS) do
  payload[field] = 0
 end
 for k, v in pairs(agg.stats) do
  local field = STAT_TO_MOD_FIELD[k]
  if field then
   local num = tonumber(v) or 0
   local eff = (num > 0) and (num * ampMult) or num
   payload[field] = payload[field] + eff
  end
 end
 for k, v in pairs(agg.defects) do
  local field = STAT_TO_MOD_FIELD[k]
  if field then
   payload[field] = payload[field] + (tonumber(v) or 0)
  end
 end
 local hasAny = false
 for _, field in ipairs(MOD_FIELDS) do
  if payload[field] ~= 0 then
   hasAny = true
   break
  end
 end
 return payload, hasAny
end

function Snowflakes.applyToHero(pid, hero)
 if not isValidHero(hero) then return nil, "no_hero" end
 Snowflakes.playerHeroes[pid] = hero
 local payload, hasAny = Snowflakes.computeModifierPayload(pid)
 if not hasAny and (payload.flakeCount or 0) == 0 then
  if hero.RemoveModifierByName then
   hero:RemoveModifierByName("modifier_wc_snowflakes")
  end
  return nil, "empty"
 end
 local mod = hero.FindModifierByName and hero:FindModifierByName("modifier_wc_snowflakes") or nil
 if mod then
  if mod.ApplyPayload then mod:ApplyPayload(payload) end
 else
  if LinkLuaModifier then
   LinkLuaModifier("modifier_wc_snowflakes", "winter/modifier_wc_snowflakes", LUA_MODIFIER_MOTION_NONE or 0)
  end
  mod = hero.AddNewModifier and hero:AddNewModifier(hero, nil, "modifier_wc_snowflakes", payload) or nil
  if mod and not mod._appliedInOnCreated and mod.ApplyPayload then
   mod:ApplyPayload(payload)
  end
 end
 return mod, payload
end

function Snowflakes.serializePlayer(pid)
 local agg = Snowflakes.aggregateStats(pid)
 local ampMult = 1 + ((agg.passiveAmpPct or 0) / 100)
 local scaledStats = {}
 for k, v in pairs(agg.stats) do
  scaledStats[k] = v * ampMult
 end
 local items = {}
 local inv = Snowflakes.playerItems[pid] or {}
 for _, uid in ipairs(sortItemUids(inv)) do
  local rec = inv[uid]
  local socks = {}
  for i, s in ipairs(rec.sockets or {}) do
   socks[i] = {
    kind = s.kind,
    flakeId = s.flakeId,
    negativeId = s.negativeId,
    rarity = s.rarity,
    statKey = s.statKey,
    stat = s.stat,
    label = s.label,
    value = s.value,
    secondary = s.secondary,
    defect = s.defect and { id = s.defect.id, label = s.defect.label, stat = s.defect.stat, value = s.defect.value } or nil,
   }
  end
  items[#items + 1] = {
   uid = rec.uid,
   itemName = rec.itemName,
   passiveAmpPct = rec.passiveAmpPct or 0,
   sockets = socks,
  }
 end
 local stash = {}
 for i, e in ipairs(Snowflakes.playerStash[pid] or {}) do
  stash[i] = {
   stashUid = e.stashUid,
   kind = e.kind,
   flakeId = e.flakeId,
   rarity = e.rarity,
   label = e.label,
   value = e.value,
   secondary = e.secondary,
   statKey = e.statKey,
   ampPct = e.ampPct,
   defect = e.defect and { id = e.defect.id, label = e.defect.label, stat = e.defect.stat, value = e.defect.value } or nil,
  }
 end
 return {
  aggregate = {
   stats = scaledStats,
   rawStats = agg.stats,
   defects = agg.defects,
   passiveAmpPct = agg.passiveAmpPct,
   snowflakeCount = agg.snowflakeCount,
  },
  items = items,
  stash = stash,
 }
end

return Snowflakes
