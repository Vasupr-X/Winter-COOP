-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Package 5 Wave 5A Track 3:
--   (a) Io 1-cast Portal Pair + Benevolent Companion Arcana TI7 visuals + exit lockout + cleanup
--   (b) Io Empathy Package 6 §6 reversal: positive buffs NEVER split + dedup ordering + strict exclusions
--   (c) Brewmaster Primal Split SetActivated guard + Walrus Launch & Walrus Kick (750u, clamped, upright)
--   (d) Batrider cohesive Napalm/Flamebreak/Salvo + Boss Reverse-Spin Flaming Lasso (orbit + throw + cleanup)
--   (e) Strict Client-VM load check for modifier_wc_walrus_motion & modifier_wc_lasso_reverse
-- Exposes: return { run = function() ... end } and also supports direct CLI execution.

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

local function runSuite()
 local now = 100.0
 local nextEntIdx = 1
 local nextFxId = 1
 local entMap = {}
 local allUnits = {}
 local timers = {}
 local activeFx = {}
 local fxCreated = {}
 local fxDestroyLog = {}
 local fxCpWrites = {}
 local fxEntBinds = {}
 local fxReleased = {}
 local poppedIds = {}
 local doubleDestroyed = {}
 local eventOrder = {}
 local activeProps = {}
 local damageLog = {}
 local pops = {}
 local clearSpaceCalls = {}
 local linkedMods = {}
 local blockedFn = function() return false end
 local heightFn = function() return 0 end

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
   _cdRem = 0,
   _mana = opts.mana or 0,
   _hidden = opts.hidden or false,
   _activated = true,
   _toggle = false,
   _caster = opts.caster,
   _cursorTarget = nil,
   _cursorPos = makeVec(0, 0, 0),
   _behavior = opts.behavior or 0,
   _null = false,
   _refunds = 0,
   _endCds = 0,
   BaseClass = {
    GetCooldown = function() return opts.cd or 0 end,
    GetManaCost = function() return opts.mana or 0 end,
    GetCastRange = function() return opts.castRange or 1000 end,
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
  function ab:EndCooldown() self._cdRem = 0; self._endCds = self._endCds + 1 end
  function ab:RefundManaCost() self._refunds = self._refunds + 1 end
  function ab:GetCastRange() return opts.castRange or 1000 end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(h) self._hidden = h end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(a) self._activated = a end
  function ab:GetBehaviorInt() return self._behavior end
  function ab:GetToggleState() return self._toggle end
  function ab:ToggleAbility() self._toggle = not self._toggle; if self.OnToggle then self:OnToggle() end end
  function ab:OnSpellStart() end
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
   _isHero = (opts.isHero ~= false),
   _isIllusion = opts.isIllusion or false,
   _mods = {},
   _abilities = {},
   _stops = 0,
   _stunned = false,
   _rooted = false,
   winterFoe = opts.winterFoe or false,
   boss = opts.boss or false,
   winterBoss = opts.winterBoss or false,
   _isBossMethod = opts.isBossMethod or false,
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
  function u:GetPlayerOwnerID() return 0 end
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
  function u:IsRealHero() return self._isHero end
  function u:IsIllusion() return self._isIllusion end
  function u:IsInvulnerable() return self._invuln end
  function u:IsOutOfGame() return self._outOfGame end
  function u:IsStunned() return self._stunned end
  function u:IsRooted() return self._rooted end
  function u:HasScepter() return false end
  function u:HasShard() return false end
  function u:PassivesDisabled() return false end
  function u:Stop() self._stops = self._stops + 1 end
  function u:EmitSound(name)
  self._sounds = self._sounds or {}
  self._sounds[#self._sounds + 1] = name
 end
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
  function u:GetAbilityByIndex(i) return self._abilities["__slot_" .. tostring(i)] end
  function u:AddAbility(n, lvl, specials, aopts)
   local ao = aopts or {}
   ao.caster = self
   local ab = makeAbility(n, lvl or 1, specials, ao)
   self._abilities[n] = ab
   for i = 0, 5 do
    if not self._abilities["__slot_" .. tostring(i)] then
     self._abilities["__slot_" .. tostring(i)] = ab
     break
    end
   end
   return ab
  end
  function u:SwapAbilities(aName, bName, aShow, bShow)
   local a = self._abilities[aName]
   local b = self._abilities[bName]
   if a then a:SetHidden(not aShow) end
   if b then b:SetHidden(not bShow) end
   local ai, bi
   for i = 0, 5 do
    if self._abilities["__slot_" .. tostring(i)] == a then ai = i end
    if self._abilities["__slot_" .. tostring(i)] == b then bi = i end
   end
   if ai and bi then
    self._abilities["__slot_" .. tostring(ai)] = b
    self._abilities["__slot_" .. tostring(bi)] = a
   elseif ai and b then
    self._abilities["__slot_" .. tostring(ai)] = b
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
 _G.DoUniqueString = function(p)
  nextFxId = nextFxId + 1
  return (p or "u") .. "_" .. tostring(nextFxId)
 end
 _G.GetGroundHeight = function(p) return heightFn(p) end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, heightFn(p)) end
 _G.FindClearSpaceForUnit = function(u, p)
  clearSpaceCalls[#clearSpaceCalls + 1] = { u = u, pos = makeVec(p.x, p.y, p.z) }
  u:SetAbsOrigin(p)
 end
 _G.EmitSoundOnLocationWithCaster = function() end
 _G.LinkLuaModifier = function(name, file, motion)
  linkedMods[name] = { file = file, motion = motion }
 end
 _G.UTIL_Remove = function(o)
  if o and not o:IsNull() then
   o._null = true
   if o._isProp then
    activeProps[o._propId] = nil
    eventOrder[#eventOrder + 1] = "prop_remove"
   end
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
   _model = tbl.model,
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
 _G.GridNav = {
  IsTraversable = function(_, p) return not blockedFn(p) end,
  IsBlocked = function(_, p) return blockedFn(p) end,
 }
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
  SetParticleControlEnt = function(_, id, cp, ent, attachType, attachName)
   fxEntBinds[#fxEntBinds + 1] = { id = id, cp = cp, ent = ent, attachType = attachType, attachName = attachName }
  end,
  DestroyParticle = function(_, id, immediate)
   if not activeFx[id] then
    doubleDestroyed[#doubleDestroyed + 1] = id
    return
   end
   fxDestroyLog[#fxDestroyLog + 1] = { id = id, path = activeFx[id], immediate = immediate }
   eventOrder[#eventOrder + 1] = "fx_destroy:" .. tostring(activeFx[id]) .. ":" .. tostring(immediate)
   activeFx[id] = nil
  end,
  ReleaseParticleIndex = function(_, id)
   fxReleased[id] = true
   if poppedIds[id] then activeFx[id] = nil end
  end,
 }
 _G.ApplyDamage = function(tbl)
  local dmg = tonumber(tbl.damage) or 0
  damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, damage = dmg, damage_type = tbl.damage_type }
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
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, name, fn, delay)
     timers[name] = { name = name, fn = fn, nextAt = now + (delay or 0), active = true }
    end,
   }
  end,
 }

 -- Enums
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.LUA_MODIFIER_MOTION_VERTICAL = 2
 _G.LUA_MODIFIER_MOTION_BOTH = 3
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 3
 _G.DAMAGE_TYPE_PURE = 4
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 32
 _G.DOTA_DAMAGE_FLAG_NON_LETHAL = 128
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.FIND_UNITS_EVERYWHERE = -1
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
 _G.DOTA_ABILITY_BEHAVIOR_AURA = 512

 -- Stub wardrobe & trace
 package.loaded["winter.wardrobe"] = { refreshIo = function() end, hide = function() end }
 package.loaded["winter.trace"] = {
  event = function() end,
  log = function() end,
  particleCreate = function() end,
  particlePop = function(id, key, _, _, p, r)
   if id ~= nil then poppedIds[id] = true end
   pops[#pops + 1] = { id = id, key = key, pos = p, r = r }
  end,
  particleDestroy = function() end,
  entityCreate = function() end,
  entityRemove = function() end,
 }

 -- Minimal X & R harness
 local X
 X = {
  epoch = 1,
  fx = {
   link = "particles/units/heroes/hero_wisp/wisp_tether.vpcf",
   dome = "particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf",
   rift = "particles/units/heroes/hero_puck/puck_waning_rift.vpcf",
   oilFire = "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire.vpcf",
   oilFireB = "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire_b.vpcf",
   oilPool = "particles/units/heroes/hero_batrider/batrider_oil_pool.vpcf",
   oilPoolColor = "particles/units/heroes/hero_batrider/batrider_oil_pool_color.vpcf",
   oil = "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf",
   oilSmoke = "particles/units/heroes/hero_batrider/batrider_stickynapalm_smoke.vpcf",
   ropeBat = "particles/units/heroes/hero_batrider/batrider_flaming_lasso.vpcf",
   blastBat = "particles/units/heroes/hero_batrider/batrider_flamebreak_explosion.vpcf",
   pitchTrail = "particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf",
   calldownMarker = "particles/units/heroes/hero_gyrocopter/gyro_calldown_marker.vpcf",
   ring = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   slam = "particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf",
   brewpop = "particles/units/heroes/hero_brewmaster/brewmaster_barrel_of_ale_glow.vpcf",
   fire5 = "particles/units/heroes/hero_batrider/batrider_firefly.vpcf",
  },
  models = {
   molotov = "models/heroes/batrider/batrider_molotov.vmdl",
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
   pops[#pops + 1] = { key = key, pos = p, r = r }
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
  safe = function(_, p, q)
   local v = q - p
   local n = math.max(1, math.ceil(v:Length2D() / 32))
   local last = p
   for i = 1, n do
    local t = GetGroundPosition(p + v * (i / n))
    if blockedFn(t) then break end
    last = t
   end
   return last
  end,
  arc = function(_, _, u, q)
   if u and u:IsAlive() then u:SetAbsOrigin(q) end
   return true
  end,
 }

 local R = {
  X = X,
  C = require("winter.roster_cfg"),
  modules = { silencer = { tick = function() end } },
  spells = {},
  skills = {},
  mods = {},
 }
 function R.mod(name, props, state)
  local k = "modifier_wc_" .. name
  local b = class({})
  _G[k] = b
  R.mods[#R.mods + 1] = k
  function b:IsPurgable() return false end
  function b:DeclareFunctions() return props or {} end
  function b:CheckState() return state or {} end
  return b
 end
 function R.buff(h, u, key, d, a) return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d }) end
 function R.val(a, k, f) local n = a and a:GetSpecialValueFor(k) or 0; return n > 0 and n or f end
 function R.foes(h, p, r, fn) for _, u in ipairs(X.all(h, p, r)) do if u.winterFoe then fn(u) end end end
 function R.allies(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r, true)) do
   if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber() == h:GetTeamNumber() then fn(u) end
  end
 end
 function R.line(key, p, q)
  local id = X.particle(key, p)
  ParticleManager:SetParticleControl(id, 1, q)
  return id
 end
 function R.flash() end
 function R.skill(key, base, cast, custom)
  local cl = class({})
  _G["wc_" .. key] = cl
  R.spells[key] = base
  R.skills[key] = cl
  cl._cast = cast
  local function fire(a)
   local h = a:GetCaster()
   local m = h:FindModifierByName("modifier_winter_gifts")
   if not m then return end
   cast(m, a, h:FindAbilityByName(base), h, a:GetCursorTarget(), a:GetCursorPosition())
  end
  if custom == "toggle" then cl.OnToggle = fire else cl.OnSpellStart = fire end
  return cl
 end
 function R.swap(m, key, on)
  local h = m.h
  local base = R.spells[key]
  local o = h:FindAbilityByName(base)
  if not o then return end
  m.switch = m.switch or {}
  local a = h:FindAbilityByName("wc_" .. key)
  if (m.switch[key] or false) == on then return a end
  if not a then a = h:AddAbility("wc_" .. key) end
  h:SwapAbilities(base, "wc_" .. key, not on, on)
  m.switch[key] = on
  return a
 end

 -- Clear cached modules so this suite tests fresh loads
 for _, mn in ipairs({ "winter.io_r7", "winter.support", "winter.modes", "winter.link_modifiers", "winter.modifier_wc_walrus_motion", "winter.modifier_wc_lasso_reverse", "winter.arena_cfg" }) do
  package.loaded[mn] = nil
 end

 local IoR7 = require("winter.io_r7")
 local ArenaCfg = require("winter.arena_cfg")
 require("winter.support")(R)
 require("winter.modes")(R)
 -- Simulate LinkLuaModifier loading both new Client-VM-safe modifier scripts on server
 require("winter.modifier_wc_walrus_motion")
 require("winter.modifier_wc_lasso_reverse")

 local I = R.modules.wisp
 local B = R.modules.brewmaster
 local F = R.modules.batrider

 -- Verify all 5 modifiers were registered via LinkLuaModifier with exact motion flags
 assert(linkedMods.modifier_wc_walrus_launch and linkedMods.modifier_wc_walrus_launch.file == "winter/modifier_wc_walrus_motion" and linkedMods.modifier_wc_walrus_launch.motion == LUA_MODIFIER_MOTION_VERTICAL)
 assert(linkedMods.modifier_wc_walrus_kick and linkedMods.modifier_wc_walrus_kick.file == "winter/modifier_wc_walrus_motion" and linkedMods.modifier_wc_walrus_kick.motion == LUA_MODIFIER_MOTION_BOTH)
 assert(linkedMods.modifier_wc_lasso_reverse_orbit and linkedMods.modifier_wc_lasso_reverse_orbit.file == "winter/modifier_wc_lasso_reverse" and linkedMods.modifier_wc_lasso_reverse_orbit.motion == LUA_MODIFIER_MOTION_HORIZONTAL)
 assert(linkedMods.modifier_wc_lasso_reverse_throw and linkedMods.modifier_wc_lasso_reverse_throw.file == "winter/modifier_wc_lasso_reverse" and linkedMods.modifier_wc_lasso_reverse_throw.motion == LUA_MODIFIER_MOTION_BOTH)
 assert(linkedMods.modifier_wc_bat_burn and linkedMods.modifier_wc_bat_burn.file == "winter/modifier_wc_lasso_reverse" and linkedMods.modifier_wc_bat_burn.motion == LUA_MODIFIER_MOTION_NONE)

 -- Verify centralized LinkModifiers.registerAll() registers Brewmaster motions idempotently
 local savedLinked = linkedMods
 linkedMods = {}
 local LinkModifiers = require("winter.link_modifiers")
 local regCount = LinkModifiers.registerAll()
 assert(regCount >= 20, "LinkModifiers.registerAll() must register standalone Client-VM-safe modifiers")
 assert(linkedMods.modifier_wc_walrus_launch and linkedMods.modifier_wc_walrus_launch.motion == LUA_MODIFIER_MOTION_VERTICAL, "Central registry must link modifier_wc_walrus_launch as MOTION_VERTICAL")
 assert(linkedMods.modifier_wc_walrus_kick and linkedMods.modifier_wc_walrus_kick.motion == LUA_MODIFIER_MOTION_BOTH, "Central registry must link modifier_wc_walrus_kick as MOTION_BOTH")
 linkedMods = savedLinked

 local function bindSkill(ab, cls)
  if cls.OnSpellStart then ab.OnSpellStart = cls.OnSpellStart end
  if cls.OnToggle then ab.OnToggle = cls.OnToggle end
  if cls.CastFilterResultLocation then ab.CastFilterResultLocation = cls.CastFilterResultLocation end
  return ab
 end

 local function advance(totalDt, step)
  step = step or 0.025
  local target = now + totalDt
  while now < target - 1e-6 do
   local nxt = math.min(target, now + step)
   local dt = nxt - now
   now = nxt
   -- Step modifier motion controllers & interval thinks
   for _, u in ipairs(allUnits) do
    if not u:IsNull() then
     local snapshot = {}
     for _, mod in pairs(u._mods) do snapshot[#snapshot + 1] = mod end
     for _, mod in ipairs(snapshot) do
      if mod.IsNull and not mod:IsNull() then
       if mod._nextThink and now >= mod._nextThink then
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
   -- Step context timers
   local guard = 0
   while guard < 100 do
    guard = guard + 1
    local earliest = nil
    for _, t in pairs(timers) do
     if t.active and t.nextAt <= now then
      if not earliest or t.nextAt < earliest.nextAt then earliest = t end
     end
    end
    if not earliest then break end
    local res = earliest.fn()
    if res then earliest.nextAt = now + res else earliest.active = false end
   end
  end
 end

 local function resetWorld()
  now = 100.0
  entMap = {}
  allUnits = {}
  timers = {}
  activeFx = {}
  fxCreated = {}
  fxDestroyLog = {}
  fxCpWrites = {}
  fxEntBinds = {}
  fxReleased = {}
  poppedIds = {}
  doubleDestroyed = {}
  eventOrder = {}
  activeProps = {}
  damageLog = {}
  pops = {}
  clearSpaceCalls = {}
  blockedFn = function() return false end
  heightFn = function() return 0 end
  X.epoch = X.epoch + 1
  IoR7.clearPortals()
  IoR7.empathyGuard = false
  IoR7.empathyModGuard = false
 end

 -- =========================================================================
 -- (a) Io 1-Cast Portal Pair + Benevolent Companion Arcana TI7 Visuals
 -- =========================================================================
 do
  resetWorld()
  local pairBad, errBad = IoR7.placePortalPair("k1", { x = 0, y = 0, z = 0 }, { x = 100, y = 0, z = 0 }, now, "k1")
  assert(pairBad == nil and errBad == "too_close_to_other_portal", "placePortalPair must reject < portalMinSeparation")
  local pairOk = IoR7.placePortalPair("k1", { x = 0, y = 0, z = 0 }, { x = 600, y = 0, z = 0 }, now, "k1")
  assert(pairOk and pairOk.active == true and pairOk.lockouts["k1"] == "a", "placePortalPair must activate immediately with initial self-lockout on end 'a'")
  local g1 = pairOk.gen
  local pairOk2 = IoR7.placePortalPair("k1", { x = 0, y = 0, z = 0 }, { x = 700, y = 0, z = 0 }, now, nil)
  assert(pairOk2.gen > g1, "placePortalPair must increment monotonic _portalGenSeq")
  IoR7.clearPortals()

  local ioH = makeUnit("npc_dota_hero_wisp", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0))
  ioH:AddAbility("wisp_relocate", 3)
  local moveAb = bindSkill(ioH:AddAbility("wc_move", 3), R.skills.move)
  local im = { h = ioH, on = { 1, 1, 1, 1 }, links = {}, linksExit = {} }
  ioH._mods.modifier_winter_gifts = im

  -- CastFilter rejects too close (<300u) and blocked GridNav
  assert(moveAb:CastFilterResultLocation(makeVec(200, 0, 0)) == UF_FAIL_CUSTOM, "CastFilterResultLocation must reject <300u from Io")
  blockedFn = function(p) return p.x > 950 end
  assert(moveAb:CastFilterResultLocation(makeVec(1000, 0, 0)) == UF_FAIL_CUSTOM, "CastFilterResultLocation must reject blocked target")
  -- Block exact angle=0 spot (130, 0) so spiral search picks a fallback angle!
  blockedFn = function(p) return (p.x > 100 and p.x < 160 and math.abs(p.y) < 30) end
  assert(moveAb:CastFilterResultLocation(makeVec(800, 0, 0)) == UF_SUCCESS)
  moveAb._cursorPos = makeVec(800, 0, 0)
  moveAb:OnSpellStart()

  assert(im.portals and im.portals.active == true, "1-cast wc_move must immediately activate portal pair")
  assert(im.portals.lockouts[ioH:entindex()] == "a", "1-cast wc_move must lock out Io initially on portal A")
  assert((makeVec(im.portals.a.x, im.portals.a.y, 0) - makeVec(im.portals.b.x, im.portals.b.y, 0)):Length2D() >= IoR7.CFG.portalMinSeparation)
  assert(countMap(activeFx) == 2, "1-cast wc_move must create 2 persistent Arcana FX")
  local sawA, sawB = false, false
  for _, fx in ipairs(fxCreated) do
   if fx.path == "particles/econ/items/wisp/wisp_relocate_marker_ti7.vpcf" then sawA = true end
   if fx.path == "particles/econ/items/wisp/wisp_relocate_marker_ti7_endpoint.vpcf" then sawB = true end
  end
  assert(sawA and sawB, "Io portals must use wisp_relocate_marker_ti7 and _endpoint VFX")

  -- Io standing on A must NOT teleport immediately because of initial self-lockout
  ioH:SetAbsOrigin(makeVec(im.portals.a.x, im.portals.a.y, 0))
  advance(0.12, 0.05)
  assert((ioH:GetAbsOrigin() - makeVec(im.portals.a.x, im.portals.a.y, 0)):Length2D() < 1, "Initial self-lockout must stop immediate cast self-teleport")

  -- Walk outside > portalExitLockoutRadius then step back into A -> teleports with depart & arrive TI7 bursts!
  ioH:SetAbsOrigin(makeVec(im.portals.a.x - 250, im.portals.a.y, 0))
  advance(0.06, 0.05)
  ioH:SetAbsOrigin(makeVec(im.portals.a.x, im.portals.a.y, 0))
  advance(0.06, 0.05)
  assert((ioH:GetAbsOrigin() - makeVec(im.portals.b.x, im.portals.b.y, 0)):Length2D() < 20, "Io must teleport after clearing exit lockout")
  local sawTpIn, sawTpOut = false, false
  for _, p in ipairs(pops) do
   if p.key == "portalTp" then sawTpIn = true end
   if p.key == "portalTpOut" then sawTpOut = true end
  end
  assert(sawTpIn and sawTpOut, "Portal traversal must emit portalTp depart & portalTpOut arrive bursts")

  -- Cleanup destroys both persistent FX cleanly with 0 leaks & 0 double-destroys
  I.cleanup(im)
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0 and im.portals == nil, "I.cleanup must destroy both portal FX cleanly")
 end

 -- =========================================================================
 -- (b) Io Empathy Package 6 §6: Positive Buffs NEVER Split + Exclusions + Self/Friendly Damage
 -- =========================================================================
 do
  resetWorld()
  local ioH = makeUnit("npc_dota_hero_wisp", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0))
  local a1 = makeUnit("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, makeVec(100, 0, 0))
  local a2 = makeUnit("npc_dota_hero_pudge", DOTA_TEAM_GOODGUYS, makeVec(150, 0, 0))
  local a3 = makeUnit("npc_dota_hero_lich", DOTA_TEAM_GOODGUYS, makeVec(200, 0, 0))
  local unlinked = makeUnit("npc_dota_hero_chen", DOTA_TEAM_GOODGUYS, makeVec(300, 0, 0))
  local enemy = makeUnit("npc_dota_hero_axe", DOTA_TEAM_BADGUYS, makeVec(400, 0, 0))
  local im = { h = ioH, on = { 1, 0, 1, 0 }, links = { [a1] = 1, [a2] = 2, [a3] = 3 } }

  -- Package 6 §6 reversal: positive buffs (Glimmer Cape, Solar Crest, Bloodlust, Pavise, Force Staff, Lotus, Overcharge) MUST NEVER split!
  for _, pos in ipairs({
   { parent = a1, caster = a2, name_const = "modifier_item_glimmer_cape_fade", duration = 10.0 },
   { parent = a1, caster = a2, name_const = "modifier_item_solar_crest_armor_addition", duration = 8.0 },
   { parent = a1, caster = a2, name_const = "modifier_item_pavise_shield", duration = 8.0 },
   { parent = a1, caster = a2, name_const = "modifier_item_force_staff_active", duration = 3.0 },
   { parent = a1, caster = a2, name_const = "modifier_item_lotus_orb_active", duration = 6.0 },
   { parent = a1, caster = a2, name_const = "modifier_ogre_magi_bloodlust", duration = 30.0 },
   { parent = a1, caster = ioH, name_const = "modifier_wisp_overcharge", duration = 8.0 },
  }) do
   local orig = pos.duration
   local allow, plan = I.filterModifierGained(im, pos)
   assert(allow == true and plan == nil and pos.duration == orig, "Package 6 §6: positive buff must NEVER split: " .. pos.name_const)
   assert(ioH._mods[pos.name_const] == nil and a2._mods[pos.name_const] == nil and a3._mods[pos.name_const] == nil, "Package 6 §6: 0% propagated for " .. pos.name_const)
  end

  -- Unlinked hero hitting same-frame nil-ability enemy stun MUST NOT burn dedup key for linked ally!
  local unlinkedStun = { parent = unlinked, caster = enemy, name_const = "modifier_stunned", duration = 4.0 }
  local _, pu = I.filterModifierGained(im, unlinkedStun)
  assert(pu == nil and unlinkedStun.duration == 4.0, "Unlinked hero must not trigger Empathy")
  local linkedStun = { parent = a1, caster = enemy, name_const = "modifier_stunned", duration = 4.0 }
  local _, pl = I.filterModifierGained(im, linkedStun)
  assert(pl and pl.applied == true, "Dedup key must NOT be burned by unrelated unlinked hero")

  -- Strict exclusions remain enforced
  for _, bad in ipairs({
   { parent = a1, caster = a2, name_const = "modifier_wisp_tether_haste", duration = 5.0 },
   { parent = a1, caster = a2, name_const = "modifier_dazzle_shallow_grave", duration = 5.0 },
   { parent = a1, caster = a1, name_const = "modifier_item_glimmer_cape_fade", duration = 5.0 },
   { parent = a1, caster = a2, name_const = "modifier_item_phase_boots", duration = 3.0 },
   { parent = a1, caster = enemy, name_const = "modifier_wc_charge", duration = 5.0 },
   { parent = a1, caster = a2, name_const = "modifier_some_aura", duration = 4.0, ability = makeAbility("aura_ab", 1, {}, { behavior = DOTA_ABILITY_BEHAVIOR_AURA }) },
  }) do
   local orig = bad.duration
   local okA, bp = I.filterModifierGained(im, bad)
   assert(okA == true and bp == nil and bad.duration == orig, "Excluded modifier must stay blocked: " .. bad.name_const)
  end

  -- Package 6 §6: genuine self-damage (no HPLOSS) splits; self HPLOSS cost and nil-attacker stay blocked!
  local selfDmgFt = { victim = a1, attacker = a1, damage = 200 }
  local selfRes = I.filterDamage(im, selfDmgFt)
  assert(selfRes.applied == true and approx(selfDmgFt.damage, 150), "Package 6 §6: genuine self-damage (no HPLOSS) must split 75% on 3-link ally")
  local hpCostFt = { victim = a1, attacker = a1, damage = 200, damage_flags = DOTA_DAMAGE_FLAG_HPLOSS }
  local hpCostRes = I.filterDamage(im, hpCostFt)
  assert(not hpCostRes.applied and approx(hpCostFt.damage, 200), "Package 6 §6: self HPLOSS cost must NOT split")
  local nilRes = I.filterDamage(im, { victim = a1, attacker = nil, damage = 200 })
  assert(not nilRes.applied, "filterDamage must keep blocking nil-attacker damage")
 end

 -- =========================================================================
 -- (c) Brewmaster Primal Split SetActivated Guard + Walrus Launch & Kick (750u)
 -- =========================================================================
 do
  resetWorld()
  local brew = makeUnit("npc_dota_hero_brewmaster", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { fwd = makeVec(1, 0, 0), yaw = 0 })
  local split = brew:AddAbility("brewmaster_primal_split", 3, { duration = 16 }, { cd = 100 })
  brew:AddAbility("brewmaster_drunken_brawler", 4)
  brew:AddAbility("brewmaster_thunder_clap", 4, { radius = 400 })
  local clapAb = bindSkill(brew:AddAbility("wc_clap", 4), R.skills.clap)
  local bm = { h = brew, kind = "brewmaster", on = { 1, 0, 0, 1 } }
  brew._mods.modifier_winter_gifts = bm

  B.sync(bm, nil, brew, bm.on)
  assert(split:IsActivated() == false, "B.sync on[4]==1 must deactivate native brewmaster_primal_split")
  -- Manual cast guard stops/refunds without touching shellState
  B.cast(bm, { unit = brew, ability = split }, brew, bm.on)
  assert(split._refunds == 1 and split._endCds == 1 and brew._stops == 1 and bm.shellState == nil)
  -- Turning G4 off re-enables native Primal Split
  bm.on[4] = 0
  B.sync(bm, nil, brew, bm.on)
  assert(split:IsActivated() == true, "B.sync on[4]==0 must re-enable native brewmaster_primal_split")

  -- Thunder Clap attaches walrus_launch on non-boss enemy (not boss) & walrus_kick (750u) on Brewmaster
  local foe = makeUnit("npc_dota_creep_badguys", DOTA_TEAM_BADGUYS, makeVec(150, 0, 0), { isHero = false, hp = 500, maxHp = 500, winterFoe = true, yaw = 37 })
  local boss = makeUnit("npc_wc_boss_dummy", DOTA_TEAM_BADGUYS, makeVec(200, 0, 0), { isHero = false, hp = 2000, maxHp = 2000, winterFoe = true, boss = true })
  brew._sounds = {}
  fxCreated = {}
  clapAb:OnSpellStart()

  local launchMod = foe:FindModifierByName("modifier_wc_walrus_launch")
  local kickMod = brew:FindModifierByName("modifier_wc_walrus_kick")
  assert(launchMod ~= nil and not boss:HasModifier("modifier_wc_walrus_launch"), "wc_clap must launch non-boss enemy only")
  assert(boss:GetHealth() == 2000 - B.CFG.clapBonusDamage, "wc_clap must still damage raid boss even though launch is blocked")
  assert(kickMod ~= nil and approx(kickMod.distance, 750), "wc_clap must kick Brewmaster ~750u")
  assert(launchMod:GetOverrideAnimation() == ACT_DOTA_FLAIL and kickMod:GetOverrideAnimation() == ACT_DOTA_FLAIL)
  assert(launchMod.UpdateHorizontalMotion == nil, "VERTICAL modifier_wc_walrus_launch must not carry UpdateHorizontalMotion stub")
  assert(not foe:HasModifier("modifier_tusk_walrus_punch_slow"), "No ice/crit Walrus Punch modifier allowed")
  local sawPunchFx, sawKickFx = false, false
  for _, fx in ipairs(fxCreated) do
   assert(not fx.path:find("ice", 1, true), "No ice particles allowed on Brewmaster clap: " .. fx.path)
   if fx.path == "particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf" then sawPunchFx = true end
   if fx.path == "particles/units/heroes/hero_tusk/tusk_walruskick_tgt.vpcf" then sawKickFx = true end
  end
  assert(sawPunchFx and sawKickFx, "wc_clap must spawn native tusk_walruspunch_tgt.vpcf and tusk_walruskick_tgt.vpcf")
  local sawPunchSfx, sawKickSfx = false, false
  for _, sn in ipairs(brew._sounds or {}) do
   if sn == "Hero_Tusk.WalrusPunch.Target" then sawPunchSfx = true end
   if sn == "Hero_Tusk.WalrusKick.Target" then sawKickSfx = true end
  end
  assert(sawPunchSfx and sawKickSfx, "wc_clap must emit Hero_Tusk.WalrusPunch.Target and Hero_Tusk.WalrusKick.Target")

  local peakEnemyZ, peakPitch, peakHeroZ = 0, 0, 0
  for _ = 1, 15 do
   advance(0.025, 0.025)
   peakEnemyZ = math.max(peakEnemyZ, foe:GetAbsOrigin().z)
   peakPitch = math.max(peakPitch, foe:GetAnglesAsVector().x)
   peakHeroZ = math.max(peakHeroZ, brew:GetAbsOrigin().z)
  end
  assert(peakEnemyZ > 300 and peakPitch > 100 and peakHeroZ > 120, "Launch & kick must animate parabolic height and airborne pitch")

  advance(0.55, 0.025)
  assert(not foe:HasModifier("modifier_wc_walrus_launch") and not brew:HasModifier("modifier_wc_walrus_kick"), "Both motions must finish and self-destroy")
  assert(approx(foe:GetAnglesAsVector().x, 0) and approx(foe:GetAnglesAsVector().y, 37), "Enemy upright pitch & baseYaw must be restored")
  assert(approx(brew:GetAnglesAsVector().x, 0) and approx(brew:GetAnglesAsVector().y, 0), "Brewmaster upright pitch & baseYaw must be restored")
  assert(approx(brew:GetAbsOrigin().x, -750, 20), "Brewmaster must land ~750u backward (got " .. tostring(brew:GetAbsOrigin().x) .. ")")

  -- Surviving native brewmaster_thunder_clap:OnSpellStart() error: must still launch creep & kick Brewmaster 750u!
  -- Also verify B-M6: X.fx.walrusPunch/walrusKick registered at load time, AND fallback applies native damage + modifier_brewmaster_thunder_clap + ThunderClap sound when OnSpellStart is nil or throws (without double-applying when OnSpellStart succeeds)!
  assert(X.fx.walrusPunch == "particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf" and X.fx.walrusKick == "particles/units/heroes/hero_tusk/tusk_walruskick_tgt.vpcf",
   "support.lua must register X.fx.walrusPunch and X.fx.walrusKick at module load")
  local origClap = brew:FindAbilityByName("brewmaster_thunder_clap")
  origClap._specials = { radius = 400, damage = 120, duration = 6.5 }
  -- 1) Native OnSpellStart succeeds -> NO fallback ThunderClap sound or fallback modifier or double damage
  brew:SetAbsOrigin(makeVec(0, 0, 0))
  foe:SetAbsOrigin(makeVec(150, 0, 0))
  foe:SetHealth(500)
  foe:RemoveModifierByName("modifier_brewmaster_thunder_clap")
  brew._sounds = {}
  damageLog = {}
  clapAb:OnSpellStart()
  assert(not foe:HasModifier("modifier_brewmaster_thunder_clap"), "When native OnSpellStart succeeds, fallback modifier must NOT double-apply")
  local sawFallbackClapOk = false
  for _, sn in ipairs(brew._sounds or {}) do if sn == "Hero_Brewmaster.ThunderClap" then sawFallbackClapOk = true end end
  assert(not sawFallbackClapOk, "When native OnSpellStart succeeds, fallback ThunderClap sound must NOT double-emit")
  assert(foe:GetHealth() == 500 - B.CFG.clapBonusDamage, "When native OnSpellStart succeeds, fallback damage must NOT double-apply")
  advance(0.80, 0.025)
  -- 2) Native OnSpellStart throws -> fallback applies damage (magical) + modifier_brewmaster_thunder_clap (6.5s) + Hero_Brewmaster.ThunderClap + launch & kick!
  origClap.OnSpellStart = function() error("simulated native clap failure") end
  brew:SetAbsOrigin(makeVec(0, 0, 0))
  foe:SetAbsOrigin(makeVec(150, 0, 0))
  foe:SetHealth(500)
  foe:RemoveModifierByName("modifier_brewmaster_thunder_clap")
  brew._sounds = {}
  damageLog = {}
  clapAb:OnSpellStart()
  assert(foe:HasModifier("modifier_wc_walrus_launch"), "wc_clap must still launch non-boss creep when native OnSpellStart throws")
  assert(not boss:HasModifier("modifier_wc_walrus_launch"), "Boss must stay immune when native OnSpellStart throws")
  assert(brew:HasModifier("modifier_wc_walrus_kick"), "wc_clap must still kick Brewmaster when native OnSpellStart throws")
  local clapSlowThrow = foe:FindModifierByName("modifier_brewmaster_thunder_clap")
  assert(clapSlowThrow and approx(clapSlowThrow._duration, 6.5), "wc_clap fallback must apply modifier_brewmaster_thunder_clap with KV duration when native OnSpellStart throws")
  local sawNativeDmgThrow = false
  for _, d in ipairs(damageLog) do
   if d.victim == foe and d.damage == 120 and d.damage_type == DAMAGE_TYPE_MAGICAL then sawNativeDmgThrow = true end
  end
  assert(sawNativeDmgThrow, "wc_clap fallback must deal magical native Thunder Clap damage when OnSpellStart throws")
  assert(foe:GetHealth() == 500 - 120 - B.CFG.clapBonusDamage, "wc_clap fallback must apply both native (120) and bonus damage when OnSpellStart throws")
  local sawClapSfxThrow = false
  for _, sn in ipairs(brew._sounds or {}) do if sn == "Hero_Brewmaster.ThunderClap" then sawClapSfxThrow = true end end
  assert(sawClapSfxThrow, "wc_clap fallback must emit Hero_Brewmaster.ThunderClap when OnSpellStart throws")
  advance(0.80, 0.025)
  assert(approx(brew:GetAbsOrigin().x, -750, 20), "Brewmaster must still land ~750u backward after native clap error")
  -- 3) Native OnSpellStart is nil -> fallback applies damage + modifier_brewmaster_thunder_clap + Hero_Brewmaster.ThunderClap!
  origClap.OnSpellStart = nil
  brew:SetAbsOrigin(makeVec(0, 0, 0))
  foe:SetAbsOrigin(makeVec(150, 0, 0))
  foe:SetHealth(500)
  foe:RemoveModifierByName("modifier_brewmaster_thunder_clap")
  brew._sounds = {}
  damageLog = {}
  clapAb:OnSpellStart()
  local clapSlowNil = foe:FindModifierByName("modifier_brewmaster_thunder_clap")
  assert(clapSlowNil and approx(clapSlowNil._duration, 6.5), "wc_clap fallback must apply modifier_brewmaster_thunder_clap when native OnSpellStart is nil")
  assert(foe:GetHealth() == 500 - 120 - B.CFG.clapBonusDamage, "wc_clap fallback must deal native + bonus damage when OnSpellStart is nil")
  local sawClapSfxNil = false
  for _, sn in ipairs(brew._sounds or {}) do if sn == "Hero_Brewmaster.ThunderClap" then sawClapSfxNil = true end end
  assert(sawClapSfxNil, "wc_clap fallback must emit Hero_Brewmaster.ThunderClap when OnSpellStart is nil")
  advance(0.80, 0.025)
  origClap._specials = { radius = 400 }
  origClap.OnSpellStart = function() end

  -- Asymmetric tick regression: UpdateVerticalMotion reaching t>=1 MUST NOT destroy kick before horizontal finishes!
  brew:SetAbsOrigin(makeVec(0, 0, 0))
  local asymKick = brew:AddNewModifier(brew, clapAb, "modifier_wc_walrus_kick", { duration = 0.60, distance = 750, height = 180, dir_x = -1, dir_y = 0 })
  asymKick:UpdateVerticalMotion(brew, 0.65)
  assert(brew:HasModifier("modifier_wc_walrus_kick"), "modifier_wc_walrus_kick must NOT destroy early when only vertical reached t>=1")
  asymKick:UpdateHorizontalMotion(brew, 0.60)
  assert(not brew:HasModifier("modifier_wc_walrus_kick"), "modifier_wc_walrus_kick must finish once both vertical and horizontal complete")

  -- Court clamping near boundary (-2600 kicked -750 -> clamped at -ArenaCfg.courtLimit() = -2780!)
  local lim = ArenaCfg.courtLimit()
  brew:SetAbsOrigin(makeVec(-lim + 120, 0, 0))
  clapAb:OnSpellStart()
  advance(0.75, 0.025)
  assert(brew:GetAbsOrigin().x >= -lim - 1e-2, "walrus_kick must clamp strictly inside ArenaCfg court limit")
  assert(approx(brew:GetAnglesAsVector().x, 0), "Clamped walrus_kick must restore upright angles")

  -- Vertical interrupt restores upright angles immediately
  foe:AddNewModifier(brew, clapAb, "modifier_wc_walrus_launch", { duration = 0.75, height = 380 })
  advance(0.2, 0.05)
  foe:FindModifierByName("modifier_wc_walrus_launch"):OnVerticalMotionInterrupted()
  assert(approx(foe:GetAnglesAsVector().x, 0) and not foe:HasModifier("modifier_wc_walrus_launch"), "Interrupted launch must restore upright angles")

  B.cleanup(bm)
  assert(split:IsActivated() == true, "B.cleanup must restore brewmaster_primal_split activation")
 end

 -- =========================================================================
 -- (d) Batrider Cohesive Napalm/Flamebreak/Salvo + Boss Reverse-Spin Lasso
 -- =========================================================================
 do
  resetWorld()
  local bat = makeUnit("npc_dota_hero_batrider", DOTA_TEAM_GOODGUYS, makeVec(420, 0, 0))
  local napalm = bat:AddAbility("batrider_sticky_napalm", 4, { radius = 375, duration = 6 })
  local flame = bat:AddAbility("batrider_flamebreak", 4, { explosion_radius = 400, damage_impact = 50, damage_duration = 2, damage_per_second = 30, knockback_distance = 50, knockback_duration = 0.2, knockback_height = 40 })
  local lasso = bat:AddAbility("batrider_flaming_lasso", 3, { damage = 80 })
  local airraid = bindSkill(bat:AddAbility("wc_airraid", 4, {}, { hidden = true }), R.skills.airraid)
  local salvo = bindSkill(bat:AddAbility("wc_salvo", 4, {}, { hidden = true }), R.skills.salvo)
  local bm = { h = bat, kind = "batrider", on = { 1, 1, 1, 1 } }
  bat._mods.modifier_winter_gifts = bm

  -- 1. Napalm oil pool VFX + staggered 0.08s chain ignition + soft DestroyParticle(false) before tile removal
  -- Flamebreak at (-200,0) r=400 hits puddle 1 (0,0) r=375 (dist 200<=775) directly, misses puddle 2 (650,0) r=375 (dist 850>775),
  -- then puddle 1 chain-ignites puddle 2 (dist 650<=750) after 0.08s!
  napalm._cursorPos = makeVec(0, 0, 0)
  F.cast(bm, { unit = bat, ability = napalm }, bat, bm.on)
  napalm._cursorPos = makeVec(650, 0, 0)
  F.cast(bm, { unit = bat, ability = napalm }, bat, bm.on)
  local sawOilPool, sawOilPoolColor, sawOilImpact, sawOilSmokeCp3 = false, false, false, false
  for _, fx in ipairs(fxCreated) do
   if fx.path == "particles/units/heroes/hero_batrider/batrider_oil_pool.vpcf" then sawOilPool = true end
   if fx.path == "particles/units/heroes/hero_batrider/batrider_oil_pool_color.vpcf" then sawOilPoolColor = true end
   if fx.path == "particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf" then sawOilImpact = true end
   if fx.path == "particles/units/heroes/hero_batrider/batrider_stickynapalm_smoke.vpcf" then
    for _, w in ipairs(fxCpWrites[fx.id] or {}) do
     if w.cp == 3 and w.val then sawOilSmokeCp3 = true end
    end
   end
   assert(fx.path ~= X.fx.ring, "Oil puddle must NOT spawn darkmoon_generic_aoe clutter")
   assert(not tostring(fx.path):find("impact_goop", 1, true), "Oil puddle must NOT spawn oilSpot goop bursts")
  end
  assert(sawOilPool and not sawOilPoolColor and not sawOilImpact and sawOilSmokeCp3, "Napalm must spawn oilPool alone (no duplicate oilPoolColor/stickynapalm_impact) plus oilSmoke with CP3=p")
  assert(countMap(activeProps) == 0, "Napalm must spawn 0 Radiant water puddle props")

  local foe = makeUnit("npc_dota_creep_badguys", DOTA_TEAM_BADGUYS, makeVec(-200, 0, 0), { isHero = false, hp = 500, winterFoe = true })
  F.explode(bm, bat, flame, makeVec(-200, 0, 0))
  local sawBlastCp3, sawBlastCp5, sawBlastReleased = false, false, false
  for _, fx in ipairs(fxCreated) do
   if fx.path == "particles/units/heroes/hero_batrider/batrider_flamebreak_explosion.vpcf" then
    if fxReleased[fx.id] then sawBlastReleased = true end
    for _, w in ipairs(fxCpWrites[fx.id] or {}) do
     if w.cp == 3 and w.val and w.val.x == -200 and w.val.y == 0 then sawBlastCp3 = true end
     if w.cp == 5 and w.val and w.val.x == -200 and w.val.y == 0 then sawBlastCp5 = true end
    end
   end
  end
  assert(sawBlastCp3 and sawBlastCp5 and sawBlastReleased, "Flamebreak blastBat must bind CP3=p and CP5=p and release cleanly")
  assert(bm.oil[1].fire == true and bm.oil[2].fire ~= true, "Neighbor puddle must ignite staggered after 0.08s, not synchronously")
  advance(0.10, 0.02)
  assert(bm.oil[2].fire == true, "Neighbor puddle must ignite after 0.08s stagger")
  local sawFireB = false
  for _, fx in ipairs(fxCreated) do
   if fx.path == "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire_b.vpcf" then sawFireB = true end
  end
  assert(sawFireB, "Ignited puddle must spawn cohesive batrider_firefly_path_groundfire_b.vpcf")
  local burnMod = foe:FindModifierByName("modifier_wc_bat_burn")
  assert(burnMod and burnMod:GetEffectName() == "particles/units/heroes/hero_batrider/batrider_flamebreak_debuff.vpcf", "Flamebreak burn must use modifier_wc_bat_burn with batrider_flamebreak_debuff.vpcf")
  local hpAfterHit = foe:GetHealth()
  advance(1.05, 0.05)
  assert(foe:GetHealth() < hpAfterHit, "modifier_wc_bat_burn must deal periodic DoT")

  -- Cleanup: soft DestroyParticle(false) on ALL puddle & fire FX, 0 props, 0 leaks
  eventOrder = {}
  F.cleanup(bm)
  local sawFx = false
  for _, ev in ipairs(eventOrder) do
   if ev:find("^fx_destroy:") then
    assert(ev:find(":false$"), "Puddle particles must use soft DestroyParticle(..., false)")
    sawFx = true
   end
  end
  assert(sawFx, "Expected soft DestroyParticle(..., false) events on puddle cleanup")
  assert(countMap(activeFx) == 0 and countMap(activeProps) == 0 and #doubleDestroyed == 0)

  -- Single puddle soft fadeout check (0 puddle props, 0 leaks)
  napalm._cursorPos = makeVec(0, 0, 0)
  F.cast(bm, { unit = bat, ability = napalm }, bat, bm.on)
  assert(countMap(activeProps) == 0 and countMap(activeFx) == 2, "Unignited puddle must have 0 props and 2 persistent FX (oilPool + oilSmoke)")
  eventOrder = {}
  F.cleanup(bm)
  for _, ev in ipairs(eventOrder) do
   if ev:find("^fx_destroy:") then
    assert(ev:find(":false$"), "Single puddle must use soft DestroyParticle(..., false)")
   end
  end
  assert(countMap(activeFx) == 0 and countMap(activeProps) == 0 and #doubleDestroyed == 0)

  -- 2. Decluttered wc_salvo: 3 calldownMarkers (CP1.z == +radius!), no rings, 1 molotov + 1 full parent batrider_flamebreak.vpcf (CP0..3), lower aerial Z=420 / skyH<=650
  fxCreated = {}
  fxCpWrites = {}
  airraid:OnSpellStart()
  local airMod = assert(bat:FindModifierByName("modifier_wc_air"))
  airMod.GetElapsedTime = function() return 1.0 end
  assert(approx(airMod:GetVisualZDelta(), 420), "Batrider airraid VISUAL_Z_DELTA must be 420 (camera-readable), got " .. tostring(airMod:GetVisualZDelta()))
  salvo._cursorPos = makeVec(300, 300, 0)
  salvo:OnSpellStart()
  advance(0.05, 0.025) -- bomb 1 launched
  local markerCount, ringCount, flamebreakCount, glowCount = 0, 0, 0, 0
  for _, fx in ipairs(fxCreated) do
   if fx.path == X.fx.calldownMarker then
    markerCount = markerCount + 1
    local cp1Count = 0
    for _, w in ipairs(fxCpWrites[fx.id] or {}) do
     if w.cp == 1 then
      cp1Count = cp1Count + 1
      assert(w.val and w.val.z > 0 and approx(w.val.z, w.val.x), "calldownMarker CP1.z must be positive +radius, not -radius")
     end
    end
    assert(cp1Count == 1, "calldownMarker must write CP1 exactly ONCE (no double CP1 write)")
   elseif fx.path == X.fx.ring then ringCount = ringCount + 1
   elseif fx.path == "particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf" then
    flamebreakCount = flamebreakCount + 1
    local seen = {}
    for _, w in ipairs(fxCpWrites[fx.id] or {}) do seen[w.cp] = w.val end
    assert(seen[0] and seen[1] and seen[2] and seen[3], "Full parent batrider_flamebreak.vpcf must set CP0, CP1, CP2, CP3")
    assert(seen[0].z <= 650 + 1e-2, "Salvo skyHeight must be lowered to <=650, got " .. tostring(seen[0].z))
   elseif fx.path == X.fx.fire5 then glowCount = glowCount + 1
   end
  end
  assert(markerCount == 3 and ringCount == 0 and flamebreakCount == 1 and glowCount == 0, "Decluttered salvo must emit 3 markers (no rings) and 1 full parent batrider_flamebreak.vpcf (no fire5 glow)")
  F.cleanup(bm)
  assert(countMap(activeFx) == 0 and countMap(activeProps) == 0 and #doubleDestroyed == 0)

  -- 3. Approved Boss Reverse-Spin Flaming Lasso: boss NEVER moves/stuns/clears; Batrider orbits -> throws -> cleans up!
  resetWorld()
  local bat2 = makeUnit("npc_dota_hero_batrider", DOTA_TEAM_GOODGUYS, makeVec(420, 0, 0))
  local lasso2 = bat2:AddAbility("batrider_flaming_lasso", 3, { damage = 80 })
  local bm2 = { h = bat2, kind = "batrider", on = { 1, 1, 1, 1 } }
  bat2._mods.modifier_winter_gifts = bm2
  local bossStart = makeVec(0, 0, 0)
  local boss = makeUnit("npc_wc_boss_test", DOTA_TEAM_BADGUYS, bossStart, { isHero = false, hp = 5000, maxHp = 5000, winterFoe = true, isBossMethod = true })

  -- M3 regression: native modifier_batrider_flaming_lasso must be stripped from boss immediately on cast and on subsequent ticks
  boss:AddNewModifier(bat2, lasso2, "modifier_batrider_flaming_lasso", { duration = 4.0 })
  assert(boss:HasModifier("modifier_batrider_flaming_lasso"), "Precondition: boss has native lasso debuff")
  F.spin(bm2, bat2, lasso2, boss)
  assert(not boss:HasModifier("modifier_batrider_flaming_lasso"), "Boss lasso cast must immediately strip native modifier_batrider_flaming_lasso")
  assert(bat2:HasModifier("modifier_wc_lasso_reverse_orbit"), "Boss lasso must attach modifier_wc_lasso_reverse_orbit on Batrider")
  assert(#fxEntBinds == 2 and fxEntBinds[1].ent == bat2 and fxEntBinds[2].ent == boss, "Leash FX must bind via SetParticleControlEnt to Batrider & boss")

  -- Simulate delayed Valve re-application of native Lasso mid-orbit -> must be stripped on subsequent tick
  boss:AddNewModifier(bat2, lasso2, "modifier_batrider_flaming_lasso", { duration = 4.0 })
  advance(0.05, 0.025)
  assert(not boss:HasModifier("modifier_batrider_flaming_lasso"), "Subsequent tick must immediately strip native modifier_batrider_flaming_lasso from boss")

  -- Advance 2.05s more (2.1s total): verify boss HP dropped (0.5s ticks), boss pos 100% UNCHANGED, Batrider orbited cleanly
  local startBatPos = bat2:GetAbsOrigin()
  advance(2.05, 0.025)
  assert(boss:GetAbsOrigin().x == 0 and boss:GetAbsOrigin().y == 0 and boss:GetAbsOrigin().z == 0, "Boss position must stay 100% UNCHANGED during reverse lasso")
  assert(not boss:IsStunned() and not boss:IsRooted(), "Boss must NEVER be stunned or rooted by reverse lasso")
  assert(boss:GetHealth() < 5000 and boss:GetHealth() == 5000 - 4 * 40, "Boss must take 0.5s periodic Lasso ticks (4x40=160, got " .. tostring(5000 - boss:GetHealth()) .. ")")
  assert((bat2:GetAbsOrigin() - startBatPos):Length2D() > 100, "Batrider must orbit around live boss position")

  -- Advance past C.spinLife (7.5s) -> natural end throws Batrider via modifier_wc_lasso_reverse_throw!
  advance(5.6, 0.025)
  assert(not bat2:HasModifier("modifier_wc_lasso_reverse_orbit"), "Orbit must end naturally at spinLife")
  assert(bat2:HasModifier("modifier_wc_lasso_reverse_throw"), "Natural orbit end must attach modifier_wc_lasso_reverse_throw on Batrider")
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0, "Leash FX must be destroyed cleanly when orbit ends")
  advance(0.8, 0.025)
  assert(not bat2:HasModifier("modifier_wc_lasso_reverse_throw"), "Throw must finish cleanly")
  assert(boss:GetAbsOrigin().x == 0 and boss:GetAbsOrigin().y == 0 and boss:GetAbsOrigin().z == 0, "Boss must remain 100% unmoved after throw")
  for _, cs in ipairs(clearSpaceCalls) do
   assert(cs.u ~= boss, "FindClearSpaceForUnit must NEVER be called on the boss")
  end
  local lim = ArenaCfg.courtLimit()
  assert(math.abs(bat2:GetAbsOrigin().x) <= lim + 1e-2 and math.abs(bat2:GetAbsOrigin().y) <= lim + 1e-2, "Batrider throw must stay clamped inside ArenaCfg court limit")

  -- Abort path: death of boss tears down FX & modifier cleanly, NO throw, NO FindClearSpaceForUnit on boss!
  local boss2 = makeUnit("npc_wc_boss_test2", DOTA_TEAM_BADGUYS, makeVec(100, 100, 0), { isHero = false, hp = 5000, maxHp = 5000, winterFoe = true, winterBoss = true })
  clearSpaceCalls = {}
  F.spin(bm2, bat2, lasso2, boss2)
  advance(0.5, 0.025)
  boss2._alive = false
  F.death(bm2, { unit = boss2 }, bat2, bm2.on)
  assert(not bat2:HasModifier("modifier_wc_lasso_reverse_orbit") and not bat2:HasModifier("modifier_wc_lasso_reverse_throw"), "Boss death must abort orbit without throwing Batrider")
  assert(countMap(activeFx) == 0 and #doubleDestroyed == 0, "Boss death must destroy leash FX with 0 leaks/double-destroys")
  for _, cs in ipairs(clearSpaceCalls) do
   assert(cs.u ~= boss2, "Abort must NEVER call FindClearSpaceForUnit on boss")
  end
 end

 -- =========================================================================
 -- (e) Strict Client-VM safety load check for both new modifier scripts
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
  package.loaded["winter.modifier_wc_walrus_motion"] = nil
  package.loaded["winter.modifier_wc_lasso_reverse"] = nil
  package.loaded["winter.link_modifiers"] = nil
  require("winter.modifier_wc_walrus_motion")
  require("winter.modifier_wc_lasso_reverse")
  local lmClient = require("winter.link_modifiers")
  local savedLinkFn = _G.LinkLuaModifier
  local clientLinked = {}
  _G.LinkLuaModifier = function(name, file, motion) clientLinked[name] = { file = file, motion = motion } end
  local clientRegCount = lmClient.registerAll()
  _G.LinkLuaModifier = savedLinkFn
  assert(clientRegCount >= 20, "link_modifiers.registerAll() must run cleanly on Client VM")
  assert(clientLinked.modifier_wc_walrus_launch and clientLinked.modifier_wc_walrus_launch.motion == LUA_MODIFIER_MOTION_VERTICAL)
  assert(clientLinked.modifier_wc_walrus_kick and clientLinked.modifier_wc_walrus_kick.motion == LUA_MODIFIER_MOTION_BOTH)
  _G.require = savedReq
  _G.IsServer = savedIsServer
  _G.IsClient = savedIsClient
  assert(#clientRequires == 3, "Expected only our 3 outer requires (0 inside modifier/link scripts on Client VM, got " .. table.concat(clientRequires, ", ") .. ")")
 end

 print("[WC] Package 5 Wave 5A Track 3 tests passed (Io 1-cast TI7 portals & Pkg 6 §6 Empathy reversal, Brew Primal Split guard & Walrus 750u motion, Batrider visual cohesion & boss reverse-spin lasso)")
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
 -- Direct CLI execution: add vscripts root relative to this file
 local src = debug.getinfo(1, "S").source
 local dir = src:match("^@?(.*)[/\\][^/\\]+$") or "."
 local vscripts = dir:gsub("[/\\]winter$", "")
 package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path
 run()
 os.exit(0)
end

return { run = run }
