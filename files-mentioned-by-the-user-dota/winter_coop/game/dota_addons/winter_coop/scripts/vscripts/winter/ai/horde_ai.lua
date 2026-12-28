-- Group & Normal Enemy AI (HordeAI) for Winter Coop.
-- Implements 04_HORDES.md: Vermintide two-zone movement, perimeter Slot Manager
-- (inner + overflow rings, cross-target contention, TTL release, deadzone tolerance),
-- role differentiation (melee / ranged / caster / support / captain),
-- Attack Tokens for dangerous abilities, spatial bucketing & staggered time-slicing.
local Trace = require("winter.trace")

local HordeAI = {}
HordeAI.__index = HordeAI

HordeAI.DEFAULTS = {
 nearZoneRadius = 480,
 innerRingRadius = 118,
 overflowRingRadius = 225,
 hullRadius = 32,
 slotGap = 22,
 slotTTL = 2.6,
 slotMoveTolerance = 78, -- deadzone preventing micro-jitter [П]
 crossTargetMinSep = 96, -- cross-target spatial contention distance [П]
 rangedMinDist = 360,
 rangedIdealDist = 520,
 rangedMaxDist = 660,
 kiteHysteresis = 90,
 -- [TRIAL_PARAM] Dec 28 Design Delta §2.1 (Vhoul & Wolves) and §2.3 (Healer cluster)
 vhoulKiteTrigger = 250,
 vhoulRetreatDist = 350,
 vhoulAttackRange = 550,
 vhoulKiteHysteresis = 35,
 wolfPackLeash = 380,
 wolfCoverSearchRadius = 650,
 healerClusterRadius = 250,
 casterIdealDist = 620,
 supportOrbitDist = 220,
 cellSize = 300,
 maxUnitsPerSlice = 18,
 overloadThreshold = 48,
 tokenPools = {
  dangerous_ability = { cap = 2, ttl = 2.6 },
  captain_signature = { cap = 1, ttl = 3.2 },
  ranged_volley = { cap = 3, ttl = 1.8 },
 },
}

local function defaultTime()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

local function isValid(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
 if not isValid(u) then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive ~= false
end

local function getPos(u)
 if not isValid(u) then return { x = 0, y = 0, z = 0 } end
 if u.GetAbsOrigin then
  local p = u:GetAbsOrigin()
  return { x = p.x, y = p.y, z = p.z }
 end
 return u.pos or { x = 0, y = 0, z = 0 }
end

local function dist2D(a, b)
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function toVec(p)
 if Vector then return Vector(p.x or 0, p.y or 0, p.z or 0) end
 return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }
end

local FALLBACK_ANGLES_DEG = { 0, 45, -45, 90, -90, 135, -135 }

local _lastGridNavErrAt = -999
local function logGridNavErr(fnName, err)
 local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or os.clock()
 if now - _lastGridNavErrAt >= 5 then
  _lastGridNavErrAt = now
  Trace.log("horde", 1, "GRIDNAV_ERR", fnName, tostring(err))
 end
end

local function isWalkablePoint(pt)
 if not pt or type(pt.x) ~= "number" or type(pt.y) ~= "number" or pt.x ~= pt.x or pt.y ~= pt.y then return false end
 if not GridNav then return true end
 local v = toVec(pt)
 if GridNav.IsTraversable then
  local ok, trav = pcall(GridNav.IsTraversable, GridNav, v)
  if not ok then
   logGridNavErr("IsTraversable", trav)
   return false
  end
  if not trav then return false end
 end
 if GridNav.IsBlocked then
  local ok, blk = pcall(GridNav.IsBlocked, GridNav, v)
  if not ok then
   logGridNavErr("IsBlocked", blk)
   return false
  end
  if blk then return false end
 end
 return true
end

local function isWalkable(pt, origin)
 if not isWalkablePoint(pt) then return false end
 if origin and type(origin.x) == "number" and type(origin.y) == "number" and origin.x == origin.x and origin.y == origin.y then
  local mid = {
   x = (origin.x + pt.x) * 0.5,
   y = (origin.y + pt.y) * 0.5,
   z = ((origin.z or 0) + (pt.z or 0)) * 0.5,
  }
  if not isWalkablePoint(mid) then return false end
 end
 return true
