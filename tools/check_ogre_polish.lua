-- Standalone L2 regression suite for Boss 2.4.1 (Ogre Brute & Ogre Frostmage) deep polish.
-- Usage: luajit tools/check_ogre_polish.lua [repoRoot]

local repoRoot = (arg and arg[1] or "."):gsub("\\", "/"):gsub("/+$", "")
local vscripts = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path

local passed, failed = 0, 0
local function check(name, fn)
 local ok, err = pcall(fn)
 if ok then
  passed = passed + 1
  print("[PASS] " .. name)
 else
  failed = failed + 1
  print("[FAIL] " .. name .. ": " .. tostring(err))
 end
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 return setmetatable(v, {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end,
  __index = {
   Length2D = function(self) return math.sqrt(self.x * self.x + self.y * self.y) end,
   Normalized = function(self)
    local l = math.sqrt(self.x * self.x + self.y * self.y)
    if l < 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(self.x / l, self.y / l, 0)
   end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
  },
 })
end

local function dist2D(a, b)
 local dx, dy = (a.x or 0) - (b.x or 0), (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function snapshot(t)
 local out = {}
 for k, v in pairs(t) do out[k] = v end
 return out
end

local function restore(t, snap)
 for k in pairs(t) do if snap[k] == nil then t[k] = nil end end
 for k, v in pairs(snap) do t[k] = v end
end

local function installMockEnv(opts)
 opts = opts or {}
 local clock = 10.0
 local uniqueSeq = 0
 local thinks = {}
 local particles = {}
 local particleSeq = 0
 local particleEvents = {}
 local doubleDestroyed = {}
 local soundsPlayed = {}
 local soundsStopped = {}
 local stopSoundOnCalls = {}
 local damages = {}
 local units = {}
 local props = {}
 local linked = {}
 local blockedFn = opts.blockedFn or function() return false end

 local function resetStats()
  particleEvents = {}
  doubleDestroyed = {}
  soundsPlayed = {}
  soundsStopped = {}
  stopSoundOnCalls = {}
  damages = {}
 end

 local function liveParticles()
  local n = 0
  for _, p in pairs(particles) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 local function countFx(substr)
  local n = 0
  for _, ev in ipairs(particleEvents) do
   if ev.kind == "create" and ev.path:find(substr, 1, true) then n = n + 1 end
  end
  return n
 end

 local function hasSound(list, name)
  for _, s in ipairs(list) do if s == name then return true end end
  return false
 end

 Vector = function(x, y, z) return makeVec(x, y, z) end
 VectorToAngles = function(v) return makeVec(0, math.deg(math.atan2(v.y, v.x)), 0) end
 DoUniqueString = function(p) uniqueSeq = uniqueSeq + 1; return tostring(p) .. "_" .. uniqueSeq end
 IsServer = function() return true end
 class = function(base) return base or {} end

 DOTA_TEAM_GOODGUYS = 2
 DOTA_TEAM_BADGUYS = 3
 DOTA_TEAM_NEUTRALS = 4
 DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 DOTA_UNIT_TARGET_TEAM_BOTH = 3
 DOTA_UNIT_TARGET_HERO = 1
 DOTA_UNIT_TARGET_BASIC = 18
 DOTA_UNIT_TARGET_FLAG_NONE = 0
 DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 FIND_ANY_ORDER = 0
 FIND_CLOSEST = 1
 DAMAGE_TYPE_PHYSICAL = 1
 DAMAGE_TYPE_MAGICAL = 2
 PATTACH_ABSORIGIN_FOLLOW = 1
 PATTACH_WORLDORIGIN = 2
 PATTACH_POINT_FOLLOW = 4
 ACT_DOTA_ATTACK = 1503
 ACT_DOTA_CAST_ABILITY_1 = 1510
 ACT_DOTA_CAST_ABILITY_2 = 1511
 ACT_DOTA_FLAIL = 1520
 LUA_MODIFIER_MOTION_NONE = 0
 LUA_MODIFIER_MOTION_HORIZONTAL = 1
 LUA_MODIFIER_MOTION_VERTICAL = 2
 LUA_MODIFIER_MOTION_BOTH = 3
 MODIFIER_PROPERTY_DISABLE_TURNING = 1
 MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS = 2
 MODIFIER_EVENT_ON_ATTACK_LANDED = 3
 MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 4
 MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 5
 MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 6
 MODIFIER_STATE_ROOTED = 1
 MODIFIER_STATE_DISARMED = 2
 MODIFIER_STATE_STUNNED = 3
 MODIFIER_STATE_NO_UNIT_COLLISION = 4
 MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 5
 MODIFIER_STATE_COMMAND_RESTRICTED = 6
 DOTA_MOTION_CONTROLLER_PRIORITY_HIGH = 3

 LinkLuaModifier = function(name, file, motion)
  linked[name] = { file = file, motion = motion }
  if file == "winter/bosses/modifier_wc_ogre_motion" then
   pcall(require, "winter.bosses.modifier_wc_ogre_motion")
  end
 end

 GetGroundHeight = function(p) return 128 end
 GetGroundPosition = function(p) return makeVec(p.x, p.y, 128) end
 FindClearSpaceForUnit = function(u, p)
  u._pos = makeVec(p.x, p.y, p.z or 128)
  u._cleared = (u._cleared or 0) + 1
 end
 GridNav = {
  IsBlocked = function(_, p) return blockedFn(p) end,
  IsTraversable = function(_, p) return not blockedFn(p) end,
 }
 ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   particleSeq = particleSeq + 1
   local id = particleSeq
   particles[id] = { id = id, path = path, attach = attach, owner = owner, cps = {}, destroyed = false, released = false }
   particleEvents[#particleEvents + 1] = { kind = "create", id = id, path = path, cp = particles[id].cps }
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   if particles[id] then particles[id].cps[cp] = val end
  end,
  SetParticleControlEnt = function(_, id, cp, ent)
   if particles[id] then particles[id].cps[cp] = ent end
  end,
  SetParticleControlForward = function(_, id, cp, fwd)
   if particles[id] then particles[id].fwd = fwd end
  end,
  DestroyParticle = function(_, id)
   local p = particles[id]
   if not p then return end
   if p.destroyed then doubleDestroyed[#doubleDestroyed + 1] = id end
   p.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local p = particles[id]
   if p then p.released = true end
  end,
 }
 StopSoundOn = function(snd, unit)
  stopSoundOnCalls[#stopSoundOnCalls + 1] = { snd = snd, unit = unit }
 end
 EmitSoundOnLocationWithCaster = function(_, snd)
  soundsPlayed[#soundsPlayed + 1] = snd
 end
 ApplyDamage = function(tbl)
  damages[#damages + 1] = tbl
  if tbl.victim and tbl.victim._hp then
   tbl.victim._hp = math.max(0, tbl.victim._hp - (tbl.damage or 0))
  end
  return tbl.damage or 0
 end
 DoEntFireByInstanceHandle = function() end
 UTIL_Remove = function(e) if e then e._null = true; e._alive = false end end
 PrecacheUnitByNameSync = function() end
 PrecacheModel = function() end
 PrecacheResource = function() end

 local function makeUnit(name, pos, team, isHero)
  local u = {
   _name = name,
   _pos = makeVec(pos.x, pos.y, pos.z or 128),
   _fwd = makeVec(1, 0, 0),
   _team = team or DOTA_TEAM_BADGUYS,
   _hero = isHero == true,
   _alive = true,
   _null = false,
   _hp = 2000,
   _maxHp = 2000,
   _hull = name == "npc_winter_ogre_brute" and 88 or 64,
   _mods = {},
   _gestures = {},
   _attacks = 0,
   _stunned = false,
   _hexed = false,
   _disarmed = false,
   _debuffImmune = false,
   _magicImmuneCalled = false,
   _motionReject = opts.rejectMotion == true,
   _realMotion = opts.realMotion == true,
  }
  function u:GetUnitName() return self._name end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(v) self._fwd = v:Normalized() end
  function u:FaceTowards(p) local d = p - self._pos; if d:Length2D() > 1 then self._fwd = d:Normalized() end end
  function u:GetTeamNumber() return self._team end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsNull() return self._null end
  function u:IsHero() return self._hero end
  function u:IsRealHero() return self._hero end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return (self._hp / self._maxHp) * 100 end
  function u:SetHealth(v) self._hp = v end
  function u:Heal(v) self._hp = math.min(self._maxHp, self._hp + (v or 0)) end
  function u:GetHullRadius() return self._hull end
  function u:SetHullRadius(r) self._hull = r end
  function u:GetModelName() return "mock.vmdl" end
  function u:GetModelScale() return 1.0 end
  function u:GetBaseMoveSpeed() return 200 end
  function u:GetAbilityCount() return 0 end
  function u:GetAbilityByIndex() return nil end
  function u:FindAbilityByName() return nil end
  function u:GetEntityIndex() return 1 end
  function u:GetPlayerOwnerID() return 0 end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetBaseDamageMin() end
  function u:SetBaseDamageMax() end
  function u:SetPhysicalArmorBaseValue() end
  function u:SetBaseMagicalResistanceValue() end
  function u:SetBaseMoveSpeed() end
  function u:SetControllableByPlayer() end
  function u:SetOwner() end
  function u:GetSecondsPerAttack() return 1.65 end
  function u:GetAverageTrueAttackDamage() return 140 end
  function u:IsStunned() return self._stunned or self:HasModifier("modifier_stunned") end
  function u:IsHexed() return self._hexed end
  function u:IsSilenced() return false end
  function u:IsDisarmed() return self._disarmed end
  function u:SetAngles() end
  function u:IsDebuffImmune() return self._debuffImmune end
  function u:IsMagicImmune() self._magicImmuneCalled = true; return self._debuffImmune end
  function u:IsMoving() return false end
  function u:Stop() end
  function u:MoveToPosition() end
  function u:SetIdleAcquire() end
  function u:SetAcquisitionRange() end
  function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function u:StartGestureWithPlaybackRate(g, rate)
   self._gestures[#self._gestures + 1] = g
   self._gestureRates = self._gestureRates or {}
   self._gestureRates[#self._gestureRates + 1] = { gesture = g, rate = rate }
  end
  function u:FadeGesture(g)
   self._fadedGestures = self._fadedGestures or {}
   self._fadedGestures[#self._fadedGestures + 1] = g
  end
  function u:EmitSound(s) soundsPlayed[#soundsPlayed + 1] = s end
  function u:StopSound(s) soundsStopped[#soundsStopped + 1] = s end
  function u:RemoveHorizontalMotionController() self._hmcRemoved = (self._hmcRemoved or 0) + 1 end
  function u:RemoveVerticalMotionController() self._vmcRemoved = (self._vmcRemoved or 0) + 1 end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:PerformAttack(target)
   self._attacks = self._attacks + 1
   ApplyDamage({ victim = target, attacker = self, damage = 100, damage_type = DAMAGE_TYPE_PHYSICAL })
  end
  function u:ForceKill()
   self._alive = false
   self._hp = 0
  end
  function u:AddNewModifier(caster, ab, name, kv)
   local cls = rawget(_G, name)
   if self._realMotion and cls then
    local mod = setmetatable({}, { __index = cls })
    mod._name = name
    mod._caster = caster
    mod._parent = self
    mod._null = false
    mod._fx = {}
    function mod:GetParent() return self._parent end
    function mod:GetCaster() return self._caster end
    function mod:IsNull() return self._null end
    function mod:AddParticle(fxId) self._fx[#self._fx + 1] = fxId end
    function mod:_clearFx()
     for _, id in ipairs(self._fx) do
      ParticleManager:DestroyParticle(id)
      ParticleManager:ReleaseParticleIndex(id)
     end
     self._fx = {}
    end
    function mod:Destroy()
     if self._null then return end
     self._null = true
     if self._parent._mods[name] == self then self._parent._mods[name] = nil end
     self:_clearFx()
     if self.OnDestroy then self:OnDestroy() end
    end
    function mod:ApplyHorizontalMotionController() return not self._parent._motionReject end
    function mod:ApplyVerticalMotionController() return not self._parent._motionReject end
    self._mods[name] = mod
    if mod.OnCreated then mod:OnCreated(kv or {}) end
    return mod
   end
   local mod = { _name = name, _kv = kv, _null = false, _fx = {} }
   function mod:IsNull() return self._null end
   function mod:AddParticle(fxId) self._fx[#self._fx + 1] = fxId end
   function mod:_clearFx()
    for _, id in ipairs(self._fx) do
     ParticleManager:DestroyParticle(id)
     ParticleManager:ReleaseParticleIndex(id)
    end
    self._fx = {}
   end
   function mod:Destroy() self._null = true; self:_clearFx(); if u._mods[name] == self then u._mods[name] = nil end end
   self._mods[name] = mod
   return mod
  end
  function u:HasModifier(name) return self._mods[name] ~= nil end
  function u:FindModifierByName(name) return self._mods[name] end
  function u:RemoveModifierByName(name)
   local m = self._mods[name]
   if m then m._null = true; self._mods[name] = nil; if m._clearFx then m:_clearFx() end; if m.OnDestroy then m:OnDestroy() end end
  end
  units[#units + 1] = u
  return u
 end

 CreateUnitByName = function(name, pos, _, _, _, team) return makeUnit(name, pos, team, false) end
 CreateUnitByNameAsync = function(name, pos, _, _, _, team, cb)
  local u = makeUnit(name, pos, team, false)
  if cb then cb(u) end
 end
 SpawnEntityFromTableSynchronous = function(cls, kv)
  local e = makeUnit(cls, kv and kv.origin or makeVec(0, 0, 128), DOTA_TEAM_NEUTRALS, false)
  props[#props + 1] = { cls = cls, model = kv and kv.model, ent = e }
  return e
 end
 FindUnitsInRadius = function(team, center, _, radius)
  local res = {}
  for _, u in ipairs(units) do
   if u:IsAlive() and u._team ~= team and u._team ~= DOTA_TEAM_NEUTRALS and dist2D(u._pos, center) <= radius then
    res[#res + 1] = u
   end
  end
  return res
 end
 FindUnitsInLine = function(team, p1, p2, _, width)
  local d = p2 - p1
  local len = d:Length2D()
  local dir = len > 0.001 and d:Normalized() or makeVec(1, 0, 0)
  local side = makeVec(-dir.y, dir.x, 0)
  local res = {}
  for _, u in ipairs(units) do
   if u:IsAlive() and u._team ~= team and u._team ~= DOTA_TEAM_NEUTRALS then
    local rel = u._pos - p1
    local along = rel:Dot(dir)
    local lat = math.abs(rel:Dot(side))
    if along >= -width and along <= len + width and lat <= width then
     res[#res + 1] = u
    end
   end
  end
  return res
 end

 GameRules = {
  GetGameTime = function() return clock end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, key, fn, delay)
     if fn == nil then thinks[key] = nil
     else thinks[key] = { fn = fn, nextAt = clock + (delay or 0) } end
    end,
   }
  end,
 }

 local function stepThinks()
  local ran = {}
  for k, th in pairs(thinks) do
   if th and th.nextAt <= clock + 1e-6 then ran[#ran + 1] = k end
  end
  table.sort(ran)
  for _, k in ipairs(ran) do
   local th = thinks[k]
   if th and th.nextAt <= clock + 1e-6 then
    local ok, ret = pcall(th.fn)
    if not ok then error("think error (" .. k .. "): " .. tostring(ret)) end
    if type(ret) == "number" then th.nextAt = clock + ret
    else thinks[k] = nil end
   end
  end
 end

 local function advance(dt, step)
  step = step or 0.015
  local target = clock + dt
  while clock < target - 1e-6 do
   clock = math.min(target, clock + step)
   stepThinks()
   -- Pump active motion controllers if present on units.
   for _, u in ipairs(units) do
    for _, m in pairs(u._mods) do
     if not m._null then
      if m.UpdateHorizontalMotion then m:UpdateHorizontalMotion(u, step) end
      if not m._null and m.UpdateVerticalMotion then m:UpdateVerticalMotion(u, step) end
     end
    end
   end
  end
 end

 return {
  getTime = function() return clock end,
  advance = advance,
  makeUnit = makeUnit,
  particles = particles,
  particleEvents = function() return particleEvents end,
  doubleDestroyed = function() return doubleDestroyed end,
  liveParticles = liveParticles,
  countFx = countFx,
  soundsPlayed = function() return soundsPlayed end,
  soundsStopped = function() return soundsStopped end,
  stopSoundOnCalls = function() return stopSoundOnCalls end,
  hasSound = hasSound,
  damages = function() return damages end,
  linked = linked,
  props = props,
  resetStats = resetStats,
  makeManager = function(heroMap)
   local Manager = require("winter.encounters.manager")
   local Arena = require("winter.arena")
   local Combat = require("winter.combat")
   local Run = require("winter.run")
   Arena.center = makeVec(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
   Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
   local mgr = Manager.new({ timeFn = function() return clock end, traceEnabled = false })
   mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = heroMap or {} })
   return mgr
  end,
 }
end

local function withEnv(opts, fn)
 local gSnap = snapshot(_G)
 local pSnap = snapshot(package.loaded)
 local ok, err = pcall(function()
  local env = installMockEnv(opts)
  fn(env)
 end)
 restore(_G, gSnap)
 restore(package.loaded, pSnap)
 if not ok then error(err, 0) end
end

-- 1. Strict Client-VM isolation check for modifier_wc_ogre_motion.lua and ogre_duo_modifiers.lua
check("Client-VM sandbox: modifier_wc_ogre_motion & ogre_duo_modifiers zero top-level require/globals", function()
 local function runInClientVM(relPath)
  local full = vscripts .. "/" .. relPath
  local chunk, lerr = loadfile(full)
  assert(chunk, "loadfile failed for " .. relPath .. ": " .. tostring(lerr))
  local env = {
   IsServer = function() return false end,
   IsClient = function() return true end,
   class = function(base) return base or {} end,
   require = function(m) error("Client-VM illegal require(" .. tostring(m) .. ") in " .. relPath) end,
   rawget = rawget,
   type = type,
   tonumber = tonumber,
   tostring = tostring,
   ipairs = ipairs,
   pairs = pairs,
   math = math,
   pcall = pcall,
   print = print,
   Vector = function(x, y, z) return makeVec(x, y, z) end,
  }
  env._G = env
  setfenv(chunk, env)
  local ret = chunk()
  return env, ret
 end

 local mEnv = runInClientVM("winter/bosses/modifier_wc_ogre_motion.lua")
 assert(mEnv.modifier_wc_ogre_leap_motion and mEnv.modifier_wc_ogre_push_motion, "Missing motion modifier classes")
 local oEnv = runInClientVM("winter/bosses/ogre_duo_modifiers.lua")
 assert(oEnv.modifier_wc_ogre_frost_shield:GetModifierPhysicalArmorBonus() == 12, "Client-VM shield armor fallback mismatch")
 assert(oEnv.modifier_wc_ogre_frost_shield:GetStatusEffectName():find("status_effect_frost_armor.vpcf", 1, true), "Client-VM status effect fallback mismatch")
 assert(oEnv.modifier_wc_ogre_frost_slow:GetModifierMoveSpeedBonus_Percentage() == -25, "Client-VM MS slow fallback mismatch")
 assert(oEnv.modifier_wc_ogre_frost_slow:GetModifierAttackSpeedBonus_Constant() == -25, "Client-VM AS slow fallback mismatch")
end)

-- 2. Audio, precache & StopSoundOn paired with StopSound
check("Precache creeps soundfile + leap/rock sounds + paired StopSoundOn/StopSound", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  local precached = { soundfile = {}, particle = {} }
  PrecacheResource = function(kind, path)
   if precached[kind] then precached[kind][path] = true end
  end
  OgreDuo.precache({})
  assert(precached.soundfile["soundevents/game_sounds_creeps.vsndevts"], "Missing game_sounds_creeps.vsndevts precache")
  assert(precached.particle[C.assets.shieldShardFx], "Missing shieldShardFx precache")

  OgreDuo.init()
  assert(env.linked.modifier_wc_ogre_leap_motion and env.linked.modifier_wc_ogre_leap_motion.motion == LUA_MODIFIER_MOTION_BOTH, "leap motion not linked as MOTION_BOTH")
  assert(env.linked.modifier_wc_ogre_push_motion and env.linked.modifier_wc_ogre_push_motion.motion == LUA_MODIFIER_MOTION_BOTH, "push motion not linked as MOTION_BOTH")

  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 0, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local bruteBoss = mgr.bosses:getBoss("ogre_brute")
  bruteBoss.entity:SetHealth(700)
  local w = mgr:getWorldSnapshot(true)

  assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, w) == true)
  env.advance(C.mage.supportWindup + 0.35)
  assert(env.hasSound(env.soundsPlayed(), C.assets.healLoopSound), "Heal loop sound not started")
  mgr:interruptBossAttack("ogre_frostmage", "brute_friendly_hit")
  assert(env.hasSound(env.soundsStopped(), C.assets.healLoopSound), "StopSound not called for heal loop")
  local foundStopOn = false
  for _, c in ipairs(env.stopSoundOnCalls()) do
   if c.snd == C.assets.healLoopSound then foundStopOn = true end
  end
  assert(foundStopOn, "StopSoundOn not called for heal loop")

  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = hero:GetAbsOrigin() }, w) == true)
  env.advance(C.brute.leapWindup + 0.1)
  assert(env.hasSound(env.soundsPlayed(), C.assets.leapTakeoffSound), "Missing leap takeoff sound")
  env.advance(C.brute.leapDuration + 0.2)
  assert(env.hasSound(env.soundsPlayed(), C.assets.rockLaunchSound), "Missing rock launch sound")
  mgr:abort("cleanup")
  assert(env.liveParticles() == 0 and #env.doubleDestroyed() == 0, "Leaked/double-destroyed FX after leap+heal test")
 end)
end)

-- 3. Real LUA_MODIFIER_MOTION_BOTH for Brute Leap + rejection fallback + interrupt safety
check("Brute Leap real MOTION_BOTH arc, interrupt, and rejection fallback", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  local startX = brute:GetAbsOrigin().x
  local peakZ = 128
  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = makeVec(450, 120, 128) }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.leapWindup + 0.05)
  assert(brute:HasModifier("modifier_wc_ogre_leap_motion"), "Brute must use modifier_wc_ogre_leap_motion")
  local mod = brute:FindModifierByName("modifier_wc_ogre_leap_motion")
  assert(mod._hActive and mod._vActive, "Both H and V motion controllers must be active")
  for _ = 1, 20 do
   env.advance(0.05)
   peakZ = math.max(peakZ, brute:GetAbsOrigin().z)
  end
  assert(peakZ > 350, "Expected parabolic Z peak > 350, got " .. tostring(peakZ))
  env.advance(0.6)
  assert(not brute:HasModifier("modifier_wc_ogre_leap_motion"), "Leap modifier must destroy on landing")
  assert(brute:GetAbsOrigin().x > startX + 300, "Brute must land near target destination")
  assert((brute._cleared or 0) == 1, "Expected FindClearSpaceForUnit exactly once from motion controller, got " .. tostring(brute._cleared))
  mgr:abort("done")
 end)

 -- Interrupt test: OnHorizontalMotionInterrupted skips landing impact & clear space AND clears activeAttack/action_lock
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local bruteBoss = mgr.bosses:getBoss("ogre_brute")
  local brute = bruteBoss.entity
  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = makeVec(450, 120, 128) }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.leapWindup + 0.1)
  local mod = assert(brute:FindModifierByName("modifier_wc_ogre_leap_motion"))
  assert(bruteBoss.activeAttack ~= nil and brute:HasModifier("modifier_wc_ogre_action_lock"))
  env.resetStats()
  mod:OnHorizontalMotionInterrupted()
  assert(not brute:HasModifier("modifier_wc_ogre_leap_motion"), "Interrupted leap must remove modifier")
  assert(bruteBoss.activeAttack == nil, "Interrupted leap must clear boss.activeAttack (never strand Brute!)")
  assert(not brute.wcBusy and not brute:HasModifier("modifier_wc_ogre_action_lock"), "Interrupted leap must clear action_lock and wcBusy")
  assert((brute._cleared or 0) == 0, "Interrupted leap must skip FindClearSpaceForUnit")
  assert(#env.damages() == 0, "Interrupted leap must NOT deal landing damage")
  local nonShieldLive = 0
  for _, p in pairs(env.particles) do
   if not p.destroyed and not p.released and not p.path:find("ogre_magi_frost_armor.vpcf", 1, true) then
    nonShieldLive = nonShieldLive + 1
   end
  end
  assert(nonShieldLive == 0, "Interrupted leap leaked non-shield particles: " .. nonShieldLive)
  mgr:abort("done")
  assert(env.liveParticles() == 0, "Leaked particles after abort: " .. env.liveParticles())
 end)

 -- Rejection fallback test: mock rejects motion controllers -> safe timer arc lands cleanly
 withEnv({ realMotion = true, rejectMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = makeVec(450, 120, 128) }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.leapWindup + C.brute.leapDuration + 0.3)
  assert(brute:GetAbsOrigin().x > 200, "Fallback leap must still move Brute to landing zone")
  assert((brute._cleared or 0) > 0, "Fallback leap must land safely")
  mgr:abort("done")
 end)
end)

-- 4. Swept Frost Push timing sync, perimeter telegraph, real MOTION_BOTH knockback & GridNav clamp
check("Swept Frost Push hits progressively + real push MOTION_BOTH + GridNav wall stop", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  -- Mage spawns at (+340, +120). Place Hero A at 110u ahead (+450) and Hero B at 440u ahead (+780), Hero C behind (+240).
  local heroA = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local heroB = env.makeUnit("npc_dota_hero_axe", makeVec(780, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local heroRear = env.makeUnit("npc_dota_hero_lina", makeVec(240, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = heroA, [1] = heroB, [2] = heroRear })
  mgr:start("ogre_duo", 1, env.getTime())
  env.resetStats()
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = heroA }, mgr:getWorldSnapshot(true)) == true)
  assert(env.countFx("wisp_tether.vpcf") == 0, "Must never use wisp_tether telegraph")
  assert(env.countFx("ogre_bruiser_smash_telegraph_debris.vpcf") >= 9, "Expected perimeter+chevron debris telegraph")
  assert(env.countFx("ogre_bruiser_smash_telegraph_rocks.vpcf") >= 2, "Expected lane rocks telegraph")

  -- Just after release (~0.02s into wave, front ~22u): NOBODY hit yet!
  env.advance(C.mage.pushWindup + 0.02)
  assert(#env.damages() == 0, "Swept Frost Push must NOT hit targets instantaneously at release!")

  -- Advance to ~0.14s into wave (front ~154u): Hero A (110u) MUST be hit, Hero B (440u) MUST NOT!
  env.advance(0.12)
  local aHits, bHits, rHits = 0, 0, 0
  for _, d in ipairs(env.damages()) do
   if d.victim == heroA then aHits = aHits + 1 end
   if d.victim == heroB then bHits = bHits + 1 end
   if d.victim == heroRear then rHits = rHits + 1 end
  end
  assert(aHits == 1 and bHits == 0 and rHits == 0, string.format("Expected A=1,B=0,Rear=0 at ~154u, got %d,%d,%d", aHits, bHits, rHits))
  assert(heroA:HasModifier("modifier_wc_ogre_push_motion"), "Hero A must receive modifier_wc_ogre_push_motion")
  assert(heroA:HasModifier("modifier_wc_ogre_frost_slow"), "Hero A must receive frost slow")

  -- Complete wave + knockback
  env.advance(0.85)
  aHits, bHits, rHits = 0, 0, 0
  for _, d in ipairs(env.damages()) do
   if d.victim == heroA then aHits = aHits + 1 end
   if d.victim == heroB then bHits = bHits + 1 end
   if d.victim == heroRear then rHits = rHits + 1 end
  end
  assert(aHits == 1 and bHits == 1 and rHits == 0, string.format("Expected A=1,B=1,Rear=0 after wave, got %d,%d,%d", aHits, bHits, rHits))
  assert(heroA:GetAbsOrigin().x > 800, "Hero A should be knocked back ~400u, got x=" .. heroA:GetAbsOrigin().x)
  assert(heroB:GetAbsOrigin().x > 1130, "Hero B should be knocked back ~400u, got x=" .. heroB:GetAbsOrigin().x)
  assert(env.hasSound(env.soundsPlayed(), C.assets.pushHitSound), "Push landing/hit sound missing")
  mgr:abort("done")
  assert(env.liveParticles() == 0 and #env.doubleDestroyed() == 0, "Frost push leaked particles")
 end)

 -- Wall clamp test
 withEnv({
  realMotion = true,
  blockedFn = function(p) return p.x > 600 end,
 }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.pushWindup + 1.0)
  assert(hero:GetAbsOrigin().x <= 600.5, "GridNav wall must clamp knockback <= 600, got " .. hero:GetAbsOrigin().x)
  mgr:abort("done")
 end)
end)

-- 5. Progressive Growing Fissures (no full-920u on step 0), unified damage types, IsDebuffImmune, onInterrupt & pause-abort safety
check("Growing Fissures progressive segments + unified damage types + IsDebuffImmune + onInterrupt", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(-340 + 140, 120, 128), DOTA_TEAM_GOODGUYS, true)
  hero._debuffImmune = true
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local bruteBoss = mgr.bosses:getBoss("ogre_brute")
  local mageBoss = mgr.bosses:getBoss("ogre_frostmage")
  for _, pid in ipairs({ "smash", "leap_rocks", "four_fissures" }) do
   assert(type(bruteBoss.patterns[pid].onInterrupt) == "function", "Missing onInterrupt on brute/" .. pid)
  end
  for _, pid in ipairs({ "heal_beam", "frost_push", "frost_shield" }) do
   assert(type(mageBoss.patterns[pid].onInterrupt) == "function", "Missing onInterrupt on mage/" .. pid)
  end

  -- Smash uses IsDebuffImmune (never deprecated IsMagicImmune) and physical friendly fire
  mageBoss.entity:SetAbsOrigin(makeVec(-250, 120, 128))
  assert(mgr.bosses:executeAttack("ogre_brute", "smash", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.smashWindup + 0.05)
  assert(not hero._magicImmuneCalled, "smash must use IsDebuffImmune instead of deprecated IsMagicImmune")
  assert(not hero:HasModifier("modifier_stunned"), "debuff-immune hero must not be stunned by smash")
  local sawPhysFriendly = false
  for _, d in ipairs(env.damages()) do
   if d.victim == mageBoss.entity and d.damage_type == DAMAGE_TYPE_PHYSICAL then sawPhysFriendly = true end
  end
  assert(sawPhysFriendly, "smash friendly fire must be DAMAGE_TYPE_PHYSICAL")

  -- Four Fissures: step 0 creates short 115u segment ONLY (no full-920u instant fissure!), grows monotonically
  env.resetStats()
  mageBoss.entity:SetAbsOrigin(makeVec(-110, 120, 128))
  mgr:interruptBossAttack("ogre_brute", "reset_for_fissure")
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.fissureWindup + 0.02)
  local sawShortSeg, sawFullPremature = false, false
  for _, ev in ipairs(env.particleEvents()) do
   if ev.kind == "create" and ev.path:find("earthshaker_fissure.vpcf", 1, true) then
    local cp0, cp1 = ev.cp[0], ev.cp[1]
    if cp0 and cp1 then
     local segLen = dist2D(cp0, cp1)
     if segLen > C.brute.fissureStepLength * 2 then sawFullPremature = true
     elseif segLen > 50 then sawShortSeg = true end
    end
   end
  end
  assert(sawShortSeg and not sawFullPremature, "Fissure must grow per-segment without premature full-920u VFX on step 0")
  local sawMagFriendly = false
  for _, d in ipairs(env.damages()) do
   if d.victim == mageBoss.entity and d.damage_type == DAMAGE_TYPE_MAGICAL then sawMagFriendly = true end
  end
  assert(sawMagFriendly, "fissure friendly fire must match hero DAMAGE_TYPE_MAGICAL")

  -- Verify grownSegments increases step-by-step
  local firstObj
  for _, o in pairs(mgr.objects.objects or {}) do if o.kind == "ogre_fissure_wall" then firstObj = o end end
  assert(firstObj and firstObj.meta.grownSegments < C.brute.fissureSegments, "Fissure must still be growing right after step 1")
  env.advance(C.brute.fissureStepTime * C.brute.fissureSegments + 0.1)
  assert(firstObj.meta.grownSegments == C.brute.fissureSegments, "Fissure must finish growing all segments")

  -- Verify fissureHit is one-shot popped (released immediately, never left live!)
  for _, p in pairs(env.particles) do
   if p.path:find("primal_beast_pulverize_hit.vpcf", 1, true) then
    assert(p.released, "fissureHit must be released immediately as one-shot popParticle")
   end
  end

  mgr:abort("done")
  assert(env.liveParticles() == 0 and #env.doubleDestroyed() == 0, "Fissures leaked FX on abort")
 end)

 -- Verify execute mismatch during fissurePause cleans up without hanging boss!
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local bruteBoss = mgr.bosses:getBoss("ogre_brute")
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.fissureWindup + 0.1)
  -- Simulate external attack overwrite during fissurePause
  bruteBoss.activeAttack = { id = "other_attack" }
  env.advance(C.brute.fissurePause + C.brute.fissureWindup + 0.2)
  assert(bruteBoss.meta.cancelFissures == nil, "Stale cancelFissures must be cleared after mismatch")
  assert(not bruteBoss.entity.wcBusy, "wcBusy must be cleared after mismatch")
  mgr:abort("done")
 end)
