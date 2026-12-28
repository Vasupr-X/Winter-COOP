-- Standalone behavioral lifecycle & asset-safety test suite for Wave 5C Track 2
-- (Common, Trolls, Stone/Tiny + modifier_wc_tiny_knockback, Bears, Meepo, Mechanical, Forest).
-- Usage: luajit-cli.exe <path>/check_pkg5_encounters_lifecycle.lua
--    or: require("winter.check_pkg5_encounters_lifecycle").run()
local M = {}

local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-2)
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
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
  },
 }
 return setmetatable(v, mt)
end

local function countOccurrences(list, pred)
 local n = 0
 for _, item in ipairs(list) do
  if pred(item) then n = n + 1 end
 end
 return n
end

function M.run()
 local savedG = {}
 local savedLoaded = {}
 local trackedGlobals = {
  "IsServer", "IsClient", "class", "LinkLuaModifier", "Vector", "DoUniqueString",
  "GameRules", "ParticleManager", "FindUnitsInRadius", "CreateUnitByName",
  "SpawnEntityFromTableSynchronous", "UTIL_Remove", "ApplyDamage",
  "EmitSoundOnLocationWithCaster", "StopSoundOn", "GetGroundPosition", "GetGroundHeight",
  "GridNav", "FindClearSpaceForUnit", "PrecacheUnitByNameSync", "PrecacheResource",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "FIND_UNITS_EVERYWHERE", "FIND_CLOSEST", "FIND_ANY_ORDER",
  "DOTA_UNIT_TARGET_TEAM_ENEMY", "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
  "DOTA_UNIT_TARGET_HERO", "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_FLAG_NONE",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL", "DAMAGE_TYPE_PURE",
  "DOTA_ModifyGold_Unspecified", "DOTA_ModifyGold_CreepKill",
  "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN", "PATTACH_OVERHEAD_FOLLOW",
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_HORIZONTAL",
  "ACT_DOTA_ATTACK", "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_CAST_ABILITY_2",
  "ACT_DOTA_CAST_ABILITY_4", "ACT_DOTA_CHANNEL_ABILITY_4", "ACT_DOTA_TINKER_REARM1",
  "modifier_wc_tiny_knockback",
 }
 for _, k in ipairs(trackedGlobals) do savedG[k] = rawget(_G, k) end

 local trackedModules = {
  "winter.encounters.common", "winter.encounters.trolls", "winter.encounters.stone",
  "winter.encounters.modifier_wc_tiny_knockback", "winter.encounters.bears",
  "winter.encounters.meepo", "winter.encounters.mechanical", "winter.encounters.forest",
  "winter.encounters.manager", "winter.encounters.registry", "winter.arena_cfg",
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
  local now = 100.0
  local isSrv = true
  local uniqueSeq, fxSeq, entSeq = 0, 0, 0
  local thinks = {}
  local particles = {}
  local particleOrder = {}
  local allUnits = {}
  local spawnedUnits = {}
  local removedEnts = {}
  local worldSounds = {}
  local unitSounds = {}
  local stopSoundOnLog = {}
  local clearSpaceLog = {}
  local linkMap = {}
  local precached = { unit = {}, model = {}, particle = {}, soundfile = {} }

  local function resetLogs()
   particles = {}
   particleOrder = {}
   removedEnts = {}
   worldSounds = {}
   unitSounds = {}
   stopSoundOnLog = {}
   clearSpaceLog = {}
   spawnedUnits = {}
  end

  local function assertZeroDoubleAndZeroLeaks(label)
   local live = {}
   local dbl = {}
   for _, p in ipairs(particleOrder) do
    if p.destroyCount > 1 or p.releaseCount > 1 then
     dbl[#dbl + 1] = string.format("#%d(%s d=%d r=%d)", p.id, p.path, p.destroyCount, p.releaseCount)
    end
    if not p.released or (not p.popped and not p.destroyed) then
     live[#live + 1] = string.format("#%d(%s d=%s r=%s)", p.id, p.path, tostring(p.destroyed), tostring(p.released))
    end
   end
   assert(#dbl == 0, label .. " double destroy/release detected: " .. table.concat(dbl, ", "))
   assert(#live == 0, label .. " leaked persistent particles: " .. table.concat(live, ", "))
  end

  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "FIND_UNITS_EVERYWHERE", -1)
  rawset(_G, "FIND_CLOSEST", 1)
  rawset(_G, "FIND_ANY_ORDER", 0)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_FRIENDLY", 1)
  rawset(_G, "DOTA_UNIT_TARGET_HERO", 2)
  rawset(_G, "DOTA_UNIT_TARGET_BASIC", 1)
  rawset(_G, "DOTA_UNIT_TARGET_FLAG_NONE", 0)
  rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
  rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
  rawset(_G, "DAMAGE_TYPE_PURE", 4)
  rawset(_G, "DOTA_ModifyGold_Unspecified", 0)
  rawset(_G, "DOTA_ModifyGold_CreepKill", 13)
  rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
  rawset(_G, "PATTACH_WORLDORIGIN", 2)
  rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 3)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "LUA_MODIFIER_MOTION_HORIZONTAL", 1)
  rawset(_G, "ACT_DOTA_ATTACK", 1503)
  rawset(_G, "ACT_DOTA_CAST_ABILITY_1", 1510)
  rawset(_G, "ACT_DOTA_CAST_ABILITY_2", 1511)
  rawset(_G, "ACT_DOTA_CAST_ABILITY_4", 1513)
  rawset(_G, "ACT_DOTA_CHANNEL_ABILITY_4", 1524)
  rawset(_G, "ACT_DOTA_TINKER_REARM1", 1530)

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
  rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x or 0, p.y or 0, 128) end)
  rawset(_G, "GetGroundHeight", function() return 128 end)
  rawset(_G, "GridNav", { IsTraversable = function() return true end, IsBlocked = function() return false end })
  rawset(_G, "FindClearSpaceForUnit", function(u, pos)
   u._pos = makeVec(pos.x, pos.y, pos.z)
   clearSpaceLog[#clearSpaceLog + 1] = { unit = u, pos = makeVec(pos.x, pos.y, pos.z) }
  end)
  rawset(_G, "PrecacheUnitByNameSync", function(name) precached.unit[name] = true end)
  rawset(_G, "PrecacheResource", function(kind, path)
   if precached[kind] then precached[kind][path] = true end
  end)
  rawset(_G, "EmitSoundOnLocationWithCaster", function(pos, name, caster)
   worldSounds[#worldSounds + 1] = { name = name, pos = makeVec(pos.x, pos.y, pos.z), caster = caster }
  end)
  rawset(_G, "StopSoundOn", function(name, unit)
   stopSoundOnLog[#stopSoundOnLog + 1] = { name = name, unit = unit }
  end)
  rawset(_G, "UTIL_Remove", function(ent)
   if ent then
    ent._null = true
    ent._alive = false
    removedEnts[#removedEnts + 1] = ent
   end
  end)
  rawset(_G, "ApplyDamage", function(ev)
   local v = ev and ev.victim
   if v and v._alive then
    v._hp = math.max(0, (v._hp or 100) - (ev.damage or 0))
    if v._hp <= 0 then v._alive = false end
   end
  end)

  local function makeUnit(name, team, pos, opts)
   opts = opts or {}
   entSeq = entSeq + 1
   local u = {
    _id = entSeq,
    _name = name,
    _team = team or 3,
    _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 128),
    _alive = true,
    _null = false,
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or opts.hp or 1000,
    _mana = opts.mana or 500,
    _isHero = opts.isHero == true,
    _stunned = false,
    _hexed = false,
    _silenced = false,
    _invuln = false,
    _mods = {},
    _soundsStarted = {},
    _soundsStopped = {},
    _lastAddedMod = {},
    wc = opts.wc,
    wcTestKind = opts.wcTestKind,
   }
   function u:entindex() return self._id end
   function u:GetUnitName() return self._name end
   function u:GetTeamNumber() return self._team end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:IsRealHero() return self._isHero end
   function u:IsStunned() return self._stunned end
   function u:IsHexed() return self._hexed end
   function u:IsSilenced() return self._silenced end
   function u:IsInvulnerable() return self._invuln end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return makeVec(1, 0, 0) end
   function u:SetForwardVector() end
   function u:FaceTowards() end
   function u:Stop() end
   function u:StartGesture() end
   function u:MoveToPosition() end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
   function u:SetBaseMaxHealth(h) self._maxHp = h end
   function u:SetMaxHealth(h) self._maxHp = h end
   function u:SetHealth(h) self._hp = h end
   function u:Heal(amt) if self._alive then self._hp = math.min(self._maxHp, self._hp + (amt or 0)) end end
   function u:GetMana() return self._mana end
   function u:ReduceMana(m) self._mana = math.max(0, self._mana - (m or 0)) end
   function u:SetModelScale() end
   function u:SetModel() end
   function u:ForceKill() self._hp = 0; self._alive = false end
   function u:EmitSound(s)
    self._soundsStarted[#self._soundsStarted + 1] = s
    unitSounds[#unitSounds + 1] = { name = s, unit = self, action = "emit" }
   end
   function u:StopSound(s)
    self._soundsStopped[#self._soundsStopped + 1] = s
    unitSounds[#unitSounds + 1] = { name = s, unit = self, action = "stop" }
   end
   function u:HasModifier(n) return self._mods[n] ~= nil end
   function u:FindModifierByName(n) return self._mods[n] end
   function u:RemoveModifierByName(n)
    local m = self._mods[n]
    self._mods[n] = nil
    if m then m._destroyed = true end
   end
   function u:AddNewModifier(caster, ability, name, kv)
    local mod = {
     _name = name,
     _caster = caster,
     _parent = self,
     _kv = kv,
     _destroyed = false,
     _stacks = 0,
     IsNull = function(s) return s._destroyed end,
     SetStackCount = function(s, c) s._stacks = c end,
     GetStackCount = function(s) return s._stacks end,
     Destroy = function(s)
      if s._destroyed then return end
      s._destroyed = true
      if self._mods[name] == s then self._mods[name] = nil end
     end,
    }
    self._mods[name] = mod
    self._lastAddedMod[name] = mod
    return mod
   end
   function u:RemoveHorizontalMotionController(ctrl) self._removedMotion = ctrl end
   allUnits[#allUnits + 1] = u
   return u
  end

  rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
   local u = makeUnit(name, team or 3, pos, { hp = 500 })
   spawnedUnits[#spawnedUnits + 1] = u
   return u
  end)
  rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
   local u = makeUnit(cls, 3, kv and kv.origin or makeVec(0, 0, 128), { hp = 1 })
   spawnedUnits[#spawnedUnits + 1] = u
   return u
  end)
  rawset(_G, "FindUnitsInRadius", function(team, origin, _, radius, teamFilter, typeFilter)
   local out = {}
   local r = radius or -1
   for _, u in ipairs(allUnits) do
    if u:IsAlive() then
     local teamOk = (teamFilter == 2 and u._team ~= team) or (teamFilter == 1 and u._team == team)
     local typeOk = (typeFilter == 2 and u._isHero) or (typeFilter == 3) or (typeFilter == 1 and not u._isHero)
     local dx = u._pos.x - (origin.x or 0)
     local dy = u._pos.y - (origin.y or 0)
     local distOk = (r < 0) or (math.sqrt(dx * dx + dy * dy) <= r)
     if teamOk and typeOk and distOk then out[#out + 1] = u end
    end
   end
   return out
  end)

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
   local guard = 0
   while guard < 10000 do
    guard = guard + 1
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

  local nextRecycleId = nil
  rawset(_G, "ParticleManager", {
   CreateParticle = function(_, path, pattach, owner)
    local id
    if nextRecycleId ~= nil then
     id = nextRecycleId
     nextRecycleId = nil
    else
     fxSeq = fxSeq + 1
     id = fxSeq
    end
    local rec = {
     id = id,
     path = path,
     pattach = pattach,
     owner = owner,
     cps = {},
     destroyed = false,
     destroyImmediate = nil,
     destroyCount = 0,
     released = false,
     releaseCount = 0,
     popped = false,
    }
    particles[id] = rec
    particleOrder[#particleOrder + 1] = rec
    return id
   end,
   SetParticleControl = function(_, id, cp, v)
    if particles[id] then particles[id].cps[cp] = v end
   end,
   DestroyParticle = function(_, id, immediate)
    local rec = particles[id]
    if rec then
     rec.destroyed = true
     rec.destroyImmediate = immediate
     rec.destroyCount = rec.destroyCount + 1
    end
   end,
   ReleaseParticleIndex = function(_, id)
    local rec = particles[id]
    if rec then
     if not rec.destroyed then rec.popped = true end
     rec.released = true
     rec.releaseCount = rec.releaseCount + 1
    end
   end,
  })

  local E = require("winter.encounters.common")
  local Manager = require("winter.encounters.manager")
  local EM = Manager.new({ timeFn = function() return now end, traceEnabled = false })
  EM.arena = { center = { x = 0, y = 0 }, foes = {}, clear = function() end }
  _G.GameRules.WinterEncounters = EM

  local Trolls = require("winter.encounters.trolls")
  local Stone = require("winter.encounters.stone")
  local Bears = require("winter.encounters.bears")
  local Meepo = require("winter.encounters.meepo")
  local Mechanical = require("winter.encounters.mechanical")
  local Forest = require("winter.encounters.forest")

  local function findParticlesByPath(path)
   local out = {}
   for _, p in ipairs(particleOrder) do
    if p.path == path then out[#out + 1] = p end
   end
   return out
  end

  -- =========================================================================
  -- 0. Common lifecycle safety: idempotent E.cutParticle, recycled IDs, session clear
  -- =========================================================================
  resetLogs()
  assert(E.cutParticle(nil, true) == false and E.cutParticle(false, true) == false)
  local cid = E.createParticle("particles/test_loop.vpcf", makeVec(0, 0, 128), nil, 100, "test_sess")
  local crec1 = particles[cid]
  local sessUnit = makeUnit("npc_test_sess", 3, makeVec(0, 0, 128))
  local srec = E.playSound("Test.Loop", sessUnit, nil, "test_sess", true)
  assert(srec ~= nil)
  E.clearSession("test_sess", true)
  assert(crec1.destroyed and crec1.destroyImmediate == true and crec1.destroyCount == 1 and crec1.releaseCount == 1)
  assert(E.cutParticle(cid, false) == false, "Second cutParticle must be a no-op")
  assert(crec1.destroyCount == 1 and crec1.releaseCount == 1, "cutParticle must never double-destroy/release")
  assert(countOccurrences(stopSoundOnLog, function(e) return e.name == "Test.Loop" and e.unit == sessUnit end) == 1)
  -- Recycled handle returned by E.createParticle must be trackable and cuttable again!
  nextRecycleId = cid
  local cid2 = E.createParticle("particles/test_loop_2.vpcf", makeVec(0, 0, 128), nil, 100, "test_sess")
  assert(cid2 == cid)
  local crec2 = particles[cid2]
  assert(E.cutParticle(cid2, false) == true)
  assert(crec2.destroyed and crec2.destroyImmediate == false and crec2.destroyCount == 1 and crec2.releaseCount == 1)
  assertZeroDoubleAndZeroLeaks("common")

  -- =========================================================================
  -- (a) Trolls: verified assets, zero lingering ground nets, healer cancel
  -- =========================================================================
  resetLogs(); allUnits = {}
  Trolls.precache({})
  assert(Trolls.cfg.assets.particles.netProj == "particles/units/heroes/hero_troll_warlord/troll_warlord_net_projectile.vpcf")
  assert(Trolls.cfg.assets.particles.heal == "particles/neutral_fx/troll_heal.vpcf")
  assert(precached.particle["particles/units/heroes/hero_troll_warlord/troll_warlord_net_projectile.vpcf"])
  assert(precached.particle["particles/neutral_fx/troll_heal.vpcf"])

  -- (a1) Natural end destroys ground net + removes root modifier
  local hero1 = makeUnit("npc_dota_hero_test", 2, makeVec(300, 0, 128), { isHero = true })
  local troll1 = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  local okN1, _, net1 = Trolls.castGroundNet(troll1, hero1)
  assert(okN1 and net1)
  advanceTime(Trolls.cfg.net.windup + 0.1)
  assert(#findParticlesByPath(Trolls.cfg.assets.particles.netProj) == 1, "Expected troll_warlord_net_projectile FX during flight")
  advanceTime(1.0) -- landed & rooted
  local groundNets1 = findParticlesByPath(Trolls.cfg.assets.particles.netRoot)
  assert(#groundNets1 == 1 and not groundNets1[1].destroyed and not groundNets1[1].popped, "Ground net FX must be tracked while active (never popParticle)")
  assert(hero1:HasModifier("modifier_wc_troll_net_root"), "Hero should be rooted on net landing")
  advanceTime(Trolls.cfg.net.rootDuration + 0.3)
  assert(groundNets1[1].destroyed and groundNets1[1].released, "Ground net FX must be destroyed+released on natural end")
  assert(not hero1:HasModifier("modifier_wc_troll_net_root"), "Root modifier must be cleared on natural end")
  assertZeroDoubleAndZeroLeaks("trolls_natural_end")

  -- (a2) Hero dispel/break destroys ground net immediately
  resetLogs(); allUnits = {}
  local hero2 = makeUnit("npc_dota_hero_test", 2, makeVec(280, 0, 128), { isHero = true })
  local troll2 = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  Trolls.castGroundNet(troll2, hero2)
  advanceTime(Trolls.cfg.net.windup + 0.8)
  local gn2 = findParticlesByPath(Trolls.cfg.assets.particles.netRoot)[1]
  assert(gn2 and not gn2.destroyed and hero2:HasModifier("modifier_wc_troll_net_root"))
  hero2:RemoveModifierByName("modifier_wc_troll_net_root") -- simulate dispel
  advanceTime(0.2)
  assert(gn2.destroyed and gn2.released, "Ground net FX must be destroyed when rooted hero dispels/breaks root")
  assertZeroDoubleAndZeroLeaks("trolls_dispel")

  -- (a3) Dec 28 §2.3: Caster death during unlaunched windup cancels cleanly, while already-launched net survives caster death & cleans up on expiry
  resetLogs(); allUnits = {}
  local hero3w = makeUnit("npc_dota_hero_test", 2, makeVec(450, 0, 128), { isHero = true })
  local troll3w = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  Trolls.castGroundNet(troll3w, hero3w)
  advanceTime(0.05) -- still in windup
  troll3w:ForceKill()
  Trolls.onUnitDied(troll3w)
  advanceTime(2.0)
  assert(#findParticlesByPath(Trolls.cfg.assets.particles.netRoot) == 0, "Caster killed during unlaunched windup must never land a ground net")
  assertZeroDoubleAndZeroLeaks("trolls_caster_dead_windup")

  resetLogs(); allUnits = {}
  local hero3 = makeUnit("npc_dota_hero_test", 2, makeVec(450, 0, 128), { isHero = true })
  local troll3 = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  Trolls.castGroundNet(troll3, hero3)
  advanceTime(Trolls.cfg.net.windup + 0.1)
  local proj3 = findParticlesByPath(Trolls.cfg.assets.particles.netProj)[1]
  assert(proj3 and not proj3.destroyed)
  troll3:ForceKill()
  Trolls.onUnitDied(troll3)
  assert(not proj3.destroyed, "Dec 28 §2.3: already-launched net projectile must survive caster death")
  advanceTime(1.2) -- lands & roots
  assert(#findParticlesByPath(Trolls.cfg.assets.particles.netRoot) == 1 and hero3:HasModifier("modifier_wc_troll_net_root"), "Launched net must land & root even after caster dies")
  advanceTime(Trolls.cfg.net.rootDuration + 0.5)
  assert(not hero3:HasModifier("modifier_wc_troll_net_root"), "Root must expire cleanly after duration")
  assertZeroDoubleAndZeroLeaks("trolls_caster_dead_flight")

  -- (a4) Dec 28 §2.3: Caster death mid-root keeps active ground net until natural expiry (zero leaks on expiry)
  resetLogs(); allUnits = {}
  local hero4 = makeUnit("npc_dota_hero_test", 2, makeVec(280, 0, 128), { isHero = true })
  local troll4 = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  Trolls.castGroundNet(troll4, hero4)
  advanceTime(Trolls.cfg.net.windup + 0.8)
  local gn4 = findParticlesByPath(Trolls.cfg.assets.particles.netRoot)[1]
  assert(gn4 and not gn4.destroyed and hero4:HasModifier("modifier_wc_troll_net_root"))
  troll4:ForceKill()
  Trolls.onUnitDied(troll4)
  assert(not gn4.destroyed and hero4:HasModifier("modifier_wc_troll_net_root"), "Dec 28 §2.3: active ground net must survive caster death")
  advanceTime(Trolls.cfg.net.rootDuration + 0.5)
  assert(gn4.destroyed and gn4.released, "Ground net FX must destroy+release cleanly on natural expiry after caster death")
  assert(not hero4:HasModifier("modifier_wc_troll_net_root"), "Root modifier must expire cleanly after duration")
  assertZeroDoubleAndZeroLeaks("trolls_caster_dead_root")

  -- (a5) Healer channel cancelled on stun/death/clear + encounter clearAll cleans active nets
  resetLogs(); allUnits = {}
  local healer = makeUnit("npc_winter_troll_healer", 3, makeVec(0, 0, 128), { wc = "troll_healer" })
  local hero5 = makeUnit("npc_dota_hero_test", 2, makeVec(260, 0, 128), { isHero = true })
  local troll5 = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  assert(Trolls.setVoodooActive(healer, true))
  assert(#findParticlesByPath(Trolls.cfg.assets.particles.heal) == 1)
  healer._stunned = true
  advanceTime(0.2)
  assert(not healer.wcVoodooOn, "Voodoo must cancel on healer stun")
  assert(countOccurrences(stopSoundOnLog, function(e) return e.name == Trolls.cfg.assets.sounds.voodoo and e.unit == healer end) >= 1)
  Trolls.castGroundNet(troll5, hero5)
  advanceTime(Trolls.cfg.net.windup + 0.8)
  Trolls.clearAll()
  advanceTime(3.0)
  assertZeroDoubleAndZeroLeaks("trolls_clear_all")

  -- =========================================================================
  -- (b) Stone / Tiny: Avalanche explicit DestroyParticle(fx,false)+Release,
  --     verified assets, and Client-VM modifier_wc_tiny_knockback
  -- =========================================================================
  resetLogs(); allUnits = {}
  Stone.precache({})
  assert(precached.model["models/heroes/tiny/tiny_tree/tiny_tree.vmdl"])
  assert(precached.particle["particles/units/heroes/hero_tiny/tiny_avalanche_projectile.vpcf"])
  assert(linkMap["modifier_wc_tiny_knockback"] and linkMap["modifier_wc_tiny_knockback"].motion == 1)

  -- (b1) Avalanche natural duration end
  local tiny1 = makeUnit("npc_winter_tiny", 3, makeVec(0, 0, 128), { wc = "tiny", hp = 3200 })
  Stone.triggerTinyAvalanche(tiny1, 2)
  local avList1 = findParticlesByPath(Stone.cfg.assets.particles.avalanche)
  local avProjList1 = findParticlesByPath(Stone.cfg.assets.particles.avalancheProj)
  assert(#avList1 == 1 and #avProjList1 == 1)
  assert(not avList1[1].popped and not avProjList1[1].popped, "Avalanche particles must NEVER use popParticle/untracked release")
  advanceTime(0.5)
  assert(not avList1[1].destroyed and not avProjList1[1].destroyed, "Avalanche FX should remain active mid-duration")
  advanceTime(Stone.cfg.tiny.avalancheDuration)
  assert(avList1[1].destroyed and avList1[1].destroyImmediate == false and avList1[1].released)
  assert(avProjList1[1].destroyed and avProjList1[1].destroyImmediate == false and avProjList1[1].released)
  assertZeroDoubleAndZeroLeaks("stone_avalanche_duration")

  -- (b2) Tiny dies mid-Avalanche -> immediate DestroyParticle(fx,false) + Release
  resetLogs(); allUnits = {}
  local tiny2 = makeUnit("npc_winter_tiny", 3, makeVec(0, 0, 128), { wc = "tiny", hp = 3200 })
  Stone.triggerTinyAvalanche(tiny2, 1)
  local av2 = findParticlesByPath(Stone.cfg.assets.particles.avalanche)[1]
  local avp2 = findParticlesByPath(Stone.cfg.assets.particles.avalancheProj)[1]
  advanceTime(0.2)
  tiny2:ForceKill()
  Stone.onUnitDied(tiny2)
  assert(av2.destroyed and av2.destroyImmediate == false and av2.released, "Avalanche FX must be destroyed(false)+released when Tiny dies")
  assert(avp2.destroyed and avp2.destroyImmediate == false and avp2.released, "Avalanche proj FX must be destroyed(false)+released when Tiny dies")
  assertZeroDoubleAndZeroLeaks("stone_avalanche_death")

  -- (b3) Tiny slam applies modifier_wc_tiny_knockback + clearAll stops Avalanche
  resetLogs(); allUnits = {}
  local tiny3 = makeUnit("npc_winter_tiny", 3, makeVec(0, 0, 128), { wc = "tiny", hp = 3200 })
  local victim3 = makeUnit("npc_dota_hero_test", 2, makeVec(180, 0, 128), { isHero = true })
  Stone.castTinySlam(tiny3, victim3)
  advanceTime(Stone.cfg.tiny.slamWindup + 0.1)
  assert(victim3:HasModifier("modifier_wc_tiny_knockback"), "Tiny slam must apply modifier_wc_tiny_knockback")
  Stone.triggerTinyAvalanche(tiny3, 0)
  Stone.clearAll()
  advanceTime(2.0)
  assertZeroDoubleAndZeroLeaks("stone_clear_all")

  -- (b4) Strict Client-VM load + Server horizontal motion/clamp behavior for modifier_wc_tiny_knockback
  do
   local savedIsSrv = rawget(_G, "IsServer")
   local savedGR = rawget(_G, "GameRules")
   local savedPM = rawget(_G, "ParticleManager")
   local savedGN = rawget(_G, "GridNav")
   local savedFCS = rawget(_G, "FindClearSpaceForUnit")
   local savedReq = rawget(_G, "require")
   local requireCalls = 0
   package.loaded["winter.encounters.modifier_wc_tiny_knockback"] = nil
   rawset(_G, "IsServer", function() return false end)
   rawset(_G, "GameRules", nil)
   rawset(_G, "ParticleManager", nil)
   rawset(_G, "GridNav", nil)
   rawset(_G, "FindClearSpaceForUnit", nil)
   rawset(_G, "require", function(name)
    requireCalls = requireCalls + 1
    error("modifier_wc_tiny_knockback must NOT call require(): " .. tostring(name))
   end)
   local chunk, loadErr = loadfile((package.path:match("^([^;]+)/%?%.lua") or ".") .. "/winter/encounters/modifier_wc_tiny_knockback.lua")
   if chunk then
    local okC, errC = pcall(chunk)
    assert(okC, "Client-VM load failed for modifier_wc_tiny_knockback: " .. tostring(errC))
   else
    rawset(_G, "require", savedReq)
    savedReq("winter.encounters.modifier_wc_tiny_knockback")
   end
   rawset(_G, "require", savedReq)
   rawset(_G, "IsServer", savedIsSrv)
   rawset(_G, "GameRules", savedGR)
   rawset(_G, "ParticleManager", savedPM)
   rawset(_G, "GridNav", savedGN)
   rawset(_G, "FindClearSpaceForUnit", savedFCS)
   assert(requireCalls == 0, "modifier_wc_tiny_knockback must have ZERO require() calls")
   assert(_G.modifier_wc_tiny_knockback ~= nil)

   -- Behavioral Server-side motion & ArenaCfg clamp test
   local ArenaCfg = require("winter.arena_cfg")
   local lim = ArenaCfg.courtLimit()
   local h = makeUnit("npc_dota_hero_test", 2, makeVec(lim - 30, 0, 128), { isHero = true })
   local mod = _G.modifier_wc_tiny_knockback()
   mod.GetParent = function() return h end
   mod.ApplyHorizontalMotionController = function() return true end
   mod.Destroy = function(s) if not s._d then s._d = true; s:OnDestroy() end end
   mod:OnCreated({
    duration = 0.35, dir_x = 1, dir_y = 0, distance = 280,
    center_x = 0, center_y = 0, court_limit = lim,
   })
   local startX = h._pos.x
   local csBefore = #clearSpaceLog
   mod:UpdateHorizontalMotion(h, 0.1)
   assert(h._pos.x > startX and h._pos.x <= lim, "Knockback must move smoothly and respect ArenaCfg clamp on mid-step")
   mod:UpdateHorizontalMotion(h, 0.3)
   assert(approx(h._pos.x, lim, 0.5), "Knockback must settle cleanly at clamped court boundary " .. lim)
   assert(#clearSpaceLog == csBefore + 1, "FindClearSpaceForUnit must fire on knockback end")
   assert(h._removedMotion == mod, "Horizontal motion controller must be removed in OnDestroy")
  end

  -- =========================================================================
  -- (c1) Bears: GetHealth()>0 guard + token wcBusy + roar/cast FX cleanup
  -- =========================================================================
  resetLogs(); allUnits = {}
  local bst = { kind = "bear_large", hibernated = false, sleeping = false }
  assert(Bears.evaluateHibernation(bst, 10, 0, 0) == "none", "Dead bear (hp=0) must NEVER enter hibernation")
  local deadBear = makeUnit("npc_winter_bear_large", 3, makeVec(0, 0, 128), { wc = "bear_large", hp = 0 })
  deadBear._alive = false
  local okHib = Bears.triggerHibernation(deadBear, deadBear)
  assert(okHib == false and deadBear:GetHealth() == 0, "triggerHibernation must never resurrect a dead bear")

  local ursa = makeUnit("npc_winter_ursa", 3, makeVec(0, 0, 128), { wc = "ursa", hp = 2000 })
  local heroB = makeUnit("npc_dota_hero_test", 2, makeVec(200, 0, 128), { isHero = true })
  Bears.castFrontalClap(ursa, heroB)
  local clapTok = ursa.wcBusyToken
  Bears.castEnrageEarthshock(ursa, heroB)
  local enrageTok = ursa.wcBusyToken
  assert(clapTok ~= enrageTok and ursa.wcBusy == true)
  E.releaseBusy(ursa, clapTok)
  assert(ursa.wcBusy == true and ursa.wcBusyToken == enrageTok, "Stale clap token must NOT release active enrage wcBusy")
  local roarFx = findParticlesByPath(Bears.cfg.assets.particles.enrage)[1]
  assert(roarFx and not roarFx.destroyed)
  ursa:AddNewModifier(ursa, nil, "modifier_wc_bear_hibernation", {})
  ursa:ForceKill()
  Bears.onUnitDied(ursa)
  assert(roarFx.destroyed and roarFx.released, "Ursa roar FX must be destroyed immediately on death")
  assert(not ursa:HasModifier("modifier_wc_bear_hibernation"), "Hibernation modifier must be removed on death")
  assert(ursa.wcBusy == false, "wcBusy must be released on death")
  Bears.clearAll()
  advanceTime(6.0)
  assertZeroDoubleAndZeroLeaks("bears")

  -- =========================================================================
  -- (c2) Meepo: smooth fling arc + immediate holeAura destroy on hole death
  -- =========================================================================
  resetLogs(); allUnits = {}
  local mega = makeUnit("npc_winter_megameepo", 3, makeVec(0, 0, 128), { wc = "megameepo", hp = 2000 })
  local heroM = makeUnit("npc_dota_hero_test", 2, makeVec(500, 0, 128), { isHero = true })
  local okF, _, flingRec = Meepo.castMegaFling(mega, heroM, false)
  assert(okF and flingRec and flingRec.arcEnt)
  local arcEntRef = flingRec.arcEnt
  advanceTime(Meepo.cfg.megameepo.flingTravelTime * 0.5)
  assert(arcEntRef._pos.z > 200, "Flung Meepo must travel along a visible upward arc (got z=" .. tostring(arcEntRef._pos.z) .. ")")
  advanceTime(Meepo.cfg.megameepo.flingTravelTime)
  assert(arcEntRef._null == true and flingRec.arcEnt == nil, "Temporary flying arc dummy must be removed and cleared on landing")

  local holeRec = Meepo.spawnHole(makeVec(200, 0, 128), mega, EM)
  assert(holeRec and holeRec.fx)
  local auraFx = particles[holeRec.fx]
  assert(auraFx and not auraFx.destroyed)
  holeRec.unit:ForceKill()
  advanceTime(0.2) -- Must NOT wait 4.5s spawn timer or wave end!
  assert(auraFx.destroyed and auraFx.released and auraFx.destroyCount == 1, "holeAura must be destroyed immediately on hole death (0.1s watcher)")
  Meepo.clearAll()
  advanceTime(5.0)
  assertZeroDoubleAndZeroLeaks("meepo")

  -- =========================================================================
  -- (c3) Mechanical: explicit StopSoundOn for Tinker Rearm on interrupt, death, clear
  -- =========================================================================
  local MechCfg = require("winter.encounters.mechanical_cfg")
  resetLogs(); allUnits = {}
  local t1 = makeUnit("npc_winter_tinker", 3, makeVec(0, 0, 128), { wc = "tinker", hp = 1500 })
  Mechanical.castRearm(t1)
  local rFx1 = findParticlesByPath(MechCfg.assets.particles.rearm)[1]
  t1._stunned = true
  advanceTime(0.25)
  assert(rFx1.destroyed and rFx1.released)
  assert(countOccurrences(stopSoundOnLog, function(e) return e.name == "Hero_Tinker.Rearm" and e.unit == t1 end) >= 1, "Rearm interrupt must call StopSoundOn")

  local t2 = makeUnit("npc_winter_tinker", 3, makeVec(0, 0, 128), { wc = "tinker", hp = 1500 })
  Mechanical.castRearm(t2)
  local beforeDeathStop = #stopSoundOnLog
  t2:ForceKill()
  advanceTime(0.25)
  assert(countOccurrences(stopSoundOnLog, function(e) return e.name == "Hero_Tinker.Rearm" and e.unit == t2 end) >= 1 and #stopSoundOnLog > beforeDeathStop, "Rearm death must call StopSoundOn")

  local t3 = makeUnit("npc_winter_tinker", 3, makeVec(0, 0, 128), { wc = "tinker", hp = 1500 })
  local heroMech = makeUnit("npc_dota_hero_test", 2, makeVec(400, 0, 128), { isHero = true })
  Mechanical.castCog(t3, heroMech:GetAbsOrigin())
  advanceTime(0.8)
  Mechanical.castRearm(t3)
  local beforeClearStop = #stopSoundOnLog
  Mechanical.clearAll("test_clear")
  assert(#stopSoundOnLog > beforeClearStop, "clearAll must call StopSoundOn for active Rearm")
  advanceTime(4.0)
  assertZeroDoubleAndZeroLeaks("mechanical")

  -- =========================================================================
  -- (c4) Forest (Dec 28 §2.9): linear non-homing pinecone + NO excluded [И] mushroom death cloud
  -- =========================================================================
  resetLogs(); allUnits = {}
  Forest.precache({})
  assert(Forest.cfg.assets.particles.pineconeProj == "particles/neutral_fx/pine_cone_seed_shot.vpcf")
  assert(precached.particle["particles/neutral_fx/pine_cone_seed_shot.vpcf"])
  assert(Forest.spawnMushroomCloud == nil, "Dec 28 §2.9 [И]: excluded mushroom death cloud must be removed")

  -- Pinecone shows windup telegraph before launching verified linear pine_cone_seed_shot.vpcf, and cleans up cleanly
  local pine = makeUnit("npc_winter_pinecone", 3, makeVec(0, 0, 128), { wc = "pinecone" })
  local heroF = makeUnit("npc_dota_hero_test", 2, makeVec(250, 0, 128), { isHero = true })
  assert(Forest.castPineconeBounce(pine, heroF, false))
  assert(#findParticlesByPath(Forest.cfg.assets.particles.telegraph) >= 1, "Pinecone must display windup telegraph FX")
  assert(#findParticlesByPath("particles/neutral_fx/pine_cone_seed_shot.vpcf") == 0, "Pinecone projectile must wait until windup completes")
  advanceTime((Forest.cfg.pinecone.windup or 0.55) + 0.05)
  assert(#findParticlesByPath("particles/neutral_fx/pine_cone_seed_shot.vpcf") >= 1, "Pinecone must launch linear projectile after windup")

  -- Dead pinecone during windup cancels telegraph cleanly with 0 leaked FX, 0 double-destroys, and NO projectile
  Forest.clearAll()
  advanceTime(0.5)
  assertZeroDoubleAndZeroLeaks("forest_post_launch")
  resetLogs()
  local pineDead = makeUnit("npc_winter_pinecone", 3, makeVec(0, 0, 128), { wc = "pinecone" })
  assert(Forest.castPineconeBounce(pineDead, heroF, true))
  assert(#findParticlesByPath(Forest.cfg.assets.particles.telegraph) == 1)
  pineDead._alive = false
  Forest.onUnitDied(pineDead)
  advanceTime((Forest.cfg.pinecone.windup or 0.55) + 0.5)
  assert(#findParticlesByPath("particles/neutral_fx/pine_cone_seed_shot.vpcf") == 0, "Dead pinecone during windup must NOT launch projectile")
  assertZeroDoubleAndZeroLeaks("forest_windup_cancel_death")

  -- Dead mushroom spawns NO cloud and emits NO Hero_Pudge.Rot world sound
  local deadMush = makeUnit("npc_winter_mushroom", 3, makeVec(100, 100, 128), { wc = "mushroom", hp = 0 })
  deadMush._alive = false
  if type(Forest.onUnitDied) == "function" then Forest.onUnitDied(deadMush) end
  assert(countOccurrences(worldSounds, function(e) return e.name == "Hero_Pudge.Rot" end) == 0, "Hero_Pudge.Rot must NEVER be emitted by removed mushroom death cloud")

  Forest.clearAll()
  advanceTime(3.0)
  assertZeroDoubleAndZeroLeaks("forest")

  -- =========================================================================
  -- (d) Combined restart stress: all 6 modules active -> clearAll -> 0 leaks, 0 double-destroys
  -- =========================================================================
  resetLogs(); allUnits = {}
  local uHero = makeUnit("npc_dota_hero_test", 2, makeVec(240, 0, 128), { isHero = true })
  local uTroll = makeUnit("npc_winter_troll_net", 3, makeVec(0, 0, 128), { wc = "troll_net" })
  local uHealer = makeUnit("npc_winter_troll_healer", 3, makeVec(0, 0, 128), { wc = "troll_healer" })
  local uTiny = makeUnit("npc_winter_tiny", 3, makeVec(0, 0, 128), { wc = "tiny", hp = 3200 })
  local uUrsa = makeUnit("npc_winter_ursa", 3, makeVec(0, 0, 128), { wc = "ursa", hp = 2000 })
  local uMega = makeUnit("npc_winter_megameepo", 3, makeVec(0, 0, 128), { wc = "megameepo", hp = 2000 })
  local uTinker = makeUnit("npc_winter_tinker", 3, makeVec(0, 0, 128), { wc = "tinker", hp = 1500 })
  local uPine = makeUnit("npc_winter_pinecone", 3, makeVec(0, 0, 128), { wc = "pinecone" })

  for round = 1, 2 do
   Trolls.setVoodooActive(uHealer, true)
   Trolls.castGroundNet(uTroll, uHero)
   Stone.triggerTinyAvalanche(uTiny, 3)
   Stone.castTinySlam(uTiny, uHero)
   Bears.castEnrageEarthshock(uUrsa, uHero)
   Meepo.castMegaFling(uMega, uHero, true)
   Meepo.spawnHole(makeVec(150, 150, 128), uMega, EM)
   Mechanical.castRearm(uTinker)
   Mechanical.castRocket(uTinker, uHero:GetAbsOrigin())
   Forest.castPineconeBounce(uPine, uHero, true)
   advanceTime(0.2)
   Trolls.clearAll()
   Stone.clearAll()
   Bears.clearAll()
   Meepo.clearAll()
   Mechanical.clearAll()
   Forest.clearAll()
   advanceTime(4.0)
   assertZeroDoubleAndZeroLeaks("combined_round_" .. round)
  end
  assert(countOccurrences(worldSounds, function(e) return e.name == "Hero_Pudge.Rot" end) == 0)
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] pkg5 encounters lifecycle self-test passed")
 return true
end

if arg and arg[0] and arg[0]:match("check_pkg5_encounters_lifecycle%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg5_encounters_lifecycle%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