end

local function pickWalkableOffset(origin, dirX, dirY, step, anglesDeg, extraOrigin)
 if not origin or type(origin.x) ~= "number" or type(origin.y) ~= "number" or origin.x ~= origin.x or origin.y ~= origin.y then
  return nil, nil
 end
 local baseAng = math.atan2(dirY, dirX)
 local list = anglesDeg or FALLBACK_ANGLES_DEG
 for i = 1, #list do
  local ang = baseAng + math.rad(list[i])
  local cand = {
   x = origin.x + math.cos(ang) * step,
   y = origin.y + math.sin(ang) * step,
   z = origin.z or 0,
  }
  if isWalkable(cand, origin) and (not extraOrigin or isWalkable(cand, extraOrigin)) then
   return cand, list[i]
  end
 end
 return nil, nil
end

local function unitKey(u)
 if not u then return "nil" end
 if type(u)=="number" or type(u)=="string" then return tostring(u) end
 if u.entindex then return tostring(u:entindex()) end
 return tostring(u.id or u)
end

-- Infer combat role from explicit unit tag or known Winter Coop enemy kinds.
function HordeAI.inferRole(u)
 if not u then return "melee" end
 if u.wcRole and u.wcRole ~= "ordinary" then return u.wcRole end
 if u.captain or u.wcCategory == "captain" then return "captain" end
 local k = tostring(u.wc or u.kind or "")
 if k == "troll_thief" or k == "tiny" or k == "hawk_main" or k == "ursa" or k == "tinker" or k == "hoodwink" or k == "megameepo" or k == "blood" or k == "prophet" then
  return "captain"
 elseif k == "troll_net" or k == "wildwing_ripper" or k == "shaman" or k == "troll_priest" or k == "treant_mage" or k == "meepo_caster" then
  return "caster"
 elseif k == "troll_healer" or k == "support" or k == "enchanter" then
  return "support"
 elseif k == "ghost" or k == "wraith" then
  -- §2.2: Ranged spirits keep collision and do NOT use Vhoul kiting.
  return "ranged_stand"
 elseif k == "vhoul" or k == "archer" or k == "harpy" or k == "troll_archer" or k == "winged_ranged" then
  return "ranged"
 end
 return "melee"
end

function HordeAI.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(HordeAI.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  cfg = cfg,
  timeFn = opts.timeFn or defaultTime,
  enabled = true,
  slots = {}, -- [targetKey] = { inner = { [idx] = rec }, overflow = { [idx] = rec } }
  unitSlot = {}, -- [uKey] = { targetKey, ring, idx, pos, expiresAt }
  tokens = {}, -- [poolName] = { [uKey] = expiresAt }
  grid = {}, -- spatial hash rebuilt per tick
  gridBuiltAt = -100,
  sliceCursor = 0,
  diagnostics = {}, -- [uKey] = last decision summary
  kiting = {}, -- [uKey] = true while backing off to exit hysteresis band
  wolfLeaders = {}, -- [uKey] = assigned living alpha snapshot key (§2.1)
  overloaded = false,
 }, HordeAI)
end

function HordeAI:reset()
 self.slots = {}
 self.unitSlot = {}
 self.tokens = {}
 self.grid = {}
 self.gridBuiltAt = -100
 self.sliceCursor = 0
 self.diagnostics = {}
 self.kiting = {}
 self.wolfLeaders = {}
 self.overloaded = false
end

function HordeAI:setEnabled(on)
 self.enabled = on == true
end

-- =========================================================================
-- Spatial Bucketing (Anti-O(N^2))
-- =========================================================================

local function cellKey(cx, cy)
 return tostring(cx) .. ":" .. tostring(cy)
end