end)

-- 6. Frost Shield non-pingpong pressure logic, shard transfer cue, attacker impact FX/sound, Mage melee guards & ogre.cancel_active
check("Frost Shield pressure logic + shard FX + attacker FX + Mage melee + ogre.cancel_active", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  assert(C.mage.shieldInitialDelay >= C.mage.shieldCooldown, "shieldInitialDelay must prevent immediate 1.5s bounce")
  -- Equal HP, no pressure -> HOLD current holder (no ping-pong!)
  assert(OgreDuo.chooseShieldRecipient("ogre_brute", true, 85, true, 85, false, nil, C.mage, { ogre_brute = 0, ogre_frostmage = 0 }) == "ogre_brute")
  assert(OgreDuo.chooseShieldRecipient("ogre_frostmage", true, 85, true, 85, false, nil, C.mage, { ogre_brute = 100, ogre_frostmage = 100 }) == "ogre_frostmage")
  -- Heavy damage pressure on other boss -> SWITCH!
  assert(OgreDuo.chooseShieldRecipient("ogre_brute", true, 85, true, 85, false, nil, C.mage, { ogre_brute = 50, ogre_frostmage = 500 }) == "ogre_frostmage")

  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(420, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  local mage = mgr.bosses:getBoss("ogre_frostmage").entity

  -- Shield transfer spawns frost-shard orb and pops nova
  env.resetStats()
  OgreDuo.applySingleShield(mgr.active.ogreCtx, "ogre_frostmage")
  assert(env.countFx("lich_chain_frost.vpcf") == 1, "Shield transfer must launch frost-shard orb FX")
  assert(env.countFx("lich_frost_nova.vpcf") >= 1, "Shield transfer must pop frost nova FX")
  env.advance(0.45)

  -- Attacker hitting shielded ogre gets frost slow + impact FX + sound
  require("winter.bosses.ogre_duo_modifiers")
  env.resetStats()
  local shieldMod = setmetatable({ _parent = mage }, { __index = modifier_wc_ogre_frost_shield })
  function shieldMod:GetParent() return self._parent end
  shieldMod:OnAttackLanded({ target = mage, attacker = hero })
  assert(hero:HasModifier("modifier_wc_ogre_frost_slow"), "Attacker must receive frost slow")
  assert(env.countFx("lich_frost_nova.vpcf") == 1, "Shield hit must pop frost impact FX")
  assert(env.hasSound(env.soundsPlayed(), C.assets.shieldHitSound), "Shield hit must emit frost impact sound")

  -- Mage melee respects hex & disarm and plays ACT_DOTA_ATTACK before PerformAttack
  mage._hexed = true
  mage._attacks = 0
  env.advance(0.6)
  assert(mage._attacks == 0, "Hexed Mage must not melee attack")
  mage._hexed = false
  mage._disarmed = true
  env.advance(0.6)
  assert(mage._attacks == 0, "Disarmed Mage must not melee attack")
  mage._disarmed = false
  mage._gestures = {}
  -- Order tick runs every 0.4s; swing lands 0.42s after ACT_DOTA_ATTACK gesture.
  local sawAtkGesture = false
  for _ = 1, 10 do
   env.advance(0.05)
   for _, g in ipairs(mage._gestures) do if g == ACT_DOTA_ATTACK then sawAtkGesture = true end end
   if sawAtkGesture then break end
  end
  assert(sawAtkGesture, "Mage melee must play ACT_DOTA_ATTACK before PerformAttack")
  assert(mage._attacks == 0, "Mage melee must NOT hit instantaneously on frame 0")
  env.advance(0.5)
  assert(mage._attacks >= 1, "Mage melee should land after attack animation point")

  -- ogre.cancel_active test tool registration & active cancellation
  local TT = require("winter.test_tools").new({
   team = { [0] = hero },
   encounters = mgr,
   arena = mgr.arena,
  })
  require("winter.hero_polish_test_tools").init(TT)
  local Mode = require("winter.mode_cfg")
  local prevMode = Mode.current
  Mode.current = "test"
  assert(TT.actions["ogre.cancel_active"] ~= nil, "Missing ogre.cancel_active action")
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  local okCancel, cancelMsg = TT:execute(0, "ogre.cancel_active", {})
  Mode.current = prevMode
  assert(okCancel == true and cancelMsg == "cancelled", "ogre.cancel_active failed: " .. tostring(cancelMsg))
  assert(mgr.bosses:getBoss("ogre_frostmage").activeAttack == nil, "cancel_active must clear activeAttack")
  assert(not mage.wcBusy, "cancel_active must clear mage.wcBusy")
  local nonShieldLive = 0
  for _, p in pairs(env.particles) do
   if not p.destroyed and not p.released and not p.path:find("ogre_magi_frost_armor.vpcf", 1, true) then
    nonShieldLive = nonShieldLive + 1
   end
  end
  assert(nonShieldLive == 0, "cancel_active must clear active telegraph particles, left " .. nonShieldLive)
  mgr:abort("done")
  assert(env.liveParticles() == 0, "Leaked particles after abort: " .. env.liveParticles())
 end)
end)

