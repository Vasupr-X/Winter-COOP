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
 "strength",
 "agility",
 "intelligence",
 "evasion",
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
 strength = "strength",
 agility = "agility",
 intelligence = "intelligence",
 evasion = "evasion",
 -- Unambiguous always-on passive hero snowflakes (not active-ability-gated)
 lycan_8 = "hp_regen",
 chen_8 = "armor",
 chen_9 = "hp_regen",
}

-- KB §15.3 (C2): Positive self-passive Dota 2 item stats eligible for item passive_amp.
-- Values match docs/reference/dota2/02_Предметы.md (d2vpkr snapshot 27297a6387a3d3f1974523018a3a18bf1e4cfc6b;
-- NOT yet verified against local Dota 2 VPK). Excludes actives, auras, procs, % movespeed, and all negatives.
local ITEM_STAT_TO_MOD_FIELD = {
 armor = "armor",
 hp_regen = "hp_regen",
 mana_regen = "mana_regen",
 magic_resist = "magic_resist",
 movespeed = "move_speed",
 attack_speed = "attack_speed",
 attack_damage = "damage",
 health = "health",
 mana = "mana",
 strength = "strength",
 agility = "agility",
 intelligence = "intelligence",
 spell_amp = "spell_amp",
 evasion = "evasion",
 cooldown_reduction = "cooldown_pct",
}

local FLOAT_PASSIVE_STATS = {
 armor = true,
 hp_regen = true,
 mana_regen = true,
 magic_resist = true,
}

