-- Standalone Lua 5.1 / LuaJIT behavioral test suite for Package 6 Track 6A-1 (Elder Titan):
--   1. enlarged_9000 7x7x1216u destructible floor (8512x8512 aperture, 244u rim, 49 tiles),
--      outer rim A* routing strictly on +/-4378 inside +/-4500 (never +/-4864),
--      no diagonal corner-cutting, strict >50% threshold (24/49 false, 25/49 true),
--      and restorative Echo Stomp radius 1200 (vs 850 legacy current_6000 fallback).
--   2. 8 Astral Spirits on 14s cadence: exactly 4 pursuers + 4 intelligent interceptors,
--      observed-velocity-only motion tracking (zero future knowledge), distinct intact tile
--      reservations (zero duplicates), skipping collapsed tiles, <4 hero round-robin fallback,
--      0 living heroes graceful false, and mid-flight re-pick when a reserved tile collapses.
--   3. Square tile-center Echo Stomp (damage/sleep AoE == square warning == destroyed tile),
--      corner hit vs outside-edge miss, single-tile warning & destruction, ACT_DOTA_CAST_ABILITY_5,
--      Earth Splitter zero floor destruction on enlarged_9000 (north=5500, squareRadii={2100,1050}),
--      strict return-only buff accumulation, and zero leaked particles / stale reservations on cleanup.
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
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_VERTICAL",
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
  "modifier_wc_et_cast_lock", "modifier_wc_et_stun", "modifier_wc_trace",
 }
 for _, k in ipairs(trackedGlobals) do
  savedG[k] = rawget(_G, k)
 end
 for k in pairs(package.loaded) do
  if k:match("^winter%.") then package.loaded[k] = nil end
 end

 local env = {
  now = 20.0,
  uid = 0,
  entSeq = 0,
  fxSeq = 0,
  liveFx = {},
  doubleDestroyed = {},
  brushes = {},
  unitThinks = {},
  modeThinks = {},
  damageEvents = {},
  sounds = {},
  gestures = {},
  fxControls = {},
 }

 local function restore()
  local ArenaCfg = package.loaded["winter.arena_cfg"]
  if ArenaCfg then ArenaCfg.ACTIVE_PROFILE = "current_6000" end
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

 function env.populateGridBrushes(gridHalf, tileSize, brushMidZ)
  env.brushes = {}
  for gx = -gridHalf, gridHalf do
   for gy = -gridHalf, gridHalf do
    local id = "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
    env.brushes[#env.brushes + 1] = env.makeBrush(id, gx, gy, tileSize, brushMidZ)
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
   _mods = {},
   _orders = {},
   _gestures = {},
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
  function u:GetMana() return 500 end
  function u:GetMaxMana() return 500 end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:SetMana() end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:GetAttackTarget() return self._attackTarget end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:RespawnHero() self._alive = true; self._hp = self._maxHp; self._null = false end
  function u:Stop() self._orders[#self._orders + 1] = { kind = "stop" }; self._attackTarget = nil end
  function u:MoveToPosition(p) self._orders[#self._orders + 1] = { kind = "move", pos = makeVec(p.x, p.y, p.z) }; self._attackTarget = nil end
  function u:MoveToTargetToAttack(t) self._orders[#self._orders + 1] = { kind = "attack", target = t }; self._attackTarget = t end
  function u:EmitSound(s) env.sounds[#env.sounds + 1] = s end
  function u:StopSound() end
  function u:StartGesture(act)
   self._gestures[#self._gestures + 1] = act
   env.gestures[#env.gestures + 1] = { unit = self, act = act }
  end
  function u:StartGestureWithPlaybackRate(act)
   self._gestures[#self._gestures + 1] = act
   env.gestures[#env.gestures + 1] = { unit = self, act = act }
  end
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
 rawset(_G, "FindClearSpaceForUnit", function(u, p) if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end end)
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
  SetParticleControl = function(_, id, cp, val)
   env.fxControls[id] = env.fxControls[id] or {}
   env.fxControls[id][cp] = val
  end,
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
 rawset(_G, "PlayerResource", { SetCameraTarget = function() end })
 rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
 rawset(_G, "DOTA_TEAM_BADGUYS", 3)
 rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
 rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
 rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
 rawset(_G, "PATTACH_WORLDORIGIN", 2)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 3)
 rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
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

local function assertCleanState(env, mgr, st, team)
 assert(not next(st.spirits or {}), "st.spirits not empty after cleanup")
 assert(not next(st.reservedTiles or {}), "st.reservedTiles leaked entries after cleanup")
 assert(not next(st.heroMotion or {}), "st.heroMotion leaked entries after cleanup")
 assert(not next(mgr.world.unavailableZones or {}), "unavailableZones leaked after cleanup")
 for _, hz in pairs((mgr.objects and mgr.objects.hazards) or {}) do
  assert(not tostring(hz.kind):match("^et_"), "leaked ET hazard: " .. tostring(hz.kind))
 end
 for _, h in pairs(team or {}) do
  for _, modName in ipairs({
   "modifier_wc_et_sleep", "modifier_wc_et_stun", "modifier_wc_et_slow",
   "modifier_wc_et_order_body", "modifier_wc_et_order_spirit", "modifier_wc_et_fall",
  }) do
   assert(not h:HasModifier(modName), "leaked hero modifier: " .. modName)
  end
 end
 assert(env.liveFxCount() == 0, "leaked particles: " .. tostring(env.liveFxCount()))
 assert(#env.doubleDestroyed == 0, "double-destroyed particles: " .. tostring(#env.doubleDestroyed))
end

local function testFloorRimAndThreshold(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 require("winter.bosses.titan_modifiers")

 -- Legacy current_6000 fallback check before switching.
 assert(ArenaCfg.ACTIVE_PROFILE == "current_6000")
 local smallCfg = ET.effectiveCfg(ET.CFG)
 assert(smallCfg.gridHalf == 2 and smallCfg.tileSize == 480)
 assert(smallCfg.rimWidth == 1800 and smallCfg.rimCenterOffset == 1440)
 assert(smallCfg.restorativeStompRadius == 850)
 assert(smallCfg.spiritCount == 8 and smallCfg.spiritCooldown == 14.0 and smallCfg.spiritCastInterval == 14.0)

 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local eff = ET.effectiveCfg(ET.CFG)
  assert(eff.gridHalf == 3 and eff.tileSize == 1216)
  assert(eff.rimWidth == 244 and eff.rimCenterOffset == 4378)
  assert(eff.restorativeThreshold == 0.50 and eff.restorativeStompRadius == 1200)
  assert(eff.spiritCount == 8 and eff.spiritCooldown == 14.0 and eff.spiritCastInterval == 14.0)
  assert(eff.north == 5500 and eff.squareRadii[1] == 2100 and eff.squareRadii[2] == 1050)

  env.populateGridBrushes(3, 1216, -168)
  Arena.center = makeVec(0, 0, -128)
  Arena.foes = {}
  local hIn = env.makeUnit("npc_dota_hero_sven", makeVec(1180, 900, -128), DOTA_TEAM_GOODGUYS, true, 0)
  local hOut = env.makeUnit("npc_dota_hero_lina", makeVec(1220, 900, -128), DOTA_TEAM_GOODGUYS, true, 1)
  local team = { [0] = hIn, [1] = hOut }
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
  ET.init()
  mgr:start("boss_elder_titan", 2, env.now)
  local st = assert(mgr.active.etState)
  local nav = assert(st.floorNav)

  -- Verify 7x7x1216u aperture = 8512x8512 (+/-4256), court = +/-4500, rim = 244u.
  local count = 0
  for _, t in pairs(st.tiles) do
   count = count + 1
   assert(t.halfSize == 608)
   assert(t.brush ~= nil and not t.brush:IsNull())
  end
  assert(count == 49, "expected 49 tiles on 7x7, got " .. count)
  assert((3 + 0.5) * 1216 == 4256 and 4500 - 4256 == 244)
  local bState = mgr.bosses:getBoss("elder_titan")
  local bPattern = bState and bState.patterns and bState.patterns.astral_spirits
  assert(bPattern and bPattern.cooldown == 14.0, "astral_spirits cooldown must equal 14.0")

  -- 1a. Full collapsed central column (gx=0, gy=-3..3) -> routes across +/-4378 north/south rim.
  st.boss:SetAbsOrigin(makeVec(-2432, 0, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  for gy = -3, 3 do
   assert(Floor.drop(mgr, st, st.tiles["et_tile_0_" .. gy]) == true)
  end
  local pCol = nav:findSafePath(makeVec(-1216, 0, -128), makeVec(1216, 0, -128), 56)
  assert(pCol and #pCol >= 2, "expected rim detour around full collapsed column")
  local sawColRim = false
  local prev = makeVec(-1216, 0, -128)
  for i, wp in ipairs(pCol) do
   assert(math.abs(wp.x) <= 4500 and math.abs(wp.y) <= 4500, "column rim wp " .. i .. " outside +/-4500")
   assert(math.abs(wp.y) < 4800, "column rim wp must NEVER use legacy +/-4864")
   assert(not nav:isPointInPit(wp, 56), "column rim wp " .. i .. " in pit")
   assert(not nav:segmentCrossesPit(prev, wp, 56), "column rim segment " .. i .. " crosses pit")
   if math.abs(math.abs(wp.y) - 4378) < 1e-3 then sawColRim = true end
   prev = wp
  end
  assert(sawColRim, "expected waypoint strictly on +/-4378 rim for collapsed column")
  Floor.restoreAll(mgr, st, { animate = false })

  -- 1b. Full collapsed central row (gy=0, gx=-3..3) -> routes across +/-4378 east/west rim.
  st.boss:SetAbsOrigin(makeVec(0, -2432, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  for gx = -3, 3 do
   assert(Floor.drop(mgr, st, st.tiles["et_tile_" .. gx .. "_0"]) == true)
  end
  local pRow = nav:findSafePath(makeVec(0, -1216, -128), makeVec(0, 1216, -128), 56)
  assert(pRow and #pRow >= 2, "expected rim detour around full collapsed row")
  local sawRowRim = false
  prev = makeVec(0, -1216, -128)
  for i, wp in ipairs(pRow) do
   assert(math.abs(wp.x) <= 4500 and math.abs(wp.y) <= 4500, "row rim wp " .. i .. " outside +/-4500")
   assert(not nav:isPointInPit(wp, 56), "row rim wp " .. i .. " in pit")
   assert(not nav:segmentCrossesPit(prev, wp, 56), "row rim segment " .. i .. " crosses pit")
   if math.abs(math.abs(wp.x) - 4378) < 1e-3 then sawRowRim = true end
   prev = wp
  end
  assert(sawRowRim, "expected waypoint strictly on +/-4378 rim for collapsed row")
  Floor.restoreAll(mgr, st, { animate = false })

  -- 1c. Outer corner (3,3) collapsed -> rim route must go via (4378, 4378) without cutting corner.
  assert(Floor.drop(mgr, st, st.tiles["et_tile_3_3"]) == true)
  local pCorner = nav:findSafePath(makeVec(3648, 4378, -128), makeVec(4378, 3648, -128), 56)
  assert(pCorner and #pCorner >= 2, "expected outer corner rim detour")
  prev = makeVec(3648, 4378, -128)
  local sawCorner = false
  for i, wp in ipairs(pCorner) do
   assert(math.abs(wp.x) <= 4500 and math.abs(wp.y) <= 4500, "corner wp outside +/-4500")
   assert(not nav:segmentCrossesPit(prev, wp, 56), "corner segment " .. i .. " clips pit (3,3)")
   if math.abs(wp.x - 4378) < 1e-3 and math.abs(wp.y - 4378) < 1e-3 then sawCorner = true end
   prev = wp
  end
  assert(sawCorner, "corner detour must pass through (4378, 4378)")
  Floor.restoreAll(mgr, st, { animate = false })

  -- 1d. Strict >50% threshold on 49 tiles: 24/49 does NOT restore; 25/49 DOES trigger radius 1200 restorative stomp.
  st.boss:SetAbsOrigin(makeVec(0, 900, -128))
  local ordered = {}
  for _, t in pairs(st.tiles) do
   if t.id ~= "et_tile_0_1" then ordered[#ordered + 1] = t end
  end
  table.sort(ordered, function(a, b) return a.id < b.id end)
  for i = 1, 24 do assert(Floor.drop(mgr, st, ordered[i]) == true) end
  local s24 = Floor.getDestructionStats(st)
  assert(s24.destroyed == 24 and s24.total == 49 and not s24.exceedsThreshold, "24/49 must NOT exceed 50%")
  assert(ET.castRestorativeStomp(mgr, st, false) == false)
  st.nextActionAt = env.now + 999
  mgr:update(env.now)
  assert(st.restorative == nil, "onTick must NOT start restorative stomp at 24/49")

  assert(Floor.drop(mgr, st, ordered[25]) == true)
  local s25 = Floor.getDestructionStats(st)
  assert(s25.destroyed == 25 and s25.total == 49 and s25.exceedsThreshold, "25/49 MUST exceed 50%")
  hIn:SetAbsOrigin(makeVec(1180, 900, -128))  -- dist = 1180 <= 1200
  hOut:SetAbsOrigin(makeVec(1220, 900, -128)) -- dist = 1220 > 1200
  local dmgBefore = #env.damageEvents
  mgr:update(env.now)
  assert(st.restorative ~= nil and st.restorative.radius == 1200, "restorative stomp must use radius 1200 on enlarged_9000")
  env.advance(st.cfg.restorativeStompWindup + 0.15, 0.03)
  assert(st.restorative == nil)
  assert(Floor.getDestructionStats(st).destroyed == 0, "all 25 collapsed tiles must restore")
  local hitIn, hitOut = 0, 0
  for i = dmgBefore + 1, #env.damageEvents do
   local ev = env.damageEvents[i]
   if ev.victim == hIn then hitIn = hitIn + ev.damage end
   if ev.victim == hOut then hitOut = hitOut + ev.damage end
  end
  assert(hitIn == eff.restorativeStompDamage and hitOut == 0, "radius 1200 must hit 1180u and miss 1220u")
  assert(hIn:HasModifier("modifier_wc_et_stun") and not hOut:HasModifier("modifier_wc_et_stun"))

  -- Verify radial wave rising -> solid settles cleanly.
  env.advance(st.cfg.riseMaxDelay + st.cfg.riseDuration + 0.15, 0.03)
  for _, t in pairs(st.tiles) do assert(t.state == "solid" and not t.collapsed) end

  mgr:abort("pkg6_floor_done")
  assertCleanState(env, mgr, st, team)
 end)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 if not ok then error(err, 0) end
end

local function testEightSpiritsRolesAndInterception(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 local Spirit = require("winter.bosses.titan_spirit")
 require("winter.bosses.titan_modifiers")

 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  env.populateGridBrushes(3, 1216, -168)
  Arena.center = makeVec(0, 0, -128)
  Arena.foes = {}

  -- 4-player team: 3 moving along distinct vectors + 1 stationary.
  local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(-1216, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
  local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(0, 1216, -128), DOTA_TEAM_GOODGUYS, true, 1)
  local h3 = env.makeUnit("npc_dota_hero_pudge", makeVec(1216, 1216, -128), DOTA_TEAM_GOODGUYS, true, 2)
  local h4 = env.makeUnit("npc_dota_hero_io", makeVec(0, -1216, -128), DOTA_TEAM_GOODGUYS, true, 3)
  local team = { [0] = h1, [1] = h2, [2] = h3, [3] = h4 }
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
  ET.init()
  mgr:start("boss_elder_titan", 4, env.now)
  local st = assert(mgr.active.etState)
  st.boss:SetAbsOrigin(makeVec(0, 2432, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  st.nextActionAt = env.now + 999

  -- Record observed movement over 0.4s (zero future knowledge).
  for step = 1, 4 do
   env.now = env.now + 0.1
   h1:SetAbsOrigin(makeVec(-1216 + step * 60, 0, -128))            -- moving +X (600 u/s)
   h2:SetAbsOrigin(makeVec(0, 1216 - step * 50, -128))             -- moving -Y (500 u/s)
   h3:SetAbsOrigin(makeVec(1216 + step * 40, 1216 + step * 40, -128)) -- moving +X/+Y
   ET.recordHeroMotion(st, env.now)
  end
  local m1 = assert(st.heroMotion[h1:entindex()])
  local m4 = assert(st.heroMotion[h4:entindex()])
  assert(m1.vx > 500 and math.abs(m1.vy) < 1e-3, "h1 observed velocity must point +X")
  assert(m4.speed == 0, "stationary h4 must have 0 observed speed")

  -- Collapse tile (0,0) directly ahead of h1 to verify interceptor skips already-collapsed tiles.
  assert(Floor.drop(mgr, st, st.tiles["et_tile_0_0"]) == true)

  -- Cast 8 Astral Spirits: 4 pursuers + 4 interceptors, 8 unique tile reservations.
  assert(ET.castAstralSpirits(mgr, st) == true)
  assert(#st.spirits == 8, "expected 8 Astral Spirits, got " .. #st.spirits)
  local pursuers, interceptors = 0, 0
  local seenTiles = {}
  local pursuerByHero = {}
  local interceptorByHero = {}
  for _, sp in ipairs(st.spirits) do
   assert(sp.targetTile ~= nil, "every spirit must target an intact tile")
   assert(not sp.targetTile.collapsed, "spirit must never target a collapsed tile")
   assert(not seenTiles[sp.targetTile.id], "duplicate tile reservation detected: " .. tostring(sp.targetTile.id))
   seenTiles[sp.targetTile.id] = sp
   assert(st.reservedTiles[sp.targetTile.id] == sp, "st.reservedTiles must map tile id -> spirit record")
   if sp.role == "pursuer" then
    pursuers = pursuers + 1
    assert(sp.targetHero ~= nil)
    pursuerByHero[sp.targetHero] = sp
   elseif sp.role == "interceptor" then
    interceptors = interceptors + 1
    assert(sp.targetHero ~= nil)
    interceptorByHero[sp.targetHero] = sp
   else
    error("unexpected spirit role: " .. tostring(sp.role))
   end
  end
  assert(pursuers == 4 and interceptors == 4, "expected 4 pursuers + 4 interceptors")
  assert(pursuerByHero[h1] and pursuerByHero[h2] and pursuerByHero[h3] and pursuerByHero[h4], "all 4 living heroes must get a pursuer")

  -- Verify moving-hero interceptors pick intact tiles strictly ahead along observed velocity vectors.
  for _, pair in ipairs({
   { hero = h1, dx = 1, dy = 0, name = "h1(+X)" },
   { hero = h2, dx = 0, dy = -1, name = "h2(-Y)" },
   { hero = h3, dx = 1, dy = 1, name = "h3(+X+Y)" },
  }) do
   local spInt = assert(interceptorByHero[pair.hero])
   local hp = pair.hero:GetAbsOrigin()
   local dot = (spInt.targetTile.center.x - hp.x) * pair.dx + (spInt.targetTile.center.y - hp.y) * pair.dy
   assert(dot > 0, "interceptor for " .. pair.name .. " must pick intact tile ahead of hero, got " .. spInt.targetTile.id)
   assert(spInt.targetTile.id ~= "et_tile_0_0", "interceptor must skip collapsed tile et_tile_0_0")
  end
  -- Stationary hero h4 interceptor must pick a distinct intact flanking tile (not h4's own tile, not boss tile).
  local sp4Int = assert(interceptorByHero[h4])
  assert(sp4Int.targetTile.id ~= pursuerByHero[h4].targetTile.id)
  assert(not ET.isInsideTile(st.boss:GetAbsOrigin(), sp4Int.targetTile))

  -- Test mid-flight tile collapse re-pick: drop interceptor #1's tile and tick once.
  local victimSp = interceptorByHero[h1]
  local oldTileId = victimSp.targetTile.id
  assert(Floor.drop(mgr, st, st.tiles[oldTileId]) == true)
  Spirit.tick(st, victimSp)
  assert(victimSp.targetTile ~= nil and victimSp.targetTile.id ~= oldTileId and not victimSp.targetTile.collapsed,
   "spirit must release collapsed tile and re-pick an intact tile mid-flight")
  assert(st.reservedTiles[oldTileId] == nil, "old collapsed tile reservation must be cleared")
  assert(st.reservedTiles[victimSp.targetTile.id] == victimSp, "new tile must be reserved by spirit")

  -- Test zero-future-knowledge: if h1 had moved +X only before abort, fresh encounter resets heroMotion.
  mgr:abort("pkg6_4hero_done")
  assertCleanState(env, mgr, st, team)

  -- <4 hero fallback (1-hero & 2-hero): still 4 pursuers + 4 interceptors, zero duplicate tiles!
  for _, case in ipairs({
   { name = "1-hero", team = { [0] = h1 } },
   { name = "2-hero", team = { [0] = h1, [1] = h2 } },
  }) do
   local m2 = Manager.new({ timeFn = function() return env.now end })
   m2:bind({ arena = Arena, run = Run, runState = Run.new(), team = case.team })
   m2:start("boss_elder_titan", #case.team, env.now)
   local s2 = assert(m2.active.etState)
   assert(ET.castAstralSpirits(m2, s2) == true)
   assert(#s2.spirits == 8, case.name .. " must still spawn 8 spirits")
   local p2, i2, seen2 = 0, 0, {}
   local hitHero = {}
   for _, sp in ipairs(s2.spirits) do
    assert(sp.targetTile and not seen2[sp.targetTile.id], case.name .. " duplicate tile reservation: " .. tostring(sp.targetTile and sp.targetTile.id))
    seen2[sp.targetTile.id] = true
    if sp.role == "pursuer" then
     p2 = p2 + 1
     hitHero[sp.targetHero] = true
    elseif sp.role == "interceptor" then
     i2 = i2 + 1
    end
   end
   assert(p2 == 4 and i2 == 4, case.name .. " must split 4 pursuers + 4 interceptors")
   for _, hero in pairs(case.team) do
    assert(hitHero[hero], case.name .. " every living hero must be pursued")
   end
   m2:abort("pkg6_" .. case.name .. "_done")
   assertCleanState(env, m2, s2, case.team)
  end

  -- 0 living heroes graceful false.
  local deadHero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
  deadHero:ForceKill()
  local m0 = Manager.new({ timeFn = function() return env.now end })
  m0:bind({ arena = Arena, run = Run, runState = Run.new(), team = { [0] = deadHero } })
  m0:start("boss_elder_titan", 1, env.now)
  local s0 = assert(m0.active.etState)
  assert(#ET.planSpirits(s0) == 0 and ET.castAstralSpirits(m0, s0) == false)
  m0:abort("pkg6_0hero_done")
  assertCleanState(env, m0, s0, { [0] = deadHero })
 end)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 if not ok then error(err, 0) end
end

local function testSquareTileCenterStompAndSplitter(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 local Spirit = require("winter.bosses.titan_spirit")
 require("winter.bosses.titan_modifiers")

 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  env.populateGridBrushes(3, 1216, -168)
  Arena.center = makeVec(0, 0, -128)
  Arena.foes = {}

  -- Target tile et_tile_1_0 has center (1216, 0), halfSize = 608.
  -- Corner hero at (1216 + 598, 0 + 598) has Euclidean distance ~845.7 > 608, MUST BE HIT!
  -- Edge-outside hero at (1216 + 630, 0) MUST BE MISSED!
  local hCorner = env.makeUnit("npc_dota_hero_sven", makeVec(1814, 598, -128), DOTA_TEAM_GOODGUYS, true, 0)
  local hOutside = env.makeUnit("npc_dota_hero_lina", makeVec(1846, 0, -128), DOTA_TEAM_GOODGUYS, true, 1)
  local team = { [0] = hCorner, [1] = hOutside }
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
  ET.init()
  mgr:start("boss_elder_titan", 2, env.now)
  local st = assert(mgr.active.etState)
  st.boss:SetAbsOrigin(makeVec(-2432, 0, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  st.nextActionAt = env.now + 999

  local tile = assert(st.tiles["et_tile_1_0"])
  assert(Spirit.isPointInTileSquare(hCorner:GetAbsOrigin(), tile) == true, "corner inside square must return true")
  assert((hCorner:GetAbsOrigin() - makeVec(tile.center.x, tile.center.y, -128)):Length2D() > tile.halfSize,
   "corner sanity check: Euclidean distance must exceed halfSize=608")
  assert(Spirit.isPointInTileSquare(hOutside:GetAbsOrigin(), tile) == false, "outside tile edge must return false")

  env.gestures = {}
  local sp = Spirit.send(st, { dest = makeVec(1216, 0, -128), targetTile = tile, role = "interceptor", mode = "interceptor", anchorDelay = 0 })
  assert(st.reservedTiles[tile.id] == sp)
  -- Move spirit directly to exact tile center & start stomp windup.
  sp.unit:SetAbsOrigin(makeVec(tile.center.x, tile.center.y, -128))
  assert(Spirit.startStomp(st, sp) == true)
  local rec = assert(sp.stompRecord)
  assert(rec.shape == "square" and rec.halfSize == 608 and rec.tile == tile)
  assert(rec.pos.x == tile.center.x and rec.pos.y == tile.center.y, "stomp must center on tile.center")
  assert(#rec.warnCorners == 4, "square warning must record 4 exact corners")
  local hz = assert(mgr.objects.hazards[rec.id])
  assert(hz.shape == "square" and hz.width == 1216 and hz.radius == 608)

  -- Verify ACT_DOTA_CAST_ABILITY_5 gesture used on spirit windup.
  local sawAct5 = false
  for _, g in ipairs(env.gestures) do
   if g.unit == sp.unit and g.act == ACT_DOTA_CAST_ABILITY_5 then sawAct5 = true end
  end
  assert(sawAct5, "spirit stomp windup must trigger ACT_DOTA_CAST_ABILITY_5")

  -- Verify EXACTLY 1 tile is warned (adjacent tiles remain solid).
  local warnedCount = 0
  for _, t in pairs(st.tiles) do
   if t.state == "warning" then
    warnedCount = warnedCount + 1
    assert(t == tile, "wrong tile warned: " .. t.id)
   end
  end
  assert(warnedCount == 1, "spirit stomp must warn strictly 1 tile, got " .. warnedCount)

  -- Verify corner warning particles exist and sit at tile corners.
  assert(#rec.effects == 5, "expected 1 spiritCast + 4 corner ring FX in record.effects, got " .. #rec.effects)

  -- Resolve stomp: corner hit, outside miss, exactly 1 tile destroyed, reservation cleared, stack deferred until return.
  local dmgBefore = #env.damageEvents
  local hitNew = Spirit.finishStomp(st, sp, true)
  assert(hitNew == 1, "expected 1 unique hero hit (corner), got " .. hitNew)
  assert(st.reservedTiles[tile.id] == nil, "reservation must clear upon stomp resolution")
  assert(st.bonusStacks == 0, "bonus stacks must wait until spirit physically returns")
  assert(hCorner:HasModifier("modifier_wc_et_sleep") and not hOutside:HasModifier("modifier_wc_et_sleep"))
  local cornerDmg, outDmg = 0, 0
  for i = dmgBefore + 1, #env.damageEvents do
   local ev = env.damageEvents[i]
   if ev.victim == hCorner then cornerDmg = cornerDmg + ev.damage end
   if ev.victim == hOutside then outDmg = outDmg + ev.damage end
  end
  assert(cornerDmg == st.cfg.echoStompDamage and outDmg == 0)

  local collapsedCount = 0
  for _, t in pairs(st.tiles) do
   if t.collapsed then
    collapsedCount = collapsedCount + 1
    assert(t == tile, "unexpected tile collapsed: " .. t.id)
   end
  end
  assert(collapsedCount == 1, "spirit stomp must destroy strictly 1 tile, got " .. collapsedCount)

  -- Advance until spirit returns to Titan -> bonusStacks becomes 1.
  for _ = 1, 200 do
   env.advance(0.05, 0.03)
   if #st.spirits == 0 then break end
  end
  assert(#st.spirits == 0 and st.bonusStacks == 1, "expected 1 bonus stack after spirit return")

  -- Earth Splitter on enlarged_9000 uses north=5500, squareRadii={2100,1050} and destroys 0 tiles.
  Floor.restoreAll(mgr, st, { animate = false })
  for _, pat in ipairs({ "single_line", "cross_split", "radial_fissure" }) do
   assert(ET.castEarthSplitter(mgr, st, pat) == true)
   if pat == "single_line" then
    assert(st.split.lines[1].a.y == 5500, "enlarged_9000 single_line must start at north=5500")
   elseif pat == "radial_fissure" then
    assert(math.abs(st.split.lines[1].a.x) == 2100 and math.abs(st.split.lines[5].a.x) == 1050,
     "enlarged_9000 radial_fissure must use squareRadii={2100,1050}")
   end
   env.advance(12.0, 0.05)
   assert(Floor.getDestructionStats(st).destroyed == 0, "Earth Splitter (" .. pat .. ") must destroy 0 tiles")
  end

  -- Mid-stomp abort leaves 0 leaked FX / 0 double destroys / 0 stale reservations.
  local tile2 = assert(st.tiles["et_tile_-1_0"])
  local spAbort = Spirit.send(st, { dest = makeVec(-1216, 0, -128), targetTile = tile2, role = "interceptor", mode = "interceptor", anchorDelay = 0 })
  spAbort.unit:SetAbsOrigin(makeVec(tile2.center.x, tile2.center.y, -128))
  assert(Spirit.startStomp(st, spAbort) == true)
  mgr:abort("pkg6_mid_stomp_abort")
  assertCleanState(env, mgr, st, team)
 end)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 if not ok then error(err, 0) end
end

function M.run()
 local env = makeEnv()
 local ok, err = pcall(function()
  testFloorRimAndThreshold(env)
  testEightSpiritsRolesAndInterception(env)
  testSquareTileCenterStompAndSplitter(env)
 end)
 env.restore()
 if not ok then error(err, 0) end
 print("[WC] check_pkg6_et_8spirits passed (7x7x1216u floor, 244u +/-4378 rim A*, >50% & 1200u restorative, 8 spirits 4P+4I, square tile-center stomp, 0-tile splitter, clean abort)")
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg6_et_8spirits%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg6_et_8spirits%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
