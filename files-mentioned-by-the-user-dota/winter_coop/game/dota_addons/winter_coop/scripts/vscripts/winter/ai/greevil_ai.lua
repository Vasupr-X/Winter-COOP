-- Tactical Pack Coordinator AI for the 16 Unkillable Evacuation Greevils (R6 §16.5-§16.7).
-- Manages latch-slot reservations (hard cap 4/hero), dynamic tactical roles
-- (pursuer, interceptor, flanker, rescuer_harasser), staggered jumps,
-- reaction to the revealed safe room, and strict zero future-input cheating.
local ArenaCfg = require("winter.arena_cfg")
local Trace = require("winter.trace")

local GreevilAI = {}
GreevilAI.__index = GreevilAI

GreevilAI.DEFAULTS = {
 maxLatchedPerHero = 4, -- R6 §16.6 hard cap
 jumpTriggerDist = 600, -- R6 §16.6 jump trigger distance
 jumpFixedDist = 800, -- R6 §16.6 non-homing fixed jump distance
 jumpWindup = 0.25, -- R6 §16.6 telegraph windup
 jumpSpeed = 933, -- Slark Pounce speed (~933 u/s)
 jumpCooldown = 3.2, -- [П]
 perHeroJumpStagger = 0.65, -- prevents simultaneous 4-stack leaps on 1 hero [П]
 interceptLeadTime = 0.85, -- leads using ONLY observed velocity [П]
 flankOffsetDist = 340, -- [П]
}

-- 4 distinct non-overlapping clickable offsets around a hero (NW, NE, SW, SE)
GreevilAI.LATCH_OFFSETS = {
 { x = -72, y = 72, z = 0 },
 { x = 72, y = 72, z = 0 },
 { x = -72, y = -72, z = 0 },
 { x = 72, y = -72, z = 0 },
}