-- 7. S2 regressions: M6 blocked fissure, M7 single clear-space, M8 heal windup interrupt, Frost Push DebuffImmune & pushEdge removed
check("S2_M6_M7_M8_AND_OGRE_MINORS", function()
 -- S2-M6: Fissure segment on blocked GridNav cell deals 0 damage, 0 stun, 0 FindClearSpaceForUnit, 0 friendly hit
 withEnv({
  realMotion = true,
  blockedFn = function(p) return p.x > -260 end,
 }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  assert(C.assets.pushEdge == nil, "Unused C.assets.pushEdge must be removed")
  OgreDuo.init()
  local heroBlocked = env.makeUnit("npc_dota_hero_sven", makeVec(-200, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = heroBlocked })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  local mage = mgr.bosses:getBoss("ogre_frostmage").entity
  mage._disarmed = true
  mage:SetAbsOrigin(makeVec(-200, 120, 128))
  env.resetStats()
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = heroBlocked }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.fissureWindup + C.brute.fissureStepTime * C.brute.fissureSegments + 0.1)
  local fisHits, mageFisHits = 0, 0
  for _, d in ipairs(env.damages()) do
   if d.victim == heroBlocked and d.attacker == brute then fisHits = fisHits + 1 end
   if d.victim == mage and d.attacker == brute then mageFisHits = mageFisHits + 1 end
  end
  assert(fisHits == 0, "Blocked fissure segment dealt invisible hero damage! hits=" .. fisHits)
  assert(mageFisHits == 0, "Blocked fissure segment dealt invisible friendly damage! hits=" .. mageFisHits)
  assert(not heroBlocked:HasModifier("modifier_stunned"), "Blocked fissure segment stunned hero!")
  assert((heroBlocked._cleared or 0) == 0, "Blocked fissure segment called FindClearSpaceForUnit!")
  mgr:abort("s2_m6_done")
 end)

 -- S2-M8: Heal Beam windup creates ctx.healBeam (channeling=false) on frame 0 and interrupts during windup!
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  local mage = mgr.bosses:getBoss("ogre_frostmage").entity
  brute:SetHealth(700)
  mage:SetAbsOrigin(makeVec(-250, 120, 128))
  env.resetStats()
  assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  assert(mgr.active.ogreCtx.healBeam ~= nil and mgr.active.ogreCtx.healBeam.channeling == false,
   "ctx.healBeam must exist with channeling=false on frame 0 of windup")
  -- Trigger Brute friendly smash during 1.1s windup -> must interrupt Heal Beam before channel starts!
  mgr.events:emit("unit_damaged", { unit = mage, source = brute, amount = 50 })
  assert(mgr.active.ogreCtx.healBeam == nil, "Brute friendly hit during windup must interrupt Heal Beam")
  env.advance(C.mage.supportWindup + 0.5)
  assert(not env.hasSound(env.soundsPlayed(), C.assets.healLoopSound), "Interrupted windup must never start healLoopSound")
  assert(not mage:HasModifier("modifier_wc_ogre_channel"), "Interrupted windup must never apply channel modifier")
  mgr:abort("s2_m8_done")
 end)

 -- Minor: Frost Push respects IsDebuffImmune() (skips slow & knockback)
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local bkbHero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  bkbHero._debuffImmune = true
  local startX = bkbHero:GetAbsOrigin().x
  local mgr = env.makeManager({ [0] = bkbHero })
  mgr:start("ogre_duo", 1, env.getTime())
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = bkbHero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.pushWindup + 0.8)
  assert(not bkbHero:HasModifier("modifier_wc_ogre_frost_slow"), "Debuff-immune hero must not be slowed by Frost Push")
  assert(not bkbHero:HasModifier("modifier_wc_ogre_push_motion"), "Debuff-immune hero must not be knocked back by Frost Push")
  assert(math.abs(bkbHero:GetAbsOrigin().x - startX) < 1, "Debuff-immune hero must not move from Frost Push")
  mgr:abort("s2_push_bkb_done")
 end)
