-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Batrider technical fixes.
-- Exposes: return { run = function() ... end }
-- Strictly restores all _G and package.loaded state on exit.
local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-4)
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

local function runSuite()
 local now = 100.0
 local nextEntIdx = 1
 local nextFxId = 1
 local timers = {}
 local damageLog = {}
 local activeParticles = {}
 local particleHistory = {}
 local oilFireCreates = 0
 local doubleDestroyed = {}
 local activeProps = {}
 local doubleRemovedProps = {}
 local clearSpaceCalls = {}
 local allUnits = {}
 local entMap = {}
 local blockedFn = function() return false end
 local heightFn = function() return 128 end

 local function countTable(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
 end

 local function makeMod(name, parent, caster, ability, duration)
  local mod = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _duration = duration,
   _createdAt = now,
   _stacks = 0,
   _null = false,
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
  function mod:IncrementStackCount() self._stacks = (self._stacks or 0) + 1 end
  function mod:SetDuration(d)
   self._duration = d
   self._createdAt = now
  end
  function mod:GetRemainingTime()
   if not self._duration or self._duration < 0 then return -1 end
   return math.max(0, self._duration - (now - (self._createdAt or now)))
  end
  function mod:GetElapsedTime() return now - (self._createdAt or now) end
  function mod:Destroy()
   self._null = true
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
  end
  return mod
 end

 local function makeAbility(name, level, specials, opts)
  opts = opts or {}
  local ab = {
   _name = name,
   _level = level or 1,
   _specials = specials or {},
   _cd = opts.cd or 0,
   _cdRem = opts.cdRem or 0,
   _mana = opts.mana or 0,
   _hidden = opts.hidden or false,
   _activated = opts.activated ~= false,
   _toggle = opts.toggle or false,
   _caster = opts.caster,
   _cursorPos = opts.cursorPos or makeVec(0, 0, 128),
   _cursorTarget = opts.cursorTarget,
   _spellStarts = 0,
   _null = false,
   BaseClass = {
    GetCooldown = function() return opts.cd or 0 end,
    GetManaCost = function() return opts.mana or 0 end,
    GetCastRange = function() return opts.castRange or 0 end,
   },
  }
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCooldown() return self._cd end
  function ab:GetManaCost() return self._mana end
  function ab:GetCooldownTimeRemaining() return self._cdRem end
  function ab:IsCooldownReady() return self._cdRem <= 0 end
  function ab:StartCooldown(d) self._cdRem = d end
  function ab:EndCooldown() self._cdRem = 0 end
  function ab:RefundManaCost() end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(b) self._hidden = b end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(b) self._activated = b end
  function ab:GetToggleState() return self._toggle end
  function ab:ToggleAbility()
   self._toggle = not self._toggle
   if self.OnToggle then self:OnToggle() end
  end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:OnSpellStart() self._spellStarts = self._spellStarts + 1 end
  return ab
 end

 local function makeUnit(unitName, team, pos, opts)
  opts = opts or {}
  local idx = nextEntIdx
  nextEntIdx = nextEntIdx + 1
  local u = {
   _idx = idx,
   _name = unitName,
   _team = team,
   _pos = pos or makeVec(0, 0, 128),
   _fwd = opts.fwd or makeVec(1, 0, 0),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or 1000,
   _alive = opts.alive ~= false,
   _null = false,
   _mods = {},
   _abilities = {},
   _slots = {},
   winterFoe = opts.winterFoe or false,
   boss = opts.boss or false,
  }
  function u:IsNull() return self._null end
  function u:entindex() return self._idx end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:SetAngles() end
  function u:GetForwardVector() return self._fwd end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:IsAlive() return not self._null and self._alive and self._hp > 0 end
  function u:IsRealHero() return opts.isHero == true end
  function u:IsIllusion() return false end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:EmitSound() end
  function u:HasModifier(name) return self._mods[name] ~= nil end
  function u:FindModifierByName(name) return self._mods[name] end
  function u:AddNewModifier(caster, ab, name, kv)
   local mod = makeMod(name, self, caster, ab, kv and kv.duration or -1)
   self._mods[name] = mod
   if mod.OnCreated then mod:OnCreated(kv) end
   return mod
  end
  function u:RemoveModifierByName(name)
   local mod = self._mods[name]
   if mod then
    self._mods[name] = nil
    if mod.OnDestroy then mod:OnDestroy() end
    mod._null = true
   end
  end
  function u:AddAbility(name, level, specials, abOpts)
   local ab = makeAbility(name, level, specials, abOpts)
   ab._caster = self
   self._abilities[name] = ab
   self._slots[#self._slots + 1] = ab
   return ab
  end
  function u:FindAbilityByName(name) return self._abilities[name] end
  function u:GetAbilityByIndex(i) return self._slots[i + 1] end
  function u:SwapAbilities(n1, n2, show1, show2)
   local i1, i2
   for i, ab in ipairs(self._slots) do
    if ab:GetAbilityName() == n1 then i1 = i end
    if ab:GetAbilityName() == n2 then i2 = i end
   end
   if i1 and i2 then
    self._slots[i1], self._slots[i2] = self._slots[i2], self._slots[i1]
   end
   local a1, a2 = self._abilities[n1], self._abilities[n2]
   if a1 then a1:SetHidden(not show1) end
   if a2 then a2:SetHidden(not show2) end
  end
  entMap[idx] = u
  allUnits[#allUnits + 1] = u
  return u
 end

 local function advance(dt, step)
  step = step or 0.02
  local target = now + dt
  while now < target - 1e-9 do
   local nextDue = target
   for id, t in pairs(timers) do
    if t.at < nextDue then nextDue = t.at end
   end
   if nextDue > target then nextDue = target end
   now = nextDue
   local function expireMods()
    for _, u in ipairs(allUnits) do
     if not u._null then
      local expired = {}
      for name, mod in pairs(u._mods) do
       if mod._duration and mod._duration >= 0 and (now - (mod._createdAt or now)) >= mod._duration - 1e-9 then
        expired[#expired + 1] = name
       end
      end
      for _, name in ipairs(expired) do u:RemoveModifierByName(name) end
     end
    end
   end
   expireMods()
   local due = {}
   for id, t in pairs(timers) do
    if t.at <= now + 1e-9 then due[#due + 1] = id end
   end
   table.sort(due)
   for _, id in ipairs(due) do
    local t = timers[id]
    if t then
     timers[id] = nil
     local res = t.fn()
     if type(res) == "number" then
      timers[id] = { at = now + math.max(0.001, res), fn = t.fn }
     end
    end
   end
  end
  now = target
  for _, u in ipairs(allUnits) do
   if not u._null then
    local expired = {}
    for name, mod in pairs(u._mods) do
     if mod._duration and mod._duration >= 0 and (now - (mod._createdAt or now)) >= mod._duration - 1e-9 then
      expired[#expired + 1] = name
     end
    end
    for _, name in ipairs(expired) do u:RemoveModifierByName(name) end
   end
  end
 end

 -- Install minimal Valve globals
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.Vector = makeVec
 _G.VectorToAngles = function(v)
  return makeVec(0, math.deg(math.atan2(v.y or 0, v.x or 0)), 0)
 end
 _G.class = function()
  local c = {}
  c.__index = c
  return c
 end
 local uidCounter = 0
 _G.DoUniqueString = function(prefix)
  uidCounter = uidCounter + 1
  return tostring(prefix or "u") .. "_" .. tostring(uidCounter)
 end
 _G.EntIndexToHScript = function(idx) return entMap[idx] end
 _G.GetGroundHeight = function(p) return heightFn(p) end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, heightFn(p)) end
 _G.FindClearSpaceForUnit = function(u, p, b)
  clearSpaceCalls[#clearSpaceCalls + 1] = { u = u, p = p, b = b, at = now }
  if u and not u:IsNull() then
   u:SetAbsOrigin(makeVec(p.x, p.y, heightFn(p)))
  end
 end
 _G.UTIL_Remove = function(o)
  if not o then return end
  if o._removed then
   doubleRemovedProps[#doubleRemovedProps + 1] = o
   return
  end
  o._removed = true
  o._null = true
  activeProps[o] = nil
 end
 _G.EmitSoundOnLocationWithCaster = function() end
 _G.SpawnEntityFromTableSynchronous = function(cls, kv)
  local e = {
   _cls = cls,
   _model = kv and kv.model,
   _pos = (kv and kv.origin) or makeVec(0, 0, 128),
   _null = false,
   _removed = false,
  }
  function e:IsNull() return self._null end
  function e:GetBoundingMins() return makeVec(-64, -64, 0) end
  function e:GetBoundingMaxs() return makeVec(64, 64, 16) end
  function e:SetModelScale() end
  function e:SetAngles() end
  function e:SetAbsOrigin(p) self._pos = p end
  function e:SetRenderColor() end
  activeProps[e] = true
  return e
 end
 _G.GridNav = {
  IsTraversable = function(_, p) return not blockedFn(p) end,
  IsBlocked = function(_, p) return blockedFn(p) end,
 }
 _G.FindUnitsInRadius = function(_, center, _, r)
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() and (r < 0 or r >= 99999 or (u:GetAbsOrigin() - center):Length2D() <= r) then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   local id = nextFxId
   nextFxId = nextFxId + 1
   activeParticles[id] = { path = path, createdAt = now, released = false, cps = {} }
   particleHistory[id] = activeParticles[id]
   if tostring(path):find("groundfire", 1, true) then
    oilFireCreates = oilFireCreates + 1
   end
   return id
  end,
  SetParticleControl = function(_, id, cp, vec)
   local rec = particleHistory[id]
   if rec and rec.cps then rec.cps[cp] = vec end
  end,
  DestroyParticle = function(_, id)
   local rec = particleHistory[id]
   if not rec or rec.destroyed then
    doubleDestroyed[#doubleDestroyed + 1] = id
    return
   end
   rec.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local rec = particleHistory[id]
   if not rec or rec.released then
    doubleDestroyed[#doubleDestroyed + 1] = id
    return
   end
   rec.released = true
   activeParticles[id] = nil
  end,
 }
 _G.ApplyDamage = function(info)
  damageLog[#damageLog + 1] = info
  if info.victim and info.victim.IsAlive and info.victim:IsAlive() then
   local dmg = info.damage or 0
   local flags = info.damage_flags or 0
   local nonLethal = flags >= _G.DOTA_DAMAGE_FLAG_NON_LETHAL
    and (math.floor(flags / _G.DOTA_DAMAGE_FLAG_NON_LETHAL) % 2 == 1)
   if nonLethal then
    info.victim:SetHealth(math.max(1, info.victim:GetHealth() - dmg))
   else
    info.victim:SetHealth(math.max(0, info.victim:GetHealth() - dmg))
   end
  end
  return info.damage or 0
 end
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, id, fn, delay)
     timers[id] = { at = now + (delay or 0), fn = fn }
    end,
   }
  end,
 }

 -- Minimal enum constants
 _G.MODIFIER_STATE_OUT_OF_GAME = 1
 _G.MODIFIER_STATE_INVULNERABLE = 2
 _G.MODIFIER_STATE_STUNNED = 3
 _G.MODIFIER_STATE_UNSELECTABLE = 4
 _G.MODIFIER_STATE_ROOTED = 5
 _G.MODIFIER_STATE_DISARMED = 6
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 7
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 8
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 10
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 11
 _G.MODIFIER_PROPERTY_EVASION_CONSTANT = 12
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 13
 _G.MODIFIER_PROPERTY_VISUAL_Z_DELTA = 14
 _G.MODIFIER_PROPERTY_MODEL_SCALE = 15
 _G.MODIFIER_PROPERTY_MOVESPEED_LIMIT = 16
 _G.MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT = 17
 _G.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 18
 _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 19
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 20
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 21
 _G.DAMAGE_TYPE_PURE = 4
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 32
 _G.DOTA_DAMAGE_FLAG_NON_LETHAL = 128
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_BASIC = 1
 _G.DOTA_UNIT_TARGET_HERO = 2
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.FIND_CLOSEST = 1
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2

 -- Build isolated R harness matching roster.lua + pack_common.lua
 local X = {
  epoch = 1,
  log = function() end,
  fx = {
   oilFire = "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire.vpcf",
   oilFireB = "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire_b.vpcf",
   oilPool = "particles/units/heroes/hero_batrider/batrider_oil_pool.vpcf",
   oilPoolColor = "particles/units/heroes/hero_batrider/batrider_oil_pool_color.vpcf",
   oil = "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf",
   oilSmoke = "particles/units/heroes/hero_batrider/batrider_stickynapalm_smoke.vpcf",
   ring = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   ropeBat = "particles/units/heroes/hero_batrider/batrider_flaming_lasso.vpcf",
   blastBat = "particles/units/heroes/hero_batrider/batrider_flamebreak_explosion.vpcf",
   calldownMarker = "particles/units/heroes/hero_gyrocopter/gyro_calldown_marker.vpcf",
   pitchTrail = "particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf",
   fire5 = "particles/units/heroes/hero_batrider/batrider_firefly.vpcf",
   mini = "particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf",
   link = "particles/units/heroes/hero_wisp/wisp_tether.vpcf",
   fade = "particles/units/heroes/hero_rubick/rubick_fade_bolt.vpcf",
   wordhit = "particles/units/heroes/hero_silencer/silencer_last_word_dmg.vpcf",
   healJ = "particles/units/heroes/hero_necrolyte/necrolyte_pulse_friend_explosion.vpcf",
  },
  models = {
   molotov = "models/heroes/batrider/batrider_molotov.vmdl",
  },
 }
 local safeCalls = {}
 function X.valid(u) return u and not u:IsNull() end
 function X.live(u) return X.valid(u) and u:IsAlive() end
 function X.now() return GameRules:GetGameTime() end
 function X.all(h, p, r) return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r) end
 function X.hurt(h, a, u, n)
  if X.live(u) then ApplyDamage({ victim = u, attacker = h, ability = a, damage = n, damage_type = _G.DAMAGE_TYPE_MAGICAL }) end
 end
 function X.particle(key, p, r, owner)
  local path = X.fx[key] or key
  local id = ParticleManager:CreateParticle(path, owner and _G.PATTACH_ABSORIGIN_FOLLOW or _G.PATTACH_WORLDORIGIN, owner)
  return id
 end
 function X.pop(key, p, r, owner)
  local id = X.particle(key, p, r, owner)
  ParticleManager:DestroyParticle(id, false)
  ParticleManager:ReleaseParticleIndex(id)
 end
 function X.cut(id)
  if id then
   ParticleManager:DestroyParticle(id, false)
   ParticleManager:ReleaseParticleIndex(id)
  end
 end
 function X.prop(k, p, scale)
  return SpawnEntityFromTableSynchronous("prop_dynamic", { model = X.models[k], solid = 0, origin = p, modelscale = scale })
 end
 function X.remove(o)
  if X.valid(o) then UTIL_Remove(o) end
 end
 function X.timer(h, delay, f, finish)
  local epoch = X.epoch
  GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_pack"), function()
   if epoch == X.epoch and X.valid(h) and not h.wcGone then
    local ok, nxt = pcall(f)
    if not ok then error(nxt, 0) end
    if nxt then return nxt end
   end
   if finish then finish() end
  end, delay)
 end
 function X.safe(h, p, q)
  local v = q - p
  local n = math.max(1, math.ceil(v:Length2D() / 32))
  local last = p
  for i = 1, n do
   local t = GetGroundPosition(p + v * (i / n), h)
   if not GridNav:IsTraversable(t) or GridNav:IsBlocked(t) or math.abs(t.z - last.z) > 110 then break end
   last = t
  end
  safeCalls[#safeCalls + 1] = { h = h, p = p, q = q, out = last }
  return last
 end
 function X.arc(h, a, u, q, d, height, land)
  if X.live(u) then
   u:SetAbsOrigin(q)
   if land then land(q) end
  end
  return true
 end

 local C = require("winter.roster_cfg")
 local R = {
  X = X,
  C = C,
  domes = {},
  modules = { silencer = {} },
  spells = {},
  mods = {},
  skills = {},
 }
 function R.mod(name, props, state)
  local k = "modifier_wc_" .. name
  local b = class({})
  rawset(_G, k, b)
  R.mods[#R.mods + 1] = k
  function b:IsPurgable() return false end
  function b:DeclareFunctions() return props or {} end
  function b:CheckState() return state or {} end
  return b
 end
 function R.buff(h, u, key, d, a)
  return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d })
 end
 function R.val(a, k, f)
  local n = a and a:GetSpecialValueFor(k) or 0
  return n > 0 and n or f
 end
 function R.foes(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r)) do
   if u.winterFoe and not u.wcInside then fn(u) end
  end
 end
 function R.line(key, p, q)
  local id = X.particle(key, p)
  ParticleManager:SetParticleControl(id, 1, q)
  return id
 end
 function R.flash(h, key, p, q)
  local id = R.line(key, p, q)
  X.timer(h, 0.35, function() end, function() X.cut(id) end)
 end
 function R.skill(key, base, cast, custom)
  local cl = class({})
  rawset(_G, "wc_" .. key, cl)
  R.spells[key] = base
  R.skills[key] = cl
  local function orig(a) return a:GetCaster():FindAbilityByName(base) end
  local function fire(a)
   local h = a:GetCaster()
   local m = h:FindModifierByName("modifier_winter_gifts")
   if not m then return end
   cast(m, a, orig(a), h, a:GetCursorTarget(), a:GetCursorPosition())
  end
  if custom == "toggle" then cl.OnToggle = fire else cl.OnSpellStart = fire end
  return cl
 end
 function R.swap(m, key, on)
  local h = m.h
  local base = key == "shiftcoil" and "wc_anchor" or R.spells[key]
  local o = h:FindAbilityByName(base)
  if not o then return end
  m.switch = m.switch or {}
  local a = h:FindAbilityByName("wc_" .. key)
  if (m.switch[key] or false) == on then return a end
  if not a then a = h:AddAbility("wc_" .. key) end
  if not on and (key == "charge" or key == "fire") and a:GetToggleState() then a:ToggleAbility() end
  h:SwapAbilities(base, "wc_" .. key, not on, on)
  o:SetHidden(on)
  a:SetHidden(not on)
  m.switch[key] = on
  return a
 end

 -- Stub silencer tick so modes.lua loads cleanly without pulling extra files
 R.modules.silencer.tick = function() end
 package.loaded["winter.support"] = nil
 package.loaded["winter.modes"] = nil
 require("winter.support")(R)
 require("winter.modes")(R)
 local F = R.modules.batrider
 assert(type(F.cleanup) == "function", "F.cleanup must exist after support + modes load")

 local function bindSkill(ab, cls)
  if cls.OnSpellStart then ab.OnSpellStart = cls.OnSpellStart end
  if cls.OnToggle then ab.OnToggle = cls.OnToggle end
  return ab
 end

 local function makeBatrider(pos)
  local h = makeUnit("npc_dota_hero_batrider", _G.DOTA_TEAM_GOODGUYS, pos or makeVec(0, 0, 128), { hp = 1000, maxHp = 1000, isHero = true })
  local napalm = h:AddAbility("batrider_sticky_napalm", 4, { radius = 375, duration = 6 })
  local flame = h:AddAbility("batrider_flamebreak", 4, { explosion_radius = 400, speed = 1200, damage_impact = 100, damage_duration = 2, damage_per_second = 25, knockback_distance = 100, knockback_duration = 0.2, knockback_height = 50 })
  local firefly = h:AddAbility("batrider_firefly", 4, {})
  local lasso = h:AddAbility("batrider_flaming_lasso", 3, {})
  local airraid = bindSkill(h:AddAbility("wc_airraid", 4, {}, { hidden = true }), R.skills.airraid)
  local salvo = bindSkill(h:AddAbility("wc_salvo", 4, {}, { hidden = true }), R.skills.salvo)
  local wcFire = bindSkill(h:AddAbility("wc_fire", 4, {}, { hidden = true }), R.skills.fire)
  local m = h:AddNewModifier(h, nil, "modifier_winter_gifts", {})
  m.h = h
  m.kind = "batrider"
  m.on = { 1, 1, 1, 1 }
  F.sync(m, nil, h, m.on)
  return h, m, { napalm = napalm, flame = flame, firefly = firefly, lasso = lasso, airraid = airraid, salvo = salvo, wcFire = wcFire }
 end

 local function hasFlag(flags, bitFlag)
  return flags ~= nil and (math.floor(flags / bitFlag) % 2 == 1)
 end

 -- =========================================================================
 -- 1. G2 + G3 trapped HP drain in air & NON_LETHAL + HPLOSS flags
 -- =========================================================================
 do
  damageLog = {}
  local h, m, ab = makeBatrider(makeVec(0, 0, 128))
  -- Sanity check: slot 2 is wc_fire
  assert(h:GetAbilityByIndex(2) == ab.wcFire, "Expected wc_fire in slot 2 before airraid")
  ab.wcFire:ToggleAbility()
  assert(m.flying == true and h:HasModifier("modifier_wc_flightfire"), "wc_fire must enable m.flying and flightfire buff")

  -- Outside air raid: after 1s, wc_fire self-damage fires with NON_LETHAL + HPLOSS + NO_SPELL_AMPLIFICATION
  h:SetHealth(1)
  advance(1.2, 0.2)
  F.tick(m, nil, h, m.on)
  assert(#damageLog == 1, "Expected exactly 1 wc_fire tick outside airraid, got " .. tostring(#damageLog))
  local d1 = damageLog[1]
  assert(d1.victim == h and d1.damage_type == _G.DAMAGE_TYPE_PURE, "wc_fire self-damage must be pure on self")
  assert(approx(d1.damage, 1000 * C.cost), "wc_fire self-damage amount mismatch: " .. tostring(d1.damage))
  assert(hasFlag(d1.damage_flags, _G.DOTA_DAMAGE_FLAG_NON_LETHAL), "wc_fire self-damage MUST include DOTA_DAMAGE_FLAG_NON_LETHAL")
  assert(hasFlag(d1.damage_flags, _G.DOTA_DAMAGE_FLAG_HPLOSS), "wc_fire self-damage MUST include DOTA_DAMAGE_FLAG_HPLOSS")
  assert(hasFlag(d1.damage_flags, _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION), "wc_fire self-damage must keep DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION")
  assert(h:IsAlive() and h:GetHealth() == 1, "wc_fire self-damage must NEVER kill Batrider")
  local stacksBeforeAir = h:FindModifierByName("modifier_wc_flightfire"):GetStackCount()
  assert(stacksBeforeAir == 1, "Expected 1 flightfire stack before airraid, got " .. tostring(stacksBeforeAir))

  -- Enter air raid while wc_fire is ON
  h:SetHealth(500)
  ab.airraid:OnSpellStart()
  assert(m.air ~= nil and h:HasModifier("modifier_wc_air"), "wc_airraid must set m.air and modifier_wc_air")
  assert(ab.wcFire:IsHidden() and h:GetAbilityByIndex(2) == ab.salvo, "wc_fire must be swapped out and hidden during airraid")
  assert(ab.napalm:IsHidden() and not ab.napalm:IsActivated(), "other abilities must be hidden and deactivated during airraid")

  -- Tick every 0.2s across almost the entire 16s air raid duration
  damageLog = {}
  local ticks = 0
  while ticks < 75 do
   advance(0.2, 0.1)
   F.tick(m, nil, h, m.on)
   ticks = ticks + 1
  end
  assert(#damageLog == 0, "wc_fire MUST deal 0 self-damage during airraid, got " .. tostring(#damageLog))
  assert(h:GetHealth() == 500, "Batrider HP must remain unchanged during airraid")
  assert(h:FindModifierByName("modifier_wc_flightfire"):GetStackCount() == stacksBeforeAir, "flightfire stacks must not accrue while paused in airraid")

  -- Also guard if modifier_wc_air is active even without m.air
  local savedAir = m.air
  m.air = nil
  m.costAt = now - 5
  F.tick(m, nil, h, m.on)
  assert(#damageLog == 0, "wc_fire MUST deal 0 self-damage whenever modifier_wc_air is present")
  m.air = savedAir

  -- Keep ticking every 0.2s until air raid expires cleanly (~1s remaining)
  for _ = 1, 10 do
   advance(0.2, 0.1)
   F.tick(m, nil, h, m.on)
   if m.air == nil then break end
  end
  assert(m.air == nil and not h:HasModifier("modifier_wc_air"), "wc_airraid must finish cleanly")
  assert(not ab.wcFire:IsHidden() and ab.wcFire:IsActivated(), "wc_fire must be visible and activated after landing")
  assert(ab.salvo:IsHidden(), "wc_salvo must be hidden after landing")

  -- Landing grace period: no instant damage on the exact landing tick
  F.tick(m, nil, h, m.on)
  assert(#damageLog == 0, "wc_fire should honor landing grace period before resuming drain")

  -- Clean toggle OFF works immediately after landing
  ab.wcFire:ToggleAbility()
  assert(m.flying == false and not h:HasModifier("modifier_wc_flightfire"), "wc_fire must toggle off cleanly after landing")

  -- Toggle ON again & verify post-airraid drain resumes with NON_LETHAL
  ab.wcFire:ToggleAbility()
  advance(1.2, 0.2)
  F.tick(m, nil, h, m.on)
  assert(#damageLog == 1 and hasFlag(damageLog[1].damage_flags, _G.DOTA_DAMAGE_FLAG_NON_LETHAL), "wc_fire must resume safely after re-toggling")

  -- Edge case: m.on[3] disabled mid-air -> clean sync on landing
  ab.airraid:OnSpellStart()
  m.on[3] = 0
  advance(17.0, 0.2)
  assert(m.air == nil and m.switch.fire == false and not ab.wcFire:GetToggleState(), "disabling gift 3 mid-air must swap wc_fire off cleanly on land")

  F.cleanup(m)
  h._null = true
 end

 -- =========================================================================
 -- 2. Lasso spin arena bounds clamping via X.safe + FindClearSpaceForUnit
 -- =========================================================================
 do
  safeCalls = {}
  clearSpaceCalls = {}
  activeParticles = {}
  doubleDestroyed = {}
  -- Wall at x > 220 and cliff jump > 110 at y > 260
  blockedFn = function(p) return p.x > 220 end
  heightFn = function(p) return (p.y > 260) and 350 or 128 end

  local h, m, ab = makeBatrider(makeVec(0, 0, 128))
  local enemy = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(100, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  enemy:AddNewModifier(h, ab.lasso, "modifier_batrider_flaming_lasso", { duration = 4 })

  F.spin(m, h, ab.lasso, enemy)
  local spinStartSafe = #safeCalls
  for i = 1, 80 do
   advance(0.05, 0.025)
   local ep = enemy:GetAbsOrigin()
   assert(ep.x <= 220 + 1e-3, "F.spin pulled enemy into blocked area x=" .. tostring(ep.x))
   assert(ep.y <= 260 + 1e-3, "F.spin pulled enemy up/off cliff y=" .. tostring(ep.y))
  end
  assert(#safeCalls > spinStartSafe + 10, "F.spin MUST clamp movement via X.safe on spin ticks")

  -- End lasso normally -> FindClearSpaceForUnit must be called & leash released with 0 leaks
  local csBefore = #clearSpaceCalls
  enemy:RemoveModifierByName("modifier_batrider_flaming_lasso")
  advance(0.2, 0.025)
  local enemyCleared = false
  for i = csBefore + 1, #clearSpaceCalls do
   if clearSpaceCalls[i].u == enemy then enemyCleared = true end
  end
  assert(enemyCleared, "F.spin MUST call FindClearSpaceForUnit on the dragged enemy when Lasso ends")
  for _, rec in pairs(activeParticles) do
   assert(not tostring(rec.path):find("flaming_lasso", 1, true), "F.spin leaked ropeBat leash particle: " .. tostring(rec.path))
  end
  advance(3.0, 0.1) -- allow flung Flamebreak burn DoT (fire5) to finish cleanly
  assert(countTable(activeParticles) == 0, "F.spin normal end leaked particles: " .. tostring(countTable(activeParticles)))
  assert(#doubleDestroyed == 0, "F.spin normal end double-destroyed particles")

  -- End lasso via F.cleanup(m) mid-spin -> immediate cleanup, 0 double-destroys, 0 post-cleanup flings
  local enemy2 = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(80, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  enemy2:AddNewModifier(h, ab.lasso, "modifier_batrider_flaming_lasso", { duration = 4 })
  F.spin(m, h, ab.lasso, enemy2)
  advance(0.3, 0.025)
  local posAtCleanup = enemy2:GetAbsOrigin()
  local csMid = #clearSpaceCalls
  F.cleanup(m)
  assert(m.lassos == nil, "F.cleanup must clear m.lassos")
  assert(countTable(activeParticles) == 0, "F.cleanup must destroy lasso leash immediately")
  local enemy2Clears = 0
  for i = csMid + 1, #clearSpaceCalls do
   if clearSpaceCalls[i].u == enemy2 then enemy2Clears = enemy2Clears + 1 end
  end
  assert(enemy2Clears == 1, "F.cleanup must settle lassoed enemy once, got " .. tostring(enemy2Clears))
  -- Advancing timers after cleanup must NOT double-destroy or fling
  advance(1.0, 0.025)
  local enemy2ClearsAfter = 0
  for i = csMid + 1, #clearSpaceCalls do
   if clearSpaceCalls[i].u == enemy2 then enemy2ClearsAfter = enemy2ClearsAfter + 1 end
  end
  assert(enemy2ClearsAfter == 1, "Cancelled lasso timer must not settle enemy again")
  assert(approx((enemy2:GetAbsOrigin() - posAtCleanup):Length2D(), 0, 1), "Cancelled lasso timer must not fling enemy")
  assert(#doubleDestroyed == 0, "Lasso cleanup double-destroyed particles")

  -- RT Part 2 MAJOR #2: F.spin polls through 0.15s pre-attach grace window when modifier attaches at 0.08s
  blockedFn = function() return false end
  heightFn = function() return 128 end
  activeParticles = {}
  doubleDestroyed = {}
  clearSpaceCalls = {}
  local enemy3 = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(100, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  local pos3Start = enemy3:GetAbsOrigin()
  F.spin(m, h, ab.lasso, enemy3)
  advance(0.05, 0.025) -- past first 0.04s tick; modifier NOT attached yet
  local activeRecs3 = 0
  for rec in pairs(m.lassos or {}) do if rec.u == enemy3 then activeRecs3 = activeRecs3 + 1 end end
  assert(activeRecs3 == 1, "F.spin must keep polling through 0.15s grace window when modifier is missing at 0.04s")
  assert(countTable(activeParticles) == 1, "F.spin leash FX must remain alive during 0.15s pre-attach grace window")
  advance(0.03, 0.01) -- now t+0.08s
  local mod3 = enemy3:AddNewModifier(h, ab.lasso, "modifier_batrider_flaming_lasso", { duration = 1.0 })
  advance(0.25, 0.025) -- spin picks up modifier, extends duration, and moves enemy
  assert(mod3:GetRemainingTime() > 6.5, "F.spin must extend lasso modifier duration once attached at 0.08s (rem=" .. tostring(mod3:GetRemainingTime()) .. ")")
  assert((enemy3:GetAbsOrigin() - pos3Start):Length2D() > 10, "F.spin must orbit enemy after delayed 0.08s attach")
  local cs3Before = #clearSpaceCalls
  local dmg3Before = #damageLog
  enemy3:RemoveModifierByName("modifier_batrider_flaming_lasso")
  advance(0.2, 0.025)
  local enemy3Cleared = false
  for i = cs3Before + 1, #clearSpaceCalls do
   if clearSpaceCalls[i].u == enemy3 then enemy3Cleared = true end
  end
  assert(enemy3Cleared, "F.spin must fling & settle enemy3 cleanly when delayed-attach lasso ends")
  assert(#damageLog > dmg3Before, "F.spin must trigger fling Flamebreak explosion when delayed-attach lasso ends")
  advance(3.0, 0.1)
  assert(countTable(activeParticles) == 0, "F.spin delayed-attach leaked particles: " .. tostring(countTable(activeParticles)))
  assert(#doubleDestroyed == 0, "F.spin delayed-attach double-destroyed particles")

  -- Negative control: modifier NEVER attaches -> ends cleanly after 0.15s with 0 fling & 0 leaks
  local enemy4 = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(100, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  local pos4Start = enemy4:GetAbsOrigin()
  local dmg4Before = #damageLog
  F.spin(m, h, ab.lasso, enemy4)
  advance(0.25, 0.025)
  assert(countTable(activeParticles) == 0, "F.spin never-attached lasso must release leash FX after 0.15s grace")
  assert(#doubleDestroyed == 0, "F.spin never-attached lasso double-destroyed particles")
  assert(approx((enemy4:GetAbsOrigin() - pos4Start):Length2D(), 0, 1e-3), "F.spin must NOT fling enemy whose lasso modifier never attached")
  assert(#damageLog == dmg4Before, "F.spin must NOT trigger fling Flamebreak damage when lasso modifier never attached")

  blockedFn = function() return false end
  heightFn = function() return 128 end
  h._null = true
  enemy._null = true
  enemy2._null = true
  enemy3._null = true
  enemy4._null = true
 end

 -- =========================================================================
 -- 3. Napalm fire particle spam fix (<= 7 persistent, 0/tick) & F.cleanup(m)
 -- =========================================================================
 do
  activeParticles = {}
  particleHistory = {}
  doubleDestroyed = {}
  activeProps = {}
  doubleRemovedProps = {}
  oilFireCreates = 0

  local h, m, ab = makeBatrider(makeVec(0, 0, 128))
  ab.napalm._cursorPos = makeVec(200, 0, 128)
  F.cast(m, { unit = h, ability = ab.napalm }, h, m.on)
  assert(m.oil and #m.oil == 1, "Expected 1 oil puddle after Napalm cast")
  assert(countTable(activeProps) == 0, "Cohesive oil puddle must spawn 0 water puddle props")
  assert(countTable(activeParticles) == 2, "Unignited oil puddle must keep exactly 2 persistent FX (oilPool + oilSmoke)")
  assert(oilFireCreates == 0, "Unignited puddle must spawn 0 oilFire particles")
  local sawOilPool, sawOilSmoke = false, false
  for _, rec in pairs(particleHistory) do
   assert(rec.path ~= X.fx.ring, "Oil puddle must NOT spawn darkmoon_generic_aoe clutter")
   assert(not tostring(rec.path):find("impact_goop", 1, true), "Oil puddle must NOT spam oilSpot goop bursts")
   assert(rec.path ~= X.fx.oilPoolColor, "Oil puddle must NOT duplicate oilPoolColor child FX")
   assert(rec.path ~= X.fx.oil, "Oil puddle must NOT triple-spawn batrider_stickynapalm_impact")
   if rec.path == X.fx.oilPool then sawOilPool = true end
   if rec.path == X.fx.oilSmoke then
    sawOilSmoke = true
    assert(rec.cps and rec.cps[3] and rec.cps[3].x == 200 and rec.cps[3].y == 0, "oilSmoke must bind CP3 to puddle position")
   end
  end
  assert(sawOilPool and sawOilSmoke, "Unignited oil puddle must spawn oilPool and oilSmoke")

  -- Ignite puddle using Firefly modifier in F.tick
  h:SetAbsOrigin(makeVec(200, 0, 128))
  h:AddNewModifier(h, ab.firefly, "modifier_batrider_firefly", { duration = -1 })
  F.tick(m, nil, h, m.on)
  assert(m.oil[1].fire == true, "Puddle should ignite under Firefly")
  assert(oilFireCreates == 3, "Ignited puddle must spawn exactly 3 persistent groundfire particles (oilFireB + 2 oilFire), got " .. tostring(oilFireCreates))
  assert(countTable(activeParticles) == 4, "Ignited puddle must keep exactly 4 concurrent particles total (oilPool + oilFireB + 2 oilFire), got " .. tostring(countTable(activeParticles)))

  -- Run 12 more 0.5s ticks (6 seconds total): MUST spawn 0 additional oilFire particles!
  for _ = 1, 12 do
   advance(0.5, 0.1)
   F.tick(m, nil, h, m.on)
  end
  assert(oilFireCreates == 3, "Ignited puddle MUST NOT spam oilFire particles every 0.5s tick! got total=" .. tostring(oilFireCreates))

  -- Refresh check when one flame slot is missing: restores only 1 (never > 3 groundfire / 4 total active)
  local lost = m.oil[1].flames[2]
  m.oil[1].flames[2] = nil
  X.cut(lost)
  advance(0.55, 0.1)
  F.tick(m, nil, h, m.on)
  assert(oilFireCreates == 4, "Expected only 1 missing flame slot refreshed, got total=" .. tostring(oilFireCreates))
  assert(countTable(activeParticles) == 4, "Refreshed puddle must remain at 4 concurrent particles total")

  -- Let puddle expire naturally past C.puddle (9s) -> zero leaks, zero double-destroys
  advance(4.0, 0.2)
  assert(countTable(activeParticles) == 0, "Expired puddle leaked particles: " .. tostring(countTable(activeParticles)))
  assert(countTable(activeProps) == 0, "Expired puddle leaked props: " .. tostring(countTable(activeProps)))
  assert(#doubleDestroyed == 0, "Expired puddle double-destroyed particles")
  assert(#doubleRemovedProps == 0, "Expired puddle double-removed props")

  -- Combined mid-flight F.cleanup(m): airraid + 3 falling bombs + wc_fire + ignited puddle + unignited puddle + lasso
  oilFireCreates = 0
  ab.wcFire:ToggleAbility()
  ab.napalm._cursorPos = makeVec(200, 0, 128)
  F.cast(m, { unit = h, ability = ab.napalm }, h, m.on)
  F.tick(m, nil, h, m.on) -- ignites puddle 1
  ab.napalm._cursorPos = makeVec(-900, 0, 128)
  F.cast(m, { unit = h, ability = ab.napalm }, h, m.on) -- unignited puddle 2
  local enemy = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(120, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  enemy:AddNewModifier(h, ab.lasso, "modifier_batrider_flaming_lasso", { duration = 4 })
  F.spin(m, h, ab.lasso, enemy)
  ab.airraid:OnSpellStart()
  ab.salvo._cursorPos = makeVec(300, 200, 128)
  ab.salvo:OnSpellStart()
  advance(0.15, 0.05) -- bomb 1 already launched, bombs 2/3 still staggered

  F.cleanup(m)
  assert(m.air == nil and m.oil == nil and m.lassos == nil and m.flying == false, "F.cleanup must reset Batrider state")
  assert(not h:HasModifier("modifier_wc_air"), "F.cleanup must remove modifier_wc_air")
  assert(not h:HasModifier("modifier_wc_flightfire"), "F.cleanup must remove modifier_wc_flightfire")
  assert(not h:HasModifier("modifier_batrider_firefly"), "F.cleanup must remove modifier_batrider_firefly")
  assert(not ab.wcFire:GetToggleState(), "F.cleanup must toggle wc_fire off")
  assert(not ab.wcFire:IsHidden() and ab.wcFire:IsActivated(), "F.cleanup must restore wc_fire visibility and activation")
  assert(countTable(activeParticles) == 0, "F.cleanup leaked particles: " .. tostring(countTable(activeParticles)))
  assert(countTable(activeProps) == 0, "F.cleanup leaked props: " .. tostring(countTable(activeProps)))
  assert(#doubleDestroyed == 0, "F.cleanup double-destroyed particles")
  assert(#doubleRemovedProps == 0, "F.cleanup double-removed props")

  -- Idempotence: second F.cleanup(m) + draining all pending timers
  F.cleanup(m)
  advance(30.0, 0.25)
  assert(countTable(activeParticles) == 0, "Post-cleanup timers leaked particles")
  assert(countTable(activeProps) == 0, "Post-cleanup timers leaked props")
  assert(#doubleDestroyed == 0, "Post-cleanup timers / second cleanup double-destroyed particles")
  assert(#doubleRemovedProps == 0, "Post-cleanup timers / second cleanup double-removed props")
 end

 -- =========================================================================
 -- 4. Base Firefly infinite duration (on[3]==0, KB §13.21) + death/cleanup
 -- =========================================================================
 do
  local h, m, ab = makeBatrider(makeVec(0, 0, 128))
  m.on = { 0, 0, 0, 0 }
  F.sync(m, nil, h, m.on)
  local ffMod = h:AddNewModifier(h, ab.firefly, "modifier_batrider_firefly", { duration = 15.0 })
  F.cast(m, { unit = h, ability = ab.firefly }, h, m.on)
  assert(ffMod._duration == -1, "Base Firefly (on[3]==0) must remove finite duration on cast")
  advance(20.0, 1.0)
  assert(h:HasModifier("modifier_batrider_firefly"), "Base Firefly must NOT expire after 15s")
  -- Late-applied finite duration must also be stripped by F.tick
  ffMod:SetDuration(12.0)
  F.tick(m, nil, h, m.on)
  assert(ffMod._duration == -1, "Base Firefly F.tick must strip finite duration")
  -- Death cleans up base Firefly
  F.death(m, { unit = h }, h, m.on)
  assert(not h:HasModifier("modifier_batrider_firefly"), "F.death must remove base Firefly modifier")
  F.cleanup(m)
  h._null = true
 end

 -- =========================================================================
 -- 5. wc_salvo per-offset bomb point clamping & GridNav validation
 -- =========================================================================
 do
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  activeParticles = {}
  particleHistory = {}
  local h, m, ab = makeBatrider(makeVec(lim - 20, 0, 128))
  -- Block one offset zone inside the court too
  blockedFn = function(p) return p.x > lim - 80 and p.y > 100 end
  ab.airraid:OnSpellStart()
  ab.salvo._cursorPos = makeVec(lim - 10, 0, 128)
  ab.salvo:OnSpellStart()
  local markers = 0
  for _, rec in pairs(particleHistory) do
   if rec.path == X.fx.calldownMarker and rec.cps and rec.cps[0] then
    markers = markers + 1
    local q = rec.cps[0]
    assert(math.abs(q.x) <= lim + 1e-2 and math.abs(q.y) <= lim + 1e-2,
     "wc_salvo bomb q must clamp inside court limit: (" .. tostring(q.x) .. "," .. tostring(q.y) .. ")")
    assert(not blockedFn(q), "wc_salvo bomb q must NOT land on blocked GridNav tile")
   end
  end
  assert(markers == 3, "wc_salvo must still launch 3 validated bombs near edge/obstacle (got " .. tostring(markers) .. ")")
  blockedFn = function() return false end
  F.cleanup(m)
  h._null = true
 end

 -- =========================================================================
 -- 6. Normal-creep F.spin court clamp, HMC guard, and CD sync on F.restoreLassoSlot
 -- =========================================================================
 do
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local h, m, ab = makeBatrider(makeVec(lim - 50, 0, 128))
  local foe = makeUnit("npc_dota_creep_badguys_melee", _G.DOTA_TEAM_BADGUYS, makeVec(lim - 40, 0, 128), { hp = 2000, maxHp = 2000, winterFoe = true })
  foe:AddNewModifier(h, ab.lasso, "modifier_batrider_flaming_lasso", { duration = 4 })
  F.spin(m, h, ab.lasso, foe)
  for _ = 1, 20 do
   advance(0.05, 0.025)
   local ep = foe:GetAbsOrigin()
   assert(math.abs(ep.x) <= lim + 1e-2 and math.abs(ep.y) <= lim + 1e-2, "F.spin must clamp creep inside ArenaCfg court limit")
  end
  -- External HMC freezes F.spin relocation without fighting controller
  local posBeforeHmc = foe:GetAbsOrigin()
  foe.IsCurrentlyHorizontalMotionControlled = function() return true end
  advance(0.15, 0.025)
  assert(approx((foe:GetAbsOrigin() - posBeforeHmc):Length2D(), 0, 1e-3), "F.spin must yield while victim is horizontally motion controlled")
  foe.IsCurrentlyHorizontalMotionControlled = function() return false end

  -- Verify F.restoreLassoSlot overwrites stale higher CD cleanly via EndCooldown + StartCooldown(rem)
  ab.lasso:StartCooldown(99)
  local rec = { swapActive = true, h = h, ability = ab.lasso, savedCd = 60, savedAt = now - 5 }
  assert(F.restoreLassoSlot(h, rec) == true)
  assert(approx(ab.lasso:GetCooldownTimeRemaining(), 55, 0.05), "F.restoreLassoSlot must sync remaining CD accurately")
  F.cleanup(m)
  h._null = true
  foe._null = true
 end

 -- =========================================================================
 -- 7. Silencer Silent Army motion-control, command-restricted & redundant-order guards (modes.lua)
 -- =========================================================================
 do
  local S = R.modules.silencer
  local sil = makeUnit("npc_dota_hero_silencer", _G.DOTA_TEAM_GOODGUYS, makeVec(0, 0, 128), { isHero = true })
  local silMoving = true
  local moveOrders = {}
  local stopCount = 0
  sil.IsMoving = function() return silMoving end
  sil.IsStunned = function() return false end
  local sm = { h = sil, on = { 0, 0, 0, 1 }, moveP = makeVec(0, 0, 128), army = {} }

  local function makeArmyFoe(pos)
   local u = makeUnit("npc_dota_creep_army", _G.DOTA_TEAM_BADGUYS, pos, { winterFoe = true })
   u.IsStunned = function() return false end
   u.IsCommandRestricted = function() return u._cmdRestricted == true end
   u.IsCurrentlyHorizontalMotionControlled = function() return u._hmc == true end
   u.IsCurrentlyVerticalMotionControlled = function() return u._vmc == true end
   u.MoveToPosition = function(_, d) moveOrders[#moveOrders + 1] = { u = u, d = d } end
   u.Stop = function() stopCount = stopCount + 1 end
   u:AddNewModifier(sil, nil, "modifier_winter_mute", { duration = 5 })
   return u
  end

  local norm = makeArmyFoe(makeVec(100, 0, 128))
  local hooked = makeArmyFoe(makeVec(120, 0, 128)); hooked._hmc = true
  local restr = makeArmyFoe(makeVec(140, 0, 128)); restr._cmdRestricted = true

  -- Tick 1: Silencer moves +40x -> issues 1 order to norm, 0 to hooked, 0 to restr
  sil:SetAbsOrigin(makeVec(40, 0, 128))
  S.tick(sm, nil, sil, sm.on)
  assert(#moveOrders == 1 and moveOrders[1].u == norm, "Silent Army must order only unblocked muted unit")

  -- Tick 2: Same direction & small displacement -> skips redundant MoveToPosition order
  sil:SetAbsOrigin(makeVec(80, 0, 128))
  S.tick(sm, nil, sil, sm.on)
  assert(#moveOrders == 1, "Silent Army must NOT spam identical MoveToPosition every 0.2s")

  -- Silencer stops -> stops norm ONCE (not hooked/restr, and not again on subsequent idle ticks!)
  silMoving = false
  S.tick(sm, nil, sil, sm.on)
  assert(stopCount == 1, "Silent Army must stop active army unit once when Silencer stops")
  S.tick(sm, nil, sil, sm.on)
  assert(stopCount == 1, "Silent Army must NOT spam Stop() on idle ticks")

  sil._null = true
  norm._null = true
  hooked._null = true
  restr._null = true
 end

 print("[WC] Batrider R7 technical bugfix tests passed")
end

return {
 run = function()
  local savedG = {}
  local keys = {
   "IsServer", "IsClient", "Vector", "VectorToAngles", "class", "DoUniqueString",
   "EntIndexToHScript", "GetGroundHeight", "GetGroundPosition", "FindClearSpaceForUnit",
   "UTIL_Remove", "EmitSoundOnLocationWithCaster", "SpawnEntityFromTableSynchronous",
   "GridNav", "FindUnitsInRadius", "ParticleManager", "ApplyDamage", "GameRules",
   "MODIFIER_STATE_OUT_OF_GAME", "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_STUNNED",
   "MODIFIER_STATE_UNSELECTABLE", "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_DISARMED",
   "MODIFIER_STATE_NO_UNIT_COLLISION", "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY",
   "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
   "MODIFIER_PROPERTY_EVASION_CONSTANT", "MODIFIER_PROPERTY_MIN_HEALTH",
   "MODIFIER_PROPERTY_VISUAL_Z_DELTA", "MODIFIER_PROPERTY_MODEL_SCALE",
   "MODIFIER_PROPERTY_MOVESPEED_LIMIT", "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT",
   "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE", "MODIFIER_EVENT_ON_HEALTH_GAINED",
   "MODIFIER_EVENT_ON_MANA_GAINED", "MODIFIER_EVENT_ON_TAKEDAMAGE",
   "DAMAGE_TYPE_PURE", "DAMAGE_TYPE_MAGICAL", "DAMAGE_TYPE_PHYSICAL",
   "DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION", "DOTA_DAMAGE_FLAG_HPLOSS", "DOTA_DAMAGE_FLAG_NON_LETHAL",
   "UF_SUCCESS", "UF_FAIL_CUSTOM", "FIND_UNITS_EVERYWHERE", "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS",
   "DOTA_UNIT_TARGET_TEAM_ENEMY", "DOTA_UNIT_TARGET_TEAM_BOTH", "DOTA_UNIT_TARGET_BASIC",
   "DOTA_UNIT_TARGET_HERO", "DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", "FIND_CLOSEST",
   "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN",
   "modifier_wc_element", "modifier_wc_drunk", "modifier_wc_brewclock", "modifier_wc_tipsy",
   "modifier_wc_brew_shell_guard", "modifier_wc_brew_stagger", "modifier_wc_brew_void_shell",
   "modifier_wc_charge", "modifier_wc_link", "modifier_wc_portal_pair", "modifier_wc_flightfire",
   "modifier_wc_vow", "modifier_wc_air",
   "wc_clap", "wc_element", "wc_charge", "wc_link", "wc_fire", "wc_vow", "wc_airraid", "wc_salvo",
   "wc_rotate", "wc_inward", "wc_outward", "wc_move",
  }
  local prevGlobals = {}
  for _, k in ipairs(keys) do prevGlobals[k] = _G[k] end
  for k, v in pairs(_G) do savedG[k] = v end

  local savedLoaded = {}
  for k, v in pairs(package.loaded) do savedLoaded[k] = v end

  local ok, err = pcall(runSuite)

  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end

  for k in pairs(_G) do
   if savedG[k] == nil then _G[k] = nil end
  end
  for k, v in pairs(savedG) do _G[k] = v end
  for _, k in ipairs(keys) do _G[k] = prevGlobals[k] end

  if not ok then error(err, 0) end
 end,
}
