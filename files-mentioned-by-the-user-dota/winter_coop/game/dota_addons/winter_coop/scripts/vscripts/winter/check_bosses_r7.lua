-- Self-contained Lua 5.1 / LuaJIT behavioral test suite for R7 Direction B:
-- Jakiro, Enigma, Razor, Ancient Apparition, Ogre Duo, and missing boss.extra.* TestTools actions.
-- Exposes: return { run = function() ... end }
-- Strictly restores all mutated _G keys and package.loaded entries on exit (even on error).

local function snapshotTable(t)
 local snap = {}
 for k, v in pairs(t) do snap[k] = v end
 return snap
end

local function restoreGlobals(origG, origLoaded)
 for k in pairs(_G) do
  if origG[k] == nil then _G[k] = nil end
 end
 for k, v in pairs(origG) do
  _G[k] = v
 end
 for k in pairs(package.loaded) do
  if origLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(origLoaded) do
  package.loaded[k] = v
 end
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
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
    local l = s:Length()
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
  },
 }
 return setmetatable(v, mt)
end

local function installEnv()
 local env = {
  now = 10.0,
  uid = 0,
  entSeq = 0,
  fxSeq = 0,
  liveFx = {},
  createdFx = {},
  doubleDestroyed = {},
  damageEvents = {},
  soundsEmitted = {},
  soundsStopped = {},
  gestures = {},
  modeThinks = {},
  unitThinks = {},
  traversableFn = function() return true end,
 }

 local function isDueList(map, out)
  for _, rec in pairs(map) do
   if rec.nextAt and env.now >= rec.nextAt then out[#out + 1] = rec end
  end
 end

 function env.stepThinks()
  local guard = 0
  while guard < 100 do
   guard = guard + 1
   local due = {}
   isDueList(env.modeThinks, due)
   isDueList(env.unitThinks, due)
   if #due == 0 then break end
   for _, rec in ipairs(due) do
    local map = rec.map
    if map[rec.key] == rec and env.now >= rec.nextAt then
     rec.nextAt = nil
     local ok, nextDelay = pcall(rec.fn)
     if not ok then error(nextDelay) end
     if type(nextDelay) == "number" and map[rec.key] == rec then
      rec.nextAt = env.now + math.max(0, nextDelay)
     elseif map[rec.key] == rec then
      map[rec.key] = nil
     end
    end
   end
  end
 end

 function env.advance(dt, step)
  local inc = step or 0.05
  local target = env.now + dt
  while env.now + 1e-6 < target do
   env.now = math.min(target, env.now + inc)
   env.stepThinks()
  end
 end

 function env.liveFxCount()
  local n = 0
  for _, p in pairs(env.liveFx) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 function env.resetFx()
  env.createdFx = {}
  env.doubleDestroyed = {}
 end

 function env.makeUnit(name, pos, team, isHero, pid)
  env.entSeq = env.entSeq + 1
  local entId = env.entSeq
  local u = {
   _name = name,
   _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0),
   _fwd = makeVec(1, 0, 0),
   _team = team or 3,
   _isHero = isHero == true,
   _pid = pid or -1,
   _alive = true,
   _null = false,
   _hp = 10000,
   _maxHp = 10000,
   _dmgMin = 80,
   _dmgMax = 100,
   _scale = 1.0,
   _hull = 32,
   _stunned = false,
   _hexed = false,
   _silenced = false,
   _disarmed = false,
   _mods = {},
   _gestures = {},
   _faceCalls = {},
   _entId = entId,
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
  function u:IsMoving() return false end
  function u:IsMagicImmune() return false end
  function u:IsStunned() return self._stunned end
  function u:IsHexed() return self._hexed end
  function u:IsSilenced() return self._silenced end
  function u:IsDisarmed() return self._disarmed end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:Heal(v) if self._alive then self._hp = math.min(self._maxHp, self._hp + v) end end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:GetBaseDamageMin() return self._dmgMin end
  function u:GetBaseDamageMax() return self._dmgMax end
  function u:SetBaseDamageMin(v) self._dmgMin = v end
  function u:SetBaseDamageMax(v) self._dmgMax = v end
  function u:GetAverageTrueAttackDamage() return (self._dmgMin + self._dmgMax) * 0.5 end
  function u:GetModelName() return "mock.vmdl" end
  function u:GetModelScale() return self._scale end
  function u:SetModelScale(v) self._scale = v end
  function u:GetHullRadius() return self._hull end
  function u:SetHullRadius(v) self._hull = v end
  function u:GetBaseMoveSpeed() return 300 end
  function u:GetSecondsPerAttack() return 1.5 end
  function u:SetIdleAcquire() end
  function u:SetAcquisitionRange() end
  function u:Stop() end
  function u:MoveToPosition() end
  function u:PerformAttack() end
  function u:EmitSound(s) env.soundsEmitted[#env.soundsEmitted + 1] = s end
  function u:StopSound(s) env.soundsStopped[#env.soundsStopped + 1] = s end
  function u:StartGesture(g)
   self._gestures[#self._gestures + 1] = g
   env.gestures[#env.gestures + 1] = { unit = self._name, gesture = g }
  end
  function u:StartGestureWithPlaybackRate(g) self:StartGesture(g) end
  function u:FadeGesture() end
  function u:AddNewModifier(_, _, mname, kv)
   local m = {
    _name = mname,
    _stacks = 0,
    _null = false,
    IsNull = function(s) return s._null end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, v) s._stacks = v end,
    ForceRefresh = function() end,
    Destroy = function(s) s._null = true; self._mods[mname] = nil end,
    kv = kv,
   }
   self._mods[mname] = m
   return m
  end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:RemoveModifierByName(mname) self._mods[mname] = nil end
  function u:SetContextThink(key, fn, delay)
   if fn == nil then
    env.unitThinks[tostring(self._entId) .. ":" .. tostring(key)] = nil
    return
   end
   local k = tostring(self._entId) .. ":" .. tostring(key)
   env.unitThinks[k] = { map = env.unitThinks, key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
  end
  env._units = env._units or {}
  env._units[#env._units + 1] = u
  return u
 end

 -- Globals required by bosses & encounters
 _G.Vector = makeVec
 _G.RandomVector = function(len) return makeVec(len or 1, 0, 0) end
 _G.VectorToAngles = function(v) return makeVec(0, math.deg(math.atan2(v.y or 0, v.x or 0)), 0) end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_BASIC = 18
 _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.FIND_ANY_ORDER = 0
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PURE = 4
 _G.PATTACH_WORLDORIGIN = 2
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_POINT_FOLLOW = 3
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.ACT_DOTA_ATTACK = 1503
 _G.ACT_DOTA_FLAIL = 1505
 _G.ACT_DOTA_CAST_ABILITY_1 = 1510
 _G.ACT_DOTA_CAST_ABILITY_2 = 1511
 _G.ACT_DOTA_CAST_ABILITY_3 = 1512
 _G.ACT_DOTA_CAST_ABILITY_4 = 1513
 _G.class = function(base) return base or {} end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DoUniqueString = function(p) env.uid = env.uid + 1; return tostring(p or "u") .. "_" .. env.uid end
 _G.LinkLuaModifier = function() end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheResource = function() end
 _G.PrecacheModel = function() end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 128) end
 _G.GetGroundHeight = function(p) return p.z or 128 end
 _G.FindClearSpaceForUnit = function(u, p) if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end end
 _G.EmitSoundOnLocationWithCaster = function(_, s) env.soundsEmitted[#env.soundsEmitted + 1] = s end
 _G.StopSoundOn = function(s) env.soundsStopped[#env.soundsStopped + 1] = s end
 _G.DoEntFireByInstanceHandle = function() end
 _G.SpawnEntityFromTableSynchronous = function(_, kv)
  return env.makeUnit("prop", kv and kv.origin or makeVec(0, 0, 128), 3, false, -1)
 end
 _G.UTIL_Remove = function(u)
  if u then
   u._null = true
   u._alive = false
  end
 end
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team or 3, false, -1)
 end
 _G.ApplyDamage = function(spec)
  local amt = spec and spec.damage or 0
  env.damageEvents[#env.damageEvents + 1] = {
   victim = spec and spec.victim,
   attacker = spec and spec.attacker,
   damage = amt,
   damage_type = spec and spec.damage_type,
   time = env.now,
  }
  if spec and spec.victim and spec.victim.IsAlive and spec.victim:IsAlive() then
   spec.victim:SetHealth(spec.victim:GetHealth() - amt)
  end
  return amt
 end
 _G.FindUnitsInRadius = function(team, center, _, radius)
  local out = {}
  for _, u in ipairs(env._units or {}) do
   if u:IsAlive() and u:GetTeamNumber() ~= team then
    if (u:GetAbsOrigin() - center):Length2D() <= radius then out[#out + 1] = u end
   end
  end
  return out
 end
 _G.FindUnitsInLine = function(team, sPos, ePos, _, width)
  local out = {}
  local mid = makeVec((sPos.x + ePos.x) * 0.5, (sPos.y + ePos.y) * 0.5, 0)
  local half = (ePos - sPos):Length2D() * 0.5 + width
  for _, u in ipairs(env._units or {}) do
   if u:IsAlive() and u:GetTeamNumber() ~= team and (u:GetAbsOrigin() - mid):Length2D() <= half then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.GridNav = {
  IsTraversable = function(_, p) return env.traversableFn(p) end,
  IsBlocked = function(_, p) return not env.traversableFn(p) end,
  CanFindPath = function() return true end,
 }
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   env.fxSeq = env.fxSeq + 1
   local id = env.fxSeq
   env.liveFx[id] = { path = path, destroyed = false, released = false }
   env.createdFx[#env.createdFx + 1] = { id = id, path = path, time = env.now }
   return id
  end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function() end,
  SetParticleControlForward = function() end,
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
 }
 local modeEnt = {
  SetContextThink = function(_, key, fn, delay)
   if fn == nil then env.modeThinks[key] = nil; return end
   env.modeThinks[key] = { map = env.modeThinks, key = key, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
  end,
 }
 _G.GameRules = {
  GetGameTime = function() return env.now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return modeEnt end,
 }
 return env
end

local function makeManager(env, hero)
 local Manager = require("winter.encounters.manager")
 local Arena = {
  center = makeVec(0, 0, 128),
  foes = {},
  pending = {},
  units = {},
  clear = function() end,
 }
 Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
 Arena.spawn = function(kind, _, _, _, pos, opts)
  opts = opts or {}
  local u = env.makeUnit(opts.unitName or kind, pos or Arena.center, 3, false, -1)
  u.wc = kind
  Arena.foes[#Arena.foes + 1] = u
  return u
 end
 local Combat = require("winter.combat")
 local Run = require("winter.run")
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
 return mgr
end

local function hasFx(list, substr)
 for _, rec in ipairs(list) do
  if rec.path and rec.path:find(substr, 1, true) then return true end
 end
 return false
end

local function hasGesture(unit, g)
 for _, x in ipairs(unit._gestures or {}) do
  if x == g then return true end
 end
 return false
end

local function runTests()
 -- (a) Jakiro: death cleanup, Ice Path/Macropyre windup telegraphs, Dual Breath dual streams + FaceTowards + clean release
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(200, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local Jakiro = require("winter.bosses.jakiro")
  Jakiro.init()
  mgr:start("boss_jakiro", 1, env.now)
  local st = assert(mgr.active.jakiroState)

  -- Ice Path windup telegraph: no active ice path particle or trail before 0.65s
  env.resetFx()
  assert(Jakiro.castIcePathTrail(mgr, st, makeVec(400, 0, 128)) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_2), "Jakiro Ice Path must trigger ACT_DOTA_CAST_ABILITY_2")
  env.advance(0.20)
  assert(not hasFx(env.createdFx, "jakiro_ice_path_b.vpcf"), "Jakiro Ice Path spawned active VFX before windup ended")
  assert(#(st.trails or {}) == 0, "Jakiro Ice Path armed trail before windup ended")
  local iceTele = mgr.objects:getHazards({ kind = "jakiro_ice_path", telegraph = true })
  assert(#iceTele > 0, "Jakiro Ice Path must register telegraph hazards during windup")

  -- Advance past 0.65s windup -> active ice path spawns
  env.advance(0.60)
  assert(hasFx(env.createdFx, "jakiro_ice_path_b.vpcf"), "Jakiro Ice Path must spawn active VFX after windup")
  assert(#(st.trails or {}) >= 1, "Jakiro Ice Path must create active trail after windup")

  -- Macropyre windup telegraph: no active macropyre particle or fire trail before 0.55s
  env.resetFx()
  local function countTrailKind(list, kind)
   local n = 0
   for _, tr in ipairs(list or {}) do if tr.kind == kind then n = n + 1 end end
   return n
  end
  assert(Jakiro.castMacropyreTrail(mgr, st, makeVec(0, 400, 128)) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_4), "Jakiro Macropyre must trigger ACT_DOTA_CAST_ABILITY_4")
  env.advance(0.20)
  assert(not hasFx(env.createdFx, "jakiro_macropyre.vpcf"), "Jakiro Macropyre spawned active VFX before windup ended")
  assert(countTrailKind(st.trails, "fire") == 0, "Jakiro Macropyre added active fire trail before windup ended")
  env.advance(0.50)
  assert(hasFx(env.createdFx, "jakiro_macropyre.vpcf"), "Jakiro Macropyre must spawn active VFX after windup")
  assert(countTrailKind(st.trails, "fire") >= 1, "Jakiro Macropyre must add active fire trail after windup")

  -- Boss death cleans up tracked trailFx & hazards with 0 leaks & 0 double-destroys
  assert(env.liveFxCount() > 0, "Expected live Jakiro trail particles before death")
  st.boss:ForceKill(false)
  env.advance(0.1)
  mgr:update(env.now)
  assert(env.liveFxCount() == 0, "Jakiro death leaked live particles: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "Jakiro death caused double particle destroy")
  assert(#mgr.objects:getHazards({ kind = "jakiro_ice_path" }) == 0, "Jakiro death leaked ice path hazards")
  assert(#mgr.objects:getHazards({ kind = "jakiro_macropyre" }) == 0, "Jakiro death leaked macropyre hazards")
  mgr:abort("jakiro_r7_test_1")
  assert(#env.doubleDestroyed == 0, "Jakiro abort after death caused double destroy")

  -- Dual Breath: 0.8s arc windup telegraph + wcBusy, FaceTowards, gesture, BOTH fire & ice beams, clean release at frac > 1
  local env2 = installEnv()
  local hero2 = env2.makeUnit("npc_dota_hero_sven", makeVec(300, 200, 128), 2, true, 0)
  local mgr2 = makeManager(env2, hero2)
  Jakiro.init()
  mgr2:start("boss_jakiro", 1, env2.now)
  local st2 = assert(mgr2.active.jakiroState)
  env2.resetFx()
  assert(Jakiro.castSweepingDualBreath(mgr2, st2, makeVec(300, 200, 128)) == true)
  assert(st2.boss.wcBusy == true, "Jakiro Dual Breath must set wcBusy during windup & sweep")
  assert(#st2.boss._faceCalls > 0, "Jakiro Dual Breath must call FaceTowards")
  assert(hasGesture(st2.boss, ACT_DOTA_CAST_ABILITY_1), "Jakiro Dual Breath must trigger ACT_DOTA_CAST_ABILITY_1")
  env2.advance(0.25)
  assert(st2.boss.wcBusy == true, "Jakiro Dual Breath must hold wcBusy during windup telegraph")
  assert(hasFx(env2.createdFx, "darkmoon_generic_aoe.vpcf"), "Dual Breath must show arc windup telegraph FX at t=0.25s")
  assert(not hasFx(env2.createdFx, "jakiro_dual_breath_fire.vpcf"), "Dual Breath fired beam before windup ended")
  assert(not hasFx(env2.createdFx, "jakiro_dual_breath_ice.vpcf"), "Dual Breath fired ice beam before windup ended")
  env2.advance(Jakiro.CFG.dualBreathWindup - 0.15)
  assert(hasFx(env2.createdFx, "jakiro_dual_breath_fire.vpcf"), "Dual Breath missing fire stream after windup")
  assert(hasFx(env2.createdFx, "jakiro_dual_breath_ice.vpcf"), "Dual Breath missing ice stream after windup")
  assert(env2.liveFxCount() == 2, "Expected exactly 2 active Dual Breath beams after windup, got " .. env2.liveFxCount())
  env2.advance(Jakiro.CFG.dualBreathDuration + 0.4)
  assert(env2.liveFxCount() == 0, "Dual Breath beams leaked after frac > 1: " .. env2.liveFxCount())
  assert(st2.boss.wcBusy == false, "Jakiro Dual Breath must release wcBusy on completion")
  assert(#env2.doubleDestroyed == 0, "Dual Breath double-destroyed particles")
  mgr2:abort("jakiro_r7_test_2")
 end

 -- (b) Enigma: verified base_attack.vpcf, multi-triplet & Greater Eidolon re-merge capped at tier 2, BH arena clamp, gestures
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local Enigma = require("winter.bosses.enigma")
  Enigma.init()
  assert(Enigma.ASSETS.maleficeProjFx == "particles/units/heroes/hero_enigma/enigma_base_attack.vpcf",
   "Enigma maleficeProjFx must use verified enigma_base_attack.vpcf")
  mgr:start("boss_enigma", 1, env.now)
  local st = assert(mgr.active.enigmaState)

  -- Owner-approved Enigma merge: requires >=5 mergeable pairs (>=10 live eidolons), 1.4s cadence (~7.0s+ continuous pull)!
  for i = 1, 6 do
   Enigma.spawnEidolon(mgr, st, makeVec(i * 40, 0, 128), false)
  end
  local okLow, plannedLow = Enigma.tryEidolonMerge(mgr, st)
  assert(not okLow and plannedLow == 0, "6 Eidolons (3 pairs < 5) must NOT trigger eidolon_merge")
  for i = 7, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec(i * 40, 0, 128), false)
  end
  local ok1, planned1 = Enigma.tryEidolonMerge(mgr, st)
  assert(ok1 and planned1 == 5, "Expected 5 planned mergeable pairs from 10 Eidolons, got " .. tostring(planned1))
  -- Advance past 7 x 1.4s = 9.8s so all sequential merges complete (10 tier-0 -> 5 tier-1 -> 2 tier-2 + 1 tier-1)
  env.advance(10.5)
  assert(not st.merging, "Sequential merge phase must finish cleanly after 1.4s cadence completes")
  local greaterCount = 0
  for _, e in ipairs(st.eidolons) do
   if e.wcGreater then greaterCount = greaterCount + 1 end
  end
  assert(greaterCount == 3 and #st.eidolons == 3,
   "10 Eidolons merged pairwise sequentially must yield 3 Greater Eidolons (2 tier-2 + 1 tier-1), got total=" .. tostring(#st.eidolons) .. " greater=" .. tostring(greaterCount))

  -- Tier-1 Greater Eidolons require >=5 pairs (10 units) to merge into maxMergeTier, and maxMergeTier MUST NOT merge further
  st.eidolons = {}
  Enigma.spawnEidolon(mgr, st, makeVec(100, 0, 128), true, 1)
  Enigma.spawnEidolon(mgr, st, makeVec(160, 0, 128), true, 1)
  assert(not Enigma.tryEidolonMerge(mgr, st), "2 tier-1 Greater Eidolons (<5 pairs) must NOT trigger merge")
  for i = 3, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec(100 + i * 40, 0, 128), true, 1)
  end
  local ok2, g2 = Enigma.tryEidolonMerge(mgr, st)
  assert(ok2 and g2 == 5, "Expected 5 planned pairs from 10 tier-1 Greater Eidolons")
  env.advance(7.5)
  assert(not st.merging and #st.eidolons == 5, "10 tier-1 Greater Eidolons must merge into 5 tier-2 Greater Eidolons")
  for _, e in ipairs(st.eidolons) do
   assert(e.wcMergeTier == Enigma.CFG.maxMergeTier, "Re-merged Greater Eidolon must reach maxMergeTier=" .. tostring(Enigma.CFG.maxMergeTier))
  end

  for i = 1, 5 do
   Enigma.spawnEidolon(mgr, st, makeVec(300 + i * 40, 0, 128), true, Enigma.CFG.maxMergeTier)
  end
  local ok3 = Enigma.tryEidolonMerge(mgr, st)
  assert(not ok3, "Tier-capped Greater Eidolons must NOT merge past maxMergeTier")

  -- Gestures on Malefice, Midnight Pulse, Black Hole
  assert(Enigma.castMaleficeProjectile(mgr, st, hero) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_1), "Enigma Malefice must play ACT_DOTA_CAST_ABILITY_1")
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(0, 0, 128)) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_3), "Enigma Midnight Pulse must play ACT_DOTA_CAST_ABILITY_3")

  -- Package 5 §10.3: Moving Black Hole travels cleanly within ArenaCfg.courtLimit() and dissolves at boundary
  local ArenaCfg = require("winter.arena_cfg")
  local courtLim = ArenaCfg.courtLimit()
  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(800, 0, 128), makeVec(2500, 0, 128)) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_4), "Enigma Black Hole must play ACT_DOTA_CAST_ABILITY_4")
  env.advance(Enigma.CFG.blackHoleWindup + 2.0)
  local bhList = mgr.objects:getHazards({ kind = "enigma_black_hole" })
  assert(#bhList == 1, "Expected 1 active moving black hole hazard")
  local bhPos = bhList[1].pos
  assert(math.abs(bhPos.x) <= courtLim + 1e-3 and math.abs(bhPos.y) <= courtLim + 1e-3,
   "Black Hole drifted outside ArenaCfg.courtLimit (" .. tostring(courtLim) .. "): x=" .. tostring(bhPos.x))
  mgr:abort("enigma_r7_clamp_radius")

  -- Also verify GridNav untraversable stops drift (fresh encounter restart)
  mgr:start("boss_enigma", 1, env.now)
  local stNav = assert(mgr.active.enigmaState)
  env.traversableFn = function(p) return p.x <= 250 end
  assert(Enigma.castMovingBlackHole(mgr, stNav, makeVec(200, 0, 128), makeVec(900, 0, 128)) == true)
  env.advance(Enigma.CFG.blackHoleWindup + 2.0)
  local bhList2 = mgr.objects:getHazards({ kind = "enigma_black_hole" })
  assert(#bhList2 == 1 and bhList2[1].pos.x <= 250 + 1e-3,
   "Black Hole crossed untraversable GridNav boundary: x=" .. tostring(bhList2[1] and bhList2[1].pos.x))
  mgr:abort("enigma_r7_clamp_nav")
  assert(env.liveFxCount() == 0, "Enigma leaked particles: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "Enigma double-destroyed particles")
 end

 -- (c) Razor: clears active razor_plasma_* hazards immediately on early boss death during windup
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local Razor = require("winter.bosses.razor")
  Razor.init()
  mgr:start("boss_razor", 1, env.now)
  local st = assert(mgr.active.razorState)
  assert(Razor.castSyncedPlasmaField(mgr, st) == true)
  local hzBefore = mgr.objects:getHazards({ kind = "razor_plasma_field" })
  assert(#hzBefore == 9, "Expected 9 razor_plasma_* hazards (boss + 8 generators), got " .. #hzBefore)
  -- Kill Razor midway through the 1.1s windup
  env.advance(0.3)
  st.boss:ForceKill(false)
  mgr:update(env.now)
  local hzAfter = mgr.objects:getHazards({ kind = "razor_plasma_field" })
  assert(#hzAfter == 0, "Razor early death must immediately clear razor_plasma_* hazards, left " .. #hzAfter)
  env.advance(1.5)
  mgr:abort("razor_r7_death")
  assert(env.liveFxCount() == 0, "Razor leaked particles: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "Razor double-destroyed particles")
 end

 -- (d) AA: sequential escalating 1->5 Mini Ice Blasts, abort cancellation, phase differentiation, gestures
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local AA = require("winter.bosses.ancient_apparition")
  AA.init()
  mgr:start("boss_ancient_apparition", 1, env.now)
  local st = assert(mgr.active.aaState)

  -- Phase differentiation check
  local p1, p2, p3 = AA.getPhaseConfig("phase_1"), AA.getPhaseConfig("phase_2"), AA.getPhaseConfig("phase_3")
  assert(p1.actionInterval > p2.actionInterval and p2.actionInterval > p3.actionInterval,
   "AA phase action intervals must tighten phase_1 > phase_2 > phase_3")
  assert(p1.maxBlasts < p2.maxBlasts and p2.maxBlasts < p3.maxBlasts,
   "AA phase blast caps must escalate phase_1 < phase_2 < phase_3")

  -- Sequential 5-shot cast: at t=0 only 1 active hazard; radii & damages strictly escalate
  env.damageEvents = {}
  env.resetFx()
  local castTime = env.now
  local seenRadii = {}
  local seenCountAtT0 = 0
  local origReg = mgr.objects.registerHazard
  mgr.objects.registerHazard = function(self, spec)
   if spec and spec.kind == "aa_mini_ice_blast" then
    seenRadii[#seenRadii + 1] = { r = spec.radius, t = env.now - castTime }
   end
   return origReg(self, spec)
  end
  assert(AA.castMiniIceBlasts(mgr, st, 5) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_4), "AA Mini Ice Blasts must trigger ACT_DOTA_CAST_ABILITY_4")
  seenCountAtT0 = #seenRadii
  assert(seenCountAtT0 == 1, "Expected only shot 1 launched at t=0 (staggered series), got " .. seenCountAtT0)
  -- Move hero to stay in blast? Wait: shots 2..5 target hero's live position at launch (+ offset).
  env.advance(AA.CFG.miniBlastStagger * 4 + AA.CFG.miniBlastWindup + 0.5)
  assert(#seenRadii == 5, "Expected 5 staggered Mini Ice Blast launches, got " .. #seenRadii)
  for i = 2, 5 do
   assert(seenRadii[i].r > seenRadii[i - 1].r, "AA blast radius must escalate shot " .. i)
   assert(seenRadii[i].t >= seenRadii[i - 1].t + AA.CFG.miniBlastStagger - 0.1,
    string.format("AA shot %d launched too early (dt=%.2f)", i, seenRadii[i].t - seenRadii[i - 1].t))
  end
  -- Restore registerHazard
  mgr.objects.registerHazard = origReg
  -- Verify escalating damage on hits (at least shot 1 hits hero at (100,0); spawn solo check with exact hit)
  assert(#env.damageEvents >= 1, "Expected at least shot 1 to hit hero")
  assert(env.damageEvents[1].damage == AA.CFG.miniBlastDamage, "Shot 1 damage mismatch")
  -- Also check escalating damage formula cleanly by pinning hero on shot 2..5 landing spots? Test via 1-hero radius check:
  -- Shot 1 offset 0 -> hits hero; shots 2..5 offset length 240 <= radius 295,330,365,400 -> ALL 5 hit hero!
  assert(#env.damageEvents == 5, "Expected all 5 escalating Mini Ice Blasts to hit stationary hero, got " .. #env.damageEvents)
  for i = 2, 5 do
   assert(env.damageEvents[i].damage > env.damageEvents[i - 1].damage,
    "AA blast damage must strictly escalate on shot " .. i)
  end
  assert(env.liveFxCount() == 0, "AA blasts leaked particles after finishing: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "AA blasts double-destroyed particles")

  -- Snowman gesture check + mid-series abort cancellation
  assert(AA.spawnSnowmanVortex(mgr, st, makeVec(300, 0, 128)) == true)
  assert(hasGesture(st.boss, ACT_DOTA_CAST_ABILITY_1), "AA Snowman Vortex must trigger ACT_DOTA_CAST_ABILITY_1")
  assert(AA.castMiniIceBlasts(mgr, st, 5) == true)
  env.advance(0.2)
  mgr:abort("aa_r7_abort_mid_series")
  local dmgAfterAbort = #env.damageEvents
  env.advance(4.0)
  assert(#env.damageEvents == dmgAfterAbort, "AA Mini Ice Blasts continued dealing damage after abort")
  assert(env.liveFxCount() == 0, "AA leaked particles after abort: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "AA double-destroyed particles on abort")
 end

 -- (e) Ogre Duo: Brute Four Fissures stops remaining slams when stunned
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(150, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  mgr:start("ogre_duo", 1, env.now)
  local bruteBoss = assert(mgr.bosses:getBoss("ogre_brute"))
  local brute = bruteBoss.entity
  local createdFissures = 0
  mgr.events:on("hazard_created", function(ev)
   if ev.data and ev.data.kind == "ogre_fissure" then createdFissures = createdFissures + 1 end
  end)
  local w = mgr:getWorldSnapshot(true)
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, w, env.now) == true)
  -- Let slam 1 execute, then stun Brute during pause before slam 2
  env.advance(C.brute.fissureWindup + 0.1)
  assert(createdFissures == 1, "Expected 1 fissure after slam 1, got " .. createdFissures)
  brute._stunned = true
  env.advance(C.brute.fissurePause + C.brute.fissureWindup * 4 + 2.0)
  assert(createdFissures == 1, "Stunned Ogre Brute must cancel remaining fissures (created=" .. createdFissures .. ")")
  assert(not brute.wcBusy, "Brute wcBusy must clear when Four Fissures is interrupted by stun")
  assert(not bruteBoss.activeAttack, "Brute activeAttack must clear when Four Fissures is interrupted by stun")
  mgr:abort("ogre_r7_stun_interrupt")
  assert(env.liveFxCount() == 0, "Ogre Duo leaked particles after stun interrupt: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0, "Ogre Duo double-destroyed particles on stun interrupt")
 end

 -- (f) TestTools: all 9 new boss.extra.* actions registered & contract-valid
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local TT = require("winter.test_tools")
  local Mode = require("winter.mode_cfg")
  local prevMode = Mode.current
  Mode.current = "test"
  local tools = TT.new({
   team = { [0] = hero },
   runState = { lives = { [0] = 3 }, phase = "rest" },
   run = { hearts = function(s, id) return s.lives[id] or 0 end },
   encounters = mgr,
   arena = { foes = {}, units = {}, center = makeVec(0, 0, 128) },
  })
  require("winter.ai_r6_test_tools").init(tools)
  local expected = {
   "boss.extra.jakiro_macropyre",
   "boss.extra.jakiro_ice_path",
   "boss.extra.jakiro_dual_breath",
   "boss.extra.enigma_malefice",
   "boss.extra.enigma_midnight_pulse",
   "boss.extra.enigma_eidolon_merge",
   "boss.extra.enigma_black_hole",
   "boss.extra.aa_snowman",
   "boss.extra.razor_static_link",
  }
  for _, id in ipairs(expected) do
   local act = tools.actions[id]
   assert(act ~= nil, "Missing TestTools action: " .. id)
   assert(act.category == "bosses", "Action " .. id .. " must use category 'bosses'")
   assert(type(act.run) == "function", "Action " .. id .. " missing run function")
   -- Must fail cleanly with explicit message when boss is not started
   local okExec, msg = tools:execute(0, id, {})
   assert(okExec == false and msg ~= nil, "Action " .. id .. " must fail cleanly when encounter inactive")
  end
  Mode.current = prevMode
 end

 -- (g) Ogre Duo court-boundary pursuit leash + BossAI formation pattern tags
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local heroOut = env.makeUnit("npc_dota_hero_sven", makeVec(lim + 1200, 0, 128), 2, true, 0)
  local mgr = makeManager(env, heroOut)
  local OgreDuo = require("winter.bosses.ogre_duo")
  OgreDuo.init()
  mgr:start("ogre_duo", 1, env.now)
  local bruteBoss = assert(mgr.bosses:getBoss("ogre_brute"))
  local mageBoss = assert(mgr.bosses:getBoss("ogre_frostmage"))
  local brute = bruteBoss.entity
  local mage = mageBoss.entity
  brute:SetAbsOrigin(makeVec(0, 0, 128))
  mage:SetAbsOrigin(makeVec(-200, 0, 128))
  local bruteMoves, mageMoves = {}, {}
  function brute:MoveToPosition(p) bruteMoves[#bruteMoves + 1] = makeVec(p.x, p.y, p.z) end
  function mage:MoveToPosition(p) mageMoves[#mageMoves + 1] = makeVec(p.x, p.y, p.z) end
  env.advance(0.6)
  assert(#bruteMoves >= 1, "Ogre Brute must issue pursuit MoveToPosition toward out-of-court hero")
  for _, p in ipairs(bruteMoves) do
   assert(math.abs(p.x) <= lim + 1e-3 and math.abs(p.y) <= lim + 1e-3,
    string.format("Ogre Brute pursuit must clamp to courtLimit (%.1f), got (%.1f, %.1f)", lim, p.x, p.y))
  end
  for _, p in ipairs(mageMoves) do
   assert(math.abs(p.x) <= lim + 1e-3 and math.abs(p.y) <= lim + 1e-3,
    string.format("Ogre Frostmage pursuit must clamp to courtLimit (%.1f), got (%.1f, %.1f)", lim, p.x, p.y))
  end

  -- Verify BossAI formation tags on Ogre Duo patterns
  local pSmash = assert(bruteBoss.patterns.smash)
  local pLeap = assert(bruteBoss.patterns.leap_rocks)
  local pFissure = assert(bruteBoss.patterns.four_fissures)
  assert(pSmash.prefersMelee == true and pSmash.prefersCluster == true and pSmash.major == false and pSmash.phaseTag == "duo_active",
   "Ogre smash BossAI tags missing/invalid")
  assert(pLeap.prefersCluster == true and pLeap.prefersRanged == true and pLeap.major == true and pLeap.phaseTag == "duo_active",
   "Ogre leap_rocks BossAI tags missing/invalid")
  assert(pFissure.prefersRanged == true and pFissure.major == true and pFissure.phaseTag == "duo_active",
   "Ogre four_fissures BossAI tags missing/invalid")
  local pPush = assert(mageBoss.patterns.frost_push)
  local pHeal = assert(mageBoss.patterns.heal_beam)
  local pShield = assert(mageBoss.patterns.frost_shield)
  assert(pPush.prefersMelee == true and pPush.prefersCluster == true and pPush.major == false and pPush.phaseTag == "duo_active",
   "Frostmage frost_push BossAI tags missing/invalid")
  assert(pHeal.phaseTag == "duo_active" and pShield.phaseTag == "duo_active",
   "Frostmage support pattern phaseTag missing")

  -- Confirm BossAI:selectAttack skips major patterns when another major telegraph is active
  local BossAI = require("winter.ai.boss_ai")
  local bai = BossAI.new()
  local pickId = bai:selectAttack(bruteBoss, { pLeap, pFissure, pSmash }, {}, {
   time = 100.0,
   heroes = { { alive = true, entity = heroOut, pos = { x = 200, y = 0, z = 128 }, nearestAllyDistance = 200 } },
   hazards = { { telegraph = true, severity = 3 } },
  })
  assert(pickId == "smash", "BossAI must prefer non-major smash when a major telegraph is already active, got " .. tostring(pickId))
  mgr:abort("ogre_r7_leash_done")
 end

 -- (h) Treant court-boundary pursuit leash + BossAI formation pattern tags
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local Treant = require("winter.bosses.treant")
  Treant.init()
  mgr:start("treant", 1, env.now)
  local tBoss = assert(mgr.bosses:getBoss("treant_protector"))
  local treantEnt = tBoss.entity
  local moves = {}
  function treantEnt:MoveToPosition(p) moves[#moves + 1] = makeVec(p.x, p.y, p.z) end

  -- Place Treant outside court boundary -> onTick must leash it back inside courtLimit()
  treantEnt:SetAbsOrigin(makeVec(lim + 350, -lim - 200, 128))
  env.now = env.now + 0.1
  mgr:update(env.now)
  assert(#moves == 1, "Treant onTick must leash boss back when outside courtLimit (got " .. #moves .. ")")
  local leashPt = moves[#moves]
  assert(math.abs(leashPt.x) <= lim + 1e-3 and math.abs(leashPt.y) <= lim + 1e-3,
   string.format("Treant leash destination must lie within courtLimit (%.1f), got (%.1f, %.1f)", lim, leashPt.x, leashPt.y))

  -- RT Part 2 MINOR #1: 0.6s leash order throttle + skip while ambushState is active
  env.now = env.now + 0.2
  mgr:update(env.now)
  assert(#moves == 1, "Treant leash must throttle duplicate MoveToPosition orders inside 0.6s (got " .. #moves .. ")")
  mgr.active.treantCtx.ambushState = { active = true }
  env.now = env.now + 0.8
  mgr:update(env.now)
  assert(#moves == 1, "Treant leash must NOT fight active ambushState (got " .. #moves .. ")")
  mgr.active.treantCtx.ambushState = nil
  env.now = env.now + 0.1
  mgr:update(env.now)
  assert(#moves == 2, "Treant leash must resume once ambushState ends and 0.6s throttle expired (got " .. #moves .. ")")

  -- Verify BossAI formation tags on Treant patterns
  local pAmbush = assert(tBoss.patterns.ambush)
  local pEnchant = assert(tBoss.patterns.enchant_trees)
  assert(pAmbush.prefersRanged == true and pAmbush.major == true and pAmbush.phaseTag == "prowl",
   "Treant ambush BossAI tags missing/invalid")
  assert(pEnchant.prefersCluster == true and pEnchant.major == true and pEnchant.phaseTag == "prowl",
   "Treant enchant_trees BossAI tags missing/invalid")
  mgr:abort("treant_r7_leash_done")
 end

 -- (i) Jakiro castPathTrail fallback segment (when i=1 exceeds courtLimit) emits telegraph FX & hazard
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(lim + 50, 0, 128), 2, true, 0)
  local mgr = makeManager(env, hero)
  local Jakiro = require("winter.bosses.jakiro")
  Jakiro.init()
  mgr:start("boss_jakiro", 1, env.now)
  local st = assert(mgr.active.jakiroState)
  st.boss:SetAbsOrigin(makeVec(lim - 10, 0, 128))
  st.boss:SetForwardVector(makeVec(1, 0, 0))
  env.resetFx()
  assert(Jakiro.castMacropyreTrail(mgr, st, makeVec(lim + 500, 0, 128)) == true)
  local teleHazards = mgr.objects:getHazards({ kind = "jakiro_macropyre" })
  assert(#teleHazards == 1 and teleHazards[1].telegraph == true,
   "Jakiro fallback segment must register telegraph AI hazard before eruption (got " .. #teleHazards .. ")")
  assert(#env.createdFx >= 1,
   "Jakiro fallback segment must emit telegraph FX before eruption")
  local hPos = teleHazards[1].pos
  assert(math.abs(hPos.x) <= lim + 1e-3 and math.abs(hPos.y) <= lim + 1e-3,
   string.format("Jakiro fallback telegraph hazard must be clamped to courtLimit (%.1f), got (%.1f, %.1f)", lim, hPos.x, hPos.y))
  mgr:abort("jakiro_r7_fallback_tele_done")
  assert(env.liveFxCount() == 0, "Jakiro fallback telegraph abort must release all FX")
  assert(#env.doubleDestroyed == 0, "Jakiro fallback telegraph abort must not double-destroy FX")
 end
end

local M = {}
function M.run()
 local origG = snapshotTable(_G)
 local origLoaded = snapshotTable(package.loaded)
 local ok, err = pcall(runTests)
 restoreGlobals(origG, origLoaded)
 if not ok then error(err, 0) end
 print("[WC] check_bosses_r7 passed (Jakiro, Enigma, Razor, AA, Ogre Duo, TestTools)")
end

return M
