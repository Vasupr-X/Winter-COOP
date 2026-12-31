-- Standalone behavioral test suite for Wave 5C Track 3:
-- Package 5 §21 Greevils Rework (440 MS constant drag, 1-hit detach, 1.0s stun,
-- native LUA_MODIFIER_MOTION_HORIZONTAL controllers, ACT_DOTA_RUN, ArenaCfg scaling,
-- Old Year lifecycle hooks, IsReincarnating guard, and strict Client-VM safety).
-- Exposes: return { run = run } and supports direct CLI execution via luajit-cli.exe.

do
 local src = debug.getinfo(1, "S").source or ""
 local dir = src:match("^@(.+[\\/])")
 if dir then
  local vscriptsDir = dir:gsub("[\\/]$", ""):gsub("[\\/]winter$", "")
  if not package.path:find(vscriptsDir .. "/?.lua", 1, true) then
   package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
  end
 end
end

local function snapshotTable(t)
 local s = {}
 for k, v in pairs(t) do s[k] = v end
 return s
end

local function restoreAll(origG, origLoaded)
 for k in pairs(_G) do
  if origG[k] == nil then _G[k] = nil end
 end
 for k, v in pairs(origG) do _G[k] = v end
 for k in pairs(package.loaded) do
  if origLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(origLoaded) do package.loaded[k] = v end
end