end)

-- 8. Owner Ruling #4 (Option A): selective interrupt on blocked CC without disabling Ogre bosses or spreading to other bosses
check("Option A (Ruling #4): selective interrupt on blocked CC (Ogre only, boss never disabled)", function()
 withEnv({ realMotion = true }, function(env)
  local BossImmunity = require("winter.boss_immunity")
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()

  local ents = {}
  local nextIdx = 100
  local function regEnt(u)
   if not u._optAIdx then
    nextIdx = nextIdx + 1
    u._optAIdx = nextIdx
    u.GetEntityIndex = function(s) return s._optAIdx end
    u.entindex = function(s) return s._optAIdx end
    u.FindAllModifiers = function(s)
     local list = {}
     for _, m in pairs(s._mods) do
      if not m._null then list[#list + 1] = m end
     end
     return list
    end
   end
   ents[u._optAIdx] = u
   return u
  end
  EntIndexToHScript = function(idx) return ents[idx] end

  local function castBlockedCC(target, caster, modName)
   regEnt(target)
   regEnt(caster)
   local allowed = BossImmunity.filterModifierGained({
    name_const = modName,
    entindex_parent_const = target._optAIdx,
    entindex_caster_const = caster._optAIdx,
    entindex_ability_const = -1,
   })
   return allowed
  end

  local function injectRawMod(target, caster, modName)
   local m = target:AddNewModifier(caster, nil, modName, { duration = 2.0 })
   m.GetName = function() return modName end
   m.GetCaster = function() return caster end
   return m
  end

  local hero = regEnt(env.makeUnit("npc_dota_hero_sven", makeVec(100, 120, 128), DOTA_TEAM_GOODGUYS, true))
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local bruteBoss = mgr.bosses:getBoss("ogre_brute")
  local mageBoss = mgr.bosses:getBoss("ogre_frostmage")
  local brute = regEnt(bruteBoss.entity)
  local mage = regEnt(mageBoss.entity)
  local ctx = mgr.active.ogreCtx
  local interrupts = {}
  mgr.events:on("boss_attack_interrupted", function(ev)
   interrupts[#interrupts + 1] = ev.data
  end)

  assert(type(brute.wcOnBlockedInterruptCC) == "function", "Brute must register wcOnBlockedInterruptCC")
  assert(type(mage.wcOnBlockedInterruptCC) == "function", "Frostmage must register wcOnBlockedInterruptCC")

  -- (1) Brute four_fissures: stun & hex return false (no modifier applied) AND interrupt four_fissures
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  -- (4) Root & disarm do NOT interrupt four_fissures (and still return false)
  for _, nonIntMod in ipairs({ "modifier_rooted", "modifier_rod_of_atos_debuff", "modifier_treant_overgrowth", "modifier_disarmed", "modifier_heavens_halberd_debuff" }) do
   assert(castBlockedCC(brute, hero, nonIntMod) == false, nonIntMod .. " must be blocked on Brute")
   assert(not brute:HasModifier(nonIntMod), nonIntMod .. " must not be applied to Brute")
   assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "four_fissures", nonIntMod .. " must NOT interrupt four_fissures")
  end
  -- (2) Silence does NOT interrupt Brute four_fissures (and still returns false)
  assert(castBlockedCC(brute, hero, "modifier_silence") == false, "Silence must be blocked on Brute")
  assert(not brute:HasModifier("modifier_silence"), "Silence must not be applied to Brute")
  assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "four_fissures", "Silence must NOT interrupt Brute four_fissures")

  env.resetStats()
  interrupts = {}
  assert(castBlockedCC(brute, hero, "modifier_stunned") == false, "Stun must return false on Brute")
  assert(not brute:HasModifier("modifier_stunned") and not brute:IsStunned(), "Brute must NOT receive stun modifier")
  assert(bruteBoss.activeAttack == nil, "Stun must interrupt Brute four_fissures")
  assert(bruteBoss.meta.cancelFissures == nil, "cancelFissures must be cleared after stun interrupt")
  assert(not brute.wcBusy and not brute:HasModifier("modifier_wc_ogre_action_lock"), "Brute lock must be cleared after stun interrupt")
  assert(#interrupts == 1 and interrupts[1].bossId == "ogre_brute" and interrupts[1].reason == "cc_stun", "Expected cc_stun interrupt event")
  assert(env.countFx("primal_beast_pulverize_hit.vpcf") == 1, "Expected interrupt feedback pop FX on Brute")
  assert(env.hasSound(env.soundsPlayed(), C.assets.rockImpactSound), "Expected interrupt feedback sound on Brute")

  -- Hex also interrupts four_fissures cleanly without applying hex
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  interrupts = {}
  assert(castBlockedCC(brute, hero, "modifier_sheepstick_debuff") == false, "Hex must return false on Brute")
  assert(not brute:HasModifier("modifier_sheepstick_debuff") and not brute:IsHexed(), "Brute must NOT receive hex modifier")
  assert(bruteBoss.activeAttack == nil, "Hex must interrupt Brute four_fissures")
  assert(#interrupts == 1 and interrupts[1].reason == "cc_hex", "Expected cc_hex interrupt event")

  -- Layer 2 sweepHostileCC safety net also interrupts four_fissures and strips bypassed stun
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  injectRawMod(brute, hero, "modifier_stunned")
  assert(BossImmunity.sweepHostileCC(brute) == 1, "sweepHostileCC must strip bypassed stun")
  assert(not brute:HasModifier("modifier_stunned") and bruteBoss.activeAttack == nil, "sweepHostileCC must interrupt four_fissures and remove stun")

  -- Verify aborted fissure windup timer does not resurrect or fail later
  env.advance(C.brute.fissureWindup + C.brute.fissurePause + 0.2)
  assert(bruteBoss.activeAttack == nil and not brute.wcBusy)

  -- (5) Brute smash & leap_rocks are NOT interrupted by stun/hex/silence
  assert(mgr.bosses:executeAttack("ogre_brute", "smash", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
   assert(castBlockedCC(brute, hero, ccMod) == false)
   assert(not brute:HasModifier(ccMod))
   assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "smash", ccMod .. " must NOT interrupt smash")
  end
  mgr:interruptBossAttack("ogre_brute", "test_reset")

  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = makeVec(450, 120, 128) }, mgr:getWorldSnapshot(true)) == true)
  for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
   assert(castBlockedCC(brute, hero, ccMod) == false)
   assert(not brute:HasModifier(ccMod))
   assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "leap_rocks", ccMod .. " must NOT interrupt leap_rocks")
  end
  mgr:interruptBossAttack("ogre_brute", "test_reset")

  -- (3) Frostmage heal_beam: stun, hex, silence interrupt BOTH windup (channeling=false) AND channel (channeling=true)
  brute:SetHealth(700)
  for _, ccCase in ipairs({
   { mod = "modifier_stunned", reason = "cc_stun" },
   { mod = "modifier_sheepstick_debuff", reason = "cc_hex" },
   { mod = "modifier_silence", reason = "cc_silence" },
  }) do
   -- Windup phase
   env.resetStats()
   interrupts = {}
   assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, mgr:getWorldSnapshot(true)) == true)
   assert(ctx.healBeam and ctx.healBeam.channeling == false, "heal_beam must start in windup")
   -- Root/disarm must NOT interrupt windup
   assert(castBlockedCC(mage, hero, "modifier_rooted") == false and ctx.healBeam ~= nil, "Root must NOT interrupt heal windup")
   assert(castBlockedCC(mage, hero, "modifier_disarmed") == false and ctx.healBeam ~= nil, "Disarm must NOT interrupt heal windup")
   assert(castBlockedCC(mage, hero, ccCase.mod) == false, ccCase.mod .. " must return false on Frostmage")
   assert(not mage:HasModifier(ccCase.mod), "Frostmage must NOT receive " .. ccCase.mod)
   assert(ctx.healBeam == nil and mageBoss.activeAttack == nil, ccCase.mod .. " must interrupt heal_beam windup")
   assert(mageBoss.window and mageBoss.window.kind == "heal_interrupted", ccCase.reason .. " must open heal_interrupted window")
   assert(#interrupts == 1 and interrupts[1].bossId == "ogre_frostmage" and interrupts[1].reason == ccCase.reason)
   assert(env.countFx("lich_frost_nova.vpcf") == 1, "Expected interrupt feedback frostNova FX on Frostmage")
   assert(env.hasSound(env.soundsPlayed(), C.assets.shieldHitSound), "Expected interrupt feedback sound on Frostmage")
   env.advance(C.mage.supportWindup + 0.3)
   assert(not env.hasSound(env.soundsPlayed(), C.assets.healLoopSound), "Interrupted windup must never start healLoopSound")

   -- Channel phase
   env.resetStats()
   interrupts = {}
   mageBoss.window = nil
   assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, mgr:getWorldSnapshot(true)) == true)
   env.advance(C.mage.supportWindup + 0.3)
   assert(ctx.healBeam and ctx.healBeam.channeling == true, "heal_beam must be actively channeling")
   assert(env.hasSound(env.soundsPlayed(), C.assets.healLoopSound), "healLoopSound must be active before interrupt")
   assert(castBlockedCC(mage, hero, "modifier_rooted") == false and ctx.healBeam ~= nil, "Root must NOT interrupt heal channel")
   assert(castBlockedCC(mage, hero, "modifier_disarmed") == false and ctx.healBeam ~= nil, "Disarm must NOT interrupt heal channel")
   assert(castBlockedCC(mage, hero, ccCase.mod) == false, ccCase.mod .. " must return false during channel")
   assert(not mage:HasModifier(ccCase.mod), "Frostmage must NOT receive " .. ccCase.mod .. " during channel")
   assert(ctx.healBeam == nil and mageBoss.activeAttack == nil, ccCase.mod .. " must interrupt active heal_beam channel")
   assert(not mage:HasModifier("modifier_wc_ogre_channel"), "modifier_wc_ogre_channel must be removed on interrupt")
   assert(env.hasSound(env.soundsStopped(), C.assets.healLoopSound), "StopSound must stop healLoopSound on " .. ccCase.reason)
   local foundStopOn = false
   for _, c in ipairs(env.stopSoundOnCalls()) do
    if c.snd == C.assets.healLoopSound then foundStopOn = true end
   end
   assert(foundStopOn, "StopSoundOn must stop healLoopSound on " .. ccCase.reason)
   assert(mageBoss.window and mageBoss.window.kind == "heal_interrupted")
   assert(#interrupts == 1 and interrupts[1].reason == ccCase.reason)
  end

  -- Regression: gust knockback component must NOT false-positive as silence interrupt
  assert(BossImmunity.classifyInterruptCC("modifier_drowranger_wave_of_silence_knockback") == nil, "Gust knockback must NOT classify as silence")
  assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.supportWindup + 0.25)
  assert(ctx.healBeam and ctx.healBeam.channeling == true)
  assert(castBlockedCC(mage, hero, "modifier_drowranger_wave_of_silence_knockback") == false, "Gust knockback must still be blocked on boss")
  assert(ctx.healBeam ~= nil and mageBoss.activeAttack and mageBoss.activeAttack.id == "heal_beam", "Gust knockback must NOT interrupt heal_beam")
  mgr:interruptBossAttack("ogre_frostmage", "test_reset")

  -- Regression: interrupting four_fissures on Slam 2 and immediately starting leap_rocks
  -- must NOT allow the stale Slam 2 windup timer to clear brute.wcBusy or fade gestures.
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.fissureWindup + C.brute.fissurePause + 0.15) -- now in Slam 2 windup
  assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "four_fissures", "Expected Brute in Slam 2 windup")
  assert(castBlockedCC(brute, hero, "modifier_stunned") == false)
  assert(bruteBoss.activeAttack == nil, "Slam 2 must be interrupted by stun")
  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = hero:GetAbsOrigin() }, mgr:getWorldSnapshot(true)) == true)
  assert(brute.wcBusy == true and bruteBoss.activeAttack and bruteBoss.activeAttack.id == "leap_rocks", "Immediate leap_rocks must be active")
  env.advance(C.brute.fissureWindup + 0.05)
  assert(bruteBoss.activeAttack and bruteBoss.activeAttack.id == "leap_rocks", "Stale fissure timer must NOT cancel leap_rocks")
  assert(brute.wcBusy == true, "Stale fissure timer must NOT clear brute.wcBusy during leap_rocks")
  mgr:interruptBossAttack("ogre_brute", "test_reset")

  -- (5) Frostmage frost_push & frost_shield are NOT interrupted by stun/hex/silence
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
   assert(castBlockedCC(mage, hero, ccMod) == false)
   assert(not mage:HasModifier(ccMod))
   assert(mageBoss.activeAttack and mageBoss.activeAttack.id == "frost_push", ccMod .. " must NOT interrupt frost_push")
  end
  mgr:interruptBossAttack("ogre_frostmage", "test_reset")

  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_shield", { targetBoss = "ogre_frostmage", force = true }, mgr:getWorldSnapshot(true)) == true)
  for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
   assert(castBlockedCC(mage, hero, ccMod) == false)
   assert(not mage:HasModifier(ccMod))
   assert(mageBoss.activeAttack and mageBoss.activeAttack.id == "frost_shield", ccMod .. " must NOT interrupt frost_shield")
  end
  mgr:interruptBossAttack("ogre_frostmage", "test_reset")

  -- Recovery state must NOT be interrupted either
  bruteBoss.activeAttack = { id = "four_fissures", recovering = true }
  bruteBoss.meta.cancelFissures = function() error("recovery must never invoke cancelFissures") end
  assert(castBlockedCC(brute, hero, "modifier_stunned") == false)
  assert(bruteBoss.activeAttack ~= nil and bruteBoss.activeAttack.recovering == true)
  bruteBoss.activeAttack = nil
  bruteBoss.meta.cancelFissures = nil

  -- (6) ALL other raid bosses return false and have ZERO interrupt hooks
  for _, otherName in ipairs({
   "npc_winter_elder_titan_boss",
   "npc_winter_treant_boss",
   "npc_winter_aa_boss",
   "npc_winter_jakiro_boss",
   "npc_winter_enigma_boss",
   "npc_winter_razor_boss",
  }) do
   local ob = regEnt(env.makeUnit(otherName, makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false))
   assert(ob.wcOnBlockedInterruptCC == nil, otherName .. " must NOT have wcOnBlockedInterruptCC")
   for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
    assert(castBlockedCC(ob, hero, ccMod) == false, ccMod .. " must be blocked on " .. otherName)
    assert(not ob:HasModifier(ccMod))
   end
  end

  -- Cleanup must explicitly clear wcOnBlockedInterruptCC on both ogres
  mgr:abort("option_a_done")
  assert(brute.wcOnBlockedInterruptCC == nil, "onCleanup must clear brute.wcOnBlockedInterruptCC")
  assert(mage.wcOnBlockedInterruptCC == nil, "onCleanup must clear mage.wcOnBlockedInterruptCC")
  assert(env.liveParticles() == 0 and #env.doubleDestroyed() == 0, "Leaked/double-destroyed particles after Option A test")
 end)
