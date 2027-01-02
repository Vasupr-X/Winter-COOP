-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Package 6 Track 6A-4:
-- Io Empathy Design Reversal (Package 6 §6):
--   1. Unconfirmed positive effects never split (Glimmer Cape, Solar Crest, Bloodlust, Healing Salve, Pavise,
--      Force Staff, Io Overcharge, Lotus Orb, Crimson Guard, Medallion addition, self/aura/arbitrary ally buff)
--   2. Single-target negative debuff splits (70/15/15 duration); AoE / aura negative debuffs do NOT split
--   3. Enemy single-target, AoE, and DoT damage (including fractional ticks & enemy HPLOSS) split 70/15/15
--   4. Lycan Frenzy friendly attack on linked ally splits 70/15/15 (both linked and unlinked Lycan)
--   5. Sven friendly Storm Hammer bounce on linked ally splits 70/15/15
--   6. Genuine self-damage (Pudge Rot / Centaur / Techies Blast Off without HPLOSS) splits 70/15/15
--   7. Batrider wc_fire HP cost (real F.tick with HPLOSS AND omitted-HPLOSS safeguard) does NOT split
--   8. Armlet / Soul Ring self + DOTA_DAMAGE_FLAG_HPLOSS, wcHpCostDepth, REFLECTION, nil attacker do NOT split
--   9. Brewmaster staggerTick + Matryoshka Spirit Shell lethal save: zero double-split, zero ghost damage
--  10. Lich Vital Mana SetHealth & Techies HP-for-gold SetHealth: zero Empathy trigger
--  11. Zero recursion / zero infinite loop when Io or linked allies take split damage (+ error recovery)
-- Exposes: return { run = function() ... end } and supports direct CLI execution.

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
 local now = 200.0
 local nextEntIdx = 1
 local nextFxId = 1
 local entMap = {}
 local allUnits = {}
 local timers = {}
 local damageLog = {}
 local damageFilterCalls = 0
 local filterPipeline = nil
 local throwInApplyDamage = false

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
  function mod:IncrementStackCount() self._stacks = self._stacks + 1 end
  function mod:GetRemainingTime() return self._duration end
  function mod:SetDuration(d) self._duration = d end
  function mod:Destroy()
   if self._null then return end
   if self._parent and self._parent._mods[self._name] == self then
    self._parent._mods[self._name] = nil
   end
   self._null = true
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
   _cdRem = 0,
   _mana = opts.mana or 0,
   _hidden = opts.hidden or false,
   _activated = true,
   _toggle = opts.toggle or false,
   _caster = opts.caster,
   _cursorTarget = opts.cursorTarget,
   _behavior = opts.behavior or 0,
   _null = false,
   BaseClass = {
    GetCooldown = function() return opts.cd or 0 end,
    GetManaCost = function() return opts.mana or 0 end,
    GetCastRange = function() return opts.castRange or 1000 end,
   },
  }
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCooldown() return self._cd end
  function ab:GetManaCost() return self._mana end
  function ab:GetCooldownTimeRemaining() return self._cdRem end
  function ab:IsCooldownReady() return self._cdRem <= 0 end
  function ab:StartCooldown(d) self._cdRem = d end
  function ab:EndCooldown() self._cdRem = 0 end
  function ab:GetCastRange() return opts.castRange or 1000 end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(h) self._hidden = h end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(a) self._activated = a end
  function ab:GetBehaviorInt() return self._behavior end
  function ab:GetToggleState() return self._toggle end
  function ab:ToggleAbility() self._toggle = not self._toggle end
  function ab:IsItem() return opts.isItem == true end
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
   _pos = pos or makeVec(0, 0, 0),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or opts.hp or 1000,
   _alive = (opts.alive ~= false),
   _null = false,
   _invuln = opts.invuln or false,
   _outOfGame = opts.outOfGame or false,
   _isHero = (opts.isHero ~= false),
   _isIllusion = opts.isIllusion or false,
   _passivesOff = opts.passivesOff or false,
   _shard = opts.shard or false,
   _scepter = opts.scepter or false,
   _mods = {},
   _abilities = {},
   _addedMods = {},
   winterFoe = opts.winterFoe or false,
  }
  entMap[idx] = u
  allUnits[#allUnits + 1] = u
  function u:entindex() return self._idx end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return opts.pid or 0 end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = p end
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
  function u:PassivesDisabled() return self._passivesOff end
  function u:HasShard() return self._shard end
  function u:HasScepter() return self._scepter end
  function u:SetOwner() end
  function u:SetControllableByPlayer() end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:AddNoDraw() end
  function u:RemoveNoDraw() end
  function u:EmitSound() end
  function u:ForceKill() self._hp = 0; self._alive = false end
  function u:HasModifier(n) return self._mods[n] ~= nil end
  function u:FindModifierByName(n) return self._mods[n] end
  function u:GetAbilityByIndex(i) return self._abilities["__slot_" .. tostring(i)] end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:AddAbility(n, lvl, specials, aopts)
   local ao = aopts or {}
   ao.caster = self
   local ab = makeAbility(n, lvl or 1, specials, ao)
   self._abilities[n] = ab
   return ab
  end
  function u:SwapAbilities() end
  function u:AddNewModifier(caster, ability, n, kv)
   local mod = makeMod(n, self, caster, ability, kv)
   self._mods[n] = mod
   self._addedMods[#self._addedMods + 1] = { name = n, duration = mod._duration, caster = caster, ability = ability }
   return mod
  end
  function u:RemoveModifierByName(n)
   if self._mods[n] then self._mods[n]:Destroy() end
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
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.EntIndexToHScript = function(idx) return entMap[idx] end
 _G.DoUniqueString = function(p) nextFxId = nextFxId + 1; return (p or "u") .. "_" .. tostring(nextFxId) end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 0) end
 _G.FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(p) end
 _G.LinkLuaModifier = function() end
 _G.UTIL_Remove = function(o) if o then o._null = true end end
 _G.CreateUnitByName = function(name, pos, _, owner, _, team)
  local u = makeUnit(name, team or 2, pos, { isHero = false, hp = 1000, maxHp = 1000 })
  u._owner = owner
  return u
 end
 _G.FindUnitsInRadius = function(team, pos, _, radius, targetTeam)
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() and not u:IsNull() then
    local teamOk = (targetTeam == 3) or (targetTeam == 2 and u:GetTeamNumber() ~= team) or (targetTeam == 1 and u:GetTeamNumber() == team)
    local d = (u:GetAbsOrigin() - pos):Length2D()
    if teamOk and (radius <= 0 or radius >= 99999 or d <= radius) then out[#out + 1] = u end
   end
  end
  return out
 end
 _G.ParticleManager = {
  CreateParticle = function() nextFxId = nextFxId + 1; return nextFxId end,
  SetParticleControl = function() end,
  DestroyParticle = function() end,
  ReleaseParticleIndex = function() end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
 }

 -- Enums matching Source 2 constants used in support.lua / io_r7.lua
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.LUA_MODIFIER_MOTION_VERTICAL = 2
 _G.LUA_MODIFIER_MOTION_BOTH = 3
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PURE = 4
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 32
 _G.DOTA_DAMAGE_FLAG_NON_LETHAL = 128
 _G.DOTA_DAMAGE_FLAG_REFLECTION = 256
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL = 512
 _G.DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS = 1024
 _G.DOTA_ABILITY_BEHAVIOR_HIDDEN = 1
 _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
 _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
 _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
 _G.DOTA_ABILITY_BEHAVIOR_AOE = 32
 _G.DOTA_ABILITY_BEHAVIOR_AURA = 512
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 2048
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
 _G.MODIFIER_STATE_OUT_OF_GAME = 1
 _G.MODIFIER_STATE_INVULNERABLE = 2
 _G.MODIFIER_STATE_STUNNED = 3
 _G.MODIFIER_STATE_UNSELECTABLE = 4
 _G.MODIFIER_STATE_ROOTED = 5
 _G.MODIFIER_STATE_DISARMED = 6
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 7
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 8

 _G.ApplyDamage = function(tbl)
  local ft = {
   entindex_victim_const = tbl.victim and tbl.victim:entindex() or 0,
   entindex_attacker_const = tbl.attacker and tbl.attacker:entindex() or 0,
   entindex_inflictor_const = tbl.ability and 0 or 0,
   victim = tbl.victim,
   attacker = tbl.attacker,
   ability = tbl.ability,
   inflictor = tbl.inflictor or tbl.ability,
   damage = tonumber(tbl.damage) or 0,
   damage_type = tbl.damage_type,
   damagetype_const = tbl.damage_type,
   damage_flags = tonumber(tbl.damage_flags) or 0,
  }
  if throwInApplyDamage then
   error("simulated ApplyDamage error")
  end
  if filterPipeline then
   damageFilterCalls = damageFilterCalls + 1
   local allow = filterPipeline(ft)
   if allow == false then
    damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, damage = 0, blocked = true, flags = ft.damage_flags }
    return 0
   end
  end
  local dealt = tonumber(ft.damage) or 0
  damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, damage = dealt, damage_type = tbl.damage_type, blocked = false, flags = ft.damage_flags, ability = tbl.ability }
  if tbl.victim and tbl.victim:IsAlive() then
   local nextHp = tbl.victim:GetHealth() - dealt
   if nextHp <= 0 and math.floor((ft.damage_flags or 0) / _G.DOTA_DAMAGE_FLAG_NON_LETHAL) % 2 == 1 then
    nextHp = 1
   end
   tbl.victim:SetHealth(nextHp)
  end
  return dealt
 end

 package.loaded["winter.wardrobe"] = { refreshIo = function() end, hide = function() end }
 package.loaded["winter.trace"] = {
  event = function() end, log = function() end,
  particleCreate = function() end, particlePop = function() end, particleDestroy = function() end,
  entityCreate = function() end, entityRemove = function() end,
 }

 local X
 X = {
  epoch = 1,
  fx = {},
  log = function() end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  particle = function() return ParticleManager:CreateParticle() end,
  pop = function() end,
  cut = function() end,
  remove = function(o) UTIL_Remove(o) end,
  timer = function(h, delay, f, finish)
   local name = DoUniqueString("wc_t")
   timers[name] = { name = name, fn = f, finish = finish, h = h, nextAt = now + (delay or 0), active = true }
  end,
  all = function(h, p, r, both)
   return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r, both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY)
  end,
  hurt = function(h, a, u, n) return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n }) end,
  release = function(_, m) if m and not m:IsNull() then m:Destroy() end end,
  safe = function(_, _, q) return q end,
  arc = function() end,
 }

 local R = {
  X = X,
  C = require("winter.roster_cfg"),
  modules = {},
  spells = {},
  mods = {},
 }
 function R.mod(name, props, state)
  local k = "modifier_wc_" .. name
  local b = class({})
  _G[k] = b
  R.mods[k] = b
  function b:IsPurgable() return false end
  function b:DeclareFunctions() return props or {} end
  function b:CheckState() return state or {} end
  return b
 end
 function R.buff(h, u, key, d, a) return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d }) end
 function R.val(a, k, f) local n = a and a:GetSpecialValueFor(k) or 0; return n > 0 and n or f end
 function R.allies(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r, true)) do
   if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber() == h:GetTeamNumber() then fn(u) end
  end
 end
 function R.line() return X.particle() end
 function R.skill(key, base, cast)
  local cl = class({})
  cl._cast = cast
  _G["wc_" .. key] = cl
  R.spells[key] = base
  return cl
 end
 function R.swap(m, key, on)
  local h = m.h
  local ab = h:FindAbilityByName("wc_" .. key)
  if on and not ab then ab = h:AddAbility("wc_" .. key) end
  if ab then ab:SetHidden(not on) end
  return ab
 end

 -- Fresh loads
 for _, mn in ipairs({ "winter.io_r7", "winter.support" }) do
  package.loaded[mn] = nil
 end
 local IoR7 = require("winter.io_r7")
 require("winter.support")(R)
 local I = R.modules.wisp
 local B = R.modules.brewmaster
 local F = R.modules.batrider
 assert(I and B and F and IoR7.classifyModifier, "Required modules/functions missing")

 local function stepTimers(targetNow)
  local guard = 0
  while guard < 200 do
   guard = guard + 1
   local earliest = nil
   for _, t in pairs(timers) do
    if t.active and t.nextAt <= targetNow then
     if not earliest or t.nextAt < earliest.nextAt then earliest = t end
    end
   end
   if not earliest then break end
   now = earliest.nextAt
   local nxt = earliest.fn()
   if nxt then earliest.nextAt = now + nxt else earliest.active = false; if earliest.finish then earliest.finish() end end
  end
  now = targetNow
 end

 local function resetScene(linksCount)
  now = 200.0
  entMap = {}
  allUnits = {}
  timers = {}
  damageLog = {}
  damageFilterCalls = 0
  filterPipeline = nil
  throwInApplyDamage = false
  IoR7.clearPortals()
  IoR7.empathyGuard = false
  IoR7.empathyDepth = 0
  IoR7.empathyModGuard = false
  IoR7.damageFilterInstalled = false

  local ioH = makeUnit("npc_dota_hero_wisp", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { hp = 2000, maxHp = 2000 })
  ioH:AddAbility("wisp_tether", 4)
  ioH:AddAbility("wisp_overcharge", 4)
  local a1 = makeUnit("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, makeVec(100, 0, 0), { hp = 2000, maxHp = 2000 })
  local a2 = makeUnit("npc_dota_hero_lycan", DOTA_TEAM_GOODGUYS, makeVec(150, 0, 0), { hp = 2000, maxHp = 2000 })
  local a3 = makeUnit("npc_dota_hero_pudge", DOTA_TEAM_GOODGUYS, makeVec(200, 0, 0), { hp = 2000, maxHp = 2000 })
  local unlinked = makeUnit("npc_dota_hero_chen", DOTA_TEAM_GOODGUYS, makeVec(300, 0, 0), { hp = 2000, maxHp = 2000 })
  local enemy = makeUnit("npc_dota_hero_axe", DOTA_TEAM_BADGUYS, makeVec(400, 0, 0), { hp = 2000, maxHp = 2000, winterFoe = true })
  local links = {}
  if (linksCount or 3) >= 1 then links[a1] = 1 end
  if (linksCount or 3) >= 2 then links[a2] = 2 end
  if (linksCount or 3) >= 3 then links[a3] = 3 end
  local im = { h = ioH, kind = "wisp", on = { 1, 0, 1, 0 }, links = links, linksExit = {} }
  ioH._mods.modifier_winter_gifts = im
  I.sync(im, nil, ioH, im.on)
  -- Wire single-pass Empathy filter pipeline by default
  filterPipeline = function(ft)
   I.filterDamage(im, ft)
   return true
  end
  return ioH, im, a1, a2, a3, unlinked, enemy
 end

 -- =========================================================================
 -- 1. Untargeted effects are not split (0% propagated!)
 -- =========================================================================
 do
  local ioH, im, a1, a2, a3 = resetScene(3)
  local positiveCases = {
   { name = "modifier_item_glimmer_cape_fade", dur = 5.0, caster = a2 },
   { name = "modifier_item_solar_crest_armor_addition", dur = 8.0, caster = a2 },
   { name = "modifier_ogre_magi_bloodlust", dur = 30.0, caster = a2 },
   { name = "modifier_flask_healing", dur = 13.0, caster = a2 },
   { name = "modifier_item_pavise_shield", dur = 8.0, caster = a2 },
   { name = "modifier_item_force_staff_active", dur = 3.0, caster = a2 },
   { name = "modifier_wisp_overcharge", dur = 8.0, caster = ioH },
   { name = "modifier_item_lotus_orb_active", dur = 6.0, caster = a2 },
   { name = "modifier_item_crimson_guard_extra", dur = 12.0, caster = a2 },
   { name = "modifier_item_medallion_of_courage_armor_addition", dur = 7.0, caster = a2 },
   { name = "modifier_custom_ally_buff", dur = 10.0, caster = a2 },
   { name = "modifier_abaddon_aphotic_shield", dur = 15.0, caster = a2 },
   -- Even if caster were somehow enemy or self, positive items/buffs stay blocked!
   { name = "modifier_item_glimmer_cape_fade", dur = 5.0, caster = a1 },
   { name = "modifier_item_pavise_shield", dur = 8.0, caster = makeUnit("enemy_rubick", DOTA_TEAM_BADGUYS, makeVec(500, 0, 0)) },
   { name = "modifier_ogre_magi_bloodlust", dur = 30.0, caster = makeUnit("enemy_ogre", DOTA_TEAM_BADGUYS, makeVec(500, 0, 0)) },
  }
  for _, c in ipairs(positiveCases) do
   local okCls = IoR7.classifyModifier(c.name, c.dur, { sameTeam = (c.caster:GetTeamNumber() == a1:GetTeamNumber()), isSelf = (c.caster == a1) })
   assert(okCls == false, "classifyModifier must reject positive effect: " .. c.name)
   local ft = { parent = a1, caster = c.caster, name_const = c.name, duration = c.dur }
   local allow, plan = I.filterModifierGained(im, ft)
   assert(allow == true and plan == nil and ft.duration == c.dur, "Unconfirmed positive effect must not split: " .. c.name)
   assert(ioH._mods[c.name] == nil and a2._mods[c.name] == nil and a3._mods[c.name] == nil, "0% propagated for positive effect: " .. c.name)
  end
  do
   local ab={IsNull=function() return false end,GetBehaviorInt=function() return 8 end,GetCursorTarget=function() return a1 end}
   local name="modifier_ogre_magi_bloodlust"
   local buff={parent=a1,caster=a2,ability=ab,name_const=name,duration=20}
   local _,plan=I.filterModifierGained(im,buff)
   assert(plan and plan.applied and math.abs(buff.duration-15)<.001)
   assert(ioH._mods[name]._duration==3 and a2._mods[name]._duration==1 and a3._mods[name]._duration==1)
   assert(ioH._mods[name]._caster==a2 and ioH._mods[name]._ability==ab)
   for _,bad in ipairs({{parent=a3},{isAura=true},{isAoeSecondary=true}}) do
    local f={parent=a1,caster=a2,ability=ab,name_const=name,duration=20}
    for k,v in pairs(bad) do f[k]=v end
    local _,reject=I.filterModifierGained(im,f)
    assert(not reject and f.duration==20)
   end
  end
  -- Also reject explicit isBuff=true / isDebuff=false even on enemy caster!
  local enemy = makeUnit("enemy_caster", DOTA_TEAM_BADGUYS, makeVec(400, 0, 0))
  local ftBuffFlag = { parent = a1, caster = enemy, name_const = "modifier_oracle_purifying_flames", duration = 9.0, isBuff = true }
  local _, pBuff = I.filterModifierGained(im, ftBuffFlag)
  assert(pBuff == nil and ftBuffFlag.duration == 9.0, "isBuff=true must NEVER split")
  local ftNotDebuff = { parent = a1, caster = enemy, name_const = "modifier_custom_neutral", duration = 5.0, isDebuff = false }
  local _, pND = I.filterModifierGained(im, ftNotDebuff)
  assert(pND == nil and ftNotDebuff.duration == 5.0, "isDebuff=false must NEVER split")
  -- Positive effect must NOT burn dedup key in m._empathyModFrame!
  assert(im._empathyModFrame == nil or next(im._empathyModFrame) == nil, "Blocked positive effects must not pollute dedup table")
 end

 -- =========================================================================
 -- 2. Single-target negative debuff splits (70/15/15); AoE & aura debuffs do NOT
 -- =========================================================================
 do
  local ioH, im, a1, a2, a3, _, enemy = resetScene(3)
  local unitTargetAb = makeAbility("vengefulspirit_magic_missile", 4, {}, { behavior = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET })
  local ftStun = { parent = a1, caster = enemy, ability = unitTargetAb, name_const = "modifier_stunned", duration = 10.0 }
  local allow, plan = I.filterModifierGained(im, ftStun)
  assert(allow == true and plan and plan.applied == true, "Single-target enemy stun must split")
  assert(approx(ftStun.duration, 7.5), "a1 keeps 7.5s (70%+5%)")
  assert(ioH._mods.modifier_stunned and approx(ioH._mods.modifier_stunned._duration, 1.5), "Io gets 1.5s")
  assert(a2._mods.modifier_stunned and approx(a2._mods.modifier_stunned._duration, 0.5), "a2 gets 0.5s")
  assert(a3._mods.modifier_stunned and approx(a3._mods.modifier_stunned._duration, 0.5), "a3 gets 0.5s")

  -- Negative item debuff splits cleanly
  local ftOrchid = { parent = a1, caster = enemy, ability = unitTargetAb, name_const = "modifier_item_orchid_malevolence_debuff", duration = 5.0 }
  local _, pOrch = I.filterModifierGained(im, ftOrchid)
  assert(pOrch and pOrch.applied == true and approx(ftOrchid.duration, 3.75), "Negative single-target item debuff must split")

  -- AoE & Aura negative debuffs must NOT split as modifiers
  local aoeAb = makeAbility("enigma_black_hole", 3, {}, { behavior = DOTA_ABILITY_BEHAVIOR_AOE + DOTA_ABILITY_BEHAVIOR_POINT })
  local auraAb = makeAbility("necrolyte_heartstopper_aura", 4, {}, { behavior = DOTA_ABILITY_BEHAVIOR_AURA + DOTA_ABILITY_BEHAVIOR_PASSIVE })
  for _, bad in ipairs({
   { parent = a1, caster = enemy, ability = aoeAb, name_const = "modifier_enigma_black_hole_pull", duration = 4.0 },
   { parent = a1, caster = enemy, ability = auraAb, name_const = "modifier_heartstopper_debuff", duration = 4.0 },
   { parent = a1, caster = enemy, name_const = "modifier_radiance_burn_aura", duration = 4.0 },
   { parent = a1, caster = enemy, name_const = "modifier_stunned", duration = 4.0, isAura = true },
   { parent = a1, caster = enemy, name_const = "modifier_stunned", duration = 4.0, isAoeSecondary = true },
  }) do
   local orig = bad.duration
   local _, bp = I.filterModifierGained(im, bad)
   assert(bp == nil and bad.duration == orig, "AoE/aura negative debuff must NOT split: " .. bad.name_const)
  end

  -- Same-frame nil-ability AoE debuff dedup: 2nd linked ally does NOT double-split
  local aoe1 = { parent = a1, caster = enemy, name_const = "modifier_slow_generic", duration = 4.0 }
  local aoe2 = { parent = a2, caster = enemy, name_const = "modifier_slow_generic", duration = 4.0 }
  local _, p1 = I.filterModifierGained(im, aoe1)
  local _, p2 = I.filterModifierGained(im, aoe2)
  assert(p1 and p1.applied == true and p2 == nil and aoe2.duration == 4.0, "Same-frame nil-ability debuff must dedup 2nd linked ally")
 end

 -- =========================================================================
 -- 3. Enemy single-target, AoE, and DoT damage split 70/15/15 (incl. 1-link/2-link/3-link)
 -- =========================================================================
 do
  -- 3-link enemy single-target
  local ioH, _, a1, a2, a3, _, enemy = resetScene(3)
  ApplyDamage({ victim = a1, attacker = enemy, damage = 1000, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(approx(a1:GetHealth(), 1250) and approx(ioH:GetHealth(), 1850) and approx(a2:GetHealth(), 1950) and approx(a3:GetHealth(), 1950),
   "3-link enemy hit 1000 must split 750/150/50/50")

  -- 1-link exact conservation (Io + a1 only -> a1 keeps 850, Io takes 150)
  local io1, _, b1, _, _, _, e1 = resetScene(1)
  ApplyDamage({ victim = b1, attacker = e1, damage = 1000, damage_type = DAMAGE_TYPE_MAGICAL })
  assert(approx(b1:GetHealth(), 1150) and approx(io1:GetHealth(), 1850), "1-link hit 1000 must split 850/150")

  -- 2-link exact conservation (Io + a1 + a2 -> 775/150/75)
  local io2, _, c1, c2, _, _, e2 = resetScene(2)
  ApplyDamage({ victim = c1, attacker = e2, damage = 1000, damage_type = DAMAGE_TYPE_MAGICAL })
  assert(approx(c1:GetHealth(), 1225) and approx(io2:GetHealth(), 1850) and approx(c2:GetHealth(), 1925), "2-link hit 1000 must split 775/150/75")

  -- Enemy AoE damage & fractional DoT damage & enemy HPLOSS damage all split!
  local io3, im3, d1, d2, d3, _, e3 = resetScene(3)
  local aoeSpell = makeAbility("jakiro_macropyre", 3, {}, { behavior = DOTA_ABILITY_BEHAVIOR_AOE + DOTA_ABILITY_BEHAVIOR_POINT })
  ApplyDamage({ victim = d1, attacker = e3, ability = aoeSpell, damage = 100, damage_type = DAMAGE_TYPE_MAGICAL })
  assert(approx(d1:GetHealth(), 1925) and approx(io3:GetHealth(), 1985) and approx(d2:GetHealth(), 1995) and approx(d3:GetHealth(), 1995),
   "Enemy AoE damage must split even though AoE modifier does not")
  -- Small fractional DoT tick + enemy HPLOSS tick
  local beforeTotal = io3:GetHealth() + d1:GetHealth() + d2:GetHealth() + d3:GetHealth()
  ApplyDamage({ victim = d2, attacker = e3, damage = 0.8, damage_type = DAMAGE_TYPE_PURE, damage_flags = DOTA_DAMAGE_FLAG_HPLOSS })
  local afterTotal = io3:GetHealth() + d1:GetHealth() + d2:GetHealth() + d3:GetHealth()
  assert(approx(beforeTotal - afterTotal, 0.8) and approx(io3:GetHealth(), 1985 - 0.12), "Enemy fractional HPLOSS DoT must split cleanly")
  assert(im3.empathyDepth == 0 and IoR7.empathyDepth == 0)
 end

 -- =========================================================================
 -- 4. Lycan Frenzy friendly attack on linked ally splits 70/15/15
 -- =========================================================================
 do
  -- Linked Lycan (a2) hits linked Sven (a1) for 400
  local ioH, _, a1, a2, a3 = resetScene(3)
  local frenzyAb = makeAbility("lycan_howl", 4)
  ApplyDamage({ victim = a1, attacker = a2, ability = frenzyAb, damage = 400, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(approx(a1:GetHealth(), 1700), "Sven keeps 300 (75% of 400)")
  assert(approx(ioH:GetHealth(), 1940), "Io takes 60 (15% of 400)")
  assert(approx(a2:GetHealth(), 1980), "Linked Lycan takes 20 (5% redirect share)")
  assert(approx(a3:GetHealth(), 1980), "Pudge takes 20 (5% redirect share)")

  -- Unlinked Lycan hits linked Sven (a1) with 2 links (a1, a3)
  local io2, _, b1, b2, b3 = resetScene(1)
  local im2 = io2:FindModifierByName("modifier_winter_gifts")
  im2.links[b3] = 3
  ApplyDamage({ victim = b1, attacker = b2, ability = frenzyAb, damage = 400, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(approx(b1:GetHealth(), 1690) and approx(io2:GetHealth(), 1940) and approx(b3:GetHealth(), 1970) and approx(b2:GetHealth(), 2000),
   "Unlinked Lycan Frenzy must split 310/60/30 across linked group without hitting unlinked Lycan")
 end

 -- =========================================================================
 -- 5. Sven friendly Storm Hammer bounce on linked ally splits 70/15/15
 -- =========================================================================
 do
  local ioH, _, a1, a2, a3 = resetScene(3)
  local boltAb = makeAbility("sven_storm_bolt", 4)
  -- Friendly bounce from Sven (a1) onto linked Lycan (a2) for 200
  ApplyDamage({ victim = a2, attacker = a1, ability = boltAb, damage = 200, damage_type = DAMAGE_TYPE_MAGICAL })
  assert(approx(a2:GetHealth(), 1850), "Lycan keeps 150 (75% of 200)")
  assert(approx(ioH:GetHealth(), 1970), "Io takes 30 (15% of 200)")
  assert(approx(a1:GetHealth(), 1990) and approx(a3:GetHealth(), 1990), "Sven & Pudge each take 10 (5% of 200)")
 end

 -- =========================================================================
 -- 6. Genuine self-damage (Pudge Rot / Blast Off without HPLOSS) splits 70/15/15
 -- =========================================================================
 do
  local ioH, _, a1, a2, a3 = resetScene(3)
  local rotAb = makeAbility("pudge_rot", 4)
  ApplyDamage({ victim = a3, attacker = a3, ability = rotAb, damage = 100, damage_type = DAMAGE_TYPE_MAGICAL, damage_flags = DOTA_DAMAGE_FLAG_NON_LETHAL })
  assert(approx(a3:GetHealth(), 1925) and approx(ioH:GetHealth(), 1985) and approx(a1:GetHealth(), 1995) and approx(a2:GetHealth(), 1995),
   "Pudge Rot genuine self-damage must split 75/15/5/5")

  -- Techies/Centaur Blast Off self-damage (PURE + NO_SPELL_AMP + NON_LETHAL, no HPLOSS)
  local blastAb = makeAbility("techies_suicide", 4)
  ApplyDamage({ victim = ioH, attacker = ioH, ability = blastAb, damage = 200, damage_type = DAMAGE_TYPE_PURE, damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_NON_LETHAL })
  assert(approx(ioH:GetHealth(), 1985 - 170) and approx(a1:GetHealth(), 1995 - 10) and approx(a2:GetHealth(), 1995 - 10) and approx(a3:GetHealth(), 1925 - 10),
   "Io genuine self-damage 200 must split 170/10/10/10")
 end

 -- =========================================================================
 -- 7. Batrider wc_fire HP cost (real F.tick + omitted HPLOSS guard) does NOT split
 -- =========================================================================
 do
  local ioH, im, a1, a2 = resetScene(2)
  local bat = makeUnit("npc_dota_hero_batrider", DOTA_TEAM_GOODGUYS, makeVec(50, 0, 0), { hp = 1000, maxHp = 1000 })
  local wcFire = bat:AddAbility("wc_fire", 4, {}, { toggle = true })
  local bm = { h = bat, kind = "batrider", on = { 0, 0, 1, 0 }, flying = true, costAt = now - 1 }
  bat._mods.modifier_winter_gifts = bm
  im.links[bat] = 3
  damageLog = {}
  local ioHp0, a1Hp0, a2Hp0 = ioH:GetHealth(), a1:GetHealth(), a2:GetHealth()
  F.tick(bm, nil, bat, bm.on)
  assert(#damageLog == 1 and damageLog[1].victim == bat, "Real Batrider wc_fire tick must hit ONLY Batrider (no Empathy redirects)")
  assert(ioH:GetHealth() == ioHp0 and a1:GetHealth() == a1Hp0 and a2:GetHealth() == a2Hp0, "Linked allies & Io must take 0 from wc_fire")

  -- Even if HPLOSS flag is omitted, inflictor wc_fire / batrider_firefly must NOT split!
  local ftOmitted = { victim = bat, attacker = bat, inflictor = wcFire, damage = 100, damage_flags = 0 }
  local r1 = I.filterDamage(im, ftOmitted)
  assert(not r1.applied and ftOmitted.damage == 100, "wc_fire self-cost must stay blocked even without HPLOSS flag")
  local ftStr = { victim = bat, attacker = bat, inflictor = "batrider_firefly", damage = 100, damage_flags = 0 }
  local r2 = I.filterDamage(im, ftStr)
  assert(not r2.applied and ftStr.damage == 100, "batrider_firefly self-cost must stay blocked even without HPLOSS flag")
 end

 -- =========================================================================
 -- 8. Armlet / Soul Ring self+HPLOSS, wcHpCostDepth, REFLECTION, nil attacker do NOT split
 -- =========================================================================
 do
  local ioH, im, a1, a2, a3 = resetScene(3)
  local armlet = makeAbility("item_armlet", 1, {}, { isItem = true })
  local soulRing = makeAbility("item_soul_ring", 1, {}, { isItem = true })
  local flags = DOTA_DAMAGE_FLAG_HPLOSS + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_NON_LETHAL
  ApplyDamage({ victim = a1, attacker = a1, ability = armlet, damage = 45, damage_type = DAMAGE_TYPE_PURE, damage_flags = flags })
  ApplyDamage({ victim = a2, attacker = a2, ability = soulRing, damage = 170, damage_type = DAMAGE_TYPE_PURE, damage_flags = flags })
  assert(a1:GetHealth() == 1955 and a2:GetHealth() == 1830 and ioH:GetHealth() == 2000 and a3:GetHealth() == 2000,
   "Armlet & Soul Ring self+HPLOSS must NEVER split")

  -- wcHpCostDepth blocks even without HPLOSS
  a3.wcHpCostDepth = 1
  ApplyDamage({ victim = a3, attacker = a3, damage = 100, damage_type = DAMAGE_TYPE_PURE, damage_flags = 0 })
  a3.wcHpCostDepth = 0
  assert(a3:GetHealth() == 1900 and ioH:GetHealth() == 2000, "wcHpCostDepth > 0 must block Empathy")

  -- DOTA_DAMAGE_FLAG_REFLECTION & nil attacker never split
  local enemy = makeUnit("enemy_blademail", DOTA_TEAM_BADGUYS, makeVec(400, 0, 0))
  local ftRefl = { victim = a1, attacker = enemy, damage = 300, damage_flags = DOTA_DAMAGE_FLAG_REFLECTION }
  assert(not I.filterDamage(im, ftRefl).applied and ftRefl.damage == 300, "REFLECTION damage must never split")
  local ftNil = { victim = a1, attacker = nil, damage = 300 }
  assert(not I.filterDamage(im, ftNil).applied and ftNil.damage == 300, "nil-attacker damage must never split")
 end

 -- =========================================================================
 -- 9. Brewmaster staggerTick + Matryoshka Spirit Shell lethal save (2-pass filter)
 -- =========================================================================
 do
  local ioH, im = resetScene(0)
  local brew = makeUnit("npc_dota_hero_brewmaster", DOTA_TEAM_GOODGUYS, makeVec(100, 0, 0), { hp = 1500, maxHp = 1500 })
  local splitAb = brew:AddAbility("brewmaster_primal_split", 3, { duration = 16 }, { cd = 100 })
  local bm = { h = brew, kind = "brewmaster", on = { 0, 0, 0, 1 } }
  brew._mods.modifier_winter_gifts = bm
  im.links[brew] = 1
  local foe = makeUnit("boss_hit", DOTA_TEAM_BADGUYS, makeVec(300, 0, 0), { isHero = false, winterFoe = true })

  -- Exact 2-pass filter matching addon_game_mode.lua:419-446
  filterPipeline = function(ft)
   local isBrewStagger = false
   if bm.staggerTick and ft.entindex_victim_const == brew:entindex() then isBrewStagger = true end
   local res = B.filterDamage(bm, ft)
   if type(res) == "table" and res.allow == false then return false end
   if (ft.damage or 0) <= 0 then return true end
   if not isBrewStagger then
    I.filterDamage(im, ft)
   end
   return true
  end

  -- Non-lethal 1000 hit -> Brew defers 300 (stagger), immediate 700 splits 85%/15% (Brew 595, Io 105)
  ApplyDamage({ victim = brew, attacker = foe, damage = 1000, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(approx(brew:GetHealth(), 1500 - 595), "Brew takes 85% of immediate 700 (595), got HP " .. tostring(brew:GetHealth()))
  assert(approx(ioH:GetHealth(), 2000 - 105), "Io takes 15% of immediate 700 (105), got HP " .. tostring(ioH:GetHealth()))
  assert(bm.staggerPool and approx(bm.staggerPool, 300), "Brew staggers 300")

  -- Advance stagger tick -> Io MUST receive 0 from staggerTick (even when attacker == foe!)
  local ioAfterHit = ioH:GetHealth()
  stepTimers(now + 1.0)
  assert(approx(ioH:GetHealth(), ioAfterHit), "staggerTick must NEVER double-split onto Io")

  -- Direct call to I.filterDamage during bm.staggerTick=true with enemy attacker also returns unapplied!
  bm.staggerTick = true
  local ftDirectStag = { victim = brew, attacker = foe, damage = 50, damage_flags = 0 }
  local rStag = I.filterDamage(im, ftDirectStag)
  bm.staggerTick = nil
  assert(not rStag.applied and ftDirectStag.damage == 50, "Direct I.filterDamage must block Brewmaster staggerTick even with enemy attacker")

  -- Lethal hit triggers Spirit Shell save -> 0 ghost damage on Io!
  brew:SetHealth(100)
  local ioBeforeLethal = ioH:GetHealth()
  ApplyDamage({ victim = brew, attacker = foe, damage = 5000, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(bm.shellState ~= nil, "Lethal hit must trigger Brewmaster Spirit Shell")
  assert(ioH:GetHealth() == ioBeforeLethal, "Io must take ZERO ghost damage when Spirit Shell cancels lethal hit")
  assert(splitAb:GetCooldownTimeRemaining() > 0)

  -- Hit while already in Spirit Shell -> 0 ghost damage on Io
  ApplyDamage({ victim = brew, attacker = foe, damage = 500, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(ioH:GetHealth() == ioBeforeLethal, "Io must take ZERO ghost damage while Brewmaster is inside Spirit Shell")
  B.cleanup(bm)
 end

 -- =========================================================================
 -- 10. Lich Vital Mana SetHealth & Techies HP-for-gold SetHealth: zero Empathy trigger
 -- =========================================================================
 do
  local ioH, im, a1 = resetScene(1)
  local lich = makeUnit("npc_dota_hero_lich", DOTA_TEAM_GOODGUYS, makeVec(120, 0, 0), { hp = 1000, maxHp = 1000 })
  local tech = makeUnit("npc_dota_hero_techies", DOTA_TEAM_GOODGUYS, makeVec(160, 0, 0), { hp = 1000, maxHp = 1000 })
  im.links[lich] = 2
  im.links[tech] = 3
  damageFilterCalls = 0
  -- Simulate Lich Vital Mana SetHealth(floor(hp * (1 - cost))) and Techies HP-for-gold SetHealth(before - hp)
  lich:SetHealth(math.max(1, math.floor(1000 * 0.85)))
  tech:SetHealth(750)
  assert(damageFilterCalls == 0, "SetHealth() HP payments must NEVER fire SetDamageFilter")
  assert(lich:GetHealth() == 850 and tech:GetHealth() == 750 and ioH:GetHealth() == 2000 and a1:GetHealth() == 2000,
   "Lich Vital Mana & Techies HP-for-gold must take 0 Empathy split")
 end

 -- =========================================================================
 -- 11. Zero recursion / zero infinite loop + clean guard recovery on error + fallback guards
 -- =========================================================================
 do
  local ioH, im, a1, a2, a3, _, enemy = resetScene(3)
  local maxDepthSeen = 0
  local nestedApplied = false
  local innerFilter = filterPipeline
  filterPipeline = function(ft)
   if (IoR7.empathyDepth or 0) > maxDepthSeen then maxDepthSeen = IoR7.empathyDepth end
   if IoR7.empathyDepth and IoR7.empathyDepth > 0 then
    local r = I.filterDamage(im, ft)
    if r.applied then nestedApplied = true end
    return true
   end
   return innerFilter(ft)
  end
  ApplyDamage({ victim = a1, attacker = enemy, damage = 1000, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(maxDepthSeen == 1 and not nestedApplied, "Empathy redirects must never recurse beyond depth 1")
  assert(IoR7.empathyGuard == false and not im.empathyGuard and IoR7.empathyDepth == 0 and im.empathyDepth == 0,
   "All recursion guards & depths must reset cleanly after split")

  -- Error inside ApplyDamage during redirect must still restore guards cleanly!
  local ftErr = { victim = a2, attacker = enemy, damage = 400, damage_type = DAMAGE_TYPE_PHYSICAL }
  throwInApplyDamage = true
  I.filterDamage(im, ftErr)
  throwInApplyDamage = false
  assert(IoR7.empathyGuard == false and not im.empathyGuard and IoR7.empathyDepth == 0 and im.empathyDepth == 0,
   "Guards & depth counters must restore cleanly even when ApplyDamage errors")

  -- Verify fallback path (GetModifierIncomingDamage_Percentage + OnTakeDamage) shares exclusions
  local ioF, imF, f1 = resetScene(1)
  local charge = ioF:FindModifierByName("modifier_wc_charge")
  assert(charge:GetModifierIncomingDamage_Percentage({ target = ioF, attacker = ioF, damage = 100, inflictor = "wc_fire", damage_flags = 0 }) == 0,
   "Fallback pre-reduction must block wc_fire")
  assert(charge:GetModifierIncomingDamage_Percentage({ target = ioF, attacker = ioF, damage = 100, damage_flags = DOTA_DAMAGE_FLAG_HPLOSS }) == 0,
   "Fallback pre-reduction must block self HPLOSS")
  assert(charge:GetModifierIncomingDamage_Percentage({ target = ioF, attacker = ioF, damage = 100, damage_flags = DOTA_DAMAGE_FLAG_REFLECTION }) == 0,
   "Fallback pre-reduction must block REFLECTION")
  assert(approx(charge:GetModifierIncomingDamage_Percentage({ target = ioF, attacker = ioF, damage = 100, damage_flags = 0 }), -15, 0.01),
   "Fallback pre-reduction must split genuine self-damage")
  local f1HpBefore = f1:GetHealth()
  charge:OnTakeDamage({ unit = ioF, attacker = ioF, damage = 85, damage_flags = 0 })
  assert(approx(f1:GetHealth(), f1HpBefore - 15), "Fallback OnTakeDamage must redirect 15% of genuine self-damage")
  assert(imF.empathyDepth == 0 and IoR7.empathyDepth == 0)
 end

 -- =========================================================================
 -- 12. Redirected damage preserves incoming damage_type (physical/magical/pure/nil->magical) & flags
 -- =========================================================================
 do
  local function hasFlag(mask, flag)
   return mask ~= nil and flag ~= nil and flag > 0 and (math.floor(mask / flag) % 2 == 1)
  end
  local ioH, im, a1, a2, a3, _, enemy = resetScene(3)
  -- Physical hit -> redirects MUST be DAMAGE_TYPE_PHYSICAL (never DAMAGE_TYPE_PURE!)
  damageLog = {}
  ApplyDamage({ victim = a1, attacker = enemy, damage = 200, damage_type = DAMAGE_TYPE_PHYSICAL })
  local physRedirects = 0
  for _, d in ipairs(damageLog) do
   if d.victim == ioH or d.victim == a2 or d.victim == a3 then
    physRedirects = physRedirects + 1
    assert(d.damage_type == DAMAGE_TYPE_PHYSICAL, "Physical Empathy redirect must stay DAMAGE_TYPE_PHYSICAL, got " .. tostring(d.damage_type))
    assert(hasFlag(d.flags, DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS), "Redirect must carry DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS")
    assert(hasFlag(d.flags, DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL), "Redirect must carry DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL")
    assert(hasFlag(d.flags, DOTA_DAMAGE_FLAG_REFLECTION), "Redirect must carry DOTA_DAMAGE_FLAG_REFLECTION")
    assert(not hasFlag(d.flags, DOTA_DAMAGE_FLAG_HPLOSS), "Redirect must NOT force DOTA_DAMAGE_FLAG_HPLOSS")
   end
  end
  assert(physRedirects == 3, "Expected 3 redirected physical hits, got " .. tostring(physRedirects))

  -- Magical hit -> redirects MUST be DAMAGE_TYPE_MAGICAL
  damageLog = {}
  ApplyDamage({ victim = a1, attacker = enemy, damage = 200, damage_type = DAMAGE_TYPE_MAGICAL })
  local magRedirects = 0
  for _, d in ipairs(damageLog) do
   if d.victim == ioH or d.victim == a2 or d.victim == a3 then
    magRedirects = magRedirects + 1
    assert(d.damage_type == DAMAGE_TYPE_MAGICAL, "Magical Empathy redirect must stay DAMAGE_TYPE_MAGICAL, got " .. tostring(d.damage_type))
   end
  end
  assert(magRedirects == 3, "Expected 3 redirected magical hits")

  -- Direct SetDamageFilter table with damagetype_const = DAMAGE_TYPE_PHYSICAL and nil damage_type
  damageLog = {}
  local ftConst = { victim = a1, attacker = enemy, damage = 100, damagetype_const = DAMAGE_TYPE_PHYSICAL }
  local resConst = I.filterDamage(im, ftConst)
  assert(resConst.applied and resConst.damageType == DAMAGE_TYPE_PHYSICAL, "damagetype_const must be preserved")
  for _, d in ipairs(damageLog) do
   assert(d.damage_type == DAMAGE_TYPE_PHYSICAL, "Redirect from damagetype_const must stay PHYSICAL")
  end

  -- Nil damage type falls back to DAMAGE_TYPE_MAGICAL
  damageLog = {}
  local resNil = I.filterDamage(im, { victim = a1, attacker = enemy, damage = 100 })
  assert(resNil.applied and resNil.damageType == DAMAGE_TYPE_MAGICAL, "nil damage_type must fall back to DAMAGE_TYPE_MAGICAL")
  for _, d in ipairs(damageLog) do
   assert(d.damage_type == DAMAGE_TYPE_MAGICAL, "Fallback redirect must use DAMAGE_TYPE_MAGICAL")
  end

  -- Genuine PURE hit stays PURE
  damageLog = {}
  ApplyDamage({ victim = a1, attacker = enemy, damage = 100, damage_type = DAMAGE_TYPE_PURE })
  for _, d in ipairs(damageLog) do
   if d.victim == ioH or d.victim == a2 or d.victim == a3 then
    assert(d.damage_type == DAMAGE_TYPE_PURE, "Genuine PURE hit redirect must stay DAMAGE_TYPE_PURE")
   end
  end
 end

 -- =========================================================================
 -- 13. Storm Hammer (UNIT_TARGET + AOE, KB §17.3.17): primary splits, secondary AoE blocked, nil cursor blocked
 -- =========================================================================
 do
  local ioH, im, a1, a2, a3, _, enemy = resetScene(3)
  local stormBolt = makeAbility("sven_storm_bolt", 4, {}, {
   behavior = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET + DOTA_ABILITY_BEHAVIOR_AOE,
   cursorTarget = a1,
  })
  -- Primary target a1: MUST split duration 7.5 / 1.5 / 0.5 / 0.5
  local ftPrimary = { parent = a1, caster = enemy, ability = stormBolt, name_const = "modifier_stunned", duration = 10.0 }
  local allowP, planP = I.filterModifierGained(im, ftPrimary)
  assert(allowP == true and planP and planP.applied == true, "Storm Hammer primary target stun MUST split (KB §17.3.17)")
  assert(approx(ftPrimary.duration, 7.5), "Primary target keeps 7.5s")
  assert(ioH._mods.modifier_stunned and approx(ioH._mods.modifier_stunned._duration, 1.5), "Io gets 1.5s Storm Hammer stun")
  assert(a2._mods.modifier_stunned and approx(a2._mods.modifier_stunned._duration, 0.5), "a2 gets 0.5s Storm Hammer stun")
  assert(a3._mods.modifier_stunned and approx(a3._mods.modifier_stunned._duration, 0.5), "a3 gets 0.5s Storm Hammer stun")

  -- Secondary AoE splash target a2 (a2 ~= cursorTarget): MUST NOT split!
  local ftSplash = { parent = a2, caster = enemy, ability = stormBolt, name_const = "modifier_stunned", duration = 4.0 }
  local _, planS = I.filterModifierGained(im, ftSplash)
  assert(planS == nil and ftSplash.duration == 4.0, "Storm Hammer secondary AoE target must NOT split")

  -- Hybrid UNIT_TARGET+AOE with nil cursorTarget: MUST NOT split (cannot distinguish primary from AoE splash)
  stormBolt._cursorTarget = nil
  local ftNoCursor = { parent = a1, caster = enemy, ability = stormBolt, name_const = "modifier_stunned", duration = 4.0 }
  local _, planN = I.filterModifierGained(im, ftNoCursor)
  assert(planN == nil and ftNoCursor.duration == 4.0, "UNIT_TARGET+AOE with nil cursorTarget must NOT split")
 end

 print("[WC] Package 6 Track 6A-4 Io Empathy tests passed (all 13 scenarios: zero positive splits, negative debuffs, enemy/friendly/self damage, damage_type preservation, Storm Hammer UNIT_TARGET+AOE, wc_fire/HPLOSS/staggerTick/SetHealth exclusions, recursion & error recovery)")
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