local ITEM_PASSIVE_STATS = {
 -- Shop components (Economy.COMPONENTS)
 item_blades_of_attack = { attack_damage = 9 },
 item_chainmail = { armor = 4 },
 item_gloves = { attack_speed = 20 },
 item_belt_of_strength = { strength = 6 },
 item_boots_of_elves = { agility = 6 },
 item_robe = { intelligence = 6 },
 item_broadsword = { attack_damage = 15 },
 item_ogre_axe = { strength = 10 },
 item_blade_of_alacrity = { agility = 10 },
 item_staff_of_wizardry = { intelligence = 10 },
 item_mithril_hammer = { attack_damage = 24 },
 -- item_javelin has no flat self-passive stats in Dota 2 (proc-only; unverified in local VPK)
 item_claymore = { attack_damage = 20 },
 item_platemail = { armor = 10 },
 item_hyperstone = { attack_speed = 60 },
 item_demon_edge = { attack_damage = 40 },
 item_mystic_staff = { intelligence = 25 },
 item_reaver = { strength = 25 },
 item_eagle = { agility = 25 },
 item_relic = { attack_damage = 55 },
 -- Alias for Economy.COMPONENTS entry item_sacred_relic (d2vpkr KV uses item_relic; needs L3 check)
 item_sacred_relic = { attack_damage = 55 },

 -- Other common basic/component items
 item_boots = { movespeed = 45 },
 item_point_booster = { health = 175, mana = 175 },
 item_energy_booster = { mana = 250 },
 item_vitality_booster = { health = 250 },
 item_ring_of_health = { hp_regen = 4.5 },
 item_void_stone = { mana_regen = 1.75 },
 item_cloak = { magic_resist = 18 },
 item_talisman_of_evasion = { evasion = 15 },
 item_ring_of_regen = { hp_regen = 1.25 },
 item_sobi_mask = { mana_regen = 0.7 },
 item_pers = { hp_regen = 5.5, mana_regen = 2.25 },

 -- Standard Dota 2 core items (strictly unambiguous self-passive positive stats)
 item_phase_boots = { movespeed = 45, attack_damage = 15, armor = 4 }, -- conservative ranged flat MS
 item_power_treads = { movespeed = 45, attack_speed = 25 },            -- excludes toggleable bonus_stat
 item_armlet = { attack_damage = 15, attack_speed = 25, armor = 6, hp_regen = 5 },
 item_blade_mail = { attack_damage = 15, armor = 7 },
 item_lesser_crit = { attack_damage = 32 },
 item_greater_crit = { attack_damage = 88 },
 item_sange = { strength = 16 },
 item_yasha = { agility = 16, attack_speed = 15 },
 item_kaya = { intelligence = 16, spell_amp = 6 },
 item_sange_and_yasha = { strength = 16, agility = 16, attack_speed = 20 },
 item_kaya_and_sange = { strength = 16, intelligence = 16, spell_amp = 10 },
 item_yasha_and_kaya = { agility = 16, intelligence = 16, attack_speed = 20, spell_amp = 10 },
 item_assault = { attack_speed = 30, armor = 10 },                     -- excludes aura bonuses/negatives
 item_bfury = { attack_damage = 50, hp_regen = 7.5, mana_regen = 2.75 },
 item_black_king_bar = { strength = 10, attack_damage = 24 },
 item_maelstrom = { attack_damage = 25, attack_speed = 25 },
 item_mjollnir = { attack_damage = 25, attack_speed = 90 },
 item_gungir = { mana = 200, intelligence = 20 },
 item_desolator = { attack_damage = 55 },
 item_monkey_king_bar = { attack_damage = 55, attack_speed = 50 },
 item_invis_sword = { attack_damage = 25, attack_speed = 35 },
 item_silver_edge = { attack_damage = 70, attack_speed = 35 },
 item_shivas_guard = { armor = 17 },                                   -- excludes aura/active
 item_lotus_orb = { armor = 10, hp_regen = 6.5, mana_regen = 4, mana = 250 },
 item_sheepstick = { intelligence = 30, mana_regen = 8.5 },
 item_octarine_core = { health = 450, mana = 450, mana_regen = 6 },      -- excludes cooldown_reduction (MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE is highest-wins/non-stacking in Dota 2; pending L3 check)
 item_heart = { strength = 40 },                                       -- excludes % max/missing HP regen
 item_satanic = { strength = 25, attack_damage = 25 },
 item_butterfly = { agility = 30, evasion = 30, attack_speed = 30, attack_damage = 30 },
 item_radiance = { attack_damage = 55, evasion = 25 },                 -- excludes burn aura
 item_nullifier = { attack_damage = 75, armor = 10 },
 item_rapier = { attack_damage = 250 },
 item_manta = { strength = 10, agility = 26, intelligence = 10, attack_speed = 15 },
 item_diffusal_blade = { agility = 15, intelligence = 10 },
 item_dragon_lance = { agility = 15, strength = 10 },
 item_basher = { attack_damage = 30, strength = 10 },
 item_abyssal_blade = { attack_damage = 35, strength = 30, agility = 15 },
 item_ultimate_scepter = { strength = 10, agility = 10, intelligence = 10, health = 175, mana = 175 },
 item_force_staff = { intelligence = 10, health = 175 },
 item_cyclone = { intelligence = 10, mana_regen = 2.5, movespeed = 20 },
 item_witch_blade = { attack_speed = 40, intelligence = 12, mana_regen = 1.5, armor = 5 },
 item_sphere = { strength = 17, agility = 17, intelligence = 17, hp_regen = 6.5, mana_regen = 4.25 },
 item_vanguard = { health = 250, hp_regen = 4.5 },
 item_crimson_guard = { health = 250, hp_regen = 9, armor = 5 },
 item_pipe = { hp_regen = 14, magic_resist = 20 },                     -- excludes aura/active barrier
 item_mekansm = { armor = 5 },
 item_guardian_greaves = { movespeed = 55, armor = 5, mana = 150 },
 item_skadi = { strength = 32, agility = 32, intelligence = 32 },
 item_bloodthorn = { intelligence = 25, attack_speed = 70, mana_regen = 4, attack_damage = 20 },
 item_orchid = { attack_speed = 35, attack_damage = 20, mana_regen = 2.5, intelligence = 12 },
 item_overwhelming_blink = { strength = 25 },
 item_swift_blink = { agility = 25 },                                  -- excludes active buff
 item_arcane_blink = { intelligence = 25 },
 item_hurricane_pike = { intelligence = 15, health = 200, agility = 20, strength = 15 }, -- excludes active AS
 item_aeon_disk = { health = 250, mana = 300 },
 item_bloodstone = { health = 625, mana = 450, intelligence = 15 },
}

Snowflakes.ITEM_PASSIVE_STATS = ITEM_PASSIVE_STATS

local function computeItemPassiveBonus(itemName, ampPct)
 if not itemName or not ampPct or ampPct <= 0 then return nil end
 local base = ITEM_PASSIVE_STATS[itemName]
 if not base then return nil end
 local bonus = nil
 for statKey, rawVal in pairs(base) do
  local modField = ITEM_STAT_TO_MOD_FIELD[statKey]
  local val = tonumber(rawVal)
  if modField and val and val > 0 then
   local delta
   if FLOAT_PASSIVE_STATS[statKey] then
    delta = val * ampPct / 100
   else
    delta = math.floor(val * ampPct / 100 + 0.5)
   end
   if delta > 0 then
    bonus = bonus or {}
    bonus[modField] = (bonus[modField] or 0) + delta
   end
  end
 end
 return bonus
end

