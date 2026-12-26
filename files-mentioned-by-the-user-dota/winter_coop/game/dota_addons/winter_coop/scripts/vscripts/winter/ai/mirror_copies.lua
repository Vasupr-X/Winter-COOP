-- Final Boss: Mirror Copies (R6 §2.5 & 02_PLAYER_DOUBLES.md).
-- 3-layer separation:
--   1. Identity / BuildSnapshot -> independent enemy-side hero entity (ZERO shared handles / player-slot rights)
--   2. CombatPolicy -> legal hero ability/item/attack/kite/peel action generator
--   3. StyleProfile Utility AI -> score = baseline + styleDeviation + continuity + teamSignal - risk
--      + observed reaction delay + short-lived Team Request Board.
local ArenaCfg = require("winter.arena_cfg")
local Profiler = require("winter.ai.player_profiler")
local Registry = require("winter.encounters.registry")
local RNG = require("winter.rng")
local Trace = require("winter.trace")

local Mirror = {}

Mirror.ASSETS = {
 spawnFx = "particles/items2_fx/teleport_end.vpcf",
 ringFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundSpawn = "Hero_Muerta.Ofrenda.Spawn",
}

Mirror.CFG = {
 decisionInterval = 0.20,
 requestTTL = 2.5,
 peelRequestCooldown = 1.5,
 styleWeight = 1.45,
 continuityBonus = 0.18,
 teamSignalWeight = 0.40,
 riskWeight = 0.55,
 duration = 360,
}

local function isAlive(u)
 return u and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function getHpPct(u)
 if not u then return 0 end
 if u.GetHealthPercent then return u:GetHealthPercent() end
 if u.GetHealth and u.GetMaxHealth then
  local mx = u:GetMaxHealth() or 0
  return mx > 0 and ((u:GetHealth() or 0) / mx) * 100 or 0
 end
 return u.hpPct or 100
end

local function isUnitHardCCed(u)
 if not u then return true end
 if u.IsStunned and u:IsStunned() then return true end
 if u.IsHexed and u:IsHexed() then return true end
 if u.IsChanneling and u:IsChanneling() then return true end
 return false
end

local function isUnitSilenced(u)
 return u ~= nil and u.IsSilenced ~= nil and u:IsSilenced() == true
end

local function getBehaviorInt(ab)
 if not ab then return 0 end
 if ab.GetBehaviorInt then
  local ok, val = pcall(ab.GetBehaviorInt, ab)
  if ok and type(val) == "number" then return val end
 end
 if ab.GetBehavior then
  local ok, val = pcall(ab.GetBehavior, ab)
  if ok then
   if type(val) == "number" then return val end
   if type(val) == "userdata" then
    local okNum, num = pcall(tonumber, val)
    if okNum and type(num) == "number" then return num end
   end
  end
 end
 return 0
end

local function getTargetTeam(ab)
 if not ab or not ab.GetAbilityTargetTeam then return nil end
 local ok, val = pcall(ab.GetAbilityTargetTeam, ab)
 if ok and type(val) == "number" then return val end
 return nil
end

local function getAbilityManaCost(ab)
 if not ab or not ab.GetManaCost then return 0 end
 local ok, mc = pcall(ab.GetManaCost, ab, -1)
 if ok and type(mc) == "number" then return mc end
 ok, mc = pcall(ab.GetManaCost, ab)
 if ok and type(mc) == "number" then return mc end
 return 0
end

local function hasBit(mask, flag)
 if not bit or not bit.band or type(mask) ~= "number" or type(flag) ~= "number" or flag == 0 then
  return false
 end
 return bit.band(mask, flag) ~= 0
end

local function isCastableCandidate(u, ab, isItem)
 if not ab or (ab.IsNull and ab:IsNull()) then return false, 0 end
 if ab.IsHidden and ab:IsHidden() then return false, 0 end
 if ab.IsActivated and not ab:IsActivated() then return false, 0 end
 if ab.IsPassive and ab:IsPassive() then return false, 0 end
 if not isItem and (ab.GetLevel and ab:GetLevel() or 0) < 1 then return false, 0 end
 if ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining() > 0 then return false, 0 end
 if ab.IsCooldownReady and not ab:IsCooldownReady() then return false, 0 end
 if u and u.GetMana then
  local manaCost = getAbilityManaCost(ab)
  if manaCost > 0 and (u:GetMana() or 0) < manaCost then return false, 0 end
 end
 if ab.IsFullyCastable and not ab:IsFullyCastable() then return false, 0 end
 local beh = getBehaviorInt(ab)
 if hasBit(beh, DOTA_ABILITY_BEHAVIOR_PASSIVE) or hasBit(beh, DOTA_ABILITY_BEHAVIOR_TOGGLE) then
  return false, beh
 end
 return true, beh
