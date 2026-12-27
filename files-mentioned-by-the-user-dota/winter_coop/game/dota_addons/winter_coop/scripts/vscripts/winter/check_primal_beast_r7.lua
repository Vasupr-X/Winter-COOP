-- Self-test suite for Primal Beast R7 fixes (KB §17.3.1, audit item #78):
--   (a) G2 Trample landing smooth knockback (145u over 0.22s at 0.02s tick, <= 30u/tick,
--       lag-spike cap, wall safety via X.safe, boss/practice/dummy/motion-controlled exclusions,
--       mid-push motion-controller yield, final FindClearSpaceForUnit settle, 3x stomp damage,
--       ally rider preserved, VFX/SFX/ScreenShake).
--   (b) Dead R6 creep-eating removal (no P.tick, no modifier_wc_feast class or LinkLuaModifier,
--       no eat/str/life keys in pack_config.primal_beast).
--   (c) Onslaught collision & Rock Throw impact readability (VFX/SFX/ScreenShake with per-tick /
--       per-wave dedup, 0 leaked particles/props/sounds, G1 ramp + stop cleanup, G3 1.25x bounce,
--       G4 Pulverize slam sanity).
--   (d) P.cleanup(m) tears down active Trample leap, push timers, and mounted rider cleanly.
local M = {}

local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-3)
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, s)
   if type(a) == "number" then return makeVec(a * s.x, a * s.y, a * s.z) end
   return makeVec(a.x * s, a.y * s, a.z * s)
  end,
  __div = function(a, s) return makeVec(a.x / s, a.y / s, a.z / s) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

