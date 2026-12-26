-- Behavioral verification suite for Wave 5C Track 1 (Pkg5 §20.1, §20.2, §20.4):
--   (a) Ghosts — The Calling (Old Muerta Aspect, Pkg6 §5): muerta_calling_aoe + muerta_calling_aoe_indicator
--       live radius scaling up to maxRadius=3000, -15% MS slow (modifier_wc_calling_slow),
--       indefinite persistence while any live hero remains inside, 3.0s empty hold then 90 u/s shrink to 0,
--       spirit count growth (4->18) & damage/silence, alphaAura cleanup, and 100% FX/debuff cleanup on death/clear.
--   (b) Death Prophet — Spirit Siphon: death_prophet_spiritsiphon.vpcf CP0/CP1 attach_hitloc tether,
--       drain/heal & debuff, immediate idempotent cleanup on leash break, DP death, target death, and clear.
--   (c) Winged Encounter — Homing Wildkin Tornado: tornado_ambient.vpcf + npc_dota_enraged_wildkin_tornado,
--       dynamic smooth steering toward nearest live hero (including opposite-side relocation >1800 from ripper),
--       ArenaCfg.clampPointToCourt clamping, modifier_wc_tornado_cyclone landing guards (abort/dead caster/dispel/
--       cleared encounter), and 0 leaked FX/dummies/hazards on death/stun/clear.
--   (d) Strict Client-VM load check of winter/encounters/normal_modifiers.lua.
-- Exposes: return { run = run } and supports direct CLI execution via Lua 5.1 / LuaJIT.

local function snapshot(t)
 local s = {}
 for k, v in pairs(t) do s[k] = v end
 return s
end

local function restore(origG, origLoaded)
 for k in pairs(_G) do if origG[k] == nil then _G[k] = nil end end
 for k, v in pairs(origG) do _G[k] = v end
 for k in pairs(package.loaded) do if origLoaded[k] == nil then package.loaded[k] = nil end end
 for k, v in pairs(origLoaded) do package.loaded[k] = v end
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
  },
 }
 return setmetatable(v, mt)
end