end)

-- 9. Patch-7052 authenticity: Frostmage ACT_DOTA_CAST_ABILITY_1, calibrated playback rates & real soundevents
check("Patch-7052 Ogre Duo gestures, playback rates, and soundevent names", function()
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  assert(C.assets.shieldSound == "n_creep_OgreMagi.FrostArmor", "shieldSound must be n_creep_OgreMagi.FrostArmor")
  assert(C.assets.pushSound == "Ability.FrostNova", "pushSound must be Ability.FrostNova")

  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local brute = mgr.bosses:getBoss("ogre_brute").entity
  local mage = mgr.bosses:getBoss("ogre_frostmage").entity
  brute:SetHealth(700)
  local w = mgr:getWorldSnapshot(true)

  local function assertNear(got, expected, label)
   assert(got and math.abs(got - expected) < 1e-3, string.format("%s: expected %.4f, got %s", label, expected, tostring(got)))
  end

  -- Frostmage heal_beam: ACT_DOTA_CAST_ABILITY_1 (1.1s / 1.1s = 1.0), never ACT_DOTA_CAST_ABILITY_2
  mage._gestures = {}
  mage._gestureRates = {}
  mage._fadedGestures = {}
  assert(mgr.bosses:executeAttack("ogre_frostmage", "heal_beam", { target = hero }, w) == true)
  assert(#mage._gestureRates == 1, "Expected 1 prepare gesture on mage heal_beam")
  assert(mage._gestureRates[1].gesture == ACT_DOTA_CAST_ABILITY_1, "Mage heal_beam must use ACT_DOTA_CAST_ABILITY_1")
  assertNear(mage._gestureRates[1].rate, math.max(0.5, math.min(2.0, 1.1 / C.mage.supportWindup)), "mage heal_beam rate")
  env.advance(C.mage.supportWindup + 2.0)
  for _, g in ipairs(mage._gestures) do
   assert(g ~= ACT_DOTA_CAST_ABILITY_2, "Mage must never play missing ACT_DOTA_CAST_ABILITY_2")
  end
  mgr:interruptBossAttack("ogre_frostmage", "test_done")
  for _, g in ipairs(mage._fadedGestures) do
   assert(g ~= ACT_DOTA_CAST_ABILITY_2, "Mage must never fade missing ACT_DOTA_CAST_ABILITY_2")
  end

  -- Frostmage frost_shield: ACT_DOTA_CAST_ABILITY_1 + real sound n_creep_OgreMagi.FrostArmor
  mage._gestures = {}
  mage._gestureRates = {}
  mage._fadedGestures = {}
  env.resetStats()
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_shield", { targetBoss = "ogre_frostmage", force = true }, w) == true)
  assert(mage._gestureRates[1].gesture == ACT_DOTA_CAST_ABILITY_1, "Mage frost_shield must use ACT_DOTA_CAST_ABILITY_1")
  assertNear(mage._gestureRates[1].rate, math.max(0.5, math.min(2.0, 1.1 / C.mage.supportWindup)), "mage frost_shield rate")
  env.advance(C.mage.supportWindup + 0.1)
  assert(env.hasSound(env.soundsPlayed(), "n_creep_OgreMagi.FrostArmor"), "Expected n_creep_OgreMagi.FrostArmor on shield cast")
  mgr:interruptBossAttack("ogre_frostmage", "test_done")

  -- Frostmage frost_push: ACT_DOTA_CAST_ABILITY_1 + real sound Ability.FrostNova
  mage._gestureRates = {}
  env.resetStats()
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, w) == true)
  assert(mage._gestureRates[1].gesture == ACT_DOTA_CAST_ABILITY_1, "Mage frost_push must use ACT_DOTA_CAST_ABILITY_1")
  assertNear(mage._gestureRates[1].rate, math.max(0.5, math.min(2.0, 1.1 / C.mage.pushWindup)), "mage frost_push rate")
  env.advance(C.mage.pushWindup + 0.05)
  assert(env.hasSound(env.soundsPlayed(), "Ability.FrostNova"), "Expected Ability.FrostNova on push cast")
  mgr:interruptBossAttack("ogre_frostmage", "test_done")

  -- Brute leap_rocks: ACT_DOTA_CAST_ABILITY_1 (2.4s / 1.35s)
  brute._gestureRates = {}
  assert(mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = hero:GetAbsOrigin() }, w) == true)
  assert(brute._gestureRates[1].gesture == ACT_DOTA_CAST_ABILITY_1, "Brute leap_rocks must keep ACT_DOTA_CAST_ABILITY_1")
  assertNear(brute._gestureRates[1].rate, math.max(0.5, math.min(2.0, 2.4 / C.brute.leapWindup)), "brute leap_rocks rate")
  mgr:interruptBossAttack("ogre_brute", "test_done")

  -- Brute four_fissures: ACT_DOTA_CAST_ABILITY_1 (2.4s / 1.25s = 1.92)
  brute._gestureRates = {}
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, w) == true)
  assert(brute._gestureRates[1].gesture == ACT_DOTA_CAST_ABILITY_1, "Brute four_fissures must keep ACT_DOTA_CAST_ABILITY_1")
  assertNear(brute._gestureRates[1].rate, math.max(0.5, math.min(2.0, 2.4 / C.brute.fissureWindup)), "brute four_fissures rate")
  mgr:interruptBossAttack("ogre_brute", "test_done")

  -- Brute smash: ACT_DOTA_ATTACK (0.7667s / 1.25s)
  brute._gestureRates = {}
  assert(mgr.bosses:executeAttack("ogre_brute", "smash", { target = hero }, w) == true)
  assert(brute._gestureRates[1].gesture == ACT_DOTA_ATTACK, "Brute smash must keep ACT_DOTA_ATTACK")
  assertNear(brute._gestureRates[1].rate, math.max(0.5, math.min(2.0, 0.7667 / C.brute.smashWindup)), "brute smash rate")

  mgr:abort("patch_7052_ogre_done")
 end)