end

local function getAbilityNameSafe(ab)
 if not ab then return "" end
 if ab.GetAbilityName then return ab:GetAbilityName() or "" end
 if ab.GetName then return ab:GetName() or "" end
 return ""
end

local CONTROL_PATTERNS = {
 "stun", "storm_bolt", "chaos_bolt", "hook", "hex", "gust", "fissure",
 "shackle", "impale", "frostbite", "sleep", "silence", "roar", "ravage",
 "black_hole", "chronosphere", "tornado", "cyclone", "sheepstick", "orchid", "abyssal",
}

local DEFENSIVE_PATTERNS = {
 "shield", "heal", "warcry", "shift", "tether", "armor", "guard", "barrier",
 "shell", "grave", "borrowed_time", "black_king_bar", "ghost", "glimmer",
 "mekansm", "guardian_greaves", "pipe", "crimson", "lotus",
}

local function matchAnyPattern(name, list)
 for _, pat in ipairs(list) do
  if string.find(name, pat, 1, true) then return true end
 end
 return false
end

local function getItemCastWeight(countsByAction, abName)
 local best = 0
 for _, key in ipairs({ "cast_control", "cast_defensive", "cast_damage" }) do
  local bucket = countsByAction and countsByAction[key]
  local w = bucket and bucket[abName] or 0
  if w > best then best = w end
 end
 return best
end

local function classifyAbilityAction(ab, abName, countsByAction)
 local bestKey, bestW = nil, 0
 for _, key in ipairs({ "cast_control", "cast_defensive", "cast_damage" }) do
  local bucket = countsByAction and countsByAction[key]
  local w = bucket and bucket[abName] or 0
  if w > bestW then bestKey, bestW = key, w end
 end
 if bestKey then return bestKey end
 if matchAnyPattern(abName, CONTROL_PATTERNS) then return "cast_control" end
 if matchAnyPattern(abName, DEFENSIVE_PATTERNS) then return "cast_defensive" end
 local tt = getTargetTeam(ab)
 if tt and hasBit(tt, DOTA_UNIT_TARGET_TEAM_FRIENDLY) and not hasBit(tt, DOTA_UNIT_TARGET_TEAM_ENEMY) then
  return "cast_defensive"
 end
 return "cast_damage"
end

local function getItemSlots()
 local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16 -- unverified vs live Valve slot constant if global missing
 return { 0, 1, 2, 3, 4, 5, neutralSlot }
end

local function pruneTeamBoard(teamBoard, now)
 if type(teamBoard) ~= "table" then return end
 for i = #teamBoard, 1, -1 do
  local req = teamBoard[i]
  if not req or (req.expiresAt or 0) <= now then
   table.remove(teamBoard, i)
  end
 end
end

local function postTeamRequest(teamBoard, fromId, kind, now, cooldownMap, cooldownSec)
 if type(teamBoard) ~= "table" or not fromId or not kind then return false end
 pruneTeamBoard(teamBoard, now)
 for _, req in ipairs(teamBoard) do
  if req.fromId == fromId and req.kind == kind and req.expiresAt > now then
   return false
  end
 end
 if cooldownMap and now < (cooldownMap[kind] or 0) then
  return false
 end
 teamBoard[#teamBoard + 1] = {
  fromId = fromId,
  kind = kind,
  expiresAt = now + Mirror.CFG.requestTTL,
 }
 if cooldownMap and cooldownSec and cooldownSec > 0 then
  cooldownMap[kind] = now + cooldownSec
 end
 return true
end

local function copyPlainValue(v, seen)
 local t = type(v)
 if t == "number" or t == "string" or t == "boolean" then return v end
 if t ~= "table" then return nil end
 if v.IsNull or v.GetAbsOrigin then return nil end -- never retain entity/modifier handles
 seen = seen or {}
 if seen[v] then return nil end
 seen[v] = true
 local out = {}
 for k, val in pairs(v) do
  local kt = type(k)
  if kt == "number" or kt == "string" then
   local copied = copyPlainValue(val, seen)
   if copied ~= nil then out[k] = copied end
  end
 end
 seen[v] = nil
 return out