local function isFiniteNum(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
 if isFiniteNum(v) then return v end
 return fallback
end

local function isValidPos(p)
 return p ~= nil and isFiniteNum(p.x) and isFiniteNum(p.y)
end

local function isValidEntity(ent)
 if ent == nil then return true end
 if (type(ent) == "userdata" or type(ent) == "table") and ent.IsNull then
  local ok, isNull = pcall(ent.IsNull, ent)
  return ok and not isNull
 end
 return true
end

local function isAliveHandle(ent)
 if ent == nil then return true end
 if not isValidEntity(ent) then return false end
 if ent.IsAlive then
  local ok, alive = pcall(ent.IsAlive, ent)
  return ok and alive == true
 end
 return true
end

local function toVec(x, y, z)
 if Vector then return Vector(x, y, z or 0) end
 return { x = x, y = y, z = z or 0 }
end

local function clampGround(p, u)
 if not isValidPos(p) then return nil end
 if GetGroundPosition then
  local ok, gp = pcall(GetGroundPosition, toVec(p.x, p.y, finiteOr(p.z, 0)), u)
  if ok and isValidPos(gp) then return gp end
 end
 return { x = p.x, y = p.y, z = finiteOr(p.z, 0) }
end

-- Fail-closed on GridNav errors and NaN/nil coordinates.
local function isNavFree(p)
 if not isValidPos(p) then return false end
 if not GridNav then return true end
 local v = toVec(p.x, p.y, finiteOr(p.z, 0))
 if GridNav.IsTraversable then
  local ok, trav = pcall(GridNav.IsTraversable, GridNav, v)
  if not ok or not trav then return false end
 end
 if GridNav.IsBlocked then
  local ok, blk = pcall(GridNav.IsBlocked, GridNav, v)
  if not ok or blk then return false end
 end
 return true
end

local function dist2D(a, b)
 if not isValidPos(a) or not isValidPos(b) then return math.huge end
 local dx = a.x - b.x
 local dy = a.y - b.y
 local d = math.sqrt(dx * dx + dy * dy)
 return isFiniteNum(d) and d or math.huge
end

local function normalize2D(dx, dy)
 if not isFiniteNum(dx) or not isFiniteNum(dy) then return 1, 0 end
 local len = math.sqrt(dx * dx + dy * dy)
 if not isFiniteNum(len) or len < 0.001 then return 1, 0 end
 return dx / len, dy / len
end

local function resolveArenaCenter(self)
 if self and isValidPos(self.arenaCenter) then return self.arenaCenter end
 local gEvac = GameRules and GameRules.WinterEvacuation
 local stCenter = gEvac and gEvac.state and gEvac.state.center
 if isValidPos(stCenter) then return stCenter end
 return { x = 0, y = 0, z = 0 }
end

local function clampToArena(self, p, refPos)
 if not isValidPos(p) then return nil end
 local c = resolveArenaCenter(self)
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local courtLim = (ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 2440
 local z = finiteOr(p.z, 0)
 if refPos == nil or (isValidPos(refPos) and math.abs(refPos.x - c.x) <= courtLim and math.abs(refPos.y - c.y) <= courtLim) then
  local clamped = ArenaCfg.clampPointToCourt(c, { x = p.x, y = p.y, z = z })
  if not isValidPos(clamped) then return nil end
  return { x = clamped.x, y = clamped.y, z = finiteOr(clamped.z, z) }
 end
 local margin = (prof and prof.combat and prof.combat.courtPlayableMargin) or 200
 local worldHalf = (prof and prof.map and prof.map.worldBoundsHalf) or 6144
 local lim = math.max(400, worldHalf - margin)
 local dx = math.max(-lim, math.min(lim, p.x - c.x))
 local dy = math.max(-lim, math.min(lim, p.y - c.y))
 return { x = c.x + dx, y = c.y + dy, z = z }
end

local function pickNavSafeMoveDest(self, role, targetPos, safeRoomPos, flankVx, flankVy, side, unit)
 local z = finiteOr(targetPos.z, 0)
 local candidates = {}
 local function pushCand(x, y)
  local c = clampToArena(self, { x = x, y = y, z = z }, targetPos)
  if c then candidates[#candidates + 1] = c end
 end

 if role == "interceptor" and isValidPos(safeRoomPos) then
  local dx, dy = normalize2D(safeRoomPos.x - targetPos.x, safeRoomPos.y - targetPos.y)
  pushCand(targetPos.x + dx * 380, targetPos.y + dy * 380)
  pushCand(targetPos.x + dx * 190, targetPos.y + dy * 190)
  pushCand(targetPos.x + (-dy) * 200, targetPos.y + dx * 200)
  pushCand(targetPos.x + dy * 200, targetPos.y + (-dx) * 200)
 elseif role == "flanker" then
  local off = finiteOr(self.cfg.flankOffsetDist, 340)
  pushCand(targetPos.x + (-flankVy * side) * off, targetPos.y + (flankVx * side) * off)
  pushCand(targetPos.x + (-flankVy * side) * (off * 0.5), targetPos.y + (flankVx * side) * (off * 0.5))
  pushCand(targetPos.x + (flankVy * side) * off, targetPos.y + (-flankVx * side) * off)
  pushCand(targetPos.x + (flankVy * side) * (off * 0.5), targetPos.y + (-flankVx * side) * (off * 0.5))
 end
 pushCand(targetPos.x, targetPos.y)
 -- Cardinal fallback offsets so pursuer/rescuer_harasser never stall if hero stands on a curb/obstruction seam.
 pushCand(targetPos.x + 120, targetPos.y)
 pushCand(targetPos.x - 120, targetPos.y)
 pushCand(targetPos.x, targetPos.y + 120)
 pushCand(targetPos.x, targetPos.y - 120)

 for _, cand in ipairs(candidates) do
  local g = clampGround(cand, unit)
  if g and isNavFree(g) then
   return { x = g.x, y = g.y, z = finiteOr(g.z, z) }
  end
 end
 return nil
end

function GreevilAI.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(GreevilAI.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  cfg = cfg,
  arenaCenter = isValidPos(opts.arenaCenter) and { x = opts.arenaCenter.x, y = opts.arenaCenter.y, z = finiteOr(opts.arenaCenter.z, 0) } or nil,
  latchedByHero = {}, -- [heroKey] = { [slotIdx 1..4] = greevilId }
  heroLastJumpAt = {}, -- [heroKey] = time
  heroPrevPos = {}, -- [heroKey] = { x, y, t } for observed velocity estimation
  heroVelocity = {}, -- [heroKey] = { vx, vy }
  roles = {}, -- [greevilId] = role string
 }, GreevilAI)
end

function GreevilAI:reset()
 self.latchedByHero = {}
 self.heroLastJumpAt = {}
 self.heroPrevPos = {}
 self.heroVelocity = {}
 self.roles = {}
end

function GreevilAI:setArenaCenter(center)
 if isValidPos(center) then
  self.arenaCenter = { x = center.x, y = center.y, z = finiteOr(center.z, 0) }
 else
  self.arenaCenter = nil
 end
end

function GreevilAI:getLatchedCount(heroKey)
 if heroKey == nil then return 0 end
 local slots = self.latchedByHero[heroKey]
 if not slots then return 0 end
 local n = 0
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] ~= nil then n = n + 1 end
 end
 return n
end

function GreevilAI:allocateLatchSlot(heroKey, greevilId)
 if heroKey == nil or greevilId == nil then return nil, nil end
 local slots = self.latchedByHero[heroKey]
 if not slots then
  slots = {}
  self.latchedByHero[heroKey] = slots
 end
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] == greevilId then return i, GreevilAI.LATCH_OFFSETS[i] end
 end
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] == nil then
   slots[i] = greevilId
   return i, GreevilAI.LATCH_OFFSETS[i]
  end
 end
 return nil, nil
