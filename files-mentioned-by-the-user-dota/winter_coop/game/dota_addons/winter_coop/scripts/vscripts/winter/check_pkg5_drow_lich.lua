-- Behavioral regression & verification suite for Wave 5A Track 1 (Drow Ranger & Lich Pkg5 fixes).
-- Covers:
--   (a) Drow Multishot slide (15-tick grace window, modifier_drow_ranger_multishot, modifier_wc_drow_slide HMC,
--       live facing turn, GridNav clamp, trail cap <= 6, SLIDE_ABORT logging, clean interrupt/rejection cleanup)
--   (b) Drow Gust U-Wall (varied tall scale, jittered angles within +/-12 deg, <= 16 persistent FX, burst pop,
--       23 blockers, unstuck, full expiry cleanup)
--   (c) Lich native orbital Chain Frost (0 npc_wc_ball, single TrackingProjectile in flight with 0 stacked FX,
--       modifier_wc_lich_orbit HMC, native lich_chain_frost_frostbound* FX, death orbit on lastCenter, wc_jump,
--       interrupt & finish cleanup)
--   (d) Lich Vital Mana dynamic per-ability cost engine (I.getBaseManaCost, I.computeAbilityCosts,
--       Second Wind free=1, GetManaCost==0 under 100% reduction hazard, immediate UISync.syncPlayerHud)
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
  local l = math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
  if l <= 1e-8 then return makeVec(0, 0, 0) end
  return makeVec(self.x / l, self.y / l, self.z / l)
 end
 function mt:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
 return setmetatable(v, mt)
end