local function buildEnv()
 local now = 10.0
 local nextFxId = 1
 local nextEntId = 1
 local nextTimerId = 1
 local createdFx = {}      -- id -> { path, attach, owner, cps={}, entBinds={}, destroyed=false, released=false }
 local doubleDestroy = {}
 local doubleRelease = {}
 local timers = {}         -- name -> { fn, at }
 local damageLog = {}
 local spawnedUnits = {}   -- list of units created by CreateUnitByName
 local removedUnits = {}   -- unit -> true
 local soundsPlayed = {}
 local soundsStopped = {}
 local allUnits = {}
 local hazards = {}

 local persistentPaths = {
  ["particles/units/heroes/hero_muerta/muerta_calling_aoe.vpcf"] = true,
  ["particles/units/heroes/hero_muerta/muerta_calling_aoe_indicator.vpcf"] = true,
  ["particles/units/heroes/hero_muerta/muerta_calling_run_model.vpcf"] = true,
  ["particles/units/heroes/hero_muerta/muerta_calling_trail.vpcf"] = true,
  ["particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf"] = true,
  ["particles/units/heroes/hero_lycan/lycan_howl_buff.vpcf"] = true,
  ["particles/neutral_fx/tornado_ambient.vpcf"] = true,
 }

 local function countActiveFx(pathFilter)
  local n = 0
  for _, rec in pairs(createdFx) do
   local isLeaked = (not rec.released) or (persistentPaths[rec.path] and not rec.destroyed)
   if isLeaked and (not pathFilter or rec.path == pathFilter) then
    n = n + 1
   end
  end
  return n
 end

 local function countFxByPath(path)
  local n = 0
  for _, rec in pairs(createdFx) do
   if rec.path == path then n = n + 1 end
  end
  return n
 end

 local function findActiveFxByPath(path)
  for _, rec in pairs(createdFx) do
   if rec.path == path and not rec.destroyed then return rec end
  end
  return nil
 end

 local function makeModifier(name, parent, caster, ability, kv)
  local cls = _G[name]
  local m = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _kv = kv or {},
   _null = false,
   _duration = (kv and tonumber(kv.duration)) or -1,
   _createdAt = now,
   _endAt = ((kv and tonumber(kv.duration)) and (kv.duration > 0)) and (now + tonumber(kv.duration)) or nil,
   _stacks = 0,
  }
  if cls then setmetatable(m, { __index = cls }) end
  function m:GetName() return self._name end
  function m:GetParent() return self._parent end
  function m:GetCaster() return self._caster end
  function m:GetAbility() return self._ability end
  function m:GetDuration() return self._duration end
  function m:GetRemainingTime()
   if not self._endAt then return -1 end
   return math.max(0, self._endAt - now)
  end
  function m:IsNull() return self._null end
  function m:SetStackCount(n) self._stacks = n end
  function m:GetStackCount() return self._stacks end
  function m:Destroy()
   if self._null then return end
   self._null = true
   if self._parent and self._parent._mods then self._parent._mods[self._name] = nil end
   if self.OnDestroy then self:OnDestroy() end
  end
  if m.OnCreated then m:OnCreated(kv or {}) end
  return m
 end

 local function makeAbility(name)
  local a = { _name = name, _level = 1, _cdUntil = 0 }
  function a:GetAbilityName() return self._name end
  function a:GetLevel() return self._level end
  function a:SetLevel(l) self._level = l end
  function a:IsFullyCastable() return now >= self._cdUntil end
  function a:StartCooldown(d) self._cdUntil = now + (d or 0) end
  function a:EndCooldown() self._cdUntil = 0 end
  function a:RefreshCharges() end
  return a
 end

 local function makeUnit(name, pos, teamNum, isHero)
  local id = nextEntId
  nextEntId = nextEntId + 1
  local u = {
   _id = id,
   _name = name,
   _pos = pos or makeVec(0, 0, 128),
   _fwd = makeVec(1, 0, 0),
   _team = teamNum or 3,
   _isHero = isHero == true,
   _alive = true,
   _null = false,
   _hp = isHero and 2000 or 1200,
   _maxHp = isHero and 2000 or 1200,
   _stunned = false,
   _silenced = false,
   _hexed = false,
   _channeling = false,
   _mods = {},
   _abilities = {},
   _removedAbilities = {},
   _scale = 1.0,
   wc = nil,
   captain = false,
   nextSpell = 0,
  }
  function u:entindex() return self._id end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsRealHero() return self._isHero end
  function u:IsIllusion() return false end
  function u:IsInvulnerable() return false end
  function u:IsStunned() return self._stunned end
  function u:IsSilenced() return self._silenced end
  function u:IsHexed() return self._hexed end
  function u:IsChanneling() return self._channeling end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return self._fwd end
  function u:SetForwardVector(f) self._fwd = makeVec(f.x, f.y, f.z) end
  function u:FaceTowards() end
  function u:Stop() end
  function u:StartGesture() end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return math.floor(100 * self._hp / math.max(1, self._maxHp)) end
  function u:Heal(amt) if self:IsAlive() then self._hp = math.min(self._maxHp, self._hp + (amt or 0)) end end
  function u:SetModelScale(sc) self._scale = sc end
  function u:GetModelScale() return self._scale end
  function u:EmitSound(s) soundsPlayed[#soundsPlayed + 1] = { unit = self, sound = s } end
  function u:StopSound(s) soundsStopped[#soundsStopped + 1] = { unit = self, sound = s } end
  function u:GetAbilityCount() return #self._abilities end
  function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
  function u:AddAbility(an) local a = makeAbility(an) self._abilities[#self._abilities + 1] = a return a end
  function u:HasAbility(an)
   for _, a in ipairs(self._abilities) do if a._name == an then return true end end
   return false
  end
  function u:FindAbilityByName(an)
   for _, a in ipairs(self._abilities) do if a._name == an then return a end end
   return nil
  end
  function u:RemoveAbility(an)
   for i = #self._abilities, 1, -1 do
    if self._abilities[i]._name == an then
     table.remove(self._abilities, i)
     self._removedAbilities[an] = true
    end
   end
  end
  function u:AddNewModifier(caster, ability, modName, kv)
   local existing = self._mods[modName]
   if existing and not existing:IsNull() then
    if kv and kv.duration then
     existing._duration = tonumber(kv.duration)
     existing._endAt = (existing._duration > 0) and (now + existing._duration) or nil
    end
    existing._caster = caster
    return existing
   end
   local m = makeModifier(modName, self, caster, ability, kv)
   self._mods[modName] = m
   return m
  end
  function u:FindModifierByName(modName)
   local m = self._mods[modName]
   if m and not m:IsNull() then return m end
   return nil
  end
  function u:HasModifier(modName) return self:FindModifierByName(modName) ~= nil end
  function u:RemoveModifierByName(modName)
   local m = self._mods[modName]
   if m and not m:IsNull() then m:Destroy() end
  end
  allUnits[#allUnits + 1] = u
  return u
 end

 local modeEnt = {
  SetContextThink = function(_, name, fn, delay)
   timers[name] = { fn = fn, at = now + (delay or 0) }
  end,
 }

 _G.class = function() return {} end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.Vector = makeVec
 _G.GetGroundPosition = function(v) return makeVec(v.x, v.y, 128) end
 _G.DoUniqueString = function(prefix)
  local id = nextTimerId
  nextTimerId = nextTimerId + 1
  return (prefix or "u") .. "_" .. tostring(id)
 end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
 _G.FIND_CLOSEST = 1
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_POINT_FOLLOW = 2
 _G.PATTACH_OVERHEAD_FOLLOW = 3
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PURE = 4
 _G.ACT_DOTA_CAST_ABILITY_2 = 1502
 _G.ACT_DOTA_CAST_ABILITY_3 = 1503
 _G.ACT_DOTA_CHANNEL_ABILITY_1 = 1511
 _G.ACT_DOTA_FLAIL = 1520
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 1
 _G.MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 2
 _G.MODIFIER_PROPERTY_VISUAL_Z_DELTA = 3
 _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 4
 _G.MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE = 5
 _G.MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS = 6
 _G.MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE = 7
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 8
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 9
 _G.MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = 10
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 11
 _G.MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING = 12
 _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 13
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT = 14
 _G.MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS = 15
 _G.MODIFIER_PROPERTY_ATTACK_RANGE_BONUS = 16
 _G.MODIFIER_PROPERTY_MODEL_SCALE = 17
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 100
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 101
 _G.MODIFIER_STATE_STUNNED = 200
 _G.MODIFIER_STATE_SILENCED = 201
 _G.MODIFIER_STATE_MUTED = 202
 _G.MODIFIER_STATE_INVULNERABLE = 203
 _G.MODIFIER_STATE_ROOTED = 204
 _G.MODIFIER_STATE_DISARMED = 205
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 206
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 207
 _G.MODIFIER_STATE_UNSELECTABLE = 208
 _G.MODIFIER_STATE_ATTACK_IMMUNE = 209
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 210
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 211
 _G.LinkLuaModifier = function() end
 _G.PrecacheResource = function() end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheModel = function() end
 _G.RollPercentage = function() return false end
 _G.EmitSoundOnLocationWithCaster = function() end

 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   local id = nextFxId
   nextFxId = nextFxId + 1
   createdFx[id] = { id = id, path = path, attach = attach, owner = owner, cps = {}, entBinds = {}, destroyed = false, released = false }
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   local rec = createdFx[id]
   if rec then rec.cps[cp] = val end
  end,
  SetParticleControlForward = function() end,
  SetParticleControlEnt = function(_, id, cp, ent, attach, bone, pos, boolVal)
   local rec = createdFx[id]
   if rec then rec.entBinds[cp] = { ent = ent, attach = attach, bone = bone, pos = pos, lock = boolVal } end
  end,
  DestroyParticle = function(_, id)
   local rec = createdFx[id]
   if not rec then doubleDestroy[#doubleDestroy + 1] = id return end
   if rec.destroyed then doubleDestroy[#doubleDestroy + 1] = id end
   rec.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local rec = createdFx[id]
   if not rec then doubleRelease[#doubleRelease + 1] = id return end
   if rec.released then doubleRelease[#doubleRelease + 1] = id end
   rec.released = true
  end,
 }

 _G.CreateUnitByName = function(unitName, pos, _, _, _, teamNum)
  local u = makeUnit(unitName, pos, teamNum, false)
  if unitName == "npc_dota_enraged_wildkin_tornado" then
   u:AddAbility("tornado_tempest")
  end
  spawnedUnits[#spawnedUnits + 1] = u
  return u
 end

 _G.UTIL_Remove = function(u)
  if u and not u._null then
   u._null = true
   u._alive = false
   removedUnits[u] = true
  end
 end

 _G.ApplyDamage = function(spec)
  damageLog[#damageLog + 1] = spec
  if spec.victim and spec.victim:IsAlive() then
   spec.victim._hp = math.max(0, spec.victim._hp - (spec.damage or 0))
  end
  return spec.damage or 0
 end

 _G.FindUnitsInRadius = function(teamNum, origin, _, radius)
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() and u:GetTeamNumber() ~= teamNum and u:IsRealHero() then
    if radius < 0 or (u:GetAbsOrigin() - origin):Length2D() <= radius then
     out[#out + 1] = u
    end
   end
  end
  return out
 end

 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return modeEnt end,
  WinterEncounters = {
   active = { id = "winged", active = true },
   arena = { center = makeVec(0, 0, 128), foes = {} },
   team = {},
   getState = function(self) return self.active end,
   trackTimer = function() end,
   objects = {
    updateHazard = function(_, id, patch)
     if hazards[id] then
      for k, v in pairs(patch) do hazards[id][k] = v end
     end
    end,
   },
   registerHazard = function(_, spec)
    local id = spec.id or ("hz_" .. tostring(nextTimerId))
    nextTimerId = nextTimerId + 1
    local h = { id = id, kind = spec.kind, pos = spec.pos, radius = spec.radius }
    hazards[id] = h
    return h
   end,
   removeHazard = function(_, id) hazards[id] = nil end,
  },
 }

 -- Minimal stubs for winter.roster / winter.wardrobe / winter.pack_common used inside combat.lua
 package.loaded["winter.roster"] = {
  timeRate = function() return 1 end,
  redirect = function() return nil end,
 }
 package.loaded["winter.wardrobe"] = {
  equip = function() end,
 }
 package.loaded["winter.arena"] = { aiPaused = false }

 -- Clear target modules so each run loads fresh code
 for _, modName in ipairs({ "winter.combat", "winter.encounters.normal_modifiers", "winter.encounters.winged", "winter.arena_cfg" }) do
  package.loaded[modName] = nil
 end

 local function expireModifiers()
  for _, u in ipairs(allUnits) do
   local list = {}
   for name, m in pairs(u._mods) do
    if m and not m:IsNull() and m._endAt and now >= m._endAt then
     list[#list + 1] = m
    end
   end
   for _, m in ipairs(list) do m:Destroy() end
  end
 end

 local function advance(dt, step)
  local inc = step or 0.05
  local target = now + dt
  while now < target - 1e-9 do
   now = math.min(target, now + inc)
   expireModifiers()
   local due = {}
   for k, rec in pairs(timers) do
    if rec.at <= now + 1e-9 then due[#due + 1] = k end
   end
   for _, k in ipairs(due) do
    local rec = timers[k]
    if rec then
     local nxt = rec.fn()
     if nxt then rec.at = now + nxt else timers[k] = nil end
    end
   end
  end
 end

 return {
  getTime = function() return now end,
  setTime = function(t) now = t expireModifiers() end,
  advance = advance,
  expireModifiers = expireModifiers,
  makeUnit = makeUnit,
  createdFx = createdFx,
  countActiveFx = countActiveFx,
  countFxByPath = countFxByPath,
  findActiveFxByPath = findActiveFxByPath,
  doubleDestroy = doubleDestroy,
  doubleRelease = doubleRelease,
  damageLog = damageLog,
  spawnedUnits = spawnedUnits,
  removedUnits = removedUnits,
  soundsPlayed = soundsPlayed,
  soundsStopped = soundsStopped,
  hazards = hazards,
  allUnits = allUnits,
  resetLogs = function()
   for i = #damageLog, 1, -1 do damageLog[i] = nil end
   for i = #soundsPlayed, 1, -1 do soundsPlayed[i] = nil end
   for i = #soundsStopped, 1, -1 do soundsStopped[i] = nil end
  end,
  hasSoundStopped = function(unit, soundName)
   for _, s in ipairs(soundsStopped) do
    if (not unit or s.unit == unit) and s.sound == soundName then return true end
   end
   return false
  end,
  hasSoundPlayed = function(unit, soundName)
   for _, s in ipairs(soundsPlayed) do
    if (not unit or s.unit == unit) and s.sound == soundName then return true end
   end
   return false
  end,
 }
end

local function testCallingAndAlpha(env)
 local Mods = require("winter.encounters.normal_modifiers")
 local Combat = require("winter.combat")
 Mods.init()
 Combat.init()

 local dp = env.makeUnit("npc_winter_prophet", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 dp:AddAbility("death_prophet_spirit_siphon")
 Combat.setup(dp, "prophet")
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, true)
 local team = { [0] = hero }

 -- Cast The Calling
 local ok, msg = Combat.forceZone(dp, hero)
 assert(ok, "forceZone should succeed: " .. tostring(msg))
 assert(#Combat.zones == 1, "Expected 1 active calling zone")
 local z = Combat.zones[1]
 assert(z.r == 340, "Initial calling radius should be 340, got " .. tostring(z.r))

 local aoeFx = env.findActiveFxByPath("particles/units/heroes/hero_muerta/muerta_calling_aoe.vpcf")
 local indFx = env.findActiveFxByPath("particles/units/heroes/hero_muerta/muerta_calling_aoe_indicator.vpcf")
 assert(aoeFx ~= nil, "The Calling must create muerta_calling_aoe.vpcf")
 assert(indFx ~= nil, "The Calling must create muerta_calling_aoe_indicator.vpcf")

 -- Hero stays inside: verify -15% slow, indefinite persistence (>9s), expansion up to EXACTLY 3000, and live CP1 sync
 local baseTime = env.getTime()
 for step = 1, 80 do
  env.setTime(baseTime + step * 0.5)
  Combat.tick(team, env.getTime())
  if step == 1 then
   local slowMod = hero:FindModifierByName("modifier_wc_calling_slow")
   assert(slowMod ~= nil, "Hero inside The Calling must receive modifier_wc_calling_slow")
   assert(slowMod:IsDebuff() == true, "modifier_wc_calling_slow must be a debuff")
   assert(slowMod:GetModifierMoveSpeedBonus_Percentage() == -15,
    "The Calling slow must be -15%, got " .. tostring(slowMod:GetModifierMoveSpeedBonus_Percentage()))
  end
  if step == 24 then -- +12s: well beyond old 9s fixed expiry
   assert(#Combat.zones == 1, "The Calling must persist past 9s while a live hero remains inside")
   assert(z.r > 740, "The Calling must expand beyond old 740 limit, got " .. tostring(z.r))
  end
 end

 local ArenaCfg = require("winter.arena_cfg")
 local wantMaxR = math.min(3000, ArenaCfg.courtLimit())
 local wantMaxSpirits = math.min(18, 4 + math.floor((wantMaxR - 340) / 190))
 assert(#Combat.zones == 1, "The Calling must still be active at +40s while hero stays inside")
 assert(z.r == wantMaxR, "The Calling must clamp cleanly to min(3000, courtLimit())=" .. tostring(wantMaxR) .. ", got " .. tostring(z.r))
 assert(aoeFx.cps[1] and math.abs(aoeFx.cps[1].x - wantMaxR) < 0.01, "aoe FX CP1 must track live clamped maxR")
 assert(indFx.cps[1] and math.abs(indFx.cps[1].x - wantMaxR) < 0.01, "indicator FX CP1 must track live clamped maxR")
 assert(#z.spirits == wantMaxSpirits, "Expected spirit count to scale up to " .. tostring(wantMaxSpirits) .. " at r=" .. tostring(wantMaxR) .. ", got " .. tostring(#z.spirits))

 -- Simulate spirit silence + unrelated silence from another caster
 local otherBoss = env.makeUnit("npc_winter_blood", makeVec(500, 0, 128), DOTA_TEAM_BADGUYS, false)
 local hero2 = env.makeUnit("npc_dota_hero_crystal_maiden", makeVec(100, 50, 128), DOTA_TEAM_GOODGUYS, true)
 hero2:AddNewModifier(otherBoss, nil, "modifier_silence", { duration = 5 })
 hero:AddNewModifier(dp, nil, "modifier_silence", { duration = 5 })
 z.silencedHeroes[hero] = true
 z.slowedHeroes[hero2] = true
 z.silencedHeroes[hero2] = true -- should NOT strip hero2's unrelated silence!

 -- Hero exits zone: slow removed immediately, zone holds emptyFade (3.0s) before shrinking at 90 u/s until gone!
 hero:SetAbsOrigin(makeVec(3500, 0, 128))
 hero2:SetAbsOrigin(makeVec(3500, 50, 128))
 local exitTime = env.getTime() + 0.1
 env.setTime(exitTime)
 Combat.tick(team, exitTime)
 assert(not hero:HasModifier("modifier_wc_calling_slow"), "Slow must be removed immediately when hero exits")
 assert(#Combat.zones == 1, "Zone should remain active during emptyFade hold")

 env.setTime(exitTime + 1.5)
 Combat.tick(team, env.getTime())
 assert(#Combat.zones == 1, "Zone should still be holding at +1.5s after exit")
 assert(z.r == wantMaxR, "Zone radius should hold during emptyFade=3.0s before shrinking, got " .. tostring(z.r))

 -- Re-enter before emptyFade expires -> countdown resets and zone persists again!
 hero:SetAbsOrigin(makeVec(100, 0, 128))
 env.setTime(exitTime + 2.0)
 Combat.tick(team, env.getTime())
 assert(z.emptySince == nil and z.ends == nil and not z.shrinking, "Re-entering before emptyFade must reset timer")

 env.setTime(exitTime + 6.0)
 Combat.tick(team, env.getTime())
 assert(#Combat.zones == 1, "Zone must persist after re-entry beyond previous emptyFade deadline")

 -- Exit for full emptyFade (3.0s) -> holds 3s, then shrinks at 90 u/s until radius <= 0 and cleans 100% of FX + sound + calling silence
 hero:AddNewModifier(dp, nil, "modifier_silence", { duration = 60 })
 hero2:AddNewModifier(otherBoss, nil, "modifier_silence", { duration = 60 })
 z.silencedHeroes[hero] = true
 z.silencedHeroes[hero2] = true -- should NOT strip hero2's unrelated silence!
 hero:SetAbsOrigin(makeVec(3600, 0, 128))
 local exit2 = env.getTime() + 0.1
 env.setTime(exit2)
 Combat.tick(team, exit2)
 env.setTime(exit2 + 2.5)
 Combat.tick(team, env.getTime())
 assert(#Combat.zones == 1 and z.r == wantMaxR, "Zone must still hold at +2.5s empty")
 env.setTime(exit2 + 3.0)
 Combat.tick(team, env.getTime())
 assert(#Combat.zones == 1 and z.r == wantMaxR and z.shrinking == true, "Zone must start shrinking at +3.0s empty")
 env.setTime(exit2 + 13.0)
 Combat.tick(team, env.getTime())
 assert(#Combat.zones == 1 and math.abs(z.r - (wantMaxR - 900)) < 0.01, "Zone must shrink at 90 u/s (expected " .. tostring(wantMaxR - 900) .. ", got " .. tostring(z.r) .. ")")
 for step = 1, 50 do
  env.setTime(exit2 + 13.0 + step * 0.5)
  Combat.tick(team, env.getTime())
  if #Combat.zones == 0 then break end
 end
 assert(#Combat.zones == 0, "The Calling must disappear cleanly once shrunk to 0")
 assert(aoeFx.destroyed and aoeFx.released, "aoe FX must be destroyed & released on expiry")
 assert(indFx.destroyed and indFx.released, "indicator FX must be destroyed & released on expiry")
 assert(env.hasSoundStopped(dp, "Hero_Muerta.Revenants"), "Calling loop sound must stop on expiry")
 assert(not hero:HasModifier("modifier_silence"), "Calling silence from DP must be stripped on cleanup")
 assert(hero2:HasModifier("modifier_silence"), "Unrelated silence from another caster must NOT be stripped")
 assert(env.countActiveFx("particles/units/heroes/hero_muerta/muerta_calling_run_model.vpcf") == 0, "0 leaked spirit FX")
 assert(env.countActiveFx("particles/units/heroes/hero_muerta/muerta_calling_trail.vpcf") == 0, "0 leaked spirit trail FX")

 -- Calling cleanup on C.clear() while hero is inside
 hero:SetAbsOrigin(makeVec(0, 0, 128))
 Combat.forceZone(dp, hero)
 env.setTime(env.getTime() + 0.2)
 Combat.tick(team, env.getTime())
 assert(hero:HasModifier("modifier_wc_calling_slow"))
 Combat.clear()
 assert(#Combat.zones == 0, "C.clear() must clear all calling zones")
 assert(not hero:HasModifier("modifier_wc_calling_slow"), "C.clear() must strip calling slow from heroes")
 assert(env.countActiveFx() == 0, "C.clear() must leave 0 leaked FX after Calling")

 -- Alpha wolf aura FX & pack buff cleanup on alpha death and C.clear()
 local alpha = env.makeUnit("npc_winter_alpha", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 local pup = env.makeUnit("npc_winter_wolf", makeVec(100, 0, 128), DOTA_TEAM_BADGUYS, false)
 Combat.setup(alpha, "alpha")
 local alphaFx = env.findActiveFxByPath("particles/units/heroes/hero_lycan/lycan_howl_buff.vpcf")
 assert(alphaFx ~= nil, "Alpha wolf must create tracked alphaAura FX")
 Combat.order(alpha, hero, 200, { alpha, pup })
 assert(pup:HasModifier("modifier_wc_pack"), "Nearby wolf must gain modifier_wc_pack")
 alpha._alive = false
 env.setTime(env.getTime() + 0.1)
 Combat.tick(team, env.getTime())
 assert(alphaFx.destroyed and alphaFx.released, "Alpha wolf death must destroy & release alphaAura FX")
 Combat.clear()
 assert(not pup:HasModifier("modifier_wc_pack"), "C.clear() must remove modifier_wc_pack from buffed wolves")
 assert(#env.doubleDestroy == 0 and #env.doubleRelease == 0, "0 double-destroy/release in Calling & Alpha test")
end

local function testSpiritSiphon(env)
 local Mods = require("winter.encounters.normal_modifiers")
 local Combat = require("winter.combat")
 Mods.init()
 Combat.init()
 env.resetLogs()

 local dp = env.makeUnit("npc_winter_prophet", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 dp:AddAbility("death_prophet_spirit_siphon")
 dp.captain = true
 dp.wc = "prophet"
 dp.nextSpell = env.getTime() + 999
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(250, 0, 128), DOTA_TEAM_GOODGUYS, true)
 local team = { [0] = hero }

 -- 1. Leash break cleanup
 Combat.order(dp, hero, 250, { dp })
 assert(#Combat.siphons == 1, "C.order must start Spirit Siphon when hero is inside siphonRange")
 local sfx1 = env.findActiveFxByPath("particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf")
 assert(sfx1 ~= nil, "Spirit Siphon must create death_prophet_spiritsiphon.vpcf")
 assert(sfx1.attach == PATTACH_ABSORIGIN_FOLLOW and sfx1.owner == dp, "Spirit Siphon must attach via PATTACH_ABSORIGIN_FOLLOW on DP")
 assert(sfx1.entBinds[0] and sfx1.entBinds[0].ent == dp and sfx1.entBinds[0].attach == PATTACH_POINT_FOLLOW and sfx1.entBinds[0].bone == "attach_hitloc",
  "Siphon CP0 must attach to DP attach_hitloc via PATTACH_POINT_FOLLOW")
 assert(sfx1.entBinds[1] and sfx1.entBinds[1].ent == hero and sfx1.entBinds[1].attach == PATTACH_POINT_FOLLOW and sfx1.entBinds[1].bone == "attach_hitloc",
  "Siphon CP1 must attach to target hero attach_hitloc via PATTACH_POINT_FOLLOW")
 assert(sfx1.cps[5] and math.abs(sfx1.cps[5].x - 5.0) < 1e-4, "Siphon CP5 must set 5.0s duration")
 assert(sfx1.cps[11] and sfx1.cps[11].x == 1, "Siphon CP11 must be initialized to Vector(1,0,0)")
 assert(hero:HasModifier("modifier_wc_spirit_siphon_slow"), "Target must receive modifier_wc_spirit_siphon_slow")
 assert(hero:FindModifierByName("modifier_wc_spirit_siphon_slow"):GetModifierMoveSpeedBonus_Percentage() == -15)

 -- Tick once -> verify drain damage & DP heal
 dp._hp = dp._maxHp - 500
 local prevHeroHp = hero._hp
 local prevDpHp = dp._hp
 env.setTime(env.getTime() + 0.3)
 Combat.tick(team, env.getTime())
 assert(hero._hp < prevHeroHp and dp._hp > prevDpHp, "Spirit Siphon must drain target and heal DP")

 -- Move target beyond max leash (700) -> immediate cleanup
 hero:SetAbsOrigin(makeVec(900, 0, 128))
 env.setTime(env.getTime() + 0.1)
 Combat.tick(team, env.getTime())
 assert(#Combat.siphons == 0, "Siphon must terminate immediately on leash break")
 assert(sfx1.destroyed and sfx1.released, "Siphon FX must be destroyed & released on leash break")
 assert(not hero:HasModifier("modifier_wc_spirit_siphon_slow"), "Siphon debuff must be removed on leash break")
 assert(env.hasSoundStopped(hero, "Hero_DeathProphet.SpiritSiphon.Target"), "Siphon sound must stop on leash break")

 -- 2. DP death cleanup
 hero:SetAbsOrigin(makeVec(200, 0, 128))
 local ok2 = Combat.forceCaptainSpell(dp, hero)
 assert(ok2 and #Combat.siphons == 1)
 local sfx2 = env.findActiveFxByPath("particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf")
 dp._alive = false
 env.setTime(env.getTime() + 0.1)
 Combat.tick(team, env.getTime())
 assert(#Combat.siphons == 0 and sfx2.destroyed and sfx2.released and not hero:HasModifier("modifier_wc_spirit_siphon_slow"),
  "DP death must immediately clean siphon FX and debuff")

 -- 3. Target death cleanup
 dp._alive = true
 local ok3 = Combat.forceCaptainSpell(dp, hero)
 assert(ok3 and #Combat.siphons == 1)
 local sfx3 = env.findActiveFxByPath("particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf")
 hero._alive = false
 env.setTime(env.getTime() + 0.1)
 Combat.tick(team, env.getTime())
 assert(#Combat.siphons == 0 and sfx3.destroyed and sfx3.released,
  "Target death must immediately clean siphon FX")

 -- 4. Wave clear (C.clear) cleanup
 hero._alive = true
 local ok4 = Combat.forceCaptainSpell(dp, hero)
 assert(ok4 and #Combat.siphons == 1)
 local sfx4 = env.findActiveFxByPath("particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf")
 Combat.clear()
 assert(#Combat.siphons == 0 and sfx4.destroyed and sfx4.released and not hero:HasModifier("modifier_wc_spirit_siphon_slow"),
  "C.clear() must immediately clean siphon FX and debuff")
 assert(env.countActiveFx() == 0, "0 leaked FX after Spirit Siphon tests")
 assert(#env.doubleDestroy == 0 and #env.doubleRelease == 0, "0 double-destroy/release in Spirit Siphon test")
end

local function testWingedTornado(env)
 local Mods = require("winter.encounters.normal_modifiers")
 local Winged = require("winter.encounters.winged")
 local ArenaCfg = require("winter.arena_cfg")
 Mods.init()
 Winged.clearAll()
 env.resetLogs()

 GameRules.WinterEncounters.active = { id = "winged", active = true }
 local ripper = env.makeUnit("npc_winter_wildwing_ripper", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(600, 0, 128), DOTA_TEAM_GOODGUYS, true)
 GameRules.WinterEncounters.team = { [0] = hero }

 local ok, msg = Winged.castTornado(ripper)
 assert(ok, "castTornado should succeed: " .. tostring(msg))
 local rec = Winged.runtime.tornadoes[ripper]
 assert(rec ~= nil, "Tornado record should exist")
 local dummy1 = rec.dummy
 local fx = env.findActiveFxByPath("particles/neutral_fx/tornado_ambient.vpcf")
 assert(fx ~= nil, "Winged Tornado must use native particles/neutral_fx/tornado_ambient.vpcf")
 assert(env.countFxByPath("particles/units/heroes/hero_invoker/invoker_tornado.vpcf") == 0,
  "Winged Tornado must NOT use invoker_tornado.vpcf")
 assert(rec.dummy ~= nil and rec.dummy:GetUnitName() == "npc_dota_enraged_wildkin_tornado",
  "Winged Tornado must spawn npc_dota_enraged_wildkin_tornado dummy")
 assert(rec.dummy._removedAbilities["tornado_tempest"] == true,
  "Native tornado_tempest ability must be stripped from helper dummy")
 assert(rec.dummy:HasModifier("modifier_wc_enc_helper_fly"),
  "Tornado dummy must carry modifier_wc_enc_helper_fly")

 -- Verify dynamic homing steering even when hero relocates to opposite side (>1800 from ripper!)
 env.advance(0.5, 0.05)
 assert(rec.pos.x > 60, "Tornado should initially steer toward hero at +X, got x=" .. tostring(rec.pos.x))
 hero:SetAbsOrigin(makeVec(-2000, 0, 128))
 local distBeforeReloc = (hero:GetAbsOrigin() - makeVec(rec.pos.x, rec.pos.y, 128)):Length2D()
 env.advance(1.5, 0.05)
 local distAfterReloc = (hero:GetAbsOrigin() - makeVec(rec.pos.x, rec.pos.y, 128)):Length2D()
 assert(distAfterReloc < distBeforeReloc - 100,
  string.format("Tornado must turn around and home toward hero relocated to opposite side (before=%.1f after=%.1f)", distBeforeReloc, distAfterReloc))

 -- Verify ArenaCfg clamping (current_6000)
 local lim6000 = ArenaCfg.courtLimit()
 hero:SetAbsOrigin(makeVec(-5000, 0, 128))
 rec.pos = { x = -lim6000 + 20, y = 0, z = 128 }
 rec.heading = { x = -1, y = 0, z = 0 }
 rec.endsAt = env.getTime() + 5.0
 env.advance(0.5, 0.05)
 assert(rec.pos.x >= -lim6000 - 0.01, "Tornado must clamp to ArenaCfg.courtLimit()=" .. tostring(lim6000) .. ", got x=" .. tostring(rec.pos.x))

 -- Verify ArenaCfg scaling under enlarged_9000 (then restore current_6000)
 local okScale, errScale = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local lim9000 = ArenaCfg.courtLimit()
  assert(lim9000 > lim6000)
  rec.pos = { x = -lim9000 + 20, y = 0, z = 128 }
  rec.endsAt = env.getTime() + 5.0
  env.advance(0.5, 0.05)
  assert(rec.pos.x >= -lim9000 - 0.01, "Tornado must clamp to enlarged_9000 limit=" .. tostring(lim9000))
 end)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 assert(okScale, errScale)

 -- Verify cyclone landing guards:
 -- (1) Abort via Winged.clearAll() -> 0 phantom damage, 0 leaked FX/dummies/hazards
 rec.pos = { x = 0, y = 0, z = 128 }
 hero:SetAbsOrigin(makeVec(0, 0, 128))
 env.advance(0.1, 0.05)
 assert(hero:HasModifier("modifier_wc_tornado_cyclone"), "Hero inside tornado must be lifted into cyclone")
 env.resetLogs()
 Winged.clearAll()
 assert(not hero:HasModifier("modifier_wc_tornado_cyclone"), "Winged.clearAll() must clear cyclone modifier")
 assert(#env.damageLog == 0, "Aborted cyclone on clearAll MUST deal 0 phantom damage")
 assert(fx.destroyed and fx.released, "Tornado FX must be destroyed & released on clearAll")
 assert(env.removedUnits[dummy1] == true and rec.dummy == nil, "Tornado dummy must be removed and cleared on clearAll")
 assert(next(env.hazards) == nil, "Tornado hazard must be removed on clearAll")

 -- (2) Dead caster mid-cyclone -> 0 phantom damage + tornado destroyed immediately
 GameRules.WinterEncounters.active = { id = "winged", active = true }
 local ripper2 = env.makeUnit("npc_winter_wildwing_ripper", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 hero:SetAbsOrigin(makeVec(0, 0, 128))
 Winged.castTornado(ripper2)
 local rec2 = Winged.runtime.tornadoes[ripper2]
 local dummy2 = rec2.dummy
 local fx2 = rec2.fx
 env.advance(0.1, 0.05)
 assert(hero:HasModifier("modifier_wc_tornado_cyclone"))
 env.resetLogs()
 ripper2._alive = false
 env.advance(0.1, 0.05)
 assert(Winged.runtime.tornadoes[ripper2] == nil, "Ripper death must destroy tornado")
 assert(env.createdFx[fx2].destroyed and env.createdFx[fx2].released, "Ripper death must destroy tornado FX")
 assert(env.removedUnits[dummy2] == true and rec2.dummy == nil, "Ripper death must remove and clear tornado dummy")
 env.advance(2.0, 0.1) -- cyclone naturally ends while ripper is dead
 assert(#env.damageLog == 0, "Cyclone with dead caster MUST deal 0 phantom fall damage")

 -- (3) Early dispel -> 0 phantom damage
 local ripper3 = env.makeUnit("npc_winter_wildwing_ripper", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
 local cmod = hero:AddNewModifier(ripper3, nil, "modifier_wc_tornado_cyclone", { duration = 1.7, damage = 135 })
 env.resetLogs()
 env.setTime(env.getTime() + 0.5)
 cmod:Destroy()
 assert(#env.damageLog == 0, "Dispelled cyclone before landing MUST deal 0 phantom damage")

 -- (4) Cleared encounter -> 0 phantom damage
 GameRules.WinterEncounters.active = { id = "winged", active = true }
 hero:AddNewModifier(ripper3, nil, "modifier_wc_tornado_cyclone", { duration = 1.7, damage = 135 })
 env.resetLogs()
 GameRules.WinterEncounters.active = nil
 env.advance(1.8, 0.1)
 assert(#env.damageLog == 0, "Cyclone destroyed after encounter cleared MUST deal 0 phantom damage")

 -- (5) Natural landing (live caster, active winged encounter, full duration) -> EXACT 135 damage!
 GameRules.WinterEncounters.active = { id = "winged", active = true }
 env.resetLogs()
 hero:AddNewModifier(ripper3, nil, "modifier_wc_tornado_cyclone", { duration = 1.7, damage = 135 })
 env.advance(1.75, 0.05)
 assert(#env.damageLog == 1 and env.damageLog[1].damage == 135,
  "Natural cyclone landing with live caster must deal 135 magical damage")

 assert(env.countActiveFx() == 0, "0 leaked FX after Winged tornado tests")
 assert(#env.doubleDestroy == 0 and #env.doubleRelease == 0, "0 double-destroy/release in Winged tornado test")
end

local function testClientVmNormalModifiers()
 local origG = snapshot(_G)
 local origLoaded = snapshot(package.loaded)
 local ok, err = pcall(function()
  for k in pairs(package.loaded) do
   if k == "winter.encounters.normal_modifiers" or k == "wc_encounters" then package.loaded[k] = nil end
  end
  _G.class = function() return {} end
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.GameRules = nil
  _G.ParticleManager = nil
  _G.ApplyDamage = nil
  _G.CreateUnitByName = nil
  _G.LinkLuaModifier = function() end
  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_OVERHEAD_FOLLOW = 3
  _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 1
  _G.MODIFIER_PROPERTY_VISUAL_Z_DELTA = 3
  _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 4
  _G.MODIFIER_STATE_STUNNED = 200
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 206
  _G.ACT_DOTA_FLAIL = 1520
  local realRequire = _G.require
  _G.require = function(modName)
   if modName ~= "winter.encounters.normal_modifiers" then
    error("Client-VM violation: normal_modifiers.lua attempted require('" .. tostring(modName) .. "')")
   end
   return realRequire(modName)
  end
  local Mods = realRequire("winter.encounters.normal_modifiers")
  assert(type(Mods) == "table" and type(Mods.init) == "function")
  assert(_G.modifier_wc_calling_slow:GetModifierMoveSpeedBonus_Percentage() == -15)
  assert(_G.modifier_wc_spirit_siphon_slow:GetModifierMoveSpeedBonus_Percentage() == -15)
  _G.modifier_wc_tornado_cyclone:OnDestroy() -- safe Client-VM no-op
 end)
 restore(origG, origLoaded)
 if not ok then error("Client-VM check failed for normal_modifiers.lua: " .. tostring(err)) end
end

local function run()
 local origG = snapshot(_G)
 local origLoaded = snapshot(package.loaded)
 local ok, err = pcall(function()
  testClientVmNormalModifiers()
  testCallingAndAlpha(buildEnv())
  testSpiritSiphon(buildEnv())
  testWingedTornado(buildEnv())
 end)
 restore(origG, origLoaded)
 if not ok then error(err) end
 print("[WC] check_pkg5_ghost_winged passed (The Calling maxR=3000/18 spirits/-15%/hold+shrink/cleanup, Spirit Siphon tether/cleanup, Alpha aura cleanup, Winged homing wildkin tornado/cyclone guards, Client-VM)")
end

-- Direct CLI invocation support (lua / luajit-cli.exe)
if arg and arg[0] and arg[0]:match("check_pkg5_ghost_winged%.lua$") then
 local vscriptsRoot = arg[0]:gsub("\\", "/"):gsub("/winter/check_pkg5_ghost_winged%.lua$", "")
 package.path = vscriptsRoot .. "/?.lua;" .. vscriptsRoot .. "/?/init.lua;" .. package.path
 run()
end

return { run = run }