end

function GreevilAI:releaseLatchSlot(heroKey, greevilId)
 if heroKey == nil or greevilId == nil then return end
 local slots = self.latchedByHero[heroKey]
 if not slots then return end
 local remaining = 0
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] == greevilId then
   slots[i] = nil
  elseif slots[i] ~= nil then
   remaining = remaining + 1
  end
 end
 if remaining == 0 then
  self.latchedByHero[heroKey] = nil
 end
end

function GreevilAI:releaseAllForHero(heroKey)
 if heroKey == nil then return end
 self.latchedByHero[heroKey] = nil
 self.heroLastJumpAt[heroKey] = nil
 self.heroPrevPos[heroKey] = nil
 self.heroVelocity[heroKey] = nil
end

function GreevilAI:updateHeroVelocities(heroes, now)
 now = finiteOr(now, 0)
 local seen = {}
 for _, h in ipairs(heroes or {}) do
  if type(h) == "table" and h.key ~= nil and h.alive ~= false and not h.inSafeRoom and isValidPos(h.pos) and isAliveHandle(h.entity) then
   local hk = h.key
   seen[hk] = true
   local prev = self.heroPrevPos[hk]
   if prev and isFiniteNum(prev.x) and isFiniteNum(prev.y) and isFiniteNum(prev.t) and now > prev.t then
    local dt = math.max(0.05, now - prev.t)
    local vx = (h.pos.x - prev.x) / dt
    local vy = (h.pos.y - prev.y) / dt
    if not isFiniteNum(vx) or not isFiniteNum(vy) then vx, vy = 0, 0 end
    self.heroVelocity[hk] = { vx = vx, vy = vy }
   else
    self.heroVelocity[hk] = { vx = 0, vy = 0 }
   end
   self.heroPrevPos[hk] = { x = h.pos.x, y = h.pos.y, t = now }
  end
 end
 -- Prune stale hero velocity/position maps for dead, removed, or escaped heroes
 for hk in pairs(self.heroPrevPos) do
  if not seen[hk] then
   self.heroPrevPos[hk] = nil
   self.heroVelocity[hk] = nil
  end
 end
 for hk in pairs(self.heroVelocity) do
  if not seen[hk] then self.heroVelocity[hk] = nil end
 end
 for hk, lastAt in pairs(self.heroLastJumpAt) do
  if not seen[hk] and (not isFiniteNum(lastAt) or now - lastAt > 30.0) then
   self.heroLastJumpAt[hk] = nil
  end
 end
end