end)

-- 10. Dec 28 Design Delta §3.1: shared shield removal, Brute enrage + 2 post-impact rocks,
--     ice projectile (dodge/hero Frostbite/Brute pulse), Push->Brute, Solo Mage 2.5s pulse,
--     Brute smash friendly stun on Mage, and <5% HP auto Cold Embrace (physical-only block).
check("Dec 28 Delta §3.1: shield death rule, enrage rocks, ice proj, push->brute, solo pulse, friendly stun, Cold Embrace", function()
 -- 10a. Frostmage death removes shield, enables Brute enrage + 2 post-impact smash rocks (0 during windup)
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  require("winter.bosses.ogre_duo_modifiers")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(-240, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local ctx = mgr.active.ogreCtx
  local brute = ctx.brute
  local mage = ctx.mage
  assert(brute:HasModifier("modifier_wc_ogre_frost_shield") and ctx.shieldHolder == "ogre_brute")

  -- Brute smash friendly stun on Frostmage when inside AoE radius
  mage:SetAbsOrigin(makeVec(-250, 120, 128))
  assert(mgr.bosses:executeAttack("ogre_brute", "smash", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.smashWindup + 0.05)
  assert(mage:HasModifier("modifier_wc_ogre_duo_stun"), "Brute basic AoE smash must briefly stun Frostmage inside radius")
  mage:RemoveModifierByName("modifier_wc_ogre_duo_stun")
  env.advance(C.encounter.recovery + 1.1)

  -- Kill Frostmage: shield removed immediately + permanent Brute enrage + cannot re-apply shield
  mage:ForceKill()
  mgr.events:emit("boss_died", { bossId = "ogre_frostmage" })
  assert(not brute:HasModifier("modifier_wc_ogre_frost_shield") and ctx.shieldHolder == nil, "Brute shield must be removed immediately when Frostmage dies")
  assert(OgreDuo.applySingleShield(ctx, "ogre_brute") == false, "Shared shield must NEVER re-apply after Frostmage dies")
  assert(brute:HasModifier("modifier_wc_ogre_enrage"), "Brute must gain permanent enrage on Frostmage death")
  assert(modifier_wc_ogre_enrage:GetModifierAttackSpeedBonus_Constant() == C.brute.enrageAttackSpeed)

  -- Enraged smash: 0 rocks during windup, 2 separate rocks AFTER impact!
  env.resetStats()
  local rocksBefore = 0
  for _, hz in pairs(mgr.objects.hazards or {}) do if hz.kind == "ogre_rock" then rocksBefore = rocksBefore + 1 end end
  assert(mgr.bosses:executeAttack("ogre_brute", "smash", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.brute.smashWindup * 0.5)
  local rocksMid = 0
  for _, hz in pairs(mgr.objects.hazards or {}) do if hz.kind == "ogre_rock" then rocksMid = rocksMid + 1 end end
  assert(rocksMid == rocksBefore, "Enraged smash must NOT spawn rocks during windup")
  env.advance(C.brute.smashWindup * 0.5 + 0.05)
  local smashRocks = {}
  for _, hz in pairs(mgr.objects.hazards or {}) do if hz.kind == "ogre_rock" then smashRocks[#smashRocks + 1] = hz end end
  assert(#smashRocks == 2, "Enraged smash must launch 2 rocks after impact, got " .. tostring(#smashRocks))
  assert(dist2D(smashRocks[1].pos, smashRocks[2].pos) > 50, "2 enraged smash rocks must have separate landing points")
  mgr:abort("dec28_enrage_done")
 end)

 -- 10b. Brute death removes shield from Mage + starts autonomous 2.5s solo Frostbite pulse
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(450, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local ctx = mgr.active.ogreCtx
  OgreDuo.applySingleShield(ctx, "ogre_frostmage")
  assert(ctx.mage:HasModifier("modifier_wc_ogre_frost_shield"))
  ctx.brute:ForceKill()
  mgr.events:emit("boss_died", { bossId = "ogre_brute" })
  assert(not ctx.mage:HasModifier("modifier_wc_ogre_frost_shield") and ctx.shieldHolder == nil, "Frostmage shield must be removed immediately when Brute dies")
  assert(ctx.mageSolo == true)
  env.advance(C.mage.soloPulseInterval + 0.1)
  assert(hero:HasModifier("modifier_wc_ogre_frostbite"), "Solo Frostmage must trigger autonomous 2.5s Frostbite pulse")
  mgr:abort("dec28_solo_mage_done")
 end)

 -- 10c. Ice projectile: dodgeable, hero Frostbite 2.0s, and Brute hit triggers Frostbite pulse around Brute
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(-100, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local ctx = mgr.active.ogreCtx
  ctx.brute:SetAbsOrigin(makeVec(-340, 120, 128))
  ctx.mage:SetAbsOrigin(makeVec(340, 120, 128))
  -- Dodge test
  assert(mgr.bosses:executeAttack("ogre_frostmage", "ice_projectile", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.iceProjWindup + 0.05)
  hero:SetAbsOrigin(makeVec(-100, 420, 128)) -- sidestep off y=120
  env.advance(C.mage.iceProjTravelTime + 0.1)
  assert(not hero:HasModifier("modifier_wc_ogre_frostbite"), "Sidestepping hero must dodge slow linear ice projectile")

  -- Direct hero hit
  env.advance(C.encounter.recovery + 1.1)
  hero:SetAbsOrigin(makeVec(140, 120, 128)) -- 200u in front of Mage at (340,120)
  ctx.mage:SetAbsOrigin(makeVec(340, 120, 128))
  assert(mgr.bosses:executeAttack("ogre_frostmage", "ice_projectile", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.iceProjWindup + 0.65)
  assert(hero:HasModifier("modifier_wc_ogre_frostbite"), "Ice projectile must apply Frostbite on hero hit")

  -- Brute hit triggers Frostbite pulse around Brute (affecting nearby hero, NOT rooting Brute)
  hero:RemoveModifierByName("modifier_wc_ogre_frostbite")
  env.advance(C.encounter.recovery + 2.5)
  ctx.brute:SetAbsOrigin(makeVec(0, 120, 128))
  ctx.mage:SetAbsOrigin(makeVec(340, 120, 128))
  hero:SetAbsOrigin(makeVec(-150, 320, 128)) -- outside linear lane, within 380u pulse radius of Brute at (0,120)
  assert(mgr.bosses:executeAttack("ogre_frostmage", "ice_projectile", { target = ctx.brute }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.iceProjWindup + 1.0)
  assert(hero:HasModifier("modifier_wc_ogre_frostbite"), "Ice projectile hitting Brute must trigger Frostbite pulse onto nearby heroes")
  assert(not ctx.brute:HasModifier("modifier_wc_ogre_frostbite"), "Brute must NOT be rooted by his own Frostbite synergy pulse")
  mgr:abort("dec28_ice_proj_done")
 end)

 -- 10d. Frost Push pushes Brute (intentional friendly boss-duo synergy)
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local ctx = mgr.active.ogreCtx
  ctx.mage:SetAbsOrigin(makeVec(340, 120, 128))
  ctx.brute:SetAbsOrigin(makeVec(140, 120, 128))
  local bruteStartX = ctx.brute:GetAbsOrigin().x
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, mgr:getWorldSnapshot(true)) == true)
  env.advance(C.mage.pushWindup + 0.8)
  assert(ctx.brute:GetAbsOrigin().x < bruteStartX - 200, "Frost Push must knock back Brute along wave direction, got x=" .. tostring(ctx.brute:GetAbsOrigin().x))
  mgr:abort("dec28_push_brute_done")
 end)

 -- 10e. Auto Cold Embrace at <5% HP: 3.0s, 25% max HP heal, physical-only block, no loop, re-arms above 10%
 withEnv({ realMotion = true }, function(env)
  local OgreDuo = require("winter.bosses.ogre_duo")
  local C = require("winter.bosses.ogre_duo_cfg")
  require("winter.bosses.ogre_duo_modifiers")
  OgreDuo.init()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 120, 128), DOTA_TEAM_GOODGUYS, true)
  local mgr = env.makeManager({ [0] = hero })
  mgr:start("ogre_duo", 1, env.getTime())
  local ctx = mgr.active.ogreCtx
  local brute = ctx.brute
  local emEvents = 0
  mgr.events:on("ogre_cold_embrace", function() emEvents = emEvents + 1 end)

  -- Above 5% -> does NOT trigger
  brute:SetHealth(brute:GetMaxHealth() * 0.08)
  mgr.events:emit("unit_damaged", { unit = brute, source = hero, amount = 50 })
  assert(not brute:HasModifier("modifier_wc_ogre_cold_embrace") and emEvents == 0)

  -- Below 5% -> triggers Cold Embrace (3.0s, physical-only immunity, 25% max HP heal)
  brute:SetHealth(brute:GetMaxHealth() * 0.04) -- 80 / 2000
  mgr.events:emit("unit_damaged", { unit = brute, source = hero, amount = 50 })
  local mod = assert(brute:FindModifierByName("modifier_wc_ogre_cold_embrace"), "Shielded Brute <5% HP must auto-cast Cold Embrace")
  assert(emEvents == 1)
  assert(mod:GetEffectName() == "particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff.vpcf")
  assert(mod:GetAbsoluteNoDamagePhysical() == 1, "Cold Embrace must block physical damage")
  assert(mod.GetAbsoluteNoDamageMagical == nil and mod.GetAbsoluteNoDamagePure == nil, "Cold Embrace must NOT block magical or pure damage")

  -- Re-taking damage while active does NOT refresh/re-trigger
  mgr.events:emit("unit_damaged", { unit = brute, source = hero, amount = 10 })
  assert(emEvents == 1, "Cold Embrace must NOT infinitely refresh while active")

  -- Drive interval ticks for 3.0s -> total heal MUST equal exactly 25% max HP (500 on 2000 max HP)
  local hpBefore = brute:GetHealth()
  for _ = 1, 12 do mod:OnIntervalThink() end
  assert(math.abs((brute:GetHealth() - hpBefore) - brute:GetMaxHealth() * 0.25) < 1e-2,
   "Cold Embrace must heal 25% max HP over 3.0s, healed=" .. tostring(brute:GetHealth() - hpBefore))
  assert(not brute:HasModifier("modifier_wc_ogre_cold_embrace"), "Cold Embrace must destroy itself at end of 3.0s")

  -- Re-arm works automatically when Cold Embrace ends (direct single-hit burst 29% -> 3%, NO intermediate 1-damage event!)
  assert(brute:GetHealthPercent() >= 28, "Expected Cold Embrace to heal Brute from 4% to ~29%, got " .. tostring(brute:GetHealthPercent()))
  brute:SetHealth(brute:GetMaxHealth() * 0.03)
  mgr.events:emit("unit_damaged", { unit = brute, source = hero, amount = 520 })
  assert(emEvents == 2, "Cold Embrace must auto re-arm on end and trigger on direct 29%->3% burst without intermediate hit")
  brute:RemoveModifierByName("modifier_wc_ogre_cold_embrace")

  -- Minor checks: unified LinkLuaModifier path & chooseShieldRecipient dead-partner guard even with hint.targetBoss
  assert(OgreDuo.chooseShieldRecipient("ogre_brute", false, 0, true, 50, false, { targetBoss = "ogre_frostmage" }, C.mage) == nil,
   "chooseShieldRecipient must return nil when Brute is dead even if hint.targetBoss is set")
  assert(OgreDuo.chooseShieldRecipient("ogre_frostmage", true, 50, false, 0, false, { targetBoss = "ogre_brute" }, C.mage) == nil,
   "chooseShieldRecipient must return nil when Mage is dead even if hint.targetBoss is set")
  for _, mName in ipairs({
   "modifier_wc_ogre_action_lock",
   "modifier_wc_ogre_frost_shield",
   "modifier_wc_ogre_frost_slow",
   "modifier_wc_ogre_channel",
   "modifier_wc_ogre_enrage",
   "modifier_wc_ogre_frostbite",
   "modifier_wc_ogre_duo_stun",
   "modifier_wc_ogre_cold_embrace",
  }) do
   assert(env.linked[mName] and env.linked[mName].file == "winter/bosses/ogre_duo_modifiers",
    mName .. " must link to winter/bosses/ogre_duo_modifiers, got " .. tostring(env.linked[mName] and env.linked[mName].file))
  end

  -- Verify shielded Frostmage also triggers Cold Embrace when <5% HP, and NEVER after Brute dies
  OgreDuo.applySingleShield(ctx, "ogre_frostmage")
  ctx.mage:SetHealth(ctx.mage:GetMaxHealth() * 0.04)
  mgr.events:emit("unit_damaged", { unit = ctx.mage, source = hero, amount = 10 })
  assert(ctx.mage:HasModifier("modifier_wc_ogre_cold_embrace") and emEvents == 3, "Shielded Frostmage <5% HP must auto-cast Cold Embrace")
  ctx.mage:RemoveModifierByName("modifier_wc_ogre_cold_embrace")
  ctx.brute:ForceKill()
  mgr.events:emit("boss_died", { bossId = "ogre_brute" })
  ctx.mage:SetHealth(ctx.mage:GetMaxHealth() * 0.20)
  mgr.events:emit("unit_damaged", { unit = ctx.mage, source = hero, amount = 1 })
  ctx.mage:SetHealth(ctx.mage:GetMaxHealth() * 0.04)
  mgr.events:emit("unit_damaged", { unit = ctx.mage, source = hero, amount = 1 })
  assert(emEvents == 3, "Cold Embrace must NEVER trigger after partner dies")

  mgr:abort("dec28_cold_embrace_done")
 end)
end)

print(string.format("\n=== check_ogre_polish: %d PASS, %d FAIL ===", passed, failed))
if failed > 0 then os.exit(1) end
os.exit(0)
