-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Package 6 Track 6B-2:
--   Batrider Boss Reverse-Spin Flaming Lasso:
--   1. Exact mirror of normal-enemy radius/angle/speed/throw law on bosses:
--      r(dt) = 420 + 100*dt, theta(dt) = theta0 + 4*(dt + 0.095*dt^2),
--      v(dt) = r * 4 * (1 + 0.19*dt), D = 1650 + v * 0.11
--   2. Boss stays stationary (0 displacement, never stunned/rooted/cleared);
--      native modifier_batrider_flaming_lasso & modifier_batrider_flaming_lasso_self stripped.
--   3. Early release via re-pressing R (wc_lasso_release) with 0.15s double-tap guard,
--      idempotent SwapAbilities restoration, and exact remaining cooldown math.
--   4. Tangential throw + Flamebreak explosion (F.explode) on landing igniting overlapping oil pools
--      for BOTH early R release AND natural spin completion.
--   5. Terminal abort paths (interrupt/stun/hex/silence/death/cleanup mid-orbit & mid-throw)
--      never trigger Flamebreak, always restore slot R & CD, and leak 0 particles.
--   6. Live leash CP fallback path & winter.roster dispatch path for wc_lasso_release.
--   7. Strict Client-VM safety check on modifier_wc_lasso_reverse.lua & wc_lasso_release.lua.
-- Exposes: return { run = function() ... end } and supports direct CLI execution.