function HordeAI:_rebuildGrid(world, now)
 if now - self.gridBuiltAt < 0.18 then return end
 self.gridBuiltAt = now
 self.grid = {}
 local cs = self.cfg.cellSize
 local enemies = (world and world.enemies) or {}
 self.overloaded = #enemies > self.cfg.overloadThreshold
 for _, e in ipairs(enemies) do
  if e.alive and e.pos and type(e.pos.x) == "number" and type(e.pos.y) == "number" then
   local cx = math.floor(e.pos.x / cs)
   local cy = math.floor(e.pos.y / cs)
   local k = cellKey(cx, cy)
   local bucket = self.grid[k]
   if not bucket then bucket = {} self.grid[k] = bucket end
   bucket[#bucket + 1] = e
  end
 end
end

function HordeAI:queryNearbyEnemies(pos, radius)
 local cs = self.cfg.cellSize
 local rCells = math.ceil((radius or 300) / cs)
 local cx0 = math.floor((pos.x or 0) / cs)
 local cy0 = math.floor((pos.y or 0) / cs)
 local out = {}
 for dx = -rCells, rCells do
  for dy = -rCells, rCells do
   local bucket = self.grid[cellKey(cx0 + dx, cy0 + dy)]
   if bucket then
    for i = 1, #bucket do
     local e = bucket[i]
     if dist2D(pos, e.pos) <= radius then
      out[#out + 1] = e
     end
    end
   end
  end
 end
 return out
end

-- =========================================================================
-- Attack Token Manager (Separate from Positioning Slots)
-- =========================================================================

function HordeAI:pruneTokens(now)
 now = now or self.timeFn()
 for poolName, holders in pairs(self.tokens) do
  for uKey, exp in pairs(holders) do
   if exp <= now then holders[uKey] = nil end
  end
 end
end

HordeAI.ROLE_TOKEN_POOL = {
 caster = "dangerous_ability",
 captain = "captain_signature",
 ranged = "ranged_volley",
}

function HordeAI:requestAttackToken(unit, poolName, now)
 now = now or self.timeFn()
 self:pruneTokens(now)
 poolName = poolName or "dangerous_ability"
 local spec = self.cfg.tokenPools[poolName]
 if not spec then return true end
 local holders = self.tokens[poolName]
 if not holders then holders = {} self.tokens[poolName] = holders end
 local uKey = unitKey(unit)
 if holders[uKey] and holders[uKey] > now then
  return true
 end
 local count = 0
 for _ in pairs(holders) do count = count + 1 end
 if count >= spec.cap then return false end
 holders[uKey] = now + spec.ttl
 return true
end

function HordeAI:requestRoleToken(unit, role, now)
 local r = role or HordeAI.inferRole(unit)
 local pool = HordeAI.ROLE_TOKEN_POOL[r]
 if not pool then return true, nil end
 return self:requestAttackToken(unit, pool, now), pool
end

function HordeAI:releaseAttackToken(unit, poolName)
 local uKey = unitKey(unit)
 if poolName then
  if self.tokens[poolName] then self.tokens[poolName][uKey] = nil end
 else
  for _, holders in pairs(self.tokens) do holders[uKey] = nil end
 end
end

-- =========================================================================
-- Vermintide Perimeter Slot Manager
-- =========================================================================

local function ringSlotCount(self, radius)
 local denom = math.max(24, 2 * self.cfg.hullRadius + self.cfg.slotGap)
 return math.max(5, math.floor((2 * math.pi * radius) / denom))
end

local function slotWorldPos(tPos, radius, idx, total)
 local angle = ((idx - 1) / math.max(1, total)) * math.pi * 2
 return {
  x = (tPos.x or 0) + math.cos(angle) * radius,
  y = (tPos.y or 0) + math.sin(angle) * radius,
  z = tPos.z or 0,
 }
end

function HordeAI:releaseSlot(unit)
 local uKey = unitKey(unit)
 local rec = self.unitSlot[uKey]
 if not rec then return end
 local tTable = self.slots[rec.targetKey]
 if tTable and tTable[rec.ring] and tTable[rec.ring][rec.idx] and tTable[rec.ring][rec.idx].uKey == uKey then
  tTable[rec.ring][rec.idx] = nil
 end
 self.unitSlot[uKey] = nil
end

function HordeAI:_pruneSlots(now)
 for uKey, rec in pairs(self.unitSlot) do
  local u = rec.unit
  local invalid = not isAlive(u) or (u.IsStunned and u:IsStunned()) or (u.IsRooted and u:IsRooted()) or rec.expiresAt <= now
  if invalid then
   local tTable = self.slots[rec.targetKey]
   if tTable and tTable[rec.ring] and tTable[rec.ring][rec.idx] and tTable[rec.ring][rec.idx].uKey == uKey then
    tTable[rec.ring][rec.idx] = nil
   end
   self.unitSlot[uKey] = nil
  end
 end
end

local function hasCrossTargetContention(self, candidatePos, ownTargetKey, world)
 if self.overloaded or not world then return false end
 for _, h in ipairs(world.heroes or {}) do
  if h.alive then
   local hk = unitKey(h.entity or h.playerId)
   if hk ~= ownTargetKey and dist2D(candidatePos, h.pos) < self.cfg.crossTargetMinSep then
    return true
   end
  end
 end
 for _, hz in ipairs(world.hazards or {}) do
  if hz.pos and dist2D(candidatePos, hz.pos) < (hz.radius or 0) + 32 then
   return true
  end
 end
 return false
end

function HordeAI:acquireSlot(unit, target, world, now)
 now = now or self.timeFn()
 self:_pruneSlots(now)
 local uKey = unitKey(unit)
 local tKey = unitKey(target)
 local uPos = getPos(unit)
 local tPos = getPos(target)

 local existing = self.unitSlot[uKey]
 if existing and existing.targetKey == tKey then
  local r = existing.ring == "inner" and self.cfg.innerRingRadius or self.cfg.overflowRingRadius
  local total = ringSlotCount(self, r)
  local updated = slotWorldPos(tPos, r, existing.idx, total)
  if isWalkable(updated) then
   existing.pos = updated
   existing.expiresAt = now + self.cfg.slotTTL
   return existing
  end
  self:releaseSlot(unit)
  existing = nil
 end
 if existing then self:releaseSlot(unit) end

 local tTable = self.slots[tKey]
 if not tTable then
  tTable = { inner = {}, overflow = {} }
  self.slots[tKey] = tTable
 end

 local rings = {
  { name = "inner", radius = self.cfg.innerRingRadius },
  { name = "overflow", radius = self.cfg.overflowRingRadius },
 }

 for _, ringSpec in ipairs(rings) do
  local total = ringSlotCount(self, ringSpec.radius)
  local bestIdx, bestDist, bestPos = nil, 1e9, nil
  for i = 1, total do
   if not tTable[ringSpec.name][i] then
    local p = slotWorldPos(tPos, ringSpec.radius, i, total)
    if isWalkable(p) and not hasCrossTargetContention(self, p, tKey, world) then
     local d = dist2D(uPos, p)
     if d < bestDist then
      bestDist = d
      bestIdx = i
      bestPos = p
     end
    end
   end
  end
  if bestIdx then
   local rec = {
    uKey = uKey,
    unit = unit,
    targetKey = tKey,
    ring = ringSpec.name,
    idx = bestIdx,
    pos = bestPos,
    expiresAt = now + self.cfg.slotTTL,
   }
   tTable[ringSpec.name][bestIdx] = rec
   self.unitSlot[uKey] = rec
   return rec
  end
 end
 return nil
end

-- =========================================================================
-- Per-Unit Role Decision
-- =========================================================================

local function getUnitAttackRange(u)
 if not isValid(u) then return nil end
 if u.Script_GetAttackRange then
  local okR, r = pcall(u.Script_GetAttackRange, u)
  if okR and type(r) == "number" and r > 0 then return r end
 end
 if u.GetAttackRange then
  local okR, r = pcall(u.GetAttackRange, u)
  if okR and type(r) == "number" and r > 0 then return r end
 end
 return nil
end

local function isFriendlyHazard(hz, unit)
 if not hz then return false end
 local uTeam = nil
 if unit and unit.GetTeamNumber then
  local okT, tm = pcall(unit.GetTeamNumber, unit)
  if okT then uTeam = tm end
 end
 local badTeam = rawget(_G, "DOTA_TEAM_BADGUYS") or 3
 local ownTeam = uTeam or badTeam
 if hz.team ~= nil and hz.team == ownTeam then return true end
 local owner = hz.owner
 if owner then
  if owner.winterFoe == true then return true end
  if owner.GetTeamNumber then
   local okO, oTeam = pcall(owner.GetTeamNumber, owner)
   if okO and oTeam == ownTeam then return true end
  end
 end
 return false
end

local function findNearestHazardEscape(uPos, world, unit)
 if not world then return nil end
 for _, hz in ipairs(world.hazards or {}) do
  if not isFriendlyHazard(hz, unit) and hz.pos and (hz.radius or 0) > 0 then
   local d = dist2D(uPos, hz.pos)
   if d < hz.radius + 45 then
    local dx = (uPos.x or 0) - (hz.pos.x or 0)
    local dy = (uPos.y or 0) - (hz.pos.y or 0)
    local len = math.max(1, math.sqrt(dx * dx + dy * dy))
    local esc = pickWalkableOffset(hz.pos, dx / len, dy / len, hz.radius + 110, FALLBACK_ANGLES_DEG, uPos)
    if esc then
     esc.z = uPos.z or 0
     return esc
    end
   end
  end
 end
 return nil
end

-- §2.1: Small wolves stay grouped around an assigned living Alpha and cleanly reassign when their Alpha dies.
function HordeAI:assignWolfLeader(unit, world)
 if not unit or not world or not world.enemies then return nil end
 local uKey = unitKey(unit)
 local curKey = self.wolfLeaders[uKey]
 local uPos = getPos(unit)
 local aliveCur = nil
 local bestAlpha, bestKey, bestDist = nil, nil, math.huge
 for _, e in ipairs(world.enemies) do
  if e and e.alive and e.kind == "alpha" and isAlive(e.entity) then
   local ek = unitKey(e.entity or e.entindex)
   if curKey ~= nil and ek == curKey then
    aliveCur = e
   end
   local d = dist2D(uPos, e.pos or getPos(e.entity))
   if d < bestDist or (d == bestDist and (bestKey == nil or ek < bestKey)) then
    bestDist = d
    bestAlpha = e
    bestKey = ek
   end
  end
 end
 if aliveCur then return aliveCur end
 if bestAlpha then
  self.wolfLeaders[uKey] = bestKey
  return bestAlpha
 end
 self.wolfLeaders[uKey] = nil
 return nil
end

function HordeAI:getWolfLeader(unit)
 return self.wolfLeaders[unitKey(unit)]
end

local function findWolfCoverBiasDir(uPos, tPos, world, searchRadius)
 if not world or not world.enemies then return nil end
 local sumX, sumY, count = 0, 0, 0
 local r = searchRadius or 650
 for _, e in ipairs(world.enemies) do
  if e and e.alive and (e.kind == "wolf" or e.kind == "alpha") and e.pos then
   local dToUnit = dist2D(uPos, e.pos)
   local dToHero = dist2D(tPos, e.pos)
   if dToUnit <= r and dToHero < dist2D(uPos, tPos) + 180 then
    sumX = sumX + e.pos.x
    sumY = sumY + e.pos.y
    count = count + 1
   end
  end
 end
 if count == 0 then return nil end
 local cx, cy = sumX / count, sumY / count
 -- Retreat behind the wolf pack centroid relative to the hero
 local dx = cx - (tPos.x or 0)
 local dy = cy - (tPos.y or 0)
 local len = math.sqrt(dx * dx + dy * dy)
 if len < 1 then return nil end
 return dx / len, dy / len
end

function HordeAI:decide(unit, target, dist, world)
 if not self.enabled or not isAlive(unit) or not isAlive(target) then return nil end
 if unit.boss then return nil end -- Bosses use BossAI / Author Script
 local now = (world and world.time) or self.timeFn()
 self:_rebuildGrid(world, now)

 local role = HordeAI.inferRole(unit)
 local uKey = unitKey(unit)
 local uPos = getPos(unit)
 local tPos = getPos(target)
 dist = dist or dist2D(uPos, tPos)
 local cmd = nil
 local reason = "default"
 local tokenGranted = nil

 -- §2.1: Small wolves follow their assigned living Alpha and adopt its target when alive.
 local effectiveTarget = target
 if unit.wc == "wolf" then
  local leader = self:assignWolfLeader(unit, world)
  if leader then
   local lPos = leader.pos or getPos(leader.entity)
   if leader.target and isAlive(leader.target) then
    effectiveTarget = leader.target
    tPos = getPos(effectiveTarget)
    dist = dist2D(uPos, tPos)
   end
   local lDist = dist2D(uPos, lPos)
   if lDist > (self.cfg.wolfPackLeash or 380) then
    local hash = 0
    for i = 1, #uKey do hash = hash + string.byte(uKey, i) end
    local ang = (hash % 8) * (math.pi * 2 / 8)
    local dst = { x = (lPos.x or 0) + math.cos(ang) * 140, y = (lPos.y or 0) + math.sin(ang) * 140, z = lPos.z or 0 }
    if isWalkable(dst) then
     cmd = { action = "move", pos = toVec(dst) }
     reason = "wolf_follow_alpha"
    end
   end
  end
 end

 -- Hazard sidestep for non-overloaded ranged/caster/support units
 if not cmd and not self.overloaded and (role == "ranged" or role == "caster" or role == "support") then
  local esc = findNearestHazardEscape(uPos, world, unit)
  if esc then
   cmd = { action = "move", pos = toVec(esc) }
   reason = "hazard_sidestep"
  end
 end

 if not cmd and role == "melee" then
  if dist <= self.cfg.nearZoneRadius then
   local slot = self:acquireSlot(unit, effectiveTarget, world, now)
   if slot then
    local slotDist = dist2D(uPos, slot.pos)
    if slot.ring == "inner" and dist <= self.cfg.innerRingRadius + 48 then
     cmd = { action = "attack", target = effectiveTarget }
     reason = "slot_inner_attack"
    elseif slotDist > self.cfg.slotMoveTolerance then
     cmd = { action = "move", pos = toVec(slot.pos) }
     reason = "slot_" .. slot.ring .. "_move"
    else
     cmd = { action = "attack", target = effectiveTarget }
     reason = "slot_hold_attack"
    end
   else
    cmd = { action = "attack", target = effectiveTarget }
    reason = "slots_full_fallback"
   end
  else
   -- Far zone: standard Dota pathing (or follow Alpha target when assigned)
   self:releaseSlot(unit)
   if effectiveTarget ~= target then
    cmd = { action = "attack", target = effectiveTarget }
    reason = "wolf_alpha_target"
   else
    cmd = nil
    reason = "far_zone_pathing"
   end
  end
 elseif not cmd and role == "ranged_stand" then
  -- §2.2: Ranged Ghosts & Wraiths keep collision and NEVER do infinite Vhoul kiting.
  self.kiting[uKey] = nil
  local atkR = getUnitAttackRange(unit) or (unit.wc == "wraith" and 520 or 450)
  if dist <= atkR then
   cmd = { action = "attack", target = target }
   reason = "spirit_ranged_hold_attack"
  else
   cmd = nil
   reason = "spirit_ranged_advance"
  end
 elseif not cmd and (role == "ranged" or role == "caster") then
  local isVhoul = (unit.wc == "vhoul")
  local minD = role == "caster" and (self.cfg.casterIdealDist - 140) or (isVhoul and (self.cfg.vhoulKiteTrigger or 250) or self.cfg.rangedMinDist)
  local maxD = role == "caster" and (self.cfg.casterIdealDist + 140) or (isVhoul and (self.cfg.vhoulAttackRange or 550) or self.cfg.rangedMaxDist)
  local atkR = getUnitAttackRange(unit)
  if atkR and atkR > 0 then
   maxD = math.min(maxD, atkR)
   if not isVhoul and minD > atkR * 0.8 then
    minD = math.max(160, atkR * 0.65)
   end
  end
  local hyst = isVhoul and (self.cfg.vhoulKiteHysteresis or 35) or (self.cfg.kiteHysteresis or 90)
  local kiteStop = isVhoul and math.min(maxD - 20, self.cfg.vhoulRetreatDist or 350) or math.min(maxD - 20, minD + hyst)
  if kiteStop < minD then kiteStop = minD end
  local isKiting = self.kiting[uKey] == true
  if dist < minD or (isKiting and dist < kiteStop) then
   self.kiting[uKey] = true
   local dx = (uPos.x or 0) - (tPos.x or 0)
   local dy = (uPos.y or 0) - (tPos.y or 0)
   local len = math.max(1, math.sqrt(dx * dx + dy * dy))
   local dirX, dirY = dx / len, dy / len
   local usingWolfCover = false
   if isVhoul then
    local bx, by = findWolfCoverBiasDir(uPos, tPos, world, self.cfg.wolfCoverSearchRadius or 650)
    if bx and by then
     dirX = dirX * 0.45 + bx * 0.55
     dirY = dirY * 0.45 + by * 0.55
     local blen = math.max(1e-3, math.sqrt(dirX * dirX + dirY * dirY))
     dirX, dirY = dirX / blen, dirY / blen
     usingWolfCover = true
    end
   end
   local desiredStep = math.min(isVhoul and 140 or 240, kiteStop - dist)
   local roomToMax = math.max(0, maxD - dist)
   local step = math.min(desiredStep, roomToMax)
   if step >= 24 then
    local pt, usedAngle = pickWalkableOffset(uPos, dirX, dirY, step, FALLBACK_ANGLES_DEG)
    if pt then
     cmd = { action = "retreat", pos = toVec(pt) }
     reason = isVhoul and (usingWolfCover and "vhoul_kite_behind_wolves" or "vhoul_kite_back") or (role .. (usedAngle == 0 and "_kite_back" or "_kite_flank"))
    else
     self.kiting[uKey] = nil
     cmd = { action = "attack", target = target }
     reason = role .. "_kite_blocked_attack"
    end
   else
    self.kiting[uKey] = nil
    cmd = { action = "attack", target = target }
    reason = role .. "_engage_band"
   end
  elseif dist <= maxD then
   self.kiting[uKey] = nil
   if role == "caster" then
    tokenGranted = self:requestRoleToken(unit, "caster", now)
    if not tokenGranted then
     -- Reposition/orbit on the standoff perimeter (or hold) until a dangerous_ability token opens.
     local dx = (uPos.x or 0) - (tPos.x or 0)
     local dy = (uPos.y or 0) - (tPos.y or 0)
     local len = math.max(1, math.sqrt(dx * dx + dy * dy))
     local side = 0
     for i = 1, #uKey do side = side + string.byte(uKey, i) end
     local sign = (side % 2 == 0) and 1 or -1
     local tx, ty = (-dy / len) * sign, (dx / len) * sign
     local pt = pickWalkableOffset(uPos, tx, ty, 120, { 0, 35, -35, 90, -90 })
     if pt and dist2D(pt, tPos) <= maxD + 40 and dist2D(pt, tPos) >= minD - 40 then
      cmd = { action = "move", pos = toVec(pt) }
      reason = "caster_wait_token_orbit"
     else
      local backStep = math.min(120, math.max(0, maxD - dist))
      local backPt = backStep >= 24 and pickWalkableOffset(uPos, dx / len, dy / len, backStep, FALLBACK_ANGLES_DEG) or nil
      if backPt then
       cmd = { action = "move", pos = toVec(backPt) }
       reason = "caster_wait_token_reposition"
      else
       cmd = { action = "hold" }
       reason = "caster_wait_token_hold"
      end
     end
    else
     cmd = { action = "attack", target = target }
     reason = "caster_engage_band"
    end
   else
    cmd = { action = "attack", target = target }
    reason = role .. "_engage_band"
   end
  else
   self.kiting[uKey] = nil
   cmd = nil
   reason = role .. "_advance"
  end
 elseif not cmd and role == "support" then
  -- §2.3: Move toward the densest wounded ally cluster (matching 250u Voodoo radius) rather than isolated backline.
  local clusterR = self.cfg.healerClusterRadius or 250
  local anchor, bestScore, bestDist = nil, 0, math.huge
  local pool = (world and world.enemies) or self:queryNearbyEnemies(uPos, 900)
  for _, ally in ipairs(pool) do
   if ally.entity ~= unit and ally.alive and ally.pos and (ally.hpPct or 100) < 95 then
    local woundedInR, missingPct = 0, 0
    for _, other in ipairs(pool) do
     if other.entity ~= unit and other.alive and other.pos and (other.hpPct or 100) < 95 then
      if dist2D(ally.pos, other.pos) <= clusterR then
       woundedInR = woundedInR + 1
       missingPct = missingPct + (100 - (other.hpPct or 100))
      end
     end
    end
    local score = woundedInR * 100 + missingPct
    local d = dist2D(uPos, ally.pos)
    if score > bestScore or (score == bestScore and d < bestDist) then
     bestScore = score
     bestDist = d
     anchor = ally
    end
   end
  end
  if not anchor then
   for _, ally in ipairs(self:queryNearbyEnemies(uPos, 900)) do
    if ally.entity ~= unit and ally.category == "captain" then anchor = ally break end
   end
  end
  if anchor and dist2D(uPos, anchor.pos) > self.cfg.supportOrbitDist and isWalkable(anchor.pos) then
   cmd = { action = "move", pos = toVec(anchor.pos) }
   reason = bestScore > 0 and "support_cluster_wounded" or "support_escort_ally"
  elseif dist < 340 then
   local dx = (uPos.x or 0) - (tPos.x or 0)
   local dy = (uPos.y or 0) - (tPos.y or 0)
   local len = math.max(1, math.sqrt(dx * dx + dy * dy))
   local pt, usedAngle = pickWalkableOffset(uPos, dx / len, dy / len, 200, FALLBACK_ANGLES_DEG)
   if pt then
    cmd = { action = "retreat", pos = toVec(pt) }
    reason = usedAngle == 0 and "support_maintain_backline" or "support_maintain_flank"
   else
    cmd = { action = "attack", target = target }
    reason = "support_kite_blocked_attack"
   end
  else
   cmd = { action = "attack", target = target }
   reason = "support_assist"
  end
 elseif not cmd and role == "captain" then
  -- Captains coordinate signature abilities via the captain_signature attack token.
  -- Granted: return nil so native combat.order executes signature ability.
  -- Denied: fall back to basic attack pressure so simultaneous bursts are throttled.
  tokenGranted = self:requestRoleToken(unit, "captain", now)
  if tokenGranted then
   cmd = nil
   reason = "captain_token_ready"
  else
   cmd = { action = "attack", target = target }
   reason = "captain_token_queued"
  end
 end

 local slot = self.unitSlot[uKey]
 self.diagnostics[uKey] = {
  role = role,
  reason = reason,
  action = cmd and cmd.action or "native",
  dist = math.floor(dist),
  slotRing = slot and slot.ring or "none",
  slotIdx = slot and slot.idx or 0,
  tokenGranted = tokenGranted,
  overloaded = self.overloaded,
  t = now,
 }
 Trace.log("horde", 3, "UNIT", uKey, "role=" .. role, "reason=" .. reason, "dist=" .. math.floor(dist))
 return cmd
end

function HordeAI:getUnitDiagnostics(unit)
 return self.diagnostics[unitKey(unit)]
end

function HordeAI:getSummary()
 local slotCount, tokenCount = 0, 0
 for _ in pairs(self.unitSlot) do slotCount = slotCount + 1 end
 for _, holders in pairs(self.tokens) do
  for _ in pairs(holders) do tokenCount = tokenCount + 1 end
 end
 local roleCounts = {}
 for _, d in pairs(self.diagnostics) do
  roleCounts[d.role] = (roleCounts[d.role] or 0) + 1
 end
 return {
  enabled = self.enabled,
  activeSlots = slotCount,
  activeTokens = tokenCount,
  overloaded = self.overloaded,
  roles = roleCounts,
 }
end

return HordeAI
