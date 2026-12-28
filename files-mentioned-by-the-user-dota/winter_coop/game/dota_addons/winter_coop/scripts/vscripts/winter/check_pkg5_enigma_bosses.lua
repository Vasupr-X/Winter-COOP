-- Standalone behavioral test suite for Wave 5B Track 4:
-- Enigma Full Rework (Package 5 §10.1–10.5) + Ogre Duo / Jakiro / Razor / Mirror Copies polish.
-- Exposes: return { run = run } and supports direct CLI execution via luajit-cli.exe.

-- Ensure package.path resolves addon vscripts when invoked directly from CLI.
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
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, 0)
   end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
  },
 }
 return setmetatable(v, mt)
end

local function assertNear(actual, expected, tol, msg)
 assert(math.abs((actual or 0) - (expected or 0)) <= tol,
  string.format("%s (expected=%.3f, actual=%.3f, tol=%.3f)", tostring(msg), expected, actual or -1, tol))
end

local function installEnv()
 local env = {
  now = 10.0,
  uid = 0,
  entSeq = 0,
  fxSeq = 0,
  entities = {},
  units = {},
  liveFx = {},
  createdFx = {},
  destroyedFx = {},
  doubleDestroyed = {},
  cpCalls = {},
  damageEvents = {},
  soundsEmitted = {},
  soundsStopped = {},
  clearSpaceCalls = {},
  links = {},
  modeThinks = {},
  unitThinks = {},
  travFn = function() return true end,
  blockFn = function() return false end,
 }

 function env.stepThinks()
  local guard = 0
  while guard < 120 do
   guard = guard + 1
   local due = {}
   for _, r in pairs(env.modeThinks) do if r.nextAt and env.now >= r.nextAt then due[#due + 1] = r end end
   for _, r in pairs(env.unitThinks) do if r.nextAt and env.now >= r.nextAt then due[#due + 1] = r end end
   if #due == 0 then break end
   for _, r in ipairs(due) do
    if r.map[r.key] == r and r.nextAt and env.now >= r.nextAt then
     r.nextAt = nil
     local nextDelay = r.fn()
     if type(nextDelay) == "number" and r.map[r.key] == r then
      r.nextAt = env.now + math.max(0, nextDelay)
     elseif r.map[r.key] == r then
      r.map[r.key] = nil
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

 function env.resetFx()
  env.createdFx = {}
  env.destroyedFx = {}
  env.doubleDestroyed = {}
  env.cpCalls = {}
  env.entBinds = {}
  env.thinkerCalls = {}
 end

 function env.countFx(substr)
  local n = 0
  for _, rec in ipairs(env.createdFx) do
   if rec.path and rec.path:find(substr, 1, true) then n = n + 1 end
  end
  return n
 end

 function env.findFx(substr)
  local out = {}
  for _, rec in ipairs(env.createdFx) do
   if rec.path and rec.path:find(substr, 1, true) then out[#out + 1] = rec end
  end
  return out
 end

 function env.liveFxCount()
  local n = 0
  for _, p in pairs(env.liveFx) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 function env.hasSound(list, name)
  for _, s in ipairs(list) do
   if s == name then return true end
  end
  return false
 end

 function env.makeUnit(name, pos, team, isHero, pid)
  env.entSeq = env.entSeq + 1
  local entId = env.entSeq
  local u = {
   _id = entId,
   _name = name,
   _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 128),
   _fwd = makeVec(1, 0, 0),
   _team = team or 3,
   _isHero = isHero == true,
   _pid = pid or -1,
   _alive = true,
   _null = false,
   _hp = 5000,
   _maxHp = 5000,
   _mana = 1000,
   _maxMana = 1000,
   _dmgMin = 80,
   _dmgMax = 96,
   _hull = 32,
   _scale = 1.0,
   _color = nil,
   _mods = {},
   _gestures = {},
   _attachments = {},
   _attachOrigins = {},
  }
  function u:entindex() return self._id end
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
  function u:IsMoving() return false end
  function u:IsStunned() return self._mods["modifier_stunned"] ~= nil end
  function u:IsHexed() return false end
  function u:IsSilenced() return false end
  function u:IsDisarmed() return false end
  function u:IsChanneling() return false end
  function u:IsMagicImmune() return false end
  function u:GetLevel() return 18 end
  function u:HeroLevelUp() end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:GetMana() return self._mana end
  function u:GetMaxMana() return self._maxMana end
  function u:SetMana(v) self._mana = v end
  function u:Heal(v) if self._alive then self._hp = math.min(self._maxHp, self._hp + v) end end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:GetBaseDamageMin() return self._dmgMin end
  function u:GetBaseDamageMax() return self._dmgMax end
  function u:SetBaseDamageMin(v) self._dmgMin = v end
  function u:SetBaseDamageMax(v) self._dmgMax = v end
  function u:GetAverageTrueAttackDamage() return (self._dmgMin + self._dmgMax) * 0.5 end
  function u:GetHullRadius() return self._hull end
  function u:SetHullRadius(v) self._hull = v end
  function u:GetModelName() return "mock.vmdl" end
  function u:GetModelScale() return self._scale end
  function u:SetModelScale(v) self._scale = v end
  function u:SetRenderColor(r, g, b) self._color = { r, g, b } end
  function u:GetBaseMoveSpeed() return 300 end
  function u:GetSecondsPerAttack() return 1.5 end
  function u:SetIdleAcquire() end
  function u:SetAcquisitionRange() end
  function u:SetControllableByPlayer() end
  function u:Stop() end
  function u:MoveToPosition() end
  function u:MoveToTargetToAttack() end
  function u:PerformAttack() end
  function u:GetAbilityCount() return 0 end
  function u:GetAbilityByIndex() return nil end
  function u:FindAbilityByName() return nil end
  function u:GetItemInSlot() return nil end
  function u:ScriptLookupAttachment(aname) return self._attachments[aname] or 0 end
  function u:GetAttachmentOrigin(idx) return self._attachOrigins[idx] end
  function u:EmitSound(s) env.soundsEmitted[#env.soundsEmitted + 1] = s end
  function u:StopSound(s) env.soundsStopped[#env.soundsStopped + 1] = s end
  function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function u:StartGestureWithPlaybackRate(g) self:StartGesture(g) end
  function u:FadeGesture() end
  function u:HasGesture(g)
   for _, x in ipairs(self._gestures) do if x == g then return true end end
   return false
  end
  function u:ApplyHorizontalMotionController() return true end
  function u:RemoveHorizontalMotionController() end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:AddNewModifier(caster, ab, mname, kv)
   local m = {
    _name = mname,
    _caster = caster,
    _parent = self,
    _stacks = 0,
    _null = false,
    _kv = kv,
    IsNull = function(s) return s._null end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, v) s._stacks = v end,
    SetDuration = function() end,
    ForceRefresh = function() end,
    GetParent = function(s) return s._parent end,
    GetCaster = function(s) return s._caster end,
    Destroy = function(s)
     s._null = true
     if self._mods[mname] == s then self._mods[mname] = nil end
    end,
   }
   self._mods[mname] = m
   return m
  end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:RemoveModifierByName(mname)
   local m = self._mods[mname]
   if m then m:Destroy() end
  end
  function u:SetContextThink(key, fn, delay)
   local k = tostring(entId) .. ":" .. tostring(key)
   if fn == nil then env.unitThinks[k] = nil; return end
   env.unitThinks[k] = { map = env.unitThinks, key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
  end
  env.entities[entId] = u
  env.units[#env.units + 1] = u
  return u
 end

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
 _G.DOTA_ITEM_NEUTRAL_SLOT = 16
 _G.FIND_ANY_ORDER = 0
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PURE = 4
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.PATTACH_POINT_FOLLOW = 3
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.ACT_DOTA_ATTACK = 1503
 _G.ACT_DOTA_FLAIL = 1505
 _G.ACT_DOTA_CAST_ABILITY_1 = 1510
 _G.ACT_DOTA_CAST_ABILITY_2 = 1511
 _G.ACT_DOTA_CAST_ABILITY_3 = 1512
 _G.ACT_DOTA_CAST_ABILITY_4 = 1513
 _G.MODIFIER_STATE_STUNNED = 1
 _G.MODIFIER_STATE_COMMAND_RESTRICTED = 2
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 3
 _G.MODIFIER_STATE_UNSELECTABLE = 4
 _G.MODIFIER_STATE_INVULNERABLE = 5
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 6
 _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 10
 _G.class = function(base) return base or {} end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DoUniqueString = function(p) env.uid = env.uid + 1; return tostring(p or "u") .. "_" .. env.uid end
 _G.LinkLuaModifier = function(name, path, motion) env.links[name] = { path = path, motion = motion } end
 _G.EntIndexToHScript = function(idx) return env.entities[idx] end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheResource = function() end
 _G.PrecacheModel = function() end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 128) end
 _G.GetGroundHeight = function(p) return p.z or 128 end
 _G.FindClearSpaceForUnit = function(u, p)
  env.clearSpaceCalls[#env.clearSpaceCalls + 1] = { unit = u, pos = makeVec(p.x, p.y, p.z) }
  if u and not u:IsNull() then u:SetAbsOrigin(p) end
 end
 _G.EmitSoundOnLocationWithCaster = function(_, s) env.soundsEmitted[#env.soundsEmitted + 1] = s end
 _G.StopSoundOn = function(s) env.soundsStopped[#env.soundsStopped + 1] = s end
 _G.DoEntFireByInstanceHandle = function() end
 _G.SpawnEntityFromTableSynchronous = function(_, kv)
  return env.makeUnit("prop", kv and kv.origin or makeVec(0, 0, 128), 3, false, -1)
 end
 _G.UTIL_Remove = function(u) if u then u._null = true; u._alive = false end end
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team or 3, false, -1)
 end
 _G.CreateModifierThinker = function(caster, ab, modName, kv, pos, team)
  env.thinkerCalls = env.thinkerCalls or {}
  local t = env.makeUnit("npc_dota_thinker", pos, team or 3, false, -1)
  env.thinkerCalls[#env.thinkerCalls + 1] = { unit = t, modName = modName, kv = kv }
  t:AddNewModifier(caster, ab, modName, kv)
  return t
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
  if spec and spec.victim and spec.victim:IsAlive() then
   spec.victim:SetHealth(spec.victim:GetHealth() - amt)
  end
  return amt
 end
 _G.FindUnitsInRadius = function(team, center, _, radius)
  local out = {}
  for _, u in ipairs(env.units) do
   if u:IsAlive() and u:GetTeamNumber() ~= team and (u:GetAbsOrigin() - center):Length2D() <= radius then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.FindUnitsInLine = function(team, sPos, ePos, _, width)
  local out = {}
  local mid = makeVec((sPos.x + ePos.x) * 0.5, (sPos.y + ePos.y) * 0.5, 0)
  local half = (ePos - sPos):Length2D() * 0.5 + width
  for _, u in ipairs(env.units) do
   if u:IsAlive() and u:GetTeamNumber() ~= team and (u:GetAbsOrigin() - mid):Length2D() <= half then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.GridNav = {
  IsTraversable = function(_, p) return env.travFn(p) end,
  IsBlocked = function(_, p) return env.blockFn(p) end,
  CanFindPath = function() return true end,
 }
 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   env.fxSeq = env.fxSeq + 1
   local id = env.fxSeq
   env.liveFx[id] = { id = id, path = path, attach = attach, owner = owner, destroyed = false, released = false }
   env.createdFx[#env.createdFx + 1] = { id = id, path = path, attach = attach, owner = owner, time = env.now }
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   env.cpCalls[#env.cpCalls + 1] = { id = id, cp = cp, val = val }
  end,
  SetParticleControlEnt = function(_, id, cp, ent, attach, bone)
   env.entBinds = env.entBinds or {}
   env.entBinds[#env.entBinds + 1] = { id = id, cp = cp, ent = ent, attach = attach, bone = bone }
  end,
  SetParticleControlForward = function() end,
  DestroyParticle = function(_, id, imm)
   local p = env.liveFx[id]
   if not p then return end
   if p.destroyed then
    env.doubleDestroyed[#env.doubleDestroyed + 1] = { op = "Destroy", id = id, path = p.path }
    return
   end
   p.destroyed = true
   env.destroyedFx[#env.destroyedFx + 1] = { id = id, path = p.path, imm = imm, time = env.now }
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

 -- Force fresh loads for modules under test
 for _, mod in ipairs({
  "winter.bosses.enigma", "winter.bosses.modifier_wc_enigma_motion",
  "winter.bosses.ogre_duo", "winter.bosses.jakiro", "winter.bosses.razor",
  "winter.ai.mirror_copies", "winter.arena_cfg",
 }) do
  package.loaded[mod] = nil
 end

 return env
end

local function makeMgr(env, team)
 local Manager = require("winter.encounters.manager")
 local Combat = require("winter.combat")
 local Run = require("winter.run")
 local arena = { center = makeVec(0, 0, 128), foes = {}, pending = {}, units = {}, clear = function() end }
 arena.clear = function() arena.foes = {}; arena.pending = {}; arena.units = {} end
 arena.spawn = function(kind, _, _, _, pos, opts)
  opts = opts or {}
  local u = env.makeUnit(opts.unitName or kind, pos or arena.center, 3, false, -1)
  u.wc = kind
  arena.foes[#arena.foes + 1] = u
  return u
 end
 local mgr = Manager.new({ timeFn = function() return env.now end })
 mgr:bind({ arena = arena, combat = Combat, run = Run, runState = Run.new(), team = team })
 return mgr
end

local function bindModInstance(cls, parent, caster)
 local m = setmetatable({
  _parent = parent,
  _caster = caster,
  _destroyed = false,
  _thinkInterval = -1,
  ownsMotion = false,
  GetParent = function(s) return s._parent end,
  GetCaster = function(s) return s._caster end,
  ApplyHorizontalMotionController = function() return true end,
  StartIntervalThink = function(s, v) s._thinkInterval = v end,
  Destroy = function(s)
   if s._destroyed then return end
   s._destroyed = true
   if s.OnDestroy then s:OnDestroy() end
  end,
 }, { __index = cls })
 return m
end

local function runTests()
 -- =========================================================================
 -- (a) Enigma §10.1: Linear dodgeable Malefice + 2-tick 300u smooth push
 -- =========================================================================
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(400, 650, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Enigma = require("winter.bosses.enigma")
  require("winter.bosses.modifier_wc_enigma_motion")
  Enigma.init()
  mgr:start("boss_enigma", 1, env.now)
  local st = assert(mgr.active.enigmaState)
  assert(env.links.modifier_wc_enigma_malefice_debuff ~= nil, "malefice_debuff must be linked")
  assert(env.links.modifier_wc_enigma_malefice_push ~= nil, "malefice_push must be linked")
  assert(env.links.modifier_wc_enigma_bh_mover.motion == LUA_MODIFIER_MOTION_HORIZONTAL)
  assert(env.links.modifier_wc_enigma_bh_victim.motion == LUA_MODIFIER_MOTION_HORIZONTAL)
  assert(env.links.modifier_wc_enigma_scepter_pull.motion == LUA_MODIFIER_MOTION_NONE,
   "scepter_pull must link with LUA_MODIFIER_MOTION_NONE so walking resists pull")
  assert(modifier_wc_enigma_bh_victim:GetMotionPriority() == (rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST") or 4))
  assert(modifier_wc_enigma_malefice_push:GetMotionPriority() == (rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGH") or 3))
  assert(modifier_wc_enigma_bh_mover:GetMotionPriority() == (rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_LOW") or 1))

  -- Dodge test: sidestep off the linear cast path -> 0 debuff, clean projectile expiry at maleficeTravelTime
  st.boss:SetAbsOrigin(makeVec(0, 650, 128))
  env.resetFx()
  assert(Enigma.CFG.maleficeSpeed >= 420 and Enigma.CFG.maleficeSpeed <= 480, "Malefice speed must be slow dodgeable (420-480)")
  assertNear(Enigma.CFG.maleficeTickRate, 1.20, 1e-4, "Malefice tick rate must be 1.20s")
  assert(Enigma.castMaleficeProjectile(mgr, st, hero) == true)
  assert(st.boss:HasGesture(ACT_DOTA_CAST_ABILITY_1), "Malefice must trigger ACT_DOTA_CAST_ABILITY_1")
  assert(env.hasSound(env.soundsEmitted, "Hero_Enigma.Malefice"), "Malefice must emit sound")
  hero:SetAbsOrigin(makeVec(400, 900, 128)) -- sidestep perpendicular off y=650
  env.advance(Enigma.CFG.maleficeTravelTime + 0.15)
  assert(not hero:HasModifier("modifier_wc_enigma_malefice_debuff"), "Dodged linear Malefice must NOT hit sidestepping hero")
  local ambientAlive = st.ambientFx and #st.ambientFx or 0
  assert(env.liveFxCount() == ambientAlive, "Dodged Malefice projectile leaked FX")

  -- Hit test: stationary hero on line receives debuff + tracked enigma_malefice.vpcf
  hero:SetAbsOrigin(makeVec(420, 650, 128))
  env.resetFx()
  assert(Enigma.castMaleficeProjectile(mgr, st, hero) == true)
  env.advance(420 / Enigma.CFG.maleficeSpeed + 0.25)
  assert(hero:HasModifier("modifier_wc_enigma_malefice_debuff"), "Linear Malefice must hit hero on path")
  assert(env.countFx("enigma_malefice.vpcf") == 1, "Expected 1 enigma_malefice.vpcf on hit")
  local debuffKv = hero:FindModifierByName("modifier_wc_enigma_malefice_debuff")._kv
  assertNear(debuffKv.tick_rate, 1.20, 1e-4, "Malefice debuff kv.tick_rate must be 1.20s")

  -- Drive real modifier_wc_enigma_malefice_debuff + modifier_wc_enigma_malefice_push
  env.damageEvents = {}
  env.clearSpaceCalls = {}
  local debuffInst = bindModInstance(modifier_wc_enigma_malefice_debuff, hero, st.boss)
  debuffInst:OnCreated(debuffKv)
  assert(#env.damageEvents == 1, "Malefice trigger 1 must deal damage immediately")
  assert(hero:HasModifier("modifier_stunned"), "Malefice trigger 1 must stun hero")
  local pushKv1 = assert(hero:FindModifierByName("modifier_wc_enigma_malefice_push"))._kv
  assert(pushKv1.dir_x > 0.99, "Trigger 1 push must point +X away from Enigma at (0,650)")
  local push1 = bindModInstance(modifier_wc_enigma_malefice_push, hero, st.boss)
  push1:OnCreated(pushKv1)
  push1:UpdateHorizontalMotion(hero, 0.10)
  assert(hero:GetAbsOrigin().x > 420 and hero:GetAbsOrigin().x < 720, "Malefice push must slide smoothly, not teleport")
  push1:UpdateHorizontalMotion(hero, 0.20)
  assertNear(hero:GetAbsOrigin().x, 720, 0.5, "Malefice trigger 1 must push hero 300u away from Enigma")
  assert(#env.clearSpaceCalls >= 1, "Malefice push must call FindClearSpaceForUnit on end")

  -- Move Enigma to +X side (1020, 650) BEFORE trigger 2 -> push 2 must reverse to -X!
  st.boss:SetAbsOrigin(makeVec(1020, 650, 128))
  debuffInst:OnIntervalThink()
  assert(#env.damageEvents == 2, "Malefice trigger 2 must deal damage")
  local pushKv2 = assert(hero:FindModifierByName("modifier_wc_enigma_malefice_push"))._kv
  assert(pushKv2.dir_x < -0.99, "Trigger 2 push must point -X away from Enigma's CURRENT position")
  local push2 = bindModInstance(modifier_wc_enigma_malefice_push, hero, st.boss)
  push2:OnCreated(pushKv2)
  push2:UpdateHorizontalMotion(hero, 0.25)
  assertNear(hero:GetAbsOrigin().x, 420, 0.5, "Malefice trigger 2 must push hero 300u back from new Enigma pos")

  -- Strictly 2 triggers max, and destroys immediately after final trigger!
  assert(debuffInst._destroyed == true, "Malefice debuff must Destroy() immediately after final tick")
  debuffInst:OnIntervalThink()
  assert(#env.damageEvents == 2, "Malefice must NEVER fire a 3rd trigger")

  -- Malefice skips applying push while victim is inside Black Hole (bh_victim or blackhole_pull)
  local bhHero = env.makeUnit("npc_dota_hero_axe", makeVec(400, 650, 128), 2, true, 2)
  bhHero:AddNewModifier(st.boss, nil, "modifier_wc_enigma_bh_victim", { duration = 1 })
  local bhDebuff = bindModInstance(modifier_wc_enigma_malefice_debuff, bhHero, st.boss)
  bhDebuff:OnCreated(debuffKv)
  assert(not bhHero:HasModifier("modifier_wc_enigma_malefice_push"), "Malefice must skip push during bh_victim")
  bhHero:RemoveModifierByName("modifier_wc_enigma_bh_victim")
  bhHero:AddNewModifier(st.boss, nil, "modifier_wc_enigma_blackhole_pull", { duration = 1 })
  local bhDebuff2 = bindModInstance(modifier_wc_enigma_malefice_debuff, bhHero, st.boss)
  bhDebuff2:OnCreated(debuffKv)
  assert(not bhHero:HasModifier("modifier_wc_enigma_malefice_push"), "Malefice must skip push during blackhole_pull")

  -- Safe FindClearSpaceForUnit guard: skip on interrupted, hook, flight, or active horizontal motion control
  env.clearSpaceCalls = {}
  local guardHero = env.makeUnit("npc_dota_hero_tidehunter", makeVec(0, 0, 128), 2, true, 3)
  local intPush = bindModInstance(modifier_wc_enigma_malefice_push, guardHero, st.boss)
  intPush:OnCreated({ dir_x = 1, dir_y = 0, distance = 200, duration = 0.25, center_x = 0, center_y = 0, court_limit = ArenaCfg.courtLimit() })
  intPush:OnHorizontalMotionInterrupted()
  assert(intPush._interrupted == true, "OnHorizontalMotionInterrupted must set _interrupted=true")
  assert(#env.clearSpaceCalls == 0, "Interrupted malefice_push must NOT call FindClearSpaceForUnit")
  guardHero:AddNewModifier(st.boss, nil, "modifier_pudge_meat_hook", { duration = 1 })
  local hookPush = bindModInstance(modifier_wc_enigma_malefice_push, guardHero, st.boss)
  hookPush:OnCreated({ dir_x = 1, dir_y = 0, distance = 200, duration = 0.25, center_x = 0, center_y = 0, court_limit = ArenaCfg.courtLimit() })
  hookPush:Destroy()
  assert(#env.clearSpaceCalls == 0, "malefice_push must NOT call FindClearSpaceForUnit during Pudge Hook")
  guardHero:RemoveModifierByName("modifier_pudge_meat_hook")
  guardHero.IsCurrentlyHorizontalMotionControlled = function() return true end
  local hmcVic = bindModInstance(modifier_wc_enigma_bh_victim, guardHero, st.boss)
  hmcVic:OnCreated({ pull_speed = 240, radius = 420, center_x = 0, center_y = 0, court_limit = ArenaCfg.courtLimit() })
  hmcVic:Destroy()
  assert(#env.clearSpaceCalls == 0, "bh_victim must NOT call FindClearSpaceForUnit while horizontal-motion-controlled")
  guardHero.IsCurrentlyHorizontalMotionControlled = function() return false end
  local intVic = bindModInstance(modifier_wc_enigma_bh_victim, guardHero, st.boss)
  intVic:OnCreated({ pull_speed = 240, radius = 420, center_x = 0, center_y = 0, court_limit = ArenaCfg.courtLimit() })
  intVic:OnHorizontalMotionInterrupted()
  assert(intVic._interrupted == true and #env.clearSpaceCalls == 0, "Interrupted bh_victim must NOT call FindClearSpaceForUnit")

  -- Arena clamp test near courtLimit
  local lim = ArenaCfg.courtLimit()
  local edgeHero = env.makeUnit("npc_dota_hero_lina", makeVec(lim - 50, 0, 128), 2, true, 1)
  local clampPush = bindModInstance(modifier_wc_enigma_malefice_push, edgeHero, st.boss)
  clampPush:OnCreated({ dir_x = 1, dir_y = 0, distance = 300, duration = 0.25, center_x = 0, center_y = 0, court_limit = lim })
  clampPush:UpdateHorizontalMotion(edgeHero, 0.30)
  assertNear(edgeHero:GetAbsOrigin().x, lim, 0.5, "Malefice push must clamp to ArenaCfg.courtLimit()")

  mgr:abort("enigma_malefice_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end

 -- =========================================================================
 -- (b) Enigma §10.2: Midnight Pulse 6s CD / 9s duration overlapping zones
 -- =========================================================================
 do
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(2000, 2000, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Enigma = require("winter.bosses.enigma")
  Enigma.init()
  mgr:start("boss_enigma", 1, env.now)
  local st = assert(mgr.active.enigmaState)
  assert(Enigma.CFG.pulseCooldown == 6.0, "Midnight Pulse cooldown must be 6.0s")
  assert(Enigma.CFG.pulseDuration == 9.0, "Midnight Pulse duration must be 9.0s")
  env.resetFx()
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(-300, 0, 128)) == true)
  env.advance(6.0)
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(300, 0, 128)) == true)
  local pulses = mgr.objects:getHazards({ kind = "enigma_midnight_pulse" })
  assert(#pulses == 2, "6s CD / 9s dur must allow 2 simultaneous overlapping Midnight Pulse zones")
  local cp1Matched = 0
  for _, c in ipairs(env.cpCalls) do
   if c.cp == 1 and c.val and math.abs(c.val.x - Enigma.CFG.pulseRadius) < 1e-3 then
    cp1Matched = cp1Matched + 1
   end
  end
  assert(cp1Matched == 2, "Midnight Pulse CP1 radius must match damage radius exactly")
  env.advance(3.5) -- pulse 1 expires at 9s; pulse 2 stays alive until 15s
  assert(#mgr.objects:getHazards({ kind = "enigma_midnight_pulse" }) == 1, "Pulse 1 should expire while Pulse 2 remains active")
  mgr:abort("enigma_pulse_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end

 -- =========================================================================
 -- (c) Enigma §10.3: Smooth Moving Black Hole (1 particle, dissolves at bound)
 -- =========================================================================
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(lim - 150, 0, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Enigma = require("winter.bosses.enigma")
  require("winter.bosses.modifier_wc_enigma_motion")
  Enigma.init()
  mgr:start("boss_enigma", 1, env.now)
  local st = assert(mgr.active.enigmaState)
  env.resetFx()
  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(lim - 450, 0, 128), makeVec(lim + 500, 0, 128)) == true)
  env.advance(Enigma.CFG.blackHoleWindup + 0.15)
  assert(env.thinkerCalls and #env.thinkerCalls == 1 and env.thinkerCalls[1].modName == "modifier_wc_enigma_bh_mover",
   "Moving Black Hole must spawn a networked CreateModifierThinker with modifier_wc_enigma_bh_mover")
  local holeFxList = env.findFx("enigma_blackhole.vpcf")
  assert(#holeFxList == 1, "Moving Black Hole must create EXACTLY ONE enigma_blackhole.vpcf")
  assert(holeFxList[1].attach == PATTACH_ABSORIGIN_FOLLOW, "Black Hole VFX must use PATTACH_ABSORIGIN_FOLLOW")
  local sawBhCp0, sawBhCp1, sawBhCp2 = false, false, false
  for _, cp in ipairs(env.cpCalls) do
   if cp.id == holeFxList[1].id then
    if cp.cp == 0 then sawBhCp0 = true end
    if cp.cp == 1 and cp.val and math.abs(cp.val.x - Enigma.CFG.blackHoleRadius) < 1e-3 and math.abs(cp.val.y - Enigma.CFG.blackHoleRadius) < 1e-3 and math.abs(cp.val.z - Enigma.CFG.blackHoleRadius) < 1e-3 then
     sawBhCp1 = true
    end
    if cp.cp == 2 then sawBhCp2 = true end
   end
  end
  assert(sawBhCp0 and sawBhCp1 and sawBhCp2, "enigma_blackhole.vpcf must explicitly set CP0, CP1=Vector(radius,radius,radius), and CP2")
  local dummy = assert(holeFxList[1].owner, "Black Hole VFX must follow vortex dummy")
  local moverKv = assert(dummy:FindModifierByName("modifier_wc_enigma_bh_mover"))._kv
  local mover = bindModInstance(modifier_wc_enigma_bh_mover, dummy, st.boss)
  mover:OnCreated(moverKv)

  -- Check hero caught and pulled smoothly toward live moving dummy center
  assert(hero:HasModifier("modifier_wc_enigma_blackhole_pull"), "Compat modifier_wc_enigma_blackhole_pull missing")
  local vicKv = assert(hero:FindModifierByName("modifier_wc_enigma_bh_victim"))._kv
  local vic = bindModInstance(modifier_wc_enigma_bh_victim, hero, st.boss)
  vic:OnCreated(vicKv)
  local startHeroX = hero:GetAbsOrigin().x
  mover:UpdateHorizontalMotion(dummy, 0.5)
  vic:UpdateHorizontalMotion(hero, 0.5)
  assert(hero:GetAbsOrigin().x < startHeroX, "BH victim must be smoothly pulled toward live vortex dummy")
  assert(#env.findFx("enigma_blackhole.vpcf") == 1, "Black Hole must NOT recreate particles while moving")

  -- Drive mover to ArenaCfg.courtLimit() -> dissolves cleanly!
  mover:UpdateHorizontalMotion(dummy, 3.0)
  assert(#env.findFx("enigma_blackhole.vpcf") == 1, "Still strictly 1 particle through dissolve")
  assert(env.liveFxCount() == (st.ambientFx and #st.ambientFx or 0), "Black Hole must dissolve cleanly at arena boundary")
  assert(env.hasSound(env.soundsStopped, "Hero_Enigma.Black_Hole"), "Black Hole sound must stop on boundary dissolve")
  assert(not hero:HasModifier("modifier_wc_enigma_blackhole_pull"))
  assert(not hero:HasModifier("modifier_wc_enigma_bh_victim"))
  assert(#mgr.objects:getHazards({ kind = "enigma_black_hole" }) == 0, "Black Hole hazard must be removed at boundary")
  assert(#env.doubleDestroyed == 0)

  -- Verify wcOnBoundary callback errors are logged instead of silently swallowed
  local errDummy = env.makeUnit("npc_dota_thinker", makeVec(lim - 10, 0, 128), 3, false, -1)
  errDummy.wcOnBoundary = function() error("boundary_cb_boom") end
  local printed = {}
  local origPrint = _G.print
  _G.print = function(...) printed[#printed + 1] = tostring((...)) end
  local errMover = bindModInstance(modifier_wc_enigma_bh_mover, errDummy, st.boss)
  errMover:OnCreated({ dir_x = 1, dir_y = 0, speed = 200, center_x = 0, center_y = 0, court_limit = lim })
  errMover:UpdateHorizontalMotion(errDummy, 0.2)
  _G.print = origPrint
  local sawLog = false
  for _, line in ipairs(printed) do
   if line:find("boundary_cb_boom", 1, true) then sawLog = true end
  end
  assert(sawLog and errMover._destroyed == true, "bh_mover must log wcOnBoundary error and still destroy")
  mgr:abort("enigma_bh_done")
  assert(env.liveFxCount() == 0, "Encounter abort must release Enigma ambient FX too")

  -- A-M3: Stationary npc_dota_thinker (motion controller inactive in live Source 2) triggers manual BH movement fallback
  mgr:start("boss_enigma", 1, env.now)
  local stMan = assert(mgr.active.enigmaState)
  env.resetFx()
  local startX = lim - 450
  assert(Enigma.castMovingBlackHole(mgr, stMan, makeVec(startX, 0, 128), makeVec(lim + 500, 0, 128)) == true)
  local manLogs = {}
  local savedPrint = _G.print
  _G.print = function(...) manLogs[#manLogs + 1] = tostring((...)) end
  env.advance(Enigma.CFG.blackHoleWindup + 0.65)
  _G.print = savedPrint
  local sawManualLog = false
  for _, line in ipairs(manLogs) do
   if line:find("engaging manual BH movement fallback", 1, true) then sawManualLog = true end
  end
  assert(sawManualLog, "Stationary thinker must log manual BH movement fallback engagement")
  local manHoleFx = env.findFx("enigma_blackhole.vpcf")
  assert(#manHoleFx == 1)
  local manDummy = assert(manHoleFx[1].owner)
  assert(manDummy:GetAbsOrigin().x > startX + 10, "Manual fallback must advance vortexDummy position smoothly")
  assert(not manDummy:HasModifier("modifier_wc_enigma_bh_mover"), "Manual fallback must remove inactive mover modifier to prevent double movement")
  local sawCp0Update, sawCp2Update = false, false
  for _, cp in ipairs(env.cpCalls) do
   if cp.id == manHoleFx[1].id and cp.val and cp.val.x > startX + 10 then
    if cp.cp == 0 then sawCp0Update = true end
    if cp.cp == 2 then sawCp2Update = true end
   end
  end
  assert(sawCp0Update and sawCp2Update, "Manual fallback must update CP0 and CP2 alongside vortexDummy")
  env.advance(4.0)
  assert(#mgr.objects:getHazards({ kind = "enigma_black_hole" }) == 0, "Manual fallback BH must dissolve cleanly at courtLimit")
  assert(env.liveFxCount() == (stMan.ambientFx and #stMan.ambientFx or 0) and #env.doubleDestroyed == 0)
  mgr:abort("enigma_bh_manual_done")
  assert(env.liveFxCount() == 0, "Manual BH abort must release Enigma ambient FX too")
 end

 -- =========================================================================
 -- (d) Enigma §10.4 + §10.5 (owner-approved): Cap 14, >=5 pairs (10 eidolons)
 --     required, sequential 1.4s cadence (~7.0s+ continuous pull @ 150 u/s),
 --     readable ground boundary FX, PATTACH_POINT_FOLLOW connector, no tier-2 re-merge
 -- =========================================================================
 do
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local heroInStartX = math.min(1200, lim - 300)
  local heroIn = env.makeUnit("npc_dota_hero_sven", makeVec(heroInStartX, 650, 128), 2, true, 0) -- inside 2500u & courtLimit
  local heroOut = env.makeUnit("npc_dota_hero_lina", makeVec(2700, 650, 128), 2, true, 1) -- 2700u > 2500u
  local mgr = makeMgr(env, { [0] = heroIn, [1] = heroOut })
  local Enigma = require("winter.bosses.enigma")
  require("winter.bosses.modifier_wc_enigma_motion")
  Enigma.init()
  mgr:start("boss_enigma", 2, env.now)
  local st = assert(mgr.active.enigmaState)
  st.boss:SetAbsOrigin(makeVec(0, 650, 128))
  assert(Enigma.CFG.minMergePairs == 5, "Enigma minMergePairs must be 5")
  assert(math.abs(Enigma.CFG.mergeCadence - 1.4) < 1e-6, "Enigma mergeCadence must be 1.4s")
  assert(Enigma.CFG.pulseMaxEidolons >= 12 and Enigma.CFG.pulseMaxEidolons == 14, "Max live eidolons cap must be 14")

  -- Hard cap of 14 live eidolons
  local spawned = 0
  for i = 1, 17 do
   if Enigma.spawnEidolon(mgr, st, makeVec(i * 25, 0, 128), false) then spawned = spawned + 1 end
  end
  assert(spawned == 14 and #st.eidolons == 14, "Hard cap must be exactly 14 live eidolons, got " .. spawned)

  -- Threshold check: 9 tier-0 eidolons (4 pairs < 5) must NOT trigger merge/gravity pull!
  for _, e in ipairs(st.eidolons) do UTIL_Remove(e) end
  st.eidolons = {}
  for i = 1, 9 do
   Enigma.spawnEidolon(mgr, st, makeVec(i * 30, 0, 128), false)
  end
  local bState = mgr.bosses:getBoss("enigma")
  assert(bState and bState.patterns.eidolon_merge.canExecute() == false, "eidolon_merge canExecute must be false for 9 eidolons (4 pairs)")
  local okLow, plannedLow = Enigma.tryEidolonMerge(mgr, st)
  assert(not okLow and plannedLow == 0 and not st.merging, "Merge must NOT start with <5 mergeable pairs (9 eidolons)")

  -- Tier-2 infinite self-re-merge guard: 10 tier-2 eidolons must yield 0 pairs and refuse to merge!
  for _, e in ipairs(st.eidolons) do UTIL_Remove(e) end
  st.eidolons = {}
  for i = 1, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec(i * 30, 0, 128), true, Enigma.CFG.maxMergeTier)
  end
  assert(bState.patterns.eidolon_merge.canExecute() == false, "Tier-2 eidolons must never qualify for merge")
  local okT2 = Enigma.tryEidolonMerge(mgr, st)
  assert(not okT2 and not st.merging, "Tier-2 eidolons must NEVER self-re-merge")

  -- Mixed-tier 14-cap non-stall guard: 6 tier-2 + 4 tier-1 + 4 tier-0 = 14 eidolons (only 4 pairs < minMergePairs=5).
  -- Non-greater Midnight Pulse spawns must recycle oldest tier-2 eidolons so merge phase never stalls!
  for _, e in ipairs(st.eidolons) do UTIL_Remove(e) end
  st.eidolons = {}
  for i = 1, 6 do
   assert(Enigma.spawnEidolon(mgr, st, makeVec(i * 25, 100, 128), true, Enigma.CFG.maxMergeTier))
  end
  for i = 1, 4 do
   assert(Enigma.spawnEidolon(mgr, st, makeVec(i * 25, 200, 128), true, 1))
  end
  for i = 1, 4 do
   assert(Enigma.spawnEidolon(mgr, st, makeVec(i * 25, 300, 128), false))
  end
  assert(#st.eidolons == 14, "Mixed-tier setup must hold 14 live eidolons")
  assert(bState.patterns.eidolon_merge.canExecute() == false, "Mixed-tier 6/4/4 (4 pairs) must initially be below minMergePairs=5")
  -- Greater spawns must still respect hard cap without evicting max-tier units.
  assert(Enigma.spawnEidolon(mgr, st, makeVec(0, 0, 128), true, 1) == nil, "Greater spawn at cap 14 must NOT evict tier-2 eidolons")
  -- Two non-greater spawns (Midnight Pulse ticks) recycle 2 oldest tier-2s -> 4 tier-2 + 4 tier-1 + 6 tier-0 (5 pairs).
  assert(Enigma.spawnEidolon(mgr, st, makeVec(50, 400, 128), false) ~= nil, "First anti-stall spawn must recycle oldest tier-2")
  assert(Enigma.spawnEidolon(mgr, st, makeVec(80, 400, 128), false) ~= nil, "Second anti-stall spawn must recycle oldest tier-2")
  assert(#st.eidolons == 14, "Anti-stall recycle must keep total live eidolons capped at 14")
  local tCounts = { [0] = 0, [1] = 0, [2] = 0 }
  for _, e in ipairs(st.eidolons) do
   tCounts[e.wcMergeTier or 0] = (tCounts[e.wcMergeTier or 0] or 0) + 1
  end
  assert(tCounts[2] == 4 and tCounts[1] == 4 and tCounts[0] == 6,
   string.format("Expected 4/4/6 tier distribution after anti-stall recycle, got t2=%d t1=%d t0=%d", tCounts[2], tCounts[1], tCounts[0]))
  assert(bState.patterns.eidolon_merge.canExecute() == true, "After anti-stall recycle, 5 mergeable pairs must unlock eidolon_merge")

  -- Reset to 10 tier-0 eidolons (5 pairs) for full 5x1.4s = 7.0s continuous pull + FX + player-kill test
  for _, e in ipairs(st.eidolons) do UTIL_Remove(e) end
  st.eidolons = {}
  for i = 1, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec(i * 35, 0, 128), false)
  end
  assert(bState.patterns.eidolon_merge.canExecute() == true, "eidolon_merge canExecute must be true for 10 tier-0 eidolons (5 pairs)")

  env.resetFx()
  env.damageEvents = {}
  local okMerge, planned = Enigma.tryEidolonMerge(mgr, st)
  assert(okMerge and planned == 5 and st.merging == true, "Merge sequence must start cleanly with 5 pairs")
  assert(env.countFx("enigma_blackhole.vpcf") == 0, "MUST NOT spawn a Black Hole under Enigma during merge")
  assert(#mgr.objects:getHazards({ kind = "enigma_black_hole" }) == 0, "No Black Hole hazard during merge")
  assert(env.countFx("enigma_gravity_effect_rings.vpcf") == 1, "Scepter gravity rings FX missing")
  assert(env.countFx("enigma_gravity_effect.vpcf") == 1, "Scepter gravity field FX missing")
  local perimList = env.findFx("darkmoon_generic_aoe.vpcf")
  assert(#perimList == 1, "Readable clamped gravity pull boundary FX missing")
  local wantPerimR = math.min(Enigma.CFG.scepterPullRadius, lim)
  local sawPerimR, sawFieldBadCp1, sawRingsBadCp1 = false, false, false
  local fieldList = env.findFx("enigma_gravity_effect.vpcf")
  local ringsList = env.findFx("enigma_gravity_effect_rings.vpcf")
  for _, cp in ipairs(env.cpCalls) do
   if cp.cp == 1 then
    if cp.id == perimList[1].id and cp.val and math.abs(cp.val.x - wantPerimR) < 1e-3 then sawPerimR = true end
    if fieldList[1] and cp.id == fieldList[1].id then sawFieldBadCp1 = true end
    if ringsList[1] and cp.id == ringsList[1].id then sawRingsBadCp1 = true end
   end
  end
  assert(sawPerimR, "Outward push perimeter FX radius must equal min(2500, courtLimit)=" .. tostring(wantPerimR))
  assert(not sawFieldBadCp1 and not sawRingsBadCp1, "Patch-7052 enigma_gravity_effect[_rings].vpcf must NOT write unused CP1")
  local connList = env.findFx("enigma_black_hole_scepter_pull_debuff_connector.vpcf")
  assert(#connList == 1, "Connector FX must only attach to heroIn (<=2500u)")
  assert(connList[1].attach == PATTACH_POINT_FOLLOW, "Connector FX must use PATTACH_POINT_FOLLOW")
  local bind0, bind1 = false, false
  for _, b in ipairs(env.entBinds or {}) do
   if b.id == connList[1].id and b.cp == 0 and b.ent == heroIn and b.attach == PATTACH_POINT_FOLLOW and b.bone == "attach_hitloc" then bind0 = true end
   if b.id == connList[1].id and b.cp == 1 and b.ent == st.boss and b.attach == PATTACH_POINT_FOLLOW and b.bone == "attach_hitloc" then bind1 = true end
  end
  assert(bind0 and bind1, "Connector FX must bind CP0 (hero) and CP1 (Enigma) via PATTACH_POINT_FOLLOW attach_hitloc")
  assert(heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero inside 2500u must receive outward push field")
  assert(not heroOut:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero outside 2500u must NOT receive outward push field")

  -- Verify Scepter pull is resistible (~150 u/s via 30 Hz OnIntervalThink, NO horizontal motion controller),
  -- 0 damage, 0 stun/root/silence/command-restriction, skips when externally controlled, never teleports outside court.
  assert(modifier_wc_enigma_scepter_pull.CheckState == nil, "Scepter pull must NOT declare disabling CheckState")
  assert(modifier_wc_enigma_scepter_pull.UpdateHorizontalMotion == nil, "Scepter pull must NOT use HorizontalMotionController")
  local spKv = heroIn:FindModifierByName("modifier_wc_enigma_scepter_pull")._kv
  local spMod = bindModInstance(modifier_wc_enigma_scepter_pull, heroIn, st.boss)
  local spApplyCalls = 0
  spMod.ApplyHorizontalMotionController = function() spApplyCalls = spApplyCalls + 1; return true end
  spMod:OnCreated(spKv)
  assert(spApplyCalls == 0, "Scepter pull must NEVER call ApplyHorizontalMotionController")
  assertNear(spMod._thinkInterval, 0.03, 1e-4, "Scepter pull must run on 0.03s interval think")

  -- Skip tick while externally horizontal-motion-controlled or hooked/flight/bh_victim
  local savedNow = env.now
  heroIn.IsCurrentlyHorizontalMotionControlled = function() return true end
  env.now = env.now + 0.03
  spMod:OnIntervalThink()
  assertNear(heroIn:GetAbsOrigin().x, heroInStartX, 1e-3, "Scepter pull must skip when horizontal-motion-controlled")
  heroIn.IsCurrentlyHorizontalMotionControlled = function() return false end
  for _, blocker in ipairs({ "modifier_pudge_meat_hook", "modifier_wc_flight", "modifier_wc_enigma_bh_victim" }) do
   heroIn:AddNewModifier(st.boss, nil, blocker, { duration = 0.5 })
   env.now = env.now + 0.03
   spMod:OnIntervalThink()
   assertNear(heroIn:GetAbsOrigin().x, heroInStartX, 1e-3, "Scepter pull must skip during " .. blocker)
   heroIn:RemoveModifierByName(blocker)
  end

  -- Push smoothly AWAY from Enigma when free (10 ticks * 0.03s * 150 u/s = +45u outward)
  for _ = 1, 10 do
   env.now = env.now + 0.03
   spMod:OnIntervalThink()
  end
  assertNear(heroIn:GetAbsOrigin().x, heroInStartX + 45, 0.5, "Merge field must push AWAY from Enigma at ~150 u/s via OnIntervalThink")
  assert(#env.damageEvents == 0, "Merge outward push field must deal ZERO damage")

  -- Stop at outer push radius (no overshoot beyond 2500u)
  local edgePushHero = env.makeUnit("npc_dota_hero_sven", makeVec(wantPerimR - 2, 650, 128), 2, true, 4)
  local edgePushSp = bindModInstance(modifier_wc_enigma_scepter_pull, edgePushHero, st.boss)
  edgePushSp:OnCreated(spKv)
  env.now = env.now + 0.03
  edgePushSp:OnIntervalThink()
  assert(edgePushHero:GetAbsOrigin().x <= wantPerimR + 0.5, "Outward push must clamp at radius or courtLimit")

  -- Outside court: outward push MUST NOT push further outside the court
  local outHero = env.makeUnit("npc_dota_hero_lina", makeVec(lim + 200, 650, 128), 2, true, 5)
  local outSp = bindModInstance(modifier_wc_enigma_scepter_pull, outHero, st.boss)
  outSp:OnCreated({ pull_speed = 150, radius = lim + 1000, outward = 1, center_x = 0, center_y = 0, court_limit = lim })
  env.now = env.now + 0.03
  outSp:OnIntervalThink()
  assertNear(outHero:GetAbsOrigin().x, lim + 200, 0.5, "Unit outside court must NOT be pushed further outside")
  env.now = savedNow

  -- At t=1.0s (< 1.4s cadence): still 10 eidolons, 0 merges done (not old 0.75s burst!)
  env.advance(1.0)
  assert(#st.eidolons == 10 and st.mergePairsDone == 0 and st.merging == true, "Merge cadence must be 1.4s (0 merges at t=1.0s)")

  -- At t=1.5s: pair #1 merged (9 live: 1 tier-1 + 8 tier-0)
  env.advance(0.5)
  assert(st.mergePairsDone == 1 and #st.eidolons == 9, "Expected exactly 1 pair merged after 1.4s, got " .. tostring(st.mergePairsDone))
  assert(env.countFx("enigma_demonic_conversion.vpcf") == 1, "Pair merge must play enigma_demonic_conversion.vpcf")

  -- At t=6.5s (4 merges done, pull still active continuously approaching 7.0s mark!)
  env.advance(5.0)
  assert(st.merging == true and st.mergePairsDone == 4, "Continuous pull must still be running at t=6.5s (merge #4 done), got " .. tostring(st.mergePairsDone))
  assert(heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Scepter pull must remain uninterrupted at t=6.5s")

  -- At t=7.1s (5th tier-0 merge completes at 5 * 1.4s = 7.0s -> 5 tier-1 left -> still merging t1 pairs, 0 dmg!)
  env.advance(0.6)
  assert(st.mergePairsDone == 5 and st.merging == true, "Expected 5 sequential merges at t=7.1s (7.0s continuous pull)")
  assert(#env.damageEvents == 0, "Continuous Scepter gravity pull must deal ZERO damage")

  -- Finish remaining tier-1 -> tier-2 merges (2 * 1.4s = 2.8s) + 1.1s burst fade -> 0 leaks, no tier-2 re-merge!
  env.advance(4.2)
  assert(st.mergePairsDone == 7 and st.merging == false, "Expected 5 t0 + 2 t1 = 7 merges total with NO tier-2 re-merge, got " .. tostring(st.mergePairsDone))
  assert(#st.eidolons == 3, "10 tier-0 eidolons must end at 2 tier-2 + 1 tier-1 = 3 live")
  assert(not heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Scepter pull must be cleared on merge end")
  assert(env.liveFxCount() == (st.ambientFx and #st.ambientFx or 0), "All merge/gravity/perimeter FX must release on end: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0)
  mgr:abort("enigma_merge_done")
  assert(env.liveFxCount() == 0, "Abort after merge must release Enigma ambient FX too")

  -- Player kill mid-merge test (10 eidolons -> after merge #1 kill all remaining tier-0 -> stops immediately)
  mgr:start("boss_enigma", 2, env.now)
  local stK = assert(mgr.active.enigmaState)
  stK.boss:SetAbsOrigin(makeVec(0, 650, 128))
  heroIn:SetAbsOrigin(makeVec(1500, 650, 128))
  for i = 1, 10 do Enigma.spawnEidolon(mgr, stK, makeVec(i * 30, 0, 128), false) end
  env.resetFx()
  assert(Enigma.tryEidolonMerge(mgr, stK) == true and stK.merging == true)
  env.advance(1.5)
  assert(stK.mergePairsDone == 1)
  for _, e in ipairs(stK.eidolons) do
   if e.wcMergeTier == 0 then e:ForceKill(false) end
  end
  env.advance(1.5)
  assert(stK.mergePairsDone == 1 and stK.merging == false, "Player kills leaving 0 pairs must stop merge immediately")
  assert(not heroIn:HasModifier("modifier_wc_enigma_scepter_pull"))
  assert(env.liveFxCount() == (stK.ambientFx and #stK.ambientFx or 0) and #env.doubleDestroyed == 0)
  mgr:abort("enigma_merge_kill_done")
  assert(env.liveFxCount() == 0, "Abort after kill-stop must release Enigma ambient FX too")

  -- Normal Eidolon splits into 2 after N attacks (capped at 14); merged/greater Eidolons NEVER split!
  local stSplit = nil
  mgr:start("boss_enigma", 2, env.now)
  stSplit = assert(mgr.active.enigmaState)
  stSplit.boss:SetAbsOrigin(makeVec(0, 650, 128))
  local normalE = assert(Enigma.spawnEidolon(mgr, stSplit, makeVec(100, 650, 128), false))
  assert(normalE:HasModifier("modifier_wc_enigma_eidolon_split"), "Normal Eidolon must receive split modifier")
  local splitMod = bindModInstance(modifier_wc_enigma_eidolon_split, normalE, stSplit.boss)
  splitMod:OnCreated({ split_attacks = Enigma.CFG.eidolonSplitAttacks })
  normalE:SetHealth(100)
  for _ = 1, Enigma.CFG.eidolonSplitAttacks - 1 do
   splitMod:OnAttackLanded({ attacker = normalE })
  end
  assert(#stSplit.eidolons == 1, "Normal Eidolon must NOT split before threshold attacks")
  splitMod:OnAttackLanded({ attacker = normalE })
  assert(#stSplit.eidolons == 2, "Normal Eidolon must split into 2 after threshold attacks")
  local greaterE = assert(Enigma.spawnEidolon(mgr, stSplit, makeVec(200, 650, 128), true, 1))
  assert(not greaterE:HasModifier("modifier_wc_enigma_eidolon_split") and greaterE.wcOnEidolonSplit == nil,
   "Merged/greater Eidolon must NEVER receive split modifier or split callback")
  mgr:abort("enigma_split_done")

  -- Boss death mid-merge cleans up Scepter pull & all gravity/perimeter FX immediately
  mgr:start("boss_enigma", 2, env.now)
  local stD = assert(mgr.active.enigmaState)
  stD.boss:SetAbsOrigin(makeVec(0, 650, 128))
  heroIn:SetAbsOrigin(makeVec(1500, 650, 128))
  for i = 1, 10 do Enigma.spawnEidolon(mgr, stD, makeVec(i * 30, 0, 128), false) end
  env.resetFx()
  assert(Enigma.tryEidolonMerge(mgr, stD) == true and stD.merging == true)
  assert(env.liveFxCount() > 0)
  stD.boss:ForceKill(false)
  mgr:update(env.now)
  assert(stD.merging == false, "Boss death must end merge phase immediately")
  assert(not heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Boss death must clear Scepter pull immediately")
  assert(env.liveFxCount() == 0, "Boss death mid-merge leaked FX: " .. env.liveFxCount())
  assert(#env.doubleDestroyed == 0)
  mgr:abort("enigma_merge_death_done")
 end

 -- =========================================================================
 -- (e) Strict Client-VM Isolation of modifier_wc_enigma_motion.lua
 -- =========================================================================
 do
  local origG = snapshotTable(_G)
  local origReq = _G.require
  local path = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/modifier_wc_enigma_motion.lua"
  local f = loadfile(path)
  if not f then
   local src = debug.getinfo(1, "S").source or ""
   local dir = src:match("^@(.+[\\/])") or ""
   f = assert(loadfile(dir .. "bosses/modifier_wc_enigma_motion.lua"))
  end
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.GameRules = nil
  _G.ApplyDamage = nil
  _G.GridNav = nil
  _G.require = function(name) error("modifier_wc_enigma_motion.lua MUST NOT call require('" .. tostring(name) .. "')") end
  _G.class = function(base) return base or {} end
  local ok, err = pcall(f)
  _G.require = origReq
  restoreAll(origG, snapshotTable(package.loaded))
  if not ok then error("Client-VM load failed: " .. tostring(err)) end
 end

 -- =========================================================================
 -- (f) Visual & Lifecycle Polish: Ogre Duo, Jakiro, Razor, Mirror Copies
 -- =========================================================================
 do
  -- Ogre Duo: native bruiser telegraph debris/rocks (NO wisp_tether!), earthshaker_fissure, tracked cleanup
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(150, 120, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local OgreDuo = require("winter.bosses.ogre_duo")
  OgreDuo.init()
  mgr:start("ogre_duo", 1, env.now)
  env.resetFx()
  local w = mgr:getWorldSnapshot(true)
  assert(mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { target = hero }, w, env.now) == true)
  assert(env.countFx("ogre_bruiser_smash_telegraph_debris.vpcf") > 0, "Frost Push must use native ogre_bruiser_smash_telegraph_debris")
  assert(env.countFx("ogre_bruiser_smash_telegraph_rocks.vpcf") > 0, "Frost Push must use native ogre_bruiser_smash_telegraph_rocks")
  assert(env.countFx("wisp_tether.vpcf") == 0, "Frost Push must NOT use stretched wisp_tether telegraph")
  env.advance(1.5)
  assert(env.countFx("ogre_bruiser_smash_ground_impact.vpcf") > 0, "Frost Push impact must pop ground_impact VFX")
  assert(mgr.bosses:executeAttack("ogre_brute", "four_fissures", { target = hero }, w, env.now) == true)
  env.advance(1.5)
  assert(env.countFx("earthshaker_fissure.vpcf") > 0, "Ogre fissures must instantiate earthshaker_fissure.vpcf")
  mgr:abort("ogre_polish_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0, "Ogre polish leaked FX or double-released")
 end

 do
  -- Jakiro: head mouth attachments attach_attack1 / attach_attack2 + clean sound stop
  local env = installEnv()
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(300, 0, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Jakiro = require("winter.bosses.jakiro")
  Jakiro.init()
  mgr:start("boss_jakiro", 1, env.now)
  local st = assert(mgr.active.jakiroState)
  st.boss._attachments.attach_attack1 = 1
  st.boss._attachments.attach_attack2 = 2
  st.boss._attachOrigins[1] = makeVec(111, 222, 333)
  st.boss._attachOrigins[2] = makeVec(444, 555, 666)
  env.resetFx()
  assert(Jakiro.castSweepingDualBreath(mgr, st, makeVec(300, 0, 128)) == true)
  env.advance(Jakiro.CFG.dualBreathWindup + 0.15)
  local sawFire, sawIce = false, false
  for _, c in ipairs(env.cpCalls) do
   if c.cp == 0 and c.val then
    if math.abs(c.val.x - 111) < 1e-3 and math.abs(c.val.y - 222) < 1e-3 then sawFire = true end
    if math.abs(c.val.x - 444) < 1e-3 and math.abs(c.val.y - 555) < 1e-3 then sawIce = true end
   end
  end
  assert(sawFire and sawIce, "Jakiro Dual Breath must originate from attach_attack1 and attach_attack2")
  st.boss:ForceKill(false)
  mgr:update(env.now)
  assert(env.hasSound(env.soundsStopped, Jakiro.ASSETS.soundBreath), "Jakiro death must stop sounds")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
  mgr:abort("jakiro_polish_done")
 end

 do
  -- Razor: ACT_DOTA_CAST_ABILITY_1 on Plasma Field, tracked FX, ArenaCfg orbit/zone, generator kill clears Static Link
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local bs = ArenaCfg.active().bossSpawns
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(bs.razorOrbitRadius, 0, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Razor = require("winter.bosses.razor")
  Razor.init()
  mgr:start("boss_razor", 1, env.now)
  local st = assert(mgr.active.razorState)
  assertNear(st.generators[1]:GetAbsOrigin().x, bs.razorOrbitRadius, 0.5, "Razor generator orbit must use ArenaCfg")
  env.resetFx()
  assert(Razor.castSyncedPlasmaField(mgr, st) == true)
  assert(st.boss:HasGesture(ACT_DOTA_CAST_ABILITY_1), "Razor Plasma Field must play ACT_DOTA_CAST_ABILITY_1")
  assert(env.countFx("razor_plasmafield.vpcf") == 9, "Expected 9 tracked Plasma Field rings")
  env.advance(Razor.CFG.plasmaWindup + Razor.CFG.plasmaContractTime + 0.1)
  assert(env.liveFxCount() == 8, "Only 8 generator zone rings should remain after Plasma Field ends")
  assert(Razor.castStaticLink(mgr, st, hero) == true)
  assert(env.liveFxCount() == 10, "Static Link tether + shield dome must add 2 tracked FX")
  local linkGen = st.activeLinks[1].caster
  linkGen:ForceKill(false)
  mgr:update(env.now)
  assert(env.liveFxCount() == 7, "Generator death must release both its zone ring and active Static Link FX")
  assert(linkGen:IsNull() or not linkGen:HasModifier("modifier_wc_razor_gen_channeling"))
  mgr:abort("razor_polish_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end

 do
  -- Mirror Copies: precache returns true, ArenaCfg.mirrorRingRadius, spawn VFX/sound, tint, tracked ringFx cleanup
  local env = installEnv()
  local ArenaCfg = require("winter.arena_cfg")
  local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr = makeMgr(env, { [0] = hero })
  local Mirror = require("winter.ai.mirror_copies")
  assert(Mirror.precache({}) == true, "Mirror.precache must return true")
  Mirror.init()
  env.resetFx()
  mgr:start("boss_mirror_copies", 1, env.now)
  local st = assert(mgr.active.mirrorState)
  assert(#st.copies == 0 and #st.pendingSpawns == 1, "Mirror Copy must wait for 1.0s anticipation lead-in")
  assert(env.countFx("teleport_start.vpcf") == 1, "Mirror Copy must spawn teleport_start.vpcf lead-in FX")
  env.advance(Mirror.CFG.spawnLeadInSec + 0.1)
  mgr:update(env.now)
  local copy = st.copies[1].entity
  local ringR = ArenaCfg.active().bossSpawns.mirrorRingRadius
  assertNear(copy:GetAbsOrigin():Length2D(), ringR, 0.5, "Mirror Copy must spawn at ArenaCfg.mirrorRingRadius")
  assert(copy._color ~= nil, "Mirror Copy must apply readable tint")
  assert(env.countFx("teleport_end.vpcf") == 1, "Mirror Copy spawn must play teleport_end.vpcf")
  assert(env.countFx("darkmoon_generic_aoe.vpcf") == 1, "Mirror Copy must attach readability ring FX")
  assert(env.hasSound(env.soundsEmitted, Mirror.ASSETS.soundSpawn), "Mirror Copy must emit spawn sound")
  copy:ForceKill(false)
  mgr:update(env.now)
  assert(env.liveFxCount() == 0, "Mirror Copy death must release its ring FX")
  mgr:abort("mirror_polish_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end
end

local M = {}
function M.run()
 local origG = snapshotTable(_G)
 local origLoaded = snapshotTable(package.loaded)
 local ok, err = pcall(runTests)
 restoreAll(origG, origLoaded)
 if not ok then error(err, 0) end
 print("[WC] check_pkg5_enigma_bosses passed (Enigma §10.1–10.5, Client-VM, Ogre/Jakiro/Razor/Mirror)")
 return true
end

if not pcall(debug.getlocal, 4, 1) then
 M.run()
end

return M