end

local function captureGiftFlags(hero, playerId)
 if hero and type(hero.wcGifts) == "table" then
  return copyPlainValue(hero.wcGifts) or {}
 end
 local giftsMod = package.loaded["winter.gifts"]
 local mod = giftsMod and giftsMod.mods and playerId ~= nil and giftsMod.mods[playerId] or nil
 if mod and type(mod.on) == "table" then
  return copyPlainValue(mod.on) or {}
 end
 if hero and hero.FindModifierByName then
  local hm = hero:FindModifierByName("modifier_winter_gifts")
  if hm and type(hm.on) == "table" then
   return copyPlainValue(hm.on) or {}
  end
 end
 return {}
end

function Mirror.getAbilityReadiness(u, summary)
 local readiness = {
  hasDamageReady = false,
  hasControlReady = false,
  hasDefensiveReady = false,
 }
 if not isAlive(u) or isUnitHardCCed(u) or isUnitSilenced(u) then
  return readiness
 end
 local countsByAction = (type(summary) == "table" and summary.castCounts) or {}
 local function inspect(ab, isItem)
  local ok = isCastableCandidate(u, ab, isItem)
  if not ok then return end
  local abName = getAbilityNameSafe(ab)
  if isItem and getItemCastWeight(countsByAction, abName) == 0 then return end
  local cls = classifyAbilityAction(ab, abName, countsByAction)
  if cls == "cast_control" then readiness.hasControlReady = true
  elseif cls == "cast_defensive" then readiness.hasDefensiveReady = true
  else readiness.hasDamageReady = true end
 end
 if u.GetAbilityCount and u.GetAbilityByIndex then
  for i = 0, u:GetAbilityCount() - 1 do
   inspect(u:GetAbilityByIndex(i), false)
  end
 end
 if u.GetItemInSlot then
  for _, slot in ipairs(getItemSlots()) do
   inspect(u:GetItemInSlot(slot), true)
  end
 end
 return readiness
end

function Mirror.precache(ctx)
 if PrecacheResource then
  PrecacheResource("particle", Mirror.ASSETS.spawnFx, ctx)
  PrecacheResource("particle", Mirror.ASSETS.ringFx, ctx)
  PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_muerta.vsndevts", ctx)
 end
 return true
end

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function getPos(u)
 if not u then return { x = 0, y = 0, z = 0 } end
 if u.GetAbsOrigin then
  local p = u:GetAbsOrigin()
  return { x = p.x, y = p.y, z = p.z }
 end
 return u.pos or { x = 0, y = 0, z = 0 }
end

