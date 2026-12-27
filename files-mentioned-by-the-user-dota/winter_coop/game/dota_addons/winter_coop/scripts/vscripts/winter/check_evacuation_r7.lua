-- Self-contained Lua 5.1 / LuaJIT behavioral test suite for Evacuation & Greevils (R7 Direction D).
-- Covers:
--   (a) 20 Hz SetContextThink lifecycle: starts on Evac.start, deduplicates on restart (gen guard),
--       stops cleanly on Evac.cleanup, and Evac.tick is idempotent via lastTickAt (no double-stepping).
--   (b) stepJump stops cleanly at GridNav:IsBlocked / not IsTraversable / steep cliff (>110u),
--       and refuses to latch onto heroes inside ANY safe room (active or inactive); latches outside.
--   (c) Safe-room ejection vector points toward non-zero Evac.state.center (falling back to origin if nil).
--   (d) Hero death outside Old Year (and null/removed hero) detaches all latched Greevils and
--       destroys/releases all latchFx particles with 0 leaks and 0 double-destroys.
--   (e) latchFx passes PATTACH_POINT_FOLLOW + "attach_hitloc" (never "") on CP0 and CP1.

local function makeVec(x, y, z)
 local v = { x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function installMockEnv()
 local savedGlobals = {}
 local globalKeys = {
  "Vector", "GetGroundPosition", "FindClearSpaceForUnit", "GridNav",
  "ParticleManager", "CreateUnitByName", "UTIL_Remove", "GameRules",
  "DOTA_TEAM_BADGUYS", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_POINT_FOLLOW",
  "PATTACH_WORLDORIGIN",
 }
 for _, k in ipairs(globalKeys) do
  savedGlobals[k] = rawget(_G, k)
 end

 local savedModules = {
  ["winter.evacuation"] = package.loaded["winter.evacuation"],
  ["winter.ai.greevil_ai"] = package.loaded["winter.ai.greevil_ai"],
 }

 local now = 10.0
 local nextEntIdx = 1
 local nextFxId = 1
 local particles = {} -- [id] = { path, createdAt, destroyed, released, cpCalls = {} }
 local doubleOps = {}
 local thinkRegistry = {}
 local thinkRegisterHistory = {}
 local spawnedUnits = {}
 local blockedFn = function(_) return false end
 local traversableFn = function(_) return true end
 local groundZFn = function(_) return 128 end

 local function destroyFx(id, op)
  local p = particles[id]
  if not p then
   doubleOps[#doubleOps + 1] = { id = id, op = op, reason = "unknown_id" }
   return
  end
  if op == "destroy" then
   if p.destroyed then
    doubleOps[#doubleOps + 1] = { id = id, op = op, path = p.path, reason = "double_destroy" }
    return
   end
   p.destroyed = true
  elseif op == "release" then
   if p.released then
    doubleOps[#doubleOps + 1] = { id = id, op = op, path = p.path, reason = "double_release" }
    return
   end
   p.released = true
  end
 end

 local pm = {
  CreateParticle = function(_, path, _, _)
   local id = nextFxId
   nextFxId = nextFxId + 1
   particles[id] = {
    id = id,
    path = path,
    createdAt = now,
    destroyed = false,
    released = false,
    cpCalls = {},
   }
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   local p = particles[id]
   if p then p.cpCalls[#p.cpCalls + 1] = { kind = "cp", cp = cp, val = val } end
  end,
  SetParticleControlEnt = function(_, id, cp, ent, attachType, attachName, vec, boolVal)
   local p = particles[id]
   if p then
    p.cpCalls[#p.cpCalls + 1] = {
     kind = "ent",
     cp = cp,
     ent = ent,
     attachType = attachType,
     attachName = attachName,
     vec = vec,
     boolVal = boolVal,
    }
   end
  end,
  DestroyParticle = function(_, id, _)
   destroyFx(id, "destroy")
  end,
  ReleaseParticleIndex = function(_, id)
   destroyFx(id, "release")
  end,
 }

 local function makeUnit(name, pos, opts)
  opts = opts or {}
  local entIdx = nextEntIdx
  nextEntIdx = nextEntIdx + 1
  local u = {
   _name = name,
   _entindex = entIdx,
   _pos = makeVec(pos.x, pos.y, pos.z),
   _alive = true,
   _null = false,
   _hull = opts.hull or 24,
   _mods = {},
   _orders = {},
   _sounds = {},
  }
  function u:entindex() return self._entindex end
  function u:GetUnitName() return self._name end
  function u:IsNull() return self._null end
  function u:IsAlive() return not self._null and self._alive end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(v) self._pos = makeVec(v.x, v.y, v.z) end
  function u:GetHullRadius() return self._hull end
  function u:SetForwardVector(v) self._fwd = v end
  function u:SetRenderColor() end
  function u:Stop() self._orders[#self._orders + 1] = { kind = "stop" } end
  function u:MoveToPosition(v) self._orders[#self._orders + 1] = { kind = "move", pos = v } end
  function u:EmitSound(s) self._sounds[#self._sounds + 1] = s end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:AddNewModifier(_, _, mname, _)
   local mod = {
    _name = mname,
    _owner = self,
    _stacks = 0,
    _particles = {},
    _destroyed = false,
   }
   function mod:SetStackCount(c) self._stacks = c end
   function mod:GetStackCount() return self._stacks end
   function mod:AddParticle(fxId) self._particles[#self._particles + 1] = fxId end
   function mod:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    for _, fxId in ipairs(self._particles) do
     pm:DestroyParticle(fxId, false)
     pm:ReleaseParticleIndex(fxId)
    end
    self._particles = {}
    if self._owner._mods[self._name] == self then
     self._owner._mods[self._name] = nil
    end
   end
   if self._mods[mname] then
    self._mods[mname]:Destroy()
   end
   self._mods[mname] = mod
   return mod
  end
  function u:RemoveModifierByName(mname)
   local mod = self._mods[mname]
   if mod then mod:Destroy() end
  end
  function u:Kill()
   self._alive = false
  end
  function u:ForceKill()
   self._alive = false
  end
  return u
 end

 local modeEntity = {
  SetContextThink = function(_, key, fn, delay)
   if fn == nil then
    thinkRegistry[key] = nil
   else
    local rec = { key = key, fn = fn, delay = delay, nextAt = now + (delay or 0) }
    thinkRegistry[key] = rec
    thinkRegisterHistory[#thinkRegisterHistory + 1] = rec
   end
  end,
 }

 rawset(_G, "DOTA_TEAM_BADGUYS", 3)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "PATTACH_POINT_FOLLOW", 4)
 rawset(_G, "PATTACH_WORLDORIGIN", 2)
 rawset(_G, "Vector", makeVec)
 rawset(_G, "GetGroundPosition", function(v, _)
  return makeVec(v.x, v.y, groundZFn(v))
 end)
 rawset(_G, "FindClearSpaceForUnit", function(u, pos, _)
  if u and not u:IsNull() then
   u:SetAbsOrigin(makeVec(pos.x, pos.y, pos.z))
  end
 end)
 rawset(_G, "GridNav", {
  IsTraversable = function(_, v) return traversableFn(v) end,
  IsBlocked = function(_, v) return blockedFn(v) end,
 })
 rawset(_G, "ParticleManager", pm)
 rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, _)
  local u = makeUnit(name, pos)
  spawnedUnits[#spawnedUnits + 1] = u
  return u
 end)
 rawset(_G, "UTIL_Remove", function(u)
  if u then
   u._null = true
   u._alive = false
  end
 end)
 rawset(_G, "GameRules", {
  GetGameTime = function() return now end,
  GetGameModeEntity = function() return modeEntity end,
 })

 package.loaded["winter.evacuation"] = nil
 package.loaded["winter.ai.greevil_ai"] = nil

 local function restore()
  local ev = package.loaded["winter.evacuation"]
  if ev and ev.cleanup then
   pcall(ev.cleanup, "test_restore")
  end
  for _, k in ipairs(globalKeys) do
   rawset(_G, k, savedGlobals[k])
  end
  package.loaded["winter.evacuation"] = savedModules["winter.evacuation"]
  package.loaded["winter.ai.greevil_ai"] = savedModules["winter.ai.greevil_ai"]
 end

 local function resetTerrain()
  blockedFn = function(_) return false end
  traversableFn = function(_) return true end
  groundZFn = function(_) return 128 end
 end

 local function countActiveParticles(pathFilter)
  local active = 0
  for _, p in pairs(particles) do
   if (not pathFilter or p.path == pathFilter) and (not p.destroyed or not p.released) then
    active = active + 1
   end
  end
  return active
 end

 local function getParticlesByPath(path)
  local out = {}
  for i = 1, nextFxId - 1 do
   local p = particles[i]
   if p and p.path == path then out[#out + 1] = p end
  end
  return out
 end

 local function clearFxTracking()
  particles = {}
  doubleOps = {}
  nextFxId = 1
 end

 return {
  makeUnit = makeUnit,
  setTime = function(t) now = t end,
  getTime = function() return now end,
  getThinks = function() return thinkRegistry end,
  getThinkHistory = function() return thinkRegisterHistory end,
  clearThinkHistory = function() thinkRegisterHistory = {} end,
  setBlockedFn = function(fn) blockedFn = fn end,
  setTraversableFn = function(fn) traversableFn = fn end,
  setGroundZFn = function(fn) groundZFn = fn end,
  resetTerrain = resetTerrain,
  getParticlesByPath = getParticlesByPath,
  countActiveParticles = countActiveParticles,
  getDoubleOps = function() return doubleOps end,
  clearFxTracking = clearFxTracking,
  restore = restore,
 }
end

local function assertNear(actual, expected, tol, msg)
 assert(math.abs(actual - expected) <= tol, string.format("%s (expected=%.4f, actual=%.4f, tol=%.4f)", msg, expected, actual, tol))
end

local function run()
 local env = installMockEnv()
 local ok, err = pcall(function()
  local Evac = require("winter.evacuation")

  -- -----------------------------------------------------------------------
  -- (a) 20 Hz thinker lifecycle, generation-guard dedup, idempotent tick
  -- -----------------------------------------------------------------------
  env.setTime(10.0)
  env.clearThinkHistory()
  local heroA = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128))
  local teamA = { [0] = heroA }

  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 10.0, team = teamA })
  local activeThinkCount = 0
  local evacThink = nil
  for _, rec in pairs(env.getThinks()) do
   activeThinkCount = activeThinkCount + 1
   evacThink = rec
  end
  assert(activeThinkCount == 1, "Evac.start must register exactly 1 SetContextThink thinker, got " .. activeThinkCount)
  assertNear(evacThink.delay, 0.05, 1e-6, "Evac thinker delay must be 20 Hz (0.05s)")
  local gen1Fn = evacThink.fn

  -- Restart must deduplicate active thinkers and invalidate stale gen-1 callback
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 10.0, team = teamA })
  activeThinkCount = 0
  local gen2Rec = nil
  for _, rec in pairs(env.getThinks()) do
   activeThinkCount = activeThinkCount + 1
   gen2Rec = rec
  end
  assert(activeThinkCount == 1, "Restarting Evac.start must keep exactly 1 active thinker, got " .. activeThinkCount)
  assert(gen1Fn() == nil, "Stale generation-1 thinker callback must return nil immediately after restart")

  -- Latch 4 Greevils -> Package 5 §21 constant drag speed 440 u/s toward Old Year (0, 4720)
  for i = 1, 4 do
   assert(Evac.latchGreevil(Evac.state.greevils[i], heroA, 10.0), "Failed to latch greevil " .. i)
  end
  local startY = heroA:GetAbsOrigin().y

  -- Advance 4 x 0.05s ticks (tests IEEE 754 float accumulation: 10.0 -> 10.20)
  local t = 10.0
  for step = 1, 4 do
   t = t + 0.05
   env.setTime(t)
   local nextDelay = gen2Rec.fn()
   assertNear(nextDelay, 0.05, 1e-6, "Active thinker must reschedule at 0.05s (step " .. step .. ")")
   local afterY = heroA:GetAbsOrigin().y
   assertNear(afterY, startY + 440 * 0.05 * step, 0.5, "20 Hz thinker must drag smoothly at 440 u/s on step " .. step)
  end

  -- Calling Evac.tick again at exact same timestamp (5 Hz addon_game_mode overlap) must NOT double-step
  local yBeforeOverlap = heroA:GetAbsOrigin().y
  Evac.tick(teamA, nil, nil, t)
  assertNear(heroA:GetAbsOrigin().y, yBeforeOverlap, 1e-4, "Idempotent Evac.tick at same timestamp must NOT double-step drag")

  -- Cleanup stops thinker and invalidates gen-2 callback
  Evac.cleanup("test_a")
  activeThinkCount = 0
  for _ in pairs(env.getThinks()) do activeThinkCount = activeThinkCount + 1 end
  assert(activeThinkCount == 0, "Evac.cleanup must remove the 20 Hz SetContextThink thinker")
  assert(gen2Rec.fn() == nil, "Generation-2 thinker callback must return nil after Evac.cleanup")
  assert(env.countActiveParticles() == 0, "No particles may leak after Evac.cleanup (test a)")
  assert(#env.getDoubleOps() == 0, "Zero double-destroy/release ops allowed (test a)")

  -- -----------------------------------------------------------------------
  -- (e) latchFx uses PATTACH_POINT_FOLLOW + "attach_hitloc" (never "")
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.setTime(20.0)
  local heroE = env.makeUnit("npc_dota_hero_crystal_maiden", makeVec(0, 0, 128))
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "left", now = 20.0, team = { [0] = heroE } })
  local gE = Evac.state.greevils[1]
  assert(Evac.latchGreevil(gE, heroE, 20.0))
  local latchList = env.getParticlesByPath(Evac.ASSETS.latchFx)
  assert(#latchList == 1, "Expected 1 latchFx created, got " .. #latchList)
  local cp0, cp1 = nil, nil
  for _, c in ipairs(latchList[1].cpCalls) do
   if c.kind == "ent" and c.cp == 0 then cp0 = c end
   if c.kind == "ent" and c.cp == 1 then cp1 = c end
  end
  assert(cp0 and cp0.attachType == PATTACH_POINT_FOLLOW and cp0.attachName == "attach_hitloc" and cp0.ent == gE.unit,
   "latchFx CP0 must bind to greevil unit with PATTACH_POINT_FOLLOW + 'attach_hitloc'")
  assert(cp1 and cp1.attachType == PATTACH_POINT_FOLLOW and cp1.attachName == "attach_hitloc" and cp1.ent == heroE,
   "latchFx CP1 must bind to hero with PATTACH_POINT_FOLLOW + 'attach_hitloc'")
  Evac.cleanup("test_e")
  assert(env.countActiveParticles() == 0 and #env.getDoubleOps() == 0, "Test (e) cleanup must leave 0 leaks / 0 double-destroys")

  -- -----------------------------------------------------------------------
  -- (b) Greevil jump stops at GridNav walls/cliffs & refuses latch inside ANY safe room
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.resetTerrain()
  env.setTime(30.0)
  local centerB = { x = 1000, y = 500, z = 0 }
  local heroBehindWall = env.makeUnit("npc_dota_hero_axe", makeVec(240, 0, 128))
  Evac.start({ center = centerB, safeRoomId = "left", now = 30.0, team = { [0] = heroBehindWall } })
  local gB = Evac.state.greevils[1]
  gB.unit:SetAbsOrigin(makeVec(160, 0, 128))
  gB.pos = { x = 160, y = 0, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 160, y = 0, z = 128 } }

  -- b1: GridNav:IsBlocked wall at x >= 200
  env.setBlockedFn(function(v) return v.x >= 200 end)
  env.setTime(30.05)
  Evac.tick({ [0] = heroBehindWall }, nil, nil, 30.05)
  assert(gB.unit:GetAbsOrigin().x < 200, "Greevil jump must NOT phase through GridNav:IsBlocked wall (x=" .. gB.unit:GetAbsOrigin().x .. ")")
  assert(gB.state == "free" and gB.jump == nil, "Greevil jump must terminate cleanly when hitting blocked wall")
  assert(Evac.state.ai:getLatchedCount(heroBehindWall:entindex()) == 0, "Greevil must NOT latch hero behind blocked wall")

  -- b2: GridNav:IsTraversable false at x >= 200
  env.resetTerrain()
  env.setTraversableFn(function(v) return v.x < 200 end)
  gB.unit:SetAbsOrigin(makeVec(160, 0, 128))
  gB.pos = { x = 160, y = 0, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 160, y = 0, z = 128 } }
  env.setTime(30.10)
  Evac.tick({ [0] = heroBehindWall }, nil, nil, 30.10)
  assert(gB.unit:GetAbsOrigin().x < 200 and gB.state == "free" and gB.jump == nil,
   "Greevil jump must stop cleanly at non-traversable GridNav terrain")

  -- b3: Cliff (>110u height jump) at x >= 200
  env.resetTerrain()
  env.setGroundZFn(function(v) return v.x >= 200 and 300 or 128 end)
  gB.unit:SetAbsOrigin(makeVec(160, 0, 128))
  gB.pos = { x = 160, y = 0, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 160, y = 0, z = 128 } }
  env.setTime(30.15)
  Evac.tick({ [0] = heroBehindWall }, nil, nil, 30.15)
  assert(gB.unit:GetAbsOrigin().x < 200 and gB.state == "free" and gB.jump == nil,
   "Greevil jump must stop cleanly at >110u cliff elevation jump")

  -- b4: Refuse to latch hero inside ACTIVE safe room (left: center + rooms.left.x)
  local ArenaCfg = require("winter.arena_cfg")
  local leftX = ArenaCfg.active().rooms.left.x
  local rightX = ArenaCfg.active().rooms.right.x
  env.resetTerrain()
  local heroInLeft = env.makeUnit("npc_dota_hero_lina", makeVec(1000 + leftX, 500, 128))
  gB.unit:SetAbsOrigin(makeVec(1000 + leftX - 30, 500, 128))
  gB.pos = { x = 1000 + leftX - 30, y = 500, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 1000 + leftX - 30, y = 500, z = 128 } }
  env.setTime(30.20)
  Evac.tick({ [0] = heroInLeft }, nil, nil, 30.20)
  assert(gB.state ~= "latched" and Evac.state.ai:getLatchedCount(heroInLeft:entindex()) == 0,
   "Jumping Greevil must NEVER latch a hero inside the active safe room")

  -- b5: Refuse to latch hero inside an INACTIVE safe room (right: center + rooms.right.x)
  local heroInRight = env.makeUnit("npc_dota_hero_juggernaut", makeVec(1000 + rightX, 500, 128))
  gB.unit:SetAbsOrigin(makeVec(1000 + rightX - 30, 500, 128))
  gB.pos = { x = 1000 + rightX - 30, y = 500, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 1000 + rightX - 30, y = 500, z = 128 } }
  env.setTime(30.25)
  Evac.tick({ [0] = heroInRight }, nil, nil, 30.25)
  assert(gB.state ~= "latched" and Evac.state.ai:getLatchedCount(heroInRight:entindex()) == 0,
   "Jumping Greevil must NEVER latch a hero inside ANY safe room (even inactive)")

  -- b6: Positive control - hero outside all safe rooms on flat traversable ground gets latched
  local heroOpen = env.makeUnit("npc_dota_hero_drow_ranger", makeVec(1050, 500, 128))
  gB.unit:SetAbsOrigin(makeVec(1000, 500, 128))
  gB.pos = { x = 1000, y = 500, z = 128 }
  gB.state = "jumping"
  gB.jump = { dir = { x = 1, y = 0, z = 0 }, distance = 800, traveled = 0, launchAt = 30.0, pos = { x = 1000, y = 500, z = 128 } }
  env.setTime(30.30)
  Evac.tick({ [0] = heroOpen }, nil, nil, 30.30)
  assert(gB.state == "latched" and Evac.state.ai:getLatchedCount(heroOpen:entindex()) == 1,
   "Jumping Greevil positive control: must latch hero outside all safe rooms")
  Evac.cleanup("test_b")

  -- -----------------------------------------------------------------------
  -- (c) Safe-room ejection vector points toward non-zero center (and origin if nil)
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.setTime(40.0)
  local centerC = { x = 1000, y = 500, z = 0 }
  Evac.start({ center = centerC, safeRoomId = "left", now = 40.0 })
  local roomLeft = Evac.state.safeRoom.pos
  assertNear(roomLeft.x, -3430, 1e-3, "Left room X with center=(1000,500) on inner_5280 (-4430+1000)")
  assertNear(roomLeft.y, 500, 1e-3, "Left room Y with center=(1000,500)")
  local heroC = env.makeUnit("npc_dota_hero_pudge", makeVec(roomLeft.x, roomLeft.y, 128), { hull = 24 })
  assert(Evac.latchGreevil(Evac.state.greevils[1], heroC, 40.0))
  -- Tick at same timestamp (rawDt=0) to verify pure ejection vector without drag offset
  Evac.tick({ [0] = heroC }, nil, nil, 40.0)
  local expectedEdgeX = roomLeft.x + Evac.CFG.safeRooms.left.radius + 24 + 8
  assertNear(heroC:GetAbsOrigin().x, expectedEdgeX, 1e-2, "Left room ejection must push straight along +X toward center(1000,500)")
  assertNear(heroC:GetAbsOrigin().y, 500, 1e-2, "Left room ejection Y must stay 500 (NOT pulled toward 0,0,0)")

  -- Also check bottom safe room with non-zero center
  env.setTime(41.0)
  Evac.start({ center = centerC, safeRoomId = "bottom", now = 41.0 })
  local roomBot = Evac.state.safeRoom.pos
  local heroC2 = env.makeUnit("npc_dota_hero_sven", makeVec(roomBot.x, roomBot.y, 128), { hull = 24 })
  assert(Evac.latchGreevil(Evac.state.greevils[1], heroC2, 41.0))
  Evac.tick({ [0] = heroC2 }, nil, nil, 41.0)
  assertNear(heroC2:GetAbsOrigin().x, 1000, 1e-2, "Bottom room ejection X must stay 1000 toward center(1000,500)")
  assertNear(heroC2:GetAbsOrigin().y, roomBot.y + Evac.CFG.safeRooms.bottom.radius + 24 + 8, 1e-2, "Bottom room ejection must push straight along +Y")

  -- Fallback when Evac.state.center is nil -> points toward Vector(0,0,0)
  Evac.state.center = nil
  heroC2:SetAbsOrigin(makeVec(roomBot.x, roomBot.y, 128))
  local expectedDir = (makeVec(0, 0, 0) - makeVec(roomBot.x, roomBot.y, 0)):Normalized()
  local expNilX = roomBot.x + expectedDir.x * (Evac.CFG.safeRooms.bottom.radius + 24 + 8)
  local expNilY = roomBot.y + expectedDir.y * (Evac.CFG.safeRooms.bottom.radius + 24 + 8)
  Evac.tick({ [0] = heroC2 }, nil, nil, 41.0)
  assertNear(heroC2:GetAbsOrigin().x, expNilX, 1e-2, "Fallback ejection X when center=nil must point toward (0,0,0)")
  assertNear(heroC2:GetAbsOrigin().y, expNilY, 1e-2, "Fallback ejection Y when center=nil must point toward (0,0,0)")
  Evac.cleanup("test_c")

  -- -----------------------------------------------------------------------
  -- (d) Hero death outside Old Year detaches all latched Greevils, 0 leaks / 0 double-destroys
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.setTime(50.0)
  local heroVictim = env.makeUnit("npc_dota_hero_lich", makeVec(200, 200, 128))
  local heroSurvivor = env.makeUnit("npc_dota_hero_sven", makeVec(-200, -200, 128))
  local teamD = { [0] = heroVictim, [1] = heroSurvivor }
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "left", now = 50.0, team = teamD })

  local g1, g2 = Evac.state.greevils[1], Evac.state.greevils[2]
  assert(Evac.latchGreevil(g1, heroVictim, 50.0))
  assert(Evac.latchGreevil(g2, heroVictim, 50.0))
  assert(env.countActiveParticles(Evac.ASSETS.latchFx) == 2, "Expected 2 active latchFx particles before death")
  assert(env.countActiveParticles(Evac.ASSETS.beaconFx) == 1, "Expected 1 active beaconFx particle")
  assert(heroVictim:HasModifier("modifier_wc_greevil_drag"), "Victim hero must hold modifier_wc_greevil_drag while latched")

  -- Simulate death to regular creeps (NOT Old Year delivery)
  heroVictim._alive = false
  env.setTime(50.05)
  Evac.tick(teamD, nil, nil, 50.05)

  assert(g1.state == "free" and g2.state == "free", "Both Greevils must return to state='free' after latched hero dies to creeps")
  assert(g1.latchedHero == nil and g2.latchedHero == nil, "latchedHero must be cleared on detach")
  assert(Evac.state.ai:getLatchedCount(heroVictim:entindex()) == 0, "AI latched count for dead hero must be 0")
  assert(not heroVictim:HasModifier("modifier_wc_greevil_drag"), "Dead hero drag modifier must be destroyed when all Greevils detach")
  assert(not g1.unit:HasModifier("modifier_wc_greevil_latched") and not g2.unit:HasModifier("modifier_wc_greevil_latched"),
   "Greevil latched modifiers must be removed on dead-hero detach")
  assert(env.countActiveParticles(Evac.ASSETS.latchFx) == 0, "All latchFx particles must be destroyed/released on dead-hero detach")
  assert(env.countActiveParticles(Evac.ASSETS.beaconFx) == 1, "beaconFx must remain alive until Evac.cleanup")
  assert(#env.getDoubleOps() == 0, "Dead-hero detach must have 0 double-destroy/release ops")

  -- Also verify hero removed/null from team detaches cleanly without crashing
  local g3 = Evac.state.greevils[3]
  local heroRemoved = env.makeUnit("npc_dota_hero_puck", makeVec(300, 300, 128))
  assert(Evac.latchGreevil(g3, heroRemoved, 50.05))
  assert(env.countActiveParticles(Evac.ASSETS.latchFx) == 1)
  heroRemoved._null = true
  env.setTime(50.10)
  Evac.tick({ [1] = heroSurvivor }, nil, nil, 50.10)
  assert(g3.state == "free" and g3.latchedHero == nil, "Greevil latched to removed/null hero must detach cleanly")
  assert(env.countActiveParticles(Evac.ASSETS.latchFx) == 0, "latchFx for null/removed hero must be destroyed/released")

  -- Repeated tick + cleanup must produce 0 leaks and 0 double-destroys
  env.setTime(50.15)
  Evac.tick({ [1] = heroSurvivor }, nil, nil, 50.15)
  Evac.cleanup("test_d")
  assert(env.countActiveParticles() == 0, "Zero particles may remain after Evac.cleanup (test d)")
  assert(#env.getDoubleOps() == 0, "Zero double-destroy/release ops allowed across full lifecycle (test d)")

  -- -----------------------------------------------------------------------
  -- (f) Single-clock discipline: active 20 Hz context think skips duplicate 5 Hz external Evac.tick
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.clearThinkHistory()
  env.setTime(60.0)
  local heroF = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128))
  local teamF = { [0] = heroF }
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 60.0, team = teamF })
  local thinkF = nil
  for _, rec in pairs(env.getThinks()) do thinkF = rec end
  assert(thinkF ~= nil and Evac.state.contextThinkActive == true, "Context think must be marked active on Evac.start")
  assert(Evac.latchGreevil(Evac.state.greevils[1], heroF, 60.0))

  -- Step 1 via context think at t = 60.05 -> drags 22u
  env.setTime(60.05)
  assertNear(thinkF.fn(), 0.05, 1e-6, "Context think must return 0.05s interval")
  local yAfterThink1 = heroF:GetAbsOrigin().y
  assertNear(yAfterThink1, 440 * 0.05, 0.5, "Context think step 1 must advance hero 22u")

  -- External 5 Hz call at t = 60.10 (strictly > dragTickInterval after lastTickAt!) must be skipped cleanly
  env.setTime(60.10)
  local allSafeExt, safeExt, aliveExt = Evac.tick(teamF, nil, nil, 60.10)
  assertNear(heroF:GetAbsOrigin().y, yAfterThink1, 1e-4, "External Evac.tick must be skipped while 20 Hz context think is active")
  assert(allSafeExt == false and safeExt == 0 and aliveExt == 1, "Skipped external Evac.tick must return cached evacuation state")

  -- Context think at t = 60.10 drives the tick itself -> drags another 22u
  assertNear(thinkF.fn(), 0.05, 1e-6, "Context think must still fire at t=60.10")
  local yAfterThink2 = heroF:GetAbsOrigin().y
  assertNear(yAfterThink2, 440 * 0.10, 0.5, "Context think step 2 must advance hero to 44u")

  -- If context think stalls for >= 0.25s, external Evac.tick resumes driving cleanly
  env.setTime(60.40)
  Evac.tick(teamF, nil, nil, 60.40)
  assert(heroF:GetAbsOrigin().y > yAfterThink2 + 10, "External Evac.tick must resume if context think stalls >= 0.25s")
  Evac.cleanup("test_f")
  assert(Evac.state.contextThinkActive == false and Evac.state.contextThinkDrivenAt == nil, "Cleanup must clear context think flags")
  assert(env.countActiveParticles() == 0, "Zero particles may remain after Evac.cleanup (test f)")
  assert(#env.getDoubleOps() == 0, "Zero double-destroy/release ops allowed (test f)")

  -- -----------------------------------------------------------------------
  -- (g) RT Part 2 MAJOR #4: erroring context think must NOT update contextThinkDrivenAt
  -- -----------------------------------------------------------------------
  env.clearFxTracking()
  env.clearThinkHistory()
  env.setTime(70.0)
  local heroG = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128))
  local teamG = { [0] = heroG }
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 70.0, team = teamG })
  local thinkG = nil
  for _, rec in pairs(env.getThinks()) do thinkG = rec end
  assert(thinkG ~= nil, "Expected active context think for test (g)")
  assert(Evac.latchGreevil(Evac.state.greevils[1], heroG, 70.0))

  local realEvacTick = Evac.tick
  Evac.tick = function(team, rs, rm, t, fromCtx)
   if fromCtx then error("simulated_think_failure") end
   return realEvacTick(team, rs, rm, t, fromCtx)
  end
  env.setTime(70.05)
  assertNear(thinkG.fn(), 0.05, 1e-6, "Erroring context think must stay scheduled at 0.05s")
  assert(Evac.state.contextThinkDrivenAt == nil, "Erroring first context think must NOT set contextThinkDrivenAt")
  Evac.tick = realEvacTick

  -- External Evac.tick immediately after failed think (<0.25s) must fail open and advance drag
  env.setTime(70.06)
  local yBeforeFailOpen = heroG:GetAbsOrigin().y
  Evac.tick(teamG, nil, nil, 70.06)
  assert(heroG:GetAbsOrigin().y > yBeforeFailOpen + 10, "External Evac.tick must fail open when context think threw")

  -- Subsequent error must NOT overwrite a previously recorded successful contextThinkDrivenAt
  env.setTime(70.10)
  assertNear(thinkG.fn(), 0.05, 1e-6, "Healthy context think step must return 0.05s")
  assertNear(Evac.state.contextThinkDrivenAt, 70.10, 1e-6, "Successful context think must record contextThinkDrivenAt=70.10")
  Evac.tick = function(team, rs, rm, t, fromCtx)
   if fromCtx then error("simulated_think_failure_2") end
   return realEvacTick(team, rs, rm, t, fromCtx)
  end
  env.setTime(70.20)
  assertNear(thinkG.fn(), 0.05, 1e-6, "Second erroring context think must stay scheduled")
  assertNear(Evac.state.contextThinkDrivenAt, 70.10, 1e-6, "Erroring context think must NOT overwrite previous contextThinkDrivenAt")
  Evac.tick = realEvacTick

  -- At t=70.36 (0.26s after last success 70.10, only 0.16s after failed 70.20), external tick must resume
  env.setTime(70.36)
  local yBeforeResume = heroG:GetAbsOrigin().y
  Evac.tick(teamG, nil, nil, 70.36)
  assert(heroG:GetAbsOrigin().y > yBeforeResume + 10, "External Evac.tick must resume based on last successful tick timestamp")

  Evac.cleanup("test_g")
  assert(env.countActiveParticles() == 0, "Zero particles may remain after Evac.cleanup (test g)")
  assert(#env.getDoubleOps() == 0, "Zero double-destroy/release ops allowed (test g)")

  print("[WC] Evacuation & Greevils R7 behavioral self-tests passed")
 end)
 env.restore()
 if not ok then error(err) end
end

return { run = run }
