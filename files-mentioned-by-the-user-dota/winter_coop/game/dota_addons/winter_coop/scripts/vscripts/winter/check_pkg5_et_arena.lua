-- Standalone Lua 5.1 / LuaJIT behavioral test suite for Wave 5B Track 1:
--   (a) Elder Titan dynamic pit avoidance (Lua tile-graph A* routing, no diagonal corner-cutting,
--       outer-rim perimeter routing, Arena.step detour steering, stranded rim hold, rising-tile block,
--       30 Hz safety rim-clamp, hero falls still intact, Astral Spirit flying intact, clean abort).
--   (b) ArenaCfg parameterization & scaling (current_6000 defaults intact, temporary enlarged_9000
--       yields 7x7 / 49 tiles / tileSize=512 in TitanFloor + enlarged Arena & Run coordinates,
--       and cleanly restores current_6000).
-- Exposes: return { run = run } and auto-runs when executed directly via CLI.

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   if type(b) == "number" then return makeVec(a.x * b, a.y * b, a.z * b) end
   return makeVec(a.x * b.x, a.y * b.y, a.z * b.z)
  end,
  __div = function(a, s) return makeVec(a.x / s, a.y / s, a.z / s) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = s:Length()
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
  },
 }
 return setmetatable(v, mt)
end