-- Layer 1: Pure Build Snapshot (copies values, NEVER entity handles or player ownership).
function Mirror.captureBuildSnapshot(hero, playerId)
 local unitName = hero and (hero.GetUnitName and hero:GetUnitName() or hero.unitName) or "npc_dota_hero_sven"
 local level = hero and (hero.GetLevel and hero:GetLevel() or hero.level) or 18
 local abilities, items = {}, {}
 local neutralItem = nil
 local hasScepter, hasShard = false, false
 if hero and hero.GetAbilityCount and hero.GetAbilityByIndex then
  for i = 0, math.min(5, hero:GetAbilityCount() - 1) do
   local a = hero:GetAbilityByIndex(i)
   if a and (not a.IsNull or not a:IsNull()) then
    abilities[#abilities + 1] = { name = a:GetAbilityName(), level = a:GetLevel() }
   end
  end
 end
 if hero and hero.GetItemInSlot then
  for slot = 0, 5 do
   local it = hero:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    items[#items + 1] = getAbilityNameSafe(it)
   end
  end
  local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16 -- unverified vs live Valve slot constant if global missing
  local nit = hero:GetItemInSlot(neutralSlot)
  if nit and (not nit.IsNull or not nit:IsNull()) then
   local nName = getAbilityNameSafe(nit)
   if nName ~= "" then neutralItem = nName end
  end
 end
 if hero then
  if hero.HasScepter and hero:HasScepter() then
   hasScepter = true
  elseif hero.HasModifier and hero:HasModifier("modifier_item_ultimate_scepter_consumed") then
   hasScepter = true
  end
  if hero.HasModifier and hero:HasModifier("modifier_item_aghanims_shard") then
   hasShard = true
  end
 end
 local giftFlags = captureGiftFlags(hero, playerId)
 return {
  playerId = playerId,
  unitName = unitName,
  level = level,
  abilities = abilities,
  items = items,
  neutralItem = neutralItem,
  hasScepter = hasScepter,
  hasShard = hasShard,
  giftFlags = giftFlags,
  copiedFromOriginal = false, -- strict guarantee: no handle reference retained
 }
end

-- Spawn an independent enemy-side hero copy (DOTA_TEAM_BADGUYS, zero player control rights).
function Mirror.spawnCopyEntity(snapshot, pos)
 if not CreateUnitByName then return nil end
 local spawnPos = Vector(pos.x or 0, pos.y or 0, pos.z or 0)
 local copy = CreateUnitByName(snapshot.unitName, spawnPos, true, nil, nil, DOTA_TEAM_BADGUYS)
 if not copy or copy:IsNull() then return nil end
 local heroKey = type(snapshot.unitName) == "string" and snapshot.unitName:gsub("^npc_dota_hero_", "") or nil
 if heroKey and heroKey ~= "" then
  local okW, Wardrobe = pcall(require, "winter.wardrobe")
  if okW and type(Wardrobe) == "table" and Wardrobe.equip then
   local okE, errE = pcall(Wardrobe.equip, copy, heroKey)
   if not okE then
    Trace.log("mirror", 1, "MIRROR_EQUIP_ERR", heroKey, tostring(errE))
   end
  end
 end
 copy.winterFoe = true
 copy.boss = true
 copy.wc = "mirror_copy"
 copy.wcCategory = "boss"
 copy.wcDuo = true
 copy.wcAiPaused = true
 copy.wcMirrorOf = snapshot.playerId
 if snapshot.giftFlags and next(snapshot.giftFlags) ~= nil then
  copy.wcMirrorGiftFlags = copyPlainValue(snapshot.giftFlags)
 end
 if copy.SetControllableByPlayer then
  -- Strictly ensure no Radiant player has control rights
  for pid = 0, 3 do copy:SetControllableByPlayer(pid, false) end
 end
 if copy.HeroLevelUp then
  while copy:GetLevel() < (snapshot.level or 1) do
   local before=copy:GetLevel()
   copy:HeroLevelUp(false)
   if copy:GetLevel()<=before then break end
  end
 end
 for _, ab in ipairs(snapshot.abilities or {}) do
  local a = copy:FindAbilityByName(ab.name)
  if a and ab.level and ab.level > 0 then a:SetLevel(ab.level) end
 end
 for _, itemName in ipairs(snapshot.items or {}) do
  if copy.AddItemByName and itemName ~= "" then copy:AddItemByName(itemName) end
 end
 if snapshot.neutralItem and snapshot.neutralItem ~= "" and copy.AddItemByName then
  copy:AddItemByName(snapshot.neutralItem)
 end
 if snapshot.hasScepter and copy.AddNewModifier then
  if not (copy.HasModifier and copy:HasModifier("modifier_item_ultimate_scepter_consumed")) then
   copy:AddNewModifier(copy, nil, "modifier_item_ultimate_scepter_consumed", {})
  end
 end
 if snapshot.hasShard and copy.AddNewModifier then
  if not (copy.HasModifier and copy:HasModifier("modifier_item_aghanims_shard")) then
   copy:AddNewModifier(copy, nil, "modifier_item_aghanims_shard", {})
  end
 end
 if copy.SetHealth and copy.GetMaxHealth then copy:SetHealth(copy:GetMaxHealth()) end
 if copy.SetMana and copy.GetMaxMana then copy:SetMana(copy:GetMaxMana()) end
 return copy
end

-- Layer 2 + Layer 3: Pure-Lua Utility AI Action Scorer (deterministic & unit-testable!).
function Mirror.scoreActions(copyState, worldCtx, profiler, teamBoard)
 profiler = profiler or Profiler.shared
 local pid = copyState.profilePlayerId
 local hpPct = copyState.hpPct or 100
 local coarseCtx = hpPct < 35 and "low_hp" or (worldCtx.clustered and "clustered" or "duel")
 local dist = profiler:getActionDistribution(pid, coarseCtx, "std")
 local summary = profiler:getSummary(pid) or { preferredRange = 420, retreatHpPct = 30, reactionDelay = 0.2, targetBias = "nearest" }

 local targetDist = worldCtx.targetDist or 450
 local allyUnderFire = worldCtx.allyUnderFire == true
 local hasDamageReady = worldCtx.hasDamageReady ~= false
 local hasControlReady = worldCtx.hasControlReady ~= false
 local hasDefensiveReady = worldCtx.hasDefensiveReady == true

 -- Check active Team Request Board signals (prune expired and dedup per requester/kind)
 local boardBoost = {}
 local now = worldCtx.time or 0
 pruneTeamBoard(teamBoard, now)
 local seenReq = {}
 for _, req in ipairs(teamBoard or {}) do
  if req.expiresAt > now and req.fromId ~= copyState.id and req.kind then
   local byKind = seenReq[req.kind]
   if not byKind then
    byKind = {}
    seenReq[req.kind] = byKind
   end
   local senderKey = req.fromId ~= nil and req.fromId or "__anon"
   if not byKind[senderKey] then
    byKind[senderKey] = true
    if req.kind == "peel_request" then boardBoost.peel_ally = (boardBoost.peel_ally or 0) + 1.0 end
    if req.kind == "focus_target" then boardBoost.cast_damage = (boardBoost.cast_damage or 0) + 0.8 end
    if req.kind == "combo_setup" then boardBoost.cast_control = (boardBoost.cast_control or 0) + 0.9 end
   end
  end
 end

 local legal = {
  engage_melee = true,
  kite_range = true,
  cast_damage = hasDamageReady,
  cast_control = hasControlReady,
  cast_defensive = hasDefensiveReady,
  peel_ally = allyUnderFire,
  retreat_low_hp = hpPct <= (summary.retreatHpPct + 20),
  hold_attack = true,
 }

 local bestAction, bestScore = "hold_attack", -1e9
 local scores = {}
 for _, a in ipairs(Profiler.ACTIONS) do
  if legal[a] then
   local baseline = 0.35
   if a == "engage_melee" then
    baseline = targetDist > summary.preferredRange and 0.55 or 0.42
   elseif a == "kite_range" then
    baseline = targetDist < (summary.preferredRange - 90) and 0.60 or 0.28
   elseif a == "cast_damage" then
    baseline = 0.52
   elseif a == "cast_control" then
    baseline = 0.48
   elseif a == "cast_defensive" then
    baseline = hpPct < 55 and 0.62 or 0.22
   elseif a == "peel_ally" then
    baseline = allyUnderFire and 0.58 or 0.15
   elseif a == "retreat_low_hp" then
    baseline = hpPct <= summary.retreatHpPct and 0.72 or 0.15
   end

   local prior = Profiler.DEFAULT_PRIOR[a] or 0.125
   local styleDev = ((dist[a] or prior) - prior) * Mirror.CFG.styleWeight
   local continuity = (copyState.lastAction == a) and Mirror.CFG.continuityBonus or 0
   local teamSignal = (boardBoost[a] or 0) * Mirror.CFG.teamSignalWeight
   local risk = 0
   if a == "engage_melee" and hpPct < summary.retreatHpPct then risk = Mirror.CFG.riskWeight end
   if a == "kite_range" and targetDist > summary.preferredRange + 250 then risk = 0.35 end

   local score = baseline + styleDev + continuity + teamSignal - risk
   scores[a] = score
   if score > bestScore then
    bestScore = score
    bestAction = a
   end
  end
 end

 return bestAction, bestScore, scores, summary
end

local function selectTargetForBias(copyPos, heroes, bias)
 local best, bestMetric = nil, -1e9
 for _, h in ipairs(heroes or {}) do
  if h.alive then
   local d = dist2D(copyPos, h.pos)
   local metric = -d
   if bias == "lowest_hp" then metric = (100 - (h.hpPct or 100)) * 20 - d * 0.25
   elseif bias == "backline" then metric = d * 0.4 + (100 - (h.hpPct or 100)) * 8
   elseif bias == "peel_ally" then metric = -d * 0.9 + (h.recentDamage or 0) * 0.2 end
   if metric > bestMetric then bestMetric = metric best = h end
  end
 end
 return best
end

local function executeAction(copyStateOrEntity, action, targetHeroOrEntity, summaryOrTime)
 local isEntityArg = type(copyStateOrEntity) == "userdata"
  or (type(copyStateOrEntity) == "table" and copyStateOrEntity.entity == nil and copyStateOrEntity.IsAlive ~= nil)
 local u = isEntityArg and copyStateOrEntity or (copyStateOrEntity and copyStateOrEntity.entity)
 local isTargetEntity = type(targetHeroOrEntity) == "userdata"
  or (type(targetHeroOrEntity) == "table" and targetHeroOrEntity.entity == nil and targetHeroOrEntity.IsAlive ~= nil)
 local tEnt = isTargetEntity and targetHeroOrEntity or (targetHeroOrEntity and targetHeroOrEntity.entity)
 local summary = type(summaryOrTime) == "table" and summaryOrTime or {}
 if not isAlive(u) or isUnitHardCCed(u) or not tEnt or not isAlive(tEnt) then return false end
 if action == "cast_offense" then action = "cast_damage" end
 local uPos = getPos(u)
 local tPos = getPos(tEnt)

 if action == "retreat_low_hp" or action == "kite_range" then
  local dx = uPos.x - tPos.x
  local dy = uPos.y - tPos.y
  local len = math.max(1, math.sqrt(dx * dx + dy * dy))
  local dest = Vector(uPos.x + (dx / len) * 320, uPos.y + (dy / len) * 320, uPos.z or 0)
  if u.MoveToPosition then u:MoveToPosition(dest) end
  return true
 elseif action == "cast_damage" or action == "cast_control" or action == "cast_defensive" or action == "peel_ally" then
  local casted = false
  if not isUnitSilenced(u) then
   local counts = (summary.castCounts or {})[action == "peel_ally" and "cast_control" or action] or {}
   local options = {}
   local function consider(ab, isItem)
    local ok, beh = isCastableCandidate(u, ab, isItem)
    if not ok then return end
    local abName = getAbilityNameSafe(ab)
    local weight = counts[abName] or 0
    if isItem and weight == 0 then return end
    options[#options + 1] = { ability = ab, behavior = beh, weight = weight, index = #options }
   end
   if u.GetAbilityCount and u.GetAbilityByIndex then
    for i = 0, u:GetAbilityCount() - 1 do consider(u:GetAbilityByIndex(i), false) end
   end
   if u.GetItemInSlot then
    for _, slot in ipairs(getItemSlots()) do consider(u:GetItemInSlot(slot), true) end
   end
   table.sort(options, function(a, b)
    if a.weight == b.weight then return a.index < b.index end
    return a.weight > b.weight
   end)
   local victim = action == "cast_defensive" and u or tEnt
   local vPos = getPos(victim)
   local dist = dist2D(uPos, vPos)
   local castBonus = (u.GetCastRangeBonus and u:GetCastRangeBonus()) or 0
   for _, opt in ipairs(options) do
    local ab, beh = opt.ability, opt.behavior
    local range = 0
    if ab.GetCastRange then
     local okR, r = pcall(ab.GetCastRange, ab, u.GetAbsOrigin and u:GetAbsOrigin() or Vector(uPos.x, uPos.y, uPos.z), victim)
     if okR and type(r) == "number" then range = r end
    end
    local inRange = range <= 0 or dist <= range + castBonus
    if hasBit(beh, DOTA_ABILITY_BEHAVIOR_NO_TARGET) and u.CastAbilityNoTarget then
     u:CastAbilityNoTarget(ab, -1)
     casted = true
    elseif inRange and hasBit(beh, DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) and u.CastAbilityOnTarget then
     local wantTeam = victim == u and DOTA_UNIT_TARGET_TEAM_FRIENDLY or DOTA_UNIT_TARGET_TEAM_ENEMY
     local targetTeam = getTargetTeam(ab)
     if targetTeam == nil or hasBit(targetTeam, wantTeam) then
      u:CastAbilityOnTarget(victim, ab, -1)
      casted = true
     end
    elseif inRange and hasBit(beh, DOTA_ABILITY_BEHAVIOR_POINT) and u.CastAbilityOnPosition then
     local targetPos = victim.GetAbsOrigin and victim:GetAbsOrigin() or Vector(vPos.x, vPos.y, vPos.z)
     u:CastAbilityOnPosition(targetPos, ab, -1)
     casted = true
    end
    if casted then break end
   end
  end
  if not casted and u.MoveToTargetToAttack then u:MoveToTargetToAttack(tEnt) end
  return true
 else
  if u.MoveToTargetToAttack then u:MoveToTargetToAttack(tEnt) end
  return true
 end
end

Mirror.executeAction = executeAction

local function buildBossPatterns(mgr, encState, cState)
 local function runPattern(patId, actionName, boardKind, boss, hint, world)
  local now = (world and world.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
  local summary = Profiler.shared:getSummary(cState.profilePlayerId) or { targetBias = "nearest", reactionDelay = 0.20 }
  local targetH = nil
  if hint and hint.target and isAlive(hint.target) then
   targetH = { entity = hint.target, pos = getPos(hint.target), alive = true }
  else
   targetH = selectTargetForBias(getPos(cState.entity), world and world.heroes, summary.targetBias)
  end
  if boardKind and encState.mirrorState and encState.mirrorState.teamBoard then
   postTeamRequest(encState.mirrorState.teamBoard, cState.id, boardKind, now, cState.requestCooldowns, Mirror.CFG.peelRequestCooldown)
  end
  if targetH then
   cState.lastAction = actionName
   executeAction(cState, actionName, targetH, summary)
  end
  if mgr and mgr.bosses and mgr.bosses.finishAttack then
   mgr.bosses:finishAttack(boss.id, patId)
  end
 end
 local function canRun(boss)
  return isAlive(boss and boss.entity)
 end
 return {
  {
   id = "cast_offense",
   cooldown = 3.0,
   duration = 0.25,
   priority = 1.4,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("cast_offense", "cast_damage", nil, boss, hint, world) end,
  },
  {
   id = "cast_control",
   cooldown = 5.0,
   duration = 0.25,
   priority = 1.5,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("cast_control", "cast_control", nil, boss, hint, world) end,
  },
  {
   id = "peel_ally",
   cooldown = 4.0,
   duration = 0.25,
   priority = 1.2,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("peel_ally", "peel_ally", "peel_request", boss, hint, world) end,
  },
  {
   id = "focus_target",
   cooldown = 4.0,
   duration = 0.25,
   priority = 1.3,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("focus_target", "engage_melee", "focus_target", boss, hint, world) end,
  },
 }
end

function Mirror.init()
 Registry.register({
  id = "boss_mirror_copies",
  title = "Финал: Зеркальные Копии (Mirror Copies)",
  kind = "boss",
  duration = Mirror.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local ringR = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.mirrorRingRadius) or 700
   local copies = {}
   encState.mirrorState = { copies = copies, teamBoard = {} }
   local idx = 0
   for pid, h in pairs(mgr.team or {}) do
    if h and (not h.IsNull or not h:IsNull()) then
     idx = idx + 1
     local snap = Mirror.captureBuildSnapshot(h, pid)
     local ang = (idx - 1) * (math.pi * 0.5)
     local pos = { x = c.x + math.cos(ang) * ringR, y = c.y + math.sin(ang) * ringR, z = c.z or 0 }
     local copy = Mirror.spawnCopyEntity(snap, pos)
     if copy then
      copy.wcDuo = true
      copy.wcAiPaused = true
      if copy.SetRenderColor then copy:SetRenderColor(150, 195, 255) end
      local spawnVec = Vector(pos.x, pos.y, pos.z)
      local ringFx = nil
      if ParticleManager then
       local sfx = ParticleManager:CreateParticle(Mirror.ASSETS.spawnFx, PATTACH_WORLDORIGIN, nil)
       ParticleManager:SetParticleControl(sfx, 0, spawnVec)
       ParticleManager:ReleaseParticleIndex(sfx)
       ringFx = ParticleManager:CreateParticle(Mirror.ASSETS.ringFx, PATTACH_ABSORIGIN_FOLLOW, copy)
       ParticleManager:SetParticleControl(ringFx, 1, Vector(95, 1, 1))
       if mgr.trackParticle then mgr:trackParticle(ringFx) end
      end
      if EmitSoundOnLocationWithCaster then
       EmitSoundOnLocationWithCaster(spawnVec, Mirror.ASSETS.soundSpawn, copy)
      elseif copy.EmitSound then
       copy:EmitSound(Mirror.ASSETS.soundSpawn)
      end
      mgr:trackEntity(copy, "mirror_copy_" .. tostring(pid))
      if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = copy end
      local cState = {
       id = "mirror_" .. tostring(pid),
       profilePlayerId = pid,
       entity = copy,
       snapshot = snap,
       ringFx = ringFx,
       lastAction = nil,
       requestCooldowns = {},
       nextDecisionAt = GameRules:GetGameTime() + 0.5,
      }
      copies[#copies + 1] = cState
      mgr.bosses:registerBoss({
       id = cState.id,
       kind = "mirror_copy",
       entity = copy,
       meta = { localSchedule = true },
       phases = { { id = "mirror_fight", minHpPct = 0 } },
       patterns = buildBossPatterns(mgr, encState, cState),
      })
     end
    end
   end
   Trace.log("mirror", 1, "MIRROR_START", "copies=" .. #copies)
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.mirrorState
   if not st then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = (world and world.time) or GameRules:GetGameTime()
   -- Prune expired team board requests before posting or scoring
   pruneTeamBoard(st.teamBoard, now)
   local allyUnderFire = false
   for _, cs in ipairs(st.copies) do
    if not isAlive(cs.entity) then
     if cs.ringFx then
      if mgr and mgr.releaseParticle then
       mgr:releaseParticle(cs.ringFx)
      elseif ParticleManager then
       ParticleManager:DestroyParticle(cs.ringFx, false)
       ParticleManager:ReleaseParticleIndex(cs.ringFx)
      end
      cs.ringFx = nil
     end
     if not cs.wardrobeCleared and cs.entity and (not cs.entity.IsNull or not cs.entity:IsNull()) then
      cs.wardrobeCleared = true
      local okW, Wardrobe = pcall(require, "winter.wardrobe")
      if okW and type(Wardrobe) == "table" and Wardrobe.clear then
       pcall(Wardrobe.clear, cs.entity)
      end
     end
    end
    if isAlive(cs.entity) and getHpPct(cs.entity) < 42 then
     allyUnderFire = true
     cs.requestCooldowns = cs.requestCooldowns or {}
     postTeamRequest(st.teamBoard, cs.id, "peel_request", now, cs.requestCooldowns, Mirror.CFG.peelRequestCooldown)
    end
   end
   for _, cs in ipairs(st.copies) do
    if isAlive(cs.entity) and now >= cs.nextDecisionAt then
     cs.hpPct = getHpPct(cs.entity)
     local summary = Profiler.shared:getSummary(cs.profilePlayerId) or { targetBias = "nearest", reactionDelay = 0.20 }
     if isUnitHardCCed(cs.entity) then
      cs.nextDecisionAt = now + Mirror.CFG.decisionInterval
     else
      local targetH = selectTargetForBias(getPos(cs.entity), world.heroes, summary.targetBias)
      if targetH then
       local readiness = Mirror.getAbilityReadiness(cs.entity, summary)
       local action, score = Mirror.scoreActions(cs, {
        time = now,
        targetDist = dist2D(getPos(cs.entity), targetH.pos),
        allyUnderFire = allyUnderFire,
        hasDamageReady = readiness.hasDamageReady,
        hasControlReady = readiness.hasControlReady,
        hasDefensiveReady = readiness.hasDefensiveReady,
       }, Profiler.shared, st.teamBoard)
       cs.lastAction = action
       cs.lastScore = score
       -- Reaction delay models observed player latency
       cs.nextDecisionAt = now + math.max(Mirror.CFG.decisionInterval, summary.reactionDelay or 0.2)
       executeAction(cs, action, targetH, summary)
       Trace.log("mirror", 3, "MIRROR_ACT", cs.id, action, string.format("score=%.2f", score))
      end
     end
    end
   end
  end,
  onCleanup = function(mgr, encState)
   local st = encState.mirrorState
   if st and st.copies then
    for _, cs in ipairs(st.copies) do
     if cs.ringFx then
      if mgr and mgr.releaseParticle then
       mgr:releaseParticle(cs.ringFx)
      elseif ParticleManager then
       ParticleManager:DestroyParticle(cs.ringFx, false)
       ParticleManager:ReleaseParticleIndex(cs.ringFx)
      end
      cs.ringFx = nil
     end
     if not cs.wardrobeCleared and cs.entity and (not cs.entity.IsNull or not cs.entity:IsNull()) then
      cs.wardrobeCleared = true
      local okW, Wardrobe = pcall(require, "winter.wardrobe")
      if okW and type(Wardrobe) == "table" and Wardrobe.clear then
       pcall(Wardrobe.clear, cs.entity)
      end
     end
    end
   end
   encState.mirrorState = nil
  end,
 })
end

return Mirror
