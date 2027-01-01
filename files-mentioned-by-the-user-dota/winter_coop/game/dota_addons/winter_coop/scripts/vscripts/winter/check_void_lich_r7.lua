-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Faceless Void & Lich R7 fixes (§17.3.10, §17.3.13).
-- Exposes: return { run = function() ... end }
-- Strictly restores all _G and package.loaded state on exit.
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
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function runSuite()
 local now = 50.0
 local nextEntIdx = 1
 local nextFxId = 1
 local nextUnique = 1
 local activeFx = {}
 local doubleCutFx = {}
 local precachedUnits = {}
 local createdUnits = {}
 local removedUnits = {}
 local timers = {}
 local damageLog = {}
 local logs = {}
 local swapCalls = {}
 local allUnits = {}
 local projectiles = {}
 local feedbackEvents = {}

 local function countActiveFx()
  local c = 0
  for _ in pairs(activeFx) do c = c + 1 end
  return c
 end

 local function countActiveTimers()
  local c = 0
  for _, t in pairs(timers) do if t.active then c = c + 1 end end
  return c
 end

 local function stepTimers(targetNow)
  while true do
   local earliest = nil
   for _, t in pairs(timers) do
    if t.active and t.nextAt <= targetNow then
     if not earliest or t.nextAt < earliest.nextAt then earliest = t end
    end
   end
   if not earliest then break end
   now = earliest.nextAt
   local ok, nxt = pcall(earliest.fn)
   if not ok then error(nxt) end
   if nxt then
    earliest.nextAt = now + nxt
   else
    earliest.active = false
    if earliest.finish then earliest.finish() end
   end
  end
  now = targetNow
 end

 local function makeMod(name, parent, caster, ability, duration)
  local mod = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _duration = duration or -1,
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
  function mod:GetRemainingTime() return self._duration end
  function mod:IsDebuff() return false end
  function mod:Destroy()
   if self._null then return end
   self._null = true
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
   if self.OnDestroy then self:OnDestroy() end
  end
  if mod.OnCreated then mod:OnCreated() end
  return mod
 end

 local function makeAbility(name, opts)
  opts = opts or {}
  local ab = {
   _name = name,
   _level = opts.level or 1,
   _manaCost = opts.manaCost or 0,
   _hidden = opts.hidden or false,
   _activated = (opts.activated ~= false),
   _caster = opts.caster,
   _cursorTarget = opts.cursorTarget,
   _cursorPos = opts.cursorPos or makeVec(0, 0, 0),
   _specials = opts.specials or {},
   _isItem = opts.isItem or false,
   _null = false,
   _cdEnded = 0,
   _onSpellStartCalls = 0,
  }
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetManaCost() return self._manaCost end
  function ab:GetCooldown() return opts.cd or 0 end
  function ab:GetCooldownTimeRemaining() return opts.cdLeft or 0 end
  function ab:EndCooldown() self._cdEnded = self._cdEnded + 1 end
  function ab:StartCooldown() end
  function ab:GetCastRange() return opts.castRange or 900 end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(v) self._hidden = v end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(v) self._activated = v end
  function ab:IsItem() return self._isItem end
  function ab:OnSpellStart() self._onSpellStartCalls = self._onSpellStartCalls + 1 end
  return ab
 end

 local function makeUnit(name, pos, opts)
  opts = opts or {}
  local idx = nextEntIdx
  nextEntIdx = nextEntIdx + 1
  local u = {
   _idx = idx,
   _name = name,
   _pos = pos or makeVec(0, 0, 0),
   _team = opts.team or 2,
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or 1000,
   _baseMaxHp = opts.maxHp or 1000,
   _bonusMaxHp = 0,
   _mana = opts.mana or 500,
   _maxMana = opts.maxMana or 500,
   _baseMaxMana = opts.maxMana or 500,
   _bonusMaxMana = 0,
   _alive = (opts.alive ~= false),
   _null = false,
   _isHero = (opts.isHero ~= false),
   _isIllusion = opts.isIllusion or false,
   _hasScepter = opts.scepter or false,
   _playerId = opts.playerId or 0,
   _mods = {},
   _abilities = {},
   _abilityList = {},
   _heals = {},
   _manaGained = {},
   _noDraw = false,
   winterFoe = opts.winterFoe or false,
   boss = opts.boss or false,
   captain = opts.captain or false,
  }
  allUnits[#allUnits + 1] = u
  function u:entindex() return self._idx end
  function u:GetUnitName() return self._name end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = p end
  function u:SetAngles() end
  function u:SetModelScale() end
  function u:SetRenderColor() end
  function u:SetIdleAcquire() end
  function u:SetAcquisitionRange() end
  function u:FaceTowards() end
  function u:StartGesture() end
  function u:PerformAttack() end
  function u:AddNoDraw() self._noDraw = true end
  function u:RemoveNoDraw() self._noDraw = false end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._playerId end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth()
   local modBonus = 0
   for _, m in pairs(self._mods) do
    if m and not m:IsNull() and m.GetModifierHealthBonus then
     modBonus = modBonus + (tonumber(m:GetModifierHealthBonus()) or 0)
    end
   end
   return math.max(1, (self._baseMaxHp or self._maxHp) + (self._bonusMaxHp or 0) + modBonus)
  end
  function u:CalculateStatBonus()
   self._maxHp = self:GetMaxHealth()
   self._maxMana = self:GetMaxMana()
   if self._hp > self._maxHp then self._hp = self._maxHp end
   if self._mana > self._maxMana then self._mana = self._maxMana end
  end
  function u:SetHealth(v)
   local mx = self:GetMaxHealth()
   self._hp = math.max(0, math.min(mx, v))
   if self._hp <= 0 then self._alive = false end
  end
  function u:Heal(amt)
   self._heals[#self._heals + 1] = amt
   local mx = self:GetMaxHealth()
   self._hp = math.min(mx, self._hp + amt)
  end
  function u:GetMana() return self._mana end
  function u:GetMaxMana()
   return math.max(1, (self._baseMaxMana or self._maxMana) + (self._bonusMaxMana or 0))
  end
  function u:SetMana(v)
   local mx = self:GetMaxMana()
   self._mana = math.max(0, math.min(mx, v))
  end
  function u:GiveMana(amt)
   self._manaGained[#self._manaGained + 1] = amt
   local mx = self:GetMaxMana()
   self._mana = math.min(mx, self._mana + amt)
   local bm = self._mods["modifier_wc_blue"]
   if bm and bm.OnManaGained then bm:OnManaGained({ unit = self, gain = amt }) end
  end
  function u:RespawnHero()
   self._alive = true
   local mxHp = self:GetMaxHealth()
   local mxMp = self:GetMaxMana()
   self._hp = mxHp
   self._mana = mxMp
   local bm = self._mods["modifier_wc_blue"]
   if bm and bm.OnRespawn then bm:OnRespawn({ unit = self }) end
  end
  function u:HasScepter() return self._hasScepter end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsNull() return self._null end
  function u:IsRealHero() return self._isHero end
  function u:IsIllusion() return self._isIllusion end
  function u:IsMagicImmune() return false end
  function u:PassivesDisabled() return false end
  function u:Script_GetAttackRange() return 150 end
  function u:GetSecondsPerAttack() return 1.0 end
  function u:GetAverageTrueAttackDamage() return 100 end
  function u:EmitSound() end
  function u:StopSound() end
  function u:HasModifier(n) return self._mods[n] ~= nil end
  function u:FindModifierByName(n) return self._mods[n] end
  function u:FindAllModifiers()
   local out = {}
   for _, m in pairs(self._mods) do out[#out + 1] = m end
   return out
  end
  function u:AddNewModifier(caster, ability, n, kv)
   local mod = makeMod(n, self, caster, ability, kv and kv.duration or -1)
   self._mods[n] = mod
   return mod
  end
  function u:RemoveModifierByName(n)
   local mod = self._mods[n]
   if mod then mod:Destroy() end
  end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:AddAbility(n)
   local ab = makeAbility(n, { caster = self })
   self._abilities[n] = ab
   self._abilityList[#self._abilityList + 1] = ab
   return ab
  end
  function u:GetAbilityByIndex(i) return self._abilityList[i + 1] end
  function u:SwapAbilities(a, b, showA, showB)
   if self._abilities[a] then self._abilities[a]:SetHidden(not showA) end
   if self._abilities[b] then self._abilities[b]:SetHidden(not showB) end
  end
  function u:RemoveSelf()
   self._null = true
   self._alive = false
   removedUnits[#removedUnits + 1] = self
  end
  return u
 end

 -- Install isolated mock Source 2 globals
 _G.class = function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end
 _G.Vector = makeVec
 _G.VectorToAngles = function() return { x = 0, y = 0, z = 0 } end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.RollPercentage = function() return false end
 _G.DoUniqueString = function(prefix)
  nextUnique = nextUnique + 1
  return (prefix or "u") .. "_" .. tostring(nextUnique)
 end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 0) end
 _G.FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(p) end
 _G.GridNav = {
  IsTraversable = function() return true end,
  IsBlocked = function() return false end,
 }
 _G.PrecacheUnitByNameSync = function(name, ctx)
  precachedUnits[#precachedUnits + 1] = { name = name, ctx = ctx }
 end
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  local u = makeUnit(name, pos, { team = team or 2, isHero = false })
  createdUnits[#createdUnits + 1] = u
  return u
 end
 _G.CreateIllusions = function(owner, unit, kv, count)
  local out = {}
  for i = 1, (count or 1) do
   local ill = makeUnit(unit:GetUnitName(), unit:GetAbsOrigin(), {
    team = owner:GetTeamNumber(),
    isHero = true,
    isIllusion = true,
   })
   ill._duration = kv and kv.duration or -1
   createdUnits[#createdUnits + 1] = ill
   out[#out + 1] = ill
  end
  return out
 end
 _G.UTIL_Remove = function(u)
  if u and u.RemoveSelf then u:RemoveSelf() end
 end
 _G.EmitSoundOnLocationWithCaster = function() end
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
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   local id = nextFxId
   nextFxId = nextFxId + 1
   activeFx[id] = path
   return id
  end,
  SetParticleControl = function() end,
  SetParticleControlForward = function() end,
  DestroyParticle = function(_, id)
   if activeFx[id] == nil then
    doubleCutFx[#doubleCutFx + 1] = id
   end
   activeFx[id] = nil
  end,
  ReleaseParticleIndex = function() end,
 }
 _G.ProjectileManager = {
  CreateTrackingProjectile = function(_, opts)
   projectiles[#projectiles + 1] = opts
  end,
 }
 _G.LinkLuaModifier = function(_, file)
  if file == "winter/modifier_wc_blue" then
   local modPath = file:gsub("/", ".")
   package.loaded[modPath] = nil
   require(modPath)
  end
 end
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 = 1
 _G.CustomGameEventManager = {
  Send_ServerToPlayer = function(_, player, ev, payload)
   feedbackEvents[#feedbackEvents + 1] = { player = player, event = ev, payload = payload }
  end,
 }
 _G.PlayerResource = {
  GetPlayer = function(_, pid) return { pid = pid } end,
 }
 _G.ApplyDamage = function(tbl)
  local dmg = tonumber(tbl.damage) or 0
  damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, damage = dmg }
  if tbl.victim and tbl.victim:IsAlive() then
   tbl.victim:SetHealth(tbl.victim:GetHealth() - dmg)
  end
  return dmg
 end
 _G.FindUnitsInRadius = function(team, pos, _, radius, targetTeam)
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() then
    local teamOk = (targetTeam == 3) or (targetTeam == 2 and u:GetTeamNumber() ~= team) or (targetTeam == 1 and u:GetTeamNumber() == team)
    if teamOk and (u:GetAbsOrigin() - pos):Length2D() <= radius then
     out[#out + 1] = u
    end
   end
  end
  return out
 end

 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_BASIC = 2
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 128
 _G.FIND_CLOSEST = 0
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.ACT_DOTA_ATTACK = 1503
 _G.DOTA_ModifyGold_Unspecified = 0
 _G.MODIFIER_PROPERTY_AVOID_DAMAGE = 1
 _G.MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE = 2
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 3
 _G.MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 4
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 5
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 6
 _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 7
 _G.MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING = 8
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 9
 _G.MODIFIER_PROPERTY_DISABLE_HEALING = 10
 _G.MODIFIER_PROPERTY_MODEL_CHANGE = 11
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 12
 _G.MODIFIER_PROPERTY_HEALTH_BONUS = 23
 _G.MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL = 24
 _G.MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE = 25
 _G.MODIFIER_EVENT_ON_SPENT_MANA = 26
 _G.MODIFIER_EVENT_ON_ABILITY_EXECUTED = 27
 _G.MODIFIER_EVENT_ON_RESPAWN = 28
 _G.ABILITY_TYPE_BASIC = 0
_G.ABILITY_TYPE_ULTIMATE = 1
_G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 13
 _G.MODIFIER_STATE_NOT_ON_MINIMAP = 14
 _G.MODIFIER_STATE_ATTACK_IMMUNE = 15
 _G.MODIFIER_STATE_INVULNERABLE = 16
 _G.MODIFIER_STATE_UNSELECTABLE = 17
 _G.MODIFIER_STATE_COMMAND_RESTRICTED = 18
 _G.MODIFIER_STATE_ROOTED = 19
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 20
 _G.MODIFIER_STATE_MUTED = 21
 _G.MODIFIER_STATE_DISARMED = 22

 -- Stub shared helpers used by faceless_void, companions, and second_lich
 package.loaded["winter.wardrobe"] = { hide = function() end }
 package.loaded["winter.ai.pudge_junior_ai"] = { cfg = { evalInterval = 0.2 } }
 package.loaded["winter.run"] = { config = { reward = 200 }, hearts = function() return 3 end }
 package.loaded["winter.trace"] = {
  log = function() end,
  event = function() end,
  particleCreate = function() end,
  particlePop = function() end,
  particleDestroy = function() end,
  entityCreate = function() end,
  entityRemove = function() end,
 }

 local X
 X = {
  epoch = 1,
  models = {},
  fx = {
   walk7 = "particles/units/heroes/hero_faceless_void/faceless_void_time_walk.vpcf",
   zone7 = "particles/units/heroes/hero_faceless_void/faceless_void_chronocube.vpcf",
   snowroll = "particles/units/heroes/hero_tusk/tusk_snowball.vpcf",
   snowend = "particles/units/heroes/hero_tusk/tusk_snowball_destroy.vpcf",
   nova = "particles/units/heroes/hero_lich/lich_frost_nova.vpcf",
   orb = "particles/units/heroes/hero_lich/lich_chain_frost.vpcf",
   orbHit = "particles/units/heroes/hero_lich/lich_chain_frost_explode.vpcf",
   iceCore = "particles/units/heroes/hero_lich/lich_chain_frost_c.vpcf",
   iceRing = "particles/units/heroes/hero_lich/lich_chain_frost_rings.vpcf",
  },
  log = function(tag, a, b, c) logs[#logs + 1] = { tag = tag, a = a, b = b, c = c } end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  particle = function(key) return ParticleManager:CreateParticle(X.fx[key] or key) end,
  pop = function(key)
   local id = ParticleManager:CreateParticle(X.fx[key] or key)
   ParticleManager:DestroyParticle(id, false)
  end,
  cut = function(id) if id then ParticleManager:DestroyParticle(id, false) end end,
  remove = function(u) if X.valid(u) then UTIL_Remove(u) end end,
  safe = function(_, _, q) return q end,
  lock = function(h, a, u, d) return u:AddNewModifier(h, a, "modifier_wc_flight", { duration = d }) end,
  release = function(u, m) if m and not m:IsNull() then m:Destroy() end end,
  timer = function(h, delay, f, finish)
   local name = DoUniqueString("wc_pack")
   timers[name] = { name = name, fn = f, finish = finish, h = h, nextAt = now + (delay or 0), active = true }
  end,
  all = function(h, p, r, both)
   return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r, both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY)
  end,
  hurt = function(h, a, u, n) return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n }) end,
  area = function(h, a, p, r, n, stun)
   for _, u in ipairs(X.all(h, p, r)) do
    if u.winterFoe and not u:IsMagicImmune() then
     if stun then u:AddNewModifier(h, a, "modifier_stunned", { duration = stun }) end
     X.hurt(h, a, u, n)
    end
   end
  end,
  ring = function() end,
 }
 package.loaded["winter.pack_common"] = X

 local spells = {}
 local R = {
  X = X,
  config = require("winter.more_cfg"),
  game = { phase = "fight", round = 1, lives = {} },
  modules = {},
  spells = {},
  mods = {},
 }
 function R.mod(name)
  local k = "modifier_wc_" .. name
  local b = class({})
  _G[k] = b
  R.mods[k] = b
  return b
 end
 function R.buff(h, u, key, d, a)
  return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d })
 end
 function R.val(a, k, f)
  local n = a:GetSpecialValueFor(k)
  return n > 0 and n or f
 end
 function R.allies(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r, true)) do
   if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber() == h:GetTeamNumber() then fn(u) end
  end
 end
 function R.skill(key, base, cast)
  local cl = class({})
  cl._cast = cast
  _G["wc_" .. key] = cl
  spells[key] = cl
  R.spells[key] = base
  return cl
 end
 function R.swap(m, key, on)
  swapCalls[#swapCalls + 1] = { key = key, on = on }
  local ab = m.h:FindAbilityByName("wc_" .. key)
  if on and not ab then ab = m.h:AddAbility("wc_" .. key) end
  if ab then ab:SetHidden(not on) end
  return ab
 end

 -- Force fresh loads of the modules under test
 package.loaded["winter.faceless_void"] = nil
 package.loaded["winter.companions"] = nil
 package.loaded["winter.second_lich"] = nil
 require("winter.faceless_void")(R)
 require("winter.companions")(R)
 local secondLich = require("winter.second_lich")

 local V = R.modules.faceless_void
 local I = R.modules.lich
 assert(V and V.precache and V.cleanup and V.sync and V.tick and V.cast, "Faceless Void hooks missing")
 assert(I and I.sync and I.cleanup and I.tick and I.hurt and I.status, "Lich hooks missing")

 -- =========================================================================
 -- (a) Faceless Void R7 tests
 -- =========================================================================
 do
  -- 1. V.precache(ctx) precaches npc_dota_hero_monkey_king
  local fakeCtx = { tag = "test_ctx" }
  V.precache(fakeCtx)
  assert(#precachedUnits == 1 and precachedUnits[1].name == "npc_dota_hero_monkey_king" and precachedUnits[1].ctx == fakeCtx,
   "V.precache must call PrecacheUnitByNameSync('npc_dota_hero_monkey_king', ctx)")

  -- 2. Cancelled G2 (on[2] = 1) is safely a no-op
  local hv = makeUnit("npc_dota_hero_faceless_void", makeVec(0, 0, 0), { team = 2 })
  local tw = makeAbility("faceless_void_time_walk", { caster = hv, cursorPos = makeVec(300, 0, 0) })
  local twRev = makeAbility("faceless_void_time_walk_reverse", { caster = hv })
  local pulse = makeAbility("wc_pulse", { caster = hv })
  hv._abilities.faceless_void_time_walk = tw
  hv._abilities.faceless_void_time_walk_reverse = twRev
  hv._abilities.wc_pulse = pulse
  local mv = { h = hv, on = { 0, 1, 0, 0 } }

  swapCalls = {}
  R.spells.pulse = "legacy_pulse_base"
  V.sync(mv, nil, hv, mv.on)
  R.spells.pulse = nil
  local sawPulseOff, sawZoneOff = false, false
  for _, sc in ipairs(swapCalls) do
   if sc.key == "pulse" then
    assert(sc.on == false, "Legacy pulse slot must never be enabled when on[2]==1")
    sawPulseOff = true
   end
   if sc.key == "zone" and sc.on == false then sawZoneOff = true end
  end
  assert(sawPulseOff and sawZoneOff, "V.sync with on[2]==1 must keep pulse/zone disabled")
  assert(hv:HasModifier("modifier_wc_backtrack"), "V.sync must keep backtrack passive on Void")

  V.tick(mv, nil, hv, mv.on)
  V.cast(mv, { unit = hv, ability = pulse }, hv, mv.on)
  V.cast(mv, { unit = hv, ability = tw }, hv, mv.on)
  assert(#(mv.past or {}) == 0 and countActiveFx() == 0 and countActiveTimers() == 0,
   "Cancelled G2 (on[2]==1) must spawn 0 copies, 0 FX, and 0 timers")

  -- 3. Active G1 copy + Time Walk + Reverse Time Walk + active G3 Time Zone + V.cleanup(m)
  mv.on = { 1, 0, 1, 0 }
  V.sync(mv, nil, hv, mv.on)
  V.tick(mv, nil, hv, mv.on) -- sets m.nextPast = now + C.interval
  now = now + R.config.void.interval + 0.01
  V.tick(mv, nil, hv, mv.on) -- spawns 1 MK-style Void copy
  assert(#mv.past == 1, "G1 tick must spawn 1 copy")
  local copy = mv.past[1]
  copy:SetAbsOrigin(makeVec(50, 0, 0))
  assert(copy:HasModifier("modifier_monkey_king_fur_army_soldier_in_position"), "Copy must use Monkey King soldier modifier")

  -- Cast Time Walk (starts walk FX + timer) and Reverse Time Walk (returns existing copy without spawning new one)
  V.cast(mv, { unit = hv, ability = tw }, hv, mv.on)
  assert(countActiveFx() == 1, "Time Walk must track active walk7 FX on copy")
  local revStartCount = #mv.past
  V.cast(mv, { unit = hv, ability = twRev }, hv, mv.on)
  assert(#mv.past == revStartCount and (copy:GetAbsOrigin() - makeVec(50, 0, 0)):Length2D() < 1,
   "Reverse Time Walk must return existing copy to wcPreWalkPos without spawning new ones")

  -- Cast Time Zone (G3) -> lengthened duration (>= 8.0s), creates zone7 FX + ledger modifier on Void
  spells.zone._cast(mv, nil, nil, hv, nil, makeVec(0, 0, 0))
  assert(countActiveFx() == 2, "Active walk7 + zone7 must give 2 active FX before cleanup")
  stepTimers(now + 0.01)
  assert(hv:HasModifier("modifier_wc_ledger"), "Time Zone must attach modifier_wc_ledger to ally inside zone")

  do
   local src=makeUnit("enemy",makeVec(0,0,0),{team=3})
   local dead=makeUnit("other",makeVec(0,0,0),{team=3})
   local function effect(caster,name,left)
    local b=hv:AddNewModifier(caster,nil,name,{duration=left})
    function b:IsDebuff() return true end
    function b:GetDuration() return 5 end
    b:SetStackCount(3)
    return b
   end
   local z=hv._mods.modifier_wc_ledger
   hv:SetHealth(900)
   local hit={attacker=src,damage=120,record=55}
   assert(z:GetModifierIncomingDamageConstant(hit)==-120)
   z:GetModifierIncomingDamageConstant(hit)
   z:GetModifierIncomingDamageConstant({attacker=dead,damage=600})
   assert(hv:GetHealth()==900 and z.debt==720)
   hv:Heal(200)
   local stun=effect(src,"modifier_stunned",4.99)
   z:OnModifierAdded({added_buff=stun})
   z:OnModifierAdded({added_buff=stun})
   z:OnModifierAdded({added_buff=effect(dead,"modifier_silence",4)})
   dead._alive=false
   z:OnDeath({unit=dead})
   dead._alive=true
   assert(z.debt==120 and #z.pending==1 and not hv:HasModifier("modifier_stunned"))
   local home=hv:GetAbsOrigin()
   hv:SetAbsOrigin(makeVec(8000,0,0))
   stepTimers(now+0.05)
   assert(hv:GetHealth()==880 and not hv:HasModifier("modifier_silence"))
   local restored=hv._mods.modifier_stunned
   assert(restored:GetRemainingTime()==5 and restored:GetStackCount()==3)
   z:OnDestroy()
   assert(hv:GetHealth()==880)
   restored._duration=1.75
   function restored:IsDebuff() return true end
   function restored:GetDuration() return 5 end
   hv:SetAbsOrigin(home)
   stepTimers(now+0.05)
   local again=hv._mods.modifier_wc_ledger
   assert(again and again~=z and #again.pending==1 and again.pending[1].life==1.75)
   assert(again.debt==0 and not hv:HasModifier("modifier_stunned"))
  end

  -- Verify toggling G1 off in V.tick clears copies without killing active Time Zone
  V.tick(mv, nil, hv, { 0, 0, 1, 0 })
  assert(#mv.past == 0 and copy:IsNull(), "Toggling G1 off must remove active Void copies")
  assert(countActiveFx() == 1 and hv:HasModifier("modifier_wc_ledger"), "Toggling G1 off must NOT destroy active G3 Time Zone")

  do
   local other={zones={},past={},h=hv}
   local shared=hv._mods.modifier_wc_ledger
   spells.zone._cast(other,nil,nil,hv,nil,makeVec(0,0,0))
   stepTimers(now+0.05)
   assert(hv._mods.modifier_wc_ledger==shared)
   shared:GetModifierIncomingDamageConstant({attacker=hv,damage=20})
   V.cleanup(other)
   assert(hv._mods.modifier_wc_ledger==shared and hv:GetHealth()==880)
  end

  -- Re-spawn a copy and cast another Time Walk, then run full V.cleanup(mv)
  mv.on = { 1, 0, 1, 0 }
  V.tick(mv, nil, hv, mv.on)
  now = now + R.config.void.interval + 0.01
  V.tick(mv, nil, hv, mv.on)
  assert(#mv.past == 1)
  local copy2 = mv.past[1]
  V.cast(mv, { unit = hv, ability = tw }, hv, mv.on)
  assert(countActiveFx() == 2)

  V.cleanup(mv)
  assert(#mv.past == 0 and copy2:IsNull(), "V.cleanup must remove all active copies")
  assert(countActiveFx() == 0, "V.cleanup must immediately cut ALL active walk/zone FX (0 leaks)")
  assert(hv:GetHealth()==860 and hv._mods.modifier_stunned:GetRemainingTime()==1.75,"Last zone closure settles once with frozen remainder")
  assert(not hv:HasModifier("modifier_wc_ledger"), "V.cleanup must destroy active Time Zone ledger modifiers")
  assert(not hv:HasModifier("modifier_wc_backtrack"), "V.cleanup must remove backtrack on hero switch/match end")
  assert(mv.nextPast == nil, "V.cleanup must reset transient nextPast state")
  stepTimers(now + 12.0)
  assert(countActiveTimers() == 0 and countActiveFx() == 0 and #doubleCutFx == 0,
   "After V.cleanup and timer drain: 0 timers, 0 FX, 0 double-destroys")

  -- 4. Scepter Time Walk copy landing clamps to ArenaCfg.courtLimit() and triggers 25% Time Lock bash (no stun on bosses, bonus dmg on both!)
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  hv._hasScepter = true
  local tl = makeAbility("faceless_void_time_lock", { caster = hv, level = 1, specials = { bonus_damage = 30, duration = 0.5 } })
  hv._abilities.faceless_void_time_lock = tl
  tw._cursorPos = makeVec(5000, 0, 0) -- outside arena -> clamps to lim
  tw._specials.radius = 325
  local regFoe = makeUnit("npc_wc_creep", makeVec(lim - 50, 0, 0), { team = 3, isHero = false, winterFoe = true, hp = 500, maxHp = 500 })
  local bossFoe = makeUnit("npc_wc_boss", makeVec(lim - 80, 0, 0), { team = 3, isHero = false, winterFoe = true, boss = true, hp = 2000, maxHp = 2000 })
  damageLog = {}
  mv.on = { 1, 0, 0, 0 }
  V.tick(mv, nil, hv, mv.on)
  now = now + R.config.void.interval + 0.01
  V.tick(mv, nil, hv, mv.on)
  local copyScep = mv.past[1]
  assert(copyScep ~= nil, "Scepter landing test must spawn a Void copy")
  V.cast(mv, { unit = hv, ability = tw }, hv, mv.on)
  stepTimers(now + 0.5)
  assert(copyScep:GetAbsOrigin().x <= lim + 1e-3, "Copy Time Walk landing must clamp inside ArenaCfg.courtLimit(), got " .. tostring(copyScep:GetAbsOrigin().x))
  assert(regFoe:HasModifier("modifier_stunned"), "Scepter copy landing must stun regular enemy via Time Lock")
  assert(not bossFoe:HasModifier("modifier_stunned"), "Scepter copy landing must respect BossImmunity (no stun on boss)")
  local expectedDmg = (100 + 30) * R.config.void.landing
  local hitReg, hitBoss = false, false
  for _, d in ipairs(damageLog) do
   if d.victim == regFoe and math.abs(d.damage - expectedDmg) < 0.01 then hitReg = true end
   if d.victim == bossFoe and math.abs(d.damage - expectedDmg) < 0.01 then hitBoss = true end
  end
  assert(hitReg and hitBoss, "Scepter copy landing must deal 25% Time Lock bonus damage to both regular enemy and boss")
  V.cleanup(mv)
 end

 -- =========================================================================
 -- (b) Lich R7 + Reverse-Huskar Vital Mana (Items 3, 4, 5) tests
 -- =========================================================================
 do
  local hl = makeUnit("npc_dota_hero_lich", makeVec(0, 0, 0), { team = 2, hp = 1000, maxHp = 1000, mana = 1000, maxMana = 1000 })
  local ml = { h = hl, on = { 1, 1, 1, 1 } }
  local nova = makeAbility("lich_frost_nova", { caster = hl, manaCost = 100, specials = { aoe_damage = 120 } })
  local itemAb = makeAbility("item_dagon", { caster = hl, isItem = true, manaCost = 120 })
  local passiveAb = makeAbility("lich_innate", { caster = hl, manaCost = 50 })
  passiveAb.GetBehaviorInt = function() return DOTA_ABILITY_BEHAVIOR_PASSIVE end
  local exitAb = makeAbility("wc_exit", { caster = hl })
  local jumpAb = makeAbility("wc_jump", { caster = hl })
  hl._abilities.lich_frost_nova = nova

  -- 1. I.sync immediately attaches modifier_wc_blue (Reverse-Huskar, NO MANACOST_PERCENTAGE_STACKING, unconditional DISABLE_HEALING=1)
  I.sync(ml, nil, hl, ml.on)
  local blue = hl:FindModifierByName("modifier_wc_blue")
  assert(blue ~= nil, "I.sync with on[4]==1 must attach modifier_wc_blue immediately")
  assert(blue.GetModifierPercentageManacostStacking == nil, "modifier_wc_blue must NOT declare MANACOST_PERCENTAGE_STACKING (def_mana_tax collision)")
  local declared = blue:DeclareFunctions()
  local sawOverride, sawOverrideVal, sawHpBonus, sawDisableHeal, sawManacostStack = false, false, false, false, false
  for _, fnEnum in ipairs(declared) do
   if fnEnum == MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL then sawOverride = true end
   if fnEnum == MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE then sawOverrideVal = true end
   if fnEnum == MODIFIER_PROPERTY_HEALTH_BONUS then sawHpBonus = true end
   if fnEnum == MODIFIER_PROPERTY_DISABLE_HEALING then sawDisableHeal = true end
   if fnEnum == MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING then sawManacostStack = true end
  end
  assert(sawOverride and sawOverrideVal and sawHpBonus and sawDisableHeal and not sawManacostStack,
   "modifier_wc_blue DeclareFunctions contract mismatch")
  local blueState = blue:CheckState()
  assert(blueState and blueState[MODIFIER_STATE_NO_HEALTH_BAR] == true, "modifier_wc_blue must hide native overhead health bar")

  -- Unconditional DISABLE_HEALING = 1 (NO Frost Shield / modifier_wc_frozen / allowHeal exceptions!)
  assert(blue:GetDisableHealing() == 1, "Vital Mana must unconditionally disable healing")
  hl:AddNewModifier(hl, nil, "modifier_lich_frost_shield", { duration = 5 })
  assert(blue:GetDisableHealing() == 1, "Item 5: Vital Mana must block healing even during modifier_lich_frost_shield")
  hl:RemoveModifierByName("modifier_lich_frost_shield")
  hl:AddNewModifier(hl, nil, "modifier_wc_frozen", { duration = 5 })
  assert(blue:GetDisableHealing() == 1, "Item 5: Vital Mana must block healing even during modifier_wc_frozen")
  hl:RemoveModifierByName("modifier_wc_frozen")

  -- Item 3: OVERRIDE_ABILITY_SPECIAL / _VALUE on Server & Client VM via CustomTransmitterData (CURRENT Vital Mana: 15% reg / 25% ult)
  local cfCostAb = makeAbility("lich_chain_frost", { caster = hl, manaCost = 180 })
  local orbCostAb = makeAbility("wc_orbit", { caster = hl, manaCost = 180 })
  local customUltAb = makeAbility("custom_test_ult", { caster = hl, manaCost = 150 })
  customUltAb.GetAbilityType = function() return ABILITY_TYPE_ULTIMATE end
  local pNova = { ability = nova, ability_special_value = "AbilityManaCost" }
  local pCf = { ability = cfCostAb, ability_special_value = "AbilityManaCost" }
  local pOrb = { ability = orbCostAb, ability_special_value = "AbilityManaCost" }
  local pCustomUlt = { ability = customUltAb, ability_special_value = "AbilityManaCost" }
  assert(blue:GetModifierOverrideAbilitySpecial(pNova) == 1, "Must override AbilityManaCost on hero spell")
  assert(blue:GetModifierOverrideAbilitySpecialValue(pNova) == 150, "Overridden AbilityManaCost must be 15% of current Vital Mana (150)")
  assert(blue:GetModifierOverrideAbilitySpecial(pCf) == 1 and blue:GetModifierOverrideAbilitySpecialValue(pCf) == 250,
   "Overridden lich_chain_frost AbilityManaCost must be 25% of current Vital Mana (250)")
  assert(blue:GetModifierOverrideAbilitySpecial(pOrb) == 1 and blue:GetModifierOverrideAbilitySpecialValue(pOrb) == 250,
   "Overridden wc_orbit AbilityManaCost must be 25% of current Vital Mana (250) when not orbiting")
  assert(blue:GetModifierOverrideAbilitySpecial(pCustomUlt) == 1 and blue:GetModifierOverrideAbilitySpecialValue(pCustomUlt) == 250,
   "Overridden ABILITY_TYPE_ULTIMATE AbilityManaCost must be 25% of current Vital Mana (250)")
  hl:AddNewModifier(hl, nil, "modifier_wc_orbit", { duration = -1 })
  assert(blue:GetModifierOverrideAbilitySpecial(pOrb) == 0 and blue:GetModifierOverrideAbilitySpecialValue(pOrb) == nil,
   "Active modifier_wc_orbit must exclude wc_orbit from override so repeat cost stays 0")
  hl:RemoveModifierByName("modifier_wc_orbit")
  assert(blue:GetModifierOverrideAbilitySpecial({ ability = itemAb, ability_special_value = "AbilityManaCost" }) == 0, "Must NOT override item mana cost")
  assert(blue:GetModifierOverrideAbilitySpecial({ ability = passiveAb, ability_special_value = "AbilityManaCost" }) == 0, "Must NOT override passive ability")
  assert(blue:GetModifierOverrideAbilitySpecial({ ability = exitAb, ability_special_value = "AbilityManaCost" }) == 0, "Must NOT override wc_exit")
  assert(blue:GetModifierOverrideAbilitySpecial({ ability = jumpAb, ability_special_value = "AbilityManaCost" }) == 0, "Must NOT override wc_jump")
  local tx = blue:AddCustomTransmitterData()
  assert(tx.curVital == 1000 and tx.ultCostFrac == 0.25 and tx.spellCost == 150 and tx.ultCost == 250,
   "Transmitter data must include curVital=1000, ultCostFrac=0.25, spellCost=150, ultCost=250")
  local savedIsServer = _G.IsServer
  _G.IsServer = function() return false end
  local clientBlue = setmetatable({ GetParent = function() return hl end }, { __index = _G.modifier_wc_blue })
  clientBlue:OnCreated()
  assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 150 and clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 250,
   "Client VM before transmitter must fall back to parent GetHealth()")
  clientBlue:HandleCustomTransmitterData(tx)
  assert(clientBlue:GetModifierHealthBonus() == tx.hpComp, "Client VM must replicate hpComp")
  assert(clientBlue._curVital == 1000 and clientBlue._spellCost == 150 and clientBlue._ultCost == 250,
   "Client VM must replicate curVital, spellCost, and ultCost")
  assert(clientBlue:GetModifierOverrideAbilitySpecial(pNova) == 1 and clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 150,
   "Client VM must render 150 AbilityManaCost via CustomTransmitterData")
  assert(clientBlue:GetModifierOverrideAbilitySpecial(pCf) == 1 and clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 250,
   "Client VM must render 250 ultimate AbilityManaCost via CustomTransmitterData")
  _G.IsServer = savedIsServer
  blue:SetSecondWindFree(true)
  assert(blue:GetModifierOverrideAbilitySpecialValue(pNova) == 0 and blue:GetModifierOverrideAbilitySpecialValue(pCf) == 0,
   "Second Wind must override regular and ultimate AbilityManaCost to 0")
  local txSw = blue:AddCustomTransmitterData()
  _G.IsServer = function() return false end
  clientBlue:HandleCustomTransmitterData(txSw)
  assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 0 and clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 0,
   "Client VM must replicate Second Wind free=0 cost")
  _G.IsServer = savedIsServer
  blue:SetSecondWindFree(false)

  -- Item 4: Reverse-Huskar 1:1 MaxHP == MaxMana locking (STR/Vit/Heart/SF-HP=0, INT/Energy/Mystic/SF-MP=1:1, PointBooster/Scepter=MP only)
  local baseHp0 = hl:GetMaxHealth()
  local baseMp0 = hl:GetMaxMana()
  assert(baseHp0 == 1000 and baseMp0 == 1000, "Initial Reverse-Huskar lock must match 1000 == 1000")
  -- +STR / Vitality Booster / Heart / Snowflake health (+600 HP only)
  hl._bonusMaxHp = 600
  blue:SyncVitalMana()
  assert(hl:GetMaxHealth() == 1000 and blue:GetModifierHealthBonus() == -600, "STR/Vitality/Heart/SF health must yield 0 net MaxHP")
  -- +INT / Energy Booster / Mystic Staff / Snowflake mana (+250 MP only)
  hl._bonusMaxHp = 0
  hl._bonusMaxMana = 250
  hl._mana = hl._mana * (1250 / 1000)
  blue:SyncVitalMana()
  assert(hl:GetMaxHealth() == 1250 and hl:GetMaxMana() == 1250 and blue:GetModifierHealthBonus() == 250,
   "INT/EnergyBooster/MysticStaff/SF mana must scale MaxHP 1:1 with MaxMana")
  -- Point Booster / Scepter (+175 HP and +175 MP simultaneously -> ONLY +175 total, zero double-counting!)
  hl._bonusMaxHp = 175
  hl._bonusMaxMana = 425
  hl._mana = hl._mana * (1425 / 1250)
  blue:SyncVitalMana()
  assert(hl:GetMaxHealth() == 1425 and hl:GetMaxMana() == 1425 and blue:GetModifierHealthBonus() == 250,
   "Point Booster/Scepter must grant ONLY Mana component with ZERO double-counting")
  -- Restore baseline 1000/1000 and test anti-exploit drop/pickup (exact % ratio, ZERO free heal!)
  hl._bonusMaxHp = 0
  hl._bonusMaxMana = 0
  hl._mana = 500
  blue._maxMana = 1000
  blue._vital = 500
  blue._syncedHp = 500
  blue._syncedMana = 500
  hl._hp = 500
  blue:SyncVitalMana()
  -- Percentage-scaled pickup & drop Energy Booster (+250 MP)
  hl._bonusMaxMana = 250
  hl._mana = 625 -- 50% of 1250
  blue:SyncVitalMana()
  assert(math.abs(blue._vital - 625) < 0.01 and hl:GetHealth() == 625, "Pickup Energy Booster at 50% must yield 625/1250")
  hl._bonusMaxMana = 0
  hl._mana = 500 -- 50% of 1000
  blue:SyncVitalMana()
  assert(math.abs(blue._vital - 500) < 0.01 and hl:GetHealth() == 500, "Drop Energy Booster must yield exact 500/1000 (0 free heal)")
  -- Worst-case flat-clamped drop (engine leaves mana at 625 instead of scaling to 500)
  hl._bonusMaxMana = 250
  hl._mana = 625
  blue:SyncVitalMana()
  hl._bonusMaxMana = 0
  hl._mana = 625 -- naive flat clamp!
  blue:SyncVitalMana()
  assert(math.abs(blue._vital - 500) < 0.01 and hl:GetHealth() == 500, "Even flat-clamped Energy Booster drop must give 0 free heal")
  -- Phantom upward HP ignored & overwritten back down
  hl._hp = 900
  blue:SyncVitalMana()
  assert(hl:GetHealth() == 500 and math.abs(blue._vital - 500) < 0.01, "Phantom upward HP must be ignored and overwritten")
  -- Genuine mana restoration (passive regen, GiveMana Arcane Boots, mana potion, combo potion mana-only, Regen rune mana)
  hl:GiveMana(135) -- triggers OnManaGained -> SyncVitalMana
  assert(math.abs(blue._vital - 635) < 0.01 and hl:GetHealth() == 635, "GiveMana (Arcane Boots) must restore Vital Mana & engine HP")
  -- Passive regen drift on tick
  hl._mana = hl._mana + 12.5
  blue:OnIntervalThink()
  assert(math.abs(blue._vital - 647.5) < 0.01 and hl:GetHealth() == 648, "Passive mana regen must restore Vital Mana")
  -- HP drop from real damage reduces Vital Mana
  hl._hp = 448
  blue:OnTakeDamage({ unit = hl, damage = 200 })
  assert(math.abs(blue._vital - 447.5) < 0.01 and hl:GetHealth() == 448, "Damage drop must subtract from Vital Mana")
  -- Lethal death -> Respawn reset (NEVER SetHealth(1) on dead hero!)
  hl._hp = 0
  hl._alive = false
  blue:SyncVitalMana()
  assert(blue._wasDead == true and blue._vital == 0 and hl._hp == 0 and not hl:IsAlive(), "Dead hero must never be forced to 1 HP")
  hl:RespawnHero()
  assert(blue._wasDead == false and blue._vital == 1000 and hl:GetHealth() == 1000 and hl:GetMana() == 1000,
   "Respawn must reset Vital Mana to full MaxMana")

  -- Valve KV base mana fallbacks (no orig lich_frost_nova on caster so fallback table is exercised for wc_snow)
  local gazeFb = makeAbility("lich_sinister_gaze", { caster = hl, level = 3, manaCost = 0 })
  local novaFb = makeAbility("lich_frost_nova", { caster = hl, level = 1, manaCost = 0 })
  local snowFb = makeAbility("wc_snow", { caster = nil, level = 4, manaCost = 0 })
  assert(I.getBaseManaCost(novaFb) == 105, "lich_frost_nova lvl 1 fallback must be 105")
  assert(I.getBaseManaCost(gazeFb) == 25, "lich_sinister_gaze lvl 3 fallback must be 25")
  assert(I.getBaseManaCost(snowFb) == 150, "wc_snow lvl 4 fallback must be 150")

  -- Item 3: I.status no longer emits "MP X/Y · стоимость Z"
  assert(I.status(ml) == nil, "Item 3: I.status must NOT emit 'MP X/Y · стоимость Z'")
  hl.wcOrbit = {}
  assert(I.status(ml) == nil, "I.status must return nil while orbiting")
  hl.wcOrbit = nil

  -- Cast affordability enforcement (CURRENT-based 15% reg / 25% ult) & ZERO double-charging when native deducted mana!
  hl._abilityList = { nova, cfCostAb }
  hl._hp = 400; hl._mana = 400; blue._vital = 400; blue._syncedHp = 400; blue._syncedMana = 400
  blue:SyncVitalMana()
  local costs400 = I.computeAbilityCosts(hl, 0)
  assert(costs400[1].cost == 60 and costs400[1].affordable == 1, "At 400/1000 Vital Mana regular cost must be 60 (15% current) and affordable")
  assert(costs400[2].cost == 100 and costs400[2].affordable == 1, "At 400/1000 Vital Mana ultimate cost must be 100 (25% current) and affordable")
  -- Native deducted 60 mana (400 -> 340) before I.cast runs -> I.cast MUST NOT double-charge to 280!
  hl._mana = 340
  local resNative = I.cast(ml, { unit = hl, ability = nova }, hl, ml.on)
  assert(resNative == true and hl:GetHealth() == 340 and hl:GetMana() == 340 and math.abs(blue._vital - 340) < 0.01,
   "I.cast must NOT double-charge when native OVERRIDE_ABILITY_SPECIAL already deducted 15% current cost (60)")
  -- At 149/1000: regular = 22 (affordable), ultimate = 37 (affordable)
  hl._hp = 149; hl._mana = 149; blue._vital = 149; blue._syncedHp = 149; blue._syncedMana = 149
  blue:SyncVitalMana()
  local costs149 = I.computeAbilityCosts(hl, 0)
  assert(costs149[1].cost == 22 and costs149[1].affordable == 1, "At 149/1000 regular cost must be 22 (15% current) and affordable")
  assert(costs149[2].cost == 37 and costs149[2].affordable == 1, "At 149/1000 ultimate cost must be 37 (25% current) and affordable")
  local okAff149, req149 = I.canAffordAbility(hl, nova, 0)
  assert(okAff149 == true and req149 == 22, "canAffordAbility must allow 149 >= 22")
  -- Unaffordable flat-cost item (119 < 120 item_dagon)
  hl._hp = 119; hl._mana = 119; blue._vital = 119; blue._syncedHp = 119; blue._syncedMana = 119
  blue:SyncVitalMana()
  local okAffItem, reqItem = I.canAffordAbility(hl, itemAb, 0)
  assert(okAffItem == false and reqItem == 120, "canAffordAbility must reject item_dagon 119 < 120")
  feedbackEvents = {}
  itemAb._cdEnded = 0
  local resItem = I.cast(ml, { unit = hl, ability = itemAb }, hl, ml.on)
  assert(resItem == false and hl:GetHealth() == 119 and itemAb._cdEnded == 1 and #feedbackEvents == 1,
   "Unaffordable item I.cast must abort, refund cooldown, preserve Vital Mana, and emit HUD error")
  assert(feedbackEvents[1].event == "wc_ui_feedback" and feedbackEvents[1].payload.reason == "not_enough_vital_mana")

  -- Owner exact numerical chain (2000 -> 1700 -> 1445 -> 1084) through I.cast + Client VM CustomTransmitterData + refresh throttling
  do
   local refreshCount = 0
   blue.SendBuffRefreshToClients = function() refreshCount = refreshCount + 1 end
   hl._baseMaxMana = 2000; hl._bonusMaxMana = 0; hl._maxMana = 2000
   hl._hp = 2000; hl._mana = 2000
   blue._maxMana = 2000; blue._vital = 2000; blue._syncedHp = 2000; blue._syncedMana = 2000; blue._hpComp = 0
   blue:SyncVitalMana()
   assert(blue._curVital == 2000 and blue._spellCost == 300 and blue._ultCost == 500)
   -- Sub-integer regen tick must NOT spam SendBuffRefreshToClients()
   refreshCount = 0
   hl._mana = 1999.2; blue._vital = 1999.1; blue._syncedMana = 1999.1; blue._syncedHp = 1999; hl._hp = 1999
   blue:SyncVitalMana()
   assert(blue._curVital == 1999 and blue._spellCost == 300 and blue._ultCost == 500)
   refreshCount = 0
   hl._mana = 1999.3
   blue:OnIntervalThink()
   assert(refreshCount == 0, "Sub-integer regen tick (1999.2 -> 1999.3) must NOT spam SendBuffRefreshToClients()")
   -- Reset cleanly to 2000 and execute owner's exact sequence: 2000 -> 1700 -> 1445 -> 1084
   hl._hp = 2000; hl._mana = 2000; blue._vital = 2000; blue._syncedHp = 2000; blue._syncedMana = 2000
   blue:SyncVitalMana()
   assert(blue._curVital == 2000 and blue._spellCost == 300 and blue._ultCost == 500)
   -- Cast 1: regular at 2000 -> costs 300 -> 1700 (Client VM: spellCost=255, ultCost=425)
   refreshCount = 0
   hl._mana = 1700 -- simulate native OVERRIDE_ABILITY_SPECIAL deduction of 300
   assert(I.cast(ml, { unit = hl, ability = nova }, hl, ml.on) == true)
   assert(hl:GetHealth() == 1700 and hl:GetMana() == 1700 and math.abs(blue._vital - 1700) < 0.01)
   assert(refreshCount == 1, "I.cast must immediately transmit updated Vital Mana & costs to Client VM")
   local tx1 = blue:AddCustomTransmitterData()
   _G.IsServer = function() return false end
   clientBlue:HandleCustomTransmitterData(tx1)
   assert(clientBlue._curVital == 1700 and clientBlue._spellCost == 255 and clientBlue._ultCost == 425)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 255)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 425)
   _G.IsServer = savedIsServer
   -- Cast 2: regular at 1700 -> costs 255 -> 1445 (Client VM: spellCost=217, ultCost=361)
   refreshCount = 0
   hl._mana = 1445
   assert(I.cast(ml, { unit = hl, ability = nova }, hl, ml.on) == true)
   assert(hl:GetHealth() == 1445 and hl:GetMana() == 1445 and math.abs(blue._vital - 1445) < 0.01)
   assert(refreshCount == 1)
   local tx2 = blue:AddCustomTransmitterData()
   _G.IsServer = function() return false end
   clientBlue:HandleCustomTransmitterData(tx2)
   assert(clientBlue._curVital == 1445 and clientBlue._spellCost == 217 and clientBlue._ultCost == 361)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 217)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 361)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pOrb) == 361)
   _G.IsServer = savedIsServer
   -- Cast 3A: ultimate lich_chain_frost at 1445 -> costs 361 -> 1084 (Client VM: spellCost=163, ultCost=271)
   refreshCount = 0
   hl._mana = 1084
   assert(I.cast(ml, { unit = hl, ability = cfCostAb }, hl, ml.on) == true)
   assert(hl:GetHealth() == 1084 and hl:GetMana() == 1084 and math.abs(blue._vital - 1084) < 0.01)
   assert(refreshCount == 1)
   local tx3 = blue:AddCustomTransmitterData()
   _G.IsServer = function() return false end
   clientBlue:HandleCustomTransmitterData(tx3)
   assert(clientBlue._curVital == 1084 and clientBlue._spellCost == 163 and clientBlue._ultCost == 271)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pNova) == 163)
   assert(clientBlue:GetModifierOverrideAbilitySpecialValue(pCf) == 271)
   _G.IsServer = savedIsServer
   -- Cast 3B: ultimate wc_orbit at 1445 -> costs 361 -> 1084; repeat jump while modifier_wc_orbit active -> 0
   hl._hp = 1445; hl._mana = 1445; blue._vital = 1445; blue._syncedHp = 1445; blue._syncedMana = 1445
   blue:SyncVitalMana()
   assert(I.cast(ml, { unit = hl, ability = orbCostAb }, hl, ml.on) == true)
   assert(hl:GetHealth() == 1084 and hl:GetMana() == 1084, "wc_orbit initial cast at 1445 must cost 361 -> 1084")
   hl:AddNewModifier(hl, nil, "modifier_wc_orbit", { duration = -1 })
   assert(I.getSpellVitalCost(hl, orbCostAb) == 0, "Active-orbit wc_orbit repeat cost must be 0")
   assert(I.cast(ml, { unit = hl, ability = orbCostAb }, hl, ml.on) == nil and hl:GetHealth() == 1084,
    "Active-orbit wc_orbit repeat cast must spend 0 Vital Mana")
   hl:RemoveModifierByName("modifier_wc_orbit")

   -- Low Vital Mana (1..5) rounding safety & zero artificial minimum cost floor
   local expectedReg = { [1] = 0, [2] = 0, [3] = 0, [4] = 1, [5] = 1 }
   local expectedUlt = { [1] = 0, [2] = 1, [3] = 1, [4] = 1, [5] = 1 }
   for v = 1, 5 do
    hl._hp = v; hl._mana = v; blue._vital = v; blue._syncedHp = v; blue._syncedMana = v
    blue:SyncVitalMana()
    assert(blue:GetModifierOverrideAbilitySpecialValue(pNova) == expectedReg[v], "At vital=" .. v .. " regular cost mismatch")
    assert(blue:GetModifierOverrideAbilitySpecialValue(pCf) == expectedUlt[v], "At vital=" .. v .. " ult cost mismatch")
    assert(I.cast(ml, { unit = hl, ability = nova }, hl, ml.on) == true and hl:GetHealth() == math.max(1, v - expectedReg[v]),
     "Non-lethal regular cast failed at vital=" .. v)
    hl._hp = v; hl._mana = v; blue._vital = v; blue._syncedHp = v; blue._syncedMana = v
    blue:SyncVitalMana()
    assert(I.cast(ml, { unit = hl, ability = cfCostAb }, hl, ml.on) == true and hl:GetHealth() == math.max(1, v - expectedUlt[v]),
     "Non-lethal ult cast failed at vital=" .. v)
   end
   -- Restore 1000 maxMana / 500 vital baseline and drop spy
   blue.SendBuffRefreshToClients = nil
   hl._baseMaxMana = 1000; hl._bonusMaxMana = 0; hl._maxMana = 1000
   hl._hp = 500; hl._mana = 500; blue._maxMana = 1000; blue._vital = 500; blue._syncedHp = 500; blue._syncedMana = 500
   blue:SyncVitalMana()
  end

  -- Item 5: I.hurt spell-leech COMPLETELY removed (0 heals on valid enemy spell hit!)
  hl._heals = {}
  I.hurt(ml, nil, hl, ml.on)
  local foe = makeUnit("npc_dota_creep_badguys_melee", makeVec(100, 0, 0), { team = 3, isHero = false, winterFoe = true })
  I.hurt(ml, { attacker = hl, unit = foe, inflictor = nova, damage = 200 }, hl, ml.on)
  assert(#hl._heals == 0, "Item 5: I.hurt must NOT spell-leech Heal() on Vital-Mana Lich")

  -- Item 5: Chen Hand of God / Penitence heal, CommonGifts (Panic/Kill/Regen rune), Potions (HP/Mana/Combo)
  do
   local prevHealCnt = #hl._heals
   -- Potions: HP potion (k=1) skipped; Mana potion (k=2) restores via GiveMana; Combo potion (k=4) mana-only
   package.loaded["winter.potions"] = nil
   local Potions = require("winter.potions")
   hl._hp = 500; hl._mana = 500; blue._vital = 500; blue._syncedHp = 500; blue._syncedMana = 500
   -- Test k=1 (HP), k=2 (Mana), k=4 (Combo) directly via drop? No, drop uses RandomInt, so verify Chen + CommonGifts directly and check potions source logic via forced RandomInt!
   local savedXProp = X.prop
   X.prop = function(_, p) return makeUnit("prop_dynamic", p, { team = 2, isHero = false }) end
   local savedHlPos = hl:GetAbsOrigin()
   local isoPos = makeVec(5000, 5000, 0)
   hl:SetAbsOrigin(isoPos)
   local savedRandInt = _G.RandomInt
   _G.RandomInt = function() return 1 end -- k=1 (weight 35)
   local savedRandVec = _G.RandomVector
   _G.RandomVector = function() return makeVec(0, 0, 0) end
   Potions.drop(hl, isoPos)
   stepTimers(now + 1.0)
   assert(#hl._heals == prevHealCnt and math.abs(blue._vital - 500) < 0.01, "Item 5: HP potion (k=1) must NOT heal Vital-Mana Lich")
   _G.RandomInt = function() return 50 end -- k=2 (35 < 50 <= 60)
   Potions.drop(hl, isoPos)
   stepTimers(now + 1.0)
   assert(#hl._heals == prevHealCnt and math.abs(blue._vital - 750) < 0.01 and hl:GetHealth() == 750,
    "Item 5: Mana potion (k=2) must restore 25% Vital Mana (500 -> 750)")
   hl._hp = 500; hl._mana = 500; blue._vital = 500; blue._syncedHp = 500; blue._syncedMana = 500
   _G.RandomInt = function() return 95 end -- k=4 (combo)
   Potions.drop(hl, isoPos)
   stepTimers(now + 35.0)
   assert(#hl._heals == prevHealCnt and blue._vital > 500 and countActiveTimers() == 0,
    "Item 5: Combo potion (k=4) must restore Vital Mana via GiveMana ONLY (0 Heal, 0 leaked timers)")
   hl:SetAbsOrigin(savedHlPos)
   _G.RandomInt = savedRandInt
   _G.RandomVector = savedRandVec
   X.prop = savedXProp

   -- CommonGifts: Panic Attack trigger + kill heal + Regeneration rune (HP skipped, MP works)
   package.loaded["winter.common_gifts"] = nil
   package.loaded["winter.snowflakes"] = { getStat = function() return 0 end, aggregateStats = function() return { stats = {} } end }
   local CG = require("winter.common_gifts")
   CG.grant(0, "panic_attack")
   CG.grant(0, "rune_stash")
   hl._hp = 200; hl._mana = 200; blue._vital = 200; blue._syncedHp = 200; blue._syncedMana = 200
   hl.GetHealthPercent = function() return 20 end
   local okP, buffP = CG.onHeroDamaged(0, hl, now)
   assert(okP == true and buffP.heal == 0 and #hl._heals == prevHealCnt and hl:GetHealth() == 200,
    "Item 5: Panic Attack must NOT heal Vital-Mana Lich")
   local okK, healK = CG.onHeroKill(0, hl, now)
   assert(okK == true and healK == 0 and #hl._heals == prevHealCnt and hl:GetHealth() == 200,
    "Item 5: Panic Attack kill heal must NOT heal Vital-Mana Lich")
   CG.storeRune(0, "regeneration")
   local okR, _, effR = CG.consumeRune(0, hl)
   assert(okR == true and effR.healed == 0 and effR.manaRestored == 800 and #hl._heals == prevHealCnt,
    "Item 5: Regeneration rune must skip HP heal and restore full mana on Vital-Mana Lich")
   hl.GetHealthPercent = nil

   -- Chen Hand of God / Penitence heal skipped (0 Heal, 0 fake G4 excess barrier!)
   package.loaded["winter.chen"] = nil
   local chenMod = { on = { 1, 1, 1, 1 }, h = makeUnit("npc_dota_hero_chen", makeVec(0, 0, 0), { team = 2 }), arena = { foes = {}, units = {} } }
   local savedRMods = R.modules.chen
   local chenSkills = {}
   local savedSkill = R.skill
   R.skill = function(k, b, fn) chenSkills[k] = fn; return class({}) end
   require("winter.chen")(R)
   R.skill = savedSkill
   hl._hp = 900; hl._mana = 900; blue._vital = 900; blue._syncedHp = 900; blue._syncedMana = 900
   chenMod.h._abilities.chen_penitence = makeAbility("chen_penitence", { caster = chenMod.h, level = 4, specials = { speed = 50000, duration = 6 } })
   chenSkills.pen(chenMod, nil, nil, chenMod.h, hl)
   stepTimers(now + 0.5)
   assert(#hl._heals == prevHealCnt and not hl:HasModifier("modifier_wc_excess"),
    "Item 5: Chen heal must NOT heal or grant fake G4 overheal barrier to Vital-Mana Lich")
   for _, u in ipairs(allUnits) do u:RemoveModifierByName("modifier_wc_excess") end -- tear down Chen G4 barrier FX on bystanders
   R.modules.chen = savedRMods
  end

  -- Toggling G4 off via I.sync IMMEDIATELY removes modifier_wc_blue (restoring real Strength HP pool!)
  ml.on = { 1, 1, 1, 0 }
  hl._bonusMaxHp = 500
  I.sync(ml, nil, hl, ml.on)
  assert(not hl:HasModifier("modifier_wc_blue"), "I.sync must remove modifier_wc_blue immediately when on[4]~=1")
  assert(hl:GetMaxHealth() == 1500, "Removing modifier_wc_blue must immediately restore real HP pool")
  hl._bonusMaxHp = 0

  -- I.cleanup removes modifier_wc_blue cleanly
  ml.on = { 1, 1, 1, 1 }
  I.sync(ml, nil, hl, ml.on)
  I.cleanup(ml)
  assert(not hl:HasModifier("modifier_wc_blue"), "I.cleanup must remove modifier_wc_blue")
  I.cleanup(nil)

  -- 2. second_lich.lua wc_snow rejects boss & disallowed captain (no direct o:OnSpellStart() bypass)
  local snow = setmetatable(makeAbility("wc_snow", { caster = hl, manaCost = 100 }), { __index = _G.wc_snow })
  snow.OnSpellStart = nil
  local boss = makeUnit("npc_wc_boss_test", makeVec(150, 0, 0), { team = 3, isHero = false, winterFoe = true, boss = true })
  snow._cursorTarget = boss
  snow._cursorPos = makeVec(400, 0, 0)
  assert(snow:CastFilterResultTarget(boss) == UF_FAIL_CUSTOM, "wc_snow must reject boss in CastFilterResultTarget")
  local manaBefore = #hl._manaGained
  snow:OnSpellStart()
  assert(nova._onSpellStartCalls == 0, "wc_snow must NOT bypass directly to lich_frost_nova:OnSpellStart() on boss")
  assert(snow._cdEnded == 1 and #hl._manaGained == manaBefore + 1, "Rejected boss cast must reset CD and refund mana when Vital Mana is OFF")

  -- Item 3 & Red-Team CRITICAL #2: Rejected wc_snow cast under Vital Mana must refund ONLY actual spent mana (NEVER free heal),
  -- and rejected Second Wind cast must grant 0 Vital Mana and restore Second Wind!
  local blueRef = hl:AddNewModifier(hl, nil, "modifier_wc_blue", { duration = -1 })
  hl._maxMana = 1000; hl._mana = 600; hl._hp = 600
  blueRef._vital = 600; blueRef._maxMana = 1000; blueRef._syncedHp = 600; blueRef._syncedMana = 600; blueRef._hpComp = 0
  -- Case A: Paid cast (I.cast deducts 15% of 600 = 90 -> 510, then OnSpellStart rejects boss -> refunds exact 90 -> 600, 0 free heal)
  local paidCastOk = I.cast(ml, { unit = hl, ability = snow }, hl, { 1, 1, 1, 1 })
  assert(paidCastOk == true and hl:GetHealth() == 510 and math.abs(blueRef._vital - 510) < 0.01,
   "I.cast must deduct 90 Vital Mana (15% of 600) before rejected wc_snow")
  local healsBeforeBlue = #hl._heals
  snow:OnSpellStart()
  assert(nova._onSpellStartCalls == 0 and #hl._heals == healsBeforeBlue,
   "Rejected boss cast under Vital Mana must NEVER call Heal()")
  assert(hl:GetHealth() == 600 and math.abs(blueRef._vital - 600) < 0.01,
   "Rejected paid wc_snow must restore exact pre-cast Vital Mana (600, zero free heal; got " .. tostring(blueRef._vital) .. ")")

  -- Case B: Second Wind free cast rejected on boss -> 0 free Vital Mana AND Second Wind restored!
  local CGMod = require("winter.common_gifts")
  CGMod.grant(0, "second_wind", 0, "test")
  CGMod.playerState[0].nextFree = 0
  blueRef:SetSecondWindFree(true)
  local swCastOk = I.cast(ml, { unit = hl, ability = snow }, hl, { 1, 1, 1, 1 })
  assert(swCastOk == true and math.abs(blueRef._vital - 600) < 0.01 and blueRef._secondWindFree == 0,
   "Second Wind cast must spend 0 Vital Mana and mark Second Wind consumed")
  snow:OnSpellStart()
  assert(math.abs(blueRef._vital - 600) < 0.01 and hl:GetHealth() == 600,
   "Rejected Second Wind wc_snow MUST NOT grant free Vital Mana (got " .. tostring(blueRef._vital) .. ")")
  assert(blueRef._secondWindFree == 1 and CGMod.playerState[0].nextFree == 0,
   "Rejected Second Wind wc_snow must restore Second Wind readiness")
  CGMod.reset()

  -- Red-Team CRITICAL #1: Dropping huge +HP item (+1200 HP Heart on 500 MaxMana Lich, clamping MaxHP to 1) converges in ONE SyncVitalMana call!
  hl._baseMaxHp = 1000; hl._bonusMaxHp = 1200; hl._baseMaxMana = 500; hl._bonusMaxMana = 0; hl._maxMana = 500; hl._mana = 500; hl._hp = 500
  blueRef._hpComp = -1700; blueRef._maxMana = 500; blueRef._vital = 500; blueRef._syncedHp = 500; blueRef._syncedMana = 500
  hl._bonusMaxHp = 0 -- Drop Heart: raw GetMaxHealth() clamps to max(1, 1000 - 1700) == 1!
  assert(hl:GetMaxHealth() == 1, "Precondition: dropping Heart clamps engine MaxHP to 1 before SyncVitalMana")
  blueRef:SyncVitalMana()
  assert(hl:GetMaxHealth() == 500 and hl:GetHealth() == 500 and blueRef._hpComp == -500,
   "Dropping +1200 HP Heart MUST converge to MaxHP=500 in ONE synchronous SyncVitalMana call (got MaxHP=" .. tostring(hl:GetMaxHealth()) .. ", hpComp=" .. tostring(blueRef._hpComp) .. ")")

  -- Red-Team MAJOR #3: Fractional lethal hit (0 < _vital < 0.5, curHp == 0) MUST NOT resurrect via SetHealth(1)!
  hl._baseMaxMana = 500; hl._bonusMaxMana = 0; hl._maxMana = 500; hl._mana = 150.4; hl._hp = 150
  blueRef._vital = 150.4; blueRef._syncedHp = 150; blueRef._syncedMana = 150.4; blueRef._maxMana = 500
  hl._hp = 0
  blueRef:OnTakeDamage({ unit = hl, damage = 150 })
  assert(blueRef._vital == 0 and hl:GetHealth() == 0,
   "Fractional lethal hit (0.4 remaining, curHp==0) must NOT call SetHealth(1) (got hp=" .. tostring(hl:GetHealth()) .. ", vital=" .. tostring(blueRef._vital) .. ")")

  -- Red-Team MAJOR #4: Explicit OnManaGained on the SAME tick MaxMana shrinks preserves the genuine mana gain!
  hl._baseMaxMana = 1250; hl._bonusMaxMana = 0; hl._maxMana = 1250; hl._mana = 625; hl._hp = 625
  blueRef._maxMana = 1250; blueRef._vital = 625; blueRef._syncedHp = 625; blueRef._syncedMana = 625; blueRef._hpComp = 0
  hl._baseMaxMana = 1000; hl._maxMana = 1000 -- Drop Energy Booster (expected 50% = 500) AND Arcane Boots (+135) on same tick
  hl._mana = 635
  blueRef:OnManaGained({ unit = hl, gain = 135 })
  assert(math.abs(blueRef._vital - 635) < 0.01 and hl:GetHealth() == 635,
   "Explicit OnManaGained (+135) on shrankMaxMana tick must be preserved (got vital=" .. tostring(blueRef._vital) .. ")")

  -- Red-Team MAJOR #5: def_mana_tax in modifier_wc_snowflakes returns 0 when parent has modifier_wc_blue!
  require("winter.modifier_wc_snowflakes")
  local sfModInst = setmetatable({ mana_cost_pct = 12, GetParent = function() return hl end }, { __index = _G.modifier_wc_snowflakes })
  assert(sfModInst:GetModifierPercentageManacostStacking() == 0,
   "modifier_wc_snowflakes must exempt modifier_wc_blue from def_mana_tax so 15%/25% current Vital Mana cost stays consistent")

  -- Red-Team MAJOR #6 + Round-2 CRITICAL #1 (Paths A/B/C) & MAJOR #2/#3:
  -- Path B: Reverse order (OnSpellStart before I.cast) on rejected boss cast MUST restore engine mana with ZERO free Vital Mana heal!
  hl._baseMaxMana = 1000; hl._bonusMaxMana = 0; hl._maxMana = 1000; hl._mana = 450; hl._hp = 600
  blueRef._maxMana = 1000; blueRef._vital = 600; blueRef._syncedHp = 600; blueRef._syncedMana = 600; blueRef._lastCast = nil
  snow:OnSpellStart()
  assert(math.abs(blueRef._vital - 600) < 0.01 and hl:GetHealth() == 600 and hl:GetMana() == 600,
   "Path B reverse-order rejected wc_snow must NOT free-heal Vital Mana (got vital=" .. tostring(blueRef._vital) .. ", mana=" .. tostring(hl:GetMana()) .. ")")
  local revOk = I.cast(ml, { unit = hl, ability = snow }, hl, { 1, 1, 1, 1 })
  assert(revOk == false and math.abs(blueRef._vital - 600) < 0.01 and hl:GetHealth() == 600,
   "Path B follow-up I.cast must skip charging rejected cast and keep Vital Mana=600")

  -- Path C: Second Wind cast where engine already spent 150 mana restores engine mana WITHOUT inflating _vital!
  CGMod.grant(0, "second_wind", 0, "test")
  CGMod.playerState[0].nextFree = 0
  hl._mana = 450; hl._hp = 600; blueRef._vital = 600; blueRef._syncedHp = 600; blueRef._syncedMana = 600
  local swSpentOk = I.cast(ml, { unit = hl, ability = snow }, hl, { 1, 1, 1, 1 })
  assert(swSpentOk == true and math.abs(blueRef._vital - 600) < 0.01 and hl:GetHealth() == 600 and hl:GetMana() == 600,
   "Path C Second Wind with actualManaSpent=150 must restore engine mana without inflating Vital Mana (got vital=" .. tostring(blueRef._vital) .. ")")
  CGMod.reset()

  do
   hl._mana=510
   blueRef:OnSpentMana({unit=hl,ability=snow})
   assert(blueRef._vital==600 and blueRef._syncedMana==600,"Do not pre-charge a spell as mana burn")
   hl._mana=500
   hl._hp=575
   blueRef:OnTakeDamage({unit=hl,damage=25})
   blueRef:OnIntervalThink()
   assert(blueRef._vital==475 and hl:GetHealth()==475 and hl:GetMana()==475,"Independent HP damage and mana loss must count exactly once")
   hl._mana=400
   blueRef:OnIntervalThink()
   assert(blueRef._vital==400 and hl:GetHealth()==400,"Mana burn without HP damage")
  end

  -- Round-2 MAJOR #2: SyncVitalMana() observed BEFORE OnManaGained({ gain = 135 }) MUST NOT double-count (300 -> 435, NEVER 570)!
  hl._mana = 435; hl._hp = 300; blueRef._vital = 300; blueRef._syncedHp = 300; blueRef._syncedMana = 300
  blueRef:SyncVitalMana()
  blueRef:OnManaGained({ unit = hl, gain = 135 })
  assert(math.abs(blueRef._vital - 435) < 0.01 and hl:GetHealth() == 435,
   "SyncVitalMana before OnManaGained must NOT 2x double-count mana gain (got vital=" .. tostring(blueRef._vital) .. ")")

  -- Round-2 MAJOR #3 + CRITICAL #1 Path A: Soul Ring (+150) + simultaneous Arcane Boots (+135) + unaffordable cast attempt + over-cap check!
  hl._mana = 100; hl._hp = 100
  blueRef._vital = 100; blueRef._syncedHp = 100; blueRef._syncedMana = 100; blueRef._hadSoulRingBuff = false; blueRef._soulRingBudget = 0; blueRef._soulRingTempMana = 0
  local soulRingAb = makeAbility("item_soul_ring", { caster = hl, manaCost = 0 })
  hl._mods["modifier_item_soul_ring_buff"] = { IsNull = function() return false end }
  -- Even if OnManaGained fires BEFORE OnAbilityExecuted, buff transition catches the 150 Soul Ring budget!
  hl._mana = 250
  blueRef:OnManaGained({ unit = hl, gain = 150 })
  blueRef:OnAbilityExecuted({ unit = hl, ability = soulRingAb })
  assert(math.abs(blueRef._vital - 100) < 0.01 and hl:GetHealth() == 100 and math.abs(blueRef._soulRingTempMana - 150) < 0.01,
   "item_soul_ring temporary mana MUST NOT grant free Vital Mana / HP heal (got vital=" .. tostring(blueRef._vital) .. ", hp=" .. tostring(hl:GetHealth()) .. ")")
  -- Path A: Unaffordable item cast (flat cost=120 > _vital=100) while Soul Ring temp mana makes engine allow cast (curMana=250 -> 130)
  hl._mana = 130
  blueRef:OnSpentMana({ unit = hl, ability = itemAb })
  local soulCastOk = I.cast(ml, { unit = hl, ability = itemAb }, hl, { 1, 1, 1, 1 })
  assert(soulCastOk == false and math.abs(blueRef._vital - 100) < 0.01 and hl:GetHealth() == 100 and hl:GetMana() == 250,
   "Path A unaffordable cast with Soul Ring active MUST NOT convert temp mana into permanent Vital Mana (got vital=" .. tostring(blueRef._vital) .. ", hp=" .. tostring(hl:GetHealth()) .. ")")
  -- Spell cost under Soul Ring uses _vital=100 (15% = 15), NOT engine mana 250 (38)
  assert(I.getSpellVitalCost(hl, snow, { mod = blueRef }) == 15, "Soul Ring temp mana must NOT inflate spell Vital Mana cost")
  -- Genuine Arcane Boots (+135) right after Soul Ring passes through cleanly (budget already consumed!)
  hl._mana = 385
  blueRef:OnManaGained({ unit = hl, gain = 135 })
  assert(math.abs(blueRef._vital - 235) < 0.01 and hl:GetHealth() == 235,
   "Arcane Boots (+135) right after Soul Ring must NOT be swallowed (got vital=" .. tostring(blueRef._vital) .. ")")
  -- Round-3 CRITICAL fix: Soul Ring + Power Treads INT toggle (1000 -> 1120 -> 1000) MUST NOT grant free Vital Mana!
  hl._mods["modifier_item_soul_ring_buff"] = nil
  blueRef:SyncVitalMana()
  hl._baseMaxMana = 1000; hl._maxMana = 1000; hl._mana = 500; hl._hp = 500
  blueRef._maxMana = 1000; blueRef._vital = 500; blueRef._syncedHp = 500; blueRef._syncedMana = 500
  hl._mods["modifier_item_soul_ring_buff"] = { IsNull = function() return false end }
  hl._mana = 650
  blueRef:OnAbilityExecuted({ unit = hl, ability = soulRingAb })
  assert(math.abs(blueRef._vital - 500) < 0.01 and math.abs(blueRef._soulRingTempMana - 150) < 0.01)
  hl._baseMaxMana = 1120; hl._maxMana = 1120; hl._mana = 728 -- Toggle Treads INT (65% of 1120 = 728)
  blueRef:SyncVitalMana()
  assert(math.abs(blueRef._vital - 560) < 0.01 and math.abs(blueRef._soulRingTempMana - 168) < 0.01,
   "Soul Ring + Treads INT toggle MUST NOT free-heal Vital Mana (got vital=" .. tostring(blueRef._vital) .. ")")
  hl._baseMaxMana = 1000; hl._maxMana = 1000; hl._mana = 650 -- Toggle Treads off INT
  blueRef:SyncVitalMana()
  assert(math.abs(blueRef._vital - 500) < 0.01 and math.abs(blueRef._soulRingTempMana - 150) < 0.01,
   "Soul Ring + Treads toggle-back must restore exact 500 Vital Mana (got vital=" .. tostring(blueRef._vital) .. ")")

  -- Over-cap check + leftover budget clear: Soul Ring at 950/1000 caps _soulRingTempMana <= 50 and clears leftover budget so later Arcane Boots is NOT swallowed!
  hl._mods["modifier_item_soul_ring_buff"] = nil
  blueRef:SyncVitalMana()
  hl._mana = 950; hl._hp = 950; blueRef._vital = 950; blueRef._syncedHp = 950; blueRef._syncedMana = 950
  hl._mods["modifier_item_soul_ring_buff"] = { IsNull = function() return false end }
  hl._mana = 1000
  blueRef:OnAbilityExecuted({ unit = hl, ability = soulRingAb })
  assert(blueRef._soulRingTempMana <= 50.01 and math.abs(blueRef._vital - 950) < 0.01 and blueRef._soulRingBudget == 0,
   "Soul Ring at 950/1000 must cap _soulRingTempMana <= 50 and clear leftover budget (got temp=" .. tostring(blueRef._soulRingTempMana) .. ", budget=" .. tostring(blueRef._soulRingBudget) .. ")")
  hl._hp = 850 -- Take 100 damage while Soul Ring buff active
  blueRef:OnTakeDamage({ unit = hl, damage = 100 })
  hl._mana = hl:GetMana() + 135 -- Arcane Boots +135 during remaining Soul Ring buff
  blueRef:OnManaGained({ unit = hl, gain = 135 })
  assert(math.abs(blueRef._vital - 985) < 0.01,
   "Arcane Boots (+135) after capped Soul Ring + damage must NOT be swallowed by leftover budget (got vital=" .. tostring(blueRef._vital) .. ")")
  hl._mods["modifier_item_soul_ring_buff"] = nil
  blueRef:SyncVitalMana()
  assert(blueRef._soulRingTempMana == 0 and math.abs(blueRef._vital - 985) < 0.01,
   "Soul Ring expiry must clear _soulRingTempMana without losing genuine Vital Mana")

  hl:RemoveModifierByName("modifier_wc_blue")
  hl._baseMaxHp = 1000; hl._bonusMaxHp = 0; hl._baseMaxMana = 1000; hl._bonusMaxMana = 0; hl._maxMana = 1000; hl._mana = 1000; hl._hp = 1000

  -- Disallowed captain check (temporarily toggle allowCaptain = false)
  local lichCfg = require("winter.second_cfg").lich
  local savedAllowCaptain = lichCfg.allowCaptain
  lichCfg.allowCaptain = false
  local cap = makeUnit("npc_wc_captain_test", makeVec(150, 0, 0), { team = 3, isHero = false, winterFoe = true, captain = true })
  snow._cursorTarget = cap
  assert(snow:CastFilterResultTarget(cap) == UF_FAIL_CUSTOM, "wc_snow must reject disallowed captain in CastFilterResultTarget")
  snow:OnSpellStart()
  assert(nova._onSpellStartCalls == 0, "wc_snow must NOT bypass directly to o:OnSpellStart() on disallowed captain")
  lichCfg.allowCaptain = savedAllowCaptain

  -- Normal enemy target still rolls snowball, deals combined AoE damage, and cleans up FX/ball
  local normal = makeUnit("npc_dota_creep_badguys_melee", makeVec(150, 0, 0), { team = 3, hp = 1000, maxHp = 1000, isHero = false, winterFoe = true })
  snow._cursorTarget = normal
  snow._cursorPos = makeVec(500, 0, 0)
  assert(snow:CastFilterResultTarget(normal) == UF_SUCCESS, "wc_snow must accept normal winterFoe target")
  damageLog = {}
  createdUnits = {}
  snow:OnSpellStart()
  assert(#createdUnits == 1 and createdUnits[1]:GetUnitName() == "npc_wc_ball", "Valid wc_snow cast must spawn npc_wc_ball")
  local ball = createdUnits[1]
  stepTimers(now + 2.0)
  assert(ball:IsNull() and countActiveFx() == 0 and countActiveTimers() == 0, "Snowball must remove ball and cut FX on completion")
  local normalHits = 0
  for _, d in ipairs(damageLog) do
   if d.victim == normal and d.damage == (lichCfg.damage + 120) then normalHits = normalHits + 1 end
  end
  assert(normalHits == 1, "Normal wc_snow cast must hit target once with combined snowball + Frost Nova AoE damage")

  -- 3. Lich wc_orbit spawns ZERO npc_wc_ball, attaches modifier_wc_lich_orbit, uses composite lich_chain_frost.vpcf orb, orbits lastCenter on target death, and cleans up cleanly
  local orbitTarget = makeUnit("npc_dota_creep_badguys_melee", makeVec(120, 0, 0), { team = 3, hp = 500, maxHp = 500, isHero = false, winterFoe = true })
  local cf = makeAbility("lich_chain_frost", { caster = hl, specials = { jumps = 3, initial_projectile_speed = 900, projectile_speed = 900, damage = 100, bonus_jump_damage = 20 } })
  hl._abilities.lich_chain_frost = cf
  hl._abilityList = { nova, cf, makeAbility("a3", { caster = hl }), makeAbility("a4", { caster = hl }), makeAbility("a5", { caster = hl }), makeAbility("a6", { caster = hl }) }
  local orb = setmetatable(makeAbility("wc_orbit", { caster = hl, cursorTarget = orbitTarget }), { __index = _G.wc_orbit })
  orb.OnSpellStart = nil
  -- Verify wc_snow / wc_orbit affordability uses CURRENT Vital Mana (15% / 25%) and second_lich fallback matches
  hl:AddNewModifier(hl, nil, "modifier_wc_blue", { duration = -1 })
  hl:SetHealth(100)
  snow._cursorTarget = normal
  assert(snow:CastFilterResultTarget(normal) == UF_SUCCESS, "wc_snow at 100 current Vital Mana costs 15 (affordable)")
  assert(orb:CastFilterResultTarget(orbitTarget) == UF_SUCCESS, "wc_orbit at 100 current Vital Mana costs 25 (affordable)")
  do
   local savedCanAfford = I.canAffordAbility
   local savedRosterMod = package.loaded["winter.roster"]
   local bmTmp = hl:FindModifierByName("modifier_wc_blue")
   hl._baseMaxMana = 2000; hl._maxMana = 2000; hl._mana = 1445
   bmTmp._maxMana = 2000; bmTmp._vital = 1445; bmTmp._syncedHp = 1445; bmTmp._syncedMana = 1445; bmTmp._hpComp = 0
   bmTmp:SyncVitalMana()
   hl:SetHealth(1445)
   local savedLichCfg = require("winter.complex_cfg").lich
   local okS, costS = savedCanAfford(hl, snow, 0)
   local okO, costO = savedCanAfford(hl, orb, 0)
   assert(okS and costS == 217 and okO and costO == 361, "At 1445 current Vital Mana wc_snow=217 and wc_orbit=361 (got " .. tostring(costS) .. ", " .. tostring(costO) .. ")")
   hl:AddNewModifier(hl, nil, "modifier_wc_orbit", { duration = -1 })
   local okORepeat, costORepeat = savedCanAfford(hl, orb, 0)
   assert(okORepeat == true and costORepeat == 0, "Active-orbit wc_orbit repeat cast must cost 0")
   hl:RemoveModifierByName("modifier_wc_orbit")
   -- Verify second_lich.lua fallback path directly (no R.modules.lich.canAffordAbility):
   package.loaded["winter.roster"] = { modules = { lich = {} } }
   local fbSnowRes = snow:CastFilterResultTarget(normal)
   local fbOrbRes = orb:CastFilterResultTarget(orbitTarget)
   assert(fbSnowRes == UF_SUCCESS and fbOrbRes == UF_SUCCESS, "second_lich fallback must allow affordable casts at 1445")
   package.loaded["winter.roster"] = savedRosterMod
   I.canAffordAbility = savedCanAfford
   assert(savedLichCfg.ultCost == 0.25)

   -- Verify gifts.lua G.hudData reports current-based spellCost=217, ultCost=361, and per-ability costs (both primary and fallback paths)
   local savedGMod = package.loaded["winter.gifts"]
   local savedThirdMod = package.loaded["winter.third"]
   local savedSecondMod = package.loaded["winter.second"]
   local savedPackMod = package.loaded["winter.pack"]
   local savedModeMod = package.loaded["winter.mode_cfg"]
   local savedBossMod = package.loaded["winter.boss_immunity"]
   local savedRosterG = package.loaded["winter.roster"]
   local savedOrbLevel = orb._level
   local savedOrbMana = orb._manaCost
   local savedCfMana = cf._manaCost
   local savedNovaMana = nova._manaCost
   local savedAbilityList = hl._abilityList
   orb._level = 1; orb._manaCost = 180; cf._manaCost = 180; nova._manaCost = 100
   hl._abilityList = { nova, cf, orb }
   package.loaded["winter.mode_cfg"] = { cfg = function() return { allowToggleAnytime = true } end, maxGifts = function() return 4 end }
   local rosterStub = { game = { phase = "lobby" }, modules = { lich = {} }, call = function() return "" end }
   package.loaded["winter.roster"] = rosterStub
   package.loaded["winter.third"] = { B = { discount = function() return 0 end }, status = function() return "" end }
   package.loaded["winter.second"] = { status = function() return "" end }
   package.loaded["winter.pack"] = { sync = function() end }
   package.loaded["winter.boss_immunity"] = {}
   package.loaded["winter.gifts"] = nil
   local GTest = require("winter.gifts")
   GTest.mods = { [0] = { kind = "lich", h = hl, on = { 1, 1, 1, 1 }, limit = 4 } }
   local hdFb = GTest.hudData(0)
   assert(hdFb and hdFb.hero and hdFb.hero.vitalMana, "G.hudData must return vitalMana")
   local vmFb = hdFb.hero.vitalMana
   assert(vmFb.current == 1445 and vmFb.spellCost == 217 and vmFb.ultCost == 361,
    "G.hudData fallback must compute spellCost=217 and ultCost=361 at 1445/2000 (got " .. tostring(vmFb.current) .. ", " .. tostring(vmFb.spellCost) .. ", " .. tostring(vmFb.ultCost) .. ")")
   local byNameFb = {}
   for _, a in ipairs(vmFb.abilities) do byNameFb[a.name] = a end
   assert(byNameFb.lich_frost_nova and byNameFb.lich_frost_nova.cost == 217, "G.hudData fallback nova cost must be 217")
   assert(byNameFb.lich_chain_frost and byNameFb.lich_chain_frost.cost == 361, "G.hudData fallback chain frost cost must be 361")
   assert(byNameFb.wc_orbit and byNameFb.wc_orbit.cost == 361, "G.hudData fallback wc_orbit cost must be 361")
   hl:AddNewModifier(hl, nil, "modifier_wc_orbit", { duration = -1 })
   local hdOrb = GTest.hudData(0)
   local orbCostActive = nil
   for _, a in ipairs(hdOrb.hero.vitalMana.abilities) do if a.name == "wc_orbit" then orbCostActive = a.cost end end
   assert(orbCostActive == 0, "G.hudData fallback active-orbit wc_orbit cost must be 0 (got " .. tostring(orbCostActive) .. ")")
   hl:RemoveModifierByName("modifier_wc_orbit")
   -- Primary production lookup path through R.modules.lich.computeAbilityCosts
   rosterStub.modules.lich.computeAbilityCosts = I.computeAbilityCosts
   local hdPri = GTest.hudData(0)
   local byNamePri = {}
   for _, a in ipairs(hdPri.hero.vitalMana.abilities) do byNamePri[a.name] = a end
   assert(hdPri.hero.vitalMana.spellCost == 217 and hdPri.hero.vitalMana.ultCost == 361)
   assert(byNamePri.lich_frost_nova.cost == 217 and byNamePri.lich_chain_frost.cost == 361 and byNamePri.wc_orbit.cost == 361)
   -- Restore
   hl._abilityList = savedAbilityList
   orb._level = savedOrbLevel; orb._manaCost = savedOrbMana; cf._manaCost = savedCfMana; nova._manaCost = savedNovaMana
   package.loaded["winter.gifts"] = savedGMod
   package.loaded["winter.third"] = savedThirdMod
   package.loaded["winter.second"] = savedSecondMod
   package.loaded["winter.pack"] = savedPackMod
   package.loaded["winter.mode_cfg"] = savedModeMod
   package.loaded["winter.boss_immunity"] = savedBossMod
   package.loaded["winter.roster"] = savedRosterG
   -- Reverse callback order regression: wc_orbit:OnSpellStart() BEFORE I.cast() MUST still charge 25% (1445 -> 361 -> 1084),
   -- clear initialChargePending, and leave subsequent active-orbit repeat jumps at 0 cost!
   hl._baseMaxMana = 2000; hl._maxMana = 2000; hl._mana = 1445; hl._hp = 1445
   bmTmp._maxMana = 2000; bmTmp._vital = 1445; bmTmp._syncedHp = 1445; bmTmp._syncedMana = 1445; bmTmp._hpComp = 0; bmTmp._lastCast = nil
   orb._wcLastChargedAt = nil
   hl.wcOrbit = nil
   orb._cursorTarget = orbitTarget
   orb._level = 1; orb._manaCost = 180
   orb:OnSpellStart()
   assert(hl.wcOrbit and hl.wcOrbit.initialChargePending == true and hl:HasModifier("modifier_wc_orbit"),
    "Reverse-order wc_orbit:OnSpellStart() must set initialChargePending=true before attaching modifier_wc_orbit")
   assert(I.getBaseManaCost(orb) > 0, "Pending initial wc_orbit cast must report positive base mana cost")
   local okPend, costPend = I.canAffordAbility(hl, orb, 0)
   assert(okPend == true and costPend == 361, "Pending initial wc_orbit cast at 1445 must cost 361 (got " .. tostring(costPend) .. ")")
   local revCastOk = I.cast(ml, { unit = hl, ability = orb }, hl, { 1, 1, 1, 1 })
   assert(revCastOk == true, "Reverse-order I.cast(wc_orbit) must succeed and charge Vital Mana")
   assert(math.abs(bmTmp._vital - 1084) < 0.01 and hl:GetHealth() == 1084,
    "Reverse-order wc_orbit initial cast must deduct 361 (1445 -> 1084), got vital=" .. tostring(bmTmp._vital) .. ", hp=" .. tostring(hl:GetHealth()))
   assert(hl.wcOrbit and hl.wcOrbit.initialChargePending == false, "I.cast must clear initialChargePending after charging")
   assert(I.getBaseManaCost(orb) == 0, "Active-orbit repeat jump after initialChargePending cleared must have 0 base mana cost")
   local okRep, costRep = I.canAffordAbility(hl, orb, 0)
   assert(okRep == true and costRep == 0, "Active-orbit repeat jump must cost 0 (got " .. tostring(costRep) .. ")")
   I.cast(ml, { unit = hl, ability = orb }, hl, { 1, 1, 1, 1 })
   assert(math.abs(bmTmp._vital - 1084) < 0.01 and hl:GetHealth() == 1084,
    "Active-orbit repeat jump must spend 0 Vital Mana")
   secondLich.finish(hl)
   stepTimers(now + 0.1)
   -- Normal callback order regression: I.cast() BEFORE wc_orbit:OnSpellStart() charges once, sets initialChargePending=false, repeat costs 0
   hl._mana = 1445; hl._hp = 1445
   bmTmp._vital = 1445; bmTmp._syncedHp = 1445; bmTmp._syncedMana = 1445; bmTmp._lastCast = nil
   orb._wcLastChargedAt = nil
   local normCastOk = I.cast(ml, { unit = hl, ability = orb }, hl, { 1, 1, 1, 1 })
   assert(normCastOk == true and math.abs(bmTmp._vital - 1084) < 0.01 and hl:GetHealth() == 1084)
   orb:OnSpellStart()
   assert(hl.wcOrbit and hl.wcOrbit.initialChargePending == false,
    "Normal-order wc_orbit:OnSpellStart() must see already-charged cast and keep initialChargePending=false")
   assert(I.getBaseManaCost(orb) == 0, "Active-orbit repeat jump in normal order must cost 0")
   I.cast(ml, { unit = hl, ability = orb }, hl, { 1, 1, 1, 1 })
   assert(math.abs(bmTmp._vital - 1084) < 0.01 and hl:GetHealth() == 1084)
   secondLich.finish(hl)
   stepTimers(now + 0.1)
   hl._baseMaxMana = 1000; hl._maxMana = 1000; hl._mana = 1000
   bmTmp._maxMana = 1000; bmTmp._vital = 1000; bmTmp._syncedHp = 1000; bmTmp._syncedMana = 1000; bmTmp._hpComp = 0
  end
  hl:SetHealth(1000)
  hl:RemoveModifierByName("modifier_wc_blue")
  createdUnits = {}
  projectiles = {}
  orb:OnSpellStart()
  assert(hl.wcOrbit and hl.wcOrbit.orbModel == nil and #createdUnits == 0, "wc_orbit must NOT spawn homemade npc_wc_ball")
  assert(hl:HasModifier("modifier_wc_lich_orbit"), "wc_orbit must attach modifier_wc_lich_orbit motion controller")
  assert(countActiveFx() == 0, "wc_orbit must NOT stack duplicate particles while projectile is in flight")
  stepTimers(now + 0.02)
  -- Fixed per PKG7_LOCAL_05a049a engine.txt:80: modifier_wc_orbit swaps to tiny_empty.vmdl (no attach_attack1),
  -- so initial Chain Frost launch must pass explicit cast-time vSourceLoc with Source/iSourceAttachment omitted.
  assert(#projectiles == 1 and projectiles[1].vSourceLoc ~= nil and projectiles[1].Source == nil and projectiles[1].iSourceAttachment == nil,
   "Initial Chain Frost flight must use explicit vSourceLoc without Source/iSourceAttachment (tiny_empty.vmdl lacks attach_attack1)")
  local deathPos = makeVec(240, 60, 0)
  orbitTarget:SetAbsOrigin(deathPos)
  orbitTarget._alive = false
  stepTimers(now + 0.05)
  assert(hl.wcOrbit and hl.wcOrbit.target == nil and hl.wcOrbit.arrived ~= nil,
   "When orbit target dies, Lich must keep orbiting around lastCenter awaiting manual jump")
  assert(hl.wcOrbit.orbFx ~= nil and activeFx[hl.wcOrbit.orbFx] == "particles/units/heroes/hero_lich/lich_chain_frost.vpcf",
   "Orbit must render complete composite lich_chain_frost.vpcf orb")
  assert(hl.wcOrbit.targetMarker == nil, "Dead target must NOT hold a target marker particle")
  assert((hl.wcOrbit.lastCenter - deathPos):Length2D() < 1 or (hl.wcOrbit.lastCenter - makeVec(120, 0, 0)):Length2D() < 1)
  secondLich.finish(hl)
  assert(hl.wcOrbit == nil and not hl:HasModifier("modifier_wc_lich_orbit"), "L.finish must clear wcOrbit and remove modifier_wc_lich_orbit")
  stepTimers(now + 0.1)
  assert(countActiveFx() == 0 and countActiveTimers() == 0 and #doubleCutFx == 0,
   "After Lich orbit finish: 0 active FX, 0 timers, 0 double-destroys")
  -- Living target orbit attaches composite frostbound marker to target
  local liveOrbTarget = makeUnit("npc_dota_creep_badguys_melee", makeVec(120, 0, 0), { team = 3, hp = 900, maxHp = 900, isHero = false, winterFoe = true })
  orb._cursorTarget = liveOrbTarget
  orb:OnSpellStart()
  stepTimers(now + 0.3)
  assert(hl.wcOrbit and hl.wcOrbit.orbFx ~= nil and hl.wcOrbit.targetMarker ~= nil, "Living orbit target must attach composite orb & marker")
  assert(activeFx[hl.wcOrbit.targetMarker] == "particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker.vpcf",
   "Living orbit target must use composite lich_chain_frost_frostbound_marker.vpcf")
  secondLich.finish(hl)
  stepTimers(now + 0.1)
  assert(countActiveFx() == 0 and countActiveTimers() == 0 and #doubleCutFx == 0)

  -- 4. second.lua ExecuteOrderFilter B-M3/B-M4 regressions:
  --    blocks unaffordable VECTOR_TARGET_POSITION & CAST_POSITION, emits message= (not text=),
  --    allows CAST_TOGGLE_AUTO, and does NOT block controlled non-Lich summons!
  do
   local entMap = {}
   local function regEnt(obj)
    if not obj._entId then
     nextEntIdx = nextEntIdx + 1
     obj._entId = nextEntIdx
     if not obj.entindex then obj.entindex = function(s) return s._entId end end
    end
    entMap[obj:entindex()] = obj
    return obj:entindex()
   end
   _G.EntIndexToHScript = function(idx) return entMap[idx] end
   _G.DOTA_UNIT_ORDER_ATTACK_TARGET = 4
   _G.DOTA_UNIT_ORDER_CAST_POSITION = 5
   _G.DOTA_UNIT_ORDER_CAST_TARGET = 6
   _G.DOTA_UNIT_ORDER_CAST_TARGET_TREE = 7
   _G.DOTA_UNIT_ORDER_CAST_NO_TARGET = 8
   _G.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO = 20
   _G.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION = 30
   _G.LUA_MODIFIER_MOTION_NONE = 0

   package.loaded["winter.second_pudge"] = { tick = function() end, empty = function() end, cleanup = function() end }
   package.loaded["winter.second_lycan"] = { onAttackOrder = function() end, own = function() return false end }
   package.loaded["winter.second_drow"] = { bonus = function() return 0 end, mode = function() end, cleanup = function() end }
   package.loaded["winter.partners"] = { precache = function() end }
   package.loaded["winter.roster"] = {
    bossOrder = function() return false end,
    steer = function() return false end,
    modules = { lich = I },
   }
   local filterOrder = nil
   local mockMode = { SetExecuteOrderFilter = function(_, fn) filterOrder = fn end }
   hl:AddNewModifier(hl, nil, "modifier_wc_blue", { duration = -1 })
   hl:SetHealth(100) -- < 120 flat item_dagon cost, while regular spell costs 15 (affordable!)
   ml.kind = "lich"
   ml.on = { 1, 1, 1, 1 }
   package.loaded["winter.gifts"] = { mods = { [0] = ml } }
   package.loaded["winter.second"] = nil
   local Second = require("winter.second")
   Second.init(mockMode)
   assert(type(filterOrder) == "function", "Second.init must register ExecuteOrderFilter")

   local summon = makeUnit("npc_dota_creep_goodguys_melee", makeVec(50, 0, 0), { team = 2, isHero = false, playerId = 0 })
   local summonAb = makeAbility("neutral_spell", { caster = summon, manaCost = 0 })
   local summonNilCasterAb = makeAbility("neutral_spell_no_caster", { caster = nil, manaCost = 0 })
   local lichId = regEnt(hl)
   local summonId = regEnt(summon)
   local novaId = regEnt(nova)
   local snowId = regEnt(snow)
   local itemAbId = regEnt(itemAb)
   local summonAbId = regEnt(summonAb)
   local summonNilCasterAbId = regEnt(summonNilCasterAb)

   -- Affordable regular spell at 100 current Vital Mana (15 <= 100) -> allowed!
   feedbackEvents = {}
   local okNovaOrder = filterOrder(nil, {
    issuer_player_id_const = 0,
    order_type = DOTA_UNIT_ORDER_CAST_POSITION,
    entindex_ability = novaId,
    units = { [0] = lichId },
   })
   assert(okNovaOrder == true and #feedbackEvents == 0, "Regular spell at 100 current Vital Mana (cost=15) must be allowed")

   -- Unaffordable VECTOR_TARGET_POSITION on Lich's item (120 > 100) -> blocked + message= (not text=), no wcVector pollution
   feedbackEvents = {}
   hl.wcVectors = nil
   hl.wcVector = nil
   local vecRes = filterOrder(nil, {
    issuer_player_id_const = 0,
    order_type = DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION,
    entindex_ability = itemAbId,
    units = { [0] = lichId },
    position_x = 300,
    position_y = 200,
    position_z = 0,
   })
   assert(vecRes == false, "Unaffordable VECTOR_TARGET_POSITION on Lich must be blocked")
   assert(hl.wcVectors == nil and hl.wcVector == nil, "Blocked vector order must not store wcVectors/wcVector")
   assert(#feedbackEvents == 1 and feedbackEvents[1].event == "wc_ui_feedback", "Blocked vector order must emit wc_ui_feedback")
   local vp = feedbackEvents[1].payload
   assert(vp.ok == 0 and vp.category == "vital_mana" and vp.reason == "not_enough_vital_mana" and vp.cost == 120,
    "Blocked vector order feedback must include ok=0, category='vital_mana', reason, cost=120")
   assert(vp.message == "Недостаточно жизненной маны" and vp.text == nil,
    "Blocked vector order feedback must send message= (not text=)")

   -- Unaffordable CAST_POSITION on Lich (item_dagon 120 > 100) -> blocked + message= (not text=)
   feedbackEvents = {}
   local posRes = filterOrder(nil, {
    issuer_player_id_const = 0,
    order_type = DOTA_UNIT_ORDER_CAST_POSITION,
    entindex_ability = itemAbId,
    units = { [0] = lichId },
   })
   assert(posRes == false and #feedbackEvents == 1 and feedbackEvents[1].payload.message ~= nil and feedbackEvents[1].payload.text == nil,
    "Unaffordable CAST_POSITION on Lich must be blocked and emit message= (not text=)")

   -- Free CAST_TOGGLE_AUTO on Lich -> NEVER blocked even when HP < cost
   feedbackEvents = {}
   local autoRes = filterOrder(nil, {
    issuer_player_id_const = 0,
    order_type = DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO,
    entindex_ability = novaId,
    units = { [0] = lichId },
   })
   assert(autoRes == true and #feedbackEvents == 0, "CAST_TOGGLE_AUTO must never be blocked by Vital Mana")

   -- Controlled non-Lich summon orders -> NEVER blocked (both explicit caster~=Lich even in mixed selection, and nil caster with summon-only units)
   feedbackEvents = {}
   for _, ot in ipairs({
    DOTA_UNIT_ORDER_CAST_TARGET,
    DOTA_UNIT_ORDER_CAST_NO_TARGET,
    DOTA_UNIT_ORDER_CAST_POSITION,
    DOTA_UNIT_ORDER_CAST_TARGET_TREE,
    DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION,
   }) do
    local sRes1 = filterOrder(nil, {
     issuer_player_id_const = 0,
     order_type = ot,
     entindex_ability = summonAbId,
     units = { [0] = summonId, [1] = lichId },
    })
    assert(sRes1 == true, "Summon order with caster~=Lich must NOT be blocked (ot=" .. tostring(ot) .. ")")
    local sRes2 = filterOrder(nil, {
     issuer_player_id_const = 0,
     order_type = ot,
     entindex_ability = summonNilCasterAbId,
     units = { [0] = summonId },
    })
    assert(sRes2 == true, "Summon-only order with nil caster must NOT be blocked (ot=" .. tostring(ot) .. ")")
   end
   assert(#feedbackEvents == 0, "Summon orders must emit 0 vital mana errors")
   hl:RemoveModifierByName("modifier_wc_blue")
  end
 end

 print("[WC] Faceless Void & Lich R7 regression tests passed (MK precache, G2 no-op, cleanup, Reverse-Huskar Vital Mana, OVERRIDE_ABILITY_SPECIAL, mana-only restoration, Chen/CG/Potions, wc_snow refund, native wc_orbit)")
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
 for k, v in pairs(savedG) do
  _G[k] = v
 end
 for k in pairs(package.loaded) do
  if savedLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(savedLoaded) do
  package.loaded[k] = v
 end

 if not ok then error(err, 0) end
end

return { run = run }