local function makeVec(x, y, z)
 local v = { x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   if type(b) == "number" then return makeVec(a.x * b, a.y * b, a.z * b) end
   return makeVec(a.x * b.x, a.y * b.y, a.z * b.z)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = s:Length2D()
    if l < 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(s.x / l, s.y / l, 0)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function assertNear(actual, expected, tol, msg)
 assert(math.abs(actual - expected) <= tol,
  string.format("%s (expected=%.4f, actual=%.4f, tol=%.4f)", msg, expected, actual, tol))
end

local function loadWcEvacuationFile()
 local candidates = {
  "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/wc_evacuation.lua",
 }
 local src = debug.getinfo(1, "S").source or ""
 local dir = src:match("^@(.+[\\/])")
 if dir then
  candidates[#candidates + 1] = dir .. "../wc_evacuation.lua"
 end
 for _, p in ipairs(candidates) do
  local fn = loadfile(p)
  if fn then return fn, p end
 end
 error("Unable to locate wc_evacuation.lua")
end

local function installMockEnv()
 local now = 10.0
 local entSeq = 0
 local entById = {}
 local fxSeq = 0
 local particles = {}
 local linkedMods = {}
 local modeThinks = {}
 local findClearCalls = {}
 local setAbsCalls = {}
 local travFn = function() return true end
 local blockFn = function() return false end
 local groundZFn = function() return 128 end

 local function makeUnit(name, pos, team, opts)
  opts = opts or {}
  entSeq = entSeq + 1
  local id = entSeq
  local u = {
   _id = id,
   _name = name,
   _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 128),
   _fwd = makeVec(1, 0, 0),
   _team = team or 2,
   _alive = opts.alive ~= false,
   _reincarnating = opts.reincarnating == true,
   _isRealHero = opts.isRealHero == true,
   _null = false,
   _hull = opts.hull or 24,
   _baseMoveSpeed = 300,
   _mods = {},
   _orders = {},
   _sounds = {},
   _hmcActive = false,
   _hmcRemoved = 0,
   _hmcApplied = 0,
  }
  function u:entindex() return self._id end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:IsNull() return self._null end
  function u:IsAlive() return not self._null and self._alive end
  function u:IsReincarnating() return self._reincarnating end
  function u:IsRealHero() return self._isRealHero end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p)
   self._pos = makeVec(p.x, p.y, p.z)
   setAbsCalls[#setAbsCalls + 1] = { unit = self, pos = self:GetAbsOrigin() }
  end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(v) self._fwd = makeVec(v.x, v.y, v.z or 0) end
  function u:GetHullRadius() return self._hull end
  function u:SetBaseMoveSpeed(ms) self._baseMoveSpeed = ms end
  function u:GetBaseMoveSpeed() return self._baseMoveSpeed end
  function u:SetRenderColor() end
  function u:Stop() self._orders[#self._orders + 1] = { kind = "stop" } end
  function u:MoveToPosition(p) self._orders[#self._orders + 1] = { kind = "move", pos = p } end
  function u:EmitSound(s) self._sounds[#self._sounds + 1] = s end
  function u:IsCurrentlyHorizontalMotionControlled() return self._hmcActive end
  function u:RemoveHorizontalMotionController(mod)
   self._hmcRemoved = self._hmcRemoved + 1
   if self._hmcOwner == mod then
    self._hmcOwner = nil
    self._hmcActive = false
   end
  end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:AddNewModifier(caster, ability, mname, kv)
   kv = kv or {}
   local cls = rawget(_G, mname)
   local mod
   if cls then
    mod = setmetatable({}, { __index = cls })
   else
    mod = {}
   end
   mod._name = mname
   mod._parent = self
   mod._caster = caster
   mod._ability = ability
   mod._kv = kv
   mod._stacks = 0
   mod._particles = {}
   mod._destroyed = false
   mod._interval = -1
   mod.GetParent = function(s) return s._parent end
   mod.GetCaster = function(s) return s._caster end
   mod.GetAbility = function(s) return s._ability end
   mod.SetStackCount = function(s, c) s._stacks = c end
   mod.GetStackCount = function(s) return s._stacks end
   mod.StartIntervalThink = function(s, iv) s._interval = iv end
   mod.AddParticle = function(s, fxId) s._particles[#s._particles + 1] = fxId end
   mod.ApplyHorizontalMotionController = function(s)
    if s._parent._hmcActive and s._parent._hmcOwner ~= s then
     return false
    end
    s._parent._hmcApplied = s._parent._hmcApplied + 1
    s._parent._hmcActive = true
    s._parent._hmcOwner = s
    return true
   end
   mod.Destroy = function(s)
    if s._destroyed then return end
    s._destroyed = true
    if s.OnDestroy then s:OnDestroy() end
    for _, fxId in ipairs(s._particles) do
     if particles[fxId] then
      particles[fxId].destroyed = true
      particles[fxId].released = true
     end
    end
    s._particles = {}
    if s._parent._mods[mname] == s then
     s._parent._mods[mname] = nil
    end
   end
   if self._mods[mname] then
    self._mods[mname]:Destroy()
   end
   self._mods[mname] = mod
   if mod.OnCreated then mod:OnCreated(kv) end
   return mod
  end
  function u:RemoveModifierByName(mname)
   local m = self._mods[mname]
   if m then m:Destroy() end
  end
  function u:Kill() self._alive = false end
  function u:ForceKill() self._alive = false end
  entById[id] = u
  return u
 end

 local modeEnt = {
  SetContextThink = function(_, key, fn, delay)
   if fn == nil then modeThinks[key] = nil else modeThinks[key] = { fn = fn, delay = delay } end
  end,
 }

 _G.Vector = makeVec
 _G.EntIndexToHScript = function(idx) return entById[idx] end
 _G.class = function(base) return base or {} end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.PATTACH_POINT_FOLLOW = 4
 _G.ACT_DOTA_RUN = 1502
 _G.ACT_DOTA_DISABLED = 1504
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 101
 _G.MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE = 102
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 103
 _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 104
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 201
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 301
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 302
 _G.MODIFIER_STATE_DISARMED = 303
 _G.MODIFIER_STATE_ROOTED = 304
 _G.MODIFIER_STATE_STUNNED = 305
 _G.MODIFIER_STATE_TETHERED = 306
 _G.LinkLuaModifier = function(name, file, motion)
  linkedMods[name] = { file = file, motion = motion }
 end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheResource = function() end
 _G.GetGroundPosition = function(v)
  return makeVec(v.x, v.y, groundZFn(v))
 end
 _G.FindClearSpaceForUnit = function(u, p, bForce)
  findClearCalls[#findClearCalls + 1] = { unit = u, pos = makeVec(p.x, p.y, p.z), force = bForce }
  if u and not u:IsNull() then
   u._pos = makeVec(p.x, p.y, p.z)
  end
 end
 _G.GridNav = {
  IsTraversable = function(_, v) return travFn(v) end,
  IsBlocked = function(_, v) return blockFn(v) end,
 }
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   fxSeq = fxSeq + 1
   particles[fxSeq] = { id = fxSeq, path = path, destroyed = false, released = false }
   return fxSeq
  end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function() end,
  DestroyParticle = function(_, id)
   if particles[id] then particles[id].destroyed = true end
  end,
  ReleaseParticleIndex = function(_, id)
   if particles[id] then particles[id].released = true end
  end,
 }
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  return makeUnit(name, pos, team or 3)
 end
 _G.UTIL_Remove = function(u)
  if u then
   u._null = true
   u._alive = false
  end
 end
 _G.GameRules = {
  GetGameTime = function() return now end,
  GetGameModeEntity = function() return modeEnt end,
 }

 package.loaded["winter.evacuation"] = nil
 package.loaded["winter.ai.greevil_ai"] = nil
 package.loaded["winter.arena_cfg"] = nil

 return {
  makeUnit = makeUnit,
  setTime = function(t) now = t end,
  getLinkedMods = function() return linkedMods end,
  getFindClearCalls = function() return findClearCalls end,
  clearFindClearCalls = function() findClearCalls = {} end,
  getSetAbsCalls = function() return setAbsCalls end,
  clearSetAbsCalls = function() setAbsCalls = {} end,
  setTravFn = function(fn) travFn = fn end,
  setBlockFn = function(fn) blockFn = fn end,
  setGroundZFn = function(fn) groundZFn = fn end,
  resetTerrain = function()
   travFn = function() return true end
   blockFn = function() return false end
   groundZFn = function() return 128 end
  end,
  countLiveFx = function()
   local n = 0
   for _, p in pairs(particles) do
    if not p.destroyed or not p.released then n = n + 1 end
   end
   return n
  end,
 }
end

local function hasValue(list, target)
 for _, v in ipairs(list or {}) do
  if v == target then return true end
 end
 return false
end

local function runTests()
 -- =========================================================================
 -- (d-1) Strict Client-VM load & zero-require source check on wc_evacuation.lua
 -- =========================================================================
 do
  local wcChunk, wcPath = loadWcEvacuationFile()
  local fh = assert(io.open(wcPath, "r"))
  local raw = fh:read("*a")
  fh:close()
  local codeOnly = raw:gsub("%-%-[^\n]*", "")
  assert(not codeOnly:match("%f[%a_]require%s*[%(%'\"]"),
   "wc_evacuation.lua MUST have ZERO require() calls for strict Client-VM safety")

  local origG = snapshotTable(_G)
  local stripped = {
   "GameRules", "GridNav", "ParticleManager", "FindClearSpaceForUnit",
   "GetGroundPosition", "GetGroundHeight", "EntIndexToHScript", "UTIL_Remove",
   "CreateUnitByName", "LinkLuaModifier",
  }
  for _, k in ipairs(stripped) do rawset(_G, k, nil) end
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.class = function(base) return base or {} end
  _G.require = function(name)
   error("wc_evacuation.lua MUST NOT call require('" .. tostring(name) .. "') on Client VM")
  end
  local okLoad, errLoad = pcall(wcChunk)
  restoreAll(origG, snapshotTable(package.loaded))
  if not okLoad then error("Client-VM load of wc_evacuation.lua failed: " .. tostring(errLoad)) end
 end

 -- =========================================================================
 -- Install server mock + load actual wc_evacuation.lua modifier classes
 -- =========================================================================
 local env = installMockEnv()
 local wcChunk = loadWcEvacuationFile()
 wcChunk()
 local ArenaCfg = require("winter.arena_cfg")
 local Evac = require("winter.evacuation")
 Evac.init()

 -- -------------------------------------------------------------------------
 -- (a) Constants, LinkLuaModifier types, 440 free MS, constant 440 drag (1..4)
 -- -------------------------------------------------------------------------
 assert(Evac.CFG.freeSpeed == 440, "freeSpeed must be 440")
 assert(Evac.CFG.dragSpeed == 400, "dragSpeed must be 400")
 assert(Evac.CFG.hitsToDetach == 1, "hitsToDetach must be 1")
 assert(Evac.CFG.detachStunDuration == 1.0, "detachStunDuration must be 1.0")
 assert(Evac.computeDragSpeed(0) == 0, "drag speed with 0 latched must be 0")
 for n = 1, 4 do
  assert(Evac.computeDragSpeed(n) == 400,
   "drag speed with " .. n .. " latched Greevil(s) must be strictly 400 (R8 author ruling)")
 end
 assert(Evac.computeDragSpeed(10) == 400, "clamped drag speed must stay 400")

 local linked = env.getLinkedMods()
 assert(linked.modifier_wc_greevil_free and linked.modifier_wc_greevil_free.motion == LUA_MODIFIER_MOTION_NONE,
  "modifier_wc_greevil_free must link with MOTION_NONE")
 assert(linked.modifier_wc_greevil_stunned and linked.modifier_wc_greevil_stunned.motion == LUA_MODIFIER_MOTION_NONE,
  "modifier_wc_greevil_stunned must link with MOTION_NONE")
 assert(linked.modifier_wc_greevil_drag and linked.modifier_wc_greevil_drag.motion == LUA_MODIFIER_MOTION_HORIZONTAL,
  "modifier_wc_greevil_drag must link with LUA_MODIFIER_MOTION_HORIZONTAL")
 assert(linked.modifier_wc_greevil_latched and linked.modifier_wc_greevil_latched.motion == LUA_MODIFIER_MOTION_HORIZONTAL,
  "modifier_wc_greevil_latched must link with LUA_MODIFIER_MOTION_HORIZONTAL")

 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), DOTA_TEAM_GOODGUYS, { isRealHero = true })
 local ally = env.makeUnit("npc_dota_hero_lina", makeVec(200, 0, 128), DOTA_TEAM_GOODGUYS, { isRealHero = true })
 local creep = env.makeUnit("npc_dota_creep_goodguys_melee", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, { isRealHero = false })
 local sameTeamEnemy = env.makeUnit("npc_winter_other_badguy", makeVec(100, 0, 128), DOTA_TEAM_BADGUYS, { isRealHero = true })
 local team = { [0] = hero, [1] = ally }

 env.setTime(10.0)
 Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 10.0, team = team })
 assert(#Evac.state.greevils == 16, "Expected 16 spawned Greevils")
 for _, rec in ipairs(Evac.state.greevils) do
  assert(rec.unit:GetBaseMoveSpeed() == 440, "Spawned Greevil base move speed must be 440")
  local freeMod = rec.unit:FindModifierByName("modifier_wc_greevil_free")
  assert(freeMod ~= nil, "Spawned Greevil must hold modifier_wc_greevil_free")
  assert(freeMod:GetModifierMoveSpeed_Absolute() == 440, "Free modifier MS must be 440")
  assert(freeMod:GetMinHealth() == 1, "Free Greevil must be unkillable (MIN_HEALTH=1)")
 end

 -- Verify free-roaming Greevils issue natural MoveToPosition orders on AI tick
 env.setTime(10.2)
 Evac.tick(team, nil, nil, 10.2)
 local moveOrders = 0
 for _, rec in ipairs(Evac.state.greevils) do
  for _, o in ipairs(rec.unit._orders) do
   if o.kind == "move" then moveOrders = moveOrders + 1 end
  end
 end
 assert(moveOrders > 0, "Free-roaming Greevils must issue MoveToPosition for natural run animation at 440 MS")

 -- -------------------------------------------------------------------------
 -- (b) modifier_wc_greevil_drag: constant 440*dt for 1,2,3,4 Greevils,
 --     zero 20 Hz FindClearSpace snapping, GridNav, Hook suspend & resume, settle
 -- -------------------------------------------------------------------------
 local speedsByCount = {}
 for count = 1, 4 do
  hero:SetAbsOrigin(makeVec(0, 0, 128))
  hero:SetForwardVector(makeVec(1, 0, 0))
  assert(Evac.latchGreevil(Evac.state.greevils[count], hero, 10.2 + count * 0.01))
  local drag = hero:FindModifierByName("modifier_wc_greevil_drag")
  assert(drag ~= nil and drag.ownsMotion == true, "drag must acquire horizontal motion controller")
  assert(drag:CheckState()[MODIFIER_STATE_TETHERED] == true, "drag must apply MODIFIER_STATE_TETHERED")
  assert(drag:GetModifierMoveSpeedBonus_Percentage() == -100, "drag slow must be constant (no per-Greevil scaling)")
  local dt = 0.033
  local startY = hero:GetAbsOrigin().y
  local startFwdX = hero:GetForwardVector().x
  drag:UpdateHorizontalMotion(hero, dt)
  local movedY = hero:GetAbsOrigin().y - startY
  assertNear(movedY, 400 * dt, 1e-3, "drag step for count=" .. count .. " must be exactly 400*dt")
  speedsByCount[count] = movedY / dt
  assertNear(hero:GetForwardVector().x, startFwdX, 1e-5,
   "drag must NOT override hero forward vector (keeps self-rescue turning free)")
  assertNear(hero:GetForwardVector().y, 0, 1e-5,
   "drag must leave hero facing Y unchanged")
  assert(hero.wcGreevilDragDir and hero.wcGreevilDragDir.y > 0.99,
   "drag must keep updating hero.wcGreevilDragDir for latched Greevils")
  assert(hero:GetAbsOrigin().z == 128, "drag must ground-snap via GetGroundPosition")
 end
 assertNear(speedsByCount[1], speedsByCount[2], 1e-3, "1 vs 2 Greevils drag speed must be identical")
 assertNear(speedsByCount[2], speedsByCount[3], 1e-3, "2 vs 3 Greevils drag speed must be identical")
 assertNear(speedsByCount[3], speedsByCount[4], 1e-3, "3 vs 4 Greevils drag speed must be identical")

 -- Max 4 Greevils hard cap per hero
 assert(Evac.latchGreevil(Evac.state.greevils[5], hero, 10.3) == false, "5th Greevil MUST NOT latch onto hero")
 assert(Evac.state.ai:getLatchedCount(hero:entindex()) == 4, "Latched count must cap at 4")

 -- Evac.tick MUST NOT call FindClearSpaceForUnit or snap latched Greevils when motion controller owns motion
 env.clearFindClearCalls()
 env.clearSetAbsCalls()
 local preTickY = hero:GetAbsOrigin().y
 env.setTime(10.5)
 Evac.tick(team, nil, nil, 10.5)
 assertNear(hero:GetAbsOrigin().y, preTickY, 1e-5, "Evac.tick must NOT double-step motion-controlled hero")
 assert(#env.getFindClearCalls() == 0, "Evac.tick must NOT call FindClearSpaceForUnit for dragging (no 20 Hz jitter)")
 assert(#env.getSetAbsCalls() == 0, "Evac.tick must NOT snap latched Greevil positions when motion-controlled")

 -- GridNav:IsTraversable & GridNav:IsBlocked stop drag motion cleanly
 local dragMod = hero:FindModifierByName("modifier_wc_greevil_drag")
 local blockedStartY = hero:GetAbsOrigin().y
 env.setTravFn(function(v) return v.y <= blockedStartY end)
 dragMod:UpdateHorizontalMotion(hero, 0.05)
 assertNear(hero:GetAbsOrigin().y, blockedStartY, 1e-5, "drag must respect GridNav:IsTraversable == false")
 env.resetTerrain()
 env.setBlockFn(function(v) return v.y > blockedStartY end)
 dragMod:UpdateHorizontalMotion(hero, 0.05)
 assertNear(hero:GetAbsOrigin().y, blockedStartY, 1e-5, "drag must respect GridNav:IsBlocked == true")
 env.resetTerrain()

 -- Ground elevation update via GetGroundPosition
 env.setGroundZFn(function() return 256 end)
 dragMod:UpdateHorizontalMotion(hero, 0.05)
 assertNear(hero:GetAbsOrigin().z, 256, 1e-5, "drag must apply GetGroundPosition Z height")
 env.resetTerrain()

 -- Pudge Meat Hook IMMEDIATELY releases drag horizontal controller WITHOUT detaching Greevils, then resumes cleanly
 local lowPrio = rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_LOW") or 1
 assert(dragMod:GetMotionPriority() == lowPrio, "drag must declare DOTA_MOTION_CONTROLLER_PRIORITY_LOW")
 local preHookRemoved = hero._hmcRemoved
 local hookMod = hero:AddNewModifier(ally, nil, "modifier_pudge_meat_hook", {})
 local hookedStartY = hero:GetAbsOrigin().y
 dragMod:UpdateHorizontalMotion(hero, 0.05)
 assert(dragMod.suspended == true, "drag must mark suspended during modifier_pudge_meat_hook")
 assert(dragMod.ownsMotion == false and hero._hmcActive == false and hero._hmcRemoved == preHookRemoved + 1,
  "drag must immediately release horizontal motion controller when Pudge Hook is active")
 assert(dragMod._interval > 0, "drag must schedule 0.05s retry interval think after releasing controller")
 assertNear(hero:GetAbsOrigin().y, hookedStartY, 1e-5, "drag must NOT move hero during Pudge Hook")
 assert(Evac.state.ai:getLatchedCount(hero:entindex()) == 4, "Pudge Hook must NOT detach Greevils")

 -- Simulate engine calling OnHorizontalMotionInterrupted while suspended
 dragMod:OnHorizontalMotionInterrupted()
 assert(dragMod.ownsMotion == false and dragMod.suspended == true and dragMod._interrupted == true and dragMod._interval > 0,
  "OnHorizontalMotionInterrupted must suspend, mark _interrupted, and schedule retry think without destroying drag")
 dragMod:OnIntervalThink() -- Hook still active -> stays suspended!
 assert(dragMod.ownsMotion == false and dragMod.suspended == true, "Must remain suspended while Hook active")
 hookMod:Destroy()
 dragMod:OnIntervalThink() -- Hook gone -> resumes cleanly and clears _interrupted!
 assert(dragMod.ownsMotion == true and dragMod.suspended == false and dragMod._interrupted == false and dragMod._interval == -1,
  "drag must re-acquire horizontal motion controller after Hook ends")
 local resumeY = hero:GetAbsOrigin().y
 dragMod:UpdateHorizontalMotion(hero, 0.05)
 assertNear(hero:GetAbsOrigin().y, resumeY + 400 * 0.05, 1e-3, "drag must resume at 400 u/s after Hook ends")

 -- -------------------------------------------------------------------------
 -- (c) modifier_wc_greevil_latched: ACT_DOTA_RUN, dragDir, slot follow,
 --     1-hit detach (ignoring non-hero/same-team), 1.0s stun, unkillable, settle
 -- -------------------------------------------------------------------------
 local g1 = Evac.state.greevils[1]
 local latch1 = g1.unit:FindModifierByName("modifier_wc_greevil_latched")
 assert(latch1 ~= nil and latch1.ownsMotion == true, "latched Greevil must own horizontal motion controller")
 assert(latch1:GetMotionPriority() == lowPrio, "latched Greevil must declare DOTA_MOTION_CONTROLLER_PRIORITY_LOW")
 assert(latch1:GetMinHealth() == 1, "Latched Greevil must be unkillable (MIN_HEALTH=1)")
 assert(latch1:GetOverrideAnimation() == ACT_DOTA_RUN, "Latched Greevil must play ACT_DOTA_RUN while dragging")
 local lDecl = latch1:DeclareFunctions()
 assert(hasValue(lDecl, MODIFIER_PROPERTY_OVERRIDE_ANIMATION), "Must declare MODIFIER_PROPERTY_OVERRIDE_ANIMATION")
 assert(hasValue(lDecl, MODIFIER_EVENT_ON_ATTACK_LANDED), "Must declare MODIFIER_EVENT_ON_ATTACK_LANDED")
 assert(latch1:CheckState()[MODIFIER_STATE_NO_UNIT_COLLISION] == true, "Latched Greevil must disable unit collision")

 -- Smooth slot follow + facing exact dragDir
 hero:SetAbsOrigin(makeVec(0, 300, 128))
 hero.wcGreevilDragDir = { x = 0, y = 1 }
 latch1:UpdateHorizontalMotion(g1.unit, 0.033)
 assertNear(g1.unit:GetAbsOrigin().x, 0 + g1.offset.x, 1e-3, "Latched Greevil X must follow slot offset")
 assertNear(g1.unit:GetAbsOrigin().y, 300 + g1.offset.y, 1e-3, "Latched Greevil Y must follow slot offset")
 assertNear(g1.unit:GetForwardVector().x, 0, 1e-3, "Latched Greevil must face exact dragDir.x")
 assertNear(g1.unit:GetForwardVector().y, 1, 1e-3, "Latched Greevil must face exact dragDir.y")

 -- Non-hero attack & same-team attack MUST NOT detach
 latch1:OnAttackLanded({ target = g1.unit, attacker = creep })
 assert(g1.state == "latched", "Creep/non-hero attack must NOT detach Greevil")
 latch1:OnAttackLanded({ target = g1.unit, attacker = sameTeamEnemy })
 assert(g1.state == "latched", "Same-team attack must NOT detach Greevil")

 -- Strictly 1 valid ally auto-attack detaches & stuns for 1.0s & settles cleanly
 env.clearFindClearCalls()
 env.setTime(11.0)
 local g1RemovedBefore = g1.unit._hmcRemoved
 latch1:OnAttackLanded({ target = g1.unit, attacker = ally })
 assert(g1.state == "free", "Strictly 1 valid auto-attack must detach Greevil")
 assert(g1.unit._hmcRemoved == g1RemovedBefore + 1, "Detached Greevil must release horizontal motion controller")
 assert(not g1.unit:HasModifier("modifier_wc_greevil_latched"), "modifier_wc_greevil_latched must be removed")
 local stunMod = g1.unit:FindModifierByName("modifier_wc_greevil_stunned")
 assert(stunMod ~= nil, "Detached Greevil must receive modifier_wc_greevil_stunned")
 assertNear(stunMod._kv.duration, 1.0, 1e-5, "Detach stun duration must be exactly 1.0s")
 assert(stunMod:CheckState()[MODIFIER_STATE_STUNNED] == true, "Stunned modifier must apply MODIFIER_STATE_STUNNED")
 assert(stunMod:GetMinHealth() == 1, "Stunned Greevil must remain unkillable")
 assert(stunMod:GetOverrideAnimation() == ACT_DOTA_DISABLED, "Stunned Greevil must show disabled animation")
 assert(g1.unit:HasModifier("modifier_wc_greevil_free"), "Detached Greevil must restore free modifier (440 MS, unkillable)")
 assert(#env.getFindClearCalls() >= 1, "modifier_wc_greevil_latched:OnDestroy must settle Greevil via FindClearSpaceForUnit")
 assertNear(Evac.state.ai:getLatchedCount(hero:entindex()), 3, 1e-5, "3 Greevils should remain latched")

 -- Self-rescue 1-hit detaches remaining 3; removing last Greevil destroys drag & settles hero!
 local dragRemovedBefore = hero._hmcRemoved
 for i = 2, 4 do
  local gi = Evac.state.greevils[i]
  local li = gi.unit:FindModifierByName("modifier_wc_greevil_latched")
  env.clearFindClearCalls()
  li:OnAttackLanded({ target = gi.unit, attacker = hero })
  assert(gi.state == "free", "Self-rescue 1 auto-attack must detach greevil " .. i)
 end
 assert(not hero:HasModifier("modifier_wc_greevil_drag"), "Drag modifier must destroy when last Greevil detaches")
 assert(hero._hmcRemoved == dragRemovedBefore + 1, "Drag OnDestroy must release horizontal motion controller")
 local settledHero = false
 for _, call in ipairs(env.getFindClearCalls()) do
  if call.unit == hero then settledHero = true end
 end
 assert(settledHero, "modifier_wc_greevil_drag:OnDestroy must settle hero via FindClearSpaceForUnit")

 -- -------------------------------------------------------------------------
 -- (d-2) IsReincarnating guard + Old Year lifecycle hooks (incl. error isolation)
 -- -------------------------------------------------------------------------
 local hookLog = {}
 Evac.setHooks({
  onEvacStart = function(p) hookLog[#hookLog + 1] = { k = "start", room = p.safeRoom.id, oldYear = p.oldYear } end,
  onHeroLatched = function(p) hookLog[#hookLog + 1] = { k = "latch", n = p.latchedCount } end,
  onHeroDetached = function(p) hookLog[#hookLog + 1] = { k = "detach", rem = p.remainingCount } end,
  onOldYearDelivery = function(p)
   hookLog[#hookLog + 1] = { k = "delivery", hero = p.hero }
   return true -- custom execution handler suppresses default Kill
  end,
  onEvacCleanup = function(p) hookLog[#hookLog + 1] = { k = "cleanup", deliveries = p.deliveries } end,
 })

 local safeHero = env.makeUnit("npc_dota_hero_sven", makeVec(-4550, 0, 128), DOTA_TEAM_GOODGUYS, { isRealHero = true })
 local reincHero = env.makeUnit("npc_dota_hero_wraith_king", makeVec(0, 0, 128), DOTA_TEAM_GOODGUYS,
  { alive = false, reincarnating = true, isRealHero = true })
 env.setTime(20.0)
 Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "left", now = 20.0, team = { [0] = safeHero, [1] = reincHero } })
 local allSafe, safeCnt, aliveCnt = Evac.tick({ [0] = safeHero, [1] = reincHero }, nil, nil, 20.0)
 assert(allSafe == false and aliveCnt == 2 and safeCnt == 1,
  "Evacuation MUST NOT finish early while a hero is reincarnating outside safe room")

 -- Deliver hero to Old Year -> custom hook suppresses default Kill
 local victim = env.makeUnit("npc_dota_hero_axe", makeVec(0, 4700, 128), DOTA_TEAM_GOODGUYS, { isRealHero = true })
 assert(Evac.latchGreevil(Evac.state.greevils[1], victim, 20.0))
 env.setTime(20.1)
 Evac.tick({ [0] = victim }, nil, nil, 20.1)
 assert(victim:IsAlive() == true, "Returning true from onOldYearDelivery hook must suppress default Kill")
 assert(Evac.state.deliveries == 1, "Delivery counter must increment on Old Year reach")
 Evac.cleanup("hooks_test")

 local saw = {}
 for _, e in ipairs(hookLog) do saw[e.k] = true end
 assert(saw.start and saw.latch and saw.detach and saw.delivery and saw.cleanup,
  "All 5 Old Year lifecycle hooks must fire")
 assert(env.countLiveFx() == 0, "Zero leaked particles after Evac.cleanup")

 -- Hook error isolation
 Evac.setHooks({ onEvacStart = function() error("boom_test_hook") end })
 Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "right", now = 25.0, team = {} })
 assert(Evac.state.active == true, "Optional Old Year hook errors must be isolated via pcall")
 Evac.clearHooks()
 Evac.cleanup("hook_err_test")

 -- -------------------------------------------------------------------------
 -- (d-3) ArenaCfg dynamic scaling (current_6000 vs enlarged_9000)
 -- -------------------------------------------------------------------------
 local origProfile = ArenaCfg.ACTIVE_PROFILE
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 local cur = Evac.getActiveArenaCfg()
 assert(cur.safeRooms.left.x == -4550 and cur.oldYearPos.y == 4720 and cur.greevilRadii[1] == 1550,
  "current_6000 geometry mismatch")
 ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
 local big = Evac.getActiveArenaCfg()
 assert(big.safeRooms.left.x == -6050 and big.safeRooms.right.x == 6050 and big.safeRooms.bottom.y == -6050,
  "enlarged_9000 safe rooms must auto-scale from ArenaCfg")
 assert(big.oldYearPos.y == 6220 and big.greevilRadii[1] == 2200 and big.greevilRadii[2] == 3000,
  "enlarged_9000 Old Year & Greevil spawn radii must auto-scale from ArenaCfg")
 local roomsBig = Evac.getSafeRoomPositions({ x = 100, y = 200, z = 0 })
 assert(roomsBig.left.x == -5950 and roomsBig.bottom.y == -5850,
  "getSafeRoomPositions must reflect active ArenaCfg profile + center offset")
 Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 30.0, team = {} })
 assert(Evac.state.safeRoom.pos.y == -6050 and Evac.state.safeRoom.radius == 600,
  "Evac.start must place safe room using active ArenaCfg profile")
 assertNear(Evac.state.oldYear:GetAbsOrigin().y, 6220, 1e-3,
  "Evac.start must spawn Old Year using active ArenaCfg profile")
 Evac.cleanup("arena_scale_test")
 ArenaCfg.ACTIVE_PROFILE = origProfile

 -- -------------------------------------------------------------------------
 -- (e) Interrupted FindClearSpaceForUnit guard, missing handler WARN,
 --     safe-room eject guard, and Old Year singleton adoption
 -- -------------------------------------------------------------------------
 do
  -- Interrupted drag & latched destroyed without resuming must skip FindClearSpaceForUnit
  local guardHero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), DOTA_TEAM_GOODGUYS, { isRealHero = true })
  local guardDrag = guardHero:AddNewModifier(guardHero, nil, "modifier_wc_greevil_drag", {})
  guardDrag:OnHorizontalMotionInterrupted()
  env.clearFindClearCalls()
  guardDrag:Destroy()
  assert(#env.getFindClearCalls() == 0, "Interrupted drag OnDestroy must NOT call FindClearSpaceForUnit")

  local guardGreev = env.makeUnit("npc_winter_greevil", makeVec(100, 0, 128), DOTA_TEAM_BADGUYS)
  local guardLatch = guardGreev:AddNewModifier(guardGreev, nil, "modifier_wc_greevil_latched", {})
  guardLatch:OnHorizontalMotionInterrupted()
  env.clearFindClearCalls()
  guardLatch:Destroy()
  assert(#env.getFindClearCalls() == 0, "Interrupted latched OnDestroy must NOT call FindClearSpaceForUnit")

  -- OnAttackLanded without parent.wcEvacOnHit or GameRules.WinterEvacuation prints WARN safely
  local origWE = GameRules.WinterEvacuation
  GameRules.WinterEvacuation = nil
  local warnLines = {}
  local origPrint = _G.print
  _G.print = function(...) warnLines[#warnLines + 1] = tostring((...)) end
  local orphanG = env.makeUnit("npc_winter_greevil", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS)
  local orphanL = orphanG:AddNewModifier(orphanG, nil, "modifier_wc_greevil_latched", {})
  orphanL:OnAttackLanded({ target = orphanG, attacker = guardHero })
  _G.print = origPrint
  GameRules.WinterEvacuation = origWE
  local sawWarn = false
  for _, line in ipairs(warnLines) do
   if line:find("[WC] WARN", 1, true) then sawWarn = true end
  end
  assert(sawWarn, "Missing OnAttackLanded handler must print [WC] WARN")

  -- Old Year singleton adoption: 0 duplicate CreateUnitByName spawns, survives Evac.cleanup
  local origCreate = _G.CreateUnitByName
  local oldYearCreateCalls = 0
  _G.CreateUnitByName = function(name, pos, a, b, c, t)
   if name == Evac.CFG.oldYearUnitName then oldYearCreateCalls = oldYearCreateCalls + 1 end
   return origCreate(name, pos, a, b, c, t)
  end
  local singletonOy = env.makeUnit(Evac.CFG.oldYearUnitName, makeVec(0, 5160, 36), DOTA_TEAM_BADGUYS)
  local ensureCalls = 0
  GameRules.WinterOldYear = {
   ensureSpawned = function()
    ensureCalls = ensureCalls + 1
    return singletonOy
   end,
  }
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 40.0, team = { [0] = guardHero } })
  assert(ensureCalls == 1, "Evac.start must adopt GameRules.WinterOldYear.ensureSpawned")
  assert(oldYearCreateCalls == 0, "Evac.start must NOT spawn duplicate npc_winter_old_year when singleton exists")
  assert(Evac.state.oldYear == singletonOy and Evac.state.oldYearOwned == false)

  -- Safe-room eject skips FindClearSpaceForUnit while hero is hooked or horizontal-motion-controlled
  guardHero:SetAbsOrigin(makeVec(0, -4550, 128))
  assert(Evac.latchGreevil(Evac.state.greevils[1], guardHero, 40.0))
  env.clearFindClearCalls()
  guardHero:AddNewModifier(guardHero, nil, "modifier_pudge_meat_hook", {})
  Evac.tick({ [0] = guardHero }, nil, nil, 40.1)
  assert(#env.getFindClearCalls() == 0, "Safe-room eject must NOT call FindClearSpaceForUnit during Hook")
  guardHero:RemoveModifierByName("modifier_pudge_meat_hook")
  guardHero:AddNewModifier(guardHero, nil, "modifier_wc_flight", {})
  Evac.tick({ [0] = guardHero }, nil, nil, 40.2)
  assert(#env.getFindClearCalls() == 0, "Safe-room eject must NOT call FindClearSpaceForUnit during modifier_wc_flight")
  guardHero:RemoveModifierByName("modifier_wc_flight")
  Evac.tick({ [0] = guardHero }, nil, nil, 40.3)
  assert(#env.getFindClearCalls() == 0, "Safe-room eject must NOT call FindClearSpaceForUnit while horizontal-motion-controlled")

  Evac.cleanup("singleton_survives")
  assert(not singletonOy:IsNull() and singletonOy:IsAlive(), "Adopted Old Year singleton MUST survive Evac.cleanup")

  -- opts.oldYear adoption also avoids duplicate spawn and survives cleanup
  oldYearCreateCalls = 0
  GameRules.WinterOldYear = nil
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 41.0, team = {}, oldYear = singletonOy })
  assert(oldYearCreateCalls == 0 and Evac.state.oldYear == singletonOy and Evac.state.oldYearOwned == false)
  Evac.cleanup("opts_oldyear_survives")
  assert(not singletonOy:IsNull() and singletonOy:IsAlive(), "opts.oldYear MUST survive Evac.cleanup")

  -- Standalone fallback (no singleton, no opts.oldYear) spawns owned unit and removes it on cleanup
  oldYearCreateCalls = 0
  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "bottom", now = 42.0, team = {} })
  local fallbackOy = Evac.state.oldYear
  assert(oldYearCreateCalls == 1 and Evac.state.oldYearOwned == true and fallbackOy ~= nil)
  Evac.cleanup("fallback_removed")
  assert(fallbackOy:IsNull(), "Owned fallback Old Year must be removed on Evac.cleanup")
  _G.CreateUnitByName = origCreate
 end
end

local M = {}
function M.run()
 local origG = snapshotTable(_G)
 local origLoaded = snapshotTable(package.loaded)
 local ok, err = pcall(runTests)
 restoreAll(origG, origLoaded)
 if not ok then error(err, 0) end
 print("[WC] check_pkg5_greevils passed (Package 5 §21: 440 MS constant drag, 1-hit detach, 1.0s stun, Motion Controllers, ACT_DOTA_RUN, ArenaCfg, Client-VM)")
 return true
end

if not pcall(debug.getlocal, 4, 1) then
 M.run()
end

return M