Snowflakes.computeItemPassiveBonus = computeItemPassiveBonus

Snowflakes.DROP_GRACE_SEC = 10.0
Snowflakes.playerItems = {} -- [playerId] = { [itemUid] = { uid, itemName, entindex, maxSockets, sockets = { ... }, passiveAmpPct = 0, missingSince = nil } }
Snowflakes.playerStash = {} -- [playerId] = { { stashUid="st_N", kind="snowflake"|"passive_amp", ... } }
Snowflakes.playerHeroes = {} -- [playerId] = hero entity (optional binding for automatic modifier refresh)
Snowflakes.seenUntracked = {} -- [playerId] = { [entindex] = true } snapshot to prevent false combine on sell
Snowflakes.pendingBuySocket = {} -- [playerId] = { itemName, socket, at, consumed, crafted, stashed, stashEntry }
Snowflakes.lastReconcileAt = {} -- [playerId] = gameTime of last full inventory reconcile
Snowflakes.nextUid = 1
Snowflakes.nextStashUid = 1

local function isValidHero(hero)
 return hero ~= nil and (not hero.IsNull or not hero:IsNull())
end

local function getExtraBackpackSlots(playerId)
 local okCG, CommonGifts = pcall(require, "winter.common_gifts")
 if okCG and CommonGifts and type(CommonGifts.getExtraBackpackSlots) == "function" then
  local okN, extra = pcall(CommonGifts.getExtraBackpackSlots, playerId)
  if okN and type(extra) == "number" and extra > 0 then
   return math.min(3, math.floor(extra))
  end
 end
 return 0
end

local function isSlotActive(slot, extra)
 return slot >= 0 and slot <= (5 + extra)
end