local function makeEnv()
 local savedG = {}
 local savedLoaded = {}
 local savedPath = package.path
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local trackedGlobals = {
  "Vector", "class", "IsServer", "IsClient", "DoUniqueString", "LinkLuaModifier",
  "PrecacheUnitByNameSync", "PrecacheResource", "GetGroundPosition", "GetGroundHeight",
  "FindClearSpaceForUnit", "EmitSoundOnLocationWithCaster", "ScreenShake",
  "DoEntFireByInstanceHandle", "SpawnEntityFromTableSynchronous", "UTIL_Remove",
  "CreateUnitByName", "ApplyDamage", "GridNav", "Entities", "ParticleManager", "GameRules", "PlayerResource",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_TEAM_NEUTRALS",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL",
  "PATTACH_WORLDORIGIN", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_OVERHEAD_FOLLOW",
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_HORIZONTAL", "LUA_MODIFIER_MOTION_VERTICAL",
  "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_NO_UNIT_COLLISION",
  "MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_DISARMED",
  "MODIFIER_STATE_FLYING", "MODIFIER_STATE_ROOTED",
  "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
  "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE", "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE",
  "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION", "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
  "ACT_DOTA_RUN", "ACT_DOTA_DISABLED", "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_CAST_ABILITY_5",
  "ACT_DOTA_ANCESTRAL_SPIRIT",
  "modifier_wc_et_projection", "modifier_wc_et_return", "modifier_wc_et_order_body",
  "modifier_wc_et_order_spirit", "modifier_wc_et_slow", "modifier_wc_et_fall",
  "modifier_wc_et_cast_lock", "modifier_wc_et_stun", "modifier_wc_et_splitter_pull", "modifier_wc_trace",
 }
 for _, k in ipairs(trackedGlobals) do
  savedG[k] = rawget(_G, k)
 end
 for k in pairs(package.loaded) do
  if k:match("^winter%.") then package.loaded[k] = nil end
 end

 local env = {
  now = 10.0,
  uid = 0,
  entSeq = 0,
  fxSeq = 0,
  liveFx = {},
  doubleDestroyed = {},
  brushes = {},
  unitThinks = {},
  modeThinks = {},
  damageEvents = {},
  clearSpaceCalls = {},
  spotRadii = {},
  sounds = {},
 }

 local function restore()
  local ArenaCfg = package.loaded["winter.arena_cfg"]
  if ArenaCfg then ArenaCfg.ACTIVE_PROFILE = "inner_3840" end
  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end
  for _, k in ipairs(trackedGlobals) do rawset(_G, k, savedG[k]) end
  package.path = savedPath
 end

 function env.makeBrush(name, gx, gy, tileSize, brushMidZ)
  local pos = makeVec(gx * tileSize, gy * tileSize, brushMidZ or -168)
  local b = { _name = name, _pos = pos, _null = false, _hidden = false, _tint = { 255, 255, 255 } }
  function b:IsNull() return self._null end
  function b:GetName() return self._name end
  function b:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function b:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function b:SetAbsAngles() end
  function b:SetRenderColor(r, g, bl) self._tint = { r, g, bl } end
  return b
 end

 function env.populateGridBrushes(gridHalf, tileSize, brushMidZ, gridMin, gridMax)
  env.brushes = {}
  local gMin = gridMin ~= nil and gridMin or -gridHalf
  local gMax = gridMax ~= nil and gridMax or gridHalf
  local cIdx = (gMin + gMax) * 0.5
  for gx = gMin, gMax do
   for gy = gMin, gMax do
    local id = "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
    local b = env.makeBrush(id, gx, gy, tileSize, brushMidZ)
    b._pos = makeVec((gx - cIdx) * tileSize, (gy - cIdx) * tileSize, brushMidZ or -168)
    env.brushes[#env.brushes + 1] = b
   end
  end
 end

 function env.makeUnit(name, pos, team, isHero, pid)
  env.entSeq = env.entSeq + 1
  local entId = env.entSeq
  local u = {
   _entId = entId,
   _name = name,
   _pos = makeVec(pos.x, pos.y, pos.z or -128),
   _fwd = makeVec(1, 0, 0),
   _team = team or 3,
   _isHero = isHero == true,
   _pid = pid or -1,
   _alive = true,
   _null = false,
   _hp = 2000,
   _maxHp = 2000,
   _mana = 500,
   _maxMana = 500,
   _mods = {},
   _orders = {},
   _faceCalls = {},
  }
  function u:entindex() return self._entId end
  function u:GetUnitName() return self._name end
  function u:GetName() return self._name end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(v)
   local n = makeVec(v.x, v.y, 0):Normalized()
   if n:Length2D() > 0 then self._fwd = n end
  end
  function u:FaceTowards(p)
   self._faceCalls[#self._faceCalls + 1] = makeVec(p.x, p.y, p.z)
   local d = makeVec(p.x - self._pos.x, p.y - self._pos.y, 0)
   if d:Length2D() > 1 then self._fwd = d:Normalized() end
  end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._pid end
  function u:IsHero() return self._isHero end
  function u:IsRealHero() return self._isHero end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsInvulnerable() return false end
  function u:IsOutOfGame() return false end
  function u:IsStunned() return false end
  function u:IsHexed() return false end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetMana() return self._mana end
  function u:GetMaxMana() return self._maxMana end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:SetMana(v) self._mana = math.max(0, math.min(self._maxMana, v)) end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:GetAttackTarget() return self._attackTarget end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:Stop()
   self._orders[#self._orders + 1] = { kind = "stop" }
   self._attackTarget = nil
  end
  function u:MoveToPosition(p)
   self._orders[#self._orders + 1] = { kind = "move", pos = makeVec(p.x, p.y, p.z) }
   self._attackTarget = nil
  end
  function u:MoveToTargetToAttack(t)
   self._orders[#self._orders + 1] = { kind = "attack", target = t }
   self._attackTarget = t
  end
  function u:EmitSound(s) env.sounds[#env.sounds + 1] = s end
  function u:StopSound() end
  function u:StartGesture() end
  function u:StartGestureWithPlaybackRate() end
  function u:FadeGesture() end
  function u:AddNewModifier(_, _, name, kv)
   local m = {
    _name = name, _stacks = 0, _null = false, kv = kv,
    IsNull = function(s) return s._null end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, v) s._stacks = v end,
    Destroy = function(s) s._null = true; self._mods[name] = nil end,
   }
   self._mods[name] = m
   return m
  end
  function u:FindModifierByName(name) return self._mods[name] end
  function u:HasModifier(name) return self._mods[name] ~= nil end
  function u:RemoveModifierByName(name) self._mods[name] = nil end
  function u:SetContextThink(key, fn, delay)
   local k = tostring(self._entId) .. ":" .. tostring(key)
   if fn == nil then env.unitThinks[k] = nil; return end
   env.unitThinks[k] = { key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
  end
  return u
 end

 function env.advance(dt, step)
  local inc = step or 0.03
  local target = env.now + dt
  while env.now + 1e-6 < target do
   env.now = math.min(target, env.now + inc)
   for k, rec in pairs(env.unitThinks) do
    if env.unitThinks[k] == rec and env.now >= rec.nextAt then
     rec.nextAt = nil
     local nextDelay = rec.fn()
     if type(nextDelay) == "number" and env.unitThinks[k] == rec then
      rec.nextAt = env.now + math.max(0, nextDelay)
     elseif env.unitThinks[k] == rec then
      env.unitThinks[k] = nil
     end
    end
   end
  end
 end

 function env.liveFxCount()
  local n = 0
  for _, p in pairs(env.liveFx) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 rawset(_G, "Vector", makeVec)
 rawset(_G, "class", function(base) return base or {} end)
 rawset(_G, "IsServer", function() return true end)
 rawset(_G, "IsClient", function() return false end)
 rawset(_G, "DoUniqueString", function(p) env.uid = env.uid + 1; return tostring(p or "u") .. "_" .. env.uid end)
 rawset(_G, "LinkLuaModifier", function() end)
 rawset(_G, "PrecacheUnitByNameSync", function() end)
 rawset(_G, "PrecacheResource", function() end)
 rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, -128) end)
 rawset(_G, "GetGroundHeight", function() return -128 end)
 rawset(_G, "FindClearSpaceForUnit", function(u, p)
  env.clearSpaceCalls[#env.clearSpaceCalls + 1] = { unit = u, pos = makeVec(p.x, p.y, p.z) }
  if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end
 end)
 rawset(_G, "EmitSoundOnLocationWithCaster", function(_, s) env.sounds[#env.sounds + 1] = s end)
 rawset(_G, "ScreenShake", function() end)
 rawset(_G, "DoEntFireByInstanceHandle", function(ent, cmd)
  if ent and cmd == "Disable" then ent._hidden = true end
  if ent and cmd == "Enable" then ent._hidden = false end
 end)
 rawset(_G, "SpawnEntityFromTableSynchronous", function(_, kv)
  return env.makeUnit("prop", kv and kv.origin or makeVec(0, 0, -128), 3, false, -1)
 end)
 rawset(_G, "UTIL_Remove", function(u)
  if u then u._null = true; u._alive = false end
 end)
 rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team or 3, false, -1)
 end)
 rawset(_G, "ApplyDamage", function(spec)
  env.damageEvents[#env.damageEvents + 1] = spec
  return spec.damage or 0
 end)
 rawset(_G, "GridNav", {
  IsTraversable = function() return true end,
  IsBlocked = function() return false end,
  CanFindPath = function() return true end,
 })
 rawset(_G, "Entities", {
  FindByName = function(_, name)
   for _, b in ipairs(env.brushes) do
    if b:GetName() == name then return b end
   end
   return nil
  end,
  FindAllByClassname = function(_, cls)
   if cls == "func_brush" then return env.brushes end
   return {}
  end,
 })
 rawset(_G, "ParticleManager", {
  CreateParticle = function(_, path)
   env.fxSeq = env.fxSeq + 1
   local id = env.fxSeq
   env.liveFx[id] = { path = path, destroyed = false, released = false }
   return id
  end,
  SetParticleControl = function() end,
  DestroyParticle = function(_, id)
   local p = env.liveFx[id]
   if not p then return end
   if p.destroyed then
    env.doubleDestroyed[#env.doubleDestroyed + 1] = { op = "Destroy", id = id, path = p.path }
    return
   end
   p.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local p = env.liveFx[id]
   if not p then return end
   if p.released then
    env.doubleDestroyed[#env.doubleDestroyed + 1] = { op = "Release", id = id, path = p.path }
    return
   end
   p.released = true
  end,
 })
 local modeEnt = {
  SetContextThink = function(_, key, fn, delay)
   env.modeThinks[key] = fn and { fn = fn, nextAt = env.now + (delay or 0) } or nil
  end,
 }
 rawset(_G, "GameRules", {
  GetGameTime = function() return env.now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return modeEnt end,
 })
 rawset(_G, "PlayerResource", {
  SetCameraTarget = function() end,
 })
 rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
 rawset(_G, "DOTA_TEAM_BADGUYS", 3)
 rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
 rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
 rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
 rawset(_G, "PATTACH_WORLDORIGIN", 2)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 3)
 rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
 rawset(_G, "LUA_MODIFIER_MOTION_HORIZONTAL", 1)
 rawset(_G, "LUA_MODIFIER_MOTION_VERTICAL", 2)
 rawset(_G, "MODIFIER_STATE_STUNNED", 1)
 rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 2)
 rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 3)
 rawset(_G, "MODIFIER_STATE_DISARMED", 4)
 rawset(_G, "MODIFIER_STATE_FLYING", 5)
 rawset(_G, "MODIFIER_STATE_ROOTED", 6)
 rawset(_G, "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", 101)
 rawset(_G, "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS", 102)
 rawset(_G, "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE", 103)
 rawset(_G, "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE", 104)
 rawset(_G, "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION", 105)
 rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 106)
 rawset(_G, "ACT_DOTA_RUN", 1501)
 rawset(_G, "ACT_DOTA_DISABLED", 1502)
 rawset(_G, "ACT_DOTA_CAST_ABILITY_1", 1510)
 rawset(_G, "ACT_DOTA_CAST_ABILITY_5", 1514)
 rawset(_G, "ACT_DOTA_ANCESTRAL_SPIRIT", 1520)

 env.restore = restore
 return env
end

local function testPitAvoidance(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 require("winter.bosses.titan_modifiers")

 assert(ArenaCfg.ACTIVE_PROFILE == "inner_3840", "Default ArenaCfg profile must be inner_3840")
 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}
 Arena.pending = {}
 Arena.units = {}

 -- On 8x8 even grid (centerIdx=3.5): et_tile_4_4 center = (240, 240), et_tile_3_4 = (-240, 240), et_tile_5_4 = (720, 240).
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(720, 240, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local team = { [0] = hero }
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
 ET.init()
 mgr:start("boss_elder_titan", 1, env.now)
 local st = assert(mgr.active.etState)
 local boss = st.boss
 local nav = assert(st.floorNav, "st.floorNav instance must be attached")
 local margin = st.cfg.pitMargin or st.cfg.footRadius or 56

 -- Place Titan west of center tile (4,4) at (-240, 240); collapse vertical barrier (4,3), (4,4), (4,5).
 boss:SetAbsOrigin(makeVec(-240, 240, -128))
 st.lastSafePos = boss:GetAbsOrigin()
 assert(Floor.drop(mgr, st, st.tiles["et_tile_4_3"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_4_4"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_4_5"]) == true)

 assert(nav:isTileBlockedForTitan(4, 4) == true, "Collapsed center tile (4,4) must be blocked for Titan")
 assert(nav:isTileBlockedForTitan(5, 4) == false, "Intact tile (5,4) must not be blocked")
 assert(nav:isTileBlockedForTitan(8, 4) == false, "Outer rim cell (8,4) must remain walkable")
 assert(nav:isPointInPit(makeVec(240, 240, -128), margin) == true, "Center of pit (4,4) must report in pit")
 assert(nav:isPointInPit(makeVec(500, 240, -128), margin) == true, "Point within 56u margin of pit edge x=480 must report in pit")
 assert(nav:isPointInPit(makeVec(540, 240, -128), margin) == false, "Point past 56u margin must be safe")
 assert(nav:segmentCrossesPit(boss:GetAbsOrigin(), hero:GetAbsOrigin(), margin) == true, "Direct path across barrier must cross pit")

 -- 1. Pathfinding routes around the 3-tile vertical barrier with zero pit overlap & zero corner-cutting.
 local path = nav:findSafePath(boss:GetAbsOrigin(), hero:GetAbsOrigin(), margin)
 assert(path and #path >= 2, "Expected multi-waypoint detour around 3-tile pit barrier")
 local prev = boss:GetAbsOrigin()
 for i, wp in ipairs(path) do
  assert(not nav:isPointInPit(wp, margin), "Detour waypoint " .. i .. " lies inside pit/margin")
  assert(not nav:segmentCrossesPit(prev, wp, margin), "Detour segment " .. i .. " crosses/clips a pit or corner")
  prev = wp
 end
 assert((path[#path] - hero:GetAbsOrigin()):Length2D() <= st.cfg.tileSize * 0.5, "Final waypoint must reach target tile")

 -- 2. Arena.step triggers boss.wcBehaviorHook detour MoveToPosition instead of raw MoveToTargetToAttack.
 boss._orders = {}
 Arena.step(team, true)
 assert(#boss._orders == 1, "Expected 1 steering order from Arena.step, got " .. #boss._orders)
 assert(boss._orders[1].kind == "move", "Titan must issue MoveToPosition detour, not raw attack order across pit")
 assert(not nav:isPointInPit(boss._orders[1].pos, margin), "Issued detour waypoint must be outside pit")
 assert(not nav:segmentCrossesPit(boss:GetAbsOrigin(), boss._orders[1].pos, margin), "First detour leg must clear all pits")
 assert((boss.wcDiagPitDetours or 0) >= 1, "Expected wcDiagPitDetours increment")

 -- 2b. Regression (M1): Pit detour must remain active while st.split is running (only boss.wcBusy blocks steering).
 st.split = { started = true }
 st.pitPath = nil
 boss._orders = {}
 Arena.step(team, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "move", "Titan must still detour around pits during active st.split")
 boss.wcBusy = true
 assert(ET.steerBehavior(st, boss, hero, (hero:GetAbsOrigin() - boss:GetAbsOrigin()):Length2D()) == false,
  "boss.wcBusy must still block steering during actual cast lock")
 boss.wcBusy = nil
 st.split = nil

 -- 2c. Regression (C1): Hero standing inside pitMargin=56 of pit edge (x=480) must still be attacked when Titan is in melee reach and safe.
 hero:SetAbsOrigin(makeVec(505, 240, -128)) -- inside 56u margin of pit (4,4) edge at x=480
 boss:SetAbsOrigin(makeVec(600, 240, -128)) -- feet safe (outside x=536), dist = 95 <= meleeReach
 st.lastSafePos = boss:GetAbsOrigin()
 assert(nav:isPointInPit(hero:GetAbsOrigin(), margin) == true, "Edge hero setup must lie inside pit margin")
 assert(nav:isPointInPit(boss:GetAbsOrigin(), margin) == false, "Titan feet must be safe outside pit margin")
 boss._orders = {}
 Arena.step(team, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "attack" and boss._orders[1].target == hero,
  "Titan must attack pit-edge hero when in melee reach and feet are safe")
 -- Final-waypoint melee reach case: at goal cell center (720,240) within melee reach, attack instead of looping MoveToPosition.
 boss._attackTarget = nil
 boss:SetAbsOrigin(makeVec(720, 240, -128)) -- dist = 215 <= 240
 st.pitPath = { makeVec(720, 240, -128) }
 st.pitPathIndex = 1
 st.pitGoalKey = "5:4"
 st.pitPathRev = st.floorRevision or 0
 st.pitRepathAt = env.now + 10.0
 boss._orders = {}
 Arena.step(team, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "attack" and boss._orders[1].target == hero,
  "Titan at final waypoint within melee reach must attack instead of moving to its own cell center")
 st.pitPath = nil
 boss._attackTarget = nil
 hero:SetAbsOrigin(makeVec(720, 240, -128))
 boss:SetAbsOrigin(makeVec(-240, 240, -128))

 -- 3. Strict diagonal no-corner-cutting check: collapse (5,4) and (4,5); path from (4,4) to (5,5) must detour.
 mgr:abort("diag_check_reset")
 mgr:start("boss_elder_titan", 1, env.now)
 st = assert(mgr.active.etState)
 boss = st.boss
 nav = st.floorNav
 boss:SetAbsOrigin(makeVec(-240, -240, -128))
 st.lastSafePos = boss:GetAbsOrigin()
 assert(Floor.drop(mgr, st, st.tiles["et_tile_5_4"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_4_5"]) == true)
 local diagPath = nav:findSafePath(makeVec(240, 240, -128), makeVec(720, 720, -128), margin)
 assert(diagPath and #diagPath >= 2, "Diagonal gap between two collapsed orthogonal tiles must NOT allow corner-cutting")
 local prevD = makeVec(240, 240, -128)
 for i, wp in ipairs(diagPath) do
  assert(not nav:segmentCrossesPit(prevD, wp, margin), "Diagonal detour leg " .. i .. " clipped a collapsed tile")
  prevD = wp
 end

 -- 4. Stranded Titan / unreachable target: collapse all 8 neighbors around (4,4); Titan holds safely at rim.
 mgr:abort("moat_reset")
 mgr:start("boss_elder_titan", 1, env.now)
 st = assert(mgr.active.etState)
 boss = st.boss
 nav = st.floorNav
 boss:SetAbsOrigin(makeVec(240, 240, -128))
 st.lastSafePos = boss:GetAbsOrigin()
 hero:SetAbsOrigin(makeVec(1200, 240, -128))
 for dx = -1, 1 do
  for dy = -1, 1 do
   if not (dx == 0 and dy == 0) then
    assert(Floor.drop(mgr, st, st.tiles["et_tile_" .. (4 + dx) .. "_" .. (4 + dy)]) == true)
   end
  end
 end
 assert(nav:findSafePath(boss:GetAbsOrigin(), hero:GetAbsOrigin(), margin) == nil, "Surrounded Titan must have nil safe path")
 boss._orders = {}
 boss._faceCalls = {}
 Arena.step(team, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "stop", "Surrounded Titan must hold safely at rim with Stop()")
 assert(#boss._faceCalls >= 1, "Surrounded Titan must face the unreachable target")
 assert((boss.wcDiagPitHolds or 0) >= 1, "Expected wcDiagPitHolds increment")

 -- 4b. Regression (M2): Closer hero #1 stranded in a moat -> Titan retargets reachable hero #2 instead of freezing!
 mgr:abort("moat_retarget_reset")
 mgr:start("boss_elder_titan", 1, env.now)
 st = assert(mgr.active.etState)
 boss = st.boss
 nav = st.floorNav
 boss:SetAbsOrigin(makeVec(-240, 240, -128))
 st.lastSafePos = boss:GetAbsOrigin()
 local strandedHero = env.makeUnit("npc_dota_hero_lina", makeVec(720, 240, -128), DOTA_TEAM_GOODGUYS, true, 0) -- dist=960
 local reachableHero = env.makeUnit("npc_dota_hero_sven", makeVec(-240, 1290, -128), DOTA_TEAM_GOODGUYS, true, 1) -- dist=1050 > 960
 for gx = 4, 6 do
  for gy = 3, 5 do
   if not (gx == 5 and gy == 4) then
    assert(Floor.drop(mgr, st, st.tiles["et_tile_" .. gx .. "_" .. gy]) == true)
   end
  end
 end
 assert(nav:findSafePath(boss:GetAbsOrigin(), strandedHero:GetAbsOrigin(), margin) == nil, "Hero #1 must be stranded in moat")
 local multiTeam = { [0] = strandedHero, [1] = reachableHero }
 st.team = multiTeam
 boss._orders = {}
 Arena.step(multiTeam, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "attack" and boss._orders[1].target == reachableHero,
  "Titan must retarget reachable hero #2 when closer hero #1 is stranded in a moat")
 -- Restore team/state setup expected by steps 5-8 below (surrounded Titan at 4,4 = (240,240))
 mgr:abort("moat_step5_reset")
 mgr:start("boss_elder_titan", 1, env.now)
 st = assert(mgr.active.etState)
 boss = st.boss
 nav = st.floorNav
 boss:SetAbsOrigin(makeVec(240, 240, -128))
 st.lastSafePos = boss:GetAbsOrigin()
 hero:SetAbsOrigin(makeVec(1200, 240, -128))
 for dx = -1, 1 do
  for dy = -1, 1 do
   if not (dx == 0 and dy == 0) then
    assert(Floor.drop(mgr, st, st.tiles["et_tile_" .. (4 + dx) .. "_" .. (4 + dy)]) == true)
   end
  end
 end

 -- 5. 30 Hz safety rim-clamp skips externally motion-controlled boss, then clamps free boss cleanly.
 boss:SetAbsOrigin(makeVec(500, 240, -128))
 boss.wcDiagRimClamps = 0
 boss.IsCurrentlyHorizontalMotionControlled = function() return true end
 env.advance(0.06, 0.03)
 assert(boss.wcDiagRimClamps == 0, "30 Hz rim-clamp must skip while horizontal-motion-controlled")
 boss.IsCurrentlyHorizontalMotionControlled = function() return false end
 for _, extMod in ipairs({ "modifier_pudge_meat_hook", "modifier_wc_flight" }) do
  boss:AddNewModifier(boss, nil, extMod, {})
  env.advance(0.06, 0.03)
  assert(boss.wcDiagRimClamps == 0, "30 Hz rim-clamp must skip during " .. extMod)
  boss:RemoveModifierByName(extMod)
 end
 env.advance(0.06, 0.03)
 local clampedPos = boss:GetAbsOrigin()
 assert(not nav:isPointInPit(clampedPos, margin), "30 Hz rim-clamp must pull Titan out of pit margin: x=" .. tostring(clampedPos.x))
 assert((clampedPos - makeVec(500, 240, -128)):Length2D() < 120, "Rim-clamp must nudge locally, not teleport across arena")
 assert((boss.wcDiagRimClamps or 0) >= 1, "Expected wcDiagRimClamps increment")

 -- 6. Heroes STILL fall into collapsed tiles normally; Astral Spirits stay FLYING.
 assert(Floor.support(st, makeVec(720, 240, -128)) == false, "Collapsed tile (5,4) must still drop heroes (no support)")
 hero:SetAbsOrigin(makeVec(720, 240, -128))
 Floor.tick(mgr, st)
 assert(hero:HasModifier("modifier_wc_et_fall"), "Hero standing in collapsed tile must receive modifier_wc_et_fall")
 env.advance(st.cfg.dropTime + 0.1, 0.05)
 assert(not hero:IsAlive(), "Hero falling into collapsed tile must die after dropTime")
 assert(modifier_wc_et_projection:CheckState()[MODIFIER_STATE_FLYING] == true, "Astral Spirits must remain FLYING over pits")

 -- 7. Rising tiles remain blocked for Titan while supporting heroes; settling immediately re-opens direct path.
 hero._alive = true
 hero._hp = hero._maxHp
 hero:SetAbsOrigin(makeVec(1200, 240, -128))
 assert(Floor.restoreAll(mgr, st, { animate = true, origin = makeVec(240, 240, -128) }) == 8)
 assert(nav:isTileBlockedForTitan(5, 4) == true, "Rising tile (5,4) must remain blocked for Titan until landed")
 assert(Floor.support(st, makeVec(720, 240, -128)) == true, "Rising tile (5,4) must already support heroes")
 env.advance(st.cfg.riseMaxDelay + st.cfg.riseDuration + 0.15, 0.05)
 assert(nav:isTileBlockedForTitan(5, 4) == false, "Settled tile (5,4) must immediately become walkable for Titan")
 assert(nav:segmentCrossesPit(boss:GetAbsOrigin(), hero:GetAbsOrigin(), margin) == false, "Direct path must re-open after restore")
 boss._orders = {}
 Arena.step(team, true)
 assert(#boss._orders == 1 and boss._orders[1].kind == "attack", "Titan must resume direct MoveToTargetToAttack after restore")

 -- 8. Clean abort releases hook, particles, and tiles.
 mgr:abort("pkg5_et_pit_done")
 assert(boss.wcBehaviorHook == nil, "Abort must clear boss.wcBehaviorHook")
 assert(env.liveFxCount() == 0, "Abort leaked particles: " .. tostring(env.liveFxCount()))
 assert(#env.doubleDestroyed == 0, "Abort double-destroyed particles")
end

local function testArenaCfgScaling(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")

 -- Verify inner_3840 default profile (8x8x480 = 3840x3840, +/-1920, rim 240u, world_bounds +/-6144).
 assert(ArenaCfg.ACTIVE_PROFILE == "inner_3840")
 assert(Arena.getConfig().map.courtHalf == 1920 and Arena.getConfig().map.courtMeshHalf == 2160)
 assert(Arena.getConfig().map.worldBoundsHalf == 6144 and Arena.getConfig().map.coliseumHalf == 4880)
 assert(Arena.getSafeRadius() == 1700)
 assert(Arena.getPlaceRadius() == 270)
 assert(Arena.getWaveSpawnRadii()[1] == 1150 and Arena.getWaveSpawnRadii()[2] == 1400 and Arena.getWaveSpawnRadii()[3] == 1650)
 assert(Arena.getRooms().north.y == 4600 and Arena.getRooms().north.throneY == 5040)
 assert(Arena.getRooms().left.x == -4430 and Arena.getRooms().left.shopX == -5090 and Arena.getRooms().right.x == 4430)
 assert(Arena.getRooms().bottom.y == -4430 and Arena.getRooms().bottom.spawnY == -5230 and Arena.getRooms().bottom.padY == -4288 and Arena.getRooms().bottom.gateY == -3940)
 assert(ArenaCfg.courtLimit() == 1720)
 local clamped = ArenaCfg.clampPointToCourt({ x = 0, y = 0, z = -128 }, { x = 3200, y = -3200, z = -128 })
 assert(clamped.x == 1720 and clamped.y == -1720, "clampPointToCourt must clamp inner_3840 to +/-1720")
 assert(Run.getCourtHalf() == 1920 and Run.getCourtSafeRadius() == 1700 and Run.getCourtLimit() == 1720)
 assert(Run.getDuelArenaOffsetX() == 1050)
 local grid38 = ET.buildTileGrid({ x = 0, y = 0, z = -128 })
 local count38 = 0
 for _ in pairs(grid38) do count38 = count38 + 1 end
 assert(count38 == 64 and grid38.et_tile_0_0 ~= nil and grid38.et_tile_7_7 ~= nil and grid38["et_tile_-1_0"] == nil,
  "inner_3840 must build 8x8=64 tiles et_tile_0_0..et_tile_7_7")
 assert(grid38.et_tile_0_0.center.x == -1680 and grid38.et_tile_7_7.center.x == 1680 and grid38.et_tile_3_3.center.x == -240 and grid38.et_tile_4_4.center.x == 240)
 local eff38 = ET.effectiveCfg(ET.CFG)
 assert(eff38.gridMin == 0 and eff38.gridMax == 7 and eff38.gridCount == 8 and eff38.centerIdx == 3.5 and eff38.tileSize == 480)
 assert(eff38.rimWidth == 240 and eff38.rimCenterOffset == 2040 and eff38.restorativeStompRadius == 850)
 assert(eff38.spiritCount == 8 and eff38.spiritCooldown == 9.0 and eff38.north == 1920)
 assert(eff38.squareRadii[1] == 1350 and eff38.squareRadii[2] == 675)

 -- Verify ArenaCfg.detectFromMap() checks et_tile_7_7 FIRST, then negative corners (never misdetects et_tile_5_5 inside 0..7!).
 local origDetectFind = _G.Entities.FindByName
 _G.Entities.FindByName = function(_, _, name)
  if name == "et_tile_7_7" or name == "et_tile_5_5" or name == "et_tile_-5_-5" or name == "et_tile_-3_-3" or name == "et_tile_-2_-2" then return { id = name } end
  return nil
 end
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 assert(ArenaCfg.detectFromMap() == "inner_3840" and ArenaCfg.ACTIVE_PROFILE == "inner_3840",
  "detectFromMap must prioritize et_tile_7_7 -> inner_3840 over all others")
 _G.Entities.FindByName = function(_, _, name)
  if name == "et_tile_5_5" then return { id = name } end
  return nil
 end
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 assert(ArenaCfg.detectFromMap() == "current_6000", "et_tile_5_5 alone must NOT misdetect inner_5280")
 _G.Entities.FindByName = function(_, _, name)
  if name == "et_tile_-5_-5" or name == "et_tile_-3_-3" or name == "et_tile_-2_-2" then return { id = name } end
  return nil
 end
 assert(ArenaCfg.detectFromMap() == "inner_5280" and ArenaCfg.ACTIVE_PROFILE == "inner_5280",
  "detectFromMap must select inner_5280 on et_tile_-5_-5")
 _G.Entities.FindByName = function(_, _, name)
  if name == "et_tile_-3_-3" or name == "et_tile_-2_-2" then return { id = name } end
  return nil
 end
 assert(ArenaCfg.detectFromMap() == "enlarged_9000" and ArenaCfg.ACTIVE_PROFILE == "enlarged_9000",
  "detectFromMap must auto-select enlarged_9000 when et_tile_-3_-3 exists without et_tile_7_7/et_tile_-5_-5")
 _G.Entities.FindByName = function(_, _, name)
  return name == "et_tile_-2_-2" and { id = name } or nil
 end
 assert(ArenaCfg.detectFromMap() == "current_6000" and ArenaCfg.ACTIVE_PROFILE == "current_6000",
  "detectFromMap must fall back to current_6000 when only et_tile_-2_-2 exists")
 _G.Entities.FindByName = origDetectFind

 -- Verify legacy inner_5280 profile remains intact.
 ArenaCfg.ACTIVE_PROFILE = "inner_5280"
 assert(Arena.getConfig().map.courtHalf == 2640 and Arena.getConfig().map.courtMeshHalf == 2880)
 assert(ArenaCfg.courtLimit() == 2440 and Run.getDuelArenaOffsetX() == 1350)
 local innerGrid = ET.buildTileGrid({ x = 0, y = 0, z = -128 })
 local innerCount = 0
 for _ in pairs(innerGrid) do innerCount = innerCount + 1 end
 assert(innerCount == 121 and innerGrid.et_tile_5_5 ~= nil and innerGrid["et_tile_-5_-5"] ~= nil,
  "inner_5280 must build 11x11=121 tiles")
 ArenaCfg.ACTIVE_PROFILE = "inner_3840"

 -- Verify legacy current_6000 profile remains intact.
 local okLegacy, errLegacy = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  assert(Arena.getConfig().map.courtHalf == 3000)
  assert(Arena.getSafeRadius() == 1800)
  assert(Arena.getPlaceRadius() == 270)
  assert(Arena.getWaveSpawnRadii()[1] == 1900 and Arena.getWaveSpawnRadii()[2] == 2200 and Arena.getWaveSpawnRadii()[3] == 2500)
  assert(Arena.getRooms().north.y == 4720 and Arena.getRooms().left.x == -4550)
  assert(Run.config.safeRadius == 880 and Run.getSafeRadius() == 880)
  assert(Run.getCourtSafeRadius() == 1800 and Run.getCourtHalf() == 3000)
  assert(Run.getDuelArenaOffsetX() == 1400)
  local baseGrid = ET.buildTileGrid({ x = 0, y = 0, z = -128 })
  local baseCount = 0
  for _ in pairs(baseGrid) do baseCount = baseCount + 1 end
  assert(baseCount == 25 and baseGrid.et_tile_0_0.halfSize == 240, "current_6000 must build 5x5 grid with halfSize=240")
 end)
 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
 if not okLegacy then error(errLegacy, 0) end

 -- Temporarily switch to enlarged_9000 and always restore to inner_3840.
 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  assert(Arena.getConfig().map.courtHalf == 4500)
  assert(Arena.getSafeRadius() == 2800)
  assert(Arena.getPlaceRadius() == 320)
  local wr = Arena.getWaveSpawnRadii()
  assert(wr[1] == 2600 and wr[2] == 3000 and wr[3] == 3400, "enlarged_9000 waveSpawnRadii mismatch")
  assert(Arena.getRooms().north.y == 6220 and Arena.getRooms().left.x == -6050 and Arena.getRooms().right.x == 6050 and Arena.getRooms().bottom.y == -6050)
  assert(Run.getCourtHalf() == 4500 and Run.getCourtSafeRadius() == 2800)
  assert(Run.getSafeRadius() == 1320, "enlarged_9000 Run.getSafeRadius must scale 880*1.5=1320")
  assert(Run.getRoomCoords("north").y == 6220 and Run.getRoomCoords("left").x == -6050)
  assert(Run.getDuelArenaOffsetX() == 2100)

  -- Verify Arena.queue & Arena.place actually read enlarged radii.
  local origSpot = Arena.spot
  local capturedRadii = {}
  Arena.spot = function(_, _, r)
   capturedRadii[#capturedRadii + 1] = r
   return makeVec(0, 0, -128)
  end
  Arena.center = makeVec(0, 0, -128)
  Arena.pending = {}
  local dummyHero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
  Arena.place(dummyHero, 0)
  assert(capturedRadii[1] == 320, "Arena.place must use enlarged_9000 heroPlaceRadius=320, got " .. tostring(capturedRadii[1]))
  capturedRadii = {}
  Arena.queue({ pool = { "wolf" } }, 3, 0, { [0] = dummyHero }, env.now)
  assert(capturedRadii[1] == 3000 or capturedRadii[1] == 2600 or capturedRadii[1] == 3400,
   "Arena.queue must use enlarged_9000 waveSpawnRadii, got " .. tostring(capturedRadii[1]))
  for _, p in ipairs(Arena.pending) do
   ParticleManager:DestroyParticle(p.fx, true)
   ParticleManager:ReleaseParticleIndex(p.fx)
  end
  Arena.pending = {}
  Arena.spot = origSpot

  -- Verify TitanFloor + ET build 7x7 (49 tiles, tileSize=1216 per Package 6 [У]) and mount matching Hammer brushes.
  local bigGrid = ET.buildTileGrid({ x = 0, y = 0, z = -128 })
  local bigCount = 0
  for _ in pairs(bigGrid) do bigCount = bigCount + 1 end
  assert(bigCount == 49, "enlarged_9000 must build 7x7=49 tiles, got " .. tostring(bigCount))
  assert(bigGrid["et_tile_-3_3"] ~= nil and bigGrid["et_tile_-3_3"].halfSize == 608, "7x7 corner tile must have halfSize=608")
  assert(bigGrid["et_tile_-3_3"].center.x == -3648 and bigGrid["et_tile_-3_3"].center.y == 3648)

  env.populateGridBrushes(3, 1216, -168)
  local effCfg = ET.effectiveCfg(ET.CFG)
  assert(effCfg.gridHalf == 3 and effCfg.tileSize == 1216)
  assert(effCfg.rimWidth == 244 and effCfg.rimCenterOffset == 4378, "enlarged_9000 must overlay rimWidth=244 and rimCenterOffset=4378")
  assert(effCfg.restorativeStompRadius == 1200, "enlarged_9000 must overlay restorativeStompRadius=1200")
  assert(effCfg.spiritCount == 8 and effCfg.spiritCooldown == 14.0, "enlarged_9000 must overlay spiritCount=8 and spiritCooldown=14.0")
  assert(Floor.mount(bigGrid["et_tile_-3_3"], effCfg) == true, "Floor.mount must bind 1216u brush on enlarged_9000")
  -- Mismatched 480u cfg must be rejected on enlarged_9000.
  assert(Floor.mount(bigGrid["et_tile_0_0"], { tileSize = 480, gridHalf = 2 }) == false, "Floor.mount must reject mismatched 480u tileSize on enlarged_9000")

  -- Verify 7x7 outer-rim routing works around full collapsed column strictly on ±4378 inside ±4500.
  local bigSt = {
   cfg = effCfg,
   center = makeVec(0, 0, -128),
   tiles = bigGrid,
  }
  for gy = -3, 3 do
   bigGrid["et_tile_0_" .. gy].collapsed = true
   bigGrid["et_tile_0_" .. gy].state = "collapsed"
  end
  local nav = Floor.bind(bigSt)
  local p7 = nav:findSafePath(makeVec(-1216, 0, -128), makeVec(1216, 0, -128), 56)
  assert(p7 and #p7 >= 2, "7x7 full central barrier must route around via outer rim")
  local sawRim = false
  local prev = makeVec(-1216, 0, -128)
  for i, wp in ipairs(p7) do
   assert(not nav:isPointInPit(wp, 56), "7x7 detour waypoint " .. i .. " inside pit")
   assert(not nav:segmentCrossesPit(prev, wp, 56), "7x7 detour leg " .. i .. " crosses pit")
   assert(math.abs(wp.x) <= 4500 and math.abs(wp.y) <= 4500, "7x7 detour waypoint " .. i .. " exceeded ±4500 court bounds: " .. wp.x .. "," .. wp.y)
   if math.abs(math.abs(wp.y) - 4378) < 1e-3 then sawRim = true end
   prev = wp
  end
  assert(sawRim, "7x7 full column collapse must route over ±4378 outer rim ring (never ±4864)")

  -- Verify ET Earth Splitter scales cleanly on enlarged_9000 (north=5500, squareRadii={2100, 1050})
  assert(effCfg.north == 5500, "enlarged_9000 ET effectiveCfg.north must equal 5500, got " .. tostring(effCfg.north))
  assert(effCfg.squareRadii and effCfg.squareRadii[1] == 2100 and effCfg.squareRadii[2] == 1050,
   "enlarged_9000 ET effectiveCfg.squareRadii must equal {2100, 1050}")
 end)
 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
 assert(ArenaCfg.ACTIVE_PROFILE == "inner_3840", "ArenaCfg.ACTIVE_PROFILE must be restored to inner_3840")
 if not ok then error(err, 0) end
end

function M.run()
 local env = makeEnv()
 local ok, err = pcall(function()
  testPitAvoidance(env)
  testArenaCfgScaling(env)
 end)
 env.restore()
 if not ok then error(err, 0) end
 print("[WC] check_pkg5_et_arena passed (inner_3840 default 8x8, detectFromMap priority, ET pit avoidance, rim clamp, corner-cut guard, rising block, hero fall, 5280/6000/9000 compat)")
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg5_et_arena%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg5_et_arena%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