local function runSuite()
 local now = 100.0
 local uniq = 0
 local entSeq = 0
 local timers = {}
 local particles = { nextId = 0, alive = {}, created = {}, destroyed = {}, released = {}, forwards = {} }
 local linkedMods = {}
 local createdUnits = {}
 local spawnedBlocks = {}
 local projectiles = {}
 local logs = {}
 local unstuckCalls = {}
 local blockedFn = function() return false end
 local motionReject = false
 local unitsPool = {}
 local hudSyncCalls = {}
 local wardrobeCalls = {}

 local function activeFxCount()
  local n = 0
  for _ in pairs(particles.alive) do n = n + 1 end
  return n
 end

 local function activeTimerCount()
  local n = 0
  for _, t in pairs(timers) do if t.active then n = n + 1 end end
  return n
 end

 local function advance(totalSec, step, driveHmcUnits)
  step = step or 0.03
  local target = now + totalSec
  local guard = 0
  while now < target - 1e-6 do
   guard = guard + 1
   assert(guard < 2000, "timer advance guard")
   local nextNow = math.min(target, now + step)
   local dt = nextNow - now
   now = nextNow
   -- Pump active horizontal motion controllers just like Source 2 server physics.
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

 local function findLogs(tag)
  local out = {}
  for _, entry in ipairs(logs) do
   if entry.tag == tag then out[#out + 1] = entry end
  end
  return out
 end

 _G.class = function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end
 _G.Vector = makeVec
 _G.VectorToAngles = function(v)
  return { x = 0, y = math.deg(math.atan2(v.y, v.x)), z = 0 }
 end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DoUniqueString = function(p) uniq = uniq + 1; return tostring(p or "u") .. "_" .. uniq end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, 0) end
 _G.GridNav = {
  IsTraversable = function(self, p) return not blockedFn(p) end,
  IsBlocked = function(self, p) return blockedFn(p) end,
 }
 _G.FindClearSpaceForUnit = function(u, p)
  unstuckCalls[#unstuckCalls + 1] = { unit = u, pos = p }
 end
 _G.FindUnitsInRadius = function(_, center, _, radius)
  local out = {}
  for _, u in ipairs(unitsPool) do
   if (u:GetAbsOrigin() - center):Length2D() <= radius then out[#out + 1] = u end
  end
  return out
 end
 _G.EmitSoundOnLocationWithCaster = function() end
 _G.DoEntFireByInstanceHandle = function() end
 _G.UTIL_Remove = function(o) if o then o._removed = true end end
 _G.RandomInt = function(a) return a end
 _G.RandomFloat = function(a) return a end
 _G.ApplyDamage = function(t)
  if t.victim and t.victim._hp then t.victim._hp = math.max(0, t.victim._hp - (t.damage or 0)) end
  return t.damage or 0
 end
 _G.LinkLuaModifier = function(name, file, motion)
  linkedMods[name] = { file = file, motion = motion }
  local modPath = file:gsub("/", ".")
  package.loaded[modPath] = nil
  require(modPath)
 end
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.DOTA_TEAM_NEUTRALS = 4
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_BASIC = 18
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.FIND_CLOSEST = 1
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.MODIFIER_STATE_INVULNERABLE = 1
 _G.MODIFIER_STATE_UNSELECTABLE = 2
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 3
 _G.MODIFIER_STATE_ROOTED = 4
 _G.MODIFIER_STATE_DISARMED = 5
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 6
 _G.MODIFIER_STATE_MUTED = 7
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 8
 _G.MODIFIER_PROPERTY_MODEL_CHANGE = 9
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 10
 _G.MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 11
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 12
 _G.MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING = 13
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 14
 _G.MODIFIER_PROPERTY_DISABLE_HEALING = 15
 _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512

 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, name, fn, delay)
     timers[name] = { fn = fn, at = now + (delay or 0), active = true }
    end,
   }
  end,
 }

 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   particles.nextId = particles.nextId + 1
   local id = particles.nextId
   particles.alive[id] = { path = path, attach = attach, owner = owner }
   particles.created[#particles.created + 1] = { id = id, path = path, attach = attach, owner = owner }
   return id
  end,
  SetParticleControl = function(_, id, cp, vec)
   if particles.alive[id] then particles.alive[id]["cp" .. cp] = vec end
  end,
  SetParticleControlForward = function(_, id, cp, vec)
   particles.forwards[id] = { cp = cp, vec = vec }
  end,
  DestroyParticle = function(_, id)
   if not particles.alive[id] and particles.destroyed[id] then
    error("double DestroyParticle on id " .. tostring(id))
   end
   particles.destroyed[id] = true
   particles.alive[id] = nil
  end,
  ReleaseParticleIndex = function(_, id)
   particles.released[id] = true
   particles.alive[id] = nil
  end,
 }

 _G.ProjectileManager = {
  CreateTrackingProjectile = function(_, info)
   projectiles[#projectiles + 1] = info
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
  createdUnits[#createdUnits + 1] = u
  return u
 end

 _G.SpawnEntityFromTableSynchronous = function(kind, kv)
  entSeq = entSeq + 1
  local id = entSeq
  local b = {
   kind = kind,
   origin = kv.origin,
   _removed = false,
   IsNull = function(self) return self._removed end,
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
  function mod:ApplyHorizontalMotionController()
   if motionReject then return false end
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
   _manaCost = opts.manaCost or 0,
   _kvMana = opts.kvMana,
   _svMana = opts.svMana,
   _isItem = opts.isItem or false,
   _hidden = opts.hidden or false,
   _activated = opts.activated ~= false,
   _cdLeft = opts.cdLeft or 0,
   _cursor = opts.cursor or makeVec(500, 0, 0),
   _target = opts.target,
   _caster = opts.caster,
   _specials = opts.specials or {},
   _behavior = opts.behavior or 0,
  }
  function ab:IsNull() return false end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:IsItem() return self._isItem end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(v) self._hidden = v end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(v) self._activated = v end
  function ab:GetCooldownTimeRemaining() return self._cdLeft end
  function ab:GetManaCost() return self._manaCost end
  function ab:GetLevelSpecialValueFor(k)
   if k == "AbilityManaCost" then return self._svMana or 0 end
   return 0
  end
  function ab:GetAbilityKeyValues()
   return { AbilityManaCost = self._kvMana }
  end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetBehaviorInt() return self._behavior end
  function ab:GetCursorPosition() return self._cursor end
  function ab:GetCursorTarget() return self._target end
  function ab:GetCaster() return self._caster end
  return ab
 end

 local function makeHero(name, pos, fwd, opts)
  opts = opts or {}
  entSeq = entSeq + 1
  local id = entSeq
  local h = {
   _name = name,
   pos = makeVec(pos.x, pos.y, pos.z),
   fwd = makeVec(fwd.x, fwd.y, fwd.z),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or 1000,
   _mana = opts.mana or 500,
   _maxMana = opts.maxMana or 500,
   _alive = true,
   _team = opts.team or 2,
   _pid = opts.pid ~= nil and opts.pid or 0,
   _channeling = opts.channeling or false,
   _stunned = false,
   _rooted = false,
   _idealSpeed = opts.idealSpeed or 350,
   _mods = {},
   _hmc = nil,
   _abilities = {},
   _abilityList = {},
   _items = {},
   _soundsStopped = {},
   _noDraw = false,
   _heals = {},
   winterFoe = opts.winterFoe or false,
  }
  function h:IsNull() return false end
  function h:IsAlive() return self._alive end
  function h:IsRealHero() return opts.isRealHero ~= false end
  function h:IsIllusion() return false end
  function h:IsMagicImmune() return false end
  function h:IsChanneling() return self._channeling end
  function h:IsStunned() return self._stunned end
  function h:IsRooted() return self._rooted end
  function h:IsCurrentlyHorizontalMotionControlled() return self._hmc ~= nil end
  function h:IsCurrentlyVerticalMotionControlled() return false end
  function h:RemoveHorizontalMotionController(m)
   if self._hmc == m then self._hmc = nil end
  end
  function h:GetIdealSpeed() return self._idealSpeed end
  function h:GetAbsOrigin() return self.pos end
  function h:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
  function h:GetForwardVector() return self.fwd end
  function h:GetTeamNumber() return self._team end
  function h:GetPlayerOwnerID() return self._pid end
  function h:GetHealth() return self._hp end
  function h:GetMaxHealth() return self._maxHp end
  function h:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function h:Heal(a) self._heals[#self._heals + 1] = a; self._hp = math.min(self._maxHp, self._hp + a) end
  function h:GetMana() return self._mana end
  function h:GetMaxMana() return self._maxMana end
  function h:SetMana(v) self._mana = v end
  function h:entindex() return id end
  function h:GetUnitName() return self._name end
  function h:EmitSound() end
  function h:StopSound(s) self._soundsStopped[#self._soundsStopped + 1] = s end
  function h:AddNoDraw() self._noDraw = true end
  function h:RemoveNoDraw() self._noDraw = false end
  function h:HasModifier(n) return self._mods[n] ~= nil end
  function h:FindModifierByName(n) return self._mods[n] end
  function h:AddNewModifier(caster, ab, n, kv)
   local mod = makeMod(n, self, caster, ab, kv)
   if not mod._null then self._mods[n] = mod end
   return mod
  end
  function h:RemoveModifierByName(n)
   if self._mods[n] then self._mods[n]:Destroy() end
  end
  function h:FindAbilityByName(n) return self._abilities[n] end
  function h:AddAbility(n)
   local ab = makeAbility(n, { caster = self })
   self._abilities[n] = ab
   self._abilityList[#self._abilityList + 1] = ab
   return ab
  end
  function h:GetAbilityByIndex(i) return self._abilityList[i + 1] end
  function h:GetItemInSlot(i) return self._items[i + 1] end
  function h:SwapAbilities(a, b, showA, showB)
   if self._abilities[a] then self._abilities[a]:SetHidden(not showA) end
   if self._abilities[b] then self._abilities[b]:SetHidden(not showB) end
  end
  return h
 end

 package.loaded["winter.wardrobe"] = {
  hide = function(u, on) wardrobeCalls[#wardrobeCalls + 1] = { u = u, on = on } end,
 }
 package.loaded["winter.ui_sync"] = {
  syncPlayerHud = function(pid) hudSyncCalls[#hudSyncCalls + 1] = pid; return true end,
 }
 local secondWindReady = false
 local swSpentCalls = {}
 local commonGiftsState = {}
 package.loaded["winter.common_gifts"] = {
  isSecondWindReady = function() return secondWindReady end,
  spent = function(pid, cost, t)
   if not secondWindReady or cost <= 0 then return false end
   swSpentCalls[#swSpentCalls + 1] = { pid = pid, cost = cost, t = t }
   secondWindReady = false
   commonGiftsState[pid] = commonGiftsState[pid] or { active = { second_wind = true } }
   commonGiftsState[pid].nextFree = t + 60
   return true
  end,
  playerState = commonGiftsState,
 }
 package.loaded["winter.ai.pudge_junior_ai"] = { cfg = { evalInterval = 0.2 } }
 package.loaded["winter.arena"] = {}

 local X
 X = {
  epoch = 1,
  models = {},
  fx = {
   snowBreak = "particles/hw_fx/snowball_summon_aoe_snow_burst.vpcf",
   shardBase = "particles/units/heroes/hero_tusk/tusk_ice_shards_base.vpcf",
   shardBurst = "particles/units/heroes/hero_tusk/tusk_ice_shards_ground_burst.vpcf",
   orb = "particles/units/heroes/hero_lich/lich_chain_frost.vpcf",
   orbHit = "particles/units/heroes/hero_lich/lich_chain_frost_explode.vpcf",
  },
  log = function(tag, a, b, c, d, e)
   logs[#logs + 1] = { tag = tag, a = a, b = b, c = c, d = d, e = e }
  end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  particle = function(key, p, r, owner)
   local id = ParticleManager:CreateParticle(X.fx[key] or key, owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN, owner)
   if not owner and p then ParticleManager:SetParticleControl(id, 0, p) end
   if r then ParticleManager:SetParticleControl(id, 1, Vector(r, r, r)) end
   return id
  end,
  pop = function(key, p, r, owner)
   local id = ParticleManager:CreateParticle(X.fx[key] or key, owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN, owner)
   if not owner and p then ParticleManager:SetParticleControl(id, 0, p) end
   if r then ParticleManager:SetParticleControl(id, 1, Vector(r, r, r)) end
   ParticleManager:ReleaseParticleIndex(id)
  end,
  cut = function(id)
   if id then
    ParticleManager:DestroyParticle(id, false)
    ParticleManager:ReleaseParticleIndex(id)
   end
  end,
  remove = function(u) if u and not u:IsNull() then UTIL_Remove(u) end end,
  safe = function(_, _, q) return q end,
  timer = function(h, delay, f, finish)
   local name = DoUniqueString("wc_pkg5")
   timers[name] = { fn = f, finish = finish, h = h, at = now + (delay or 0), active = true }
  end,
  all = function(h, p, r, both)
   return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r, both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY)
  end,
  hurt = function(h, a, u, n) return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n }) end,
  area = function() end,
  lock = function() end,
  release = function() end,
 }
 package.loaded["winter.pack_common"] = X
 package.loaded["winter.second_drow"] = nil
 package.loaded["winter.second_lich"] = nil
 package.loaded["winter.companions"] = nil

 local D = require("winter.second_drow")
 local L = require("winter.second_lich")

 assert(linkedMods.modifier_wc_drow_slide and linkedMods.modifier_wc_drow_slide.file == "winter/modifier_wc_drow_slide" and linkedMods.modifier_wc_drow_slide.motion == LUA_MODIFIER_MOTION_HORIZONTAL,
  "second_drow.lua must LinkLuaModifier modifier_wc_drow_slide with LUA_MODIFIER_MOTION_HORIZONTAL")
 assert(linkedMods.modifier_wc_lich_orbit and linkedMods.modifier_wc_lich_orbit.file == "winter/modifier_wc_lich_orbit" and linkedMods.modifier_wc_lich_orbit.motion == LUA_MODIFIER_MOTION_HORIZONTAL,
  "second_lich.lua must LinkLuaModifier modifier_wc_lich_orbit with LUA_MODIFIER_MOTION_HORIZONTAL")

 -- =========================================================================
 -- (a) Drow Multishot slide via modifier_wc_drow_slide (grace + mod + HMC + abort)
 -- =========================================================================
 do
  -- (a1) Delayed IsChanneling() true at tick 5 survives grace window and drives via UpdateHorizontalMotion
  local drow = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0), { idealSpeed = 350, channeling = false })
  local m = { h = drow, on = { 0, 0, 1, 0 }, marks = {} }
  local multiAb = makeAbility("drow_ranger_multishot", { caster = drow, cursor = makeVec(500, 0, 0) })
  logs = {}
  D.startSlideMultishot(m, multiAb)
  advance(0.12, 0.03, { drow }) -- 4 ticks still false
  assert(m.slideState ~= nil and drow.pos.x == 0 and not drow:HasModifier("modifier_wc_drow_slide"),
   "Must wait during 15-tick grace window without aborting or moving")
  drow._channeling = true -- tick 5 flips true
  advance(0.24, 0.03, { drow })
  assert(drow:HasModifier("modifier_wc_drow_slide") and drow._hmc ~= nil,
   "Must attach modifier_wc_drow_slide and register horizontal motion controller")
  assert(drow.pos.x < -90 and math.abs(drow.pos.y) < 1e-4, "Must slide backwards along -X via UpdateHorizontalMotion, got " .. tostring(drow.pos.x))
  -- Turn mid-slide to +Y -> slide along -Y
  local turnX = drow.pos.x
  drow.fwd = makeVec(0, 1, 0)
  advance(0.15, 0.03, { drow })
  assert(math.abs(drow.pos.x - turnX) < 1e-3 and drow.pos.y < -60, "Turning to +Y must slide smoothly along -Y")
  -- GridNav wall clamp stops sliding without tunneling
  local wallY = drow.pos.y - 20
  blockedFn = function(p) return p.y < wallY end
  advance(0.15, 0.03, { drow })
  assert(drow.pos.y >= wallY - 1e-3, "Slide must clamp cleanly against blocked GridNav cell")
  blockedFn = function() return false end
  -- Stun aborts cleanly with SLIDE_ABORT log and 0 leaked FX
  drow._stunned = true
  advance(0.03, 0.03, { drow })
  assert(m.slideState == nil and not drow:HasModifier("modifier_wc_drow_slide") and drow._hmc == nil and activeFxCount() == 0,
   "Stun must cleanly destroy motion modifier and release all FX")
  local aborts = findLogs("SLIDE_ABORT")
  assert(#aborts == 1 and aborts[1].b == "stunned", "Expected SLIDE_ABORT reason 'stunned'")

  -- (a2) modifier_drow_ranger_multishot alone keeps slide active even if IsChanneling() == false
  local drow2 = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0), { idealSpeed = 300, channeling = false })
  drow2._mods.modifier_drow_ranger_multishot = { _name = "modifier_drow_ranger_multishot", _null = false, IsNull = function() return false end }
  local m2 = { h = drow2, on = { 0, 0, 1, 0 }, marks = {} }
  local fxBefore = #particles.created
  local maxAlive = 0
  D.startSlideMultishot(m2, makeAbility("drow_ranger_multishot", { caster = drow2 }))
  assert(drow2:HasModifier("modifier_wc_drow_slide"), "Must attach slide immediately when modifier_drow_ranger_multishot is present")
  for _ = 1, 90 do
   advance(0.03, 0.03, { drow2 })
   local alive = activeFxCount()
   if alive > maxAlive then maxAlive = alive end
  end
  assert(drow2.pos.x < -800, "Slide driven by modifier_drow_ranger_multishot must move full duration")
  assert(maxAlive <= 6, "Slide trail must stay capped <= 6, got " .. tostring(maxAlive))
  assert(#particles.created - fxBefore >= 12, "Full slide must emit periodic trail FX")
  assert(m2.slideState == nil and activeFxCount() == 0 and drow2._hmc == nil, "Natural completion must leak 0 FX/modifiers")

  -- (a3) External OnHorizontalMotionInterrupted cleans up cleanly + logs SLIDE_ABORT + skips FindClearSpaceForUnit
  local drow3 = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0), { channeling = true })
  local m3 = { h = drow3, on = { 0, 0, 1, 0 }, marks = {} }
  logs = {}
  unstuckCalls = {}
  D.startSlideMultishot(m3, makeAbility("drow_ranger_multishot", { caster = drow3 }))
  advance(0.06, 0.03, { drow3 })
  drow3._hmc:OnHorizontalMotionInterrupted()
  assert(m3.slideState == nil and not drow3:HasModifier("modifier_wc_drow_slide") and drow3._hmc == nil and activeFxCount() == 0,
   "OnHorizontalMotionInterrupted must remove modifier and cut all trail FX")
  assert(#unstuckCalls == 0, "Interrupted Drow slide must skip FindClearSpaceForUnit")
  local intAborts = findLogs("SLIDE_ABORT")
  assert(#intAborts == 1 and intAborts[1].b == "interrupted", "Expected SLIDE_ABORT reason 'interrupted'")
  advance(0.10, 0.03, { drow3 })
  assert(activeTimerCount() == 0, "Timer must exit cleanly after interrupt")

  -- (a4) Grace timeout after 15 ticks aborts cleanly with 0 movement and logs SLIDE_ABORT
  local drow4 = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0), { channeling = false })
  local m4 = { h = drow4, on = { 0, 0, 1, 0 }, marks = {} }
  logs = {}
  D.startSlideMultishot(m4, makeAbility("drow_ranger_multishot", { caster = drow4 }))
  advance(0.09, 0.03, { drow4 })
  assert(m4.slideState ~= nil, "Must NOT abort at 0.09s under 15-tick grace window")
  advance(0.45, 0.03, { drow4 })
  assert(m4.slideState == nil and drow4.pos.x == 0 and activeFxCount() == 0, "Non-channeling cast must abort after grace window with 0 movement")
  local gtAborts = findLogs("SLIDE_ABORT")
  assert(#gtAborts == 1 and gtAborts[1].b == "grace_timeout", "Expected SLIDE_ABORT reason 'grace_timeout'")

  -- (a5) Rejected ApplyHorizontalMotionController does NOT fall back to raw SetAbsOrigin
  motionReject = true
  local drow5 = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0), { channeling = true })
  local m5 = { h = drow5, on = { 0, 0, 1, 0 }, marks = {} }
  logs = {}
  D.startSlideMultishot(m5, makeAbility("drow_ranger_multishot", { caster = drow5 }))
  motionReject = false
  assert(m5.slideState == nil and drow5.pos.x == 0 and activeFxCount() == 0, "Rejected HMC must abort cleanly without moving")
  local rejAborts = findLogs("SLIDE_ABORT")
  assert(#rejAborts == 1 and rejAborts[1].b == "motion_controller_rejected", "Expected SLIDE_ABORT reason 'motion_controller_rejected'")
 end

 -- =========================================================================
 -- (b) Drow Gust U-Wall: tall jagged Ice Shards, <= 16 persistent FX, full cleanup
 -- =========================================================================
 do
  local cfg = require("winter.second_cfg").drow_ranger
  createdUnits = {}
  spawnedBlocks = {}
  particles.created = {}
  local heroW = makeHero("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), makeVec(1, 0, 0))
  local mW = { h = heroW, on = { 0, 1, 0, 0 }, marks = {} }
  local gust = makeAbility("drow_ranger_wave_of_silence", {
   caster = heroW,
   cursor = makeVec(cfg.wallDistance, 0, 0),
   level = 4,
   specials = { wave_speed = 1200, wave_width = 250, wave_length = 900 },
  })
  D.wall(mW, gust)
  advance(cfg.wallDistance / 1200 + 0.05, 0.03)
  assert(#createdUnits == cfg.segments + 6, "Expected 23 npc_wc_gust_ice segments, got " .. #createdUnits)
  assert(#spawnedBlocks == cfg.segments + 6, "Expected 23 point_simple_obstruction blockers")
  local scales = {}
  local sawNonZeroPitch = false
  local sawYawJitter = false
  for _, mdl in ipairs(createdUnits) do
   assert(mdl.name == "npc_wc_gust_ice")
   scales[string.format("%.2f", mdl.scale)] = true
   assert(mdl.scale >= 1.20 and mdl.scale <= 1.50, "Unexpected shard scale " .. tostring(mdl.scale))
   if math.abs(mdl.angles.p) > 0.1 then sawNonZeroPitch = true end
   if math.abs(mdl.angles.y % 90) > 0.1 and math.abs(90 - (mdl.angles.y % 90)) > 0.1 then sawYawJitter = true end
  end
  local distinctScales = 0
  for _ in pairs(scales) do distinctScales = distinctScales + 1 end
  assert(distinctScales == 3 and sawNonZeroPitch and sawYawJitter, "Ice Shards must vary scale, pitch, and yaw")
  local sawBurst = false
  local persistentBase = 0
  for _, c in ipairs(particles.created) do
   if c.path:find("tusk_ice_shards_ground_burst", 1, true) then
    sawBurst = true
    assert(particles.released[c.id], "Ground burst must be released immediately (one-shot)")
   end
   if c.path:find("tusk_ice_shards_base", 1, true) then
    persistentBase = persistentBase + 1
   end
  end
  local aliveAfterSpawn = activeFxCount()
  assert(sawBurst, "Wall creation must pop tusk_ice_shards_ground_burst.vpcf")
  assert(persistentBase <= 16 and aliveAfterSpawn <= 16, "Persistent Gust wall FX must be <= 16 (down from 69), got " .. aliveAfterSpawn)
  advance(cfg.wallTime + 0.5, 0.05)
  for _, mdl in ipairs(createdUnits) do assert(mdl._removed, "All wall models must be removed on expiry") end
  for _, b in ipairs(spawnedBlocks) do assert(b._removed, "All blockers must be removed on expiry") end
  assert(activeFxCount() == 0, "All wall FX must be destroyed on expiry")
 end

 -- =========================================================================
 -- (c) Lich native orbital Chain Frost (0 npc_wc_ball, HMC orbit, native FX)
 -- =========================================================================
 do
  createdUnits = {}
  projectiles = {}
  particles.created = {}
  unstuckCalls = {}
  wardrobeCalls = {}
  local lich = makeHero("npc_dota_hero_lich", makeVec(0, 0, 0), makeVec(1, 0, 0))
  local nova = lich:AddAbility("lich_frost_nova")
  local shield = lich:AddAbility("lich_frost_shield")
  local gaze = lich:AddAbility("lich_sinister_gaze")
  local cf = makeAbility("lich_chain_frost", {
   caster = lich,
   specials = { jumps = 3, initial_projectile_speed = 900, projectile_speed = 900, damage = 120, bonus_jump_damage = 25 },
  })
  lich._abilities.lich_chain_frost = cf
  lich._abilityList[4] = cf
  lich:AddAbility("a5")
  lich:AddAbility("a6")
  local foe1 = makeHero("npc_dota_creep_badguys_melee", makeVec(300, 0, 0), makeVec(-1, 0, 0), { team = 3, isRealHero = false, winterFoe = true, hp = 1000, maxHp = 1000 })
  local foe2 = makeHero("npc_dota_creep_badguys_melee", makeVec(600, 0, 0), makeVec(-1, 0, 0), { team = 3, isRealHero = false, winterFoe = true, hp = 1000, maxHp = 1000 })
  local orb = setmetatable(makeAbility("wc_orbit", { caster = lich, target = foe1 }), { __index = _G.wc_orbit })
  orb.OnSpellStart = nil
  orb:OnSpellStart()
  assert(#createdUnits == 0 and lich.wcOrbit.orbModel == nil, "wc_orbit must spawn ZERO npc_wc_ball units")
  assert(lich:HasModifier("modifier_wc_lich_orbit") and lich._hmc ~= nil, "wc_orbit must attach modifier_wc_lich_orbit HMC")
  advance(0.06, 0.03, { lich })
  assert(#projectiles == 1 and projectiles[1].EffectName == "particles/units/heroes/hero_lich/lich_chain_frost.vpcf",
   "Flight must launch exactly 1 native Chain Frost TrackingProjectile")
  assert(activeFxCount() == 0, "Flight must NOT stack duplicate particles while TrackingProjectile carries visual")
  -- Advance until Lich arrives and orbits foe1
  advance(0.50, 0.03, { lich })
  assert(lich.wcOrbit.arrived ~= nil and activeFxCount() >= 5, "Native Lich orbital FX must spawn after arrival")
  local sawFrostboundModel, sawFrostboundRing, sawGlow, sawTrail = false, false, false, false
  for _, c in ipairs(particles.created) do
   if c.path:find("lich_chain_frost_frostbound_marker_model", 1, true) then sawFrostboundModel = true end
   if c.path:find("lich_chain_frost_frostbound_marker_ring", 1, true) then sawFrostboundRing = true end
   if c.path:find("lich_ambient_ball_glow", 1, true) then sawGlow = true end
   if c.path:find("lich_chain_frost_trail", 1, true) then sawTrail = true end
  end
  assert(sawFrostboundModel and sawFrostboundRing and sawGlow and sawTrail, "Expected native Frostbound/glow/trail Lich particles")
  local p1 = makeVec(lich.pos.x, lich.pos.y, 0)
  advance(0.24, 0.03, { lich })
  local p2 = makeVec(lich.pos.x, lich.pos.y, 0)
  assert((p2 - p1):Length2D() > 50, "UpdateHorizontalMotion must orbit smoothly around target")
  -- Target dies mid-orbit -> keeps orbiting around lastCenter with targetRing cleared
  foe1._alive = false
  advance(0.06, 0.03, { lich })
  assert(lich.wcOrbit and lich.wcOrbit.target == nil and lich.wcOrbit.targetRing == nil, "Dead target must clear targetRing and await manual jump")
  -- Manual jump to foe2 clears old orbital FX and sends 1 new TrackingProjectile
  local jump = lich:FindAbilityByName("wc_jump")
  setmetatable(jump, { __index = _G.wc_jump })
  jump._target = foe2
  jump:OnSpellStart()
  assert(activeFxCount() == 0, "Jumping must clear orbital FX during projectile flight")
  advance(0.06, 0.03, { lich })
  assert(#projectiles == 2, "Jump must launch exactly 1 new native TrackingProjectile")
  -- Interrupt cleanly removes modifiers, FX, NoDraw, sound, wardrobe, abilities, unstuck
  advance(0.45, 0.03, { lich })
  assert(activeFxCount() >= 5, "Second orbit must spawn native FX on arrival")
  lich._hmc:OnHorizontalMotionInterrupted()
  assert(lich.wcOrbit == nil and not lich:HasModifier("modifier_wc_lich_orbit") and not lich:HasModifier("modifier_wc_orbit"),
   "Interrupt must tear down Lich orbit state and modifiers")
  assert(not lich._noDraw and activeFxCount() == 0, "Interrupt must restore NoDraw and clear FX")
  assert(#unstuckCalls == 0, "Interrupted Lich orbit must skip FindClearSpaceForUnit")
  local stoppedLoop = false
  for _, s in ipairs(lich._soundsStopped) do if s == "Hero_Lich.ChainFrostLoop" then stoppedLoop = true end end
  assert(stoppedLoop, "Interrupt must stop Hero_Lich.ChainFrostLoop")
  advance(0.10, 0.03, { lich })
  assert(activeTimerCount() == 0, "No orphan timers after orbit interrupt")

  -- Normal orbit exit via L.finish MUST settle via FindClearSpaceForUnit
  unstuckCalls = {}
  orb._target = foe2
  foe2._alive = true
  orb:OnSpellStart()
  advance(0.06, 0.03, { lich })
  L.finish(lich)
  assert(#unstuckCalls == 1, "Normal Lich orbit finish must call FindClearSpaceForUnit once, got " .. #unstuckCalls)
 end

 -- =========================================================================
 -- (d) Lich Vital Mana dynamic per-ability cost engine (companions.lua)
 -- =========================================================================
 do
  local R = {
   X = X,
   config = require("winter.more_cfg"),
   game = { phase = "fight", round = 1, lives = {} },
   modules = {},
   spells = {},
   mods = {},
  }
  function R.mod(n) local b = class({}); _G["modifier_wc_" .. n] = b; return b end
  function R.buff(h, u, k, d, a) return u:AddNewModifier(h, a, "modifier_wc_" .. k, { duration = d }) end
  function R.val(a, k, f) local v = a:GetSpecialValueFor(k); return v > 0 and v or f end
  function R.allies() end
  function R.skill(k, b, c) local cl = class({}); cl._cast = c; _G["wc_" .. k] = cl; return cl end
  function R.swap() end
  require("winter.companions")(R)
  local I = R.modules.lich
  assert(I.getBaseManaCost and I.computeAbilityCosts, "companions.lua must export I.getBaseManaCost & I.computeAbilityCosts")

  local lich = makeHero("npc_dota_hero_lich", makeVec(0, 0, 0), makeVec(1, 0, 0), { hp = 1000, maxHp = 1000, pid = 0 })
  local q = makeAbility("lich_frost_nova", { caster = lich, level = 2, manaCost = 0, svMana = 120 })
  local w = makeAbility("lich_frost_shield", { caster = lich, level = 1, manaCost = 0, kvMana = "100 110 120 130" })
  local e = makeAbility("lich_sinister_gaze", { caster = lich, level = 3, manaCost = 0 }) -- exercises fallback table
  local r = makeAbility("lich_chain_frost", { caster = lich, level = 1, manaCost = 0, kvMana = "180 300 420" })
  local jump = makeAbility("wc_jump", { caster = lich, level = 1, manaCost = 999 })
  local unlearned = makeAbility("lich_innate", { caster = lich, level = 0, manaCost = 50 })
  lich._abilityList = { q, w, e, r, jump, unlearned }
  local dagon = makeAbility("item_dagon", { caster = lich, isItem = true, level = 1, manaCost = 0, kvMana = "120" })
  local branch = makeAbility("item_branches", { caster = lich, isItem = true, level = 1, manaCost = 0 })
  lich._items = { dagon, branch }

  assert(I.getBaseManaCost(q) == 120, "Must read AbilityManaCost via GetLevelSpecialValueFor when GetManaCost==0")
  assert(I.getBaseManaCost(w) == 100, "Must parse KV AbilityManaCost string when GetManaCost==0")
  assert(I.getBaseManaCost(e) == 70, "Must fall back to Lich base mana table for level 3 sinister gaze")
  assert(I.getBaseManaCost(jump) == 0, "wc_jump must always return 0 base mana cost")

  local costs1000 = I.computeAbilityCosts(lich, 0)
  assert(#costs1000 == 6, "Expected 5 learned abilities + 1 costing item (zero-mana branch & unlearned excluded), got " .. #costs1000)
  assert(costs1000[1].cost == 150 and costs1000[1].isItem == 0 and costs1000[1].free == 0)
  assert(costs1000[4].cost == 150 and costs1000[4].name == "lich_chain_frost")
  assert(costs1000[5].name == "wc_jump" and costs1000[5].cost == 0)
  assert(costs1000[6].name == "item_dagon" and costs1000[6].isItem == 1 and costs1000[6].cost == 120)

  -- Dynamic HP scaling at 50 HP (items cap at hp - 1 = 49!)
  lich:SetHealth(50)
  local costs50 = I.computeAbilityCosts(lich, 0)
  assert(costs50[1].cost == 8, "At 50 HP, 15% ceil cost = 50 - floor(42.5) = 8, got " .. tostring(costs50[1].cost))
  assert(costs50[6].cost == 49, "At 50 HP, 120-mana item must clamp to hp - 1 = 49, got " .. tostring(costs50[6].cost))

  -- Second Wind free flag sets cost = 0, free = 1 on active spells ONLY (items stay charged per gifts.lua:102)
  secondWindReady = true
  local costsFree = I.computeAbilityCosts(lich, 0)
  assert(costsFree[1].cost == 0 and costsFree[1].free == 1, "Second Wind must zero spell cost and set free=1")
  assert(costsFree[6].cost == 49 and costsFree[6].free == 0, "Second Wind must NOT mark items free (clamped to hp-1=49 at 50 HP)")

  -- M5 regression: hidden swapped abilities, wc_exit, and passives must NEVER leak into computeAbilityCosts
  local hiddenNova = makeAbility("lich_frost_nova", { caster = lich, level = 2, hidden = true, svMana = 120 })
  local exitAb = makeAbility("wc_exit", { caster = lich, level = 1 })
  local passiveAb = makeAbility("lich_death_coil_passive", { caster = lich, level = 1, manaCost = 50, behavior = DOTA_ABILITY_BEHAVIOR_PASSIVE })
  local savedList = lich._abilityList
  lich._abilityList = { hiddenNova, exitAb, passiveAb, w, jump, unlearned }
  local filteredCosts = I.computeAbilityCosts(lich, 0)
  for _, entry in ipairs(filteredCosts) do
   assert(entry.name ~= "lich_frost_nova" and entry.name ~= "wc_exit" and entry.name ~= "lich_death_coil_passive",
    "Hidden, wc_exit, and passive abilities must be excluded from computeAbilityCosts, leaked: " .. tostring(entry.name))
  end
  assert(#filteredCosts == 3, "Expected only w, wc_jump, and dagon after filtering hidden/wc_exit/passive, got " .. #filteredCosts)
  lich._abilityList = savedList

  -- M5 regression: I.cast with Second Wind ready deducts 0 HP, starts 60s cooldown via Commons.spent, refreshes HUD;
  -- next cast deducts normal 15% HP (items never consume Second Wind).
  lich:SetHealth(1000)
  hudSyncCalls = {}
  swSpentCalls = {}
  local ml = { h = lich, on = { 1, 1, 1, 1 } }
  secondWindReady = true
  I.cast(ml, { unit = lich, ability = dagon }, lich, ml.on)
  assert(lich:GetHealth() == 880, "Item cast while Second Wind ready must still deduct item HP (1000 -> 880)")
  assert(#swSpentCalls == 0 and secondWindReady == true, "Item cast must NOT consume Second Wind")
  I.cast(ml, { unit = lich, ability = q }, lich, ml.on)
  assert(lich:GetHealth() == 880, "Spell cast with Second Wind ready must deduct 0 HP, got " .. tostring(lich:GetHealth()))
  assert(#swSpentCalls == 1 and swSpentCalls[1].pid == 0 and swSpentCalls[1].cost == 120,
   "Second Wind free cast must call Commons.spent(0, 120, now)")
  assert(commonGiftsState[0] and commonGiftsState[0].nextFree == now + 60, "Commons.spent must start 60s cooldown")
  assert(#hudSyncCalls == 2 and hudSyncCalls[2] == 0, "Free Second Wind cast must refresh HUD immediately")
  I.cast(ml, { unit = lich, ability = q }, lich, ml.on)
  assert(lich:GetHealth() == 748, "Next spell cast after Second Wind consumed must deduct 15% HP (880 -> 748), got " .. tostring(lich:GetHealth()))
  secondWindReady = false

  -- I.cast MUST deduct HP even when GetManaCost() returns 0 under 100% reduction!
  lich:SetHealth(1000)
  hudSyncCalls = {}
  I.cast(ml, { unit = lich, ability = q }, lich, ml.on)
  assert(lich:GetHealth() == 850, "I.cast must deduct 15% HP (1000 -> 850) even when GetManaCost==0, got " .. tostring(lich:GetHealth()))
  assert(#hudSyncCalls == 1 and hudSyncCalls[1] == 0, "I.cast must call UISync.syncPlayerHud immediately")
  I.cast(ml, { unit = lich, ability = dagon }, lich, ml.on)
  assert(lich:GetHealth() == 730, "I.cast on costing item must deduct min(120, hp-1) -> 730, got " .. tostring(lich:GetHealth()))
  I.cast(ml, { unit = lich, ability = jump }, lich, ml.on)
  assert(lich:GetHealth() == 730, "I.cast on wc_jump must deduct 0 HP")
  local foe = makeHero("npc_foe", makeVec(100, 0, 0), makeVec(-1, 0, 0), { team = 3, isRealHero = false, winterFoe = true })
  hudSyncCalls = {}
  I.hurt(ml, { attacker = lich, unit = foe, inflictor = q, damage = 200 }, lich, ml.on)
  assert(#hudSyncCalls == 1 and hudSyncCalls[1] == 0, "I.hurt must call UISync.syncPlayerHud immediately after spell leech")
 end

 print("[WC] check_pkg5_drow_lich passed")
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