-- Assign tactical pack roles and compute actions for all free Greevils.
-- greevils: list of { id, pos, state, stunnedUntil, nextJumpAt, latchedHeroKey }
-- heroes: list of { key, pos, alive, inSafeRoom, isRescuing }
-- safeRoomPos: { x, y, z }
function GreevilAI:planTick(greevils, heroes, safeRoomPos, now)
 now = finiteOr(now, 0)
 local safeRoom = isValidPos(safeRoomPos) and safeRoomPos or nil
 self:updateHeroVelocities(heroes, now)
 local activeHeroes = {}
 local rescuers = {}
 for _, h in ipairs(heroes or {}) do
  if type(h) == "table" and h.key ~= nil and h.alive and not h.inSafeRoom and isValidPos(h.pos) and isAliveHandle(h.entity) then
   activeHeroes[#activeHeroes + 1] = h
   if h.isRescuing then rescuers[#rescuers + 1] = h end
  end
 end

 local commands = {}
 local seenGreevils = {}
 local freeList = {}
 for _, g in ipairs(greevils or {}) do
  if type(g) == "table" and g.id ~= nil then
   seenGreevils[g.id] = true
   if g.state == "free" and isValidPos(g.pos) and isAliveHandle(g.unit) and finiteOr(g.stunnedUntil, 0) <= now then
    freeList[#freeList + 1] = g
   end
  end
 end
 for gid in pairs(self.roles) do
  if not seenGreevils[gid] then self.roles[gid] = nil end
 end

 if #activeHeroes == 0 then return commands end

 -- Reserve target assignments round-robin respecting max 4 latches per hero
 local assignedCount = {}
 for _, h in ipairs(activeHeroes) do
  assignedCount[h.key] = self:getLatchedCount(h.key)
 end

 for idx, g in ipairs(freeList) do
  local role = "pursuer"
  if #rescuers > 0 and (idx % 4 == 0) then
   role = "rescuer_harasser"
  elseif idx % 3 == 1 then
   role = "interceptor"
  elseif idx % 3 == 2 then
   role = "flanker"
  end
  self.roles[g.id] = role

  -- Pick best hero with open capacity (< 4 latched)
  local targetH = nil
  if role == "rescuer_harasser" and #rescuers > 0 then
   targetH = rescuers[((idx - 1) % #rescuers) + 1]
  end
  if not targetH or self:getLatchedCount(targetH.key) >= self.cfg.maxLatchedPerHero then
   local bestScore = -1e9
   for _, h in ipairs(activeHeroes) do
    local latched = self:getLatchedCount(h.key)
    if latched < self.cfg.maxLatchedPerHero then
     local dG = dist2D(g.pos, h.pos)
     local dRoom = safeRoom and dist2D(h.pos, safeRoom) or 2000
     local load = assignedCount[h.key] or 0
     -- Prioritize heroes closer to escaping or closer to this Greevil, while spreading pack load
     local score = (3000 - dG) * 0.6 + (4500 - dRoom) * 0.5 - load * 420
     if isFiniteNum(score) and score > bestScore then
      bestScore = score
      targetH = h
     end
    end
   end
  end

  if targetH then
   assignedCount[targetH.key] = (assignedCount[targetH.key] or 0) + 1
   local d = dist2D(g.pos, targetH.pos)
   local lastJ = finiteOr(self.heroLastJumpAt[targetH.key], -10)
   local staggerOk = (now < lastJ) or (now - lastJ) >= finiteOr(self.cfg.perHeroJumpStagger, 0.65)
   local canJump = d <= finiteOr(self.cfg.jumpTriggerDist, 600)
    and finiteOr(g.nextJumpAt, 0) <= now
    and staggerOk

   if canJump then
    local vel = self.heroVelocity[targetH.key] or { vx = 0, vy = 0 }
    local vx, vy = finiteOr(vel.vx, 0), finiteOr(vel.vy, 0)
    local leadT = (role == "interceptor") and 0.35 or 0.15
    local aimX = targetH.pos.x + vx * leadT
    local aimY = targetH.pos.y + vy * leadT
    local dirX, dirY = normalize2D(aimX - g.pos.x, aimY - g.pos.y)
    self.heroLastJumpAt[targetH.key] = now
    commands[g.id] = {
     action = "jump",
     role = role,
     targetHeroKey = targetH.key,
     dir = { x = dirX, y = dirY, z = 0 },
     distance = self.cfg.jumpFixedDist,
     windup = self.cfg.jumpWindup,
    }
   else
    local vel = self.heroVelocity[targetH.key] or { vx = 1, vy = 0 }
    local fvx, fvy = normalize2D(finiteOr(vel.vx, 1), finiteOr(vel.vy, 0))
    local side = (idx % 2 == 0) and 1 or -1
    local dest = pickNavSafeMoveDest(self, role, targetH.pos, safeRoom, fvx, fvy, side, g.unit)
    if dest then
     commands[g.id] = {
      action = "move",
      role = role,
      targetHeroKey = targetH.key,
      pos = dest,
     }
    end
   end
  end
 end

 Trace.log("greevil", 3, "PLAN", "free=" .. #freeList, "targets=" .. #activeHeroes)
 return commands
end

function GreevilAI:getDiagnostics()
 local latches = {}
 for hk, slots in pairs(self.latchedByHero) do
  latches[tostring(hk)] = self:getLatchedCount(hk)
 end
 return {
  latches = latches,
  roles = self.roles,
 }
end

return GreevilAI
