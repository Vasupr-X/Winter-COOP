-- Self-contained Lua 5.1/LuaJIT black-box behavioral test suite for Package 6 Track 6B-1:
-- Brewmaster Cyclic Active Ultimate R (Earth Hurl Boulder, Fire Fury, Storm 4-way Tornado, Void Scepter Vector Pull).
-- Exposes: return { run = function() ... end } and supports direct CLI execution.
-- Strictly restores all _G and package.loaded state on exit.

local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-3)
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __mul = function(a, s)
   if type(a) == "number" then return makeVec(a * s.x, a * s.y, a * s.z) end
   return makeVec(a.x * s, a.y * s, a.z * s)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function dot2(a, b)
 local la = math.sqrt(a.x * a.x + a.y * a.y)
 local lb = math.sqrt(b.x * b.x + b.y * b.y)
 if la < 1e-6 or lb < 1e-6 then return 0 end
 return (a.x * b.x + a.y * b.y) / (la * lb)
end

local function runSuite()
 local now = 100.0
 local nextEntIdx = 1
 local nextFxId = 1
 local allUnits = {}
 local damageLog = {}
 local sounds = {}
 local trackingProjs = {}
 local linearProjs = {}
 local linkedMods = {}
 local precachedParticles = {}
 local precachedSounds = {}
 local fxCreated = {}
 local fxDestroyed = {}
 local fxReleased = {}
 local fxActive = {}
 local thinks = {}
 local swaps = {}
 local blockedPredicate = nil
 local groundHeightFn = function() return -128 end

 local function resetFxLogs()
  fxCreated, fxDestroyed, fxReleased, fxActive = {}, {}, {}, {}
 end

 local function countActiveFx()
  local c = 0
  for _, v in pairs(fxActive) do if v then c = c + 1 end end
  return c
 end

 local function makeMod(name, parent, caster, ability, kv)
  local dur = (kv and tonumber(kv.duration)) or -1
  local mod = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _duration = dur,
   _kv = kv,
   _stacks = 0,
   _interval = nil,
   _null = false,
   _hController = false,
   _vController = false,
  }
  local cls = _G[name]
  if type(cls) == "table" then
   setmetatable(mod, { __index = cls })
  end
  function mod:IsNull() return self._null end
  function mod:GetName() return self._name end
  function mod:GetParent() return self._parent end
  function mod:GetCaster() return self._caster end
  function mod:GetAbility() return self._ability end
  function mod:GetStackCount() return self._stacks end
  function mod:SetStackCount(n) self._stacks = n end
  function mod:GetRemainingTime() return self._duration end
  function mod:StartIntervalThink(dt) self._interval = dt end
  function mod:ApplyHorizontalMotionController()
   if self._parent and self._parent._hBusy then return false end
   self._hController = true
   if self._parent then self._parent._hBusy = true end
   return true
  end
  function mod:ApplyVerticalMotionController()
   if self._parent and self._parent._vBusy then return false end
   self._vController = true
   if self._parent then self._parent._vBusy = true end
   return true
  end
  function mod:Destroy()
   if self._null then return end
   if self.OnDestroy then self:OnDestroy() end
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
   if self._hController and self._parent then
    self._parent._hBusy = false
    self._hController = false
   end
   if self._vController and self._parent then
    self._parent._vBusy = false
    self._vController = false
   end
   self._null = true
  end
  return mod
 end

 local function makeAbility(name, level, owner, opts)
  opts = opts or {}
  local cls = _G[name]
  local ab = {
   _name = name,
   _level = level or 1,
   _caster = owner,
   _hidden = opts.hidden == true,
   _activated = opts.activated ~= false,
   _cdRem = opts.cdRem or 0,
   _cdStartedAt = now,
   _cursorTarget = nil,
   _cursorPos = makeVec(0, 0, -128),
   _null = false,
  }
  if type(cls) == "table" then
   setmetatable(ab, { __index = cls })
  end
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:SetHidden(b) self._hidden = (b == true) end
  function ab:IsHidden() return self._hidden end
  function ab:SetActivated(b) self._activated = (b == true) end
  function ab:IsActivated() return self._activated end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:StartCooldown(d)
   self._cdRem = math.max(0, tonumber(d) or 0)
   self._cdStartedAt = now
  end
  function ab:EndCooldown()
   self._cdRem = 0
   self._cdStartedAt = now
  end
  function ab:GetCooldownTimeRemaining()
   local elapsed = math.max(0, now - (self._cdStartedAt or now))
   return math.max(0, (self._cdRem or 0) - elapsed)
  end
  function ab:IsCooldownReady()
   return self:GetCooldownTimeRemaining() <= 0
  end
  return ab
 end

 local function makeUnit(unitName, team, pos, opts)
  opts = opts or {}
  local idx = nextEntIdx
  nextEntIdx = nextEntIdx + 1
  local u = {
   _idx = idx,
   _unitName = unitName,
   _team = team,
   _pos = pos and makeVec(pos.x, pos.y, pos.z) or makeVec(0, 0, -128),
   _fwd = opts.fwd or makeVec(1, 0, 0),
   _ang = makeVec(0, 0, 0),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or opts.hp or 1000,
   _alive = true,
   _null = false,
   _scepter = opts.scepter == true,
   _magicImmune = opts.magicImmune == true,
   _mods = {},
   _abilities = {},
   _slots = {},
   _hBusy = false,
   _vBusy = false,
   boss = opts.boss == true,
   winterBoss = opts.winterBoss == true,
  }
  function u:entindex() return self._idx end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:GetUnitName() return self._unitName end
  function u:GetTeamNumber() return self._team end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(v) self._fwd = makeVec(v.x, v.y, v.z) end
  function u:GetAnglesAsVector() return makeVec(self._ang.x, self._ang.y, self._ang.z) end
  function u:SetAngles(p, y, r) self._ang = makeVec(p, y, r) end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetHealth(h) self._hp = math.max(0, math.min(self._maxHp, h)) end
  function u:HasScepter() return self._scepter end
  function u:IsMagicImmune() return self._magicImmune end
  function u:IsBoss() return self.boss or self.winterBoss end
  function u:EmitSound(s) sounds[#sounds + 1] = { unit = self, sound = s } end
  function u:IsCurrentlyHorizontalMotionControlled() return self._hBusy end
  function u:IsCurrentlyVerticalMotionControlled() return self._vBusy end
  function u:RemoveHorizontalMotionController() self._hBusy = false end
  function u:RemoveVerticalMotionController() self._vBusy = false end
  function u:IsInvulnerable()
   for _, mod in pairs(self._mods) do
    if not mod._null and mod.CheckState then
     local st = mod:CheckState()
     if st and st[MODIFIER_STATE_INVULNERABLE] then return true end
    end
   end
   return false
  end
  function u:AddAbility(name)
   local existing = self._abilities[name]
   if existing then return existing end
   local ab = makeAbility(name, 0, self, { hidden = true, activated = false })
   self._abilities[name] = ab
   self._slots[#self._slots + 1] = name
   return ab
  end
  function u:FindAbilityByName(name)
   return self._abilities[name]
  end
  function u:SwapAbilities(aName, bName, aVis, bVis)
   local a = self._abilities[aName]
   local b = self._abilities[bName]
   assert(a and b, "SwapAbilities missing ability: " .. tostring(aName) .. " <-> " .. tostring(bName))
   local ai, bi
   for i, s in ipairs(self._slots) do
    if s == aName then ai = i end
    if s == bName then bi = i end
   end
   if ai and bi then
    self._slots[ai], self._slots[bi] = self._slots[bi], self._slots[ai]
   end
   a:SetHidden(not aVis)
   b:SetHidden(not bVis)
   swaps[#swaps + 1] = { a = aName, b = bName, aVis = aVis, bVis = bVis }
  end
  function u:AddNewModifier(caster, ability, name, kv)
   local existing = self._mods[name]
   if existing and not existing._null then
    if kv and kv.duration then existing._duration = tonumber(kv.duration) end
    if existing.OnRefresh then existing:OnRefresh(kv) end
    return existing
   end
   local mod = makeMod(name, self, caster, ability, kv)
   self._mods[name] = mod
   if mod.OnCreated then mod:OnCreated(kv) end
   return mod
  end
  function u:FindModifierByName(name)
   local mod = self._mods[name]
   if mod and not mod._null then return mod end
   return nil
  end
  function u:HasModifier(name)
   return self:FindModifierByName(name) ~= nil
  end
  function u:RemoveModifierByName(name)
   local mod = self._mods[name]
   if mod and not mod._null then mod:Destroy() end
  end
  allUnits[#allUnits + 1] = u
  return u
 end

 local savedG = {}
 local savedKeys = {
  "IsServer", "IsClient", "class", "Vector", "DoUniqueString",
  "LinkLuaModifier", "PrecacheResource", "GameRules", "ParticleManager",
  "ProjectileManager", "FindUnitsInRadius", "ApplyDamage", "GridNav",
  "GetGroundHeight", "GetGroundPosition", "FindClearSpaceForUnit",
  "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_HORIZONTAL", "LUA_MODIFIER_MOTION_VERTICAL",
  "MODIFIER_STATE_NO_UNIT_COLLISION", "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_INVULNERABLE",
  "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", "MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING",
  "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", "ACT_DOTA_FLAIL",
  "PATTACH_WORLDORIGIN", "PATTACH_ABSORIGIN_FOLLOW",
  "DOTA_UNIT_TARGET_TEAM_ENEMY", "DOTA_UNIT_TARGET_BASIC", "DOTA_UNIT_TARGET_HERO",
  "DOTA_UNIT_TARGET_FLAG_NONE", "FIND_CLOSEST", "DAMAGE_TYPE_MAGICAL",
  "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET", "DOTA_ABILITY_BEHAVIOR_AOE",
  "DOTA_ABILITY_BEHAVIOR_NO_TARGET", "DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
  "DOTA_ABILITY_BEHAVIOR_POINT", "DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING",
  "wc_brew_earth_boulder", "wc_brew_fire_fury", "wc_brew_storm_tornado", "wc_brew_void_pull",
  "modifier_wc_brew_fire_fury", "modifier_wc_brew_storm_cyclone", "modifier_wc_brew_void_pull",
 }
 for _, k in ipairs(savedKeys) do savedG[k] = rawget(_G, k) end
 local savedLoaded = {}
 for _, mn in ipairs({ "winter.brewmaster_cyclic", "winter.modifier_wc_brew_cyclic", "winter.arena_cfg" }) do
  savedLoaded[mn] = package.loaded[mn]
  package.loaded[mn] = nil
 end

 local function restoreGlobals()
  for _, k in ipairs(savedKeys) do rawset(_G, k, savedG[k]) end
  for mn, v in pairs(savedLoaded) do package.loaded[mn] = v end
 end

 local ok, err = pcall(function()
  local isServerFlag = true
  _G.IsServer = function() return isServerFlag end
  _G.IsClient = function() return not isServerFlag end
  _G.class = function(base) return setmetatable({}, base and { __index = base } or nil) end
  _G.Vector = makeVec
  local uniq = 0
  _G.DoUniqueString = function(p) uniq = uniq + 1; return tostring(p) .. "_" .. uniq end

  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
  _G.LUA_MODIFIER_MOTION_VERTICAL = 2
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 10
  _G.MODIFIER_STATE_STUNNED = 11
  _G.MODIFIER_STATE_INVULNERABLE = 12
  _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 20
  _G.MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING = 21
  _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 22
  _G.ACT_DOTA_FLAIL = 1500
  _G.PATTACH_WORLDORIGIN = 0
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
  _G.DOTA_UNIT_TARGET_BASIC = 1
  _G.DOTA_UNIT_TARGET_HERO = 2
  _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
  _G.FIND_CLOSEST = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
  _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
  _G.DOTA_ABILITY_BEHAVIOR_AOE = 32
  _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
  _G.DOTA_ABILITY_BEHAVIOR_IMMEDIATE = 2048
  _G.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING = 1024

  _G.LinkLuaModifier = function(name, file, motion)
   linkedMods[name] = { file = file, motion = motion }
  end
  _G.PrecacheResource = function(kind, path)
   if kind == "particle" then precachedParticles[path] = true end
   if kind == "soundfile" then precachedSounds[path] = true end
  end
  local modeEntity = {
   SetContextThink = function(_, id, fn, delay)
    thinks[#thinks + 1] = { id = id, fn = fn, at = now + (delay or 0) }
   end,
  }
  _G.GameRules = {
   GetGameTime = function() return now end,
   GetGameModeEntity = function() return modeEntity end,
  }
  _G.ParticleManager = {
   CreateParticle = function(_, path, attach, owner)
    local id = nextFxId
    nextFxId = nextFxId + 1
    fxCreated[#fxCreated + 1] = { id = id, path = path, attach = attach, owner = owner }
    fxActive[id] = path
    return id
   end,
   SetParticleControl = function() end,
   DestroyParticle = function(_, id)
    assert(fxDestroyed[id] == nil, "Double DestroyParticle on id " .. tostring(id))
    fxDestroyed[id] = true
    fxActive[id] = nil
   end,
   ReleaseParticleIndex = function(_, id)
    assert(fxReleased[id] == nil, "Double ReleaseParticleIndex on id " .. tostring(id))
    fxReleased[id] = true
    fxActive[id] = nil
   end,
  }
  _G.ProjectileManager = {
   CreateTrackingProjectile = function(_, opts)
    trackingProjs[#trackingProjs + 1] = opts
    return #trackingProjs
   end,
   CreateLinearProjectile = function(_, opts)
    linearProjs[#linearProjs + 1] = opts
    return #linearProjs
   end,
  }
  _G.FindUnitsInRadius = function(team, pos, _, radius, targetTeam)
   local out = {}
   for _, u in ipairs(allUnits) do
    if u:IsAlive() then
     local matchTeam = (targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY) and (u:GetTeamNumber() ~= team) or (u:GetTeamNumber() == team)
     if matchTeam then
      local dx = u._pos.x - pos.x
      local dy = u._pos.y - pos.y
      if math.sqrt(dx * dx + dy * dy) <= radius then
       out[#out + 1] = u
      end
     end
    end
   end
   return out
  end
  _G.ApplyDamage = function(info)
   damageLog[#damageLog + 1] = info
   if info.victim and info.victim:IsAlive() and not info.victim:IsInvulnerable() then
    local dmg = math.max(0, tonumber(info.damage) or 0)
    info.victim._hp = math.max(0, info.victim._hp - dmg)
    return dmg
   end
   return 0
  end
  _G.GridNav = {
   IsTraversable = function(_, p) return not (blockedPredicate and blockedPredicate(p)) end,
   IsBlocked = function(_, p) return blockedPredicate and blockedPredicate(p) or false end,
  }
  _G.GetGroundHeight = function(p) return groundHeightFn(p) end
  _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, groundHeightFn(p)) end
  _G.FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(p) end

  -- 1. Strict Client-VM load check for winter/modifier_wc_brew_cyclic.lua (ZERO server module pulls!)
  isServerFlag = false
  local savedRequire = _G.require
  local clientRequired = {}
  _G.require = function(modName)
   clientRequired[#clientRequired + 1] = modName
   error("Client VM must not call require(" .. tostring(modName) .. ")")
  end
  local okClient, errClient = pcall(function()
   return savedRequire("winter.modifier_wc_brew_cyclic")
  end)
  _G.require = savedRequire
  assert(okClient, "modifier_wc_brew_cyclic failed Client-VM load: " .. tostring(errClient))
  assert(#clientRequired == 0, "Client VM called require(): " .. tostring(clientRequired[1]))
  assert(type(modifier_wc_brew_fire_fury) == "table", "modifier_wc_brew_fire_fury missing on Client VM")
  assert(type(modifier_wc_brew_storm_cyclone) == "table", "modifier_wc_brew_storm_cyclone missing on Client VM")
  assert(type(modifier_wc_brew_void_pull) == "table", "modifier_wc_brew_void_pull missing on Client VM")
  assert(modifier_wc_brew_fire_fury.GetModifierMoveSpeedBonus_Percentage({}) == 20, "Fire MS bonus must be +20 on Client VM")
  assert(modifier_wc_brew_fire_fury.GetModifierStatusResistanceStacking({}) == 20, "Fire status resist must be +20 on Client VM")
  assert(modifier_wc_brew_fire_fury.CheckState({})[MODIFIER_STATE_NO_UNIT_COLLISION] == true, "Fire phase state missing")
  assert(#modifier_wc_brew_fire_fury.DeclareFunctions({}) == 2, "Fire DeclareFunctions mismatch")
  assert(modifier_wc_brew_storm_cyclone.GetOverrideAnimation({}) == ACT_DOTA_FLAIL, "Storm anim mismatch")
  assert(modifier_wc_brew_void_pull.GetOverrideAnimation({}) == ACT_DOTA_FLAIL, "Void anim mismatch")
  -- Calling server hooks on Client VM must cleanly no-op
  modifier_wc_brew_fire_fury.OnCreated({})
  modifier_wc_brew_storm_cyclone.OnCreated({})
  modifier_wc_brew_void_pull.OnCreated({})

  -- Switch to Server VM for full behavioral suite
  isServerFlag = true
  local ArenaCfg = require("winter.arena_cfg")
  local BrewCyclic = require("winter.brewmaster_cyclic")

  -- 2. Init & Precache checks
  BrewCyclic.init()
  assert(linkedMods["modifier_wc_brew_fire_fury"].file == "winter/modifier_wc_brew_cyclic")
  assert(linkedMods["modifier_wc_brew_fire_fury"].motion == LUA_MODIFIER_MOTION_NONE)
  assert(linkedMods["modifier_wc_brew_storm_cyclone"].motion == LUA_MODIFIER_MOTION_VERTICAL)
  assert(linkedMods["modifier_wc_brew_void_pull"].motion == LUA_MODIFIER_MOTION_HORIZONTAL)

  BrewCyclic.precache({})
  local assetCount = 0
  for _, p in pairs(BrewCyclic.ASSETS) do
   assetCount = assetCount + 1
   assert(precachedParticles[p], "Unprecached particle in BrewCyclic.ASSETS: " .. tostring(p))
  end
  assert(assetCount == 10, "Expected 10 BrewCyclic.ASSETS particles, got " .. assetCount)
  assert(precachedSounds["soundevents/game_sounds_heroes/game_sounds_invoker.vsndevts"], "Invoker sounds not precached")
  assert(precachedSounds["soundevents/game_sounds_heroes/game_sounds_brewmaster.vsndevts"], "Brewmaster sounds not precached")

  local function countVisibleCyclic(h)
   local vis = {}
   for _, name in ipairs(BrewCyclic.ALL_ABILITIES) do
    local ab = h:FindAbilityByName(name)
    if ab and not ab:IsHidden() then vis[#vis + 1] = name end
   end
   return vis
  end

  local function setupHero(hasScepter, splitLvl)
   local h = makeUnit("npc_dota_hero_brewmaster", 2, makeVec(0, 0, -128), { scepter = hasScepter, maxHp = 2000, hp = 2000 })
   local split = h:AddAbility("brewmaster_primal_split")
   split:SetLevel(splitLvl or 1)
   split:SetHidden(false)
   split:SetActivated(true)
   local m = { h = h, kind = "brewmaster", on = { 0, 0, 0, 1 } }
   h._mods["modifier_winter_gifts"] = setmetatable(m, {
    __index = { IsNull = function() return false end, GetName = function() return "modifier_winter_gifts" end },
   })
   return h, m, split
  end

  -- 3. Cycle WITHOUT Scepter: Earth -> Fire -> Storm -> Earth (3 stages, Void never appears)
  local h, m, split = setupHero(false, 2)
  split:StartCooldown(135.0) -- passive Matryoshka cooldown MUST remain untouched
  assert(BrewCyclic.sync(m) == true)
  assert(split:IsHidden() and not split:IsActivated(), "Native Primal Split must be hidden & deactivated")
  assert(m.brewCycleActive == "wc_brew_earth_boulder")
  assert(h:FindAbilityByName("wc_brew_earth_boulder"):GetLevel() == 2)
  local vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_earth_boulder", "Only Earth should be visible initially")
  assert(approx(split:GetCooldownTimeRemaining(), 135.0, 0.1), "Passive Primal Split cooldown must be untouched")

  -- Earth -> Fire (with 20s shared CD)
  assert(BrewCyclic.advanceAndStartCooldown(h, "wc_brew_earth_boulder") == true)
  vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_fire_fury", "After Earth, only Fire must be visible")
  assert(approx(h:FindAbilityByName("wc_brew_fire_fury"):GetCooldownTimeRemaining(), 20.0, 0.05), "Fire must start 20s shared CD")

  -- Simulate passive Matryoshka shell transition 5s later (15s remaining CD)
  now = now + 5.0
  m.shellState = { index = 1 }
  BrewCyclic.sync(m)
  assert(approx(h:FindAbilityByName("wc_brew_fire_fury"):GetCooldownTimeRemaining(), 15.0, 0.05), "Shell entry must preserve 15s R CD")
  -- Shell unit triggers cast while shell active -> owner's cycle & CD advance cleanly
  local shellUnit = makeUnit("npc_dota_brewmaster_earth_2", 2, makeVec(0, 0, -128))
  shellUnit.wcBrewShell = true
  shellUnit.wcBrewOwner = h
  m.shellState = nil
  BrewCyclic.sync(m)
  assert(approx(h:FindAbilityByName("wc_brew_fire_fury"):GetCooldownTimeRemaining(), 15.0, 0.05), "Shell exit must preserve 15s R CD")
  assert(approx(split:GetCooldownTimeRemaining(), 130.0, 0.1), "Passive Primal Split CD must track independently")

  -- Fire -> Storm (via shellUnit owner resolution!)
  assert(BrewCyclic.advanceAndStartCooldown(shellUnit, "wc_brew_fire_fury") == true)
  vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_storm_tornado", "After Fire, only Storm must be visible")
  assert(approx(h:FindAbilityByName("wc_brew_storm_tornado"):GetCooldownTimeRemaining(), 20.0, 0.05), "Storm must start 20s shared CD")

  -- Storm -> Earth (without Scepter, Void NEVER appears!)
  assert(BrewCyclic.advanceAndStartCooldown(h, "wc_brew_storm_tornado") == true)
  vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_earth_boulder", "Without Scepter, Storm must wrap directly to Earth")
  assert(h:FindAbilityByName("wc_brew_void_pull") == nil, "Void must never be granted without Scepter")

  -- Gift 4 OFF restores native brewmaster_primal_split
  m.on[4] = 0
  BrewCyclic.sync(m)
  assert(not split:IsHidden() and split:IsActivated(), "Gift 4 OFF must restore native Primal Split")
  assert(#countVisibleCyclic(h) == 0, "All cyclic abilities must be hidden when Gift 4 is OFF")

  -- Re-enable Gift 4 while shared CD still active (~15s remaining)
  now = now + 5.0
  m.on[4] = 1
  BrewCyclic.sync(m)
  assert(approx(h:FindAbilityByName("wc_brew_earth_boulder"):GetCooldownTimeRemaining(), 15.0, 0.05), "Re-enabling Gift 4 must preserve active shared CD")

  -- 4. Cycle WITH Scepter: Earth -> Fire -> Storm -> Void -> Earth; drop Scepter on Void -> clamps to Earth
  h._scepter = true
  m.brewCycleIdx = 3
  m.brewCycleActive = "wc_brew_earth_boulder"
  BrewCyclic.sync(m)
  assert(m.brewCycleActive == "wc_brew_storm_tornado")
  assert(BrewCyclic.advanceAndStartCooldown(h, "wc_brew_storm_tornado") == true)
  vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_void_pull", "With Scepter, Storm must advance to Void")
  assert(approx(h:FindAbilityByName("wc_brew_void_pull"):GetCooldownTimeRemaining(), 20.0, 0.05), "Void must start 20s shared CD")

  -- Drop Scepter while on Void -> MUST clamp back to Earth
  h._scepter = false
  BrewCyclic.sync(m)
  vis = countVisibleCyclic(h)
  assert(#vis == 1 and vis[1] == "wc_brew_earth_boulder", "Dropping Scepter on Void must clamp back to Earth")
  assert(m.brewCycleIdx == 1, "Index must clamp to 1")

  -- Level sync upward from active cyclic ability to hidden Primal Split
  h:FindAbilityByName("wc_brew_earth_boulder"):SetLevel(3)
  BrewCyclic.sync(m)
  assert(split:GetLevel() == 3, "Leveling active cyclic ability must sync hidden Primal Split level")

  -- 5. Stage 1 — Earth Hurl Boulder (tracking proj, 250u AoE, 120/180/240 dmg, 1.6s stun)
  allUnits = { h }
  damageLog, trackingProjs = {}, {}
  resetFxLogs()
  local eIn = makeUnit("npc_creep", 3, makeVec(500, 240, -128), { hp = 1000, maxHp = 1000 })
  local eOut = makeUnit("npc_creep", 3, makeVec(500, 270, -128), { hp = 1000, maxHp = 1000 })
  local eMain = makeUnit("npc_creep", 3, makeVec(500, 0, -128), { hp = 1000, maxHp = 1000 })
  local earthAb = h:FindAbilityByName("wc_brew_earth_boulder")
  earthAb:SetLevel(2)
  earthAb._cursorTarget = eMain
  earthAb:OnSpellStart()
  assert(#trackingProjs == 1, "Earth must spawn 1 tracking projectile")
  assert(trackingProjs[1].EffectName == BrewCyclic.ASSETS.earthBoulderFx)
  assert(trackingProjs[1].iMoveSpeed == 800)
  assert(earthAb:GetAOERadius() == 250)
  -- Disjoint (nil target) must fizzle cleanly
  earthAb:OnProjectileHit(nil, makeVec(500, 0, -128))
  assert(#damageLog == 0, "Disjointed Earth boulder must not damage")
  -- Actual hit at (500, 0)
  earthAb:OnProjectileHit(eMain, makeVec(500, 0, -128))
  assert(eMain._hp == 820, "Earth lvl 2 must deal 180 dmg to primary target")
  assert(eIn._hp == 820, "Earth lvl 2 must hit enemy at 240u (inside 250u AoE)")
  assert(eOut._hp == 1000, "Earth lvl 2 must miss enemy at 270u (outside 250u AoE)")
  assert(eIn:HasModifier("modifier_stunned") and approx(eIn:FindModifierByName("modifier_stunned")._duration, 1.6))
  assert(not eOut:HasModifier("modifier_stunned"))
  assert(countActiveFx() == 0, "Earth explode FX must be released immediately")

  -- 6. Stage 2 — Fire Fury (10s, Phase, +20% MS, +20% status resist, 220u burn aura, clean FX destroy)
  allUnits = { h }
  damageLog = {}
  resetFxLogs()
  local fIn = makeUnit("npc_creep", 3, makeVec(200, 0, -128), { hp = 1000, maxHp = 1000 })
  local fOut = makeUnit("npc_creep", 3, makeVec(250, 0, -128), { hp = 1000, maxHp = 1000 })
  h:SetAbsOrigin(makeVec(0, 0, -128))
  local fireAb = h:FindAbilityByName("wc_brew_fire_fury")
  fireAb:SetLevel(3)
  fireAb:OnSpellStart()
  local fMod = h:FindModifierByName("modifier_wc_brew_fire_fury")
  assert(fMod ~= nil, "Fire modifier must be applied to Brewmaster")
  assert(approx(fMod._duration, 10.0), "Fire duration must be 10.0s")
  assert(fMod:CheckState()[MODIFIER_STATE_NO_UNIT_COLLISION] == true, "Fire must grant phased movement")
  assert(fMod:GetModifierMoveSpeedBonus_Percentage() == 20, "Fire must grant +20% MS")
  assert(fMod:GetModifierStatusResistanceStacking() == 20, "Fire must grant +20% status resistance")
  assert(countActiveFx() == 2, "Fire must track exactly 2 persistent FX (owner flame + ground ring)")
  -- Tick burn aura
  fMod:OnIntervalThink()
  assert(fIn._hp == 920, "Fire lvl 3 must deal 80 dmg to enemy at 200u (inside 220u)")
  assert(fOut._hp == 1000, "Fire lvl 3 must ignore enemy at 250u (outside 220u)")
  assert(countActiveFx() == 2, "Fire per-hit child FX must be released immediately")
  -- Refresh must not leak duplicate persistent FX
  fMod:OnRefresh({ dps = 80, radius = 220 })
  assert(countActiveFx() == 2, "Fire OnRefresh must not leak duplicate FX")
  -- Destroy must release ALL tracked FX
  fMod:Destroy()
  assert(countActiveFx() == 0, "Fire OnDestroy must leave 0 active FX")

  -- 7. Stage 3 — Storm 4-way Half-Range Invoker Tornado (0/90/180/270 deg, 750/975/1200 range)
  allUnits = { h }
  damageLog = {}
  resetFxLogs()
  local stormAb = h:FindAbilityByName("wc_brew_storm_tornado")
  local expectedRanges = { 750, 975, 1200 }
  for lvl = 1, 3 do
   linearProjs = {}
   stormAb:SetLevel(lvl)
   stormAb._cursorPos = makeVec(300, 400, -128) -- non-axis-aligned aim vector
   stormAb:OnSpellStart()
   assert(#linearProjs == 4, "Storm must spawn exactly 4 linear projectiles")
   local dirs = {}
   for i = 1, 4 do
    assert(linearProjs[i].EffectName == BrewCyclic.ASSETS.stormTornadoFx)
    assert(linearProjs[i].fDistance == expectedRanges[lvl], "Storm lvl " .. lvl .. " range mismatch")
    assert(linearProjs[i].fStartRadius == 200 and linearProjs[i].fEndRadius == 200)
    assert(approx(linearProjs[i].vVelocity:Length2D(), 1000, 0.1), "Storm speed must be 1000")
    dirs[i] = linearProjs[i].vVelocity
   end
   assert(approx(dot2(dirs[1], dirs[2]), 0, 1e-4), "Tornado 0 vs 90 must be orthogonal")
   assert(approx(dot2(dirs[1], dirs[3]), -1, 1e-4), "Tornado 0 vs 180 must be opposite")
   assert(approx(dot2(dirs[1], dirs[4]), 0, 1e-4), "Tornado 0 vs 270 must be orthogonal")
  end

  -- Normal enemy cyclone lift + ground restore + landing damage (level 3: 2.2s, 280 dmg)
  local sVictim = makeUnit("npc_creep", 3, makeVec(300, 0, -128), { hp = 1000, maxHp = 1000 })
  local hitRet = stormAb:OnProjectileHit(sVictim, sVictim:GetAbsOrigin())
  assert(hitRet == false, "Linear tornado must pierce (return false)")
  local cMod = sVictim:FindModifierByName("modifier_wc_brew_storm_cyclone")
  assert(cMod ~= nil, "Normal enemy must receive cyclone modifier")
  assert(approx(cMod._duration, 2.2), "Storm lvl 3 lift duration must be 2.2s")
  assert(sVictim:IsInvulnerable(), "Cycloned enemy must be invulnerable while airborne")
  assert(cMod:CheckState()[MODIFIER_STATE_STUNNED] == true)
  assert(cMod:CheckState()[MODIFIER_STATE_NO_UNIT_COLLISION] == true)
  assert(countActiveFx() == 1, "Cyclone must track 1 active particle")
  -- Rise to apex (~240u above groundZ=-128 -> z=112)
  local maxZ = -999
  for _ = 1, 11 do
   cMod:UpdateVerticalMotion(sVictim, 0.1)
   if sVictim._pos.z > maxZ then maxZ = sVictim._pos.z end
  end
  assert(maxZ >= 100 and maxZ <= 130, "Cyclone apex should hover ~240u above -128 (got " .. maxZ .. ")")
  -- Finish landing
  for _ = 1, 12 do
   if sVictim:HasModifier("modifier_wc_brew_storm_cyclone") then
    cMod:UpdateVerticalMotion(sVictim, 0.1)
   end
  end
  assert(not sVictim:HasModifier("modifier_wc_brew_storm_cyclone"), "Cyclone must self-destroy on landing")
  assert(approx(sVictim._pos.z, -128, 1e-2), "Cyclone landing must restore ground Z")
  assert(sVictim._hp == 720, "Storm lvl 3 must deal 280 landing damage (got HP " .. sVictim._hp .. ")")
  assert(countActiveFx() == 0, "Cyclone FX must be destroyed & released on landing")

  -- External dispel / interruption on cyclone must release FX cleanly without double-destroy
  local sDisp = makeUnit("npc_creep", 3, makeVec(200, 0, -128), { hp = 1000, maxHp = 1000 })
  resetFxLogs()
  stormAb:OnProjectileHit(sDisp, sDisp:GetAbsOrigin())
  assert(countActiveFx() == 1)
  local cDisp = sDisp:FindModifierByName("modifier_wc_brew_storm_cyclone")
  cDisp:OnVerticalMotionInterrupted()
  assert(countActiveFx() == 0, "Interrupted cyclone must release FX cleanly")
  assert(sDisp._hp == 1000, "Interrupted cyclone must not apply landing damage")

  -- Boss takes damage directly without cyclone lift and without 4x duplicate hits in 1 cast
  local sBoss = makeUnit("npc_boss", 3, makeVec(50, 0, -128), { hp = 2000, maxHp = 2000, boss = true })
  stormAb:OnProjectileHit(sBoss, sBoss:GetAbsOrigin())
  stormAb:OnProjectileHit(sBoss, sBoss:GetAbsOrigin())
  assert(not sBoss:HasModifier("modifier_wc_brew_storm_cyclone"), "Boss must NOT be lifted into cyclone")
  assert(sBoss._hp == 1720, "Boss must take 280 damage once per Storm cast (got HP " .. sBoss._hp .. ")")

  -- 8. Stage 4 — Void Scepter 300 AoE Vector Pull clamped to ArenaCfg bounds
  h._scepter = true
  m.brewCycleIdx = 3
  BrewCyclic.sync(m)
  BrewCyclic.advanceAndStartCooldown(h, "wc_brew_storm_tornado")
  local voidAb = h:FindAbilityByName("wc_brew_void_pull")
  assert(voidAb ~= nil and voidAb:GetAOERadius() == 300)
  allUnits = { h }
  damageLog = {}
  resetFxLogs()
  local lim = ArenaCfg.courtLimit()
  local vIn = makeUnit("npc_creep", 3, makeVec(lim - 100, 290, -128), { hp = 1000, maxHp = 1000 })
  local vOut = makeUnit("npc_creep", 3, makeVec(lim - 100, 320, -128), { hp = 1000, maxHp = 1000 })
  local vBoss = makeUnit("npc_boss", 3, makeVec(lim - 100, 0, -128), { hp = 2000, maxHp = 2000, boss = true })
  h:SetAbsOrigin(makeVec(lim - 500, 0, -128))
  voidAb:SetLevel(1)
  voidAb._cursorPos = makeVec(lim - 100, 0, -128)
  -- Store vector pulling +X (past ArenaCfg boundary -> MUST clamp!)
  h.wcVectors = {
   wc_brew_void_pull = { pos = makeVec(lim + 300, 0, -128), at = now },
  }
  voidAb:OnSpellStart()
  assert(h.wcVectors["wc_brew_void_pull"] == nil, "Void must consume stored vector")
  assert(vIn._hp == 880, "Void lvl 1 must deal 120 dmg to enemy at 290u (inside 300u AoE)")
  assert(vOut._hp == 1000, "Void lvl 1 must miss enemy at 320u (outside 300u AoE)")
  assert(vBoss._hp == 1880, "Void lvl 1 must damage boss")
  assert(not vBoss:HasModifier("modifier_wc_brew_void_pull"), "Void must NOT displace boss")
  assert(countActiveFx() == 0, "Void burst FX must be released immediately")
  local pMod = vIn:FindModifierByName("modifier_wc_brew_void_pull")
  assert(pMod ~= nil, "Normal enemy inside 300u must receive void pull modifier")
  for _ = 1, 10 do
   if vIn:HasModifier("modifier_wc_brew_void_pull") then
    pMod:UpdateHorizontalMotion(vIn, 0.05)
   end
  end
  assert(not vIn:HasModifier("modifier_wc_brew_void_pull"), "Void pull must complete & destroy cleanly")
  assert(vIn._pos.x <= lim + 1e-3, "Void pull MUST clamp strictly inside ArenaCfg.courtLimit (" .. vIn._pos.x .. " > " .. lim .. ")")
  assert(vIn._pos.x > lim - 100, "Void pull must displace enemy along +X vector")

  -- Also verify unobstructed interior vector pull along arbitrary vector (+Y) displaces exact ~320u
  local vMid = makeUnit("npc_creep", 3, makeVec(0, 0, -128), { hp = 1000, maxHp = 1000 })
  allUnits = { h, vMid }
  h:SetAbsOrigin(makeVec(-300, 0, -128))
  voidAb._cursorPos = makeVec(0, 0, -128)
  h.wcVectors = { wc_brew_void_pull = { pos = makeVec(0, 400, -128), at = now } }
  voidAb:OnSpellStart()
  local pMid = vMid:FindModifierByName("modifier_wc_brew_void_pull")
  assert(pMid ~= nil)
  for _ = 1, 10 do
   if vMid:HasModifier("modifier_wc_brew_void_pull") then
    pMid:UpdateHorizontalMotion(vMid, 0.05)
   end
  end
  assert(approx(vMid._pos.x, 0, 1.0) and approx(vMid._pos.y, 320, 2.0), "Void vector pull +Y must displace ~320u along +Y (got " .. vMid._pos.x .. "," .. vMid._pos.y .. ")")

  -- Stale vector (>1.5s old) must be ignored in favor of caster -> cursor (+X)
  local vStale = makeUnit("npc_creep", 3, makeVec(0, 0, -128), { hp = 1000, maxHp = 1000 })
  allUnits = { h, vStale }
  h.wcVectors = { wc_brew_void_pull = { pos = makeVec(0, 400, -128), at = now - 3.0 } }
  voidAb:OnSpellStart()
  local pStale = vStale:FindModifierByName("modifier_wc_brew_void_pull")
  assert(pStale ~= nil)
  for _ = 1, 10 do
   if vStale:HasModifier("modifier_wc_brew_void_pull") then
    pStale:UpdateHorizontalMotion(vStale, 0.05)
   end
  end
  assert(approx(vStale._pos.x, 320, 2.0) and approx(vStale._pos.y, 0, 1.0), "Stale vector must fall back to caster->cursor (+X)")

  -- GridNav obstacle halts Void displacement safely before the wall
  local vWall = makeUnit("npc_creep", 3, makeVec(0, 0, -128), { hp = 1000, maxHp = 1000 })
  allUnits = { h, vWall }
  blockedPredicate = function(p) return p.x >= 120 end
  voidAb:OnSpellStart()
  local pWall = vWall:FindModifierByName("modifier_wc_brew_void_pull")
  assert(pWall ~= nil)
  for _ = 1, 10 do
   if vWall:HasModifier("modifier_wc_brew_void_pull") then
    pWall:UpdateHorizontalMotion(vWall, 0.05)
   end
  end
  blockedPredicate = nil
  assert(vWall._pos.x < 120, "Void pull must stop before blocked GridNav cell (got " .. vWall._pos.x .. ")")

  -- 8b. Verified L3 Void icon & sound contract (brewmaster_void_astral_pulse, never missing brewmaster_void_astral_pull)
  assert(voidAb:GetAbilityTextureName() == "brewmaster_void_astral_pulse",
   "wc_brew_void_pull icon must be confirmed brewmaster_void_astral_pulse, got " .. tostring(voidAb:GetAbilityTextureName()))
  assert(modifier_wc_brew_void_pull and modifier_wc_brew_void_pull:GetTexture() == "brewmaster_void_astral_pulse",
   "modifier_wc_brew_void_pull icon must be confirmed brewmaster_void_astral_pulse")

  -- 9. Cleanup restores native Primal Split and clears active Fire FX
  resetFxLogs()
  fireAb:OnSpellStart()
  assert(h:HasModifier("modifier_wc_brew_fire_fury"))
  assert(countActiveFx() == 2)
  BrewCyclic.cleanup(m)
  assert(not h:HasModifier("modifier_wc_brew_fire_fury"), "Cleanup must remove Fire modifier")
  assert(countActiveFx() == 0, "Cleanup must leave 0 active FX")
  assert(not split:IsHidden() and split:IsActivated(), "Cleanup must restore native Primal Split")
  assert(#countVisibleCyclic(h) == 0, "Cleanup must hide all cyclic abilities")
  assert(m.brewCycleActive == nil and m.brewCycleCdUntil == nil and m.brewCycleIdx == nil)
 end)

 restoreGlobals()
 if not ok then error(err, 0) end
 return true
end

if debug and not pcall(debug.getlocal, 4, 1) then
 -- Direct CLI execution support
 local src = (arg and arg[0] or ""):gsub("\\", "/")
 local vscripts = src:match("^(.*)/winter/[^/]+$")
 if vscripts then
  package.path = vscripts .. "/?.lua;" .. package.path
 end
 runSuite()
 print("[PASS] check_pkg6_brewmaster_r")
end

return { run = runSuite }