local function isItemActive(item, slotByEnt, extra)
 if not item then return false, nil end
 if item.missingSince ~= nil then return false, nil end
 -- Backward compatibility: pure-Lua records without entindex stay active when slot is omitted;
 -- when slot is explicitly provided, honor active slot bounds.
 if item.entindex == nil then
  if type(item.slot) == "number" then
   return isSlotActive(item.slot, extra), item.slot
  end
  return true, nil
 end
 if slotByEnt ~= nil then
  local slot = slotByEnt[item.entindex]
  if slot == nil then
   return false, nil
  end
  return isSlotActive(slot, extra), slot
 end
 if type(item.slot) == "number" then
  return isSlotActive(item.slot, extra), item.slot
 end
 return true, nil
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
 Snowflakes.seenUntracked[playerId] = nil
 Snowflakes.pendingBuySocket[playerId] = nil
 Snowflakes.lastReconcileAt[playerId] = nil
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
 Snowflakes.seenUntracked = {}
 Snowflakes.pendingBuySocket = {}
 Snowflakes.lastReconcileAt = {}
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
-- Every key here MUST match an exact real sf_<hero>_<n> ID in snowflakes_data.lua.
Snowflakes.R7_EXCLUDED = {
 -- Faceless Void R7 §17.3.10 / §17.6: Time Dilation duration-amp/CD + cancelled Pulse (16 -> 12)
 sf_faceless_void_5 = true,
 sf_faceless_void_7 = true,
 sf_faceless_void_14 = true,
 sf_faceless_void_15 = true,
 -- Io (Wisp) R7 §17.3.17 / §17.6: cancelled Overcharge HP/mana growth
 sf_wisp_10 = true,
 -- Pudge R7 §17.3.3 / §17.6: cancelled Flesh Heap kill-stack accumulation (pending spec)
 sf_pudge_17 = true,
 -- Brewmaster R7 §17.3.16 / §17.6: cancelled leap Q, legacy R Primal Split, and E drunk-attack rebind pending
 sf_brewmaster_4 = true,
 sf_brewmaster_11 = true,
 sf_brewmaster_12 = true,
 sf_brewmaster_13 = true,
 sf_brewmaster_14 = true,
 sf_brewmaster_15 = true,
 -- Techies R7 §17.3.15 / §17.6: unimplemented M.A.D. / barrel snowflakes excluded until reworked
 sf_techies_14 = true,
 sf_techies_15 = true,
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

local function getItemEntIndex(item)
 if not item or (item.IsNull and item:IsNull()) then return nil end
 if item.entindex then
  local ok, val = pcall(item.entindex, item)
  if ok and type(val) == "number" then return val end
 end
 if item.GetEntityIndex then
  local ok, val = pcall(item.GetEntityIndex, item)
  if ok and type(val) == "number" then return val end
 end
 return nil
end

local function getItemName(item)
 if not item or (item.IsNull and item:IsNull()) then return nil end
 if item.GetAbilityName then
  local ok, val = pcall(item.GetAbilityName, item)
  if ok and type(val) == "string" and val ~= "" then return val end
 end
 if item.GetName then
  local ok, val = pcall(item.GetName, item)
  if ok and type(val) == "string" and val ~= "" then return val end
 end
 if type(item.name) == "string" and item.name ~= "" then return item.name end
 return nil
end

local function resolveLiveSlotMap(hero)
 if not isValidHero(hero) or type(hero.GetItemInSlot) ~= "function" then
  return nil
 end
 local slotByEnt = {}
 for slot = 0, 14 do
  local it = hero:GetItemInSlot(slot)
  if it and (not it.IsNull or not it:IsNull()) then
   local ei = getItemEntIndex(it)
   if ei ~= nil then
    slotByEnt[ei] = slot
   end
  end
 end
 return slotByEnt
end

function Snowflakes.registerItem(playerId, itemName, initialSocket, opts)
 opts = opts or {}
 Snowflakes.playerItems[playerId] = Snowflakes.playerItems[playerId] or {}
 local uid = "it_" .. tostring(Snowflakes.nextUid)
 Snowflakes.nextUid = Snowflakes.nextUid + 1
 local maxSockets = tonumber(opts.maxSockets)
 if not maxSockets or maxSockets < 1 then maxSockets = 1 end
 maxSockets = math.floor(maxSockets)
 local slot = (type(opts.slot) == "number") and math.floor(opts.slot) or nil
 local active = true
 if slot ~= nil then
  active = isSlotActive(slot, getExtraBackpackSlots(playerId))
 end
 local rec = {
  uid = uid,
  itemName = itemName,
  entindex = opts.entindex,
  slot = slot,
  active = active,
  maxSockets = maxSockets,
  sockets = {},
  passiveAmpPct = 0,
 }
 if initialSocket then rec.sockets[1] = initialSocket end
 Snowflakes.playerItems[playerId][uid] = rec
 return rec
end

-- Crafting socket inheritance: merges sockets, maxSockets & passive amplifiers from consumed components into crafted item.
function Snowflakes.craftInherit(playerId, targetItemName, componentUids, opts)
 opts = opts or {}
 local inv = Snowflakes.playerItems[playerId] or {}
 local totalMaxSockets = 0
 local validCompCount = 0
 for _, uid in ipairs(componentUids or {}) do
  local comp = inv[uid]
  if comp then
   validCompCount = validCompCount + 1
   local compMax = tonumber(comp.maxSockets)
   if not compMax or compMax < 1 then
    compMax = math.max(1, #(comp.sockets or {}))
   end
   totalMaxSockets = totalMaxSockets + math.floor(compMax)
  end
 end
 local maxSockets = tonumber(opts.maxSockets)
 if not maxSockets or maxSockets < 1 then
  maxSockets = math.max(1, totalMaxSockets > 0 and totalMaxSockets or validCompCount)
 end
 local crafted = Snowflakes.registerItem(playerId, targetItemName, nil, {
  entindex = opts.entindex,
  slot = opts.slot,
  maxSockets = math.floor(maxSockets),
 })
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
 if #crafted.sockets > crafted.maxSockets then
  crafted.maxSockets = #crafted.sockets
 end
 refreshBoundHero(playerId)
 return crafted
end

local NON_SOCKETABLE_ITEMS = {
 item_tpscroll = true,
 item_tango = true,
 item_tango_single = true,
 item_flask = true,
 item_clarity = true,
 item_mango = true,
 item_enchanted_mango = true,
 item_faerie_fire = true,
 item_blood_grenade = true,
 item_aghanims_shard = true,
 item_ultimate_scepter_2 = true,
 item_aegis = true,
 item_cheese = true,
 item_refresher_shard = true,
 item_ward_observer = true,
 item_ward_sentry = true,
 item_ward_dispenser = true,
 item_observer = true,
 item_sentry = true,
 item_dust = true,
 item_smoke = true,
 item_smoke_of_deceit = true,
 item_wc_yaykin_egg = true,
 item_wc_yaykin_egg_slot = true,
}

local function isNonSocketableItem(name)
 if type(name) ~= "string" or name == "" then return true end
 if NON_SOCKETABLE_ITEMS[name] then return true end
 if name:match("^item_recipe_") ~= nil then return true end
 if name:match("^item_dust") ~= nil or name:match("^item_smoke") ~= nil then return true end
 if name:match("^item_tango") ~= nil then return true end
 if name:match("^item_flask") ~= nil or name:match("^item_clarity") ~= nil then return true end
 if name:match("mango") ~= nil or name:match("faerie_fire") ~= nil or name:match("blood_grenade") ~= nil then return true end
 if name:match("refresher_shard") ~= nil or name:match("aghanims_shard") ~= nil or name:match("ultimate_scepter_2") ~= nil then return true end
 if name:match("^item_cheese") ~= nil or name:match("^item_aegis") ~= nil then return true end
 return false
end

Snowflakes.isNonSocketableItem = isNonSocketableItem

function Snowflakes.removeItem(playerId, itemUid, opts)
 local inv = Snowflakes.playerItems[playerId]
 if not inv or not itemUid or inv[itemUid] == nil then return false end
 inv[itemUid] = nil
 if not (opts and opts.skipRefresh) then
  refreshBoundHero(playerId)
 end
 return true
end

-- Live inventory reconciliation (C1): scans inventory+backpack+stash (slots 0..14),
-- auto-inherits snowflakes ONLY on explicit combine events (allowCombine=true),
-- transfers pendingBuySocket when dota_item_combined fires synchronously inside AddItemByName,
-- and holds transiently absent items in missingSince for DROP_GRACE_SEC (stats inactive)
-- before purging so ground-drops / courier transfers never wipe item snowflakes.
-- Only tracked records with a non-nil entindex participate so pure-Lua mock records stay intact.
function Snowflakes.reconcileInventory(playerId, hero, opts)
 opts = opts or {}
 if not isValidHero(hero) or type(hero.GetItemInSlot) ~= "function" then
  return { changed = false, crafted = nil, pruned = {} }
 end
 local now = tonumber(opts.now) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 local allowCombine = (opts.allowCombine == true)
 local forcePrune = (opts.forcePrune == true)
 local inv = Snowflakes.playerItems[playerId]
 local seen = Snowflakes.seenUntracked[playerId] or {}
 Snowflakes.seenUntracked[playerId] = seen
 local pending = Snowflakes.pendingBuySocket[playerId]
 if pending and pending.consumed then pending = nil end
 if pending and pending.at ~= nil and (now - pending.at) > 5.0 then
  Snowflakes.pendingBuySocket[playerId] = nil
  pending = nil
 end

 local liveByEntIdx = {}
 local liveList = {}
 for slot = 0, 14 do
  local it = hero:GetItemInSlot(slot)
  if it and (not it.IsNull or not it:IsNull()) then
   local ei = getItemEntIndex(it)
   local name = getItemName(it)
   if ei ~= nil and name ~= nil then
    local entry = { slot = slot, entindex = ei, itemName = name, handle = it }
    liveByEntIdx[ei] = entry
    liveList[#liveList + 1] = entry
   end
  end
 end

 local onlyUidSet = nil
 if type(opts.onlyUids) == "table" then
  onlyUidSet = {}
  for k, v in pairs(opts.onlyUids) do
   if type(k) == "number" and type(v) == "string" then
    onlyUidSet[v] = true
   elseif type(k) == "string" and v == true then
    onlyUidSet[k] = true
   end
  end
 end

 if (not inv or not next(inv)) and not (allowCombine and pending ~= nil) then
  local freshSeen = {}
  for _, entry in ipairs(liveList) do freshSeen[entry.entindex] = true end
  Snowflakes.seenUntracked[playerId] = freshSeen
  if onlyUidSet == nil then
   Snowflakes.lastReconcileAt[playerId] = now
  end
  return { changed = false, crafted = nil, pruned = {} }
 end
 inv = inv or {}

 local extra = getExtraBackpackSlots(playerId)
 local slotActiveChanged = false
 local trackedEntIdx = {}
 local missingUids = {}
 local graceHoldUids = {}
 for _, uid in ipairs(sortItemUids(inv)) do
  local rec = inv[uid]
  if rec and rec.entindex ~= nil then
   trackedEntIdx[rec.entindex] = uid
   local liveEntry = liveByEntIdx[rec.entindex]
   if liveEntry == nil then
    if not onlyUidSet or onlyUidSet[uid] then
     if allowCombine and onlyUidSet == nil and rec.missingSince ~= nil then
      graceHoldUids[#graceHoldUids + 1] = uid
     else
      missingUids[#missingUids + 1] = uid
     end
    end
   else
    local wasMissing = (rec.missingSince ~= nil)
    if wasMissing then
     rec.missingSince = nil
     Trace.log("economy", 1, "SNOWFLAKE_DROP_RECOVER", "player=" .. tostring(playerId), uid, tostring(rec.itemName), "slot=" .. tostring(liveEntry.slot))
    end
    local prevActive = (rec.active == nil) and true or rec.active
    local newActive = isSlotActive(liveEntry.slot, extra)
    rec.slot = liveEntry.slot
    rec.active = newActive
    if wasMissing or prevActive ~= newActive then
     slotActiveChanged = true
    end
   end
  end
 end

 local function findCombineCandidate()
  local newLive = {}
  local targetName = opts.combinedItemName or opts.itemName
  local preferred = nil
  for _, entry in ipairs(liveList) do
   if trackedEntIdx[entry.entindex] == nil and not seen[entry.entindex] then
    if not isNonSocketableItem(entry.itemName) then
     newLive[#newLive + 1] = entry
     if targetName and entry.itemName == targetName and not preferred then
      preferred = entry
     end
    end
   end
  end
  local c = preferred
  if not c and not (onlyUidSet ~= nil and targetName ~= nil) then
   c = newLive[1]
  end
  return c
 end

 local function applyPendingToCrafted(rec)
  rec.sockets = rec.sockets or {}
  local prevCount = #rec.sockets
  local prevMax = math.max(1, math.floor(tonumber(rec.maxSockets) or 1))
  rec.maxSockets = prevMax + 1
  if pending.socket ~= nil then
   rec.sockets[#rec.sockets + 1] = pending.socket
   if #rec.sockets > rec.maxSockets then
    rec.maxSockets = #rec.sockets
   end
  end
  pending.consumed = true
  pending.crafted = rec
  pending.inheritedExisting = true
  pending.prevSocketCount = prevCount
  pending.prevMaxSockets = prevMax
  pending.combinedItemName = rec.itemName
 end

 local crafted = nil
 local pruned = {}
 local changed = slotActiveChanged

 local function handleGraceOrPrune(uidList)
  local newlyPruned = 0
  for _, uid in ipairs(uidList) do
   local rec = inv[uid]
   if rec then
    if forcePrune then
     pruned[#pruned + 1] = { uid = uid, itemName = rec.itemName }
     inv[uid] = nil
     newlyPruned = newlyPruned + 1
     changed = true
    elseif rec.missingSince == nil then
     local prevActive = (rec.active == nil) and true or rec.active
     rec.missingSince = now
     rec.active = false
     rec.slot = nil
     if prevActive then changed = true end
     Trace.log("economy", 1, "SNOWFLAKE_DROP_GRACE", "player=" .. tostring(playerId), uid, tostring(rec.itemName), "grace=" .. tostring(Snowflakes.DROP_GRACE_SEC))
    elseif now < rec.missingSince then
     rec.missingSince = now
     rec.active = false
     rec.slot = nil
    elseif (now - rec.missingSince) >= Snowflakes.DROP_GRACE_SEC then
     pruned[#pruned + 1] = { uid = uid, itemName = rec.itemName }
     inv[uid] = nil
     newlyPruned = newlyPruned + 1
     changed = true
    else
     rec.active = false
     rec.slot = nil
    end
   end
  end
  if newlyPruned > 0 then
   Trace.log("economy", 1, "SNOWFLAKE_RECONCILE_PRUNE", "player=" .. tostring(playerId), "count=" .. tostring(newlyPruned))
  end
 end

 if #missingUids > 0 then
  local chosen = nil
  local canInherit = false
  if allowCombine then
   chosen = findCombineCandidate()
   if chosen then
    if onlyUidSet ~= nil then
     canInherit = true
    elseif #missingUids >= 2 then
     canInherit = true
    elseif pending ~= nil then
     canInherit = true
    elseif opts.combinedItemName ~= nil and opts.combinedItemName == chosen.itemName then
     canInherit = true
    else
     for _, uid in ipairs(missingUids) do
      local rec = inv[uid]
      if rec and rec.itemName ~= chosen.itemName then
       canInherit = true
       break
      end
     end
    end
   end
  end
  if canInherit and chosen then
   crafted = Snowflakes.craftInherit(playerId, chosen.itemName, missingUids, { entindex = chosen.entindex, slot = chosen.slot })
   trackedEntIdx[chosen.entindex] = crafted.uid
   if allowCombine and pending and not pending.consumed then
    applyPendingToCrafted(crafted)
   end
   changed = true
   Trace.log("economy", 1, "SNOWFLAKE_RECONCILE_CRAFT", "player=" .. tostring(playerId), chosen.itemName, "consumed=" .. tostring(#missingUids))
  else
   handleGraceOrPrune(missingUids)
  end
 end

 if #graceHoldUids > 0 then
  handleGraceOrPrune(graceHoldUids)
 end

 -- Synchronous dota_item_combined during AddItemByName when no tracked component was consumed
 -- (e.g., bought component combined with untracked items, or combined item missing from slots 0..14).
 if allowCombine and pending and not pending.consumed and not crafted then
  local chosen = findCombineCandidate()
  if chosen then
   crafted = Snowflakes.registerItem(playerId, chosen.itemName, pending.socket, {
    entindex = chosen.entindex,
    slot = chosen.slot,
    maxSockets = 1,
   })
   trackedEntIdx[chosen.entindex] = crafted.uid
   pending.consumed = true
   pending.crafted = crafted
   pending.inheritedExisting = false
   pending.combinedItemName = chosen.itemName
   changed = true
   Trace.log("economy", 1, "SNOWFLAKE_PENDING_BUY_COMBINE", "player=" .. tostring(playerId), chosen.itemName)
  elseif pending.socket and pending.socket.kind == "snowflake" and type(Snowflakes.addToStash) == "function" then
   local st = Snowflakes.addToStash(playerId, pending.socket)
   if st then
    pending.consumed = true
    pending.stashed = true
    pending.stashEntry = st
    changed = true
    Trace.log("economy", 1, "SNOWFLAKE_PENDING_BUY_STASH", "player=" .. tostring(playerId), tostring(pending.socket.flakeId))
   end
  elseif pending.socket and pending.socket.kind == "negative" then
   -- Preserve standalone negative on fallback combine (never silently cleanse!).
   crafted = Snowflakes.registerItem(playerId, opts.itemName or pending.itemName, pending.socket, {
    entindex = nil,
    maxSockets = 1,
   })
   if crafted then
    pending.consumed = true
    pending.crafted = crafted
    pending.combinedItemName = crafted.itemName
    changed = true
    Trace.log("economy", 1, "SNOWFLAKE_PENDING_BUY_NEG_PRESERVE", "player=" .. tostring(playerId), tostring(pending.socket.negativeId or pending.socket.label))
   end
  end
 end

 local nextSeen = {}
 for _, entry in ipairs(liveList) do
  if trackedEntIdx[entry.entindex] == nil then
   nextSeen[entry.entindex] = true
  end
 end
 Snowflakes.seenUntracked[playerId] = nextSeen
 if onlyUidSet == nil then
  Snowflakes.lastReconcileAt[playerId] = now
 end

 if changed then
  Snowflakes.applyToHero(playerId, hero)
 end
 return { changed = changed, crafted = crafted, pruned = pruned }
end

-- R6 §13.22 Automatic In-Place Transformation when hero acquires a personal gift!
-- Preserves exact rarity and any attached defect while swapping to the gift-aligned snowflake
-- across BOTH socketed items and stashed snowflakes (H5).
function Snowflakes.onGiftAcquired(playerId, giftIndex, hero)
 local inv = Snowflakes.playerItems[playerId]
 local stash = Snowflakes.playerStash[playerId]
 if not inv and not stash then return 0 end
 local transformed = 0
 local invTransformed = 0
 local function tryTransform(sock)
  if sock and sock.kind == "snowflake" and sock.flakeId then
   local repMap = Data.AUTO_REPLACE[sock.flakeId]
   local newId = repMap and repMap[giftIndex]
   if newId then
    local newDef = Snowflakes.getById(newId)
    if newDef and not Snowflakes.isExcludedInR7(newId) and (not hero or newDef.hero == hero) then
     local oldId = sock.flakeId
     local r = Data.RARITY_BY_ID[sock.rarity or "common"] or Data.RARITIES[1]
     sock.flakeId = newDef.id
     sock.statKey = newDef.statKey
     sock.label = newDef.label
     sock.value = Snowflakes.computeValue(newDef, sock.rarity)
     sock.secondary = newDef.secondary and newDef.secondary[r.tier] or nil
     transformed = transformed + 1
     Trace.log("economy", 1, "SNOWFLAKE_AUTO_REPLACE", "player=" .. tostring(playerId), oldId .. "->" .. newId, "rarity=" .. sock.rarity)
     return true
    end
   end
  end
  return false
 end
 if inv then
  for _, item in pairs(inv) do
   for _, sock in ipairs(item.sockets or {}) do
    if tryTransform(sock) then
     invTransformed = invTransformed + 1
    end
   end
  end
 end
 if stash then
  for _, entry in ipairs(stash) do
   tryTransform(entry)
  end
 end
 if invTransformed > 0 then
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
  local maxSockets = math.max(1, math.floor(tonumber(rec.maxSockets) or 1))
  if #rec.sockets >= maxSockets then
   return false, "socket_limit"
  end
  rec.sockets[#rec.sockets + 1] = sock
  table.remove(stash, idx)
  refreshBoundHero(pid)
  Trace.log("economy", 1, "SNOWFLAKE_SOCKET", "player=" .. tostring(pid), entry.flakeId, targetItemUid, tostring(entry.rarity))
  return true, "ok"
 end
 return false, "invalid_kind"
end

function Snowflakes.aggregateStats(playerId, hero)
 -- KB §15.3 (C2): item passive_amp boosts ONLY the amplified item's positive passive stats,
 -- tracked per item in itemPassiveAmp and summed in itemPassiveBonus for modifier_wc_snowflakes.
 -- Hero ability snowflakes in totals.stats are NEVER multiplied by passiveAmpPct.
 -- KB §14.1 (H9): tracked items with entindex (or explicit numeric slot) only contribute inside slots 0..(5 + extraBackpackSlots).
 local totals = { stats = {}, defects = {}, passiveAmpPct = 0, itemPassiveAmp = {}, itemPassiveBonus = {}, snowflakeCount = 0 }
 local inv = Snowflakes.playerItems[playerId] or {}
 local extra = getExtraBackpackSlots(playerId)
 local targetHero = hero
 if targetHero == nil then targetHero = Snowflakes.playerHeroes[playerId] end
 local slotByEnt = resolveLiveSlotMap(targetHero)
 for uid, item in pairs(inv) do
  if isItemActive(item, slotByEnt, extra) then
   local amp = item.passiveAmpPct or 0
   totals.passiveAmpPct = totals.passiveAmpPct + amp
   if amp > 0 then
    totals.itemPassiveAmp[uid] = amp
    local itemBonus = computeItemPassiveBonus(item.itemName, amp)
    if itemBonus then
     for modField, delta in pairs(itemBonus) do
      totals.itemPassiveBonus[modField] = (totals.itemPassiveBonus[modField] or 0) + delta
     end
    end
   end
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
 end
 return totals
end

function Snowflakes.getStat(pid, statKey, hero)
 if not statKey then return 0 end
 local agg = Snowflakes.aggregateStats(pid, hero)
 local raw = agg.stats[statKey]
 if raw == nil then return 0 end
 return raw
end

function Snowflakes.computeModifierPayload(pid, hero)
 local agg = Snowflakes.aggregateStats(pid, hero)
 local payload = { flakeCount = agg.snowflakeCount or 0 }
 for _, field in ipairs(MOD_FIELDS) do
  payload[field] = 0
 end
 for k, v in pairs(agg.stats) do
  local field = STAT_TO_MOD_FIELD[k]
  if not field and Data.PERSONAL_BY_ID["sf_"..k] then payload[k]=tonumber(v) or 0 end
  if field then
   payload[field] = payload[field] + (tonumber(v) or 0)
  end
 end
 for k, v in pairs(agg.defects) do
  local field = STAT_TO_MOD_FIELD[k]
  if field then
   payload[field] = payload[field] + (tonumber(v) or 0)
  end
 end
 for field, delta in pairs(agg.itemPassiveBonus or {}) do
  if payload[field] ~= nil then
   payload[field] = payload[field] + (tonumber(delta) or 0)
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
 local payload, hasAny = Snowflakes.computeModifierPayload(pid, hero)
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

function Snowflakes.serializePlayer(pid, hero)
 local agg = Snowflakes.aggregateStats(pid, hero)
 local extra = getExtraBackpackSlots(pid)
 local targetHero = hero
 if targetHero == nil then targetHero = Snowflakes.playerHeroes[pid] end
 local slotByEnt = resolveLiveSlotMap(targetHero)
 local heroStats = {}
 for k, v in pairs(agg.stats) do
  heroStats[k] = v
 end
 local items = {}
 local inv = Snowflakes.playerItems[pid] or {}
 for _, uid in ipairs(sortItemUids(inv)) do
  local rec = inv[uid]
  local active, slot = isItemActive(rec, slotByEnt, extra)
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
   entindex = rec.entindex,
   slot = slot,
   active = active and true or false,
   missingSince = rec.missingSince,
   maxSockets = math.max(1, math.floor(tonumber(rec.maxSockets) or 1)),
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
   stats = heroStats,
   rawStats = agg.stats,
   defects = agg.defects,
   passiveAmpPct = agg.passiveAmpPct,
   itemPassiveAmp = agg.itemPassiveAmp,
   itemPassiveBonus = agg.itemPassiveBonus,
   snowflakeCount = agg.snowflakeCount,
  },
  items = items,
  stash = stash,
 }
end

return Snowflakes
