-- Standalone behavioral test suite for Wave 5A Track 4 (Sven Scepter Flight + Bounty Hunter).
-- Usage: luajit-cli.exe <path>/check_pkg5_sven_bh.lua  (or require("winter.check_pkg5_sven_bh").run())
local M = {}

local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-3)
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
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
  "GameRules", "ParticleManager", "ProjectileManager", "FindUnitsInRadius", "FindUnitsInLine",
  "CreateUnitByName", "SpawnEntityFromTableSynchronous", "UTIL_Remove",
  "ApplyDamage", "EmitSoundOnLocationWithCaster", "GetGroundPosition", "GetGroundHeight",
  "GridNav", "FindClearSpaceForUnit", "CustomGameEventManager",
  "PrecacheUnitByNameSync", "PrecacheResource", "ListenToGameEvent",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_TEAM_NEUTRALS",
  "DOTA_UNIT_TARGET_TEAM_BOTH", "DOTA_UNIT_TARGET_TEAM_ENEMY", "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
  "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_HERO",
  "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", "FIND_CLOSEST", "FIND_ANY_ORDER",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL", "DOTA_ModifyGold_Unspecified",
  "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN", "PATTACH_OVERHEAD_FOLLOW",
  "PATTACH_CUSTOMORIGIN", "PATTACH_POINT_FOLLOW",
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_BOTH",
  "ACT_DOTA_ATTACK", "ACT_DOTA_OVERRIDE_ABILITY_1",
  "DOTA_PROJECTILE_ATTACHMENT_NONE", "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION", "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1",
  "DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST",
  "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_NO_UNIT_COLLISION",
  "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY", "MODIFIER_STATE_ROOTED",
  "MODIFIER_STATE_DISARMED", "MODIFIER_STATE_UNSELECTABLE",
  "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_NO_HEALTH_BAR",
  "MODIFIER_STATE_UNTARGETABLE", "MODIFIER_STATE_COMMAND_RESTRICTED",
  "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE",
  "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_MODEL_SCALE",
  "wc_sven_storm_bolt", "wc_client", "wc_track", "wc_toss",
  "modifier_wc_sven_bolt_flight", "modifier_wc_sven_anchor",
  "modifier_wc_client", "modifier_wc_cheese", "modifier_wc_mark",
  "modifier_wc_slow3", "modifier_wc_poison",
 }
 for _, k in ipairs(trackedGlobals) do savedG[k] = rawget(_G, k) end
 local trackedModules = {
  "winter.pack_common", "winter.pack_config", "winter.pack_sven",
  "winter.modifier_wc_sven_bolt_flight", "winter.arena_cfg",
  "winter.hunter", "winter.third_cfg", "winter.trace",
 }
 for _, k in ipairs(trackedModules) do
  savedLoaded[k] = package.loaded[k]
  package.loaded[k] = nil
 end

 local function restore()
  for _, k in ipairs(trackedGlobals) do rawset(_G, k, savedG[k]) end
  for _, k in ipairs(trackedModules) do package.loaded[k] = savedLoaded[k] end
 end

 local ok, err = pcall(function()
  local now = 20.0
  local isSrv = true
  local uniqueSeq, projSeq, fxSeq = 0, 0, 0
  local thinks, allUnits, projectiles, createdAnchors = {}, {}, {}, {}
  local removedEnts, clearSpaceCalls, soundLog, particles, damageLog = {}, {}, {}, {}, {}
  local linkMap = {}
  local particleEntCalls = {}

  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_BOTH", 3)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_FRIENDLY", 1)
  rawset(_G, "DOTA_UNIT_TARGET_BASIC", 1)
  rawset(_G, "DOTA_UNIT_TARGET_HERO", 2)
  rawset(_G, "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", 16)
  rawset(_G, "FIND_CLOSEST", 1)
  rawset(_G, "FIND_ANY_ORDER", 0)
  rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
  rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
  rawset(_G, "DOTA_ModifyGold_Unspecified", 0)
  rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
  rawset(_G, "PATTACH_WORLDORIGIN", 2)
  rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 3)
  rawset(_G, "PATTACH_CUSTOMORIGIN", 4)
  rawset(_G, "PATTACH_POINT_FOLLOW", 5)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "LUA_MODIFIER_MOTION_BOTH", 3)
  rawset(_G, "ACT_DOTA_ATTACK", 1503)
  rawset(_G, "ACT_DOTA_OVERRIDE_ABILITY_1", 1516)
  rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_NONE", 0)
  rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1", 1)
  rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION", 3)
  rawset(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST", 4)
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
  rawset(_G, "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", 110)
  rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 115)
  rawset(_G, "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", 116)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 117)
  rawset(_G, "MODIFIER_PROPERTY_MODEL_SCALE", 118)

  rawset(_G, "IsServer", function() return isSrv end)
  rawset(_G, "IsClient", function() return not isSrv end)
  rawset(_G, "class", function(base)
   local c = base or {}
   c.__index = c
   setmetatable(c, { __call = function(cls) return setmetatable({}, cls) end })
   return c
  end)
  rawset(_G, "Vector", makeVec)
  rawset(_G, "DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return (p or "u") .. "_" .. uniqueSeq end)
  rawset(_G, "LinkLuaModifier", function(name, file, motion) linkMap[name] = { file = file, motion = motion } end)
  rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, 128) end)
  rawset(_G, "GetGroundHeight", function() return 128 end)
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
    particles[fxSeq] = { id = fxSeq, path = path, pattach = pattach, owner = owner, cps = {}, destroyed = false, released = false }
    return fxSeq
   end,
   SetParticleControl = function(_, id, cp, v) if particles[id] then particles[id].cps[cp] = v end end,
   SetParticleControlEnt = function(_, id, cp, ent, attach, attachName, pos)
    if particles[id] then
     table.insert(particleEntCalls, { id = id, path = particles[id].path, cp = cp, ent = ent, attach = attach, attachName = attachName, pos = pos })
    end
   end,
   SetParticleControlForward = function() end,
   ReleaseParticleIndex = function(_, id) if particles[id] then particles[id].released = true end end,
   DestroyParticle = function(_, id) if particles[id] then particles[id].destroyed = true end end,
  })

  rawset(_G, "ProjectileManager", {
   CreateTrackingProjectile = function(_, opts)
    projSeq = projSeq + 1
    table.insert(projectiles, { id = projSeq, opts = opts })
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
    _noDraw = false,
    _mods = {},
    _abilities = {},
    _scepter = opts.scepter == true,
    winterFoe = opts.winterFoe == true,
    wcPractice = opts.wcPractice == true,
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
   function u:GetMana() return self._mana end
   function u:SpendMana(n) self._mana = self._mana - n end
   function u:GetGold() return self._gold or 0 end
   function u:ModifyGold(n) self._gold = (self._gold or 0) + n end
   function u:GetPlayerOwnerID() return opts.pid or 0 end
   function u:GetAverageTrueAttackDamage() return opts.atk or 100 end
   function u:IsRealHero() return opts.hero == true end
   function u:IsIllusion() return false end
   function u:HasScepter() return self._scepter end
   function u:IsMagicImmune() return false end
   function u:PassivesDisabled() return false end
   function u:TriggerSpellAbsorb() return false end
   function u:AddNoDraw() self._noDraw = true end
   function u:RemoveNoDraw() self._noDraw = false end
   function u:EmitSound(name) table.insert(soundLog, { name = name, unit = self }) end
   function u:FindAbilityByName(k) return self._abilities[k] end
   function u:HasModifier(k) return self._mods[k] ~= nil end
   function u:FindModifierByName(k) return self._mods[k] end
   function u:RemoveModifierByName(k)
    local m = self._mods[k]
    self._mods[k] = nil
    if m and not m._destroyed then
     m._destroyed = true
     if m.OnDestroy then m:OnDestroy() end
    end
   end
   function u:RemoveHorizontalMotionController() self._hCtrl = nil end
   function u:RemoveVerticalMotionController() self._vCtrl = nil end
   function u:AddNewModifier(caster, ability, k, kv)
    local cls = rawget(_G, k)
    local mod = cls and cls() or {}
    mod._name = k
    mod._parent = u
    mod._caster = caster
    mod._ability = ability
    mod._stacks = 0
    mod._kv = kv or {}
    mod._destroyed = false
    mod._addedParticles = {}
    mod.GetParent = function(s) return s._parent end
    mod.GetCaster = function(s) return s._caster end
    mod.GetAbility = function(s) return s._ability end
    mod.GetStackCount = function(s) return s._stacks end
    mod.SetStackCount = function(s, n) s._stacks = n end
    mod.AddParticle = function(s, id, bDestroyImmediately, bStatusEffect, iPriority, bHeroEffect, bOverheadEffect)
     table.insert(s._addedParticles, {
      id = id,
      bDestroyImmediately = bDestroyImmediately,
      bStatusEffect = bStatusEffect,
      iPriority = iPriority,
      bHeroEffect = bHeroEffect,
      bOverheadEffect = bOverheadEffect,
     })
    end
    mod.ApplyHorizontalMotionController = function(s) u._hCtrl = s; return true end
    mod.ApplyVerticalMotionController = function(s) u._vCtrl = s; return true end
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
   local ent = makeUnit(name, pos, team, { track = false })
   if name == "npc_dota_thinker" then table.insert(createdAnchors, ent) end
   return ent
  end)
  rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
   return makeUnit(cls, (kv and kv.origin) or makeVec(0, 0, 128), 4, { track = false })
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
  rawset(_G, "FindUnitsInLine", function() return {} end)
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

  -- Load modules under test
  local X = require("winter.pack_common")
  -- Populate third.lua FX keys matching runtime third.lua:7-8 (standalone test does not load wc_third)
  X.fx.toss = "particles/units/heroes/hero_bounty_hunter/bounty_hunter_shuriken_toss_main.vpcf"
  X.fx.scroll = "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_scroll.vpcf"
  X.fx.cut = "particles/units/heroes/hero_bounty_hunter/bounty_hunter_jinada.vpcf"
  local ArenaCfg = require("winter.arena_cfg")
  local S = require("winter.pack_sven")
  require("winter.modifier_wc_sven_bolt_flight")
  local B = require("winter.hunter")

  -- (a0) Client VM isolation check for modifier_wc_sven_bolt_flight
  do
   isSrv = false
   local cm = modifier_wc_sven_bolt_flight()
   local st = cm:CheckState()
   assert(st[MODIFIER_STATE_INVULNERABLE] and st[MODIFIER_STATE_UNTARGETABLE] and st[MODIFIER_STATE_UNSELECTABLE])
   assert(st[MODIFIER_STATE_NO_UNIT_COLLISION] and st[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] and st[MODIFIER_STATE_STUNNED])
   assert(cm:DeclareFunctions()[1] == MODIFIER_PROPERTY_OVERRIDE_ANIMATION)
   assert(cm:GetOverrideAnimation() == ACT_DOTA_OVERRIDE_ABILITY_1)
   cm:OnCreated() -- must be no-op on Client VM
   isSrv = true
  end

  assert(linkMap["modifier_wc_sven_bolt_flight"] ~= nil)
  assert(linkMap["modifier_wc_sven_bolt_flight"].file == "winter/modifier_wc_sven_bolt_flight")
  assert(linkMap["modifier_wc_sven_bolt_flight"].motion == 3)

  local function makeBoltAb(caster)
   local base = {
    GetAbilityName = function() return "sven_storm_bolt" end,
    GetSpecialValueFor = function(_, k)
     if k == "bolt_speed" then return 1000 end
     if k == "bolt_aoe" then return 200 end
     if k == "bolt_stun_duration" then return 1.6 end
     if k == "scepter_bonus_damage" then return 100 end
     return 0
    end,
    GetAbilityDamage = function() return 200 end,
    OnSpellStart = function() error("Legacy o:OnSpellStart() must NEVER be called for Scepter flight!") end,
   }
   caster._abilities.sven_storm_bolt = base
   local ab = {
    GetAbilityName = function() return "wc_sven_storm_bolt" end,
    GetCaster = function() return caster end,
    GetCursorTarget = function(s) return s._target end,
    IsActivated = function() return true end,
    IsNull = function() return false end,
    OnProjectileHitHandle = function(s, u, p, id)
     if s.links and s.links[id] then s.links[id](u, p) end
     return true
    end,
   }
   caster._abilities.wc_sven_storm_bolt = ab
   return ab
  end

  -- =========================================================================
  -- (a) Sven Scepter Hero-as-Projectile across hit 0 + 4 bounces + mid-flight death + interrupt cleanup
  -- =========================================================================
  do
   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true, scepter = true, mana = 500 })
   local t1 = makeUnit("t1", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 1500, maxHp = 1500 })
   local ally = makeUnit("ally", makeVec(600, 0, 128), 2, { hero = true, hp = 1000, maxHp = 1000 })
   local t2 = makeUnit("t2", makeVec(900, 0, 128), 3, { winterFoe = true, hp = 1500, maxHp = 1500 })
   local t3 = makeUnit("t3", makeVec(1200, 0, 128), 3, { winterFoe = true, hp = 1500, maxHp = 1500 })
   local t4 = makeUnit("t4", makeVec(1500, 0, 128), 3, { winterFoe = true, hp = 1500, maxHp = 1500 })
   local t5 = makeUnit("t5", makeVec(1800, 0, 128), 3, { winterFoe = true, hp = 1500, maxHp = 1500 })
   allUnits = { sven, t1, ally, t2, t3, t4, t5 }

   local ab = makeBoltAb(sven)
   ab._target = t1
   local mana0 = sven:GetMana()
   local fx0 = fxSeq
   projectiles = {}
   clearSpaceCalls = {}

   S.bolt(ab)
   local mod = sven:FindModifierByName("modifier_wc_sven_bolt_flight")
   assert(mod ~= nil, "Scepter cast must attach modifier_wc_sven_bolt_flight")
   assert(mod._speed >= 1300, "Scepter flight speed must be >= 1300")
   assert(#projectiles == 0, "Scepter flight must use Hero-as-Projectile, not CreateTrackingProjectile")

   -- Verify smooth per-frame movement + non-ratcheting parabolic arc
   now = now + 0.05
   mod:UpdateHorizontalMotion(sven, 0.05)
   mod:UpdateVerticalMotion(sven, 0.05)
   local midPos = sven:GetAbsOrigin()
   assert(midPos.x > 50 and midPos.x < 100, "Expected smooth ~65u step at 1300 u/s, got x=" .. tostring(midPos.x))
   assert(midPos.z > 128, "Expected upward arc during flight")

   -- Kill t1 mid-flight: Sven must freeze onto lastPos, still hit AoE & continue bounce chain!
   t1:SetHealth(0)
   local t1Last = t1:GetAbsOrigin()
   t1:SetAbsOrigin(makeVec(9999, 9999, 128))
   local sawHit = false
   for _ = 1, 100 do
    if not sven:HasModifier("modifier_wc_sven_bolt_flight") then break end
    now = now + 0.03
    mod:UpdateHorizontalMotion(sven, 0.03)
    if not mod:IsNull() then mod:UpdateVerticalMotion(sven, 0.03) end
    if (sven:GetAbsOrigin() - t1Last):Length2D() < 1 then sawHit = true end
   end
   assert(sawHit, "Sven must still reach dead target's frozen lastPos")
   assert(not sven:HasModifier("modifier_wc_sven_bolt_flight"), "Chain must terminate after 5 hits")
   assert(sven:GetMana() == mana0, "0 extra mana deducted across bounces")
   assert(sven:GetHealth() == 1000 and not sven:HasModifier("modifier_stunned"), "Sven must never hurt/stun himself")
   assert(approx(ally:GetHealth(), 850, 0.01), "Ally takes 50% Scepter dmg (150)")
   local allyStun = ally:FindModifierByName("modifier_stunned")
   assert(allyStun and approx(allyStun._kv.duration, 0.8, 0.01), "Ally takes 50% Scepter stun (0.8s)")
   assert(approx(t2:GetHealth(), 1200, 0.01) and approx(t3:GetHealth(), 1200, 0.01) and approx(t4:GetHealth(), 1200, 0.01))
   assert(t5:GetHealth() == 1500, "Strictly 4 bounces (5 total hits): t5 untouched")
   assert(#projectiles == 0, "Zero fallback projectiles across all 5 segments")
   assert(ab.links == nil, "a.links must be cleared after completion")
   assert(#clearSpaceCalls >= 1 and clearSpaceCalls[#clearSpaceCalls].unit == sven)
   local flightFxCount, impactFxCount = 0, 0
   for id = fx0 + 1, fxSeq do
    local p = particles[id]
    if p.path == "particles/units/heroes/hero_sven/sven_spell_storm_bolt.vpcf"
     or p.path == "particles/units/heroes/hero_sven/sven_spell_storm_bolt_lightning.vpcf" then
     flightFxCount = flightFxCount + 1
     assert(p.destroyed and p.released, "Flight FX handle must be destroyed & released: " .. p.path)
    elseif p.path == X.fx.impact then
     impactFxCount = impactFxCount + 1
     assert(p.released, "One-shot impact FX must be released")
    end
   end
   assert(flightFxCount == 2, "Expected 2 flight FX handles, got " .. tostring(flightFxCount))
   assert(impactFxCount == 5, "Expected 5 impact FX bursts (hit 0 + 4 bounces), got " .. tostring(impactFxCount))

   -- Interrupt cleanup + hideCaster RemoveNoDraw + ArenaCfg clamp check
   local farTarget = makeUnit("far", makeVec(9000, 9000, 128), 3, { winterFoe = true, hp = 1500 })
   allUnits = { sven, farTarget }
   sven:SetAbsOrigin(makeVec(2700, 2700, 128))
   sven._wcBoltFlightCtx = {
    ability = ab,
    target = farTarget,
    lastPos = farTarget:GetAbsOrigin(),
    speed = 1300,
    hideCaster = true,
    epoch = X.epoch,
    getEpoch = function() return X.epoch end,
    clampFn = function(pos) return ArenaCfg.clampPointToCourt(makeVec(0, 0, 0), pos) end,
    onCleanup = function() ab.links = nil end,
   }
   ab.links = { dummy = function() end }
   local fxInt0 = fxSeq
   clearSpaceCalls = {}
   local intMod = sven:AddNewModifier(sven, ab, "modifier_wc_sven_bolt_flight", { duration = 5 })
   assert(sven._noDraw == true, "hideCaster=true must apply AddNoDraw")
   intMod:OnHorizontalMotionInterrupted()
   assert(sven._noDraw == false, "Interrupt must call RemoveNoDraw")
   assert(not sven:HasModifier("modifier_wc_sven_bolt_flight"))
   assert(ab.links == nil, "Interrupt must clear a.links")
   local lim = ArenaCfg.courtLimit()
   assert(intMod._goalPos and math.abs(intMod._goalPos.x) <= lim + 0.01 and math.abs(intMod._goalPos.y) <= lim + 0.01, "Bolt goal must stay clamped to ArenaCfg.courtLimit()")
   assert(#clearSpaceCalls == 0, "Interrupted Sven bolt flight must skip FindClearSpaceForUnit")
   for id = fxInt0 + 1, fxSeq do
    assert(particles[id].destroyed and particles[id].released, "Interrupted FX must be destroyed & released")
   end
  end

  -- =========================================================================
  -- (b) Sven non-Scepter tracking projectiles + mid-flight target death continues chain
  -- =========================================================================
  do
   local sven = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hero = true, scepter = false })
   local e1 = makeUnit("e1", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 1000 })
   local e2 = makeUnit("e2", makeVec(550, 0, 128), 3, { winterFoe = true, hp = 1000 })
   allUnits = { sven, e1, e2 }
   local ab = makeBoltAb(sven)
   ab._target = e1
   projectiles = {}
   createdAnchors = {}

   S.bolt(ab)
   assert(#projectiles == 1)
   assert(projectiles[1].opts.Source == sven and projectiles[1].opts.vSourceLoc == nil, "Live cast omits vSourceLoc")
   -- e1 dies mid-flight before projectile hits
   e1:SetHealth(0)
   ab:OnProjectileHitHandle(nil, makeVec(300, 0, 128), projectiles[1].id)
   advanceTime(0.25)
   assert(#projectiles == 2, "Non-Scepter bounce chain must continue even when target died mid-flight")
   assert(projectiles[2].opts.Target == e2)
   assert(#createdAnchors == 1 and projectiles[2].opts.Source == createdAnchors[1])
   assert(projectiles[2].opts.iSourceAttachment == DOTA_PROJECTILE_ATTACHMENT_NONE)
   assert(projectiles[2].opts.vSourceLoc ~= nil and approx(projectiles[2].opts.vSourceLoc.z, 208, 0.01))
   ab:OnProjectileHitHandle(e2, e2:GetAbsOrigin(), projectiles[2].id)
   assert(removedEnts[createdAnchors[1]], "Anchor thinker must be cleaned up on hit")
  end

  -- =========================================================================
  -- (c) BH Shuriken Toss impact FX, bounce/split FX, wasTracked-before-impact, anchor & cleanup
  -- =========================================================================
  do
   local bh = makeUnit("npc_dota_hero_bounty_hunter", makeVec(0, 0, 128), 2, { hero = true, scepter = false })
   bh._abilities.bounty_hunter_shuriken_toss = {
    GetSpecialValueFor = function(_, k)
     if k == "bonus_damage" then return 150 end
     if k == "speed" then return 1000 end
     if k == "bounce_aoe" then return 1200 end
     if k == "slow_duration" then return 0.35 end
     if k == "passthrough_width" then return 175 end
     return 0
    end,
   }
   bh._abilities.bounty_hunter_track = {
    GetLevel = function() return 1 end,
    GetSpecialValueFor = function(_, k)
     if k == "target_damage_amp" then return 14 end
     return 0
    end,
   }
   local m = { kind = "bounty_hunter", h = bh, on = { 1, 1, 0, 0 }, marks = {}, record = function() end, has = function() return false end, IsNull = function() return false end }
   bh._mods.modifier_winter_gifts = m
   local toss = wc_toss()
   toss.GetCaster = function() return bh end
   toss.IsNull = function() return false end
   bh._abilities.wc_toss = toss

   -- Untracked target tA + two tracked targets tB, tC: must bounce (NOT split!) because tA wasn't tracked before hit!
   local tA = makeUnit("tA", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 100, maxHp = 100 })
   local tB = makeUnit("tB", makeVec(600, 0, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   local tC = makeUnit("tC", makeVec(600, 200, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { bh, tA, tB, tC }
   m.marks[tB] = now + 10
   m.marks[tC] = now + 10

   toss.GetCursorTarget = function() return tA end
   projectiles = {}
   createdAnchors = {}
   local fxStart = fxSeq
   toss:OnSpellStart()
   assert(#projectiles == 1)
   assert(projectiles[1].opts.EffectName == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_shuriken_toss_main.vpcf")
   assert(projectiles[1].opts.vSourceLoc == nil, "Primary BH toss must omit vSourceLoc (no Z=0 feet conflict)")

   -- Hit tA (dies inside impact! -> bounce must spawn anchor, pop suriken_impact, NOT split)
   toss:OnProjectileHit_ExtraData(tA, tA:GetAbsOrigin(), { flight = 1 })
   assert(not tA:IsAlive(), "tA dies on impact")
   assert(#projectiles == 2, "Untracked tA must bounce once (not split!) even though impact() applies Track")
   assert(projectiles[2].opts.EffectName == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss_bounce.vpcf")
   assert(#createdAnchors == 1 and projectiles[2].opts.Source == createdAnchors[1], "Dead-target bounce must launch from anchor")
   assert(projectiles[2].opts.vSourceLoc == nil, "Anchor-backed bounce must not send conflicting vSourceLoc")
   local sawImpactFx, sawCastFx = false, false
   for id = fxStart + 1, fxSeq do
    local p = particles[id]
    if p.path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_impact.vpcf" then
     sawImpactFx = true
     assert(p.released, "suriken_impact must be released")
    end
    if p.path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_cast.vpcf" then
     sawCastFx = true
     assert(p.released, "track_cast must be released")
    end
   end
   assert(sawImpactFx, "Non-Scepter Shuriken hit must pop bounty_hunter_suriken_impact.vpcf")
   assert(sawCastFx, "Fresh mark must pop bounty_hunter_track_cast.vpcf")

   -- B.cleanup removes active flight anchor cleanly
   B.cleanup(m)
   assert(removedEnts[createdAnchors[1]], "B.cleanup must remove active anchor thinkers")
   assert(toss.flights[2] == nil, "B.cleanup must clear active wc_toss flights")

   -- Now hit an ALREADY-tracked target: MUST split into 2 bounce-FX projectiles!
   local tMain = makeUnit("tMain", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { bh, tMain, tB, tC }
   m.marks[tMain] = now + 10
   m.marks[tB] = now + 10
   m.marks[tC] = now + 10
   toss.GetCursorTarget = function() return tMain end
   projectiles = {}
   toss:OnSpellStart()
   local fid = toss.serial
   toss:OnProjectileHit_ExtraData(tMain, tMain:GetAbsOrigin(), { flight = fid })
   assert(toss.flights[fid+1].visited~=toss.flights[fid+2].visited,"Split routes need independent visit sets")
   assert(#projectiles == 3, "Already-tracked target with Gift 1 must split into 2 projectiles")
   assert(projectiles[2].opts.EffectName == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss_bounce.vpcf")
   assert(projectiles[3].opts.EffectName == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss_bounce.vpcf")
   assert(projectiles[2].opts.vSourceLoc == nil and projectiles[3].opts.vSourceLoc == nil)
   B.cleanup(m)

   do
    local only=makeUnit("only",makeVec(330,0,128),3,{winterFoe=true,hp=1000,maxHp=1000})
    allUnits={bh,tMain,tB,tC}
    m.marks[tMain]=nil
    m.marks[tB]=now+10
    m.marks[tC]=now+10
    projectiles={}
    toss:OnSpellStart()
    toss:OnProjectileHit_ExtraData(tMain,tMain:GetAbsOrigin(),{flight=toss.serial})
    local follow=toss.flights[toss.serial].target
    allUnits[#allUnits+1]=only
    m.marks[only]=now+10
    toss:OnProjectileHit_ExtraData(follow,follow:GetAbsOrigin(),{flight=toss.serial})
    assert(#projectiles==3,"A tracked ricochet cannot split after an unmarked direct hit")
    B.cleanup(m)
    allUnits={bh,tMain,tB,tC}
   end
   -- Scepter BH impact pops X.fx.cut (not suriken_impact)
   bh._scepter = true
   bh._abilities.bounty_hunter_jinada = {
    GetLevel = function() return 1 end,
    GetSpecialValueFor = function(_, k)
     if k == "bonus_damage" then return 70 end
     if k == "gold_steal" then return 15 end
     return 0
    end,
   }
   local tScep = makeUnit("tScep", makeVec(300, 0, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { bh, tScep }
   toss.GetCursorTarget = function() return tScep end
   local fxSc = fxSeq
   toss:OnSpellStart()
   toss:OnProjectileHit_ExtraData(tScep, tScep:GetAbsOrigin(), { flight = toss.serial })
   local sawCut, sawNonScepImpact = false, false
   for id = fxSc + 1, fxSeq do
    local p = particles[id]
    if p.path == X.fx.cut then sawCut = true end
    if p.path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_impact.vpcf" then sawNonScepImpact = true end
   end
   assert(sawCut and not sawNonScepImpact, "Scepter Shuriken hit must pop jinada cut FX, not suriken_impact")
   bh._scepter = false
   B.cleanup(m)
  end

  -- =========================================================================
  -- (d) BH modifier_wc_mark native Track visuals & Client-VM GetAbility()==nil guard
  -- =========================================================================
  do
   local bh = makeUnit("npc_dota_hero_bounty_hunter", makeVec(0, 0, 128), 2, { hero = true })
   local trackAb = {
    GetLevel = function() return 1 end,
    GetSpecialValueFor = function(_, k) return k == "target_damage_amp" and 14 or 0 end,
   }
   local foe = makeUnit("foe", makeVec(200, 0, 128), 3, { winterFoe = true })
   local markMod = foe:AddNewModifier(bh, trackAb, "modifier_wc_mark", { duration = 18 })
   assert(markMod:GetEffectName() == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_shield.vpcf", "Overhead must use native track_shield")
   assert(markMod:GetEffectAttachType() == PATTACH_OVERHEAD_FOLLOW)
   assert(markMod:GetModifierIncomingDamage_Percentage() == 14)
   local sawShield, sawTrail = false, false
   for _, item in ipairs(markMod._addedParticles) do
    local p = particles[item.id]
    assert(item.bDestroyImmediately == false and item.bStatusEffect == false and item.iPriority == -1 and item.bHeroEffect == false and item.bOverheadEffect == false)
    if p.path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_shield.vpcf" then sawShield = true end
    if p.path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_trail.vpcf" then sawTrail = true end
   end
   assert(not sawShield and sawTrail, "modifier_wc_mark must keep shield overhead via GetEffectName() and attach only track_trail via AddParticle")

   -- Refresh mark must NOT re-pop track_cast; fresh mark DOES pop track_cast.
   local mRefresh = { kind = "bounty_hunter", h = bh, on = { 0, 0, 0, 0 }, marks = {}, record = function() end, has = function() return false end, IsNull = function() return false end }
   bh._abilities.bounty_hunter_track = trackAb
   bh._abilities.bounty_hunter_shuriken_toss = {
    GetSpecialValueFor = function(_, k)
     if k == "bonus_damage" then return 100 end
     if k == "speed" then return 1000 end
     if k == "bounce_aoe" then return 1200 end
     if k == "slow_duration" then return 0.35 end
     if k == "passthrough_width" then return 175 end
     return 0
    end,
   }
   bh._mods.modifier_winter_gifts = mRefresh
   local foe2 = makeUnit("foe2", makeVec(250, 0, 128), 3, { winterFoe = true, hp = 1000, maxHp = 1000 })
   allUnits = { bh, foe2 }
   local toss2 = wc_toss()
   toss2.GetCaster = function() return bh end
   toss2.GetCursorTarget = function() return foe2 end
   toss2.IsNull = function() return false end
   local function countTrackCast(fromId)
    local c = 0
    for id = fromId + 1, fxSeq do
     if particles[id] and particles[id].path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_cast.vpcf" then
      c = c + 1
     end
    end
    return c
   end
   local fxa = fxSeq
   toss2:OnSpellStart()
   toss2:OnProjectileHit_ExtraData(foe2, foe2:GetAbsOrigin(), { flight = toss2.serial })
   assert(countTrackCast(fxa) == 1, "First hit (fresh mark) must pop track_cast once")
   local fxb = fxSeq
   toss2:OnSpellStart()
   toss2:OnProjectileHit_ExtraData(foe2, foe2:GetAbsOrigin(), { flight = toss2.serial })
   assert(countTrackCast(fxb) == 0, "Second hit (refresh mark) must NOT re-pop track_cast")
   B.cleanup(mRefresh)

   -- Client VM nil-guard: GetAbility() == nil must return 0 cleanly
   isSrv = false
   local cMod = modifier_wc_mark()
   cMod.GetAbility = function() return nil end
   assert(cMod:GetModifierIncomingDamage_Percentage() == 0, "Client VM GetAbility()==nil must return 0")
   isSrv = true
  end

  -- =========================================================================
  -- (e) BH Jinada Poison 3-slot Invoker-orb FIFO + B.getMix
  -- =========================================================================
  do
   local m = { kind = "bounty_hunter", h = makeUnit("bh", makeVec(0, 0, 128), 2, { hero = true }), on = { 0, 1, 0, 0 }, clients = 0 }
   local d = B.getMix(m)
   assert(d[1] == 1 and d[2] == 2 and d[3] == 3, "Default mix must be {1,2,3}")
   d[1] = 99
   assert(B.getMix(m)[1] == 1, "B.getMix must return a defensive copy")

   B.mix(m, 2)
   assert(m.mix[1] == 2 and m.mix[2] == 3 and m.mix[3] == 2 and #m.mix == 3, "{1,2,3} + 2 must yield {2,3,2}")
   B.mix(m, 1)
   assert(m.mix[1] == 3 and m.mix[2] == 2 and m.mix[3] == 1 and #m.mix == 3, "{2,3,2} + 1 must yield {3,2,1}")
   B.mix(m, 0); B.mix(m, 4); B.mix(m, 1.5); B.mix(m, nil)
   local after = B.getMix(m)
   assert(after[1] == 3 and after[2] == 2 and after[3] == 1, "Invalid poison inputs must be ignored")
   local st = B.status(m)
   assert(st:find("Скидка") and st:find("Крит"), "B.status must show discount and crit")
   assert(not st:find("Уязвимость") and not st:find("Холод") and not st:find("Урон"), "B.status must not duplicate poison queue")
  end
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] pkg5 sven + bh self-test passed")
 return true
end

if arg and arg[0] and arg[0]:match("check_pkg5_sven_bh%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg5_sven_bh%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