local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-2)
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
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
 local entMap = {}
 local allUnits = {}
 local timers = {}
 local activeFx = {}
 local fxCreated = {}
 local fxCpWrites = {}
 local fxEntBinds = {}
 local fxReleased = {}
 local poppedIds = {}
 local doubleDestroyed = {}
 local activeProps = {}
 local damageLog = {}
 local pops = {}
 local clearSpaceCalls = {}
 local swapCalls = {}
 local linkedMods = {}
 local allowEntBind = true

 local function countMap(t)
  local c = 0
  for _ in pairs(t) do c = c + 1 end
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
   _stacks = 0,
   _null = false,
   _interval = nil,
   _nextThink = nil,
   _hasHoriz = false,
   _hasVert = false,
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
  function mod:SetDuration(d) self._duration = d end
  function mod:ApplyHorizontalMotionController() self._hasHoriz = true return true end
  function mod:ApplyVerticalMotionController() self._hasVert = true return true end
  function mod:StartIntervalThink(dt)
   self._interval = dt
   self._nextThink = (dt and dt > 0) and (now + dt) or nil
  end
  function mod:Destroy()
   if self._null then return end
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
   if self.OnDestroy then self:OnDestroy() end
   self._null = true
   self._hasHoriz = false
   self._hasVert = false
   self._nextThink = nil
  end
  if mod.OnCreated then mod:OnCreated(kv or {}) end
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
   _activated = true,
   _toggle = false,
   _caster = opts.caster,
   _cursorTarget = nil,
   _cursorPos = makeVec(0, 0, 0),
   _null = false,
   _cdStartedAt = nil,
   _lastStartCd = nil,
   _endCds = 0,
  }
  if name == "wc_lasso_release" and type(_G.wc_lasso_release) == "table" then
   setmetatable(ab, { __index = _G.wc_lasso_release })
  end
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCooldown() return self._cd end
  function ab:GetCooldownTimeRemaining()
   if self._cdStartedAt and self._cdRem > 0 then
    return math.max(0, self._cdRem - (now - self._cdStartedAt))
   end
   return self._cdRem
  end
  function ab:IsCooldownReady() return self:GetCooldownTimeRemaining() <= 0 end
  function ab:StartCooldown(d)
   self._cdRem = math.max(0, tonumber(d) or 0)
   self._cdStartedAt = now
   self._lastStartCd = self._cdRem
  end
  function ab:EndCooldown()
   self._cdRem = 0
   self._cdStartedAt = nil
   self._endCds = self._endCds + 1
  end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(h) self._hidden = h end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(a) self._activated = a end
  function ab:GetToggleState() return self._toggle end
  function ab:ToggleAbility() self._toggle = not self._toggle; if self.OnToggle then self:OnToggle() end end
  if not ab.OnSpellStart then function ab:OnSpellStart() end end
  return ab
 end

 local function makeUnit(name, team, pos, opts)
  opts = opts or {}
  local idx = nextEntIdx
  nextEntIdx = nextEntIdx + 1
  local u = {
   _idx = idx,
   _name = name,
   _team = team,
   _pos = pos and makeVec(pos.x, pos.y, pos.z) or makeVec(0, 0, 0),
   _fwd = opts.fwd and makeVec(opts.fwd.x, opts.fwd.y, opts.fwd.z) or makeVec(1, 0, 0),
   _ang = makeVec(0, opts.yaw or 0, 0),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or opts.hp or 1000,
   _alive = (opts.alive ~= false),
   _null = false,
   _invuln = opts.invuln or false,
   _outOfGame = opts.outOfGame or false,
   _stunned = false,
   _hexed = false,
   _silenced = false,
   _rooted = false,
   _mods = {},
   _abilities = {},
   _slots = {},
   winterFoe = opts.winterFoe or false,
   boss = opts.boss or false,
   winterBoss = opts.winterBoss or false,
  }
  entMap[idx] = u
  allUnits[#allUnits + 1] = u
  if opts.isBossMethod then
   function u:IsBoss() return true end
  end
  function u:entindex() return self._idx end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(f) self._fwd = makeVec(f.x, f.y, f.z) end
  function u:GetAnglesAsVector() return makeVec(self._ang.x, self._ang.y, self._ang.z) end
  function u:SetAngles(p, y, r) self._ang = makeVec(p, y, r) end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetHealth(v)
   self._hp = math.max(0, math.min(self._maxHp, v))
   if self._hp <= 0 then self._alive = false end
  end
  function u:IsStunned() return self._stunned end
  function u:IsHexed() return self._hexed end
  function u:IsSilenced() return self._silenced end
  function u:IsRooted() return self._rooted end
  function u:IsOutOfGame() return self._outOfGame end
  function u:EmitSound() end
  function u:HasModifier(n) return self._mods[n] ~= nil end
  function u:FindModifierByName(n) return self._mods[n] end
  function u:GetModifierStackCount(n) return (self._mods[n] and self._mods[n]:GetStackCount()) or 0 end
  function u:IsCurrentlyHorizontalMotionControlled()
   for _, mod in pairs(self._mods) do if mod._hasHoriz then return true end end
   return false
  end
  function u:IsCurrentlyVerticalMotionControlled()
   for _, mod in pairs(self._mods) do if mod._hasVert then return true end end
   return false
  end
  function u:RemoveHorizontalMotionController(mod) if mod then mod._hasHoriz = false end end
  function u:RemoveVerticalMotionController(mod) if mod then mod._hasVert = false end end
  function u:AddNewModifier(caster, ability, n, kv)
   local existing = self._mods[n]
   if existing and not existing:IsNull() then
    existing._duration = (kv and tonumber(kv.duration)) or existing._duration
    if existing.OnRefresh then existing:OnRefresh(kv or {}) end
    return existing
   end
   local mod = makeMod(n, self, caster, ability, kv or {})
   if not mod:IsNull() then
    self._mods[n] = mod
   end
   return mod
  end
  function u:RemoveModifierByName(n)
   local mod = self._mods[n]
   if mod then mod:Destroy() end
  end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:GetAbilityByIndex(i) return self._slots[i] end
  function u:AddAbility(n, lvl, specials, aopts)
   local ao = aopts or {}
   ao.caster = self
   local ab = makeAbility(n, lvl or 1, specials, ao)
   self._abilities[n] = ab
   for i = 0, 15 do
    if not self._slots[i] then
     self._slots[i] = ab
     break
    end
   end
   return ab
  end
  function u:SwapAbilities(aName, bName, aShow, bShow)
   swapCalls[#swapCalls + 1] = { u = self, a = aName, b = bName, aShow = aShow, bShow = bShow, at = now }
   local a = self._abilities[aName]
   local b = self._abilities[bName]
   if a then a:SetHidden(not aShow) end
   if b then b:SetHidden(not bShow) end
   local ai, bi
   for i = 0, 15 do
    if self._slots[i] == a then ai = i end
    if self._slots[i] == b then bi = i end
   end
   if ai and bi then
    self._slots[ai] = b
    self._slots[bi] = a
   elseif ai and b then
    self._slots[ai] = b
   end
  end
  return u
 end

 -- Install mock Source 2 globals
 _G.class = function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end
 _G.Vector = makeVec
 _G.VectorToAngles = function(v) return makeVec(0, math.deg(math.atan2(v.y or 0, v.x or 0)), 0) end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.EntIndexToHScript = function(idx) return entMap[idx] end
 _G.DoUniqueString = function(p) nextFxId = nextFxId + 1; return (p or "u") .. "_" .. tostring(nextFxId) end
 _G.GetGroundHeight = function() return 0 end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, 0) end
 _G.FindClearSpaceForUnit = function(u, p)
  clearSpaceCalls[#clearSpaceCalls + 1] = { u = u, pos = makeVec(p.x, p.y, p.z) }
  u:SetAbsOrigin(p)
 end
 _G.EmitSoundOnLocationWithCaster = function() end
 _G.LinkLuaModifier = function(name, file, motion) linkedMods[name] = { file = file, motion = motion } end
 _G.UTIL_Remove = function(o)
  if o and not o:IsNull() then
   o._null = true
   if o._isProp then activeProps[o._propId] = nil end
  end
 end
 _G.SpawnEntityFromTableSynchronous = function(_, tbl)
  nextFxId = nextFxId + 1
  local pid = nextFxId
  local e = {
   _isProp = true,
   _propId = pid,
   _null = false,
   _pos = tbl.origin or makeVec(0, 0, 0),
   IsNull = function(s) return s._null end,
   GetBoundingMins = function() return makeVec(-50, -50, 0) end,
   GetBoundingMaxs = function() return makeVec(50, 50, 10) end,
   SetModelScale = function() end,
   SetAngles = function() end,
   SetAbsOrigin = function(s, p) s._pos = p end,
   SetRenderColor = function() end,
  }
  activeProps[pid] = e
  return e
 end
 _G.GridNav = { IsTraversable = function() return true end, IsBlocked = function() return false end }
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   local id = nextFxId
   nextFxId = nextFxId + 1
   activeFx[id] = path
   fxCreated[#fxCreated + 1] = { id = id, path = path }
   fxCpWrites[id] = {}
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   if fxCpWrites[id] then
    fxCpWrites[id][#fxCpWrites[id] + 1] = { cp = cp, val = val }
   end
  end,
  SetParticleControlEnt = allowEntBind and function(_, id, cp, ent, attachType, attachName)
   if not allowEntBind then error("disabled") end
   fxEntBinds[#fxEntBinds + 1] = { id = id, cp = cp, ent = ent, attachType = attachType, attachName = attachName }
  end or nil,
  DestroyParticle = function(_, id)
   if not activeFx[id] then
    doubleDestroyed[#doubleDestroyed + 1] = id
    return
   end
   activeFx[id] = nil
  end,
  ReleaseParticleIndex = function(_, id)
   fxReleased[id] = true
   if poppedIds[id] then activeFx[id] = nil end
  end,
 }
 _G.ApplyDamage = function(tbl)
  local dmg = tonumber(tbl.damage) or 0
  damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, ability = tbl.ability, damage = dmg }
  if tbl.victim and tbl.victim:IsAlive() then
   tbl.victim:SetHealth(tbl.victim:GetHealth() - dmg)
  end
  return dmg
 end
 _G.FindUnitsInRadius = function(team, pos, _, radius, targetTeam)
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() and not u:IsNull() then
    local teamOk = (targetTeam == 3) or (targetTeam == 2 and u:GetTeamNumber() ~= team) or (targetTeam == 1 and u:GetTeamNumber() == team)
    local d = (u:GetAbsOrigin() - pos):Length2D()
    if teamOk and (radius <= 0 or radius >= 99999 or d <= radius) then
     out[#out + 1] = u
    end
   end
  end
  return out
 end
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
 }

 -- Enums
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.LUA_MODIFIER_MOTION_VERTICAL = 2
 _G.LUA_MODIFIER_MOTION_BOTH = 3
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 3
 _G.DAMAGE_TYPE_PURE = 4
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 32
 _G.DOTA_DAMAGE_FLAG_NON_LETHAL = 128
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_POINT_FOLLOW = 2
 _G.PATTACH_CUSTOMORIGIN = 3
 _G.ACT_DOTA_FLAIL = 1508
 _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 1
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 2
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 3
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 4
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 5
 _G.MODIFIER_PROPERTY_MODEL_SCALE = 6
 _G.MODIFIER_PROPERTY_EVASION_CONSTANT = 7
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 8
 _G.MODIFIER_PROPERTY_MOVESPEED_LIMIT = 9
 _G.MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT = 10
 _G.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 11
 _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 12
 _G.MODIFIER_STATE_OUT_OF_GAME = 1
 _G.MODIFIER_STATE_INVULNERABLE = 2
 _G.MODIFIER_STATE_STUNNED = 3
 _G.MODIFIER_STATE_UNSELECTABLE = 4
 _G.MODIFIER_STATE_ROOTED = 5
 _G.MODIFIER_STATE_DISARMED = 6
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 7
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 8

 package.loaded["winter.wardrobe"] = { refreshIo = function() end, hide = function() end }
 package.loaded["winter.trace"] = {
  event = function() end,
  log = function() end,
  particleCreate = function() end,
  particlePop = function(id, key, _, _, p, r)
   if id ~= nil then poppedIds[id] = true end
   pops[#pops + 1] = { id = id, key = key, pos = p and makeVec(p.x, p.y, p.z) or nil, r = r }
  end,
  particleDestroy = function() end,
  entityCreate = function() end,
  entityRemove = function() end,
 }

 local X
 X = {
  epoch = 1,
  fx = {
   oilFire = "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire.vpcf",
   oil = "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf",
   oilSpot = "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact_goop.vpcf",
   oilSmoke = "particles/units/heroes/hero_batrider/batrider_stickynapalm_smoke.vpcf",
   ropeBat = "particles/units/heroes/hero_batrider/batrider_flaming_lasso.vpcf",
   blastBat = "particles/units/heroes/hero_batrider/batrider_flamebreak_explosion.vpcf",
   ring = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
  },
  models = {
   pool = "models/props_nature/puddles_goodside_00.vmdl",
  },
  log = function() end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  particle = function(key, p, r)
   local id = ParticleManager:CreateParticle(X.fx[key] or key, PATTACH_WORLDORIGIN, nil)
   if p then ParticleManager:SetParticleControl(id, 0, p) end
   if r then ParticleManager:SetParticleControl(id, 1, makeVec(r, r, r)) end
   return id
  end,
  pop = function(key, p, r)
   pops[#pops + 1] = { key = key, pos = makeVec(p.x, p.y, p.z), r = r }
   local id = X.particle(key, p, r)
   ParticleManager:DestroyParticle(id, false)
  end,
  cut = function(id)
   if id then ParticleManager:DestroyParticle(id, false) end
  end,
  prop = function(k, p) return SpawnEntityFromTableSynchronous("prop_dynamic", { model = X.models[k], origin = p }) end,
  remove = function(o) UTIL_Remove(o) end,
  timer = function(h, delay, f, finish)
   local epoch = X.epoch
   local name = DoUniqueString("wc_pack")
   timers[name] = {
    name = name,
    active = true,
    nextAt = now + (delay or 0),
    fn = function()
     if epoch == X.epoch and X.valid(h) and not h.wcGone then
      local ok, nxt = pcall(f)
      if not ok then error(nxt) end
      if nxt then return nxt end
     end
     if finish then finish() end
     return nil
    end,
   }
  end,
  all = function(h, p, r, both)
   return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r, both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY)
  end,
  hurt = function(h, a, u, n, phys)
   return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n, damage_type = phys and DAMAGE_TYPE_PHYSICAL or DAMAGE_TYPE_MAGICAL })
  end,
  release = function(_, m) if m and not m:IsNull() then m:Destroy() end end,
  safe = function(_, p, q) return q end,
  arc = function(_, _, u, q)
   if u and u:IsAlive() then u:SetAbsOrigin(q) end
   return true
  end,
 }

 local R = {
  X = X,
  C = require("winter.roster_cfg"),
  modules = {},
  spells = {},
  skills = {},
  mods = {},
 }
 function R.mod(name, props, state)
  local k = "modifier_wc_" .. name
  local b = class({})
  _G[k] = b
  function b:IsPurgable() return false end
  function b:DeclareFunctions() return props or {} end
  function b:CheckState() return state or {} end
  return b
 end
 function R.buff(h, u, key, d, a) return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d }) end
 function R.val(a, k, f) local n = a and a:GetSpecialValueFor(k) or 0; return n > 0 and n or f end
 function R.foes(h, p, r, fn) for _, u in ipairs(X.all(h, p, r)) do if u.winterFoe then fn(u) end end end
 function R.allies() end
 function R.line(key, p, q)
  local id = X.particle(key, p)
  ParticleManager:SetParticleControl(id, 1, q)
  return id
 end
 function R.flash() end
 function R.skill(key, base, cast)
  local cl = class({})
  _G["wc_" .. key] = cl
  R.spells[key] = base
  R.skills[key] = cl
  return cl
 end
 function R.swap() end

 for _, mn in ipairs({ "winter.io_r7", "winter.support", "winter.modifier_wc_lasso_reverse", "winter.wc_lasso_release", "winter.arena_cfg", "winter.roster" }) do
  package.loaded[mn] = nil
 end

 local ArenaCfg = require("winter.arena_cfg")
 local C = R.C
 require("winter.support")(R)
 require("winter.modifier_wc_lasso_reverse")
 require("winter.wc_lasso_release")
 local F = R.modules.batrider
 assert(type(F.startBossReverseLasso) == "function", "F.startBossReverseLasso must be exported")
 assert(type(F.requestEarlyRelease) == "function", "F.requestEarlyRelease must be exported")
 assert(type(F.restoreLassoSlot) == "function", "F.restoreLassoSlot must be exported")
 assert(type(F.onBossThrowLand) == "function", "F.onBossThrowLand must be exported")
 assert(linkedMods.modifier_wc_lasso_reverse_orbit.motion == LUA_MODIFIER_MOTION_HORIZONTAL)
 assert(linkedMods.modifier_wc_lasso_reverse_throw.motion == LUA_MODIFIER_MOTION_BOTH)

 local function resetWorld()
  now = 100.0
  entMap = {}
  allUnits = {}
  timers = {}
  activeFx = {}
  fxCreated = {}
  fxCpWrites = {}
  fxEntBinds = {}
  fxReleased = {}
  poppedIds = {}
  doubleDestroyed = {}
  activeProps = {}
  damageLog = {}
  pops = {}
  clearSpaceCalls = {}
  swapCalls = {}
  allowEntBind = true
  package.loaded["winter.roster"] = nil
  X.epoch = X.epoch + 1
 end

 local function advance(totalDt, step)
  step = step or 0.025
  local target = now + totalDt
  while now < target - 1e-6 do
   local nxt = math.min(target, now + step)
   local dt = nxt - now
   now = nxt
   for _, u in ipairs(allUnits) do
    if not u:IsNull() then
     local snapshot = {}
     for _, mod in pairs(u._mods) do snapshot[#snapshot + 1] = mod end
     for _, mod in ipairs(snapshot) do
      if mod.IsNull and not mod:IsNull() then
       if mod._nextThink and now >= mod._nextThink - 1e-6 then
        mod._nextThink = now + (mod._interval or 0.5)
        if mod.OnIntervalThink then mod:OnIntervalThink() end
       end
       if not mod:IsNull() and mod._hasHoriz and mod.UpdateHorizontalMotion then
        mod:UpdateHorizontalMotion(u, dt)
       end
       if not mod:IsNull() and mod._hasVert and mod.UpdateVerticalMotion then
        mod:UpdateVerticalMotion(u, dt)
       end
      end
     end
    end
   end
   local guard = 0
   while guard < 100 do
    guard = guard + 1
    local earliest = nil
    for _, t in pairs(timers) do
     if t.active and t.nextAt <= now + 1e-6 then
      if not earliest or t.nextAt < earliest.nextAt then earliest = t end
     end
    end
    if not earliest then break end
    local res = earliest.fn()
    if res then earliest.nextAt = now + res else earliest.active = false end
   end
  end
 end

 local function setupBatrider(pos)
  local bat = makeUnit("npc_dota_hero_batrider", DOTA_TEAM_GOODGUYS, pos or makeVec(420, 0, 0))
  local napalm = bat:AddAbility("batrider_sticky_napalm", 4, { radius = 375, duration = 6 })
  local flame = bat:AddAbility("batrider_flamebreak", 4, { explosion_radius = 400, damage_impact = 120, damage_duration = 3, damage_per_second = 40, knockback_distance = 50, knockback_duration = 0.2, knockback_height = 40 })
  local lasso = bat:AddAbility("batrider_flaming_lasso", 3, { damage = 80 }, { cd = 60 })
  local bm = { h = bat, kind = "batrider", on = { 1, 1, 1, 1 } }
  bat._mods.modifier_winter_gifts = bm
  return bat, bm, napalm, flame, lasso
 end

 -- =========================================================================
 -- 1. Exact Mirror of Normal-Enemy Spin Law + Stationary Boss + Native Strip
 -- =========================================================================
 do
  resetWorld()
  local bat, bm, _, _, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss = makeUnit("npc_wc_boss_mirror", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, boss = true })
  local normBat, normBm, _, _, normLasso = setupBatrider(makeVec(0, 0, 0))
  local normEnemy = makeUnit("npc_dota_creep_badguys", DOTA_TEAM_BADGUYS, makeVec(420, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true })

  -- Pre-apply native modifiers on both boss and Batrider to verify immediate stripping
  boss:AddNewModifier(bat, lasso, "modifier_batrider_flaming_lasso", { duration = 4.0 })
  bat:AddNewModifier(bat, lasso, "modifier_batrider_flaming_lasso_self", { duration = 4.0 })
  normEnemy:AddNewModifier(normBat, normLasso, "modifier_batrider_flaming_lasso", { duration = 4.0 })

  lasso:StartCooldown(60)
  F.cast(bm, { unit = bat, ability = lasso, target = boss }, bat, bm.on)
  F.spin(normBm, normBat, normLasso, normEnemy)

  assert(not boss:HasModifier("modifier_batrider_flaming_lasso"), "Boss must strip modifier_batrider_flaming_lasso immediately")
  assert(not bat:HasModifier("modifier_batrider_flaming_lasso_self"), "Batrider must strip modifier_batrider_flaming_lasso_self immediately")
  assert(bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "Boss lasso must attach orbit modifier on Batrider")
  local relAb = bat:FindAbilityByName("wc_lasso_release")
  assert(relAb and not relAb:IsHidden() and lasso:IsHidden(), "R slot must swap to visible wc_lasso_release")
  assert(bat:GetAbilityByIndex(2) == relAb, "wc_lasso_release must occupy Lasso's original slot")
  assert(#fxEntBinds == 2 and fxEntBinds[1].ent == bat and fxEntBinds[2].ent == boss, "Leash FX must ent-bind CP0->bat, CP1->boss")

  -- Re-apply native modifiers mid-orbit -> must be stripped on subsequent tick
  boss:AddNewModifier(bat, lasso, "modifier_batrider_flaming_lasso", { duration = 4.0 })
  bat:AddNewModifier(bat, lasso, "modifier_batrider_flaming_lasso_self", { duration = 4.0 })

  local checkpoints = { 0.5, 1.0, 1.5, 2.0 }
  local prevT = 0
  for _, dt in ipairs(checkpoints) do
   advance(dt - prevT, 0.025)
   prevT = dt
   assert(not boss:HasModifier("modifier_batrider_flaming_lasso"), "Native boss lasso must stay stripped at dt=" .. dt)
   assert(not bat:HasModifier("modifier_batrider_flaming_lasso_self"), "Native self lasso must stay stripped at dt=" .. dt)
   local bp = boss:GetAbsOrigin()
   assert(bp.x == 0 and bp.y == 0 and bp.z == 0, "Boss must have 0 displacement at dt=" .. dt)
   local expectedR = 420 + 100 * dt
   local expectedAng = 4 * (dt + 0.095 * dt * dt)
   local expectedV = expectedR * 4 * (1 + 0.19 * dt)
   local om = bat:FindModifierByName("modifier_wc_lasso_reverse_orbit")
   local actualR = (bat:GetAbsOrigin() - bp):Length2D()
   local normR = (normEnemy:GetAbsOrigin() - normBat:GetAbsOrigin()):Length2D()
   assert(approx(actualR, expectedR, 1e-2), string.format("Boss orbit r(%.1f) mismatch: got %.4f expected %.4f", dt, actualR, expectedR))
   assert(approx(om.ang, expectedAng, 1e-2), string.format("Boss orbit theta(%.1f) mismatch: got %.4f expected %.4f", dt, om.ang, expectedAng))
   assert(approx(om.lastSpeed, expectedV, 1.0), string.format("Boss orbit v(%.1f) mismatch: got %.2f expected %.2f", dt, om.lastSpeed, expectedV))
   assert(math.abs(actualR - normR) <= 15, string.format("Boss orbit radius %.2f must mirror normal-enemy spin radius %.2f at dt=%.1f", actualR, normR, dt))
  end

  assert(boss:GetHealth() == 5000 - 4 * 40, "Boss must take 4x40=160 periodic Lasso ticks by dt=2.0 (got " .. tostring(5000 - boss:GetHealth()) .. ")")
  for _, cs in ipairs(clearSpaceCalls) do
   assert(cs.u ~= boss, "FindClearSpaceForUnit must NEVER be called on boss")
  end
  F.cleanup(bm)
  F.cleanup(normBm)
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0)
 end

 -- =========================================================================
 -- 2. Early R Release (0.15s guard, dt=0.8s release, CD restore, throw D, Flamebreak + oil ignition)
 -- =========================================================================
 do
  resetWorld()
  local bat, bm, napalm, flame, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss = makeUnit("npc_wc_boss_early", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, winterBoss = true })
  -- Wire winter.roster so wc_lasso_release exercises live Dota 2 lookup path!
  package.loaded["winter.roster"] = R

  lasso:StartCooldown(60)
  F.spin(bm, bat, lasso, boss)
  local relAb = bat:FindAbilityByName("wc_lasso_release")
  assert(relAb and not relAb:IsHidden() and lasso:IsHidden(), "wc_lasso_release must replace R on cast")

  -- Same-frame / double-tap guard at dt = 0.05s (< 0.15s): MUST be ignored!
  advance(0.05, 0.025)
  relAb:OnSpellStart()
  assert(bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "wc_lasso_release at dt=0.05s must be ignored by 0.15s guard")
  assert(not bat:HasModifier("modifier_wc_lasso_reverse_throw"), "dt=0.05s release must NOT throw Batrider")
  assert(not relAb:IsHidden() and lasso:IsHidden(), "dt=0.05s ignored release must keep wc_lasso_release active")

  -- Compute exact expected landing position for early release at dt = 0.8s
  local dtRel = 0.8
  local rRel = 420 + 100 * dtRel
  local angRel = 4 * (dtRel + 0.095 * dtRel * dtRel)
  local vRel = rRel * 4 * (1 + 0.19 * dtRel)
  local distRel = 1650 + vRel * 0.11
  local relStart = makeVec(math.cos(angRel) * rRel, math.sin(angRel) * rRel, 0)
  local tang = makeVec(-math.sin(angRel), math.cos(angRel), 0)
  local expectedLand = ArenaCfg.clampPointToCourt(makeVec(0, 0, 0), relStart + tang * distRel)

  -- Place an unignited oil pool and enemy at exact landing spot!
  napalm._cursorPos = expectedLand
  F.cast(bm, { unit = bat, ability = napalm }, bat, bm.on)
  assert(bm.oil and #bm.oil == 1 and not bm.oil[1].fire, "Precondition: oil pool starts unignited")
  local landFoe = makeUnit("npc_dota_creep_badguys", DOTA_TEAM_BADGUYS, expectedLand, { hp = 800, maxHp = 800, winterFoe = true })

  -- Advance to dt = 0.8s and re-press R (wc_lasso_release)
  advance(0.75, 0.025)
  local swapsBefore = #swapCalls
  relAb:OnSpellStart()

  assert(not bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "wc_lasso_release at dt=0.8s must end orbit immediately")
  local tm = bat:FindModifierByName("modifier_wc_lasso_reverse_throw")
  assert(tm ~= nil, "Early release must launch Batrider via modifier_wc_lasso_reverse_throw")
  assert(approx(tm.distance, distRel, 1.0), string.format("Early release throw distance mismatch: got %.2f expected %.2f", tm.distance, distRel))
  assert(not lasso:IsHidden() and relAb:IsHidden(), "Early release must restore batrider_flaming_lasso and hide wc_lasso_release")
  assert(bat:GetAbilityByIndex(2) == lasso, "Early release must swap batrider_flaming_lasso back to original slot")
  assert(approx(lasso._lastStartCd, 60 - 0.8, 0.05), string.format("Restored cooldown must match remaining CD (~59.2), got %s", tostring(lasso._lastStartCd)))
  assert(countMap(activeFx) == 2, "Only the 2 unignited oil pool FX (oilPool + oilSmoke) should remain (leash FX destroyed)")

  -- Idempotence: pressing wc_lasso_release again during throw must be a safe no-op!
  local swapsAfterRestore = #swapCalls
  relAb:OnSpellStart()
  assert(#swapCalls == swapsAfterRestore and swapsAfterRestore == swapsBefore + 1, "Duplicate wc_lasso_release must NOT double-swap")

  -- Advance through throw landing (0.68s) -> Flamebreak explodes & ignites overlapping oil pool!
  advance(0.75, 0.025)
  assert(not bat:HasModifier("modifier_wc_lasso_reverse_throw"), "Early release throw must finish cleanly")
  assert((bat:GetAbsOrigin() - expectedLand):Length2D() < 15, "Batrider must land at clamped tangential endpoint")
  local sawBlast, blastId = false, nil
  for _, p in ipairs(pops) do
   if p.key == "blastBat" then sawBlast = true; blastId = p.id end
  end
  assert(sawBlast, "Landing from early release must trigger Flamebreak blastBat explosion")
  assert(blastId and fxReleased[blastId], "blastBat one-shot FX must call ReleaseParticleIndex")
  local sawCp3, sawCp5 = false, false
  for _, w in ipairs(fxCpWrites[blastId] or {}) do
   if w.cp == 3 and w.val and (w.val - expectedLand):Length2D() < 15 then sawCp3 = true end
   if w.cp == 5 and w.val and (w.val - expectedLand):Length2D() < 15 then sawCp5 = true end
  end
  assert(sawCp3 and sawCp5, "blastBat must bind CP3=p and CP5=p at landing position")
  assert(bm.oil[1].fire == true, "Landing Flamebreak MUST ignite overlapping oil pool!")
  assert(landFoe:GetHealth() < 800, "Landing Flamebreak must deal impact damage to enemy at landing point")
  assert(landFoe:HasModifier("modifier_wc_bat_burn"), "Landing Flamebreak must apply modifier_wc_bat_burn")
  assert(boss:GetAbsOrigin().x == 0 and boss:GetAbsOrigin().y == 0, "Boss must remain unmoved after early release")
  assert(relAb and not F.restoreLassoSlot(bat, { swapActive = false }), "F.restoreLassoSlot must be idempotent")

  F.cleanup(bm)
  assert(countMap(activeFx) == 0 and countMap(activeProps) == 0 and #doubleDestroyed == 0)
 end

 -- =========================================================================
 -- 3. Natural Spin Completion (7.5s) -> Throw + CD Restore + Flamebreak + Oil Ignition
 -- =========================================================================
 do
  resetWorld()
  local bat, bm, napalm, _, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss = makeUnit("npc_wc_boss_nat", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, isBossMethod = true })
  lasso:StartCooldown(60)
  F.spin(bm, bat, lasso, boss)
  local relAb = bat:FindAbilityByName("wc_lasso_release")

  local dtNat = C.spinLife
  local rNat = 420 + 100 * dtNat
  local angNat = 4 * (dtNat + 0.095 * dtNat * dtNat)
  local vNat = rNat * 4 * (1 + 0.19 * dtNat)
  local distNat = 1650 + vNat * 0.11
  local startClamped = ArenaCfg.clampPointToCourt(makeVec(0, 0, 0), makeVec(math.cos(angNat) * rNat, math.sin(angNat) * rNat, 0))
  local expectedLand = ArenaCfg.clampPointToCourt(makeVec(0, 0, 0), startClamped + makeVec(-math.sin(angNat), math.cos(angNat), 0) * distNat)

  -- Advance 7.55s to let orbit finish naturally
  advance(7.55, 0.025)
  assert(not bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "Orbit must end naturally at 7.5s")
  local tm = bat:FindModifierByName("modifier_wc_lasso_reverse_throw")
  assert(tm ~= nil and approx(tm.distance, distNat, 10.0), "Natural spin end must throw with D=1650+v*0.11 (got " .. tostring(tm and tm.distance) .. " vs " .. tostring(distNat) .. ")")
  assert(not lasso:IsHidden() and relAb:IsHidden(), "Natural end must restore batrider_flaming_lasso slot")
  assert(approx(lasso._lastStartCd, 60 - 7.5, 0.1), "Natural end must restore remaining CD (~52.5), got " .. tostring(lasso._lastStartCd))
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0, "Leash FX must be destroyed when natural orbit ends")

  -- Place oil pool at actual throw endpoint right before landing!
  local predictedLand = ArenaCfg.clampPointToCourt(makeVec(0, 0, 0), tm.startPos + makeVec(tm.dirX, tm.dirY, 0) * tm.distance)
  napalm._cursorPos = predictedLand
  F.cast(bm, { unit = bat, ability = napalm }, bat, bm.on)
  assert(bm.oil[1].fire ~= true)

  advance(0.75, 0.025)
  assert(not bat:HasModifier("modifier_wc_lasso_reverse_throw"), "Natural throw must complete")
  local lim = ArenaCfg.courtLimit()
  assert(math.abs(bat:GetAbsOrigin().x) <= lim + 1e-2 and math.abs(bat:GetAbsOrigin().y) <= lim + 1e-2, "Natural throw must clamp inside court")
  assert(bm.oil[1].fire == true, "Natural throw landing Flamebreak must ignite overlapping oil pool!")
  assert(boss:GetAbsOrigin().x == 0 and boss:GetAbsOrigin().y == 0, "Boss must remain unmoved after natural spin & throw")
  assert(expectedLand ~= nil)

  F.cleanup(bm)
  assert(countMap(activeFx) == 0 and countMap(activeProps) == 0 and #doubleDestroyed == 0)
 end

 -- =========================================================================
 -- 4. Fallback Leash CP Updates (when SetParticleControlEnt is unavailable)
 -- =========================================================================
 do
  resetWorld()
  allowEntBind = false
  _G.ParticleManager.SetParticleControlEnt = nil
  local bat, bm, _, _, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss = makeUnit("npc_wc_boss_fb", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, boss = true })
  F.spin(bm, bat, lasso, boss)
  local leashId = fxCreated[1].id
  advance(1.0, 0.025)
  local lastCp0
  for _, w in ipairs(fxCpWrites[leashId]) do
   if w.cp == 0 then lastCp0 = w.val end
  end
  assert(lastCp0 and approx(lastCp0:Length2D(), 520, 1.0), "Fallback leash CP0 must track live growing radius 520u at dt=1.0")
  F.cleanup(bm)
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0)
 end

 -- =========================================================================
 -- 5. Terminal Abort Paths: NO throw, NO Flamebreak, ALWAYS restore R & CD, 0 leaks
 -- =========================================================================
 local abortCases = {
  "orbit_motion_interrupt",
  "orbit_stun",
  "orbit_hex",
  "orbit_bat_death_event",
  "orbit_bat_death_tick",
  "orbit_boss_death_event",
  "orbit_boss_death_tick",
  "orbit_cleanup",
  "throw_cleanup",
  "throw_bat_death_event",
  "throw_vertical_interrupt",
  "silence_blocks_release",
 }
 for _, case in ipairs(abortCases) do
  resetWorld()
  local bat, bm, _, _, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss = makeUnit("npc_wc_boss_" .. case, DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, boss = true })
  lasso:StartCooldown(60)
  F.spin(bm, bat, lasso, boss)
  local relAb = bat:FindAbilityByName("wc_lasso_release")
  advance(0.4, 0.025)

  if case == "orbit_motion_interrupt" then
   bat:FindModifierByName("modifier_wc_lasso_reverse_orbit"):OnHorizontalMotionInterrupted()
  elseif case == "orbit_stun" then
   bat._stunned = true
   advance(0.05, 0.025)
  elseif case == "orbit_hex" then
   bat._hexed = true
   advance(0.05, 0.025)
  elseif case == "orbit_bat_death_event" then
   bat._alive = false
   F.death(bm, { unit = bat }, bat, bm.on)
  elseif case == "orbit_bat_death_tick" then
   bat._alive = false
   advance(0.05, 0.025)
  elseif case == "orbit_boss_death_event" then
   boss._alive = false
   F.death(bm, { unit = boss }, bat, bm.on)
  elseif case == "orbit_boss_death_tick" then
   boss._alive = false
   advance(0.05, 0.025)
  elseif case == "orbit_cleanup" then
   F.cleanup(bm)
  elseif case == "throw_cleanup" then
   relAb:OnSpellStart()
   advance(0.2, 0.025)
   F.cleanup(bm)
  elseif case == "throw_bat_death_event" then
   relAb:OnSpellStart()
   advance(0.2, 0.025)
   bat._alive = false
   F.death(bm, { unit = bat }, bat, bm.on)
  elseif case == "throw_vertical_interrupt" then
   relAb:OnSpellStart()
   advance(0.2, 0.025)
   bat:FindModifierByName("modifier_wc_lasso_reverse_throw"):OnVerticalMotionInterrupted()
  elseif case == "silence_blocks_release" then
   bat._silenced = true
   relAb:OnSpellStart()
   assert(bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "Silenced Batrider must NOT trigger early release wc_lasso_release")
   F.cleanup(bm)
  end

  assert(not bat:HasModifier("modifier_wc_lasso_reverse_orbit"), case .. ": orbit modifier must be removed")
  assert(not bat:HasModifier("modifier_wc_lasso_reverse_throw"), case .. ": throw modifier must NOT remain active")
  assert(not lasso:IsHidden() and relAb:IsHidden(), case .. ": batrider_flaming_lasso must be restored and wc_lasso_release hidden")
  assert(lasso._lastStartCd and lasso._lastStartCd > 50 and lasso._lastStartCd <= 60, case .. ": remaining CD must be restored accurately (got " .. tostring(lasso._lastStartCd) .. ")")
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0, case .. ": 0 leaked/double-destroyed leash FX")
  local sawBlast = false
  for _, p in ipairs(pops) do
   if p.key == "blastBat" then sawBlast = true end
  end
  assert(not sawBlast, case .. ": aborted/interrupted Lasso MUST NOT trigger Flamebreak")
  for _, cs in ipairs(clearSpaceCalls) do
   assert(cs.u ~= boss, case .. ": FindClearSpaceForUnit must NEVER be called on boss")
  end
 end

 -- Re-cast boss lasso while prior boss lasso is active: old leash destroyed, slot restored & re-swapped cleanly!
 do
  resetWorld()
  local bat, bm, _, _, lasso = setupBatrider(makeVec(420, 0, 0))
  local boss1 = makeUnit("npc_wc_boss_r1", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, boss = true })
  local boss2 = makeUnit("npc_wc_boss_r2", DOTA_TEAM_BADGUYS, makeVec(200, 0, 0), { hp = 5000, maxHp = 5000, winterFoe = true, boss = true })
  lasso:StartCooldown(60)
  F.spin(bm, bat, lasso, boss1)
  advance(0.4, 0.025)
  F.spin(bm, bat, lasso, boss2)
  assert(countMap(activeFx) == 1 and #doubleDestroyed == 0, "Re-cast must destroy prior leash leaving exactly 1 active leash")
  local relAb = bat:FindAbilityByName("wc_lasso_release")
  assert(relAb and not relAb:IsHidden() and lasso:IsHidden(), "Re-cast must keep wc_lasso_release active on R slot")
  F.cleanup(bm)
  assert(not lasso:IsHidden() and relAb:IsHidden() and countMap(activeFx) == 0 and #doubleDestroyed == 0)
 end

 -- =========================================================================
 -- 6. Strict Client-VM Safety Check (modifier_wc_lasso_reverse & wc_lasso_release)
 -- =========================================================================
 do
  local savedIsServer, savedIsClient = _G.IsServer, _G.IsClient
  local savedReq = _G.require
  local clientRequires = {}
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.require = function(modName)
   clientRequires[#clientRequires + 1] = modName
   return savedReq(modName)
  end
  package.loaded["winter.modifier_wc_lasso_reverse"] = nil
  package.loaded["winter.wc_lasso_release"] = nil
  require("winter.modifier_wc_lasso_reverse")
  require("winter.wc_lasso_release")
  -- Calling OnSpellStart on Client VM must be a complete no-op
  local called = false
  local fakeAb = setmetatable({ GetCaster = function() called = true end }, { __index = _G.wc_lasso_release })
  fakeAb:OnSpellStart()
  _G.require = savedReq
  _G.IsServer = savedIsServer
  _G.IsClient = savedIsClient
  assert(#clientRequires == 2, "0 inner requires allowed on Client VM (got: " .. table.concat(clientRequires, ", ") .. ")")
  assert(not called, "wc_lasso_release:OnSpellStart must no-op on Client VM")
 end

 print("[WC] Package 6 Track 6B-2 Batrider Mirror Lasso tests passed (exact growth law, 0.15s guard, early R release, CD restore, Flamebreak oil ignition, all abort paths, Client-VM safety)")
end

local function run()
 local savedG = {}
 for k, v in pairs(_G) do savedG[k] = v end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local ok, err = pcall(runSuite)

 for k in pairs(_G) do if savedG[k] == nil then _G[k] = nil end end
 for k, v in pairs(savedG) do _G[k] = v end
 for k in pairs(package.loaded) do if savedLoaded[k] == nil then package.loaded[k] = nil end end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end

 if not ok then error(err, 0) end
 return true
end

if (...) == nil then
 local src = debug.getinfo(1, "S").source
 local dir = src:match("^@?(.*)[/\\][^/\\]+$") or "."
 local vscripts = dir:gsub("[/\\]winter$", "")
 package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path
 run()
 os.exit(0)
end

return { run = run }
