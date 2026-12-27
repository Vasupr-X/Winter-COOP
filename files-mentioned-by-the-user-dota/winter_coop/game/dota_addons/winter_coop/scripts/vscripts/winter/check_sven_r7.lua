-- Self-test suite for Sven R7 fixes (KB §17.3.2 & §14.3):
--   (a) G1 Storm Hammer: bounce from dead/removed/moved target spawns invisible anchor at impact point p
--       (never from Sven h), uses DOTA_PROJECTILE_ATTACHMENT_NONE, cleans up anchor on hit/abort/timeout,
--       respects 4-bounce cap (5 total hits), 0 extra mana, 50% ally effect, Scepter ride/no-self-bounce,
--       fallback to info_target, and cooldown/mana delegation on wc_sven_storm_bolt.
--   (b) G2 Great Cleave: every 3rd attack launches 3-front shockwave and damages enemies in wave.
--   (c) G3 Warcry: smooth velocity-bounded creep push (<= 20u/tick, no 55u snap), zero damage/stun,
--       strict boss/dummy/practice/motion-controlled exclusions, clean FindClearSpaceForUnit settle on stop,
--       and preserved attack-while-moving + ACT_DOTA_ATTACK gesture.
--   (d) G4 Innate Armor<->Attack: sven_wrath_of_god texture, reacts to bonus attack damage AND external armor
--       AND unique attacker pressure, zero getter recursion, fixed-point convergence, caps, transmitter sync,
--       S.status(m), and clean removal when G4 toggled off.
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
  "IsServer", "IsClient", "class", "LinkLuaModifier", "Vector", "DoUniqueString",
  "GameRules", "ParticleManager", "ProjectileManager", "FindUnitsInRadius",
  "CreateUnitByName", "SpawnEntityFromTableSynchronous", "UTIL_Remove",
  "ApplyDamage", "EmitSoundOnLocationWithCaster", "GetGroundPosition",
  "GetGroundHeight", "GridNav", "FindClearSpaceForUnit", "CustomGameEventManager",
  "PrecacheUnitByNameSync", "PrecacheResource", "ListenToGameEvent",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_TEAM_NEUTRALS",
  "DOTA_UNIT_TARGET_TEAM_BOTH", "DOTA_UNIT_TARGET_TEAM_ENEMY",
  "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_HERO",
  "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", "FIND_CLOSEST",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL",
  "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN",
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_BOTH", "ACT_DOTA_ATTACK", "ACT_DOTA_OVERRIDE_ABILITY_1",
  "DOTA_PROJECTILE_ATTACHMENT_NONE", "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION",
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
  "modifier_wc_sven_anchor", "modifier_wc_sven_bolt_flight", "modifier_wc_momentum", "modifier_wc_running",
  "modifier_wc_uproarShard", "modifier_wc_pressure",
 }
 for _, k in ipairs(trackedGlobals) do
  savedG[k] = rawget(_G, k)
 end
 local trackedModules = {
  "winter.pack_common", "winter.pack_config", "winter.pack_sven",
  "winter.modifier_wc_sven_bolt_flight", "winter.arena_cfg",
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
  -- Minimal deterministic Mock Dota environment
  local now = 10.0
  local uniqueSeq = 0
  local projSeq = 0
  local fxSeq = 0
  local thinks = {}
  local allUnits = {}
  local projectiles = {}
  local createdAnchors = {}
  local removedEnts = {}
  local clearSpaceCalls = {}
  local damageLog = {}
  local soundLog = {}
  local gestureLog = {}
  local particles = {}
  local blockThinkerSpawn = false
  local infoTargets = {}
  local linkMap = {}
  local getterQueryGuard = { active = false, calls = 0 }

  local function setEnum(name, val) rawset(_G, name, val) end
  setEnum("DOTA_TEAM_GOODGUYS", 2)
  setEnum("DOTA_TEAM_BADGUYS", 3)
  setEnum("DOTA_TEAM_NEUTRALS", 4)
  setEnum("DOTA_UNIT_TARGET_TEAM_BOTH", 3)
  setEnum("DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
  setEnum("DOTA_UNIT_TARGET_BASIC", 1)
  setEnum("DOTA_UNIT_TARGET_HERO", 2)
  setEnum("DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", 16)
  setEnum("FIND_CLOSEST", 1)
  setEnum("DAMAGE_TYPE_PHYSICAL", 1)
  setEnum("DAMAGE_TYPE_MAGICAL", 2)
  setEnum("PATTACH_ABSORIGIN_FOLLOW", 1)
  setEnum("PATTACH_WORLDORIGIN", 2)
  setEnum("LUA_MODIFIER_MOTION_NONE", 0)
  setEnum("LUA_MODIFIER_MOTION_BOTH", 3)
  setEnum("ACT_DOTA_ATTACK", 1503)
  setEnum("ACT_DOTA_OVERRIDE_ABILITY_1", 1516)
  setEnum("DOTA_PROJECTILE_ATTACHMENT_NONE", 0)
  setEnum("DOTA_PROJECTILE_ATTACHMENT_HITLOCATION", 3)
  setEnum("MODIFIER_STATE_STUNNED", 1)
  setEnum("MODIFIER_STATE_NO_UNIT_COLLISION", 2)
  setEnum("MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY", 3)
  setEnum("MODIFIER_STATE_ROOTED", 4)
  setEnum("MODIFIER_STATE_DISARMED", 5)
  setEnum("MODIFIER_STATE_UNSELECTABLE", 6)
  setEnum("MODIFIER_STATE_INVULNERABLE", 7)
  setEnum("MODIFIER_STATE_NO_HEALTH_BAR", 8)
  setEnum("MODIFIER_STATE_UNTARGETABLE", 9)
  setEnum("MODIFIER_STATE_COMMAND_RESTRICTED", 10)
  setEnum("MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE", 101)
  setEnum("MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE", 102)
  setEnum("MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS", 103)
  setEnum("MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS", 104)
  setEnum("MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT", 105)
  setEnum("MODIFIER_PROPERTY_MOVESPEED_LIMIT", 106)
  setEnum("MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE", 107)
  setEnum("MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS", 108)
  setEnum("MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT", 109)
  setEnum("MODIFIER_PROPERTY_OVERRIDE_ANIMATION", 110)
  setEnum("MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL", 111)
  setEnum("MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE", 112)
  setEnum("MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING", 113)
  setEnum("MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", 114)
  setEnum("MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 115)
  setEnum("MODIFIER_EVENT_ON_ATTACK_LANDED", 116)

  rawset(_G, "IsServer", function() return true end)
  rawset(_G, "IsClient", function() return false end)
  rawset(_G, "class", function(base)
   local c = base or {}
   c.__index = c
   setmetatable(c, { __call = function(cls, ...) return setmetatable({}, cls) end })
   return c
  end)
  rawset(_G, "Vector", makeVec)
  rawset(_G, "DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return (p or "u") .. "_" .. uniqueSeq end)
  rawset(_G, "LinkLuaModifier", function(name, file, motion) linkMap[name] = { file = file, motion = motion } end)
  rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, p.z) end)
  rawset(_G, "GetGroundHeight", function(p) return p.z or 128 end)
  rawset(_G, "GridNav", { IsTraversable = function() return true end, IsBlocked = function() return false end })
  rawset(_G, "FindClearSpaceForUnit", function(u, pos)
   u._pos = makeVec(pos.x, pos.y, pos.z)
   table.insert(clearSpaceCalls, { unit = u, pos = makeVec(pos.x, pos.y, pos.z) })
  end)
  rawset(_G, "EmitSoundOnLocationWithCaster", function(pos, name)
   table.insert(soundLog, { name = name, pos = makeVec(pos.x, pos.y, pos.z) })
  end)
  rawset(_G, "CustomGameEventManager", { RegisterListener = function() end })
  rawset(_G, "PrecacheUnitByNameSync", function() end)
  rawset(_G, "PrecacheResource", function() end)
  rawset(_G, "ListenToGameEvent", function() end)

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
     if th.at <= target and (not nextAt or th.at < nextAt) then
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

  rawset(_G, "ParticleManager", {
   CreateParticle = function(_, path, pattach, owner)
    fxSeq = fxSeq + 1
    particles[fxSeq] = { path = path, pattach = pattach, owner = owner, cps = {}, destroyed = false, released = false }
    return fxSeq
   end,
   SetParticleControl = function(_, id, cp, v) if particles[id] then particles[id].cps[cp] = v end end,
   SetParticleControlForward = function() end,
   ReleaseParticleIndex = function(_, id) if particles[id] then particles[id].released = true end end,
   DestroyParticle = function(_, id) if particles[id] then particles[id].destroyed = true end end,
  })

  rawset(_G, "ProjectileManager", {
   CreateTrackingProjectile = function(_, opts)
    projSeq = projSeq + 1
    local rec = { id = projSeq, opts = opts }
    table.insert(projectiles, rec)
    return projSeq
   end,
  })

  local function makeUnit(name, pos, team, opts)
   opts = opts or {}
   local u = {
    _name = name,
    _pos = makeVec(pos.x, pos.y, pos.z),
    _fwd = makeVec(1, 0, 0),
    _team = team,
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or (opts.hp or 1000),
    _mana = opts.mana or 500,
    _alive = true,
    _null = false,
    _mods = {},
    _abilities = {},
    _scepter = opts.scepter == true,
    _baseDmgMin = opts.baseDmg or 100,
    _baseDmgMax = opts.baseDmg or 100,
    _extDmgPct = 0,
    _extDmgFlat = 0,
    _baseArmor = opts.baseArmor or 3,
    _extArmorBonus = 0,
    _baseMR = opts.baseMR or 25,
    _hMotion = opts.hMotion == true,
    _vMotion = opts.vMotion == true,
    _boss = opts.boss == true,
    _attacks = {},
    winterFoe = opts.winterFoe == true,
    boss = opts.bossFlag == true,
    winterBoss = opts.winterBoss == true,
    wcPractice = opts.wcPractice == true,
    wcDummy = opts.wcDummy == true,
   }
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:GetUnitName() return self._name end
   function u:GetTeamNumber() return self._team end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
   function u:SetForwardVector(f) self._fwd = f:Normalized() end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:SetHealth(hp) self._hp = math.max(0, math.min(self._maxHp, hp)) if self._hp <= 0 then self._alive = false end end
   function u:SetBaseMaxHealth(hp) self._maxHp = hp end
   function u:SetMaxHealth(hp) self._maxHp = hp end
   function u:GetMana() return self._mana end
   function u:SpendMana(n) self._mana = self._mana - n end
   function u:IsRealHero() return opts.hero == true end
   function u:IsIllusion() return false end
   function u:HasScepter() return self._scepter end
   function u:IsMagicImmune() return false end
   function u:IsStunned() return self._stunned == true end
   function u:IsRooted() return self._rooted == true end
   function u:IsDisarmed() return false end
   function u:IsChanneling() return false end
   function u:IsHexed() return false end
   function u:IsAttackImmune() return false end
   function u:IsBoss() return self._boss end
   function u:IsCurrentlyHorizontalMotionControlled() return self._hMotion end
   function u:IsCurrentlyVerticalMotionControlled() return self._vMotion end
   function u:GetSecondsPerAttack() return 0.5 end
   function u:GetBaseDamageMin() return self._baseDmgMin end
   function u:GetBaseDamageMax() return self._baseDmgMax end
   function u:GetPhysicalArmorBaseValue() return self._baseArmor end
   function u:GetBaseMagicalResistanceValue() return self._baseMR end
   function u:GetAverageTrueAttackDamage()
    if getterQueryGuard.active then getterQueryGuard.calls = getterQueryGuard.calls + 1 end
    local base = 0.5 * (self._baseDmgMin + self._baseDmgMax)
    local modPct, modFlat = 0, 0
    local pMod = self._mods.modifier_wc_pressure
    if pMod then
     modPct = pMod:GetModifierBaseDamageOutgoing_Percentage() or 0
     modFlat = pMod:GetModifierPreAttack_BonusDamage() or 0
    end
    return base * (1 + (self._extDmgPct + modPct) / 100) + self._extDmgFlat + modFlat
   end
   function u:GetPhysicalArmorValue()
    if getterQueryGuard.active then getterQueryGuard.calls = getterQueryGuard.calls + 1 end
    local modArmor = 0
    local pMod = self._mods.modifier_wc_pressure
    if pMod then modArmor = pMod:GetModifierPhysicalArmorBonus() or 0 end
    return self._baseArmor + self._extArmorBonus + modArmor
   end
   function u:EmitSound(name) table.insert(soundLog, { name = name, unit = self }) end
   function u:StartGestureWithPlaybackRate(act, rate) table.insert(gestureLog, { act = act, rate = rate }) end
   function u:PerformAttack(target) table.insert(self._attacks, target) end
   function u:SetCursorCastTarget(t) self._cursorTarget = t end
   function u:FindAbilityByName(k) return self._abilities[k] end
   function u:HasModifier(k) return self._mods[k] ~= nil end
   function u:FindModifierByName(k) return self._mods[k] end
   function u:RemoveModifierByName(k)
    local mod = self._mods[k]
    self._mods[k] = nil
    if mod and not mod._destroyed then
     mod._destroyed = true
     if mod.OnDestroy then mod:OnDestroy() end
    end
   end
   function u:RemoveHorizontalMotionController() self._hMotionCtrl = nil end
   function u:RemoveVerticalMotionController() self._vMotionCtrl = nil end
   function u:AddNewModifier(caster, ability, k, kv)
    local cls = rawget(_G, k)
    local mod
    if cls then
     mod = cls()
    else
     mod = {}
    end
    mod._name = k
    mod._parent = u
    mod._caster = caster
    mod._ability = ability
    mod._stacks = 0
    mod._kv = kv or {}
    mod._destroyed = false
    mod.GetParent = function(s) return s._parent end
    mod.GetCaster = function(s) return s._caster end
    mod.GetAbility = function(s) return s._ability end
    mod.GetStackCount = function(s) return s._stacks end
    mod.SetStackCount = function(s, n) s._stacks = n end
    mod.IncrementStackCount = function(s) s._stacks = s._stacks + 1 end
    mod.SetHasCustomTransmitterData = function(s, b) s._tx = b end
    mod.SendBuffRefreshToClients = function(s) s._refreshes = (s._refreshes or 0) + 1 end
    mod.ApplyHorizontalMotionController = function(s) u._hMotionCtrl = s; return true end
    mod.ApplyVerticalMotionController = function(s) u._vMotionCtrl = s; return true end
    mod.IsNull = function(s) return s._destroyed == true end
    mod.Destroy = function(s)
     if s._destroyed then return end
     s._destroyed = true
     if u._mods[s._name] == s then u._mods[s._name] = nil end
     if s.OnDestroy then s:OnDestroy() end
    end
    u._mods[k] = mod
    if mod.OnCreated then mod:OnCreated(kv) end
    if mod._destroyed then return nil end
    return mod
   end
   if opts.track ~= false then table.insert(allUnits, u) end
   return u
  end

  rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
   if name == "npc_dota_thinker" and blockThinkerSpawn then return nil end
   local ent = makeUnit(name, pos, team, { track = false })
   if name == "npc_dota_thinker" then table.insert(createdAnchors, ent) end
   return ent
  end)
  rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
   local ent = makeUnit(cls, (kv and kv.origin) or makeVec(0, 0, 128), 4, { track = false })
   if cls == "info_target" then table.insert(infoTargets, ent) end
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
    if req.victim._onDamaged then req.victim._onDamaged(req) end
   end
   return req.damage
  end)

  -- Stub winter.trace cleanly so no side effects leak
  package.loaded["winter.trace"] = {
   event = function() end,
   particleCreate = function() end,
   particlePop = function() end,
   particleDestroy = function() end,
   entityCreate = function() end,
   entityRemove = function() end,
  }

  local X = require("winter.pack_common")
  local S = require("winter.pack_sven")
  require("winter.modifier_wc_sven_bolt_flight")
  local W = require("winter.pack")
  W.init({})
  assert(linkMap["modifier_wc_sven_anchor"], "modifier_wc_sven_anchor must be linked in W.init")
  assert(linkMap["modifier_wc_sven_bolt_flight"], "modifier_wc_sven_bolt_flight must be linked in pack_sven")
  assert(linkMap["modifier_wc_sven_bolt_flight"].motion == 3, "modifier_wc_sven_bolt_flight must use LUA_MODIFIER_MOTION_BOTH")

  local function makeStormBolt(caster, opts)
   opts = opts or {}
   local base = {
    _cd = 12,
    _mana = 110,
    _nativeCasts = 0,
    GetAbilityName = function() return "sven_storm_bolt" end,
    GetSpecialValueFor = function(_, k)
     if k == "bolt_speed" then return 1000 end
     if k == "bolt_aoe" then return 255 end
     if k == "bolt_stun_duration" then return 1.6 end
     if k == "scepter_bonus_damage" then return 100 end
     return 0
    end,
    GetAbilityDamage = function() return opts.dmg or 200 end,
    GetCooldown = function(s, lvl) return s._cd - (lvl or 0) end,
    GetManaCost = function(s, lvl) return s._mana + (lvl or 0) * 10 end,
    OnSpellStart = function(s)
     s._nativeCasts = s._nativeCasts + 1
     if opts.onNativeCast then opts.onNativeCast(caster, caster._cursorTarget) end
    end,
   }
   caster._abilities.sven_storm_bolt = base
   local ab = wc_sven_storm_bolt()
   ab.BaseClass = { GetCooldown = function() return 99 end, GetManaCost = function() return 99 end }
   ab.GetAbilityName = function() return "wc_sven_storm_bolt" end
   ab.GetCaster = function() return caster end
   ab.GetCursorTarget = function() return ab._target end
   ab.IsActivated = function() return true end
   ab.IsNull = function() return false end
   caster._abilities.wc_sven_storm_bolt = ab
   return ab, base
  end

  -- =========================================================================
  -- (a) G1 Storm Hammer: cooldown/mana delegation, dead-target anchor, 4-bounce cap, ally 50%, Scepter, fallback
  -- =========================================================================
  do
   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true, mana = 500 })
   local ab, base = makeStormBolt(sven, { dmg = 200 })
   assert(ab:GetCooldown(2) == 10, "wc_sven_storm_bolt:GetCooldown must delegate to base sven_storm_bolt")
   assert(ab:GetManaCost(1) == 120, "wc_sven_storm_bolt:GetManaCost must delegate to base sven_storm_bolt")
   -- Dynamic GetCastRange delegation (pack.lua:67)
   base.GetCastRange = function() return 600 end
   assert(ab:GetCastRange(nil, nil) == 600, "GetCastRange must delegate to native sven_storm_bolt (600)")
   base.GetCastRange = function() return 780 end
   sven._scepter = true
   assert(ab:GetCastRange(nil, nil) == 780, "GetCastRange must return native Scepter range (780)")
   base.GetCastRange = function() return 910 end
   assert(ab:GetCastRange(nil, nil) == 910, "GetCastRange must follow native value dynamically (910), not hardcode 780/600")
   base.GetCastRange = nil
   assert(ab:GetCastRange(nil, nil) == 780, "GetCastRange fallback with Scepter must return 780")
   sven._scepter = false
   assert(ab:GetCastRange(nil, nil) == 600, "GetCastRange fallback without Scepter must return 600")

   local t1 = makeUnit("creep1", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 150, maxHp = 150 })
   local ally = makeUnit("ally", makeVec(500, 0, 128), 2, { hero = true, hp = 1000, maxHp = 1000 })
   local t2 = makeUnit("creep2", makeVec(700, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local t3 = makeUnit("creep3", makeVec(950, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local t4 = makeUnit("creep4", makeVec(1200, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local t5 = makeUnit("creep5", makeVec(1450, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })

   ab._target = t1
   local startMana = sven:GetMana()
   S.bolt(ab)
   assert(#projectiles == 1, "Initial Storm Hammer must launch 1 projectile")
   assert(projectiles[1].opts.Source == sven, "Initial cast originates from Sven")

   -- Hit #1 kills t1 and removes entity before repeatDelay expires
   local p1 = projectiles[1]
   ab:OnProjectileHitHandle(t1, t1:GetAbsOrigin(), p1.id)
   assert(not t1:IsAlive(), "t1 must die on hit #1")
   UTIL_Remove(t1)
   advanceTime(0.20)

   -- Bounce #1 -> ally (from dead/removed t1's impact point via anchor!)
   assert(#projectiles == 2, "Bounce #1 must fire after repeatDelay")
   local p2 = projectiles[2]
   assert(p2.opts.Target == ally, "Bounce #1 must target closest unseen unit (ally)")
   assert(p2.opts.Source ~= sven, "Bounce from dead/removed target must NEVER originate from Sven!")
   assert(#createdAnchors == 1, "Exactly one npc_dota_thinker anchor must be spawned")
   local anchor1 = createdAnchors[1]
   assert(p2.opts.Source == anchor1, "Bounce #1 Source must be the spawned anchor")
   assert((anchor1:GetAbsOrigin() - makeVec(300, 0, 128)):Length2D() < 0.01, "Anchor must sit at exact impact point p")
   assert((p2.opts.vSourceLoc - makeVec(300, 0, 208)):Length() < 0.01, "vSourceLoc must match impact point + z80")
   assert(p2.opts.iSourceAttachment == DOTA_PROJECTILE_ATTACHMENT_NONE, "Anchor launch must use DOTA_PROJECTILE_ATTACHMENT_NONE")
   assert(anchor1:HasModifier("modifier_wc_sven_anchor"), "Anchor must have modifier_wc_sven_anchor")

   -- Hit #2 on ally: anchor cleaned up, ally takes 50% dmg & 50% stun
   ab:OnProjectileHitHandle(ally, ally:GetAbsOrigin(), p2.id)
   assert(removedEnts[anchor1], "Anchor must be removed immediately upon projectile hit")
   assert(approx(ally:GetHealth(), 900, 0.01), "Ally must take 50% Storm Hammer damage (100)")
   local allyStun = ally:FindModifierByName("modifier_stunned")
   assert(allyStun and approx(allyStun._kv.duration, 0.8, 0.01), "Ally must take 50% Storm Hammer stun (0.8s)")

   -- Bounce #2: ally is alive and still at (500,0,128), so alive target Source is reused with HITLOCATION
   advanceTime(0.20)
   assert(#projectiles == 3, "Bounce #2 must fire")
   assert(projectiles[3].opts.Source == ally, "Alive stationary bounce source should reuse entity")
   assert(projectiles[3].opts.iSourceAttachment == DOTA_PROJECTILE_ATTACHMENT_HITLOCATION)
   assert(#createdAnchors == 1, "No extra anchor needed for alive stationary target")

   -- Move t2 > 64u away after impact #3 to verify moved-target anchor spawn too
   ab:OnProjectileHitHandle(t2, t2:GetAbsOrigin(), projectiles[3].id)
   t2:SetAbsOrigin(makeVec(700, 200, 128))
   advanceTime(0.20)
   assert(#projectiles == 4, "Bounce #3 must fire")
   assert(#createdAnchors == 2, "Moved target (>64u from impact p) must spawn anchor at p")
   assert(projectiles[4].opts.Source == createdAnchors[2] and projectiles[4].opts.Source ~= sven)
   ab:OnProjectileHitHandle(t3, t3:GetAbsOrigin(), projectiles[4].id)
   assert(removedEnts[createdAnchors[2]], "Moved-target anchor must be cleaned up on hit")

   -- Bounce #4 -> t4 (5th total hit, final hit!)
   advanceTime(0.20)
   assert(#projectiles == 5, "Bounce #4 must fire (5 total hits)")
   ab:OnProjectileHitHandle(t4, t4:GetAbsOrigin(), projectiles[5].id)
   advanceTime(0.50)
   assert(#projectiles == 5, "Strictly 4 bounces (5 total hits), must stop even with t5 in range")
   assert(sven:GetMana() == startMana, "Zero extra mana deducted per Storm Hammer bounce")

   -- Fallback to info_target + abort cleanup on epoch change
   blockThinkerSpawn = true
   local tDie = makeUnit("creepDie", makeVec(200, 200, 128), 3, { winterFoe = true, hp = 100, maxHp = 100 })
   local tNext = makeUnit("creepNext", makeVec(400, 200, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { sven, tDie, tNext }
   ab._target = tDie
   S.bolt(ab)
   local pDie = projectiles[#projectiles]
   ab:OnProjectileHitHandle(tDie, tDie:GetAbsOrigin(), pDie.id)
   advanceTime(0.20)
   assert(#infoTargets == 1, "Fallback info_target must spawn when npc_dota_thinker returns nil")
   local fbAnchor = infoTargets[1]
   assert(projectiles[#projectiles].opts.Source == fbAnchor and projectiles[#projectiles].opts.Source ~= sven)
   X.epoch = X.epoch + 1
   advanceTime(0.05)
   assert(removedEnts[fbAnchor], "Fallback anchor must be cleaned up on epoch abort")
   blockThinkerSpawn = false

   -- Scepter Hero-as-Projectile flight (Package 5): modifier_wc_sven_bolt_flight drives
   -- Sven himself across hit 0 + 4 bounces (5 total hits, 0 extra mana, 0 legacy OnSpellStart,
   -- excludes Sven from self-bounce, cleans up FX and settles via FindClearSpaceForUnit).
   sven._scepter = true
   sven:SetAbsOrigin(makeVec(0, 0, 128))
   local sTarget = makeUnit("sTarget", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 100, maxHp = 100 })
   local sAlly = makeUnit("sAlly", makeVec(600, 0, 128), 2, { hero = true, hp = 1000, maxHp = 1000 })
   local s2 = makeUnit("s2", makeVec(900, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local s3 = makeUnit("s3", makeVec(1200, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local s4 = makeUnit("s4", makeVec(1500, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   local s5 = makeUnit("s5", makeVec(1800, 0, 128), 3, { winterFoe = true, hp = 2000, maxHp = 2000 })
   allUnits = { sven, sTarget, sAlly, s2, s3, s4, s5 }
   local sAb, sBase = makeStormBolt(sven, { dmg = 200 })
   sAb._target = sTarget
   local sMana0 = sven:GetMana()
   local projBefore = #projectiles
   local anchorsBefore = #createdAnchors
   local fxStart = fxSeq
   clearSpaceCalls = {}
   local svenHp0 = sven:GetHealth()
   S.bolt(sAb)
   assert(sBase._nativeCasts == 0, "Package 5 Scepter must NOT call legacy native o:OnSpellStart()")
   assert(#projectiles == projBefore, "Package 5 Scepter must NOT fall back to plain tracking projectiles")
   local fMod = sven:FindModifierByName("modifier_wc_sven_bolt_flight")
   assert(fMod ~= nil, "Scepter cast must attach modifier_wc_sven_bolt_flight on Sven")
   local dt = 0.03
   for _ = 1, 80 do
    if not sven:HasModifier("modifier_wc_sven_bolt_flight") then break end
    now = now + dt
    fMod:UpdateHorizontalMotion(sven, dt)
    if not fMod:IsNull() then fMod:UpdateVerticalMotion(sven, dt) end
   end
   assert(not sven:HasModifier("modifier_wc_sven_bolt_flight"), "Scepter flight must complete and detach cleanly")
   assert(#projectiles == projBefore, "Scepter bounces 1..4 must keep Sven flying, zero fallback projectiles")
   assert(#createdAnchors == anchorsBefore, "Scepter hero-as-projectile needs no bounce anchor thinkers")
   assert(sven:GetMana() == sMana0, "Zero extra mana deducted across Scepter 5-hit chain")
   assert(sven:GetHealth() == svenHp0 and not sven:HasModifier("modifier_stunned"), "Sven must never damage or stun himself")
   assert(not sTarget:IsAlive(), "sTarget must die on hit 0")
   assert(approx(sAlly:GetHealth(), 850, 0.01), "Ally must take 50% Scepter Storm Hammer damage (150)")
   assert(approx(s2:GetHealth(), 1700, 0.01), "s2 must take full Scepter hit (300)")
   assert(approx(s3:GetHealth(), 1700, 0.01), "s3 must take full Scepter hit (300)")
   assert(approx(s4:GetHealth(), 1700, 0.01), "s4 must take full Scepter hit (300)")
   assert(s5:GetHealth() == 2000, "Strictly 4 bounces (5 total hits), s5 must not be hit")
   assert(sAb.links == nil, "Scepter cleanup must leave a.links cleared")
   assert(#clearSpaceCalls >= 1 and clearSpaceCalls[#clearSpaceCalls].unit == sven, "Scepter flight must settle Sven via FindClearSpaceForUnit")
   local boltFxCount = 0
   for id = fxStart + 1, fxSeq do
    local p = particles[id]
    if p and (p.path:find("sven_spell_storm_bolt", 1, true)) then
     boltFxCount = boltFxCount + 1
     assert(p.destroyed and p.released, "Flight particle " .. p.path .. " must be destroyed and released")
    end
   end
   assert(boltFxCount == 2, "Scepter flight must manage both bolt and lightning FX handles")
  end

  -- =========================================================================
  -- (b) G2 Great Cleave 3-front shockwave invariant
  -- =========================================================================
  do
   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true })
   sven._abilities.sven_great_cleave = {
    GetLevel = function() return 4 end,
    GetAbilityName = function() return "sven_great_cleave" end,
    GetSpecialValueFor = function(_, k) return k == "great_cleave_damage" and 100 or 0 end,
   }
   local foe1 = makeUnit("foe1", makeVec(200, 0, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   local foeFar = makeUnit("foeFar", makeVec(600, 80, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { sven, foe1, foeFar }
   local m = { h = sven, on = { 0, 1, 0, 0 }, record = function() end }
   damageLog = {}
   local fxBefore = fxSeq
   S.wave(m, { target = foe1, original_damage = 100 })
   S.wave(m, { target = foe1, original_damage = 100 })
   assert(fxSeq == fxBefore, "Wave must NOT fire on 1st or 2nd attack")
   S.wave(m, { target = foe1, original_damage = 100 })
   assert(fxSeq == fxBefore + 3, "Every 3rd attack must create 3 Great Cleave particle fronts")
   advanceTime(1.5)
   assert(foeFar:GetHealth() == 900, "Shockwave must hit distant enemy in corridor once for cleave damage")
  end

  -- =========================================================================
  -- (c) G3 Warcry smooth creep push & preserved attack-while-moving
  -- =========================================================================
  do
   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true })
   sven._mods.modifier_sven_warcry = {}
   local creep = makeUnit("creep", makeVec(80, 20, 128), 3, { winterFoe = true, hp = 500, maxHp = 500 })
   local boss1 = makeUnit("boss1", makeVec(80, -20, 128), 3, { winterFoe = true, bossFlag = true, hp = 5000, maxHp = 5000 })
   local boss2 = makeUnit("boss2", makeVec(90, 25, 128), 3, { winterFoe = true, winterBoss = true, hp = 5000, maxHp = 5000 })
   local boss3 = makeUnit("boss3", makeVec(95, -25, 128), 3, { winterFoe = true, boss = true, hp = 5000, maxHp = 5000 })
   local practice = makeUnit("practice", makeVec(100, 15, 128), 3, { winterFoe = true, wcPractice = true, hp = 500, maxHp = 500 })
   local motionUnit = makeUnit("motion", makeVec(105, -15, 128), 3, { winterFoe = true, hMotion = true, hp = 500, maxHp = 500 })
   allUnits = { sven, creep, boss1, boss2, boss3, practice, motionUnit }

   clearSpaceCalls = {}
   gestureLog = {}
   soundLog = {}
   damageLog = {}
   local m = { h = sven, on = { 0, 0, 1, 0 }, record = function() end }

   -- Tick 0: initialize lastStep/lastTickAt
   S.tick(m)
   local cPos0 = creep:GetAbsOrigin()
   local b1Pos0, b2Pos0, b3Pos0 = boss1:GetAbsOrigin(), boss2:GetAbsOrigin(), boss3:GetAbsOrigin()
   local pPos0, mPos0 = practice:GetAbsOrigin(), motionUnit:GetAbsOrigin()

   -- Tick 1: advance 0.03s, Sven walks 12u forward
   now = now + 0.03
   sven:SetAbsOrigin(makeVec(12, 0, 128))
   S.tick(m)
   local movedCreep = (creep:GetAbsOrigin() - cPos0):Length2D()
   assert(movedCreep > 0.5 and movedCreep <= 15.01, "Warcry push must be smooth velocity-bounded (<= 15u/tick), got " .. tostring(movedCreep))
   assert(#clearSpaceCalls == 0, "Mid-push must use SetAbsOrigin, NOT FindClearSpaceForUnit snap!")
   assert(creep:GetHealth() == 500 and not creep:HasModifier("modifier_stunned"), "Warcry push must deal 0 damage and 0 stun")
   assert((boss1:GetAbsOrigin() - b1Pos0):Length2D() == 0, "boss=true must never be pushed")
   assert((boss2:GetAbsOrigin() - b2Pos0):Length2D() == 0, "winterBoss=true must never be pushed")
   assert((boss3:GetAbsOrigin() - b3Pos0):Length2D() == 0, "IsBoss()==true must never be pushed")
   assert((practice:GetAbsOrigin() - pPos0):Length2D() == 0, "wcPractice must never be pushed")
   assert((motionUnit:GetAbsOrigin() - mPos0):Length2D() == 0, "Motion-controlled unit must never be pushed")
   assert(#sven._attacks == 1, "Warcry attack-while-moving must still call PerformAttack")
   assert(#gestureLog == 1 and gestureLog[1].act == ACT_DOTA_ATTACK, "Warcry attack must trigger ACT_DOTA_ATTACK gesture")
   local sawCleaveSfx = false
   for _, s in ipairs(soundLog) do if s.name == "Hero_Sven.GreatCleave" then sawCleaveSfx = true end end
   assert(sawCleaveSfx, "Warcry attack must emit Hero_Sven.GreatCleave")

   -- End Warcry -> settle pushed creep cleanly via FindClearSpaceForUnit
   sven._mods.modifier_sven_warcry = nil
   now = now + 0.03
   S.tick(m)
   assert(#clearSpaceCalls == 1 and clearSpaceCalls[1].unit == creep, "Ending Warcry must settle only pushed normal creep with FindClearSpaceForUnit")

   -- Blink guard: moving >= 96u in one tick must NOT push
   sven._mods.modifier_sven_warcry = {}
   local beforeBlink = creep:GetAbsOrigin()
   now = now + 0.03
   sven:SetAbsOrigin(beforeBlink + makeVec(200, 0, 0))
   S.tick(m)
   assert((creep:GetAbsOrigin() - beforeBlink):Length2D() == 0, "Blink (>=96u) must not push creeps")

   -- Arena court boundary guard: Warcry push must clamp smoothly to ArenaCfg.courtLimit() without clipping out
   local ArenaCfg = require("winter.arena_cfg")
   local lim = ArenaCfg.courtLimit()
   local edgeCreep = makeUnit("edgeCreep", makeVec(lim - 2, 10, 128), 3, { winterFoe = true, hp = 500, maxHp = 500 })
   sven:SetAbsOrigin(makeVec(lim - 60, 0, 128))
   sven:SetForwardVector(makeVec(1, 0, 0))
   allUnits = { sven, edgeCreep }
   m.lastStep = nil
   m.lastTickAt = nil
   S.tick(m)
   now = now + 0.03
   sven:SetAbsOrigin(makeVec(lim - 48, 0, 128))
   S.tick(m)
   assert(edgeCreep:GetAbsOrigin().x <= lim + 0.01 and edgeCreep:GetAbsOrigin().y <= lim + 0.01,
    "Warcry push must clamp smoothly to ArenaCfg.courtLimit() (" .. tostring(lim) .. "), got x=" .. tostring(edgeCreep:GetAbsOrigin().x))
   -- Already outside court: must NOT snap backward
   local outsideCreep = makeUnit("outsideCreep", makeVec(lim + 80, 10, 128), 3, { winterFoe = true, hp = 500, maxHp = 500 })
   allUnits = { sven, outsideCreep }
   local out0 = outsideCreep:GetAbsOrigin()
   now = now + 0.03
   sven:SetAbsOrigin(makeVec(lim + 20, 0, 128))
   S.tick(m)
   assert((outsideCreep:GetAbsOrigin() - out0):Length2D() == 0, "Already out-of-bounds creep must not snap backward")
  end

  -- =========================================================================
  -- (d) G4 Innate Armor <-> Attack (sven_wrath_of_god)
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
    val = function() return 0 end,
    foes = function() end,
    mod = function(name, props)
     local k = "modifier_wc_" .. name
     local cls = class({})
     rawset(_G, k, cls)
     function cls:DeclareFunctions() return props or {} end
     return cls
    end,
    buff = function(caster, unit, key, dur, ability)
     return unit:AddNewModifier(caster, ability, "modifier_wc_" .. key, { duration = dur })
    end,
   }
   require("winter.momentum")(R)
   local S4 = R.modules.sven
   assert(S4 and S4.CFG == cfg.pressure, "Sven G4 module must expose S.CFG = complex_cfg.pressure")

   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true, baseDmg = 100, baseArmor = 3, baseMR = 25 })
   local m4 = {
    kind = "sven",
    h = sven,
    on = { 0, 0, 0, 1 },
    has = function(s, k, i) return s.kind == k and s.on[i] == 1 end,
   }

   -- Baseline (0 attackers, 0 bonus attack, 0 bonus armor)
   S4.tick(m4, nil, sven, m4.on)
   local pMod = sven:FindModifierByName("modifier_wc_pressure")
   assert(pMod, "modifier_wc_pressure must be applied when G4 is active")
   assert(pMod:GetTexture() == "sven_wrath_of_god", "G4 texture must be sven_wrath_of_god")
   local baseArmorBonus = pMod:GetModifierPhysicalArmorBonus()
   assert(approx(pMod:GetModifierBaseDamageOutgoing_Percentage(), 50, 0.01), "0 attackers => +50% dmgPct")
   assert(approx(baseArmorBonus, -8, 0.01), "0 attackers, 0 atkGain => -8 armorFromCurve")
   assert(approx(pMod:GetModifierMagicalResistanceBonus(), -12.5, 0.01), "0 attackers => -12.5% MR")
   assert(approx(pMod:GetModifierPreAttack_BonusDamage(), 0, 0.01), "0 extArmorGain => 0 flat dmgBonus")
   local stText = S4.status(m4)
   assert(type(stText) == "string" and stText:find("Innate"), "S.status must return concise Innate readout when G4 active")

   -- Zero recursion inside all 4 modifier getters
   getterQueryGuard.active = true
   getterQueryGuard.calls = 0
   local _ = pMod:GetModifierBaseDamageOutgoing_Percentage()
   _ = pMod:GetModifierPreAttack_BonusDamage()
   _ = pMod:GetModifierPhysicalArmorBonus()
   _ = pMod:GetModifierMagicalResistanceBonus()
   getterQueryGuard.active = false
   assert(getterQueryGuard.calls == 0, "Modifier getters must return cached values without querying hero stats!")

   -- God's Strength (+160% of 100 = +160 bonus dmg) must raise armor immediately and converge cleanly!
   sven._extDmgPct = 160
   local refreshesBefore = pMod._refreshes or 0
   S4.tick(m4, nil, sven, m4.on)
   local gsArmor1 = pMod:GetModifierPhysicalArmorBonus()
   assert(approx(gsArmor1, 0, 0.01), "God's Strength (+160 dmg) must raise armor by +8.0 (from -8 to 0), got " .. tostring(gsArmor1))
   assert(approx(m4.svenInnate.armorFromAtk, 8, 0.01) and approx(m4.svenInnate.armorFromCurve, -8, 0.01),
    "m.svenInnate must expose armorFromAtk=8 and armorFromCurve=-8 at n=0")
   assert((pMod._refreshes or 0) > refreshesBefore, "God's Strength armor change must call SendBuffRefreshToClients for Client-VM HUD sync")
   S4.tick(m4, nil, sven, m4.on)
   S4.tick(m4, nil, sven, m4.on)
   assert(approx(pMod:GetModifierPhysicalArmorBonus(), gsArmor1, 0.001), "Fixed-point convergence required (no feedback drift)")

   -- Verify sven_16 (+25%) visibly scales God's Strength armorFromAtk (+8 -> +10) and Client-VM round-trip!
   local savedSf = package.loaded["winter.snowflakes"]
   package.loaded["winter.snowflakes"] = { getStat = function(_, k) return k == "sven_16" and 25 or 0 end }
   sven.GetPlayerOwnerID = function() return 0 end
   S4.tick(m4, nil, sven, m4.on)
   assert(approx(m4.svenInnate.armorFromAtk, 10, 0.01) and approx(pMod:GetModifierPhysicalArmorBonus(), 2, 0.01),
    "sven_16 (+25%) must scale God's Strength armorFromAtk from 8 to 10 (total armorBonus 2 at n=0)")
   local gsClient = modifier_wc_pressure()
   gsClient:HandleCustomTransmitterData(pMod:AddCustomTransmitterData())
   assert(approx(gsClient:GetModifierPhysicalArmorBonus(), 2, 0.001), "Client-VM copy must display updated God's Strength armorBonus=2")
   package.loaded["winter.snowflakes"] = savedSf
   sven.GetPlayerOwnerID = nil
   S4.tick(m4, nil, sven, m4.on)

   -- Daedalus (+88 flat) + Warcry (+20 external armor) -> bidirectional coupling!
   sven._extDmgFlat = 88
   sven._extArmorBonus = 20
   S4.tick(m4, nil, sven, m4.on)
   local expectedArmor = math.min(cfg.pressure.maxArmorTotal, 248 * cfg.pressure.armorPerAtkGain - 8)
   local expectedDmgBonus = math.min(cfg.pressure.maxDmgBonus, 20 * cfg.pressure.dmgPerArmor)
   assert(approx(pMod:GetModifierPhysicalArmorBonus(), expectedArmor, 0.01), "Bonus flat dmg must also raise armor")
   assert(approx(pMod:GetModifierPreAttack_BonusDamage(), expectedDmgBonus, 0.01), "External armor must raise bonus attack damage")
   S4.tick(m4, nil, sven, m4.on)
   assert(approx(pMod:GetModifierPhysicalArmorBonus(), expectedArmor, 0.001), "Bidirectional coupling must hold exact fixed point")
   assert(approx(pMod:GetModifierPreAttack_BonusDamage(), expectedDmgBonus, 0.001), "Bidirectional coupling must hold exact fixed point")

   -- Unique attacker pressure curve (5 = neutral, 15 = max defensive trade-off)
   local attackers = {}
   for i = 1, 15 do
    attackers[i] = makeUnit("atk" .. i, makeVec(100 + i, 0, 128), 3, { winterFoe = true })
   end
   -- Non-foe / wrong target ignored
   local allyAtk = makeUnit("allyAtk", makeVec(10, 0, 128), 2, { winterFoe = false })
   S4.attack(m4, { target = sven, attacker = allyAtk }, sven, m4.on)
   S4.attack(m4, { target = attackers[1], attacker = attackers[2] }, sven, m4.on)
   for i = 1, 5 do S4.attack(m4, { target = sven, attacker = attackers[i] }, sven, m4.on) end
   S4.tick(m4, nil, sven, m4.on)
   assert(pMod:GetStackCount() == 5, "Must count exactly 5 unique enemy attackers on Sven")
   assert(approx(pMod:GetModifierBaseDamageOutgoing_Percentage(), 0, 0.01), "5 attackers => neutral 0% dmgPct")
   assert(approx(pMod:GetModifierMagicalResistanceBonus(), 0, 0.01), "5 attackers => neutral 0% MR")
   assert(approx(pMod:GetModifierPhysicalArmorBonus(), 248 * cfg.pressure.armorPerAtkGain, 0.01), "5 attackers => neutral curve + atkGain armor")

   for i = 6, 15 do S4.attack(m4, { target = sven, attacker = attackers[i] }, sven, m4.on) end
   S4.tick(m4, nil, sven, m4.on)
   assert(pMod:GetStackCount() == 15)
   assert(approx(pMod:GetModifierBaseDamageOutgoing_Percentage(), -50, 0.01), "15 attackers => -50% dmgPct")
   assert(approx(pMod:GetModifierMagicalResistanceBonus(), 12.5, 0.01), "15 attackers => +12.5% MR")
   assert(approx(pMod:GetModifierPhysicalArmorBonus(), 248 * cfg.pressure.armorPerAtkGain + 8, 0.01))

   -- Transmitter sync round-trip
   local tx = pMod:AddCustomTransmitterData()
   local clientCopy = modifier_wc_pressure()
   clientCopy:HandleCustomTransmitterData(tx)
   assert(approx(clientCopy:GetModifierPhysicalArmorBonus(), pMod:GetModifierPhysicalArmorBonus(), 0.001))
   assert(approx(clientCopy:GetModifierPreAttack_BonusDamage(), pMod:GetModifierPreAttack_BonusDamage(), 0.001))
   assert(approx(clientCopy:GetModifierBaseDamageOutgoing_Percentage(), pMod:GetModifierBaseDamageOutgoing_Percentage(), 0.001))
   assert(approx(clientCopy:GetModifierMagicalResistanceBonus(), pMod:GetModifierMagicalResistanceBonus(), 0.001))

   -- Extreme caps check
   sven._extDmgFlat = 5000
   sven._extArmorBonus = 500
   S4.tick(m4, nil, sven, m4.on)
   assert(pMod:GetModifierPhysicalArmorBonus() <= cfg.pressure.maxArmorTotal + 0.001, "Armor must obey maxArmorTotal cap")
   assert(pMod:GetModifierPreAttack_BonusDamage() <= cfg.pressure.maxDmgBonus + 0.001, "Bonus damage must obey maxDmgBonus cap")

   -- Attacker expiry after pressure.life
   now = now + cfg.pressure.life + 0.1
   S4.tick(m4, nil, sven, m4.on)
   assert(pMod:GetStackCount() == 0, "Attackers must expire after pressure.life")

   -- Toggle G4 off -> modifier, state, and status cleared
   m4.on[4] = 0
   S4.tick(m4, nil, sven, m4.on)
   assert(not sven:HasModifier("modifier_wc_pressure"), "Toggling G4 off must remove modifier_wc_pressure")
   assert(m4.pressure == nil and m4.svenInnate == nil, "Toggling G4 off must clear cached G4 state")
   assert(S4.status(m4) == nil, "S.status must return nil when G4 is off")
  end
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] sven R7 self-test passed")
 return true
end

return M
