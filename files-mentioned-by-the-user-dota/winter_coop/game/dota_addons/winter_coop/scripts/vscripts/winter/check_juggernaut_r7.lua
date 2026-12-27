-- Self-contained behavioral checks for Juggernaut R7 fixes (G1, G3, G4, Sharpness, Z.swap CD, cleanup).
-- Exposes return { run = function() ... end } and restores all touched _G / package.loaded state on exit.

local function run()
 local function makeVec(x, y, z)
  local v = { x = x or 0, y = y or 0, z = z or 0 }
  local mt = {}
  mt.__index = mt
  function mt.__add(a, b) return makeVec((a.x or 0) + (b.x or 0), (a.y or 0) + (b.y or 0), (a.z or 0) + (b.z or 0)) end
  function mt.__sub(a, b) return makeVec((a.x or 0) - (b.x or 0), (a.y or 0) - (b.y or 0), (a.z or 0) - (b.z or 0)) end
  function mt.__mul(a, b)
   if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end
  function mt.__unm(a) return makeVec(-a.x, -a.y, -a.z) end
  function mt:Length2D() return math.sqrt((self.x or 0) * (self.x or 0) + (self.y or 0) * (self.y or 0)) end
  function mt:Normalized()
   local len = math.sqrt((self.x or 0) * (self.x or 0) + (self.y or 0) * (self.y or 0) + (self.z or 0) * (self.z or 0))
   if len <= 1e-8 then return makeVec(0, 0, 0) end
   return makeVec(self.x / len, self.y / len, self.z / len)
  end
  return setmetatable(v, mt)
 end

 local savedGlobals = {}
 local globalKeys = {
  "IsServer", "class", "Vector", "DoUniqueString", "GameRules", "ParticleManager",
  "GridNav", "GetGroundPosition", "FindClearSpaceForUnit", "FindUnitsInRadius",
  "ApplyDamage", "RollPercentage", "ListenToGameEvent", "EntIndexToHScript",
  "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL",
  "DOTA_UNIT_TARGET_TEAM_BOTH", "DOTA_UNIT_TARGET_TEAM_ENEMY", "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
  "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_HERO",
  "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", "DOTA_UNIT_TARGET_FLAG_INVULNERABLE",
  "FIND_CLOSEST", "FIND_ANY_ORDER",
  "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN",
  "MODIFIER_PROPERTY_EVASION_CONSTANT", "MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE",
  "MODIFIER_STATE_NO_UNIT_COLLISION", "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY",
  "MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_INVULNERABLE",
  "DOTA_DAMAGE_CATEGORY_ATTACK", "ACT_DOTA_ATTACK",
  "UF_SUCCESS", "UF_FAIL_CUSTOM",
  "LinkLuaModifier", "PrecacheResource", "PrecacheItemByNameSync",
  "wc_dash", "wc_dance", "wc_steps", "wc_client", "wc_track", "wc_toss",
  "modifier_wc_series", "modifier_wc_dash", "modifier_wc_stance",
  "modifier_wc_client", "modifier_wc_cheese", "modifier_wc_mark",
  "modifier_wc_slow3", "modifier_wc_poison",
 }
 for _, k in ipairs(globalKeys) do
  savedGlobals[k] = rawget(_G, k)
 end
 local savedPkgs = {
  third = package.loaded["winter.third"],
  third_cfg = package.loaded["winter.third_cfg"],
  swordsman = package.loaded["winter.swordsman"],
  hunter = package.loaded["winter.hunter"],
  pack_common = package.loaded["winter.pack_common"],
  spatial = package.loaded["winter.spatial"],
  trace = package.loaded["winter.trace"],
 }

 local function restore()
  for _, k in ipairs(globalKeys) do
   rawset(_G, k, savedGlobals[k])
  end
  package.loaded["winter.third"] = savedPkgs.third
  package.loaded["winter.third_cfg"] = savedPkgs.third_cfg
  package.loaded["winter.swordsman"] = savedPkgs.swordsman
  package.loaded["winter.hunter"] = savedPkgs.hunter
  package.loaded["winter.pack_common"] = savedPkgs.pack_common
  package.loaded["winter.spatial"] = savedPkgs.spatial
  package.loaded["winter.trace"] = savedPkgs.trace
 end

 local ok, err = pcall(function()
  local now = 10.0
  local uniq = 0
  local entSeq = 0
  local timers = {}
  local unitsPool = {}
  local damageLog = {}
  local soundLog = {}
  local stopSoundLog = {}
  local gestureLog = {}
  local clearSpaceCalls = 0
  local particles = { nextId = 0, alive = {}, unreleased = {}, created = {}, destroyed = {}, released = {}, cp = {} }
  local groundFn = function(v) return makeVec(v.x, v.y, 128) end

  _G.IsServer = function() return true end
  _G.class = function()
   local c = {}
   c.__index = c
   return c
  end
  _G.Vector = makeVec
  _G.DoUniqueString = function(p)
   uniq = uniq + 1
   return tostring(p or "u") .. "_" .. uniq
  end
  _G.RollPercentage = function() return true end
  _G.ListenToGameEvent = function() end
  _G.EntIndexToHScript = function() return nil end
  _G.LinkLuaModifier = function() end
  _G.PrecacheResource = function() end
  _G.PrecacheItemByNameSync = function() end

  _G.DAMAGE_TYPE_PHYSICAL = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
  _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
  _G.DOTA_UNIT_TARGET_HERO = 1
  _G.DOTA_UNIT_TARGET_BASIC = 2
  _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
  _G.DOTA_UNIT_TARGET_FLAG_INVULNERABLE = 32
  _G.FIND_ANY_ORDER = 0
  _G.FIND_CLOSEST = 1
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_WORLDORIGIN = 2
  _G.MODIFIER_PROPERTY_EVASION_CONSTANT = 10
  _G.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 11
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 1
  _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 2
  _G.MODIFIER_STATE_COMMAND_RESTRICTED = 3
  _G.MODIFIER_STATE_INVULNERABLE = 4
  _G.DOTA_DAMAGE_CATEGORY_ATTACK = 1
  _G.ACT_DOTA_ATTACK = 1503
  _G.UF_SUCCESS = 0
  _G.UF_FAIL_CUSTOM = 1

  local modeEntity = {
   SetContextThink = function(_, name, fn, delay)
    timers[name] = { fn = fn, at = now + math.max(0, delay or 0) }
   end,
  }
  _G.GameRules = {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return modeEntity end,
  }
  _G.ParticleManager = {
   CreateParticle = function(_, path, attach, owner)
    particles.nextId = particles.nextId + 1
    local id = particles.nextId
    particles.alive[id] = path
    particles.unreleased[id] = path
    particles.cp[id] = {}
    particles.created[#particles.created + 1] = { id = id, path = path, attach = attach, owner = owner }
    return id
   end,
   SetParticleControl = function(_, id, idx, vec)
    if particles.cp[id] then
     particles.cp[id][idx] = particles.cp[id][idx] or {}
     local copy = makeVec(vec.x, vec.y, vec.z)
     particles.cp[id][idx][#particles.cp[id][idx] + 1] = { at = now, pos = copy }
    end
   end,
   DestroyParticle = function(_, id)
    particles.destroyed[id] = true
    particles.alive[id] = nil
   end,
   ReleaseParticleIndex = function(_, id)
    particles.released[id] = true
    particles.unreleased[id] = nil
   end,
  }
  _G.GridNav = {
   IsTraversable = function() return true end,
   IsBlocked = function() return false end,
  }
  _G.GetGroundPosition = function(v, _u) return groundFn(v) end
  _G.FindClearSpaceForUnit = function(u, pos)
   clearSpaceCalls = clearSpaceCalls + 1
   u._pos = makeVec(pos.x, pos.y, pos.z)
  end
  _G.FindUnitsInRadius = function(team, pos, _cache, radius, targetTeam)
   local out = {}
   for _, u in ipairs(unitsPool) do
    if u._alive and not u._null then
     local matchTeam = false
     if targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH then
      matchTeam = true
     elseif targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY then
      matchTeam = (u._team == team)
     else
      matchTeam = (u._team ~= team)
     end
     if matchTeam and (u._pos - pos):Length2D() <= radius then
      out[#out + 1] = u
     end
    end
   end
   return out
  end
  _G.ApplyDamage = function(t)
   damageLog[#damageLog + 1] = t
   if t.victim and t.victim._hp then
    t.victim._hp = math.max(0, t.victim._hp - t.damage)
   end
   return t.damage
  end

  local function advance(dt, step)
   local target = now + dt
   step = step or 0.03
   local guard = 0
   while now + 1e-6 < target do
    guard = guard + 1
    assert(guard < 10000, "timer advance guard triggered")
    local nextDue = target
    for _, t in pairs(timers) do
     if t.at < nextDue then nextDue = t.at end
    end
    if nextDue > now + step then nextDue = now + step end
    now = math.max(now, nextDue)
    local due = {}
    for name, t in pairs(timers) do
     if t.at <= now + 1e-6 then due[#due + 1] = name end
    end
    for _, name in ipairs(due) do
     local t = timers[name]
     if t then
      local ret = t.fn()
      if ret then
       t.at = now + math.max(0, ret)
      else
       timers[name] = nil
      end
     end
    end
   end
  end

  local function makeAbility(name, opts)
   opts = opts or {}
   local a = {
    _name = name,
    _level = opts.level or 1,
    _hidden = opts.hidden or false,
    _activated = true,
    _cdUntil = 0,
    _mana = opts.mana or 0,
    _cd = opts.cd or 0,
    _specials = opts.specials or {},
    _caster = opts.caster,
    _cursor = opts.cursor or makeVec(1000, 0, 128),
   }
   if opts.proto then
    setmetatable(a, { __index = opts.proto })
   end
   function a:IsNull() return false end
   function a:GetAbilityName() return self._name end
   function a:GetLevel() return self._level end
   function a:SetLevel(l) self._level = l end
   function a:IsHidden() return self._hidden end
   function a:SetHidden(h) self._hidden = h end
   function a:IsActivated() return self._activated end
   function a:SetActivated(v) self._activated = v end
   function a:GetCaster() return self._caster end
   function a:GetCursorPosition() return self._cursor end
   function a:GetSpecialValueFor(k) return self._specials[k] or 0 end
   function a:GetCooldownTimeRemaining() return math.max(0, self._cdUntil - now) end
   function a:EndCooldown() self._cdUntil = now end
   function a:StartCooldown(d) self._cdUntil = now + math.max(0, d or 0) end
   if not opts.proto then
    function a:GetManaCost() return self._mana end
    function a:GetCooldown() return self._cd end
   end
   return a
  end

  local function makeUnit(opts)
   entSeq = entSeq + 1
   local u = {
    _ent = entSeq,
    _team = opts.team or 2,
    _pos = opts.pos or makeVec(0, 0, 128),
    _hp = opts.hp or 2000,
    _maxHp = opts.maxHp or 2000,
    _alive = true,
    _null = false,
    _hero = opts.hero or false,
    _illusion = false,
    _player = opts.player or 0,
    _owner = opts.owner,
    _mods = {},
    _abilities = {},
    _forward = makeVec(1, 0, 0),
    _attackTarget = nil,
    _avgDmg = opts.avgDmg or 100,
    _magicImmune = false,
    _passivesDisabled = false,
    _stunned = false,
    _disarmed = false,
    winterFoe = opts.winterFoe or false,
    attacks = {},
   }
   function u:entindex() return self._ent end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:IsRealHero() return self._hero and not self._illusion end
   function u:IsIllusion() return self._illusion end
   function u:GetTeamNumber() return self._team end
   function u:GetAbsOrigin() return self._pos end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return self._forward end
   function u:GetPlayerOwnerID() return self._player end
   function u:GetOwnerEntity() return self._owner end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:Heal(n) self._hp = math.min(self._maxHp, self._hp + n) end
   function u:IsMagicImmune() return self._magicImmune end
   function u:PassivesDisabled() return self._passivesDisabled end
   function u:IsStunned() return self._stunned end
   function u:IsDisarmed() return self._disarmed end
   function u:GetAttackTarget() return self._attackTarget end
   function u:GetAverageTrueAttackDamage() return self._avgDmg end
   function u:EmitSound(s) soundLog[#soundLog + 1] = { u = self, s = s, at = now } end
   function u:StopSound(s) stopSoundLog[#stopSoundLog + 1] = { u = self, s = s, at = now } end
   function u:StartGesture(g) gestureLog[#gestureLog + 1] = { u = self, g = g, at = now } end
   function u:FindAbilityByName(name) return self._abilities[name] end
   function u:AddAbility(name)
    local proto = rawget(_G, name)
    local a = makeAbility(name, { caster = self, proto = proto, level = 1 })
    self._abilities[name] = a
    return a
   end
   function u:SwapAbilities(aName, bName, aVis, bVis)
    if self._abilities[aName] then self._abilities[aName]._hidden = not aVis end
    if self._abilities[bName] then self._abilities[bName]._hidden = not bVis end
   end
   function u:AddNewModifier(caster, ability, name, kv)
    local cls = rawget(_G, name)
    local mod = setmetatable({
     _name = name,
     _caster = caster,
     _ability = ability,
     _parent = self,
     _stacks = 0,
     _null = false,
     _refreshes = 0,
    }, { __index = cls })
    function mod:IsNull() return self._null end
    function mod:GetName() return self._name end
    function mod:GetParent() return self._parent end
    function mod:GetCaster() return self._caster end
    function mod:GetAbility() return self._ability end
    function mod:GetStackCount() return self._stacks end
    function mod:SetStackCount(n) self._stacks = n end
    function mod:SetHasCustomTransmitterData(v) self._hasTx = v end
    function mod:SendBuffRefreshToClients() self._refreshes = (self._refreshes or 0) + 1 end
    function mod:Destroy()
     if self._null then return end
     self._null = true
     if self._parent._mods[self._name] == self then self._parent._mods[self._name] = nil end
     if self.OnDestroy then self:OnDestroy() end
    end
    self._mods[name] = mod
    if mod.OnCreated then mod:OnCreated(kv or {}) end
    return mod
   end
   function u:FindModifierByName(name) return self._mods[name] end
   function u:HasModifier(name) return self._mods[name] ~= nil end
   function u:RemoveModifierByName(name)
    local mod = self._mods[name]
    if mod then mod:Destroy() end
   end
   function u:PerformAttack(target)
    self.attacks[#self.attacks + 1] = target
   end
   unitsPool[#unitsPool + 1] = u
   return u
  end

  local function countSound(list, name)
   local n = 0
   for _, item in ipairs(list) do if item.s == name then n = n + 1 end end
   return n
  end

  package.loaded["winter.trace"] = {
   event = function() end,
   particleCreate = function() end,
   particlePop = function() end,
   particleDestroy = function() end,
   entityCreate = function() end,
   entityRemove = function() end,
  }
  package.loaded["winter.third"] = nil
  package.loaded["winter.third_cfg"] = nil
  package.loaded["winter.swordsman"] = nil
  package.loaded["winter.hunter"] = nil
  package.loaded["winter.pack_common"] = nil
  package.loaded["winter.spatial"] = nil

  local Z = require("winter.third")
  local C = require("winter.third_cfg")
  local J = Z.J

  local hero = makeUnit({ team = 2, hero = true, pos = makeVec(0, 0, 128), hp = 2000, maxHp = 2000, avgDmg = 120 })
  local ally = makeUnit({ team = 2, hero = true, pos = makeVec(100, 0, 128), hp = 1000, maxHp = 2000, player = 1 })
  local foeA = makeUnit({ team = 3, winterFoe = true, pos = makeVec(200, 0, 128), hp = 5000, maxHp = 5000 })
  local foeB = makeUnit({ team = 3, winterFoe = true, pos = makeVec(450, 0, 128), hp = 5000, maxHp = 5000 })
  local foeC = makeUnit({ team = 3, winterFoe = true, pos = makeVec(700, 0, 128), hp = 5000, maxHp = 5000 })

  local m = { h = hero, kind = "juggernaut", on = { 1, 1, 1, 1 }, stance = 1, chain = 0, record = function() end }
  hero._mods["modifier_winter_gifts"] = m

  local furyBase = makeAbility("juggernaut_blade_fury", {
   caster = hero,
   level = 4,
   mana = 110,
   cd = 18,
   specials = { blade_fury_radius = 260, duration = 5.0, blade_fury_damage = 175 },
  })
  furyBase.GetCooldown = function(_, i) return ({ 30, 26, 22, 18 })[i] or 18 end
  local wardBase = makeAbility("juggernaut_healing_ward", {
   caster = hero,
   level = 4,
   specials = { healing_ward_aura_radius = 400, healing_ward_heal_amount = 5, heal_per_sec = 0 },
  })
  local danceBase = makeAbility("juggernaut_blade_dance", { caster = hero, level = 4 })
  local omniBase = makeAbility("juggernaut_omni_slash", {
   caster = hero,
   level = 3,
   mana = 350,
   cd = 120,
  })
  omniBase.GetManaCost = function(_, i) return ({ 200, 275, 350 })[i] or 350 end

  hero._abilities["juggernaut_blade_fury"] = furyBase
  hero._abilities["juggernaut_healing_ward"] = wardBase
  hero._abilities["juggernaut_blade_dance"] = danceBase
  hero._abilities["juggernaut_omni_slash"] = omniBase

  Z.sync(m)
  local dashAb = hero:FindAbilityByName("wc_dash")
  local stepsAb = hero:FindAbilityByName("wc_steps")
  assert(dashAb and stepsAb and hero:FindAbilityByName("wc_dance"), "Juggernaut gift abilities must be swapped in")
  dashAb._cursor = makeVec(900, 0, 128)
  stepsAb._cursor = makeVec(900, 0, 128)

  -- =======================================================================
  -- (a) G3 Healing Ward: reads healing_ward_heal_amount (5% lvl4, 6.5% Shard, fallback)
  -- =======================================================================
  local wardUnit = makeUnit({ team = 2, pos = makeVec(50, 0, 128), owner = hero, player = 0 })
  J.wards[wardUnit] = true
  ally._hp = 1000
  J.landed(m, { attacker = hero, target = foeA, record = 1 })
  J.landed(m, { attacker = hero, target = foeA, record = 1 }) -- duplicate record must be ignored
  J.landed(m, { attacker = ally, target = foeA, record = 10 })
  J.landed(m, { attacker = ally, target = foeA, record = 11 })
  assert(ally:GetHealth() == 1000, "No pulse before any ally reaches 3 unique attacks")
  J.landed(m, { attacker = ally, target = foeA, record = 12 }) -- ally 3rd attack -> pulse!
  assert(math.abs(ally:GetHealth() - 1150) < 0.01, "Lvl 4 healing_ward_heal_amount=5% must heal 150 (got " .. (ally:GetHealth() - 1000) .. ")")
  assert(countSound(soundLog, "Hero_Necrolyte.DeathPulse") == 1, "Ward pulse must emit DeathPulse SFX")

  -- Shard scaling (6.5%)
  wardBase._specials.healing_ward_heal_amount = 6.5
  ally._hp = 1000
  J.landed(m, { attacker = ally, target = foeA, record = 13 })
  J.landed(m, { attacker = ally, target = foeA, record = 14 })
  J.landed(m, { attacker = ally, target = foeA, record = 15 })
  assert(math.abs(ally:GetHealth() - 1195) < 0.01, "Lvl 4+Shard 6.5% must heal 195 (got " .. (ally:GetHealth() - 1000) .. ")")

  -- Fallback to heal_per_sec when healing_ward_heal_amount <= 0
  wardBase._specials.healing_ward_heal_amount = 0
  wardBase._specials.heal_per_sec = 4
  ally._hp = 1000
  J.landed(m, { attacker = ally, target = foeA, record = 16 })
  J.landed(m, { attacker = ally, target = foeA, record = 17 })
  J.landed(m, { attacker = ally, target = foeA, record = 18 })
  assert(math.abs(ally:GetHealth() - 1120) < 0.01, "Fallback heal_per_sec=4% must heal 120 (got " .. (ally:GetHealth() - 1000) .. ")")

  -- Fallback to default 2% when both keys missing/0
  wardBase._specials.heal_per_sec = 0
  ally._hp = 1000
  J.landed(m, { attacker = ally, target = foeA, record = 19 })
  J.landed(m, { attacker = ally, target = foeA, record = 20 })
  J.landed(m, { attacker = ally, target = foeA, record = 21 })
  assert(math.abs(ally:GetHealth() - 1060) < 0.01, "Default fallback 2% must heal 60 (got " .. (ally:GetHealth() - 1000) .. ")")
  advance(0.5)
  J.wards[wardUnit] = nil

  -- RT Part 2 MAJOR #3: overlapping 2 Healing Wards must never starve each other via bare return
  wardBase._specials.healing_ward_heal_amount = 5
  local wardA = makeUnit({ team = 2, pos = makeVec(40, 0, 128), owner = hero, player = 0 })
  local wardB = makeUnit({ team = 2, pos = makeVec(60, 0, 128), owner = hero, player = 0 })
  wardA.wcAllyHits = { [ally] = 0 }
  wardA.wcAllyRecs = { [ally] = 900 }
  wardB.wcAllyHits = { [ally] = 2 }
  wardB.wcAllyRecs = { [ally] = 0 }
  J.wards[wardA] = true
  J.wards[wardB] = true
  ally._hp = 1000
  -- Duplicate record on wardA must NOT block wardB from pulsing on its 3rd hit
  J.landed(m, { attacker = ally, target = foeA, record = 900 })
  assert(math.abs(ally:GetHealth() - 1150) < 0.01, "Duplicate record on wardA must not starve wardB pulse (hp=" .. ally:GetHealth() .. ")")
  -- wardA on hit 1 (mod 3 != 0) must NOT block wardB from pulsing on its 3rd hit
  wardA.wcAllyHits[ally] = 0
  wardB.wcAllyHits[ally] = 2
  ally._hp = 1000
  J.landed(m, { attacker = ally, target = foeA, record = 901 })
  assert(math.abs(ally:GetHealth() - 1150) < 0.01, "wardA hit 1 must not starve wardB 3rd-hit pulse (hp=" .. ally:GetHealth() .. ")")
  -- Reverse roles so both pairs() iteration orders are proven
  wardA.wcAllyHits[ally] = 2
  wardB.wcAllyHits[ally] = 0
  ally._hp = 1000
  J.landed(m, { attacker = ally, target = foeA, record = 902 })
  assert(math.abs(ally:GetHealth() - 1150) < 0.01, "wardB hit 1 must not starve wardA 3rd-hit pulse (hp=" .. ally:GetHealth() .. ")")
  advance(0.5)
  J.wards[wardA] = nil
  J.wards[wardB] = nil

  -- =======================================================================
  -- (b) Innate Sharpness: modifier_wc_series buff/debuff visibility, texture, cleanup
  -- =======================================================================
  J.reset(m)
  assert(not hero:HasModifier("modifier_wc_series"), "reset must remove modifier_wc_series")
  assert(modifier_wc_series:GetTexture() == "juggernaut_duelist", "modifier_wc_series texture must be juggernaut_duelist")
  assert(modifier_wc_series:IsHidden() == false, "modifier_wc_series must be visible on HUD")

  J.landed(m, { attacker = hero, target = foeA, record = 101 })
  assert(m.chain == 0 and not hero:HasModifier("modifier_wc_series"), "First hit keeps chain=0 without modifier")
  J.landed(m, { attacker = hero, target = foeA, record = 102 })
  local sm = hero:FindModifierByName("modifier_wc_series")
  assert(sm and sm:GetStackCount() == 1 and sm:IsDebuff() == true, "Same target hit 2 must apply dull debuff stack 1")
  J.landed(m, { attacker = hero, target = foeA, record = 103 })
  sm = hero:FindModifierByName("modifier_wc_series")
  assert(sm and sm:GetStackCount() == 2 and sm:IsDebuff() == true, "Same target hit 3 must update dull debuff stack 2")
  J.landed(m, { attacker = hero, target = foeB, record = 104 })
  sm = hero:FindModifierByName("modifier_wc_series")
  assert(sm and sm:GetStackCount() == 1 and sm:IsDebuff() == true, "Target switch moves chain -2 -> -1")
  J.landed(m, { attacker = hero, target = foeC, record = 105 })
  assert(m.chain == 0 and not hero:HasModifier("modifier_wc_series"), "Returning to chain=0 must remove modifier_wc_series")
  J.landed(m, { attacker = hero, target = foeA, record = 106 })
  sm = hero:FindModifierByName("modifier_wc_series")
  assert(sm and sm:GetStackCount() == 1 and sm:IsDebuff() == false, "Positive sharpness must apply buff stack 1")
  J.landed(m, { attacker = hero, target = foeB, record = 107 })
  sm = hero:FindModifierByName("modifier_wc_series")
  assert(sm and sm:GetStackCount() == 2 and sm:IsDebuff() == false, "Positive sharpness must refresh to stack 2")
  assert(J.bonus(m, foeB) == 2 * C.stackDamage and J.bonus(m, foeA) == 2 * C.stackDamage, "J.bonus contract must remain exact")

  -- Client transmitter round-trip for dull state
  local tx = setmetatable({}, { __index = modifier_wc_series })
  local dullMod = { dull = 1 }
  tx:HandleCustomTransmitterData(modifier_wc_series.AddCustomTransmitterData(dullMod))
  assert(tx:IsDebuff() == true, "Transmitter must sync dull=1 to client")
  tx:HandleCustomTransmitterData(modifier_wc_series.AddCustomTransmitterData({ dull = 0 }))
  assert(tx:IsDebuff() == false, "Transmitter must sync dull=0 to client")

  -- =======================================================================
  -- (c) G1 Detached Blade Fury: mana/CD delegation, clamped return speed, ground Z, no suppression
  -- =======================================================================
  assert(dashAb:GetManaCost(1) == 110 and dashAb:GetManaCost(4) == 110, "wc_dash must delegate mana cost to juggernaut_blade_fury")
  assert(dashAb:GetCooldown(1) == 30 and dashAb:GetCooldown(4) == 18, "wc_dash must delegate cooldown to juggernaut_blade_fury")

  groundFn = function(v) return makeVec(v.x, v.y, 128 + math.min(200, math.max(0, v.x * 0.25))) end
  hero._pos = makeVec(0, 0, 128)
  local damageBefore = #damageLog
  local furyFxBefore = #particles.created
  dashAb:OnSpellStart()
  assert(#particles.created == furyFxBefore + 1, "wc_dash must spawn detached blade fury ring")
  local furyFxId = particles.created[#particles.created].id
  local furyPath = particles.created[#particles.created].path
  assert(furyPath:find("juggernaut_blade_fury%.vpcf"), "wc_dash must use native juggernaut_blade_fury.vpcf")
  assert(m.sword == true, "m.sword tracks active ring")

  -- Advance into outgoing arc over elevated terrain and verify Z updates & Sharpness/Counterattack NOT blocked
  advance(0.9)
  local cpSamples = particles.cp[furyFxId][0]
  local lastSample = cpSamples[#cpSamples]
  assert(lastSample.pos.z > 128 + 70 + 10, "Blade Fury CP0 Z must follow GetGroundPosition (got " .. lastSample.pos.z .. ")")

  -- Sharpness still updates while ring is out
  local chainBefore = m.chain
  local focusBefore = m.focus
  J.landed(m, { attacker = hero, target = foeC, record = 200 })
  assert(m.chain == chainBefore + 1 and m.focus == foeC, "m.sword must NOT suppress Innate Sharpness")

  -- Stance 1 Counterattack still fires while ring is out, and does NOT mutate Sharpness
  local chainAtCounter = m.chain
  local focusAtCounter = m.focus
  foeA._pos = makeVec(120, 0, 128)
  hero._attackTarget = foeA
  m.stance = 1
  m.counter = -1
  local attacksBefore = #hero.attacks
  J.landed(m, { attacker = foeA, target = hero, record = 201 })
  assert(#hero.attacks == attacksBefore + 1, "m.sword must NOT suppress Stance 1 Counterattack")
  assert(m.chain == chainAtCounter and m.focus == focusAtCounter, "Counterattack must NOT mutate Sharpness stacks or focus")

  -- Advance to return phase and teleport Juggernaut 5000u away -> speed must be clamped <= maxReturnSpeed
  advance(2.1) -- elapsed ~3.0 > half (2.6)
  hero._pos = makeVec(5000, 0, 128)
  local sampleCountBefore = #particles.cp[furyFxId][0]
  advance(1.95) -- elapsed ~4.95 (near end where old dist/0.08 spiked > 10,000 u/s)
  local allSamples = particles.cp[furyFxId][0]
  assert(#allSamples > sampleCountBefore + 5, "Return phase must emit continuous position updates")
  local maxObservedSpeed = 0
  for i = sampleCountBefore + 1, #allSamples do
   local prevS, curS = allSamples[i - 1], allSamples[i]
   local dtS = curS.at - prevS.at
   if dtS > 1e-4 then
    local spd = (curS.pos - prevS.pos):Length2D() / dtS
    if spd > maxObservedSpeed then maxObservedSpeed = spd end
   end
  end
  assert(maxObservedSpeed <= (C.maxReturnSpeed or 1200) + 1.0, "Blade Fury return speed must be clamped <= maxReturnSpeed (got " .. maxObservedSpeed .. ")")
  assert(#damageLog > damageBefore, "Blade Fury must deal periodic damage")
  advance(0.25) -- ring finishes cleanly
  assert(not particles.alive[furyFxId] and particles.released[furyFxId], "Blade Fury ring must destroy & release FX on completion")
  assert(countSound(stopSoundLog, "Hero_Juggernaut.BladeFuryStart") >= 1 and countSound(soundLog, "Hero_Juggernaut.BladeFuryStop") >= 1, "Blade Fury must stop start loop and emit stop sound")
  assert(m.sword == nil, "m.sword cleared after ring finishes")

  -- Verify alternate curve sign produces opposite lateral Y offset
  hero._pos = makeVec(0, 0, 128)
  groundFn = function(v) return makeVec(v.x, v.y, 128) end
  m.dashCastCount = 0
  dashAb._cursor = makeVec(900, 0, 128)
  dashAb:OnSpellStart()
  local fx1 = particles.created[#particles.created].id
  advance(0.6)
  local y1 = particles.cp[fx1][0][#particles.cp[fx1][0]].pos.y
  dashAb:OnSpellStart()
  local fx2 = particles.created[#particles.created].id
  advance(0.6)
  local y2 = particles.cp[fx2][0][#particles.cp[fx2][0]].pos.y
  assert(y1 * y2 < 0, "alternateCurve must flip Bezier arc side on consecutive casts (y1=" .. y1 .. ", y2=" .. y2 .. ")")
  J.cleanup(m)
  assert(not particles.alive[fx1] and not particles.alive[fx2], "J.cleanup must terminate all active Blade Fury rings")

  -- =======================================================================
  -- (d) G4 Omnislash: genuine 4-charge pool, 20s recovery, invuln dash, gesture/SFX, Z.swap CD, cleanup
  -- =======================================================================
  assert(stepsAb:GetCooldown(1) == C.chargeRestoreTime, "wc_steps GetCooldown must return chargeRestoreTime (20s)")
  assert(Z.status(m):find("Omnislash 4/4"), "status must show Omnislash 4/4 initially (got " .. Z.status(m) .. ")")
  hero._pos = makeVec(0, 0, 128)
  foeA._pos = makeVec(300, 0, 128)
  foeB._pos = makeVec(550, 0, 128)
  foeC._pos = makeVec(0, 1000, 128)
  stepsAb._cursor = makeVec(900, 0, 128)
  local atkOmniBefore = #hero.attacks
  local gestureBefore = #gestureLog
  local omniSfxBefore = countSound(soundLog, "Hero_Juggernaut.OmniSlash")
  local atkSfxBefore = countSound(soundLog, "Hero_Juggernaut.Attack")
  local tCast1 = now
  stepsAb:OnSpellStart()
  assert(m.omniCharges == 3, "Cast 1 must leave 3 charges")
  assert(math.abs(m.omniNextRestoreAt - (tCast1 + C.chargeRestoreTime)) < 1e-4, "Cast 1 must start 20s charge timer")
  assert(math.abs(stepsAb:GetCooldownTimeRemaining() - C.dashGap) < 1e-4, "CD with remaining charges must be dashGap")
  assert(Z.status(m):find("Omnislash 3/4"), "status must show live 3/4 charges")
  local dashMod = hero:FindModifierByName("modifier_wc_dash")
  assert(dashMod ~= nil, "wc_steps must apply modifier_wc_dash during dash")
  local dashState = dashMod:CheckState()
  assert(dashState[MODIFIER_STATE_INVULNERABLE] == true and dashState[MODIFIER_STATE_NO_UNIT_COLLISION] == true, "modifier_wc_dash must grant invulnerability & phasing when omniInvuln=true")
  assert(#gestureLog == gestureBefore + 1 and gestureLog[#gestureLog].g == ACT_DOTA_ATTACK, "wc_steps must play ACT_DOTA_ATTACK gesture")
  assert(countSound(soundLog, "Hero_Juggernaut.OmniSlash") == omniSfxBefore + 1, "wc_steps must emit OmniSlash SFX")
  advance(0.30)
  assert(not hero:HasModifier("modifier_wc_dash"), "modifier_wc_dash must be removed after dash finishes")
  assert(#hero.attacks == atkOmniBefore + 2, "Dash must execute real PerformAttack slashes on both enemies along path once each (got " .. (#hero.attacks - atkOmniBefore) .. ")")
  assert(hero.attacks[atkOmniBefore + 1] == foeA and hero.attacks[atkOmniBefore + 2] == foeB, "Dash slashes must target foeA and foeB")
  assert(countSound(soundLog, "Hero_Juggernaut.Attack") == atkSfxBefore + 1, "Dash must emit Attack SFX once per dash on hit")

  -- Advance 12s (> old fake 7s window!) -> remaining 3 charges MUST NOT be wiped!
  advance(12.0)
  J.tick(m, Z.swap)
  assert(m.omniCharges == 3, "Remaining charges MUST NOT be wiped after >7s (got " .. tostring(m.omniCharges) .. ")")
  assert(Z.status(m):find("Omnislash 3/4 %(8с%)") or Z.status(m):find("Omnislash 3/4 %(7с%)") or Z.status(m):find("Omnislash 3/4 %(9с%)"), "status must show restore countdown (got " .. Z.status(m) .. ")")

  -- Consume charges 2, 3, 4
  stepsAb:OnSpellStart()
  advance(0.4)
  assert(m.omniCharges == 2, "Cast 2 must leave 2 charges")
  stepsAb:OnSpellStart()
  advance(0.4)
  assert(m.omniCharges == 1, "Cast 3 must leave 1 charge")
  stepsAb:OnSpellStart()
  assert(m.omniCharges == 0, "Cast 4 must leave 0 charges")
  local remAtZero = m.omniNextRestoreAt - now
  assert(remAtZero > 5.0 and remAtZero < 8.5, "Next restore should preserve earlier timer progress (got " .. remAtZero .. ")")
  assert(math.abs(stepsAb:GetCooldownTimeRemaining() - remAtZero) < 0.05, "At 0 charges CD must equal time until next charge restore")

  -- Cast 5 blocked at 0 charges
  assert(stepsAb:CastFilterResultLocation(makeVec(900, 0, 128)) == UF_FAIL_CUSTOM, "CastFilterResultLocation must block cast at 0 charges")
  local posAtZero = makeVec(hero._pos.x, hero._pos.y, hero._pos.z)
  local fxAtZero = #particles.created
  stepsAb:OnSpellStart()
  assert(m.omniCharges == 0 and #particles.created == fxAtZero and hero._pos.x == posAtZero.x, "OnSpellStart must block cast at 0 charges")

  -- Independent recovery: +1 every 20s until capped at 4
  advance(remAtZero + 0.1)
  J.tick(m, Z.swap)
  assert(m.omniCharges == 1, "1 charge must restore when timer hits (got " .. tostring(m.omniCharges) .. ")")
  advance(20.0)
  J.tick(m, Z.swap)
  assert(m.omniCharges == 2, "2nd charge must restore 20s later")
  advance(60.0)
  J.tick(m, Z.swap)
  assert(m.omniCharges == 4 and m.omniNextRestoreAt == nil, "Charges must cap at 4 with nil timer")

  -- Z.swap cooldown preservation
  dashAb:StartCooldown(14.0)
  Z.swap(hero, "juggernaut_blade_fury", "wc_dash", false)
  assert(math.abs(furyBase:GetCooldownTimeRemaining() - 14.0) < 1e-4, "Z.swap OFF must preserve remaining CD on base ability")
  advance(5.0)
  Z.swap(hero, "juggernaut_blade_fury", "wc_dash", true)
  assert(math.abs(dashAb:GetCooldownTimeRemaining() - 9.0) < 1e-4, "Z.swap ON must preserve remaining CD on gift ability")

  -- Counterattack fires against last engaged target even when GetAttackTarget() is nil on the hit frame, without altering Sharpness!
  hero._pos = makeVec(0, 0, 128)
  foeA._pos = makeVec(120, 0, 128)
  hero._attackTarget = nil
  m.stance = 1
  m.counter = -1
  J.landed(m, { attacker = hero, target = foeA, record = 499 })
  local chainEng = m.chain
  local focusEng = m.focus
  local atkEngBefore = #hero.attacks
  J.landed(m, { attacker = foeA, target = hero, record = 4990 })
  assert(#hero.attacks == atkEngBefore + 1, "Counterattack must fire against lastEngagedTarget when GetAttackTarget() is nil")
  assert(m.chain == chainEng and m.focus == focusEng, "Counterattack via lastEngagedTarget must NOT mutate Sharpness")

  -- wc_steps clamps destination to ArenaCfg.courtLimit()
  local ArenaCfg = require("winter.arena_cfg")
  hero._pos = makeVec(1500, 0, 128)
  stepsAb._cursor = makeVec(5000, 0, 128)
  stepsAb:OnSpellStart()
  advance(0.30)
  assert(hero._pos.x <= ArenaCfg.courtLimit() + 1e-3, "wc_steps must clamp dash destination inside courtLimit (got " .. tostring(hero._pos.x) .. ")")
  hero._pos = makeVec(0, 0, 128)
  stepsAb._cursor = makeVec(900, 0, 128)
  m.omniCharges = 4
  m.omniNextRestoreAt = nil

  -- RT Part 2 MINOR #6a: PerformAttack returning false must trigger fallback X.hurt damage
  local origPerfAtk = hero.PerformAttack
  hero.PerformAttack = function() return false end
  local dmgBeforeFalseAtk = #damageLog
  hero._pos = makeVec(0, 0, 128)
  foeA._pos = makeVec(200, 0, 128)
  stepsAb._cursor = makeVec(900, 0, 128)
  m.omniCharges = 4
  m.omniNextRestoreAt = nil
  stepsAb:OnSpellStart()
  advance(0.30)
  assert(#damageLog > dmgBeforeFalseAtk, "wc_steps must trigger fallback X.hurt when PerformAttack returns false")
  hero.PerformAttack = origPerfAtk
  hero._pos = makeVec(0, 0, 128)
  foeA._pos = makeVec(200, 0, 128)
  stepsAb._cursor = makeVec(900, 0, 128)
  m.omniCharges = 4
  m.omniNextRestoreAt = nil

  -- Full J.cleanup mid-flight of BOTH Blade Fury ring AND Omnislash dash + Sharpness modifier
  J.landed(m, { attacker = hero, target = foeA, record = 500 })
  J.landed(m, { attacker = hero, target = foeB, record = 501 })
  J.landed(m, { attacker = hero, target = foeC, record = 502 })
  assert(hero:HasModifier("modifier_wc_series"), "Precondition: modifier_wc_series active")
  dashAb:OnSpellStart()
  local cleanFuryFx = particles.created[#particles.created].id
  stepsAb:OnSpellStart()
  local cleanOmniFx = particles.created[#particles.created].id
  assert(hero:HasModifier("modifier_wc_dash"), "Precondition: modifier_wc_dash active")
  assert(particles.unreleased[cleanFuryFx] and particles.unreleased[cleanOmniFx], "Precondition: both persistent FX active and unreleased before cleanup")
  local clearCallsBeforeCleanup = clearSpaceCalls
  Z.cleanup(m)
  local unreleasedAfterCleanup = 0
  for _ in pairs(particles.unreleased) do unreleasedAfterCleanup = unreleasedAfterCleanup + 1 end
  assert(unreleasedAfterCleanup == 0, "J.cleanup must release all persistent particles (left " .. unreleasedAfterCleanup .. ")")
  assert(particles.destroyed[cleanFuryFx] and particles.destroyed[cleanOmniFx], "J.cleanup must DestroyParticle both active Blade Fury and Omnislash FX")
  assert(not hero:HasModifier("modifier_wc_dash"), "J.cleanup must remove modifier_wc_dash")
  assert(not hero:HasModifier("modifier_wc_series"), "J.cleanup must remove modifier_wc_series")
  assert(m.sword == nil and m.furies == nil and m.omniDashes == nil and m.omniCharges == nil and m.omniNextRestoreAt == nil and m.chain == 0 and m.focus == nil, "J.cleanup must clear all runtime fields")
  advance(6.0)
  assert(clearSpaceCalls == clearCallsBeforeCleanup, "Stopped dash timer must not call FindClearSpaceForUnit after J.cleanup")

  print("[Winter] juggernaut R7 checks passed")
 end)

 restore()
 if not ok then error(err, 0) end
end

return { run = run }
