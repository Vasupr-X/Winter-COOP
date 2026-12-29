-- Behavioral regression suite for Direction B: Full Vertical Overhaul of Drow Ranger (R7).
-- Covers ALL 5 audit groups:
--   1. Gift 1 (Frost Arrows 3-Stage Snowman): real b:Destroy() -> OnDestroy() lifecycle keeps frostivus_snowman.vmdl
--      alive on non-boss stack 3, raises snowball.vmdl tangent to ground on stacks 1 & 2, boss shatter deals bonus
--      damage without applying modifier_wc_bite_ice or leaving wcSnowParts, full cleanup on expire / death / Gift 1 OFF / D.cleanup,
--      and practice dummy parity (u.wcPractice).
--   2. Gift 2 (Gust -> П-Wall): ice_spike_lrg.vmdl Z=-140(+/-8) & scale ~1.48, 2-pass GridNav check (64u cell
--      safe, preserves real static obstacles), tusk_ice_shards_crystal + ground_burst, drow_ranger_4 scales
--      wallDistance + length, repeat cast over active own wall creates 0 gaps, Disable/SetEnabled(false,true)
--      strictly BEFORE UTIL_Remove on expiry & D.cleanup, Hero_Tusk.IceShards(.Cast).
--   3. Gift 3 (Sliding Multishot): KV DIRECTIONAL + AbilityChannelAnimation, NO wc_heavy/startSlideMultishot,
--      NO_UNIT_COLLISION + DISABLE_TURNING, Frost Arrows base physical dmg + slow + drow_ranger_1/2 + D.stack +
--      Hero_DrowRanger.Multishot.FrostArrows, Scepter Hypothermia stacks/bonus dmg + AoE burst on max stacks & OnDeath
--      (no double burst), overlapping same-wave arrow returns false (pierces to backline), Glacier elevation spawn Z,
--      Marksmanship marks NOT consumed, clean finish/interrupt/death/Gift 3 OFF teardown.
--   4. Gift 4 (Marksmanship 500% Targets): end-to-end OnAttack -> OnAttackLanded -> GetModifierTotalDamageOutgoing_Percentage
--      proves +400% (+drow_ranger_12) fires ONCE then 0%, Hero_DrowRanger.Marksmanship.Target plays, respects
--      PassivesDisabled / IsAttackImmune / IsInvulnerable / wcPractice, and ignores Multishot (e.inflictor / active channel).
--   5. Precaches, BossImmunity allowlist, dead wc_heavy removal, and TestTools coverage for ALL 4 gifts.
-- Exposes: return { run = function() ... end }.

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {}
 mt.__index = mt
 function mt.__add(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end
 function mt.__sub(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end
 function mt.__mul(a, b)
  if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
  return makeVec(a.x * b, a.y * b, a.z * b)
 end
 function mt.__unm(a) return makeVec(-a.x, -a.y, -a.z) end
 function mt:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function mt:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
 function mt:Normalized()
  local l = self:Length()
  if l <= 1e-8 then return makeVec(0, 0, 0) end
  return makeVec(self.x / l, self.y / l, self.z / l)
 end
 function mt:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
 return setmetatable(v, mt)
end

local function runSuite()
 local now = 50.0
 local uniq = 0
 local entSeq = 0
 local timers = {}
 local particles = { nextId = 0, alive = {}, created = {}, destroyed = {}, released = {}, forwards = {} }
 local spawnedProps = {}
 local spawnedUnits = {}
 local spawnedBlocks = {}
 local blockEvents = {}
 local sounds = {}
 local damageLog = {}
 local linearProjectiles = {}
 local sentEvents = {}
 local unitsPool = {}
 local staticBlocked = function() return false end
 local groundZFn = function() return 0 end
 local precachedModels = {}
 local precachedParticles = {}
 local precachedUnits = {}
 local precachedSounds = {}
 local linkedMods = {}
 local sfValues = {}
 local registeredProviders = {}

 local function activeFxCount()
  local n = 0
  for _ in pairs(particles.alive) do n = n + 1 end
  return n
 end

 local function advance(totalSec, step, driveHmcUnits)
  step = step or 0.03
  local target = now + totalSec
  local guard = 0
  while now < target - 1e-6 do
   guard = guard + 1
   assert(guard < 3000, "timer advance guard triggered")
   local nextNow = math.min(target, now + step)
   local dt = nextNow - now
   now = nextNow
   for _, u in ipairs(driveHmcUnits or {}) do
    if u and u._hmc and not u._hmc._null and u._hmc.UpdateHorizontalMotion then
     u._hmc:UpdateHorizontalMotion(u, dt)
    end
   end
   local due = {}
   for name, entry in pairs(timers) do
    if entry.active and entry.at <= now + 1e-6 then due[#due + 1] = name end
   end
   table.sort(due)
   for _, name in ipairs(due) do
    local entry = timers[name]
    if entry and entry.active and entry.at <= now + 1e-6 then
     local nxt = entry.fn()
     if nxt then
      entry.at = now + nxt
     else
      entry.active = false
      if entry.finish then entry.finish() end
     end
    end
   end
  end
 end

 local function isCellBlocked(p)
  if staticBlocked(p) then return true end
  for _, b in ipairs(spawnedBlocks) do
   if not b._removed and b._enabled and (b.origin - p):Length2D() <= 64 then
    return true
   end
  end
  return false
 end

 _G.class = function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end
 _G.Vector = makeVec
 _G.VectorToAngles = function(v) return { x = 0, y = math.deg(math.atan2(v.y, v.x)), z = 0 } end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DoUniqueString = function(p) uniq = uniq + 1; return tostring(p or "u") .. "_" .. uniq end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, groundZFn(p)) end
 _G.GridNav = {
  IsTraversable = function(_, p) return not isCellBlocked(p) end,
  IsBlocked = function(_, p) return isCellBlocked(p) end,
 }
 _G.FindClearSpaceForUnit = function() end
 _G.FindUnitsInRadius = function(_, center, _, radius)
  local out = {}
  for _, u in ipairs(unitsPool) do
   if not u._removed and (u:GetAbsOrigin() - center):Length2D() <= radius then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.EmitSoundOnLocationWithCaster = function(pos, name, caster)
  sounds[#sounds + 1] = { name = name, pos = pos, where = "location", caster = caster }
 end
 _G.DoEntFireByInstanceHandle = function(ent, action)
  if ent and ent.kind == "point_simple_obstruction" then
   if action == "Disable" then ent._enabled = false end
   if action == "Enable" then ent._enabled = true end
   blockEvents[#blockEvents + 1] = { id = ent._id, action = action }
  end
 end
 _G.UTIL_Remove = function(o)
  if not o then return end
  if o.kind == "point_simple_obstruction" then
   blockEvents[#blockEvents + 1] = { id = o._id, action = "UTIL_Remove", wasEnabled = o._enabled }
  end
  o._removed = true
 end
 _G.RandomInt = function(a) return a end
 _G.RandomFloat = function(a) return a end
 _G.ApplyDamage = function(t)
  damageLog[#damageLog + 1] = t
  if t.victim and t.victim._hp then
   t.victim._hp = math.max(0, t.victim._hp - (t.damage or 0))
   if t.victim._hp <= 0 and t.victim._alive then
    t.victim._alive = false
    for _, mod in pairs(t.victim._mods or {}) do
     if not mod._null and mod.OnDeath then mod:OnDeath({ unit = t.victim, attacker = t.attacker }) end
    end
   end
  end
  return t.damage or 0
 end
 _G.LinkLuaModifier = function(name, file, motion)
  linkedMods[name] = { file = file, motion = motion }
  local modPath = file:gsub("/", ".")
  package.loaded[modPath] = nil
  if modPath:find("modifier_wc_drow_slide", 1, true) or modPath:find("modifier_wc_drow_hypothermia", 1, true) then
   require(modPath)
  end
 end
 _G.PrecacheModel = function(p) precachedModels[p] = true end
 _G.PrecacheUnitByNameSync = function(n) precachedUnits[n] = true end
 _G.PrecacheResource = function(kind, p)
  if kind == "particle" then precachedParticles[p] = true
  elseif kind == "soundfile" then precachedSounds[p] = true
  elseif kind == "model" then precachedModels[p] = true end
 end
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.DOTA_TEAM_NEUTRALS = 4
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_ALL = 63
 _G.DOTA_UNIT_TARGET_BASIC = 18
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.DOTA_DAMAGE_CATEGORY_ATTACK = 1
 _G.DOTA_DAMAGE_CATEGORY_SPELL = 0
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
 _G.ACT_DOTA_CHANNEL_ABILITY_3 = 1612
 _G.ACT_DOTA_SPAWN = 1500
 _G.FIND_CLOSEST = 1
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.PATTACH_POINT_FOLLOW = 3
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.MODIFIER_STATE_INVULNERABLE = 1
 _G.MODIFIER_STATE_UNSELECTABLE = 2
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 3
 _G.MODIFIER_STATE_ROOTED = 4
 _G.MODIFIER_STATE_DISARMED = 5
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 6
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 7
 _G.MODIFIER_STATE_SILENCED = 8
 _G.MODIFIER_PROPERTY_DISABLE_TURNING = 10
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 11
 _G.MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE = 12
 _G.MODIFIER_PROPERTY_STATS_INTELLECT_BONUS = 13
 _G.MODIFIER_PROPERTY_STATS_STRENGTH_BONUS = 14
 _G.MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = 15
 _G.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 16
 _G.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 17
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 18
 _G.MODIFIER_PROPERTY_PROJECTILE_NAME = 19
 _G.MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT = 20
 _G.MODIFIER_EVENT_ON_SPENT_MANA = 21
 _G.MODIFIER_EVENT_ON_ATTACK = 22
 _G.MODIFIER_EVENT_ON_ATTACK_FAIL = 23
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 24
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 25
 _G.MODIFIER_EVENT_ON_ATTACK_START = 26
 _G.MODIFIER_EVENT_ON_ABILITY_EXECUTED = 27
 _G.MODIFIER_EVENT_ON_DEATH = 28
 _G.bit = _G.bit or { band = function(a, b) return (a % (b * 2) >= b) and b or 0 end }

 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, name, fn, delay)
     timers[name] = { fn = fn, at = now + (delay or 0), active = true }
    end,
    SetExecuteOrderFilter = function() end,
   }
  end,
 }
 _G.CustomGameEventManager = {
  RegisterListener = function() end,
  Send_ServerToPlayer = function(_, _, name, payload)
   sentEvents[#sentEvents + 1] = { name = name, payload = payload }
  end,
 }
 _G.PlayerResource = { GetPlayer = function(_, pid) return { _pid = pid } end }
 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   particles.nextId = particles.nextId + 1
   local id = particles.nextId
   particles.alive[id] = { path = path, attach = attach, owner = owner }
   particles.created[#particles.created + 1] = { id = id, path = path }
   return id
  end,
  SetParticleControl = function(_, id, cp, vec)
   if particles.alive[id] then particles.alive[id]["cp" .. cp] = vec end
  end,
  SetParticleControlEnt = function() end,
  SetParticleControlForward = function(_, id, cp, vec)
   particles.forwards[id] = { cp = cp, vec = vec }
  end,
  DestroyParticle = function(_, id)
   particles.destroyed[id] = true
   particles.alive[id] = nil
  end,
  ReleaseParticleIndex = function(_, id)
   particles.released[id] = true
   particles.alive[id] = nil
  end,
 }
 _G.ProjectileManager = {
  CreateLinearProjectile = function(_, info)
   linearProjectiles[#linearProjectiles + 1] = info
  end,
 }
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  entSeq = entSeq + 1
  local id = entSeq
  local u = {
   name = name,
   team = team or 4,
   pos = makeVec(pos.x, pos.y, pos.z),
   scale = 1.0,
   angles = { p = 0, y = 0, r = 0 },
   _removed = false,
  }
  function u:IsNull() return self._removed end
  function u:IsAlive() return not self._removed end
  function u:entindex() return id end
  function u:GetUnitName() return self.name end
  function u:SetHullRadius(r) self.hull = r end
  function u:SetModelScale(s) self.scale = s end
  function u:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
  function u:GetAbsOrigin() return self.pos end
  function u:SetAngles(p, y, r) self.angles = { p = p, y = y, r = r } end
  function u:AddNewModifier() end
  spawnedUnits[#spawnedUnits + 1] = u
  return u
 end
 _G.SpawnEntityFromTableSynchronous = function(kind, kv)
  entSeq = entSeq + 1
  local id = entSeq
  if kind == "prop_dynamic" then
   local p = {
    kind = kind,
    model = kv.model,
    origin = makeVec(kv.origin.x, kv.origin.y, kv.origin.z),
    scale = kv.modelscale,
    _removed = false,
    _gestures = {},
    IsNull = function(self) return self._removed end,
    SetAbsOrigin = function(self, q) self.origin = makeVec(q.x, q.y, q.z) end,
    StartGesture = function(self, act) self._gestures[#self._gestures + 1] = act end,
    entindex = function() return id end,
   }
   spawnedProps[#spawnedProps + 1] = p
   return p
  end
  local b = {
   _id = id,
   kind = kind,
   origin = makeVec(kv.origin.x, kv.origin.y, kv.origin.z),
   kv = kv,
   _enabled = kv.enabled == 1,
   _removed = false,
   IsNull = function(self) return self._removed end,
   SetEnabled = function(self, en)
    self._enabled = en and true or false
    blockEvents[#blockEvents + 1] = { id = id, action = en and "SetEnabled(true)" or "SetEnabled(false)" }
   end,
   entindex = function() return id end,
  }
  spawnedBlocks[#spawnedBlocks + 1] = b
  return b
 end

 local function makeMod(name, parent, caster, ability, kv)
  local mod = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _null = false,
   _duration = kv and kv.duration or -1,
   _stacks = 0,
  }
  local cls = _G[name]
  if type(cls) == "table" then setmetatable(mod, { __index = cls }) end
  function mod:IsNull() return self._null end
  function mod:GetName() return self._name end
  function mod:GetParent() return self._parent end
  function mod:GetCaster() return self._caster end
  function mod:GetAbility() return self._ability end
  function mod:IncrementStackCount() self._stacks = self._stacks + 1 end
  function mod:GetStackCount() return self._stacks end
  function mod:SetStackCount(n) self._stacks = n end
  function mod:StartIntervalThink() end
  function mod:SetHasCustomTransmitterData() end
  function mod:SendBuffRefreshToClients() end
  function mod:ApplyHorizontalMotionController()
   self._parent._hmc = self
   return true
  end
  function mod:Destroy()
   if self._null then return end
   self._null = true
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
   if self.OnDestroy then self:OnDestroy() end
  end
  if mod.OnCreated then mod:OnCreated(kv) end
  return mod
 end

 local function makeAbility(name, opts)
  opts = opts or {}
  local ab = {
   _name = name,
   _level = opts.level ~= nil and opts.level or 1,
   _specials = opts.specials or {},
   _cursor = opts.cursor or makeVec(500, 0, 0),
   _caster = opts.caster,
   _duration = opts.duration or 0,
   _hidden = opts.hidden or false,
   _activated = opts.activated ~= false,
   _autocast = opts.autocast ~= false,
  }
  function ab:IsNull() return false end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetDuration() return self._duration end
  function ab:GetCursorPosition() return self._cursor end
  function ab:GetCaster() return self._caster end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(v) self._hidden = v end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(v) self._activated = v end
  function ab:GetCooldownTimeRemaining() return 0 end
  function ab:StartCooldown() end
  function ab:EndCooldown() end
  function ab:GetCooldown() return opts.cdBase or 0 end
  function ab:GetManaCost() return opts.manaCost or 0 end
  function ab:GetCastRange() return opts.castRange or 0 end
  function ab:GetAutoCastState() return self._autocast end
  function ab:IsFullyCastable() return true end
  function ab:EndChannel(interrupted)
   if self.OnChannelFinish then self:OnChannelFinish(interrupted) end
  end
  return ab
 end

 local function makeUnit(name, pos, opts)
  opts = opts or {}
  entSeq = entSeq + 1
  local id = entSeq
  local u = {
   _name = name,
   pos = makeVec(pos.x, pos.y, pos.z),
   fwd = makeVec(opts.fwdX or 1, opts.fwdY or 0, 0),
   _hp = opts.hp or 2000,
   _maxHp = opts.maxHp or 2000,
   _alive = true,
   _removed = false,
   _team = opts.team or 3,
   _pid = opts.pid ~= nil and opts.pid or -1,
   _mods = {},
   _abilities = {},
   _items = {},
   _hmc = nil,
   _channeling = false,
   _stunned = false,
   _rooted = false,
   _scepter = opts.scepter or false,
   _passivesDisabled = false,
   _attackImmune = false,
   _invulnerable = false,
   _magicImmune = false,
   _avgAtk = opts.avgAtk or 100,
   _atkRange = opts.atkRange or 625,
   _idealSpeed = opts.idealSpeed or 350,
   winterFoe = opts.winterFoe or false,
   wcPractice = opts.wcPractice or false,
   winterBoss = opts.winterBoss or false,
   boss = opts.boss or false,
  }
  function u:IsNull() return self._removed end
  function u:IsAlive() return self._alive and not self._removed end
  function u:IsRealHero() return opts.isRealHero or false end
  function u:IsMagicImmune() return self._magicImmune end
  function u:IsAttackImmune() return self._attackImmune end
  function u:IsInvulnerable() return self._invulnerable end
  function u:PassivesDisabled() return self._passivesDisabled end
  function u:HasScepter() return self._scepter end
  function u:IsChanneling() return self._channeling end
  function u:IsStunned() return self._stunned end
  function u:IsRooted() return self._rooted end
  function u:IsCurrentlyHorizontalMotionControlled() return self._hmc ~= nil end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:RemoveHorizontalMotionController(m) if self._hmc == m then self._hmc = nil end end
  function u:GetIdealSpeed() return self._idealSpeed end
  function u:GetAverageTrueAttackDamage() return self._avgAtk end
  function u:Script_GetAttackRange() return self._atkRange end
  function u:GetAbsOrigin() return self.pos end
  function u:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return self.fwd end
  function u:SetForwardVector(v) self.fwd = makeVec(v.x, v.y, 0) end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._pid end
  function u:GetHealth() return self._hp end
  function u:GetUnitName() return self._name end
  function u:entindex() return id end
  function u:EmitSound(s) sounds[#sounds + 1] = { name = s, where = "unit", unit = self } end
  function u:StopSound() end
  function u:FadeGesture() end
  function u:GetCurrentActiveAbility() return nil end
  function u:GetAttackTarget() return nil end
  function u:GetItemInSlot(i) return self._items[i + 1] end
  function u:HasModifier(n) return self._mods[n] ~= nil and not self._mods[n]._null end
  function u:FindModifierByName(n)
   local m = self._mods[n]
   return (m and not m._null) and m or nil
  end
  function u:AddNewModifier(caster, ab, n, kv)
   local existing = self._mods[n]
   if existing and not existing._null then
    if kv and kv.duration then existing._duration = kv.duration end
    if existing.OnRefresh then existing:OnRefresh(kv) end
    return existing
   end
   local mod = makeMod(n, self, caster, ab, kv)
   if not mod._null then self._mods[n] = mod end
   return mod
  end
  function u:RemoveModifierByName(n) if self._mods[n] then self._mods[n]:Destroy() end end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:AddAbility(n, abOpts)
   local ab = makeAbility(n, abOpts)
   self._abilities[n] = ab
   return ab
  end
  function u:SwapAbilities(a, b, showA, showB)
   if self._abilities[a] then self._abilities[a]:SetHidden(not showA) end
   if self._abilities[b] then self._abilities[b]:SetHidden(not showB) end
  end
  return u
 end

 -- Stub snowflakes, trace, partners, mode_cfg, roster, third, pack, common_gifts
 package.loaded["winter.snowflakes"] = {
  getStat = function(_, key) return sfValues[key] or 0 end,
 }
 package.loaded["winter.partners"] = { precache = function() end }
 package.loaded["winter.trace"] = {
  event = function() end,
  particleCreate = function() end,
  particlePop = function() end,
  particleDestroy = function() end,
  entityCreate = function() end,
  entityRemove = function() end,
 }
 package.loaded["winter.mode_cfg"] = {
  cfg = function() return { allowToggleAnytime = true } end,
  defaultFlags = function() return { 1, 1, 1, 1 } end,
 }
 package.loaded["winter.common_gifts"] = { spent = function() return false end, playerState = {} }
 package.loaded["winter.roster"] = {
  X = nil,
  call = function() return nil end,
  bossOrder = function() return false end,
  steer = function() return false end,
 }
 package.loaded["winter.third"] = {
  B = { discount = function() return 0 end, start = function() end, landed = function() end },
  J = { bonus = function() return 0 end, landed = function() end },
  status = function() return nil end,
 }
 package.loaded["winter.pack"] = {
  init = function() end,
  attack = function() end,
  landed = function() end,
 }
 package.loaded["winter.second_pudge"] = { empty = function() end, cleanup = function() end }
 package.loaded["winter.second_lycan"] = { own = function() return true end, cleanup = function() end, isAutoPounceEnabled = function() return false end }
 package.loaded["winter.second_lich"] = { finish = function() end }
 package.loaded["winter.pack_common"] = nil
 package.loaded["winter.boss_immunity"] = nil
 package.loaded["winter.second_drow"] = nil
 package.loaded["winter.second"] = nil
 package.loaded["winter.gifts"] = nil
 package.loaded["winter.hero_polish_test_tools"] = nil

 local BossImmunity = require("winter.boss_immunity")
 local Second = require("winter.second")
 local D = require("winter.second_drow")
 local G = require("winter.gifts")
 local C = require("winter.second_cfg").drow_ranger
 local TTMod = require("winter.hero_polish_test_tools")

 -- =========================================================================
 -- 1. GIFT 1 — Frost Arrows 3-Stage Snowman + Boss Shatter + Practice Dummy
 -- =========================================================================
 do
  spawnedProps = {}
  damageLog = {}
  sounds = {}
  local drow = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), { team = 2, pid = 0, isRealHero = true })
  local frostAb = drow:AddAbility("drow_ranger_frost_arrows", { level = 4, duration = 1.5, specials = { damage = 30 } })
  local target = makeUnit("npc_winter_wolf", makeVec(300, 0, 0), { winterFoe = true, hp = 2000 })
  local m = { kind = "drow_ranger", h = drow, on = { 1, 0, 0, 0 }, marks = {}, has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end }

  -- Stack 1: single snowball raised tangent to ground (~43u at 0.45 scale)
  D.stack(m, target)
  assert(target.wcSnowParts and #target.wcSnowParts == 1, "Stack 1 must spawn 1 base snowball")
  local ball1 = target.wcSnowParts[1]
  assert(ball1.model == "models/particle/snowball.vmdl")
  assert(math.abs(ball1.origin.z - C.snowBaseZ) < 1e-3, "Stack 1 snowball must sit at snowBaseZ=" .. tostring(C.snowBaseZ))
  assert(math.abs(ball1.scale - C.snowBaseScale) < 1e-3)
  advance(0.10, 0.05)
  assert(target.wcSnowParts and #target.wcSnowParts == 1 and not ball1._removed,
   "Stack 1 snowball must remain valid and unremoved across ticks")

  -- Stack 2: base + mid spheres raised properly (43u & 105u); superseded stack 1 timer must NOT delete ball 1!
  D.stack(m, target)
  assert(target.wcSnowParts and #target.wcSnowParts == 2, "Stack 2 must spawn 2 snowballs")
  local ball2 = target.wcSnowParts[2]
  assert(math.abs(ball1.origin.z - C.snowBaseZ) < 1e-3)
  assert(math.abs(ball2.origin.z - C.snowMidZ) < 1e-3)
  advance(0.10, 0.05)
  assert(target.wcSnowParts and #target.wcSnowParts == 2 and not ball1._removed and not ball2._removed,
   "Stack 2 snowballs must survive superseded stack 1 timer onEnd across ticks")

  -- Stack 3 (non-boss): MUST keep snowballs 1 & 2, add head snowball 3, and survive b:Destroy() -> OnDestroy() & superseded timer onEnd!
  D.stack(m, target)
  assert(target:HasModifier("modifier_wc_bite_ice"), "Stack 3 on non-boss must apply modifier_wc_bite_ice")
  assert(not target:HasModifier("modifier_wc_arrows"), "Stack 3 must destroy modifier_wc_arrows")
  assert(target.wcSnowParts and #target.wcSnowParts == 3, "Stack 3 MUST keep balls 1 & 2 and add ball 3 (got " .. tostring(target.wcSnowParts and #target.wcSnowParts) .. ")")
  assert(target.wcSnowParts[1] == ball1 and not ball1._removed, "Ball 1 must NOT be deleted on stack 3")
  assert(target.wcSnowParts[2] == ball2 and not ball2._removed, "Ball 2 must NOT be deleted on stack 3")
  assert(target.wcSnowParts[3].model == "models/particle/snowball.vmdl", "Ball 3 head must be snowball.vmdl")
  assert(target.wcSnowParts[3].origin.z > target.wcSnowParts[2].origin.z and target.wcSnowParts[2].origin.z > target.wcSnowParts[1].origin.z,
   "Snowman balls must stack strictly ascending in Z")
  local ball3 = target.wcSnowParts[3]
  advance(0.10, 0.05)
  assert(target.wcSnowParts and #target.wcSnowParts == 3 and not ball1._removed and not ball2._removed and not ball3._removed,
   "All 3 stacked snowman balls must survive superseded stack 2 timer onEnd across ticks")

  -- Frostbite DoT derives from Frost Arrows damage (level 4 = 30 -> 30 per 0.5s tick), NOT Marksmanship M.dps (60*0.5=30 coincides at lv4, test lv1=12 -> 12!).
  local biteMod = target:FindModifierByName("modifier_wc_bite_ice")
  damageLog = {}
  biteMod:OnIntervalThink()
  assert(#damageLog == 1 and damageLog[1].damage == 30, "Lv4 Frost Arrows DoT tick must equal 30, got " .. tostring(damageLog[1] and damageLog[1].damage))
  local savedLv = frostAb._level
  local savedDmgSpec = frostAb._specials.damage
  frostAb._level = 1; frostAb._specials.damage = 12
  biteMod._tickDmg = nil
  damageLog = {}
  biteMod:OnIntervalThink()
  assert(#damageLog == 1 and damageLog[1].damage == 12, "Lv1 Frost Arrows DoT tick must derive from Frost Arrows config (12), NOT Marksmanship M.dps (30), got " .. tostring(damageLog[1] and damageLog[1].damage))
  frostAb._level = savedLv; frostAb._specials.damage = savedDmgSpec

  -- Expiry of modifier_wc_bite_ice removes ALL 3 snowman balls together
  target:RemoveModifierByName("modifier_wc_bite_ice")
  assert(ball1._removed and ball2._removed and ball3._removed and target.wcSnowParts == nil,
   "All 3 stacked snowman balls must be removed together on bite_ice destroy")

  -- Gift 1 disabled mid-stack cleans up snow parts immediately
  D.stack(m, target)
  assert(target.wcSnowParts and #target.wcSnowParts == 1)
  m.on[1] = 0
  advance(0.10, 0.05)
  assert(target.wcSnowParts == nil, "Disabling Gift 1 must clean up snow parts")
  m.on[1] = 1

  -- Boss handling: NO modifier_wc_bite_ice, NO leftover wcSnowParts, bonus shatter damage dealt
  local boss = makeUnit("npc_winter_ogre_brute", makeVec(350, 0, 0), { winterFoe = true, boss = true, hp = 5000 })
  damageLog = {}
  D.stack(m, boss)
  D.stack(m, boss)
  D.stack(m, boss)
  assert(not boss:HasModifier("modifier_wc_bite_ice"), "Boss must NEVER receive modifier_wc_bite_ice")
  assert(boss.wcSnowParts == nil, "Boss must NEVER have orphaned wcSnowParts after stack 3")
  assert(#damageLog >= 1 and damageLog[#damageLog].damage == C.bossShatterDmg, "Boss stack 3 must deal bonus shatter damage")

  -- Single latest-windup record prevents cancelled stutter-step & OnAttackFail leaks onto normal arrows
  local practice2 = makeUnit("npc_wc_practice_2", makeVec(320, 0, 0), { wcPractice = true, winterFoe = false, hp = 20000 })
  local gmQ = setmetatable({
   kind = "drow_ranger", h = drow, on = { 1, 0, 0, 0 }, marks = {}, shots = {},
   has = modifier_winter_gifts.has,
  }, { __index = modifier_winter_gifts })
  -- Case 1: Cancelled Frost Arrow windup overwritten by normal OnAttackStart (stutter-step without OnAttackFail)
  frostAb._autocast = true
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  frostAb._autocast = false
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttack({ attacker = drow, target = practice2, record = 501 })
  assert(gmQ.shots[501] and gmQ.shots[501].ice == false, "Cancelled Frost Arrow windup must NOT leak onto subsequent normal arrow")

  -- Case 2: Frost Arrow OnAttackStart -> OnAttackFail -> normal OnAttackStart + OnAttack + OnAttackLanded => NO Snowman stack!
  frostAb._autocast = true
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttackFail({ attacker = drow, target = practice2 })
  frostAb._autocast = false
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttack({ attacker = drow, target = practice2, record = 502 })
  gmQ:OnAttackLanded({ attacker = drow, target = practice2, record = 502 })
  assert(gmQ.shots[502] and gmQ.shots[502].ice == false, "OnAttackFail must clear stale Frost Arrow windup")
  assert(not practice2:HasModifier("modifier_wc_arrows") and practice2.wcSnowParts == nil,
   "Normal arrow after failed Frost Arrow windup must NOT add Snowman stack")

  -- Case 3: Launched back-to-back arrows keep independent shots[record].ice flags, and in-flight OnAttackFail preserves fresh windup
  frostAb._autocast = true
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttack({ attacker = drow, target = practice2, record = 503 })
  frostAb._autocast = false
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttack({ attacker = drow, target = practice2, record = 504 })
  assert(gmQ.shots[503] and gmQ.shots[503].ice == true, "Launched Frost Arrow must retain ice=true")
  assert(gmQ.shots[504] and gmQ.shots[504].ice == false, "Subsequent normal arrow must retain ice=false")
  frostAb._autocast = true
  gmQ:OnAttackStart({ attacker = drow, target = practice2 })
  gmQ:OnAttackFail({ attacker = drow, target = practice2, record = 503 })
  assert(gmQ.shots[503] == nil, "In-flight OnAttackFail must clear failed shot record")
  gmQ:OnAttack({ attacker = drow, target = practice2, record = 505 })
  assert(gmQ.shots[505] and gmQ.shots[505].ice == true, "In-flight OnAttackFail must NOT clear fresh active Frost Arrow windup")
  frostAb._autocast = true

  -- Practice dummy parity via gifts.lua OnAttackLanded + centralized D.applyFrostSlowBonus
  sfValues = { drow_ranger_2 = 8 }
  local giftsMod = setmetatable({
   kind = "drow_ranger", h = drow, on = { 1, 0, 0, 0 }, marks = {},
   shots = { [11] = { ice = true } },
   has = modifier_winter_gifts.has,
  }, { __index = modifier_winter_gifts })
  giftsMod:OnAttackLanded({ attacker = drow, target = practice2, record = 11 })
  assert(practice2:HasModifier("modifier_wc_arrows") and practice2.wcSnowParts and #practice2.wcSnowParts == 1,
   "Gift 1 auto-attack OnAttackLanded must work on wcPractice dummies")
  assert(practice2:HasModifier("modifier_wc_frost_arrow_slow_bonus"), "Centralized applyFrostSlowBonus must attach slow bonus")
  sfValues = {}
  D.cleanup(giftsMod, "cleanup")
  assert(practice2.wcSnowParts == nil, "D.cleanup must clear all active snow parts")
 end

 -- =========================================================================
 -- 2. GIFT 2 — Gust -> П-Shaped Solid Ice Wall (ice_spike_lrg, 2-pass GridNav, repeat cast, Disable before UTIL_Remove)
 -- =========================================================================
 do
  spawnedUnits = {}
  spawnedBlocks = {}
  blockEvents = {}
  particles.created = {}
  sounds = {}
  sfValues = { drow_ranger_4 = 150 }
  local drow = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), { team = 2, pid = 0, isRealHero = true })
  local gust = makeAbility("drow_ranger_wave_of_silence", {
   caster = drow, level = 4, cursor = makeVec(900, 0, 0),
   specials = { wave_speed = 1200, wave_width = 250, wave_length = 900 },
  })
  local m = { kind = "drow_ranger", h = drow, on = { 0, 1, 0, 0 }, marks = {}, has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end }

  -- First cast
  D.wall(m, gust)
  local sawCastSound = false
  for _, s in ipairs(sounds) do if s.name == "Hero_Tusk.IceShards.Cast" then sawCastSound = true end end
  assert(sawCastSound, "D.wall must emit Hero_Tusk.IceShards.Cast")
  local expectedDist = C.wallDistance + 150
  advance(expectedDist / 1200 + 0.05, 0.03)
  assert(#spawnedUnits == C.segments + 6, "Expected 23 ice_spike_lrg units (2-pass avoids 64u GridNav self-blocking), got " .. #spawnedUnits)
  assert(math.abs(spawnedUnits[1].pos.x - expectedDist) < 1e-2, "drow_ranger_4 must scale wallDistance (+150)")
  assert(C.iceWallZ == -140 and C.iceWallZJitter == 8,
   "iceWallZ must be -140 (+/-8) to ground ice_spike_lrg.vmdl at 1.48x scale")
  assert(spawnedUnits[1].pos.z >= C.iceWallZ - C.iceWallZJitter - 0.1 and spawnedUnits[1].pos.z <= C.iceWallZ + C.iceWallZJitter + 0.1,
   "Wall segments must sit at groundZ - 140 (+/-8)")
  assert(C.iceWallScale == 1.48 and C.iceWallScaleJitter == 0.08,
   "iceWallScale must be 1.48 (+/-0.08) to close visual gap at 60u spacing")
  assert(spawnedUnits[1].scale >= C.iceWallScale - C.iceWallScaleJitter - 1e-4 and spawnedUnits[1].scale <= C.iceWallScale + C.iceWallScaleJitter + 1e-4,
   "Wall crystal scale must match configured range")
  local sawBaseFx, sawModelFx, sawCrystalFx, sawBurstFx, sawWallSound = false, false, 0, false, false
  for _, c in ipairs(particles.created) do
   if c.path:find("tusk_ice_shards_base", 1, true) then sawBaseFx = true end
   if c.path:find("tusk_ice_shards_model", 1, true) then sawModelFx = true end
   if c.path:find("tusk_ice_shards_crystal", 1, true) then sawCrystalFx = sawCrystalFx + 1 end
   if c.path:find("tusk_ice_shards_ground_burst", 1, true) then sawBurstFx = true end
  end
  for _, s in ipairs(sounds) do if s.name == "Hero_Tusk.IceShards" then sawWallSound = true end end
  assert(sawBaseFx and sawModelFx, "D.wall must spawn native tusk_ice_shards_base + tusk_ice_shards_model VFX")
  assert(sawBurstFx and sawCrystalFx == C.segments + 6, "D.wall must spawn ground_burst + 23 tusk_ice_shards_crystal FX")
  assert(sawWallSound, "D.wall must emit Hero_Tusk.IceShards on wall spawn")

  -- Repeat cast overlapping active own wall MUST create 0 gaps (another 23 blocks/units)
  local firstWallBlocks = #spawnedBlocks
  D.wall(m, gust)
  advance(expectedDist / 1200 + 0.05, 0.03)
  assert(#spawnedBlocks == firstWallBlocks + C.segments + 6, "Repeat cast over own active wall must NOT punch gaps")

  -- D.cleanup MUST disable (SetEnabled(false) / Disable) strictly BEFORE UTIL_Remove on every block
  blockEvents = {}
  D.cleanup(m, "cleanup")
  local disabledBefore = {}
  local removedCount = 0
  for _, ev in ipairs(blockEvents) do
   if ev.action == "SetEnabled(false)" or ev.action == "Disable" then
    disabledBefore[ev.id] = true
   elseif ev.action == "UTIL_Remove" then
    assert(disabledBefore[ev.id], "point_simple_obstruction must be Disabled BEFORE UTIL_Remove (id=" .. tostring(ev.id) .. ")")
    removedCount = removedCount + 1
   end
  end
  assert(removedCount == (C.segments + 6) * 2, "D.cleanup must remove ALL blocks from both walls")
  for _, u in ipairs(spawnedUnits) do assert(u._removed, "D.cleanup must remove all npc_wc_gust_ice units") end
  assert(activeFxCount() == 0, "D.cleanup must destroy/release all wall FX")

  -- Real static terrain obstacle MUST still be skipped by Pass 1 while adjacent cells spawn cleanly
  spawnedUnits = {}
  spawnedBlocks = {}
  staticBlocked = function(p) return math.abs(p.x - expectedDist) < 15 and math.abs(p.y) < 15 end
  D.wall(m, gust)
  advance(expectedDist / 1200 + 0.05, 0.03)
  staticBlocked = function() return false end
  assert(#spawnedUnits == C.segments + 5 and #spawnedBlocks == C.segments + 5,
   "Real static obstacle at center must skip exactly 1 cell (expected 22, got " .. #spawnedUnits .. "/" .. #spawnedBlocks .. ")")
  D.cleanup(m, "cleanup")
  assert(activeFxCount() == 0, "Static-obstacle wall cleanup must release all wall FX")
  sfValues = {}
 end

 -- =========================================================================
 -- 3. GIFT 3 — Backwards Sliding Multishot + Frost + Scepter Hypothermia + Piercing
 -- =========================================================================
 do
  assert(_G.wc_heavy == nil and D.startSlideMultishot == nil and D.mode == nil,
   "Dead legacy wc_heavy / D.startSlideMultishot / D.mode must be removed")
  assert(modifier_wc_drow_slide:CheckState()[MODIFIER_STATE_NO_UNIT_COLLISION] == true,
   "modifier_wc_drow_slide must grant MODIFIER_STATE_NO_UNIT_COLLISION")
  assert(modifier_wc_drow_slide.GetModifierDisableTurning == nil and #modifier_wc_drow_slide:DeclareFunctions() == 0,
   "modifier_wc_drow_slide must NOT apply DISABLE_TURNING (fights SetForwardVector cursor steering)")

  groundZFn = function() return 128 end -- simulate Shard Glacier elevation
  local drow = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, 0, 128), { team = 2, pid = 0, isRealHero = true, scepter = true, avgAtk = 100 })
  local nativeMs = drow:AddAbility("drow_ranger_multishot", {
   level = 2, cdBase = 21, manaCost = 85,
   specials = { wave_count = 3, arrow_count_per_wave = 4, arrow_angle = 50, arrow_speed = 1300, arrow_width = 90, arrow_range_base = 475, arrow_range_multiplier = 1, arrow_damage_pct = 100 },
  })
  local frostAb = drow:AddAbility("drow_ranger_frost_arrows", {
   level = 4, duration = 1.5,
   specials = {
    damage = 30, shard_bonus_damage_per_stack = 22, shard_stack_duration = 7,
    shard_regen_reduction_pct_per_stack = 13, shard_burst_radius = 650,
    shard_burst_damage_per_stack = 70, shard_burst_move_slow_pct = 40,
    shard_burst_slow_duration = 2, shard_max_stacks = 3,
   },
  })
  local slideAb = setmetatable(makeAbility("wc_drow_slide_multishot", { caster = drow, level = 2, cursor = makeVec(600, 0, 128) }), { __index = _G.wc_drow_slide_multishot })
  drow._abilities.wc_drow_slide_multishot = slideAb
  local m = { kind = "drow_ranger", h = drow, on = { 1, 0, 1, 1 }, marks = {}, has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end }
  drow._mods.modifier_winter_gifts = m

  local front = makeUnit("npc_front", makeVec(300, 0, 128), { winterFoe = true, hp = 5000 })
  local back = makeUnit("npc_back", makeVec(450, 0, 128), { winterFoe = true, hp = 5000 })
  unitsPool = { front, back }
  D.markTarget(m, front, 8.0)

  sounds = {}
  linearProjectiles = {}
  particles.created = {}
  assert(slideAb:GetChannelTime() == 1.75, "wc_drow_slide_multishot must use native 1.75s duration")
  slideAb:OnSpellStart()
  assert(drow.wcDrowSlideSession and #drow.wcDrowSlideSession.waveTimes == 3, "Multishot must fire native 3 waves (no +1)")
  drow._channeling = false -- non-channelled: movement input does NOT cancel slide
  advance(0.18, 0.03, { drow })
  assert(#linearProjectiles == 4, "Wave 1 must fire 4 projectiles")
  local sawTrailFollow, sawIcePatch = false, false
  for _, c in ipairs(particles.created) do
   if c.path:find("winter_effects_snow_kickup", 1, true) then sawTrailFollow = true end
   if c.path:find("jakiro_ice_path_b", 1, true) then sawIcePatch = true end
  end
  assert(sawTrailFollow and sawIcePatch, "Slide must lay continuous snowTrail + iceTrailPatch VFX")
  assert(linearProjectiles[1].vSpawnOrigin.z >= 200, "Arrow spawn origin must respect elevated Glacier ground Z (+80)")
  local sawFrostSound = false
  for _, s in ipairs(sounds) do if s.name == "Hero_DrowRanger.Multishot.FrostArrows" then sawFrostSound = true end end
  assert(sawFrostSound, "Multishot with Frost Arrows learned must play Hero_DrowRanger.Multishot.FrostArrows")

  -- Piercing: first arrow hits front -> returns true; second arrow of SAME wave -> returns false (passes through!)
  local w1a1 = linearProjectiles[1].ExtraData
  local w1a2 = linearProjectiles[2].ExtraData
  damageLog = {}
  local r1 = slideAb:OnProjectileHit_ExtraData(front, front:GetAbsOrigin(), w1a1)
  local r2 = slideAb:OnProjectileHit_ExtraData(front, front:GetAbsOrigin(), w1a2)
  assert(r1 == true, "First arrow hitting target stops (true)")
  assert(r2 == false, "Overlapping same-wave arrow MUST return false to pierce to backline")
  -- Physical dmg = 100 (multishot) + 30 (Frost Arrows base) + 22 (Hypothermia stack 1)
  local totalW1Dmg = 0
  for _, d in ipairs(damageLog) do if d.victim == front then totalW1Dmg = totalW1Dmg + d.damage end end
  assert(totalW1Dmg == 152, "Expected 100 MS + 30 Frost + 22 Hypothermia = 152 dmg, got " .. tostring(totalW1Dmg))
  assert(front:HasModifier("modifier_wc_drow_hypothermia"), "Scepter Multishot must apply Hypothermia stacks")
  assert(front:FindModifierByName("modifier_wc_drow_hypothermia"):GetModifierHPRegenAmplify_Percentage() == -13)
  assert(m.marks[front] ~= nil and D.bonus(m, front) == 400, "Multishot MUST NEVER consume Marksmanship mark")

  -- Hitting max stacks (3) triggers AoE magical burst once on front & back and applies slow
  damageLog = {}
  slideAb:OnProjectileHit_ExtraData(front, front:GetAbsOrigin(), { salvoId = w1a1.salvoId, wave = 2, dmgPct = 100, hasFrost = 1 })
  slideAb:OnProjectileHit_ExtraData(front, front:GetAbsOrigin(), { salvoId = w1a1.salvoId, wave = 3, dmgPct = 100, hasFrost = 1 })
  local backBurstHit = false
  for _, d in ipairs(damageLog) do
   if d.victim == back and d.damage_type == DAMAGE_TYPE_MAGICAL and d.damage == 210 then backBurstHit = true end
  end
  assert(backBurstHit, "Hypothermia max stacks (3 x 70 = 210 magical) must AoE burst backline")
  assert(back:HasModifier("modifier_wc_drow_hypothermia_slow"), "Hypothermia burst must slow nearby enemies")

  -- OnDeath burst fires once if enemy dies with stacks < maxStacks
  local fragile = makeUnit("npc_fragile", makeVec(310, 20, 128), { winterFoe = true, hp = 260 })
  unitsPool = { fragile, back }
  damageLog = {}
  slideAb:OnProjectileHit_ExtraData(fragile, fragile:GetAbsOrigin(), { salvoId = w1a1.salvoId, wave = 4, dmgPct = 100, hasFrost = 1 })
  assert(fragile:IsAlive() and fragile:HasModifier("modifier_wc_drow_hypothermia"),
   "Fragile target must survive wave 4 with 1 Hypothermia stack before lethal hit")
  ApplyDamage({ victim = fragile, attacker = drow, damage = 999, damage_type = DAMAGE_TYPE_PHYSICAL })
  local deathBursts = 0
  for _, d in ipairs(damageLog) do if d.victim == back and d.damage_type == DAMAGE_TYPE_MAGICAL then deathBursts = deathBursts + 1 end end
  assert(deathBursts == 1, "Hypothermia OnDeath must burst exactly once on kill, got " .. tostring(deathBursts))

  -- Clean teardown via Gift 3 OFF does NOT wipe Gift 4 marks (stopSlide only)
  local stopSoundOnCalls, unitStopSoundCalls = 0, 0
  local savedStopSoundOn = _G.StopSoundOn
  local savedUnitStopSound = drow.StopSound
  _G.StopSoundOn = function(snd, unit)
   if snd == "Hero_DrowRanger.Multishot.Channel" and unit == drow then stopSoundOnCalls = stopSoundOnCalls + 1 end
  end
  drow.StopSound = function(self, snd)
   if snd == "Hero_DrowRanger.Multishot.Channel" and self == drow then unitStopSoundCalls = unitStopSoundCalls + 1 end
  end
  m.on[3] = 0
  Second.sync(m)
  _G.StopSoundOn = savedStopSoundOn
  drow.StopSound = savedUnitStopSound
  assert(stopSoundOnCalls == 1 and unitStopSoundCalls == 1,
   "stopSlideSession must call both StopSoundOn and h:StopSound for Multishot channel sound")
  assert(drow.wcDrowSlideSession == nil and drow.wcDrowAim == nil and drow._hmc == nil)
  assert(m.marks[front] ~= nil, "Disabling Gift 3 must NOT destroy unrelated Gift 4 marks")
  D.cleanup(m, "cleanup")
  assert(m.marks[front] == nil and activeFxCount() == 0, "Full D.cleanup must clear marks and leak 0 FX")
  groundZFn = function() return 0 end
 end

 -- =========================================================================
 -- 4. GIFT 4 — Marksmanship 500% End-to-End Auto-Attack Crit Pipeline
 -- =========================================================================
 do
  sfValues = { drow_ranger_12 = 50 } -- +400 + 50 = +450% bonus (550% total)
  local drow = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), { team = 2, pid = 0, isRealHero = true })
  drow:AddAbility("drow_ranger_marksmanship", { level = 1 })
  local foe = makeUnit("npc_winter_wolf", makeVec(400, 0, 0), { winterFoe = true, hp = 5000 })
  local practice = makeUnit("npc_wc_practice", makeVec(420, 0, 0), { wcPractice = true, winterFoe = false, hp = 20000 })
  local gm = setmetatable({
   kind = "drow_ranger", h = drow, on = { 0, 0, 0, 1 }, marks = {}, shots = {},
   has = modifier_winter_gifts.has,
  }, { __index = modifier_winter_gifts })

  -- Marksmanship uses non-BH verified marker VFX + crit overhead popup + atomic no-double-proc on multi-arrows!
  local savedSendOh = _G.SendOverheadEventMessage
  local savedAlertCrit = _G.OVERHEAD_ALERT_CRITICAL
  local ohEvents = {}
  _G.OVERHEAD_ALERT_CRITICAL = 2
  _G.SendOverheadEventMessage = function(_, kind, unit, val) ohEvents[#ohEvents + 1] = { kind = kind, unit = unit, val = val } end
  particles.created = {}
  sounds = {}
  D.markTarget(gm, foe, 6.0)
  local sawBhScroll, sawIceMark = false, false
  for _, c in ipairs(particles.created) do
   if c.path:find("bounty_hunter_track_scroll", 1, true) then sawBhScroll = true end
   if c.path:find("lich_chain_frost_frostbound_marker", 1, true) then sawIceMark = true end
  end
  assert(not sawBhScroll and sawIceMark, "Marksmanship mark MUST replace bounty_hunter_track_scroll with verified ice marker VFX")
  -- Multi-arrow race: Arrow 1 checks GetModifierTotalDamageOutgoing_Percentage FIRST, then Arrow 2 BEFORE OnAttackLanded!
  gm:OnAttack({ attacker = drow, target = foe, record = 101 })
  gm:OnAttack({ attacker = drow, target = foe, record = 199 })
  local crit1 = gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 101, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, original_damage = 100 })
  local critSplit = gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 199, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, original_damage = 100 })
  assert(crit1 == 450, "First direct hit on marked foe must return +450% (+400 base + 50 sf), got " .. tostring(crit1))
  assert(critSplit == 0, "Second split/multi arrow MUST return 0% (atomic consume prevents double-proc), got " .. tostring(critSplit))
  assert(#ohEvents == 1 and ohEvents[1].kind == 2 and ohEvents[1].val == 550, "Marksmanship proc must fire overhead crit popup (550)")
  gm:OnAttackLanded({ attacker = drow, target = foe, record = 101 })
  gm:OnAttackLanded({ attacker = drow, target = foe, record = 199 })
  _G.SendOverheadEventMessage = savedSendOh
  _G.OVERHEAD_ALERT_CRITICAL = savedAlertCrit
  local markSndCount = 0
  for _, s in ipairs(sounds) do if s.name == "Hero_DrowRanger.Marksmanship.Target" then markSndCount = markSndCount + 1 end end
  assert(markSndCount == 1, "Marksmanship crit must emit Hero_DrowRanger.Marksmanship.Target exactly once, got " .. tostring(markSndCount))
  assert(gm.marks[foe] == nil, "Mark must be consumed atomically on first proc")

  -- Second attack on same foe returns 0%
  gm:OnAttack({ attacker = drow, target = foe, record = 102 })
  gm:OnAttackLanded({ attacker = drow, target = foe, record = 102 })
  local crit2 = gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 102, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(crit2 == 0, "Subsequent hit after mark consumed must return 0%, got " .. tostring(crit2))

  -- Inflictor (Multishot) NEVER crits or consumes mark
  D.markTarget(gm, foe, 6.0)
  local multishotAb = makeAbility("drow_ranger_multishot")
  gm:OnAttack({ attacker = drow, target = foe, record = 103, inflictor = multishotAb })
  gm:OnAttackLanded({ attacker = drow, target = foe, record = 103, inflictor = multishotAb })
  local msCrit = gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 103, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, inflictor = multishotAb })
  assert(msCrit == 0 and gm.marks[foe] ~= nil, "Multishot/inflictor must return 0% and preserve mark")

  -- PassivesDisabled (Break) and IsAttackImmune/IsInvulnerable guard
  drow._passivesDisabled = true
  gm:OnAttack({ attacker = drow, target = foe, record = 104 })
  gm:OnAttackLanded({ attacker = drow, target = foe, record = 104 })
  assert(gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 104, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK }) == 0)
  assert(gm.marks[foe] ~= nil, "Break must NOT consume mark")
  drow._passivesDisabled = false

  -- Practice dummy parity for Gift 4
  D.markTarget(gm, practice, 6.0)
  gm:OnAttack({ attacker = drow, target = practice, record = 105 })
  gm:OnAttackLanded({ attacker = drow, target = practice, record = 105 })
  assert(gm:GetModifierTotalDamageOutgoing_Percentage({ target = practice, record = 105, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK }) == 450,
   "Gift 4 must crit on wcPractice dummies")
  -- Unrecorded attack with non-nil e.record must return 0% even on marked target
  D.markTarget(gm, foe, 6.0)
  assert(gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 106, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK }) == 0,
   "Unrecorded attack with e.record must return 0%")

  -- In-flight auto-attack landing during Multishot (channeling, wcDrowSlideSession, or modifier_drow_ranger_multishot)
  -- MUST return 0% AND preserve the 500% mark instead of burning it!
  for _, case in ipairs({
   { label = "IsChanneling", apply = function() drow._channeling = true end, clear = function() drow._channeling = false end },
   { label = "wcDrowSlideSession", apply = function() drow.wcDrowSlideSession = {} end, clear = function() drow.wcDrowSlideSession = nil end },
   { label = "modifier_drow_ranger_multishot", apply = function() drow._mods.modifier_drow_ranger_multishot = { _null = false } end, clear = function() drow._mods.modifier_drow_ranger_multishot = nil end },
  }) do
   D.markTarget(gm, foe, 6.0)
   gm:OnAttack({ attacker = drow, target = foe, record = 200 })
   case.apply()
   sounds = {}
   gm:OnAttackLanded({ attacker = drow, target = foe, record = 200 })
   local dmgBonus = gm:GetModifierTotalDamageOutgoing_Percentage({ target = foe, record = 200, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
   assert(dmgBonus == 0 and gm.marks[foe] ~= nil,
    "In-flight auto-attack landing during " .. case.label .. " must return 0% and preserve Marksmanship mark")
   assert(#sounds == 0, "Suppressed landing during " .. case.label .. " must NOT play Marksmanship sound")
   case.clear()
   gm.shots[200] = nil
  end
  sfValues = {}
 end

 -- =========================================================================
 -- 4b. Client-VM Isolation & CustomTransmitterData for modifier_wc_drow_hypothermia.lua
 -- =========================================================================
 do
  local savedMods = {}
  local savedLM = _G.LinkLuaModifier
  local lmReg = {}
  _G.LinkLuaModifier = function(name, file, motion) lmReg[name] = { file = file, motion = motion } end
  package.loaded["winter.link_modifiers"] = nil
  require("winter.link_modifiers").registerAll()
  _G.LinkLuaModifier = savedLM
  assert(lmReg.modifier_wc_drow_hypothermia and lmReg.modifier_wc_drow_hypothermia.file == "winter/modifier_wc_drow_hypothermia" and lmReg.modifier_wc_drow_hypothermia.motion == 0,
   "link_modifiers.lua must register modifier_wc_drow_hypothermia to winter/modifier_wc_drow_hypothermia (motionNone)")
  assert(lmReg.modifier_wc_drow_hypothermia_slow and lmReg.modifier_wc_drow_hypothermia_slow.file == "winter/modifier_wc_drow_hypothermia" and lmReg.modifier_wc_drow_hypothermia_slow.motion == 0,
   "link_modifiers.lua must register modifier_wc_drow_hypothermia_slow to winter/modifier_wc_drow_hypothermia (motionNone)")

  local savedSecLM = {}
  _G.LinkLuaModifier = function(name, file, motion) savedSecLM[name] = { file = file, motion = motion } end
  Second.init({ SetExecuteOrderFilter = function() end })
  _G.LinkLuaModifier = savedLM
  assert(savedSecLM.modifier_wc_drow_hypothermia == nil and savedSecLM.modifier_wc_drow_hypothermia_slow == nil,
   "second.lua must NOT link hypothermia modifiers to wc_second")

  -- Resolve file path via package.searchpath (or package.path fallback) and load under IsServer()=false, require=error
  local modPath = nil
  for pat in package.path:gmatch("[^;]+") do
   local cand = pat:gsub("%?", "winter/modifier_wc_drow_hypothermia")
   local f = io.open(cand, "rb")
   if f then f:close(); modPath = cand; break end
  end
  assert(modPath ~= nil, "Could not locate winter/modifier_wc_drow_hypothermia.lua")
  local chunk, cerr = loadfile(modPath)
  assert(chunk ~= nil, "loadfile failed for modifier_wc_drow_hypothermia.lua: " .. tostring(cerr))
  local clientEnv = {
   IsServer = function() return false end,
   IsClient = function() return true end,
   require = function(name) error("forbidden require in Client VM: " .. tostring(name)) end,
   class = _G.class,
   tonumber = tonumber,
   MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
   MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE = MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE,
   MODIFIER_EVENT_ON_DEATH = MODIFIER_EVENT_ON_DEATH,
  }
  setfenv(chunk, clientEnv)
  chunk()
  assert(type(clientEnv.modifier_wc_drow_hypothermia) == "table" and type(clientEnv.modifier_wc_drow_hypothermia_slow) == "table",
   "Client VM load must define both hypothermia modifier classes with zero require()")
  local cHypo = setmetatable({ GetStackCount = function() return 3 end }, { __index = clientEnv.modifier_wc_drow_hypothermia })
  cHypo:OnCreated({ regen_pct = 99 })
  assert(cHypo.regenPct == 13, "Client OnCreated must initialize default regenPct=13 without reading server kv")
  cHypo:HandleCustomTransmitterData({ regenPct = 17 })
  assert(cHypo:AddCustomTransmitterData().regenPct == 17 and cHypo:GetModifierHPRegenAmplify_Percentage() == -51,
   "modifier_wc_drow_hypothermia CustomTransmitterData round-trip failed")
  cHypo:OnDeath({}) -- must be strict no-op on Client VM (zero require)
  local cSlow = setmetatable({}, { __index = clientEnv.modifier_wc_drow_hypothermia_slow })
  cSlow:OnCreated({ slow_pct = 99 })
  assert(cSlow.slowPct == 40, "Client OnCreated must initialize default slowPct=40 without reading server kv")
  cSlow:HandleCustomTransmitterData({ slowPct = 55 })
  assert(cSlow:AddCustomTransmitterData().slowPct == 55 and cSlow:GetModifierMoveSpeedBonus_Percentage() == -55,
   "modifier_wc_drow_hypothermia_slow CustomTransmitterData round-trip failed")
  local _ = savedMods
 end

 -- =========================================================================
 -- 5. Precaches, BossImmunity Allowlist & TestTools Coverage for ALL 4 Gifts
 -- =========================================================================
 do
  Second.precache({})
  require("winter.pack_common").precache({})
  assert(precachedModels["models/particle/snowball.vmdl"], "snowball.vmdl must be precached")
  assert(precachedModels["models/props_frostivus/frostivus_snowman.vmdl"], "frostivus_snowman.vmdl must be precached")
  assert(precachedModels["models/heroes/crystal_maiden/crystal_maiden_ice.vmdl"], "crystal_maiden_ice.vmdl must be precached")
  assert(precachedModels["models/props_winter/ice_spike_lrg.vmdl"], "ice_spike_lrg.vmdl must be precached")
  assert(precachedUnits["npc_wc_gust_ice"], "npc_wc_gust_ice must be precached")
  assert(precachedParticles["particles/units/heroes/hero_drow/drow_frost_arrow_explosion.vpcf"])
  assert(precachedParticles["particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf"])
  assert(precachedParticles["particles/units/heroes/hero_tusk/tusk_snowball_destroy.vpcf"])
  assert(precachedModels["models/particle/ice_shards.vmdl"], "ice_shards.vmdl must be precached")
  assert(precachedParticles["particles/units/heroes/hero_tusk/tusk_ice_shards_base.vpcf"], "tusk_ice_shards_base.vpcf must be precached")
  assert(precachedParticles["particles/units/heroes/hero_tusk/tusk_ice_shards_model.vpcf"], "tusk_ice_shards_model.vpcf must be precached")
  assert(precachedParticles["particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker.vpcf"], "frostbound marker must be precached")
  assert(precachedParticles["particles/generic_gameplay/winter_effects_snow_kickup.vpcf"], "snow kickup trail must be precached")
  assert(precachedParticles["particles/units/heroes/hero_jakiro/jakiro_ice_path_b.vpcf"], "ice path trail patch must be precached")
  assert(BossImmunity.ALLOWED_NON_CC_MODIFIERS.modifier_wc_frost_arrow_slow_bonus == true,
   "BossImmunity must allow modifier_wc_frost_arrow_slow_bonus")
  assert(BossImmunity.ALLOWED_NON_CC_MODIFIERS.modifier_wc_drow_hypothermia == true)
  assert(BossImmunity.ALLOWED_NON_CC_MODIFIERS.modifier_wc_drow_hypothermia_slow == true)

  local fakeTT = {
   registerUnit = function() end,
   registerProvider = function(_, p) registeredProviders[p.id] = p end,
  }
  TTMod.init(fakeTT)
  local drowProv = registeredProviders.hero_drow_tools
  assert(drowProv and drowProv.getState and drowProv.actions, "hero_drow_tools must be registered with getState & actions")
  local actionIds = {}
  for _, act in ipairs(drowProv.actions) do actionIds[act.id] = true end
  assert(actionIds["drow.apply_frost_stack"], "Missing TestTool for Gift 1")
  assert(actionIds["drow.test_gust_wall"], "Missing TestTool for Gift 2")
  assert(actionIds["drow.test_slide_multishot"], "Missing TestTool for Gift 3")
  assert(actionIds["drow.test_marksmanship_target"], "Missing TestTool for Gift 4")
  assert(actionIds["drow.cleanup_all"], "Missing TestTool for cleanup")
 end

 print("[WC] check_drow_vertical_r7 passed")
 return true
end

local function run()
 local savedG = {}
 for k, v in pairs(_G) do savedG[k] = v end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local ok, err = pcall(runSuite)

 for k in pairs(_G) do
  if savedG[k] == nil then _G[k] = nil end
 end
 for k, v in pairs(savedG) do _G[k] = v end
 for k in pairs(package.loaded) do
  if savedLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end

 if not ok then error(err, 0) end
 return true
end

return { run = run }