function M.run()
 local savedG = {}
 local savedLoaded = {}
 local trackedGlobals = {
  "IsServer", "IsClient", "class", "LinkLuaModifier", "Vector", "RandomVector",
  "DoUniqueString", "RollPercentage", "ScreenShake",
  "GameRules", "ParticleManager", "FindUnitsInRadius",
  "SpawnEntityFromTableSynchronous", "UTIL_Remove", "ApplyDamage",
  "EmitSoundOnLocationWithCaster", "GetGroundPosition", "GetGroundHeight",
  "GridNav", "FindClearSpaceForUnit", "CustomGameEventManager",
  "PrecacheUnitByNameSync", "PrecacheResource",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_TEAM_NEUTRALS",
  "DOTA_UNIT_TARGET_TEAM_BOTH", "DOTA_UNIT_TARGET_TEAM_ENEMY",
  "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_HERO",
  "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", "FIND_CLOSEST",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL",
  "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN",
  "LUA_MODIFIER_MOTION_NONE",
  "ACT_DOTA_RUN", "ACT_DOTA_FLAIL", "ACT_DOTA_CAST_ABILITY_4",
  "ACT_DOTA_CAST_ABILITY_5", "ACT_DOTA_CHANNEL_ABILITY_5",
  "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_NO_UNIT_COLLISION",
  "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY", "MODIFIER_STATE_ROOTED",
  "MODIFIER_STATE_DISARMED", "MODIFIER_STATE_UNSELECTABLE",
  "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_NO_HEALTH_BAR",
  "MODIFIER_STATE_UNTARGETABLE", "MODIFIER_STATE_COMMAND_RESTRICTED",
  "MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE",
  "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE",
  "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
  "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
  "MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT",
  "MODIFIER_PROPERTY_MOVESPEED_LIMIT",
  "MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE",
  "MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS",
  "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT",
  "MODIFIER_PROPERTY_OVERRIDE_ANIMATION",
  "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL",
  "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE",
  "MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING",
  "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS",
  "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE",
  "MODIFIER_EVENT_ON_ATTACK_LANDED",
  "wc_sven_storm_bolt", "wc_techies_sticky_bomb", "wc_techies_reactive_tazer",
  "wc_techies_suicide", "wc_primal_beast_trample", "wc_primal_beast_rock_throw",
  "wc_primal_beast_pulverize", "wc_momentum",
  "modifier_wc_flight", "modifier_wc_feast", "modifier_wc_training",
  "modifier_wc_target", "modifier_wc_passenger", "modifier_wc_sticky_visual",
  "modifier_wc_sven_anchor", "modifier_wc_momentum", "modifier_wc_running",
  "modifier_wc_uproarShard", "modifier_wc_colossalSf", "modifier_wc_pressure",
 }
 for _, k in ipairs(trackedGlobals) do
  savedG[k] = rawget(_G, k)
 end
 local trackedModules = {
  "winter.pack_common", "winter.pack_config", "winter.pack_sven",
  "winter.pack_tech", "winter.pack_beast", "winter.pack",
  "winter.complex_cfg", "winter.momentum", "winter.trace",
 }
 for _, k in ipairs(trackedModules) do
  savedLoaded[k] = package.loaded[k]
  package.loaded[k] = nil
 end

 local function restore()
  for _, k in ipairs(trackedGlobals) do
   rawset(_G, k, savedG[k])
  end
  for _, k in ipairs(trackedModules) do
   package.loaded[k] = savedLoaded[k]
  end
 end

 local ok, err = pcall(function()
  local now = 20.0
  local uniqueSeq = 0
  local fxSeq = 0
  local thinks = {}
  local allUnits = {}
  local spawnedProps = {}
  local removedEnts = {}
  local clearSpaceCalls = {}
  local damageLog = {}
  local soundLog = {}
  local stoppedSounds = {}
  local shakeLog = {}
  local particles = {}
  local linkMap = {}
  local blockedFn = function() return false end

  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_BOTH", 3)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
  rawset(_G, "DOTA_UNIT_TARGET_BASIC", 1)
  rawset(_G, "DOTA_UNIT_TARGET_HERO", 2)
  rawset(_G, "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", 16)
  rawset(_G, "FIND_CLOSEST", 1)
  rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
  rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
  rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
  rawset(_G, "PATTACH_WORLDORIGIN", 2)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "ACT_DOTA_RUN", 1502)
  rawset(_G, "ACT_DOTA_FLAIL", 1510)
  rawset(_G, "ACT_DOTA_CAST_ABILITY_4", 1514)
  rawset(_G, "ACT_DOTA_CAST_ABILITY_5", 1515)
  rawset(_G, "ACT_DOTA_CHANNEL_ABILITY_5", 1516)
  rawset(_G, "MODIFIER_STATE_STUNNED", 1)
  rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 2)
  rawset(_G, "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY", 3)
  rawset(_G, "MODIFIER_STATE_ROOTED", 4)
  rawset(_G, "MODIFIER_STATE_DISARMED", 5)
  rawset(_G, "MODIFIER_STATE_UNSELECTABLE", 6)
  rawset(_G, "MODIFIER_STATE_INVULNERABLE", 7)
  rawset(_G, "MODIFIER_STATE_NO_HEALTH_BAR", 8)
  rawset(_G, "MODIFIER_STATE_UNTARGETABLE", 9)
  rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 10)
  rawset(_G, "MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE", 101)
  rawset(_G, "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE", 102)
  rawset(_G, "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS", 103)
  rawset(_G, "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS", 104)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT", 105)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_LIMIT", 106)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE", 107)
  rawset(_G, "MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS", 108)
  rawset(_G, "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT", 109)
  rawset(_G, "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", 110)
  rawset(_G, "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL", 111)
  rawset(_G, "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE", 112)
  rawset(_G, "MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING", 113)
  rawset(_G, "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", 114)
  rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 115)
  rawset(_G, "MODIFIER_EVENT_ON_ATTACK_LANDED", 116)

  rawset(_G, "IsServer", function() return true end)
  rawset(_G, "IsClient", function() return false end)
  rawset(_G, "class", function(base)
   local c = base or {}
   c.__index = c
   setmetatable(c, { __call = function(cls) return setmetatable({}, cls) end })
   return c
  end)
  rawset(_G, "Vector", makeVec)
  rawset(_G, "RandomVector", function(len) return makeVec(len or 1, 0, 0) end)
  rawset(_G, "DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return (p or "u") .. "_" .. uniqueSeq end)
  rawset(_G, "RollPercentage", function() return true end)
  rawset(_G, "LinkLuaModifier", function(name, file, motion) linkMap[name] = { file = file, motion = motion } end)
  rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, p.z) end)
  rawset(_G, "GetGroundHeight", function(p) return p.z or 128 end)
  rawset(_G, "GridNav", {
   IsTraversable = function(_, p) return not blockedFn(p) end,
   IsBlocked = function(_, p) return blockedFn(p) end,
  })
  rawset(_G, "FindClearSpaceForUnit", function(u, pos)
   u._pos = makeVec(pos.x, pos.y, pos.z)
   table.insert(clearSpaceCalls, { unit = u, pos = makeVec(pos.x, pos.y, pos.z), at = now })
  end)
  rawset(_G, "EmitSoundOnLocationWithCaster", function(pos, name)
   table.insert(soundLog, { name = name, pos = makeVec(pos.x, pos.y, pos.z) })
  end)
  rawset(_G, "ScreenShake", function(center, amp, freq, dur, radius, cmd, airShake)
   table.insert(shakeLog, {
    center = makeVec(center.x, center.y, center.z),
    amp = amp, freq = freq, dur = dur, radius = radius, cmd = cmd, airShake = airShake, at = now,
   })
  end)
  rawset(_G, "CustomGameEventManager", { RegisterListener = function() end })
  rawset(_G, "PrecacheUnitByNameSync", function() end)
  rawset(_G, "PrecacheResource", function() end)

  local gameMode = {
   SetContextThink = function(_, name, fn, delay)
    thinks[name] = { fn = fn, at = now + (delay or 0) }
   end,
  }
  rawset(_G, "GameRules", {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return gameMode end,
  })

  local function advanceTime(dt)
   local target = now + dt
   while true do
    local nextName, nextAt
    for name, th in pairs(thinks) do
     if th.at <= target + 1e-9 and (not nextAt or th.at < nextAt) then
      nextName, nextAt = name, th.at
     end
    end
    if not nextName then break end
    now = math.max(now, nextAt)
    local th = thinks[nextName]
    thinks[nextName] = nil
    local res = th.fn()
    if type(res) == "number" then
     thinks[nextName] = { fn = th.fn, at = now + res }
    end
   end
   now = target
  end

  local function countThinks()
   local n = 0
   for _ in pairs(thinks) do n = n + 1 end
   return n
  end

  local function advanceUntilLanding(hero)
   local spent = 0
   while not hero:HasModifier("modifier_primal_beast_trample") and spent < 1.5 do
    advanceTime(0.005)
    spent = spent + 0.005
   end
  end

  local function fireDueNow(newNow)
   now = newNow
   local due = {}
   for name, th in pairs(thinks) do
    if th.at <= now + 1e-9 then table.insert(due, name) end
   end
   for _, name in ipairs(due) do
    local th = thinks[name]
    if th then
     thinks[name] = nil
     local res = th.fn()
     if type(res) == "number" then
      thinks[name] = { fn = th.fn, at = now + res }
     end
    end
   end
  end

  rawset(_G, "ParticleManager", {
   CreateParticle = function(_, path, pattach, owner)
    fxSeq = fxSeq + 1
    particles[fxSeq] = { path = path, pattach = pattach, owner = owner, cps = {}, destroyed = false, released = false }
    return fxSeq
   end,
   SetParticleControl = function(_, id, cp, v) if particles[id] then particles[id].cps[cp] = v end end,
   ReleaseParticleIndex = function(_, id) if particles[id] then particles[id].released = true end end,
   DestroyParticle = function(_, id) if particles[id] then particles[id].destroyed = true end end,
  })

  local entSeq = 0
  local function makeUnit(name, pos, team, opts)
   opts = opts or {}
   entSeq = entSeq + 1
   local u = {
    _entindex = entSeq,
    _name = name,
    _pos = makeVec(pos.x, pos.y, pos.z),
    _fwd = makeVec(1, 0, 0),
    _team = team,
    _hp = opts.hp or 2000,
    _maxHp = opts.maxHp or (opts.hp or 2000),
    _alive = true,
    _null = false,
    _mods = {},
    _abilities = {},
    _parent = nil,
    _baseMove = opts.baseMove or 310,
    _avgDmg = opts.avgDmg or 100,
    _str = opts.str or 60,
    _hMotion = opts.hMotion == true,
    _vMotion = opts.vMotion == true,
    _boss = opts.boss == true,
    winterFoe = opts.winterFoe == true,
    boss = opts.bossFlag == true,
    winterBoss = opts.winterBoss == true,
    wcPractice = opts.wcPractice == true,
    wcDummy = opts.wcDummy == true,
   }
   function u:entindex() return self._entindex end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:GetUnitName() return self._name end
   function u:GetTeamNumber() return self._team end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:SetLocalOrigin(p) self._localPos = makeVec(p.x, p.y, p.z) end
   function u:SetParent(parent) self._parent = parent end
   function u:Stop() end
   function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:SetHealth(hp) self._hp = math.max(0, math.min(self._maxHp, hp)) if self._hp <= 0 then self._alive = false end end
   function u:IsRealHero() return opts.hero == true end
   function u:IsIllusion() return false end
   function u:IsAncient() return false end
   function u:IsMagicImmune() return false end
   function u:IsStunned() return false end
   function u:IsRooted() return false end
   function u:PassivesDisabled() return false end
   function u:IsBoss() return self._boss end
   function u:IsCurrentlyHorizontalMotionControlled() return self._hMotion end
   function u:IsCurrentlyVerticalMotionControlled() return self._vMotion end
   function u:GetAverageTrueAttackDamage() return self._avgDmg end
   function u:GetStrength() return self._str end
   function u:GetBaseMoveSpeed() return self._baseMove end
   function u:GetMoveSpeedModifier(base)
    local b = self._mods.modifier_wc_momentum
    local bonus = b and (b:GetStackCount() or 0) or 0
    return math.min(950, (base or self._baseMove) + bonus)
   end
   function u:ScriptLookupAttachment() return 1 end
   function u:GetAttachmentOrigin() return self._pos + makeVec(0, 0, 120) end
   function u:EmitSound(s) table.insert(soundLog, { name = s, unit = self }) end
   function u:StopSound(s) table.insert(stoppedSounds, { name = s, unit = self }) end
   function u:StartGesture() end
   function u:StartGestureWithPlaybackRate() end
   function u:FadeGesture() end
   function u:FindAbilityByName(k) return self._abilities[k] end
   function u:HasModifier(k) return self._mods[k] ~= nil end
   function u:FindModifierByName(k) return self._mods[k] end
   function u:RemoveModifierByName(k)
    local mod = self._mods[k]
    if mod then
     self._mods[k] = nil
     if mod.OnDestroy then mod:OnDestroy() end
    end
   end
   function u:AddNewModifier(caster, ability, k, kv)
    local cls = rawget(_G, k)
    local mod = cls and cls() or {}
    mod._name = k
    mod._parent = u
    mod._caster = caster
    mod._ability = ability
    mod._stacks = 0
    mod._kv = kv or {}
    mod.GetParent = function(s) return s._parent end
    mod.GetCaster = function(s) return s._caster end
    mod.GetAbility = function(s) return s._ability end
    mod.GetStackCount = function(s) return s._stacks end
    mod.SetStackCount = function(s, n) s._stacks = n end
    mod.IsNull = function() return false end
    mod.Destroy = function(s)
     if u._mods[s._name] == s then
      u._mods[s._name] = nil
      if s.OnDestroy then s:OnDestroy() end
     end
    end
    if mod.OnCreated then mod:OnCreated(kv) end
    u._mods[k] = mod
    return mod
   end
   if opts.track ~= false then table.insert(allUnits, u) end
   return u
  end

  rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
   local ent = makeUnit(cls, (kv and kv.origin) or makeVec(0, 0, 128), 4, { track = false })
   ent.SetAngles = function() end
   table.insert(spawnedProps, ent)
   return ent
  end)
  rawset(_G, "UTIL_Remove", function(ent)
   if ent then ent._null = true; ent._alive = false; removedEnts[ent] = true end
  end)
  rawset(_G, "FindUnitsInRadius", function(team, center, _, radius, targetTeam)
   local res = {}
   for _, u in ipairs(allUnits) do
    if not u._null and u._alive then
     local teamOk = (targetTeam == 3) or (u._team ~= team)
     if teamOk and (u._pos - center):Length2D() <= radius then
      table.insert(res, u)
     end
    end
   end
   table.sort(res, function(a, b) return (a._pos - center):Length2D() < (b._pos - center):Length2D() end)
   return res
  end)
  rawset(_G, "ApplyDamage", function(req)
   table.insert(damageLog, req)
   if req.victim and not req.victim._null then
    req.victim:SetHealth(req.victim:GetHealth() - req.damage)
   end
   return req.damage
  end)

  package.loaded["winter.trace"] = {
   event = function() end,
   particleCreate = function() end,
   particlePop = function() end,
   particleDestroy = function() end,
   entityCreate = function() end,
   entityRemove = function() end,
  }

  local X = require("winter.pack_common")
  local C = X.cfg.primal_beast
  local P = require("winter.pack_beast")
  local W = require("winter.pack")
  W.init({})

  -- =========================================================================
  -- (b) Dead R6 creep-eating remnants are gone
  -- =========================================================================
  assert(P.tick == nil, "Dead R6 creep-eating P.tick must be removed from pack_beast.lua")
  assert(linkMap["modifier_wc_feast"] == nil, "modifier_wc_feast must NOT be registered via LinkLuaModifier")
  assert(rawget(_G, "modifier_wc_feast") == nil, "modifier_wc_feast global class must be removed from pack.lua")
  assert(C.eat == nil and C.str == nil and C.life == nil, "Dead R6 keys eat/str/life must be removed from pack_config.primal_beast")
  assert(C.tramplePushDist == 145 and approx(C.tramplePushDur, 0.22, 1e-4) and approx(C.tramplePushTick, 0.02, 1e-4),
   "pack_config.primal_beast must expose tramplePushDist=145, tramplePushDur=0.22, tramplePushTick=0.02")

  local function clearLogs()
   damageLog = {}
   soundLog = {}
   stoppedSounds = {}
   shakeLog = {}
   clearSpaceCalls = {}
  end

  local function hasSound(name)
   for _, s in ipairs(soundLog) do if s.name == name then return true end end
   return false
  end

  local function countParticlesBySubstr(sub)
   local n = 0
   for _, p in pairs(particles) do
    if p.path and p.path:find(sub, 1, true) then n = n + 1 end
   end
   return n
  end

  local function assertNoLeakedParticles(label)
   for id, p in pairs(particles) do
    assert(p.released, label .. ": particle " .. tostring(id) .. " (" .. tostring(p.path) .. ") was not released")
   end
  end

  local function makePB(pos)
   local pb = makeUnit("npc_dota_hero_primal_beast", pos or makeVec(0, 0, 128), 2, { hero = true, avgDmg = 100, str = 80 })
   pb._abilities.primal_beast_trample = {
    GetAbilityName = function() return "primal_beast_trample" end,
    GetLevel = function() return 4 end,
    GetSpecialValueFor = function(_, k)
     if k == "duration" then return 5 end
     if k == "effect_radius" then return 250 end
     if k == "base_damage" then return 40 end
     if k == "attack_damage" then return 60 end
     return 0
    end,
   }
   pb._abilities.wc_primal_beast_trample = {
    GetAbilityName = function() return "wc_primal_beast_trample" end,
    GetCaster = function() return pb end,
    GetCursorPosition = function() return makeVec(200, 0, 128) end,
   }
   pb._abilities.primal_beast_rock_throw = {
    GetAbilityName = function() return "primal_beast_rock_throw" end,
    GetLevel = function() return 1 end,
    GetSpecialValueFor = function(_, k)
     if k == "min_range" then return 550 end
     if k == "min_travel_time" then return 0.5 end
     if k == "max_travel_time" then return 1.0 end
     if k == "base_damage" then return 100 end
     if k == "damage_str_pct" then return 100 end
     if k == "impact_radius" then return 225 end
     if k == "stun_duration" then return 1.0 end
     return 0
    end,
   }
   pb._abilities.wc_primal_beast_rock_throw = {
    GetAbilityName = function() return "wc_primal_beast_rock_throw" end,
    GetCaster = function() return pb end,
    GetCursorPosition = function() return makeVec(1000, 0, 128) end,
   }
   pb._abilities.primal_beast_pulverize = {
    GetAbilityName = function() return "primal_beast_pulverize" end,
    GetLevel = function() return 3 end,
    GetSpecialValueFor = function(_, k)
     if k == "animation_rate" then return 1.0 end
     if k == "splash_radius" then return 300 end
     if k == "damage" then return 200 end
     if k == "ministun" then return 0.5 end
     return 0
    end,
   }
   pb._abilities.wc_primal_beast_pulverize = {
    GetAbilityName = function() return "wc_primal_beast_pulverize" end,
    GetCaster = function() return pb end,
    GetLevel = function() return 3 end,
   }
   return pb
  end

  -- =========================================================================
  -- (a) G2 Trample landing smooth knockback, exclusions, wall & lag-spike cap
  -- =========================================================================
  do
   local pb = makePB(makeVec(0, 0, 128))
   local landPos = makeVec(200, 0, 128)
   local creep = makeUnit("creep", makeVec(260, 0, 128), 3, { winterFoe = true, hp = 2000 })
   local boss1 = makeUnit("boss1", makeVec(260, 30, 128), 3, { winterFoe = true, bossFlag = true, hp = 5000 })
   local boss2 = makeUnit("boss2", makeVec(260, -30, 128), 3, { winterFoe = true, winterBoss = true, hp = 5000 })
   local boss3 = makeUnit("boss3", makeVec(240, 50, 128), 3, { winterFoe = true, boss = true, hp = 5000 })
   local practice = makeUnit("practice", makeVec(240, -50, 128), 3, { winterFoe = true, wcPractice = true, hp = 2000 })
   local dummy = makeUnit("dummy", makeVec(230, 70, 128), 3, { winterFoe = true, wcDummy = true, hp = 2000 })
   local hMotion = makeUnit("hMotion", makeVec(230, -70, 128), 3, { winterFoe = true, hMotion = true, hp = 2000 })
   local vMotion = makeUnit("vMotion", makeVec(220, 80, 128), 3, { winterFoe = true, vMotion = true, hp = 2000 })
   local ally = makeUnit("ally", makeVec(210, 40, 128), 2, { hero = true, hp = 2000 })
   allUnits = { pb, creep, boss1, boss2, boss3, practice, dummy, hMotion, vMotion, ally }

   local c0 = creep:GetAbsOrigin()
   local exclStart = {
    { boss1, boss1:GetAbsOrigin() },
    { boss2, boss2:GetAbsOrigin() },
    { boss3, boss3:GetAbsOrigin() },
    { practice, practice:GetAbsOrigin() },
    { dummy, dummy:GetAbsOrigin() },
    { hMotion, hMotion:GetAbsOrigin() },
    { vMotion, vMotion:GetAbsOrigin() },
   }

   clearLogs()
   particles = {}
   P.leap(pb._abilities.wc_primal_beast_trample)

   -- Advance to exact landing frame (handles IEEE 754 0.02s stepping in X.arc) without passing first push tick (0.02s)
   advanceUntilLanding(pb)
   assert(pb:HasModifier("modifier_primal_beast_trample"), "Trample modifier must be applied on landing")
   assert(pb.wcPassenger == ally and ally._parent == pb, "Ally hero riding must be preserved on Trample landing")
   assert(approx(creep:GetHealth(), 2000 - (40 + 60) * 3, 0.01), "Trample landing must deal 3x normal stomp damage")
   assert(hasSound("Hero_PrimalBeast.Pulverize.Impact") and hasSound("Hero_PrimalBeast.Trample"),
    "Trample landing must emit Pulverize.Impact and Trample SFX")
   assert(countParticlesBySubstr("pulverize_hit") >= 1 and countParticlesBySubstr("trample") >= 1,
    "Trample landing must emit slam + step VFX")
   assert(#shakeLog == 1 and shakeLog[1].amp == 8 and shakeLog[1].freq == 90 and approx(shakeLog[1].dur, 0.28, 1e-3) and shakeLog[1].radius == 700,
    "Trample landing must trigger crisp ScreenShake(p, 8, 90, 0.28, 700, 0, true)")
   assert((creep:GetAbsOrigin() - c0):Length2D() < 0.01,
    "Trample landing must NOT teleport enemy 145u on landing frame")
   for _, cs in ipairs(clearSpaceCalls) do
    assert(cs.unit ~= creep, "FindClearSpaceForUnit must NOT snap normal enemy on landing frame")
   end

   -- Step tick-by-tick through the 0.22s push
   local prevPos = creep:GetAbsOrigin()
   local maxTickStep = 0
   local movedTicks = 0
   for _ = 1, 14 do
    advanceTime(0.02)
    local curPos = creep:GetAbsOrigin()
    local d = (curPos - prevPos):Length2D()
    assert(d <= 30, "Single push tick moved " .. tostring(d) .. "u (must be <= 30u/tick)")
    if d > 0.1 then movedTicks = movedTicks + 1 end
    if d > maxTickStep then maxTickStep = d end
    prevPos = curPos
   end
   assert(movedTicks >= 8, "Trample push must span multiple smooth ticks, got " .. tostring(movedTicks))
   assert(maxTickStep > 5 and maxTickStep <= 15, "Normal 0.02s tick step should be ~13.2u, got " .. tostring(maxTickStep))
   local totalMoved = (creep:GetAbsOrigin() - c0):Length2D()
   assert(totalMoved >= 144.5 and totalMoved <= 145.5,
    "Total smooth push displacement should be ~145u, got " .. tostring(totalMoved))

   local creepSettles = 0
   for _, cs in ipairs(clearSpaceCalls) do
    if cs.unit == creep then creepSettles = creepSettles + 1 end
   end
   assert(creepSettles == 1, "Push must finish cleanly with exactly 1 FindClearSpaceForUnit call on creep, got " .. tostring(creepSettles))

   -- Verify every excluded unit never moved and never had FindClearSpaceForUnit called
   for _, pair in ipairs(exclStart) do
    local u, s = pair[1], pair[2]
    assert((u:GetAbsOrigin() - s):Length2D() == 0, u:GetUnitName() .. " must NEVER be pushed by Trample landing")
    for _, cs in ipairs(clearSpaceCalls) do
     assert(cs.unit ~= u, u:GetUnitName() .. " must NOT receive FindClearSpaceForUnit")
    end
   end

   -- Tear down rider via P.cleanup(m)
   P.cleanup({ h = pb })
   assert(pb.wcPassenger == nil and ally._parent == nil and not ally.wcRiding,
    "P.cleanup(m) must synchronously detach mounted rider")
   advanceTime(0.10)
   assert(countThinks() == 0, "Zero leaked thinks after Trample + cleanup, got " .. tostring(countThinks()))
   assertNoLeakedParticles("Trample")

   -- Lag-spike cap check: a single 0.10s tick must cap movement to <= tramplePushMaxStep (28 <= 30u)
   local pb2 = makePB(makeVec(0, 0, 128))
   local cLag = makeUnit("cLag", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb2, cLag }
   clearLogs()
   local lagStart = cLag:GetAbsOrigin()
   P.leap(pb2._abilities.wc_primal_beast_trample)
   advanceUntilLanding(pb2)
   fireDueNow(now + 0.10)
   local spikeMoved = (cLag:GetAbsOrigin() - lagStart):Length2D()
   assert(spikeMoved > 0 and spikeMoved <= 28.01, "Lag-spike tick must cap step at <= 28u (<=30u), got " .. tostring(spikeMoved))
   P.cleanup({ h = pb2 })
   advanceTime(0.5)
   assert(countThinks() == 0, "Lag-spike test must leave 0 leaked thinks")

   -- Mid-push motion-control yield: must stop pushing and skip FindClearSpaceForUnit
   local pb3 = makePB(makeVec(0, 0, 128))
   local cYield = makeUnit("cYield", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb3, cYield }
   clearLogs()
   P.leap(pb3._abilities.wc_primal_beast_trample)
   advanceUntilLanding(pb3)
   advanceTime(0.045)
   local midPos = cYield:GetAbsOrigin()
   cYield._hMotion = true
   advanceTime(0.30)
   assert((cYield:GetAbsOrigin() - midPos):Length2D() == 0, "Mid-push motion-controlled unit must immediately yield")
   for _, cs in ipairs(clearSpaceCalls) do
    assert(cs.unit ~= cYield, "Mid-push motion-controlled unit must NOT be snapped with FindClearSpaceForUnit")
   end
   P.cleanup({ h = pb3 })

   -- Wall / blocked-tile guard via X.safe
   local pb4 = makePB(makeVec(0, 0, 128))
   local cWall = makeUnit("cWall", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb4, cWall }
   blockedFn = function(p) return p.x > 290 end
   clearLogs()
   P.leap(pb4._abilities.wc_primal_beast_trample)
   advanceUntilLanding(pb4)
   advanceTime(0.40)
   assert(cWall:GetAbsOrigin().x <= 290.01, "Trample push must stop at blocked wall via X.safe, got x=" .. tostring(cWall:GetAbsOrigin().x))
   blockedFn = function() return false end
   P.cleanup({ h = pb4 })
   assert(countThinks() == 0, "Wall test must leave 0 leaked thinks")

   -- Mid-leap P.cleanup(m): cancels landing damage/sound/shake/trample modifier cleanly
   local pb5 = makePB(makeVec(0, 0, 128))
   local cAbort = makeUnit("cAbort", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb5, cAbort }
   clearLogs()
   P.leap(pb5._abilities.wc_primal_beast_trample)
   advanceTime(0.20)
   assert(pb5:HasModifier("modifier_wc_flight"), "PB must hold modifier_wc_flight mid-leap")
   P.cleanup({ h = pb5 })
   assert(not pb5:HasModifier("modifier_wc_flight"), "P.cleanup(m) must remove modifier_wc_flight during active leap")
   advanceTime(1.0)
   assert(cAbort:GetHealth() == 2000 and #shakeLog == 0 and not pb5:HasModifier("modifier_primal_beast_trample"),
    "Mid-leap P.cleanup(m) must abort landing damage, ScreenShake, and Trample buff")
   assert(countThinks() == 0, "Mid-leap cleanup must leave 0 leaked thinks")

   -- Mid-push P.cleanup(m): cancels remaining push ticks immediately and settles once
   local pb6 = makePB(makeVec(0, 0, 128))
   local cMid = makeUnit("cMid", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb6, cMid }
   clearLogs()
   local midStart = cMid:GetAbsOrigin()
   P.leap(pb6._abilities.wc_primal_beast_trample)
   advanceUntilLanding(pb6)
   advanceTime(0.045)
   local midMoved = (cMid:GetAbsOrigin() - midStart):Length2D()
   assert(midMoved > 5 and midMoved < 100, "Unit must be mid-push before cleanup, moved=" .. tostring(midMoved))
   local settlesBefore = 0
   for _, cs in ipairs(clearSpaceCalls) do if cs.unit == cMid then settlesBefore = settlesBefore + 1 end end
   assert(settlesBefore == 0, "Unit must not be settled before mid-push cleanup")
   P.cleanup({ h = pb6 })
   local settledPos = cMid:GetAbsOrigin()
   local settlesAfter = 0
   for _, cs in ipairs(clearSpaceCalls) do if cs.unit == cMid then settlesAfter = settlesAfter + 1 end end
   assert(settlesAfter == 1, "Mid-push P.cleanup(m) must settle unit immediately with FindClearSpaceForUnit")
   advanceTime(0.40)
   assert((cMid:GetAbsOrigin() - settledPos):Length2D() == 0, "Mid-push cleanup must halt all further push movement")
   assert(countThinks() == 0, "Mid-push cleanup must leave 0 leaked thinks")
  end

  -- =========================================================================
  -- (c1) G1 Onslaught ramp + heavy collision VFX/SFX/ScreenShake + sound cleanup
  -- =========================================================================
  do
   local cfg = require("winter.complex_cfg")
   local R = {
    X = X,
    modules = {},
    mods = {},
    spells = {},
    skill = function() end,
    swap = function() end,
    val = function(a, k, f) local n = a:GetSpecialValueFor(k) return n > 0 and n or f end,
    foes = function(h, p, r, fn)
     for _, u in ipairs(X.all(h, p, r)) do if u.winterFoe then fn(u) end end
    end,
    mod = function(name, props, state)
     local k = "modifier_wc_" .. name
     local cls = class({})
     rawset(_G, k, cls)
     function cls:DeclareFunctions() return props or {} end
     function cls:CheckState() return state or {} end
     return cls
    end,
    buff = function(caster, unit, key, dur, ability)
     return unit:AddNewModifier(caster, ability, "modifier_wc_" .. key, { duration = dur })
    end,
   }
   require("winter.momentum")(R)
   local M1 = R.modules.primal_beast
   local pb = makePB(makeVec(0, 0, 128))
   pb._abilities.primal_beast_onslaught = {
    GetAbilityName = function() return "primal_beast_onslaught" end,
    GetLevel = function() return 4 end,
    GetSpecialValueFor = function(_, k)
     if k == "knockback_radius" then return 190 end
     if k == "knockback_damage" then return 150 end
     if k == "knockback_duration" then return 0.2 end
     if k == "knockback_distance" then return 200 end
     if k == "stun_duration" then return 0.8 end
     return 0
    end,
   }
   local foeA = makeUnit("foeA", makeVec(10000, 0, 128), 3, { winterFoe = true, hp = 2000 })
   local foeB = makeUnit("foeB", makeVec(10000, 40, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb, foeA, foeB }
   local m = { h = pb, on = { 1, 0, 0, 0 }, record = function() end }

   clearLogs()
   particles = {}
   -- Walk continuously for 10.2s in 0.1s ticks to verify G1 ramp still reaches running state (>=400)
   for i = 1, 102 do
    now = now + 0.1
    pb:SetAbsOrigin(makeVec(i * 30, 0, 128))
    M1.tick(m, nil, pb, m.on)
   end
   assert(m.running and m.speed >= cfg.run.threshold, "G1 Onslaught ramp must still reach running state")

   -- Collide simultaneously with 2 enemies
   foeA:SetAbsOrigin(pb:GetAbsOrigin() + makeVec(60, 0, 0))
   foeB:SetAbsOrigin(pb:GetAbsOrigin() + makeVec(60, 40, 0))
   now = now + 0.1
   pb:SetAbsOrigin(pb:GetAbsOrigin() + makeVec(30, 0, 0))
   M1.tick(m, nil, pb, m.on)
   assert(foeA:GetHealth() == 1850 and foeB:GetHealth() == 1850, "Onslaught collision must damage both foes")
   assert(countParticlesBySubstr("onslaught_impact") == 2 and countParticlesBySubstr("pulverize_hit") == 2,
    "Onslaught collision must emit onslaught_impact + pulverize_hit shockwave VFX per hit")
   assert(hasSound("Hero_PrimalBeast.Onslaught.Hit"), "Onslaught collision must emit Onslaught.Hit SFX")
   assert(#shakeLog == 1 and shakeLog[1].amp == 8 and shakeLog[1].freq == 90 and approx(shakeLog[1].dur, 0.28, 1e-3) and shakeLog[1].radius == 700,
    "Onslaught collision must trigger ScreenShake once per tick (no spam on simultaneous hits), got " .. tostring(#shakeLog))

   -- Destroy modifier -> looping Onslaught sound stopped and rush particle destroyed & released
   pb:RemoveModifierByName("modifier_wc_momentum")
   local sawStop = false
   for _, s in ipairs(stoppedSounds) do
    if s.name == "Hero_PrimalBeast.Onslaught" then sawStop = true end
   end
   assert(sawStop, "Destroying modifier_wc_momentum must stop looping Hero_PrimalBeast.Onslaught sound")
   assertNoLeakedParticles("Onslaught")

   -- Innate Colossal (primal_beast_18): OVERRIDE_ABILITY_SPECIAL scaling + CustomTransmitterData + clean removal
   local savedSf = package.loaded["winter.snowflakes"]
   local colVal = 25
   package.loaded["winter.snowflakes"] = { getStat = function(_, k) return k == "primal_beast_18" and colVal or 0 end }
   pb.GetPlayerOwnerID = function() return 0 end
   local colAb = {
    GetAbilityName = function() return "primal_beast_colossal" end,
    IsNull = function() return false end,
    GetLevelSpecialValueNoOverride = function(_, key)
     if key == "base_slow_resist" then return 10 end
     if key == "slow_resistance_per_threshold" then return 0.75 end
     if key == "aoe_per_threshold" then return 0.5 end
     return 0
    end,
   }
   pb._abilities.primal_beast_colossal = colAb
   M1.tick(m, nil, pb, { 0, 0, 0, 0 })
   local colMod = pb:FindModifierByName("modifier_wc_colossalSf")
   assert(colMod ~= nil, "primal_beast_18 > 0 must attach modifier_wc_colossalSf even with G1 off")
   assert(colMod:GetModifierOverrideAbilitySpecial({ ability = colAb, ability_special_value = "base_slow_resist" }) == 1)
   assert(colMod:GetModifierOverrideAbilitySpecial({ ability = colAb, ability_special_value = "unrelated_key" }) == 0)
   assert(approx(colMod:GetModifierOverrideAbilitySpecialValue({ ability = colAb, ability_special_value = "base_slow_resist" }), 12.5, 1e-4))
   assert(approx(colMod:GetModifierOverrideAbilitySpecialValue({ ability = colAb, ability_special_value = "aoe_per_threshold" }), 0.625, 1e-4))
   local colClient = modifier_wc_colossalSf()
   colClient:HandleCustomTransmitterData(colMod:AddCustomTransmitterData())
   assert(approx(colClient:GetModifierOverrideAbilitySpecialValue({ ability = colAb, ability_special_value = "slow_resistance_per_threshold" }), 0.9375, 1e-4))
   colVal = 0
   M1.tick(m, nil, pb, { 0, 0, 0, 0 })
   assert(not pb:HasModifier("modifier_wc_colossalSf"), "primal_beast_18 == 0 must remove modifier_wc_colossalSf")
   package.loaded["winter.snowflakes"] = savedSf
   pb.GetPlayerOwnerID = nil
  end

  -- =========================================================================
  -- (c2) G3 Rock Throw fan impact readability, 1.25x bounce & zero leaks
  -- =========================================================================
  do
   local pb = makePB(makeVec(0, 0, 128))
   local f1 = makeUnit("rockFoe", makeVec(1000, 0, 128), 3, { winterFoe = true, hp = 5000 })
   allUnits = { pb, f1 }
   clearLogs()
   particles = {}
   spawnedProps = {}
   removedEnts = {}

   P.throw(pb._abilities.wc_primal_beast_rock_throw)
   advanceTime(2.0)

   assert(hasSound("Hero_PrimalBeast.RockThrow.Cast") and hasSound("Hero_PrimalBeast.RockThrow.Impact"),
    "Rock Throw must emit Cast and Impact SFX")
   assert(countParticlesBySubstr("rock_throw_impact") == 12, "6-rock fan + 6 bounces must emit 12 crash FX")
   assert(countParticlesBySubstr("pulverize_hit") == 12, "6-rock fan + 6 bounces must emit 12 slam shockwave FX")
   assert(#shakeLog == 2, "Rock Throw fan must emit 2 deduplicated ScreenShakes (1 primary + 1 bounce), got " .. tostring(#shakeLog))
   assert(shakeLog[1].amp == 8 and approx(shakeLog[1].dur, 0.28, 1e-3), "Primary Rock Throw ScreenShake must be heavy (8, 0.28)")
   assert(shakeLog[2].amp == 6 and approx(shakeLog[2].dur, 0.20, 1e-3), "Secondary Rock Throw bounce ScreenShake must be crisp (6, 0.20)")
   assert((shakeLog[2].center - shakeLog[1].center):Length2D() > C.bounce * 1.15,
    "Second bounce must land farther than original C.bounce (1.25x multiplier)")
   assert(f1:GetHealth() < 5000, "Rock Throw must still damage enemy")
   assert(#damageLog >= 1, "Rock Throw must log at least one ApplyDamage event")
   for _, d in ipairs(damageLog) do
    assert(d.damage_type == DAMAGE_TYPE_PHYSICAL, "Rock Throw AoE damage must be DAMAGE_TYPE_PHYSICAL")
   end
   assert(approx(damageLog[1].damage, 100 + 80, 0.01), "Rock Throw must use base_damage + STR * damage_str_pct / 100 (180), got " .. tostring(damageLog[1].damage))
   for _, prop in ipairs(spawnedProps) do
    assert(removedEnts[prop], "Rock Throw stone prop must be removed after landing")
   end
   assertNoLeakedParticles("RockThrow")
   assert(countThinks() == 0, "Rock Throw must leave 0 leaked thinks")

   -- Rock Throw arena court clamp near edge (rocks never leave playable court bounds)
   local ArenaCfg = require("winter.arena_cfg")
   local lim = ArenaCfg.courtLimit()
   local pbEdge = makePB(makeVec(lim - 200, 0, 128))
   pbEdge._abilities.wc_primal_beast_rock_throw.GetCursorPosition = function() return makeVec(lim + 1200, 0, 128) end
   allUnits = { pbEdge }
   clearLogs()
   particles = {}
   spawnedProps = {}
   removedEnts = {}
   P.throw(pbEdge._abilities.wc_primal_beast_rock_throw)
   advanceTime(2.0)
   for _, s in ipairs(shakeLog) do
    assert(s.center.x <= lim + 0.01, "Rock Throw landing/bounce must clamp to ArenaCfg.courtLimit(), got x=" .. tostring(s.center.x))
   end
  end

  -- =========================================================================
  -- (c3) G4 Pulverize passive slam preserved
  -- =========================================================================
  do
   local pb = makePB(makeVec(0, 0, 128))
   local target = makeUnit("slamTarget", makeVec(120, 0, 128), 3, { winterFoe = true, hp = 2000 })
   allUnits = { pb, target }
   clearLogs()
   particles = {}
   local m = { h = pb, on = { 0, 0, 0, 1 }, record = function() end }
   P.slam(m, target)
   advanceTime(1.0)
   assert(not m.grabbing, "Pulverize slam must clear m.grabbing on completion")
   assert(target:GetHealth() == 1800, "Pulverize slam must deal splash damage")
   assert(hasSound("Hero_PrimalBeast.Pulverize.Cast") and hasSound("Hero_PrimalBeast.Pulverize.Impact"),
    "Pulverize slam must emit Cast and Impact SFX")
   assert(countParticlesBySubstr("pulverize_hit") == 1, "Pulverize slam must emit slam VFX")
   assertNoLeakedParticles("Pulverize")
   assert(countThinks() == 0, "Pulverize slam must leave 0 leaked thinks")
  end
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] primal_beast R7 self-test passed")
end

return M
