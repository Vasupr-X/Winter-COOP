-- Standalone Lua 5.1 / LuaJIT behavioral test suite for W1-1 (Elder Titan on inner_5280):
--   1. inner_5280 11x11x480u destructible floor (5280x5280 aperture, +/-2640, 240u rim +/-2640..+/-2880, 121 tiles),
--      outer rim A* routing strictly on +/-2760 inside +/-2880, no diagonal corner-cutting,
--      strict >50% threshold (60/121 false, 61/121 true), and restorative Echo Stomp radius 950.
--   2. 8 Astral Spirits on 9.0s cadence (speed=1050, returnSpeed=1350, stagger=0.15s): 4 pursuers + 4 interceptors,
--      observed-velocity-only motion tracking (zero future knowledge), distinct intact tile reservations,
--      skipping collapsed tiles, <4 hero round-robin fallback, 0 living heroes graceful false,
--      and mid-flight re-pick when a reserved tile collapses.
--   3. Square tile-center Echo Stomp (damage/sleep AoE == tile square, corner hit vs outside-edge miss),
--      single centered telegraph ring matching tile halfSize=240 (NOT 4 tiny 96u corner dots),
--      ACT_DOTA_CAST_ABILITY_5, return-only buff accumulation, and clean abort/cleanup.
--   4. Earth Splitter Valve KV parity: crack_width=315 radius (630u total), splitterLength=2400,
--      splitterWindup=2.7182, splitSpeed=1100, castPoint=0.4, flat 380 split 50/50 phys/mag,
--      Interrupt() on hit, skips invulnerable/out-of-game, smooth modifier_wc_et_splitter_pull (0.22s),
--      ReleaseParticleIndex-only on natural detonation vs DestroyParticle on abort,
--      S.clear cast-lock guard while restorative/castLockUntil active, zero-length segment guard,
--      and bossFree(st) unlocking ET after 0.4s castPoint while st.split.started == true.
--   5. Real BossAI pacing test across multiple seeds on inner_5280: Cast 1 <= 10% tiles (8/121 = 6.61%),
--      reliably reaching 61/121 and triggering Restorative Echo Stomp within <= 100s.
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
 for _, k in ipairs(trackedGlobals) do savedG[k] = rawget(_G, k) end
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
  clearSpaceCalls = {},
  sounds = {},
  gestures = {},
  fxControls = {},
  traversable = true,
  blocked = false,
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
   _invuln = false,
   _outOfGame = false,
   _interrupted = 0,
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
  function u:IsInvulnerable() return self._invuln end
  function u:IsOutOfGame() return self._outOfGame end
  function u:IsStunned() return false end
  function u:IsHexed() return false end
  function u:Interrupt() self._interrupted = self._interrupted + 1 end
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
  function u:RemoveHorizontalMotionController() self._removedHMC = (self._removedHMC or 0) + 1 end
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
  IsTraversable = function() return env.traversable end,
  IsBlocked = function() return env.blocked end,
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
   "modifier_wc_et_splitter_pull",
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

 assert(ArenaCfg.ACTIVE_PROFILE == "inner_3840", "default profile must be inner_3840")
 local eff = ET.effectiveCfg(ET.CFG)
 assert(eff.gridMin == 0 and eff.gridMax == 7 and eff.gridCount == 8 and eff.centerIdx == 3.5 and eff.tileSize == 480)
 assert(eff.rimWidth == 240 and eff.rimCenterOffset == 2040)
 assert(eff.restorativeThreshold == 0.50 and eff.restorativeStompRadius == 850)
 assert(eff.echoStompWindup == 2.4 and eff.minSpiritStompSeparation == 720)
 assert(eff.spiritCount == 8 and eff.spiritCooldown == 9.0 and eff.spiritCastInterval == 9.0)
 assert(eff.speed == 1050 and eff.returnSpeed == 1350 and eff.spiritAnchorStagger == 0.15)
 assert(eff.north == 1920 and eff.squareRadii[1] == 1350 and eff.squareRadii[2] == 675)
 assert(eff.splitterWidth == 630 and eff.splitterLength == 2400 and math.abs(eff.splitterWindup - 2.7182) < 1e-4)
 assert(eff.splitSpeed == 1100 and eff.castPoint == 0.4 and eff.splitterDamage == 380)

 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}
 local hIn = env.makeUnit("npc_dota_hero_sven", makeVec(820, 650, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local hOut = env.makeUnit("npc_dota_hero_lina", makeVec(880, 650, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local team = { [0] = hIn, [1] = hOut }
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
 ET.init()
 mgr:start("boss_elder_titan", 2, env.now)
 local st = assert(mgr.active.etState)
 local nav = assert(st.floorNav)

 -- Verify 8x8x480u aperture = 3840x3840 (+/-1920), mesh = +/-2160, rim = 240u, et_tile_0_0..et_tile_7_7.
 local count = 0
 for _, t in pairs(st.tiles) do
  count = count + 1
  assert(t.halfSize == 240)
  assert(t.brush ~= nil and not t.brush:IsNull())
 end
 assert(count == 64, "expected 64 tiles on 8x8, got " .. count)
 assert(st.tiles.et_tile_0_0 ~= nil and st.tiles.et_tile_7_7 ~= nil and st.tiles["et_tile_-1_0"] == nil)
 assert(st.tiles.et_tile_0_0.center.x == -1680 and st.tiles.et_tile_7_7.center.x == 1680)
 local bState = mgr.bosses:getBoss("elder_titan")
 local bPattern = bState and bState.patterns and bState.patterns.astral_spirits
 assert(bPattern and bPattern.cooldown == 9.0, "astral_spirits cooldown must equal 9.0 on inner_3840")

 -- 1a. Full collapsed column (gx=4, gy=0..7) -> routes across +/-2040 north/south rim.
 st.boss:SetAbsOrigin(makeVec(-720, 240, -128))
 st.lastSafePos = st.boss:GetAbsOrigin()
 for gy = 0, 7 do
  assert(Floor.drop(mgr, st, st.tiles["et_tile_4_" .. gy]) == true)
 end
 local pCol = nav:findSafePath(makeVec(-240, 240, -128), makeVec(720, 240, -128), 56)
 assert(pCol and #pCol >= 2, "expected rim detour around full collapsed column")
 local sawColRim = false
 local prev = makeVec(-240, 240, -128)
 for i, wp in ipairs(pCol) do
  assert(math.abs(wp.x) <= 2160 and math.abs(wp.y) <= 2160, "column rim wp " .. i .. " outside +/-2160")
  assert(not nav:isPointInPit(wp, 56), "column rim wp " .. i .. " in pit")
  assert(not nav:segmentCrossesPit(prev, wp, 56), "column rim segment " .. i .. " crosses pit")
  if math.abs(math.abs(wp.y) - 2040) < 1e-3 then sawColRim = true end
  prev = wp
 end
 assert(sawColRim, "expected waypoint strictly on +/-2040 rim for collapsed column")
 Floor.restoreAll(mgr, st, { animate = false })

 -- 1b. Outer corner (7,7) collapsed -> rim route passes via (2040, 2040).
 assert(Floor.drop(mgr, st, st.tiles["et_tile_7_7"]) == true)
 local pCorner = nav:findSafePath(makeVec(1200, 2040, -128), makeVec(2040, 1200, -128), 56)
 assert(pCorner and #pCorner >= 2, "expected outer corner rim detour")
 prev = makeVec(1200, 2040, -128)
 local sawCorner = false
 for i, wp in ipairs(pCorner) do
  assert(math.abs(wp.x) <= 2160 and math.abs(wp.y) <= 2160, "corner wp outside +/-2160")
  assert(not nav:segmentCrossesPit(prev, wp, 56), "corner segment " .. i .. " clips pit (7,7)")
  if math.abs(wp.x - 2040) < 1e-3 and math.abs(wp.y - 2040) < 1e-3 then sawCorner = true end
  prev = wp
 end
 assert(sawCorner, "corner detour must pass through (2040, 2040)")
 Floor.restoreAll(mgr, st, { animate = false })

 -- 1c. Frozen owner threshold on 64 tiles: 31/64 does NOT restore; 32/64 (50%) DOES trigger radius 850 restorative stomp.
 st.boss:SetAbsOrigin(makeVec(0, 650, -128))
 local ordered = {}
 for _, t in pairs(st.tiles) do
  if not ET.isInsideTile(st.boss:GetAbsOrigin(), t) then ordered[#ordered + 1] = t end
 end
 table.sort(ordered, function(a, b) return a.id < b.id end)
 for i = 1, 31 do assert(Floor.drop(mgr, st, ordered[i]) == true) end
 local s31 = Floor.getDestructionStats(st)
 assert(s31.destroyed == 31 and s31.total == 64 and not s31.exceedsThreshold, "31/64 must NOT trigger restorative stomp")
 assert(ET.castRestorativeStomp(mgr, st, false) == false)
 st.nextActionAt = env.now + 999
 mgr:update(env.now)
 assert(st.restorative == nil, "onTick must NOT start restorative stomp at 31/64")

 assert(Floor.drop(mgr, st, ordered[32]) == true)
 local s32 = Floor.getDestructionStats(st)
 assert(s32.destroyed == 32 and s32.total == 64 and s32.exceedsThreshold, "32/64 (50%) MUST trigger restorative stomp")
 hIn:SetAbsOrigin(makeVec(830, 650, -128))  -- dist = 830 <= 850
 hOut:SetAbsOrigin(makeVec(870, 650, -128)) -- dist = 870 > 850
 local dmgBefore = #env.damageEvents
 mgr:update(env.now)
 assert(st.restorative ~= nil and st.restorative.radius == 850, "restorative stomp must use radius 850 on inner_3840")
 env.advance(st.cfg.restorativeStompWindup + 0.15, 0.03)
 assert(st.restorative == nil)
 assert(Floor.getDestructionStats(st).destroyed == 0, "all 32 collapsed tiles must restore")
 local hitIn, hitOut = 0, 0
 for i = dmgBefore + 1, #env.damageEvents do
  local ev = env.damageEvents[i]
  if ev.victim == hIn then hitIn = hitIn + ev.damage end
  if ev.victim == hOut then hitOut = hitOut + ev.damage end
 end
 assert(hitIn == eff.restorativeStompDamage and hitOut == 0, "radius 850 must hit 830u and miss 870u")
 assert(hIn:HasModifier("modifier_wc_et_stun") and not hOut:HasModifier("modifier_wc_et_stun"))

 env.advance(st.cfg.riseMaxDelay + st.cfg.riseDuration + 0.15, 0.03)
 for _, t in pairs(st.tiles) do assert(t.state == "solid" and not t.collapsed) end

 mgr:abort("w1_floor_done")
 assertCleanState(env, mgr, st, team)
end

local function testEightSpiritsRolesAndInterception(env)
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 local Spirit = require("winter.bosses.titan_spirit")
 require("winter.bosses.titan_modifiers")

 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}

 local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(-960, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(0, 960, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local h3 = env.makeUnit("npc_dota_hero_pudge", makeVec(720, 720, -128), DOTA_TEAM_GOODGUYS, true, 2)
 local h4 = env.makeUnit("npc_dota_hero_io", makeVec(0, -960, -128), DOTA_TEAM_GOODGUYS, true, 3)
 local team = { [0] = h1, [1] = h2, [2] = h3, [3] = h4 }
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
 ET.init()
 mgr:start("boss_elder_titan", 4, env.now)
 local st = assert(mgr.active.etState)
 st.boss:SetAbsOrigin(makeVec(0, 1200, -128))
 st.lastSafePos = st.boss:GetAbsOrigin()
 st.nextActionAt = env.now + 999

 for step = 1, 4 do
  env.now = env.now + 0.1
  h1:SetAbsOrigin(makeVec(-960 + step * 50, 0, -128))
  h2:SetAbsOrigin(makeVec(0, 960 - step * 40, -128))
  h3:SetAbsOrigin(makeVec(720 + step * 35, 720 + step * 35, -128))
  ET.recordHeroMotion(st, env.now)
 end
 assert(Floor.drop(mgr, st, st.tiles["et_tile_2_4"]) == true)

 assert(ET.castAstralSpirits(mgr, st) == true)
 assert(#st.spirits == 8, "expected 8 Astral Spirits")
 local pursuers, interceptors, seenTiles, pursuerByHero, interceptorByHero = 0, 0, {}, {}, {}
 for _, sp in ipairs(st.spirits) do
  assert(sp.targetTile ~= nil and not sp.targetTile.collapsed)
  assert(not seenTiles[sp.targetTile.id], "duplicate tile reservation: " .. tostring(sp.targetTile.id))
  seenTiles[sp.targetTile.id] = sp
  if sp.role == "pursuer" then
   pursuers = pursuers + 1
   pursuerByHero[sp.targetHero] = sp
  elseif sp.role == "interceptor" then
   interceptors = interceptors + 1
   interceptorByHero[sp.targetHero] = sp
  else
   error("unexpected spirit role: " .. tostring(sp.role))
  end
 end
 assert(pursuers == 4 and interceptors == 4)
 assert(pursuerByHero[h1] and pursuerByHero[h2] and pursuerByHero[h3] and pursuerByHero[h4])
 for _, pair in ipairs({
  { hero = h1, dx = 1, dy = 0, name = "h1(+X)" },
  { hero = h2, dx = 0, dy = -1, name = "h2(-Y)" },
  { hero = h3, dx = 1, dy = 1, name = "h3(+X+Y)" },
 }) do
  local spInt = assert(interceptorByHero[pair.hero])
  local hp = pair.hero:GetAbsOrigin()
  assert((spInt.targetTile.center.x - hp.x) * pair.dx + (spInt.targetTile.center.y - hp.y) * pair.dy > 0,
   "interceptor for " .. pair.name .. " must target ahead of hero")
  assert(spInt.targetTile.id ~= "et_tile_2_4")
 end

 -- Mid-flight collapse re-pick
 local victimSp = interceptorByHero[h1]
 local oldTileId = victimSp.targetTile.id
 assert(Floor.drop(mgr, st, st.tiles[oldTileId]) == true)
 Spirit.tick(st, victimSp)
 assert(victimSp.targetTile ~= nil and victimSp.targetTile.id ~= oldTileId and not victimSp.targetTile.collapsed)
 assert(st.reservedTiles[oldTileId] == nil and st.reservedTiles[victimSp.targetTile.id] == victimSp)

 mgr:abort("w1_spirits_4hero_done")
 assertCleanState(env, mgr, st, team)

 -- <4 hero fallback + 0 living heroes graceful false
 for _, case in ipairs({ { name = "1-hero", team = { [0] = h1 } }, { name = "2-hero", team = { [0] = h1, [1] = h2 } } }) do
  local m2 = Manager.new({ timeFn = function() return env.now end })
  m2:bind({ arena = Arena, run = Run, runState = Run.new(), team = case.team })
  m2:start("boss_elder_titan", #case.team, env.now)
  local s2 = assert(m2.active.etState)
  assert(ET.castAstralSpirits(m2, s2) == true and #s2.spirits == 8)
  local p2, i2, seen2 = 0, 0, {}
  for _, sp in ipairs(s2.spirits) do
   assert(sp.targetTile and not seen2[sp.targetTile.id])
   seen2[sp.targetTile.id] = true
   if sp.role == "pursuer" then p2 = p2 + 1 else i2 = i2 + 1 end
  end
  assert(p2 == 4 and i2 == 4)
  local rep2 = Floor.analyzeConnectivity(s2)
  assert(rep2.connected == true, case.name .. " spirit plan must preserve connectivity")
  m2:abort("w1_" .. case.name)
  assertCleanState(env, m2, s2, case.team)
 end

 local deadHero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 deadHero:ForceKill()
 local m0 = Manager.new({ timeFn = function() return env.now end })
 m0:bind({ arena = Arena, run = Run, runState = Run.new(), team = { [0] = deadHero } })
 m0:start("boss_elder_titan", 1, env.now)
 local s0 = assert(m0.active.etState)
 assert(#ET.planSpirits(s0) == 0 and ET.castAstralSpirits(m0, s0) == false)
 m0:abort("w1_0hero")
 assertCleanState(env, m0, s0, { [0] = deadHero })
end

local function testSquareStompTelegraphAndSplitterParity(env)
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 local Spirit = require("winter.bosses.titan_spirit")
 local Split = require("winter.bosses.titan_splitter")
 require("winter.bosses.titan_modifiers")

 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}

 -- Target tile et_tile_5_4 center (720, 240), halfSize = 240.
 local hCorner = env.makeUnit("npc_dota_hero_sven", makeVec(950, 470, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local hOutside = env.makeUnit("npc_dota_hero_lina", makeVec(975, 240, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local team = { [0] = hCorner, [1] = hOutside }
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
 ET.init()
 mgr:start("boss_elder_titan", 2, env.now)
 local st = assert(mgr.active.etState)
 st.boss:SetAbsOrigin(makeVec(-720, 240, -128))
 st.lastSafePos = st.boss:GetAbsOrigin()
 st.nextActionAt = env.now + 999

 -- 1. Spirit telegraph replaces 4 tiny 96u corner dots with 1 crisp centered ring matching halfSize=240.
 local tile = assert(st.tiles["et_tile_5_4"])
 assert(Spirit.isPointInTileSquare(hCorner:GetAbsOrigin(), tile) == true)
 assert((hCorner:GetAbsOrigin() - makeVec(tile.center.x, tile.center.y, -128)):Length2D() > tile.halfSize)
 assert(Spirit.isPointInTileSquare(hOutside:GetAbsOrigin(), tile) == false)

 env.gestures = {}
 local sp = Spirit.send(st, { dest = makeVec(720, 240, -128), targetTile = tile, role = "interceptor", mode = "interceptor", anchorDelay = 0 })
 sp.unit:SetAbsOrigin(makeVec(tile.center.x, tile.center.y, -128))
 assert(Spirit.startStomp(st, sp) == true)
 local rec = assert(sp.stompRecord)
 assert(rec.shape == "square" and rec.halfSize == 240 and #rec.effects == 2,
  "expected 1 spiritCast + 1 centered ring FX (got " .. tostring(#rec.effects) .. ")")
 local ringFxId = rec.effects[2]
 assert(env.fxControls[ringFxId][1].x == 240 and env.fxControls[ringFxId][1].y == 240,
  "telegraph ring CP1 must match tile halfSize=240")
 assert(math.abs(env.fxControls[ringFxId][0].x - 720) < 1e-3 and math.abs(env.fxControls[ringFxId][0].y - 240) < 1e-3,
  "telegraph ring CP0 must be centered on tile")
 local sawAct5 = false
 for _, g in ipairs(env.gestures) do
  if g.unit == sp.unit and g.act == ACT_DOTA_CAST_ABILITY_5 then sawAct5 = true end
 end
 assert(sawAct5, "spirit stomp windup must trigger ACT_DOTA_CAST_ABILITY_5")

 local hitNew = Spirit.finishStomp(st, sp, true)
 assert(hitNew == 1 and hCorner:HasModifier("modifier_wc_et_sleep") and not hOutside:HasModifier("modifier_wc_et_sleep"))
 assert(tile.collapsed and st.bonusStacks == 0)
 for _ = 1, 120 do
  env.advance(0.05, 0.03)
  if #st.spirits == 0 then break end
 end
 assert(#st.spirits == 0 and st.bonusStacks == 1, "expected return-only bonus stack=1")

 -- 2. Earth Splitter Valve KV parity & smooth pull + Interrupt + ReleaseParticleIndex-only + guards.
 Floor.restoreAll(mgr, st, { animate = false })
 local zeroSegs = Split.build(st.cfg, makeVec(0, 0, -128), makeVec(0, 0, -128), "cross_split")
 assert(#zeroSegs == 4 and zeroSegs[1].len == 2400)
 -- Verify 0-length guard in S.build does not produce NaN.
 local degSegs = Split.build({ splitterLength = 0, laneSpacing = 960, north = 2640, splitSpeed = 1100, squareRadii = { 0 }, layerGap = 0.5 }, makeVec(0, 0, -128), makeVec(0, 0, -128), "cross_split")
 assert(#degSegs == 0, "zero-length splitter segments must be skipped without NaN")

 st.boss:SetAbsOrigin(makeVec(0, 0, -128))
 hCorner:RemoveModifierByName("modifier_wc_et_sleep")
 hOutside:RemoveModifierByName("modifier_wc_et_sleep")
 local hInvuln = env.makeUnit("npc_dota_hero_pudge", makeVec(500, 100, -128), DOTA_TEAM_GOODGUYS, true, 2)
 hInvuln._invuln = true
 local hOutOfGame = env.makeUnit("npc_dota_hero_io", makeVec(500, -100, -128), DOTA_TEAM_GOODGUYS, true, 3)
 hOutOfGame._outOfGame = true
 st.team = { [0] = hCorner, [1] = hOutside, [2] = hInvuln, [3] = hOutOfGame }

 hCorner:SetAbsOrigin(makeVec(500, 314, -128))  -- inside crack_width radius 315u
 hOutside:SetAbsOrigin(makeVec(500, 316, -128)) -- outside crack_width radius 315u
 hCorner._interrupted = 0
 env.clearSpaceCalls = {}
 local dmgBefore = #env.damageEvents
 assert(ET.castEarthSplitter(mgr, st, "cross_split") == true)
 -- Immediately locked during 0.4s cast point; unlocked once split starts!
 assert(ET.castAstralSpirits(mgr, st) == false, "ET must be locked during 0.4s cast point")
 env.advance(0.45, 0.03)
 assert(st.split and st.split.started == true, "splitter must be started after 0.4s")
 assert(not st.boss.wcBusy, "ET must NOT remain wcBusy after splitter cast point")
 assert(ET.castEarthSplitter(mgr, st, "single_line") == false, "must not overwrite in-flight st.split")
 local fxId = st.split.lines[1].fx
 assert(fxId ~= nil)
 env.advance(st.cfg.splitterWindup + 0.1, 0.03)
 -- Natural detonation must ReleaseParticleIndex WITHOUT immediate DestroyParticle!
 assert(env.liveFx[fxId].released == true and env.liveFx[fxId].destroyed == false,
  "natural splitter detonation must ReleaseParticleIndex without immediate DestroyParticle")

 local hitDmg, missDmg, invulnDmg, oogDmg = 0, 0, 0, 0
 local sawPhys, sawMag = false, false
 for i = dmgBefore + 1, #env.damageEvents do
  local ev = env.damageEvents[i]
  if ev.victim == hCorner then
   hitDmg = hitDmg + ev.damage
   if ev.damage_type == DAMAGE_TYPE_PHYSICAL then sawPhys = true end
   if ev.damage_type == DAMAGE_TYPE_MAGICAL then sawMag = true end
  elseif ev.victim == hOutside then missDmg = missDmg + ev.damage
  elseif ev.victim == hInvuln then invulnDmg = invulnDmg + ev.damage
  elseif ev.victim == hOutOfGame then oogDmg = oogDmg + ev.damage end
 end
 assert(hitDmg == 380 and sawPhys and sawMag, "expected 380 split 50/50 phys/mag at 314u, got " .. hitDmg)
 assert(missDmg == 0 and invulnDmg == 0 and oogDmg == 0, "316u, invuln, and out-of-game heroes must take 0 splitter dmg")
 assert(hCorner._interrupted == 1, "hit hero must have Interrupt() called on Earth Splitter detonation")
 local pullMod = assert(hCorner:FindModifierByName("modifier_wc_et_splitter_pull"),
  "hit hero must receive smooth modifier_wc_et_splitter_pull instead of instant teleport")
 assert(math.abs(pullMod.kv.duration - 0.22) < 1e-4 and math.abs(pullMod.kv.ty) < 1e-3,
  "pull modifier must target crack centerline with 0.22s duration")
 assert(#env.clearSpaceCalls == 0, "Earth Splitter detonation must NOT call instant FindClearSpaceForUnit teleport")

 -- Exercise modifier_wc_et_splitter_pull smooth horizontal motion & floor-safety abort.
 local pullInst = setmetatable({
  GetParent = function() return hCorner end,
  GetCaster = function() return st.boss end,
  ApplyHorizontalMotionController = function() return true end,
  Destroy = function(s) s._destroyed = true end,
 }, { __index = modifier_wc_et_splitter_pull })
 pullInst:OnCreated(pullMod.kv)
 pullInst:UpdateHorizontalMotion(hCorner, 0.11)
 assert(hCorner:GetAbsOrigin().y > 0 and hCorner:GetAbsOrigin().y < 314, "pull modifier must move smoothly partway toward centerline")
 pullInst:UpdateHorizontalMotion(hCorner, 0.12)
 assert(math.abs(hCorner:GetAbsOrigin().y) < 1e-2 and pullInst._destroyed, "pull modifier must land on centerline and destroy itself")
 pullInst:OnDestroy()
 assert(hCorner._removedHMC == 1, "OnDestroy must call RemoveHorizontalMotionController")
 assert(#env.clearSpaceCalls == 1, "OnDestroy must finalize with FindClearSpaceForUnit")

 -- A-m2: modifier_wc_et_splitter_pull:OnDestroy must skip FindClearSpaceForUnit when falling, hooked, in flight, dead, or motion-controlled.
 for _, blocker in ipairs({ "modifier_wc_et_fall", "modifier_pudge_meat_hook", "modifier_wc_flight" }) do
  env.clearSpaceCalls = {}
  local gh = env.makeUnit("npc_dota_hero_axe", makeVec(100, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
  gh:AddNewModifier(st.boss, nil, blocker, { duration = 0.5 })
  local gPull = setmetatable({
   GetParent = function() return gh end,
   GetCaster = function() return st.boss end,
   ApplyHorizontalMotionController = function() return true end,
   Destroy = function(s) s._destroyed = true end,
  }, { __index = modifier_wc_et_splitter_pull })
  gPull:OnCreated({ tx = 100, ty = 0, tz = -128, duration = 0.22 })
  gPull:OnDestroy()
  assert(#env.clearSpaceCalls == 0, "OnDestroy must skip FindClearSpaceForUnit during " .. blocker)
  if blocker == "modifier_wc_et_fall" then
   gPull._destroyed = false
   gPull:UpdateHorizontalMotion(gh, 0.05)
   assert(gPull._destroyed == true, "UpdateHorizontalMotion must abort if modifier_wc_et_fall starts mid-pull")
  end
 end
 for _, mcMethod in ipairs({ "IsCurrentlyHorizontalMotionControlled", "IsCurrentlyVerticalMotionControlled" }) do
  env.clearSpaceCalls = {}
  local mcHero = env.makeUnit("npc_dota_hero_axe", makeVec(100, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
  mcHero[mcMethod] = function() return true end
  local mcPull = setmetatable({
   GetParent = function() return mcHero end,
   GetCaster = function() return st.boss end,
   ApplyHorizontalMotionController = function() return true end,
   Destroy = function(s) s._destroyed = true end,
  }, { __index = modifier_wc_et_splitter_pull })
  mcPull:OnCreated({ tx = 100, ty = 0, tz = -128, duration = 0.22 })
  mcPull:OnDestroy()
  assert(#env.clearSpaceCalls == 0, "OnDestroy must skip FindClearSpaceForUnit when " .. mcMethod .. "() is true")
 end
 env.clearSpaceCalls = {}
 local deadPullHero = env.makeUnit("npc_dota_hero_axe", makeVec(100, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
 deadPullHero:ForceKill()
 local deadPull = setmetatable({
  GetParent = function() return deadPullHero end,
  GetCaster = function() return st.boss end,
  ApplyHorizontalMotionController = function() return true end,
  Destroy = function(s) s._destroyed = true end,
 }, { __index = modifier_wc_et_splitter_pull })
 deadPull:OnCreated({ tx = 100, ty = 0, tz = -128, duration = 0.22 })
 deadPull:OnDestroy()
 assert(#env.clearSpaceCalls == 0, "OnDestroy must skip FindClearSpaceForUnit on dead hero")

 -- A-m2: Earth Splitter detonation must NOT apply splitter_pull to a hero already falling (modifier_wc_et_fall).
 local hFalling = env.makeUnit("npc_dota_hero_lina", makeVec(500, 50, -128), DOTA_TEAM_GOODGUYS, true, 4)
 hFalling:AddNewModifier(st.boss, nil, "modifier_wc_et_fall", { duration = 1.0 })
 st.team = { [0] = hFalling }
 assert(ET.castEarthSplitter(mgr, st, "cross_split") == true)
 env.advance(0.45 + st.cfg.splitterWindup + 0.1, 0.03)
 assert(not hFalling:HasModifier("modifier_wc_et_splitter_pull"),
  "Earth Splitter must NOT apply modifier_wc_et_splitter_pull to a hero with modifier_wc_et_fall")
 st.team = { [0] = hCorner, [1] = hOutside, [2] = hInvuln, [3] = hOutOfGame }

 -- Verify ET CAN cast Astral Spirits while st.split is traveling (without overlapping damage assertions above).
 assert(ET.castEarthSplitter(mgr, st, "cross_split") == true)
 env.advance(0.45, 0.03)
 assert(st.split and st.split.started == true and not st.boss.wcBusy)
 assert(ET.castAstralSpirits(mgr, st) == true, "ET must be free to cast astral_spirits while splitter travels")
 -- S.clear cast-lock guard: finishing splitter must NOT clear cast_lock / wcBusy while restorative is active.
 st.restorative = { due = env.now + 2.0, effects = {}, tiles = {} }
 st.boss.wcBusy = true
 st.boss:AddNewModifier(st.boss, nil, "modifier_wc_et_cast_lock", {})
 Split.clear(st)
 assert(st.boss.wcBusy == true and st.boss:HasModifier("modifier_wc_et_cast_lock"),
  "S.clear must NOT clear wcBusy/cast_lock while st.restorative is active")
 st.restorative = nil
 env.advance(0.45, 0.03)
 st.boss.wcBusy = nil
 st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
 for _, spItem in ipairs(st.spirits) do Spirit.dispose(spItem, st) end
 st.spirits = {}
 st.reservedTiles = {}

 -- Verify radial_fissure subdivides 2700u outer sides into chunks <= 2400u arriving before detonation, and abort destroys FX.
 assert(ET.castEarthSplitter(mgr, st, "radial_fissure") == true)
 assert(#st.split.lines == 12, "inner_3840 radial_fissure must subdivide outer 2700u square (8 segs) + inner 1350u square (4 segs) = 12, got " .. #st.split.lines)
 assert(st.split.lines[1].a.x == -1350 and st.split.lines[9].a.x == -675, "inner_3840 radial_fissure must use squareRadii={1350,675}")
 assert(math.abs(st.split.lines[1].len - 2400) < 1e-3 and math.abs(st.split.lines[2].len - 300) < 1e-3,
  "outer 2700u side must subdivide into 2400u + 300u chunks")
 assert(math.abs(st.split.lines[2].delay - (2400 / st.cfg.splitSpeed)) < 1e-4,
  "subdivided chunk delay must advance by chunkLen / splitSpeed")
 for i, seg in ipairs(st.split.lines) do
  assert(seg.len <= st.cfg.splitterLength + 1e-3,
   "radial_fissure segment " .. i .. " exceeds splitterLength: " .. tostring(seg.len))
  assert((seg.len / st.cfg.splitSpeed) < st.cfg.splitterWindup,
   "radial_fissure segment " .. i .. " cannot arrive before detonation")
 end
 local degRadial = Split.build({ splitterLength = 0, laneSpacing = 960, north = 2640, splitSpeed = 1100, squareRadii = { 1800 }, layerGap = 0.5 }, makeVec(0, 0, -128), makeVec(0, 0, -128), "radial_fissure")
 assert(#degRadial == 0, "radial_fissure with splitterLength=0 must return empty without looping")
 env.advance(0.45, 0.03)
 local abortFxId = st.split.lines[1].fx
 assert(abortFxId ~= nil)
 mgr:abort("w1_split_abort")
 assert(env.liveFx[abortFxId].destroyed == true and env.liveFx[abortFxId].released == true,
  "abort must DestroyParticle(true) + ReleaseParticleIndex on active splitter FX")
 assertCleanState(env, mgr, st, st.team)
end

local function testInner3840Pacing(env)
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local BossAI = require("winter.ai.boss_ai")
 local RNG = require("winter.rng")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 require("winter.bosses.titan_modifiers")

 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}

 local seeds = { 101, 202, 303, 404, 505 }
 local times = {}
 for _, seed in ipairs(seeds) do
  local tStart = env.now
  local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(-960, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
  local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(0, 960, -128), DOTA_TEAM_GOODGUYS, true, 1)
  local h3 = env.makeUnit("npc_dota_hero_pudge", makeVec(960, -480, -128), DOTA_TEAM_GOODGUYS, true, 2)
  local h4 = env.makeUnit("npc_dota_hero_io", makeVec(-480, -960, -128), DOTA_TEAM_GOODGUYS, true, 3)
  local team = { [0] = h1, [1] = h2, [2] = h3, [3] = h4 }
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
  local dir = mgr:useAIDirector(true)
  dir:setBossAI(BossAI.new({ rng = RNG.stream("w1c_pacing_" .. seed) }))
  ET.init()
  mgr:start("boss_elder_titan", 4, env.now)
  local st = assert(mgr.active.etState)

  local firstCastChecked = false
  local restoredAt = nil
  for _ = 1, 1000 do
   env.advance(0.1, 0.05)
   -- Keep heroes alive on intact floor so pacing observes full wear without fall spam.
   for _, h in pairs(team) do
    if not h:IsAlive() then
     local safe = h.deathPlace or makeVec(0, 0, -128)
     h:RespawnHero()
     h:SetAbsOrigin(safe)
    end
   end
   mgr:update(env.now)
   local dStats = Floor.getDestructionStats(st)
   if not firstCastChecked and #st.spirits > 0 then
    firstCastChecked = true
    assert(#st.spirits == 8 and dStats.total == 64,
     "Cast 1 must send 8 spirits on 64 tiles (got " .. #st.spirits .. "/" .. dStats.total .. ")")
   end
   if st.restorative ~= nil then
    restoredAt = env.now - tStart
    break
   end
  end
  assert(restoredAt ~= nil and restoredAt <= 75.0,
   string.format("seed=%d failed to reach 32/64 restorative stomp within 75s (restoredAt=%s, destroyed=%d/64)",
    seed, tostring(restoredAt), Floor.getDestructionStats(st).destroyed))
  times[#times + 1] = string.format("%.1fs", restoredAt)
  mgr:abort("w1c_pacing_" .. seed)
  assertCleanState(env, mgr, st, team)
 end
 print("[WC] inner_3840 ET pacing (32/64 -> Restorative Stomp): " .. table.concat(times, ", "))
end

local function testConnectivityAndMultiSpiritStress(env)
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 local Spirit = require("winter.bosses.titan_spirit")
 require("winter.bosses.titan_modifiers")

 -- Helper to build an isolated ET encounter state on an arbitrary [gMin..gMax] x tileSize (odd or even).
 local function startCustomGrid(gridHalf, tileSize, team, gridMinOpt, gridMaxOpt)
  local gMin = gridMinOpt ~= nil and gridMinOpt or -gridHalf
  local gMax = gridMaxOpt ~= nil and gridMaxOpt or gridHalf
  local gCount = gMax - gMin + 1
  local cIdx = (gMin + gMax) * 0.5
  env.populateGridBrushes(gridHalf, tileSize, -168, gMin, gMax)
  Arena.center = makeVec(0, 0, -128)
  Arena.foes = {}
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = team })
  ET.init()
  mgr:start("boss_elder_titan", 4, env.now)
  local st = assert(mgr.active.etState)
  st.cfg = {}
  for k, v in pairs(ET.effectiveCfg(ET.CFG)) do st.cfg[k] = v end
  st.cfg.gridMin = gMin
  st.cfg.gridMax = gMax
  st.cfg.gridCount = gCount
  st.cfg.centerIdx = cIdx
  st.cfg.gridHalf = (gMax - gMin) * 0.5
  st.cfg.tileSize = tileSize
  st.cfg.rimCenterOffset = gCount * tileSize * 0.5 + math.min(tileSize * 0.5, 120)
  st.cfg.rimWidth = 240
  st.cfg.north = gCount * tileSize * 0.5
  st.gridMin = gMin
  st.gridMax = gMax
  st.gridCount = gCount
  st.centerIdx = cIdx
  st.gridHalf = (gMax - gMin) * 0.5
  st.tileSize = tileSize
  st.tiles = ET.buildTileGrid({ x = 0, y = 0, z = -128 }, st.cfg)
  for _, tile in pairs(st.tiles) do
   assert(Floor.mount(tile, st.cfg, mgr) == true, "mount failed for " .. tostring(tile.id))
  end
  st.floorNav = Floor.bind(st)
  st.nextActionAt = env.now + 9999
  st.boss:SetAbsOrigin(makeVec(-tileSize * 2, 0, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  return mgr, st
 end

 -- 1. Diagonal non-connectivity + Titan isolation + 56u footing box + 1x1 / 2x2 islands + hero escape trap.
 local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(1440, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(1440, 480, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local team = { [0] = h1, [1] = h2 }
 local mgr, st = startCustomGrid(5, 480, team)

 -- 1a. Diagonal pinch around empty interior (0,0): all 4 diagonal neighbors remain intact.
 assert(Floor.drop(mgr, st, st.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_-1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_0_1"]) == true)
 local okDiag, reasonDiag = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_-1"], st.boss:GetAbsOrigin(), team, {})
 assert(okDiag == false and reasonDiag == "disconnects_island",
  "closing diagonal pinch around (0,0) must be rejected (got " .. tostring(okDiag) .. ", " .. tostring(reasonDiag) .. ")")
 -- Confirm analyzeConnectivity flags diagonal-only contact as an isolated island.
 assert(Floor.drop(mgr, st, st.tiles["et_tile_0_-1"]) == true)
 local repDiag = Floor.analyzeConnectivity(st)
 assert(repDiag.connected == false and repDiag.isolatedComponents == 1 and repDiag.unreachableIntact == 1,
  "diagonal-only tile (0,0) must be reported isolated")
 assert(repDiag.isolatedTiles[1] == "et_tile_0_0" and not repDiag.isCellReachable(0, 0) and repDiag.isCellReachable(6, 0))
 Floor.restoreAll(mgr, st, { animate = false })

 -- 1b. Titan isolation prevention (3 orthogonal neighbors collapsed -> 4th rejected) + 56u footing box.
 st.boss:SetAbsOrigin(makeVec(0, 0, -128))
 st.lastSafePos = st.boss:GetAbsOrigin()
 assert(Floor.drop(mgr, st, st.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_-1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_0_1"]) == true)
 local okBoss4, reasonBoss4 = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_-1"], st.boss:GetAbsOrigin(), team, {})
 assert(okBoss4 == false and reasonBoss4 == "disconnects_island",
  "4th neighbor around Titan must be rejected (got " .. tostring(okBoss4) .. ", " .. tostring(reasonBoss4) .. ")")
 local okBossSelf, reasonBossSelf = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_0"], st.boss:GetAbsOrigin(), team, {})
 assert(okBossSelf == false and reasonBossSelf == "boss_occupied", "Titan tile must be protected")
 local okBossBlocked, reasonBossBlocked = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_2_2"], st.boss:GetAbsOrigin(), team, { et_tile_0_0 = true })
 assert(okBossBlocked == false and reasonBossBlocked == "boss_cell_blocked", "extraBlocked containing Titan cell must be rejected")
 Floor.restoreAll(mgr, st, { animate = false })

 -- Footing box straddling seam: x=296 is exactly 56u outside et_tile_0_0 edge (x=240).
 st.boss:SetAbsOrigin(makeVec(296, 0, -128))
 local okEdge, rEdge = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_0"], st.boss:GetAbsOrigin(), team, {})
 assert(okEdge == false and rEdge == "boss_occupied", "Titan 56u footing margin must protect adjacent tile at exact boundary")
 local okCur, rCur = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_1_0"], st.boss:GetAbsOrigin(), team, {})
 assert(okCur == false and rCur == "boss_occupied", "Titan center tile must be protected")
 st.boss:SetAbsOrigin(makeVec(297, 0, -128))
 assert(Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_0"], st.boss:GetAbsOrigin(), team, {}) == true,
  "tile strictly past 56u footing margin should be destroyable when connected")
 st.boss:SetAbsOrigin(makeVec(-1440, 0, -128))

 -- 1c. 2x2 isolated block prevention: 11 of 12 orthogonal ring tiles collapsed -> 12th rejected.
 local ring12 = {
  { -1, 0 }, { -1, 1 }, { 0, -1 }, { 1, -1 }, { 2, 0 }, { 2, 1 }, { 0, 2 }, { 1, 2 },
 }
 for _, rc in ipairs(ring12) do
  local id = "et_tile_" .. rc[1] .. "_" .. rc[2]
  if not (rc[1] == 1 and rc[2] == 2) then
   assert(Floor.drop(mgr, st, st.tiles[id]) == true)
  end
 end
 local okBlock, rBlock = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_1_2"], st.boss:GetAbsOrigin(), team, {})
 assert(okBlock == false and rBlock == "disconnects_island",
  "closing 2x2 interior island must be rejected (got " .. tostring(okBlock) .. ", " .. tostring(rBlock) .. ")")
 Floor.restoreAll(mgr, st, { animate = false })

 -- 1d. Hero on interior tile: moating hero rejected; dropping hero tile alone allowed; simultaneous last-escape trap rejected.
 h1:SetAbsOrigin(makeVec(0, 0, -128))
 assert(Floor.drop(mgr, st, st.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_-1_0"]) == true)
 assert(Floor.drop(mgr, st, st.tiles["et_tile_0_1"]) == true)
 assert(Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_-1"], st.boss:GetAbsOrigin(), team, {}) == false,
  "cannot moat living hero on (0,0)")
 assert(Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_0"], st.boss:GetAbsOrigin(), team, {}) == true,
  "dropping hero tile (0,0) with intact escape neighbor (0,-1) must remain allowed")
 local okTrap, rTrap = Floor.canSafelyDestroyTile(st, st.tiles["et_tile_0_0"], st.boss:GetAbsOrigin(), team, { ["et_tile_0_-1"] = true })
 assert(okTrap == false and rTrap == "hero_trapped",
  "dropping hero tile together with last orthogonal escape tile must be rejected (got " .. tostring(okTrap) .. ", " .. tostring(rTrap) .. ")")
 mgr:abort("conn_part1_done")
 assertCleanState(env, mgr, st, team)

 -- 2. Sequential planning: only 1 tile can drop safely without breaking connectivity -> 1 reserved, 7 skipTileDrop.
 local hSolo = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local soloTeam = { [0] = hSolo }
 local mSeq, sSeq = startCustomGrid(2, 480, soloTeam)
 sSeq.boss:SetAbsOrigin(makeVec(960, 960, -128)) -- (2,2), directly adjacent to rim
 for gx = -2, 2 do
  for gy = -2, 2 do
   local keep = (gx == 2 and gy == 2) or (gx == 0 and gy == 0) or (gx == 0 and gy == 1) or (gx == 0 and gy == 2)
   if not keep then
    assert(Floor.drop(mSeq, sSeq, sSeq.tiles["et_tile_" .. gx .. "_" .. gy]) == true)
   end
  end
 end
 local plansSeq = ET.planSpirits(sSeq)
 assert(#plansSeq == 8, "expected 8 spirit plans")
 local withTile, skippedCount = 0, 0
 for _, p in ipairs(plansSeq) do
  if p.targetTile then
   withTile = withTile + 1
   assert(p.targetTile.id == "et_tile_0_0" and not p.skipTileDrop, "only leaf et_tile_0_0 may be planned")
  else
   skippedCount = skippedCount + 1
   assert(p.skipTileDrop == true, "unassigned plans must set skipTileDrop=true")
  end
 end
 assert(withTile == 1 and skippedCount == 7, "sequential planning must assign 1 safe tile and skip 7 (got " .. withTile .. "/" .. skippedCount .. ")")
 assert(ET.castAstralSpirits(mSeq, sSeq) == true)
 local resCount, skipSp = 0, 0
 for _, sp in ipairs(sSeq.spirits) do
  if sp.targetTile then resCount = resCount + 1 else assert(sp.skipTileDrop == true) skipSp = skipSp + 1 end
 end
 assert(resCount == 1 and skipSp == 7, "Spirit.send must honor skipTileDrop and never grab illegal tiles")
 mSeq:abort("conn_seq_done")
 assertCleanState(env, mSeq, sSeq, soloTeam)

 -- 3. Pre-execution re-validation (startStomp, finishStomp connectivity shift, finishStomp boss footing, concurrent race).
 local hPre = env.makeUnit("npc_dota_hero_sven", makeVec(0, -480, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local preTeam = { [0] = hPre }
 local mPre, sPre = startCustomGrid(5, 480, preTeam)
 sPre.boss:SetAbsOrigin(makeVec(-1440, 0, -128))

 -- 3a. startStomp: target becomes a bridge mid-flight -> never warned; fallback bounded locally or skipTileDrop (ZERO cross-arena teleport!).
 local spA = Spirit.send(sPre, { dest = makeVec(0, -480, -128), targetTile = sPre.tiles["et_tile_0_-1"], role = "pursuer", mode = "pursue" })
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_-1_0"]) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_0_1"]) == true)
 local beforePosA = makeVec(0, -480, -128)
 spA.unit:SetAbsOrigin(beforePosA)
 assert(Spirit.startStomp(sPre, spA) == true)
 assert((spA.unit:GetAbsOrigin() - beforePosA):Length2D() <= (sPre.tileSize or 480) * 0.75 + 1,
  "startStomp fallback MUST NEVER teleport spirit across the arena")
 assert(not next(sPre.tiles["et_tile_0_-1"].warnings or {}), "startStomp must NOT warn now-illegal bridge tile et_tile_0_-1")
 assert(spA.targetTile == nil or spA.targetTile.id ~= "et_tile_0_-1", "startStomp must release illegal bridge tile")
 Spirit.finishStomp(sPre, spA, false)
 Spirit.dispose(spA, sPre)
 sPre.spirits = {}
 Floor.restoreAll(mPre, sPre, { animate = false })

 -- 3b. finishStomp connectivity shift mid-windup: skips drop, still deals Echo Stomp dmg + sleep!
 hPre:RemoveModifierByName("modifier_wc_et_sleep")
 hPre:SetAbsOrigin(makeVec(0, -480, -128))
 local spB = Spirit.send(sPre, { dest = makeVec(0, -480, -128), targetTile = sPre.tiles["et_tile_0_-1"], role = "pursuer", mode = "pursue" })
 spB.unit:SetAbsOrigin(makeVec(0, -480, -128))
 assert(Spirit.startStomp(sPre, spB) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_-1_0"]) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_0_1"]) == true)
 local dmgBefore = #env.damageEvents
 Spirit.finishStomp(sPre, spB, true)
 assert(not sPre.tiles["et_tile_0_-1"].collapsed, "finishStomp must skip dropping tile that became a bridge mid-windup")
 assert(not next(sPre.tiles["et_tile_0_-1"].warnings or {}), "warning must be cleared when drop is skipped")
 assert(tostring(spB.lastSkipReason):match("^skip_connectivity:disconnects_island"), "expected skip_connectivity reason, got " .. tostring(spB.lastSkipReason))
 local stompDmg = 0
 for i = dmgBefore + 1, #env.damageEvents do
  if env.damageEvents[i].victim == hPre then stompDmg = stompDmg + env.damageEvents[i].damage end
 end
 assert(stompDmg == sPre.cfg.echoStompDamage and hPre:HasModifier("modifier_wc_et_sleep"),
  "skipped tile drop must STILL execute Echo Stomp damage and sleep")
 Spirit.dispose(spB, sPre)
 sPre.spirits = {}
 Floor.restoreAll(mPre, sPre, { animate = false })

 -- 3c. finishStomp Titan moves into 56u footing box mid-windup.
 hPre:RemoveModifierByName("modifier_wc_et_sleep")
 hPre:SetAbsOrigin(makeVec(480, 0, -128))
 local spC = Spirit.send(sPre, { dest = makeVec(480, 0, -128), targetTile = sPre.tiles["et_tile_1_0"], role = "pursuer", mode = "pursue" })
 spC.unit:SetAbsOrigin(makeVec(480, 0, -128))
 assert(Spirit.startStomp(sPre, spC) == true)
 sPre.boss:SetAbsOrigin(makeVec(190, 0, -128)) -- 50u west of et_tile_1_0 left edge (240)
 dmgBefore = #env.damageEvents
 Spirit.finishStomp(sPre, spC, true)
 assert(not sPre.tiles["et_tile_1_0"].collapsed, "finishStomp must skip drop when Titan enters 56u footing box")
 assert(spC.lastSkipReason == "skip_connectivity:boss_occupied", "got " .. tostring(spC.lastSkipReason))
 stompDmg = 0
 for i = dmgBefore + 1, #env.damageEvents do
  if env.damageEvents[i].victim == hPre then stompDmg = stompDmg + env.damageEvents[i].damage end
 end
 assert(stompDmg == sPre.cfg.echoStompDamage and hPre:HasModifier("modifier_wc_et_sleep"))
 Spirit.dispose(spC, sPre)
 sPre.spirits = {}
 Floor.restoreAll(mPre, sPre, { animate = false })

 -- 3d. Concurrent stomp race: both spirits start valid windups on (-1,0) and (0,-1);
 -- then (1,0) and (0,1) drop mid-windup so individually each is safe but together they isolate (0,0).
 sPre.boss:SetAbsOrigin(makeVec(-1440, 0, -128))
 hPre:RemoveModifierByName("modifier_wc_et_sleep")
 hPre:SetAbsOrigin(makeVec(-480, 0, -128))
 local spR1 = Spirit.send(sPre, { dest = makeVec(-480, 0, -128), targetTile = sPre.tiles["et_tile_-1_0"], role = "pursuer", mode = "pursue" })
 local spR2 = Spirit.send(sPre, { dest = makeVec(0, -480, -128), targetTile = sPre.tiles["et_tile_0_-1"], role = "interceptor", mode = "interceptor" })
 spR1.unit:SetAbsOrigin(makeVec(-480, 0, -128))
 spR2.unit:SetAbsOrigin(makeVec(0, -480, -128))
 assert(Spirit.startStomp(sPre, spR1) == true)
 assert(Spirit.startStomp(sPre, spR2) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_1_0"]) == true)
 assert(Floor.drop(mPre, sPre, sPre.tiles["et_tile_0_1"]) == true)
 Spirit.finishStomp(sPre, spR1, true)
 assert(not sPre.tiles["et_tile_-1_0"].collapsed and tostring(spR1.lastSkipReason):match("^skip_connectivity:"))
 assert(hPre:HasModifier("modifier_wc_et_sleep"))
 Spirit.finishStomp(sPre, spR2, true)
 assert(sPre.tiles["et_tile_0_-1"].collapsed == true, "second spirit must drop cleanly once first released its reservation")
 assert(Floor.analyzeConnectivity(sPre).connected == true)
 mPre:abort("conn_pre_done")
 assertCleanState(env, mPre, sPre, preTeam)

 -- 4. Multi-spirit concurrent stress test: 8 spirits x 25 waves on 8x8 (even 0..7), 11x11 (-5..5), and 9x9 (-4..4).
 for _, spec in ipairs({ { name = "8x8", half = 3.5, gMin = 0, gMax = 7 }, { name = "11x11", half = 5, gMin = -5, gMax = 5 }, { name = "9x9", half = 4, gMin = -4, gMax = 4 } }) do
  local ts = 480
  local cIdx = (spec.gMin + spec.gMax) * 0.5
  local gCount = spec.gMax - spec.gMin + 1
  local hs = {
   env.makeUnit("npc_dota_hero_sven", makeVec(-ts, 0, -128), DOTA_TEAM_GOODGUYS, true, 0),
   env.makeUnit("npc_dota_hero_lina", makeVec(0, ts, -128), DOTA_TEAM_GOODGUYS, true, 1),
   env.makeUnit("npc_dota_hero_pudge", makeVec(ts, 0, -128), DOTA_TEAM_GOODGUYS, true, 2),
   env.makeUnit("npc_dota_hero_io", makeVec(0, -ts, -128), DOTA_TEAM_GOODGUYS, true, 3),
  }
  local sTeam = { [0] = hs[1], [1] = hs[2], [2] = hs[3], [3] = hs[4] }
  local mStr, sStr = startCustomGrid(spec.half, ts, sTeam, spec.gMin, spec.gMax)
  local origDrop = Floor.drop
  local totalDrops, interiorDrops, edgeDrops, restorativeCount = 0, 0, 0, 0
  local peakOpen = 0
  local function checkAllInvariants(label, droppedTile)
   local rep = Floor.analyzeConnectivity(sStr)
   assert(rep.connected == true and rep.componentCount == 1 and rep.isolatedComponents == 0,
    spec.name .. " " .. label .. " broke connectivity: comps=" .. rep.componentCount .. " isolated=" .. #rep.isolatedTiles)
   assert(rep.isWorldPosReachable(sStr.boss:GetAbsOrigin()) == true,
    spec.name .. " " .. label .. " boss unreachable")
   for idxH, h in ipairs(hs) do
    if h:IsAlive() then
     local hp = h:GetAbsOrigin()
     local inJustDropped = droppedTile and ET.isInsideTile(hp, droppedTile)
     if inJustDropped then
      local hasEscape = rep.isCellReachable(droppedTile.gx - 1, droppedTile.gy)
       or rep.isCellReachable(droppedTile.gx + 1, droppedTile.gy)
       or rep.isCellReachable(droppedTile.gx, droppedTile.gy - 1)
       or rep.isCellReachable(droppedTile.gx, droppedTile.gy + 1)
      assert(hasEscape, spec.name .. " " .. label .. " hero " .. idxH .. " trapped on dropped tile " .. droppedTile.id)
     elseif not h:HasModifier("modifier_wc_et_fall") and not Floor.isPointInPit(sStr, hp, 0) then
      assert(rep.isWorldPosReachable(hp) == true,
       spec.name .. " " .. label .. " hero " .. idxH .. " unreachable")
     end
    end
   end
  end
  sStr.floor = {}
  for k, v in pairs(Floor) do sStr.floor[k] = v end
  sStr.floor.drop = function(mArg, stArg, tileArg)
   local dropped = origDrop(mArg, stArg, tileArg)
   if dropped then
    totalDrops = totalDrops + 1
    if tileArg.gx > spec.gMin and tileArg.gx < spec.gMax and tileArg.gy > spec.gMin and tileArg.gy < spec.gMax then
     interiorDrops = interiorDrops + 1
    else
     edgeDrops = edgeDrops + 1
    end
    local ds = Floor.getDestructionStats(stArg)
    if ds.destroyed > peakOpen then peakOpen = ds.destroyed end
    checkAllInvariants("drop#" .. totalDrops .. "(" .. tileArg.id .. ")", tileArg)
   end
   return dropped
  end
  local waves = 0
  for wave = 1, 25 do
   waves = wave
   -- Move heroes & boss along intact walkable positions to stress dynamic re-targeting & boss protection.
   local ang = wave * 0.55
   local rad = ts * math.max(1, spec.half - 1.5)
   for idxH, h in ipairs(hs) do
    if not h:IsAlive() then
     h:RespawnHero()
    end
    h:RemoveModifierByName("modifier_wc_et_fall")
    h:RemoveModifierByName("modifier_wc_et_sleep")
    local a = ang + (idxH - 1) * (math.pi * 0.5)
    local gx = math.max(spec.gMin + 1, math.min(spec.gMax - 1, math.floor(math.cos(a) * rad / ts + cIdx + 0.5)))
    local gy = math.max(spec.gMin + 1, math.min(spec.gMax - 1, math.floor(math.sin(a) * rad / ts + cIdx + 0.5)))
    local targetTile = sStr.tiles["et_tile_" .. gx .. "_" .. gy]
    if targetTile and not targetTile.collapsed and targetTile.state ~= "rising" then
     h:SetAbsOrigin(makeVec(targetTile.center.x, targetTile.center.y, -128))
    else
     -- Fall back to permanent rim so hero always starts the wave on a valid walkable cell.
     h:SetAbsOrigin(makeVec(gCount * ts * 0.5 + 120, 0, -128))
    end
   end
   -- Move boss to an intact interior or rim cell for variety.
   local bBase = (cIdx == 0) and 0 or math.floor(cIdx + 0.5)
   local bgi = bBase + ((wave % 3) - 1)
   local bgy = bBase + (((wave + 1) % 3) - 1)
   local bTile = sStr.tiles["et_tile_" .. bgi .. "_" .. bgy]
   if bTile and not bTile.collapsed and bTile.state ~= "rising" then
    sStr.boss:SetAbsOrigin(makeVec(bTile.center.x, bTile.center.y, -128))
    sStr.lastSafePos = sStr.boss:GetAbsOrigin()
   else
    sStr.boss:SetAbsOrigin(makeVec(0, gCount * ts * 0.5 + 120, -128))
    sStr.lastSafePos = sStr.boss:GetAbsOrigin()
   end
   ET.recordHeroMotion(sStr, env.now)
   assert(ET.castAstralSpirits(mStr, sStr) == true, spec.name .. " wave " .. wave .. " failed to cast 8 spirits")
   assert(#sStr.spirits == 8, spec.name .. " wave " .. wave .. " must spawn 8 spirits")
   -- Drive all 8 spirits through seek -> stomp -> return.
   for _ = 1, 220 do
    env.advance(0.06, 0.03)
    if #sStr.spirits == 0 then break end
   end
   assert(#sStr.spirits == 0, spec.name .. " wave " .. wave .. " spirits did not return")
   for _, h in ipairs(hs) do
    if not h:IsAlive() then h:RespawnHero() h:SetAbsOrigin(makeVec(gCount * ts * 0.5 + 120, 0, -128)) end
   end
   checkAllInvariants("wave#" .. wave .. "_end")
   if Floor.getDestructionStats(sStr).exceedsThreshold then
    assert(ET.castRestorativeStomp(mStr, sStr, false) == true, spec.name .. " restorative stomp failed to cast")
    env.advance(sStr.cfg.restorativeStompWindup + sStr.cfg.riseMaxDelay + sStr.cfg.riseDuration + 0.25, 0.03)
    assert(Floor.getDestructionStats(sStr).destroyed == 0, spec.name .. " restorative stomp must restore all tiles")
    restorativeCount = restorativeCount + 1
    checkAllInvariants("wave#" .. wave .. "_restored")
   end
  end
  assert(waves == 25 and totalDrops >= 100, spec.name .. " expected >=100 drops across 25 waves (got " .. totalDrops .. ")")
  assert(interiorDrops > 0 and interiorDrops > edgeDrops,
   spec.name .. " scoring must carve interior chasms instead of edge-peeling (interior=" .. interiorDrops .. ", edge=" .. edgeDrops .. ")")
  assert(restorativeCount >= 1, spec.name .. " expected >=1 restorative stomp cycle across 25 waves")
  print(string.format("[WC] stress %s: waves=%d drops=%d interior=%d edge=%d peakOpen=%d restores=%d",
   spec.name, waves, totalDrops, interiorDrops, edgeDrops, peakOpen, restorativeCount))
  mStr:abort("conn_stress_" .. spec.name)
  assertCleanState(env, mStr, sStr, sTeam)
 end
end

local function computeSpreadMetrics(spirits)
 local pts = {}
 local seenTiles = {}
 local minPair, sumPair, pairCount = math.huge, 0, 0
 local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
 local quadrants = {}
 for _, sp in ipairs(spirits) do
  local t = assert(sp.targetTile, "expected targetTile on every spirit")
  assert(not seenTiles[t.id], "duplicate tile reservation: " .. tostring(t.id))
  seenTiles[t.id] = true
  local x, y = t.center.x, t.center.y
  pts[#pts + 1] = { x = x, y = y }
  if x < minX then minX = x end
  if x > maxX then maxX = x end
  if y < minY then minY = y end
  if y > maxY then maxY = y end
  local q = (x >= 0 and "E" or "W") .. (y >= 0 and "N" or "S")
  quadrants[q] = true
 end
 for i = 1, #pts - 1 do
  for j = i + 1, #pts do
   local dx, dy = pts[i].x - pts[j].x, pts[i].y - pts[j].y
   local d = math.sqrt(dx * dx + dy * dy)
   if d < minPair then minPair = d end
   sumPair = sumPair + d
   pairCount = pairCount + 1
  end
 end
 local qCount = 0
 for _ in pairs(quadrants) do qCount = qCount + 1 end
 return {
  unique = #pts,
  minPair = (pairCount > 0) and minPair or 0,
  avgPair = (pairCount > 0) and (sumPair / pairCount) or 0,
  spanX = maxX - minX,
  spanY = maxY - minY,
  quadrants = qCount,
 }
end

local function testSpreadComparisonAndCleave(env)
 local Arena = require("winter.arena")
 local Run = require("winter.run")
 local Manager = require("winter.encounters.manager")
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 require("winter.bosses.titan_modifiers")

 env.populateGridBrushes(3.5, 480, -168, 0, 7)
 Arena.center = makeVec(0, 0, -128)
 Arena.foes = {}

 local cases = {
  {
   name = "1-hero",
   team = {
    [0] = env.makeUnit("npc_dota_hero_sven", makeVec(-480, 0, -128), DOTA_TEAM_GOODGUYS, true, 0),
   },
   minPairReq = 678.0, -- >= sqrt(480^2+480^2) (never orthogonal-hugging 480u)
   minAvgReq = 1400.0,
   minSpanReq = 1440.0, -- >= 3 * tileSize
   minQuads = 3,
  },
  {
   name = "2-hero",
   team = {
    [0] = env.makeUnit("npc_dota_hero_sven", makeVec(-960, 0, -128), DOTA_TEAM_GOODGUYS, true, 0),
    [1] = env.makeUnit("npc_dota_hero_lina", makeVec(960, 0, -128), DOTA_TEAM_GOODGUYS, true, 1),
   },
   minPairReq = 678.0,
   minAvgReq = 1400.0,
   minSpanReq = 1920.0,
   minQuads = 3,
  },
  {
   name = "4-hero",
   team = {
    [0] = env.makeUnit("npc_dota_hero_sven", makeVec(-960, 0, -128), DOTA_TEAM_GOODGUYS, true, 0),
    [1] = env.makeUnit("npc_dota_hero_lina", makeVec(0, 960, -128), DOTA_TEAM_GOODGUYS, true, 1),
    [2] = env.makeUnit("npc_dota_hero_pudge", makeVec(960, 0, -128), DOTA_TEAM_GOODGUYS, true, 2),
    [3] = env.makeUnit("npc_dota_hero_io", makeVec(0, -960, -128), DOTA_TEAM_GOODGUYS, true, 3),
   },
   minPairReq = 678.0,
   minAvgReq = 1400.0,
   minSpanReq = 1920.0,
   minQuads = 4,
  },
 }

 local reportLines = {}
 for _, tc in ipairs(cases) do
  local count = 0
  for _ in pairs(tc.team) do count = count + 1 end
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = Arena, run = Run, runState = Run.new(), team = tc.team })
  ET.init()
  mgr:start("boss_elder_titan", count, env.now)
  local st = assert(mgr.active.etState)
  st.boss:SetAbsOrigin(makeVec(0, 1200, -128))
  st.lastSafePos = st.boss:GetAbsOrigin()
  st.nextActionAt = env.now + 999
  assert(ET.castAstralSpirits(mgr, st) == true and #st.spirits == 8)
  local met = computeSpreadMetrics(st.spirits)
  local plannedSet = {}
  for _, sp in ipairs(st.spirits) do plannedSet[sp.targetTile.id] = true end
  assert(Floor.analyzeConnectivity(st, plannedSet).connected == true,
   tc.name .. " planned 8-spirit cast must keep floor connected")
  reportLines[#reportLines + 1] = string.format(
   "%s[unique=%d,minPair=%.1fu,avgPair=%.1fu,span=(%.0f,%.0f),quads=%d]",
   tc.name, met.unique, met.minPair, met.avgPair, met.spanX, met.spanY, met.quadrants
  )
  assert(met.unique == 8, tc.name .. " must reserve 8 unique tiles")
  assert(met.minPair >= tc.minPairReq,
   string.format("%s minPair %.1fu < %.1fu (clustering detected)", tc.name, met.minPair, tc.minPairReq))
  assert(met.avgPair >= tc.minAvgReq,
   string.format("%s avgPair %.1fu < %.1fu", tc.name, met.avgPair, tc.minAvgReq))
  assert(math.max(met.spanX, met.spanY) >= tc.minSpanReq,
   string.format("%s max span %.0fu < %.0fu", tc.name, math.max(met.spanX, met.spanY), tc.minSpanReq))
  assert(met.quadrants >= tc.minQuads,
   string.format("%s quadrants %d < %d", tc.name, met.quadrants, tc.minQuads))
  mgr:abort("spread_" .. tc.name)
  assertCleanState(env, mgr, st, tc.team)
 end
 print("[WC] ET 8-spirit spread: " .. table.concat(reportLines, " | "))

 -- Verify basic-attack physical Cleave cone ([У], [TRIAL_PARAM] values in elder_titan_cfg.lua)
 local savedFind = rawget(_G, "FindUnitsInRadius")
 local savedUnitTargetTeamEnemy = rawget(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY")
 local savedUnitTargetHero = rawget(_G, "DOTA_UNIT_TARGET_HERO")
 local savedUnitTargetBasic = rawget(_G, "DOTA_UNIT_TARGET_BASIC")
 local savedUnitTargetFlagMagic = rawget(_G, "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES")
 local savedFindAny = rawget(_G, "FIND_ANY_ORDER")
 local boss = env.makeUnit("npc_winter_elder_titan_boss", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 local primary = env.makeUnit("npc_dota_hero_sven", makeVec(150, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local inCone = env.makeUnit("npc_dota_hero_axe", makeVec(300, 120, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local outLat = env.makeUnit("npc_dota_hero_lina", makeVec(300, 350, -128), DOTA_TEAM_GOODGUYS, true, 2)
 local behind = env.makeUnit("npc_dota_hero_io", makeVec(-120, 0, -128), DOTA_TEAM_GOODGUYS, true, 3)
 local farBeyond = env.makeUnit("npc_dota_hero_pudge", makeVec(600, 0, -128), DOTA_TEAM_GOODGUYS, true, 4)
 local pool = { primary, inCone, outLat, behind, farBeyond }
 rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
 rawset(_G, "DOTA_UNIT_TARGET_HERO", 1)
 rawset(_G, "DOTA_UNIT_TARGET_BASIC", 18)
 rawset(_G, "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", 16)
 rawset(_G, "FIND_ANY_ORDER", 0)
 rawset(_G, "FindUnitsInRadius", function(_, _, _, _) return pool end)
 env.damageEvents = {}
 local cleaveMod = setmetatable({ GetParent = function() return boss end }, { __index = modifier_wc_et_cleave })
 cleaveMod:OnAttackLanded({ attacker = boss, target = primary, original_damage = 200 })
 -- Cleanup globals immediately
 rawset(_G, "FindUnitsInRadius", savedFind)
 rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", savedUnitTargetTeamEnemy)
 rawset(_G, "DOTA_UNIT_TARGET_HERO", savedUnitTargetHero)
 rawset(_G, "DOTA_UNIT_TARGET_BASIC", savedUnitTargetBasic)
 rawset(_G, "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", savedUnitTargetFlagMagic)
 rawset(_G, "FIND_ANY_ORDER", savedFindAny)

 local byVictim = {}
 for _, ev in ipairs(env.damageEvents) do
  byVictim[ev.victim] = (byVictim[ev.victim] or 0) + ev.damage
  assert(ev.damage_type == DAMAGE_TYPE_PHYSICAL, "ET cleave must deal DAMAGE_TYPE_PHYSICAL")
 end
 local wantDmg = 200 * (ET.CFG.cleavePct / 100)
 assert(byVictim[primary] == nil, "ET cleave must exclude primary target")
 assert(byVictim[inCone] and math.abs(byVictim[inCone] - wantDmg) < 1e-3, "in-cone target must take cleave damage " .. tostring(wantDmg))
 assert(byVictim[outLat] == nil, "wide-lateral target must take 0 cleave damage")
 assert(byVictim[behind] == nil, "target behind Titan must take 0 cleave damage")
 assert(byVictim[farBeyond] == nil, "target beyond cleaveDistance must take 0 cleave damage")
 assert(ET.init ~= nil)
end

function M.run()
 local env = makeEnv()
 local ok, err = pcall(function()
  testFloorRimAndThreshold(env)
  testEightSpiritsRolesAndInterception(env)
  testSquareStompTelegraphAndSplitterParity(env)
  testConnectivityAndMultiSpiritStress(env)
  testSpreadComparisonAndCleave(env)
  testInner3840Pacing(env)
 end)
 env.restore()
 if not ok then error(err, 0) end
 print("[WC] check_pkg6_et_8spirits passed (inner_3840 8x8x480, 240u +/-2040 rim A*, 31/32 threshold, 8 spirits 4P+4I, windup=2.4s, minSep=720u spread 1/2/4h, ET Cleave, centered telegraph, Earth Splitter Valve parity + pull + guards, connectivity-preserving 8x8+11x11+9x9 stress, 32/64 pacing <=75s)")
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
