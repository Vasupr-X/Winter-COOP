-- Tactical Pack Coordinator AI for the 16 Unkillable Evacuation Greevils (R6 §16.5-§16.7).
-- Manages latch-slot reservations (hard cap 4/hero), dynamic tactical roles
-- (pursuer, interceptor, flanker, rescuer_harasser), staggered jumps,
-- reaction to the revealed safe room, and strict zero future-input cheating.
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

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function normalize2D(dx, dy)
 local len = math.sqrt(dx * dx + dy * dy)
 if len < 0.001 then return 1, 0 end
 return dx / len, dy / len
end

function GreevilAI.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(GreevilAI.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  cfg = cfg,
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

function GreevilAI:getLatchedCount(heroKey)
 local slots = self.latchedByHero[heroKey]
 if not slots then return 0 end
 local n = 0
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] ~= nil then n = n + 1 end
 end
 return n
end

function GreevilAI:allocateLatchSlot(heroKey, greevilId)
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
 local slots = self.latchedByHero[heroKey]
 if not slots then return end
 for i = 1, self.cfg.maxLatchedPerHero do
  if slots[i] == greevilId then
   slots[i] = nil
  end
 end
end

function GreevilAI:releaseAllForHero(heroKey)
 self.latchedByHero[heroKey] = nil
end

function GreevilAI:updateHeroVelocities(heroes, now)
 for _, h in ipairs(heroes or {}) do
  local hk = h.key
  local prev = self.heroPrevPos[hk]
  if prev and now > prev.t then
   local dt = math.max(0.05, now - prev.t)
   self.heroVelocity[hk] = {
    vx = ((h.pos.x or 0) - prev.x) / dt,
    vy = ((h.pos.y or 0) - prev.y) / dt,
   }
  else
   self.heroVelocity[hk] = { vx = 0, vy = 0 }
  end
  self.heroPrevPos[hk] = { x = h.pos.x or 0, y = h.pos.y or 0, t = now }
 end
end

-- Assign tactical pack roles and compute actions for all free Greevils.
-- greevils: list of { id, pos, state, stunnedUntil, nextJumpAt, latchedHeroKey }
-- heroes: list of { key, pos, alive, inSafeRoom, isRescuing }
-- safeRoomPos: { x, y, z }
function GreevilAI:planTick(greevils, heroes, safeRoomPos, now)
 self:updateHeroVelocities(heroes, now)
 local activeHeroes = {}
 local rescuers = {}
 for _, h in ipairs(heroes or {}) do
  if h.alive and not h.inSafeRoom then
   activeHeroes[#activeHeroes + 1] = h
   if h.isRescuing then rescuers[#rescuers + 1] = h end
  end
 end

 local commands = {}
 if #activeHeroes == 0 then return commands end

 -- Sort eligible heroes prioritizing ones closest to safe room with free latch slots
 local freeList = {}
 for _, g in ipairs(greevils or {}) do
  if g.state == "free" and (g.stunnedUntil or 0) <= now then
   freeList[#freeList + 1] = g
  end
 end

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
     local dRoom = safeRoomPos and dist2D(h.pos, safeRoomPos) or 2000
     local load = assignedCount[h.key] or 0
     -- Prioritize heroes closer to escaping or closer to this Greevil, while spreading pack load
     local score = (3000 - dG) * 0.6 + (4500 - dRoom) * 0.5 - load * 420
     if score > bestScore then
      bestScore = score
      targetH = h
     end
    end
   end
  end

  if targetH then
   assignedCount[targetH.key] = (assignedCount[targetH.key] or 0) + 1
   local d = dist2D(g.pos, targetH.pos)
   local canJump = d <= self.cfg.jumpTriggerDist
    and (g.nextJumpAt or 0) <= now
    and (now - (self.heroLastJumpAt[targetH.key] or -10)) >= self.cfg.perHeroJumpStagger

   if canJump then
    local vel = self.heroVelocity[targetH.key] or { vx = 0, vy = 0 }
    local leadT = (role == "interceptor") and 0.35 or 0.15
    local aimX = targetH.pos.x + vel.vx * leadT
    local aimY = targetH.pos.y + vel.vy * leadT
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
    local dest = { x = targetH.pos.x, y = targetH.pos.y, z = targetH.pos.z or 0 }
    if role == "interceptor" and safeRoomPos then
     local dx, dy = normalize2D(safeRoomPos.x - targetH.pos.x, safeRoomPos.y - targetH.pos.y)
     dest.x = targetH.pos.x + dx * 380
     dest.y = targetH.pos.y + dy * 380
    elseif role == "flanker" then
     local vel = self.heroVelocity[targetH.key] or { vx = 1, vy = 0 }
     local vx, vy = normalize2D(vel.vx, vel.vy)
     local side = (idx % 2 == 0) and 1 or -1
     dest.x = targetH.pos.x + (-vy * side) * self.cfg.flankOffsetDist
     dest.y = targetH.pos.y + (vx * side) * self.cfg.flankOffsetDist
    end
    commands[g.id] = {
     action = "move",
     role = role,
     targetHeroKey = targetH.key,
     pos = dest,
    }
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
