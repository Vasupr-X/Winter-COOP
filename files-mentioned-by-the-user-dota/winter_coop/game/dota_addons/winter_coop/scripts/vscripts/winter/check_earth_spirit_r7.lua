-- Self-test suite for Earth Spirit G1 (R7 §17.3.5):
--   (a) G1 attack-stone formula (rock_damage + 0.25 * atk), level-0 fallback, multi-hit decay
--   (b) Physical crit propagation (highest proc wins, excluded from magical billiard shockwaves)
--   (c) Real physical lifesteal item/aura percentages * 0.40 efficiency (post-mitigation, no double-count)
--   (d) Rolling Boulder stone collision still adds rollBonusDmg without extending duration
local function approx(a, b, eps)
 return math.abs((a or 0) - (b or 0)) <= (eps or 1e-4)
end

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
  __div = function(a, s) return makeVec(a.x / s, a.y / s, a.z / s) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function makeItem(name)
 return {
  _name = name,
  IsNull = function() return false end,
  GetAbilityName = function(s) return s._name end,
  GetName = function(s) return s._name end,
 }
end

local function makeAbility(name, level, specials)
 return {
  _name = name,
  _level = level or 1,
  _specials = specials or {},
  GetAbilityName = function(s) return s._name end,
  GetLevel = function(s) return s._level end,
  GetSpecialValueFor = function(s, k) return s._specials[k] or 0 end,
  GetCursorPosition = function() return makeVec(1000, 0, 0) end,
  GetCooldownTimeRemaining = function() return 0 end,
  SetLevel = function(s, lv) s._level = lv end,
  SetHidden = function() end,
  IsNull = function() return false end,
  BaseClass = {
   GetCooldown = function() return 0 end,
   GetManaCost = function() return 0 end,
   GetCastRange = function() return 900 end,
  },
 }
end

local function makeUnit(name, pos, opts)
 opts = opts or {}
 local u = {
  _name = name,
  _pos = pos or makeVec(0, 0, 0),
  _fwd = makeVec(1, 0, 0),
  _team = opts.team or 2,
  _hp = opts.hp or 5000,
  _maxHp = opts.maxHp or 5000,
  _alive = true,
  _null = false,
  _atk = opts.atk or 100,
  _items = {},
  _mods = {},
  _abilities = {},
  _heals = {},
  winterFoe = opts.winterFoe or false,
  boss = opts.boss or false,
 }
 function u:GetUnitName() return self._name end
 function u:GetAbsOrigin() return self._pos end
 function u:SetAbsOrigin(p) self._pos = p end
 function u:GetForwardVector() return self._fwd end
 function u:SetForwardVector(v) self._fwd = v end
 function u:SetAngles() end
 function u:GetTeamNumber() return self._team end
 function u:GetHealth() return self._hp end
 function u:GetMaxHealth() return self._maxHp end
 function u:SetHealth(v) self._hp = v end
 function u:IsAlive() return self._alive and not self._null end
 function u:IsNull() return self._null end
 function u:RemoveSelf() self._null = true; self._alive = false end
 function u:IsRealHero() return opts.isHero == true end
 function u:IsIllusion() return false end
 function u:IsMagicImmune() return false end
 function u:IsStunned() return false end
 function u:IsRooted() return false end
 function u:IsCurrentlyHorizontalMotionControlled() return false end
 function u:IsCurrentlyVerticalMotionControlled() return false end
 function u:SetModel() end
 function u:EmitSound() end
 function u:StopSound() end
 function u:Stop() end
 function u:StartGesture() end
 function u:AddNoDraw() end
 function u:RemoveNoDraw() end
 function u:SetAttackCapability() end
 function u:HasScepter() return false end
 function u:GetAverageTrueAttackDamage() return self._atk end
 function u:GetBaseAttackRange() return 150 end
 function u:FindAbilityByName(n) return self._abilities[n] end
 function u:AddAbility(n)
  local a = makeAbility(n, 1, {})
  self._abilities[n] = a
  return a
 end
 function u:SwapAbilities() end
 function u:AddNewModifier(_, _, mname)
  local mod = {
   _name = mname,
   IsNull = function() return false end,
   Destroy = function() self._mods[mname] = nil end,
  }
  self._mods[mname] = mod
  return mod
 end
 function u:HasModifier(mname) return self._mods[mname] ~= nil end
 function u:FindModifierByName(mname) return self._mods[mname] end
 function u:RemoveModifierByName(mname) self._mods[mname] = nil end
 function u:GetItemInSlot(slot) return self._items[slot] end
 function u:Heal(amount, ability)
  self._heals[#self._heals + 1] = { amount = amount, ability = ability }
  self._hp = math.min(self._maxHp, self._hp + amount)
 end
 return u
end

local function makeHarness(damageMitigation)
 local simTime = 1.0
 local damageLog = {}
 local allUnits = {}
 local timers = {}
 local nextFx = 0

 local savedGlobals = {}
 local function setG(k, v)
  if savedGlobals[k] == nil then
   savedGlobals[k] = { present = (_G[k] ~= nil), value = _G[k] }
  end
  _G[k] = v
 end

 setG("Vector", makeVec)
 setG("VectorToAngles", function() return makeVec(0, 0, 0) end)
 setG("GetGroundPosition", function(p) return makeVec(p.x, p.y, 0) end)
 setG("GetGroundHeight", function() return 0 end)
 setG("GridNav", {
  IsTraversable = function() return true end,
  IsBlocked = function() return false end,
 })
 setG("EmitSoundOnLocationWithCaster", function() end)
 setG("DOTA_DAMAGE_CATEGORY_ATTACK", 0)
 setG("DOTA_UNIT_CAP_RANGED_ATTACK", 2)
 setG("DOTA_UNIT_CAP_MELEE_ATTACK", 1)
 setG("DAMAGE_TYPE_PHYSICAL", 1)
 setG("DAMAGE_TYPE_MAGICAL", 2)
 setG("FIND_UNITS_EVERYWHERE", -1)
 setG("DOTA_ITEM_NEUTRAL_SLOT", 16)
 setG("ACT_DOTA_CAST_ABILITY_1", 1)
 setG("MODIFIER_PROPERTY_ATTACK_RANGE_BONUS", 1)
 setG("MODIFIER_PROPERTY_PROJECTILE_NAME", 2)
 setG("MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE", 3)
 setG("MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 4)
 setG("MODIFIER_STATE_NO_UNIT_COLLISION", 1)
 setG("MODIFIER_STATE_DISARMED", 2)
 setG("MODIFIER_STATE_SILENCED", 3)
 setG("class", function()
  local c = {}
  c.__index = c
  return c
 end)
 setG("ParticleManager", {
  CreateParticle = function() nextFx = nextFx + 1; return nextFx end,
  SetParticleControl = function() end,
  SetParticleControlForward = function() end,
  DestroyParticle = function() end,
  ReleaseParticleIndex = function() end,
 })
 setG("CreateUnitByName", function(name, pos)
  local u = makeUnit(name, pos, { team = 2 })
  allUnits[#allUnits + 1] = u
  return u
 end)
 setG("ApplyDamage", function(spec)
  local raw = tonumber(spec.damage) or 0
  local mult = damageMitigation and damageMitigation(spec) or 1.0
  local dealt = raw * mult
  damageLog[#damageLog + 1] = {
   victim = spec.victim,
   attacker = spec.attacker,
   ability = spec.ability,
   raw = raw,
   dealt = dealt,
   damage_type = spec.damage_type,
   damage_flags = spec.damage_flags,
  }
  if spec.victim and not spec.victim:IsNull() then
   spec.victim:SetHealth(math.max(1, spec.victim:GetHealth() - dealt))
  end
  return dealt
 end)

 local savedWardrobe = package.loaded["winter.wardrobe"]
 package.loaded["winter.wardrobe"] = { hide = function() end }

 local moreCfg = require("winter.more_cfg")
 local X = {
  fx = { roll8 = "roll8", form8 = "form8", wave8 = "wave8", mark8 = "mark8", gripAlly = "gripAlly", gripPull = "gripPull", gripCaster = "gripCaster", ring = "ring", link = "link", empty = "empty", arrow9 = "arrow9", magnetBolt = "magnetBolt", pen7 = "pen7" },
  now = function() return simTime end,
  valid = function(u) return u ~= nil and not u:IsNull() end,
  live = function(u) return u ~= nil and not u:IsNull() and u:IsAlive() end,
  remove = function(u) if u and not u:IsNull() then u:RemoveSelf() end end,
  cut = function() end,
  pop = function() end,
  particle = function() nextFx = nextFx + 1; return nextFx end,
  prop = function(_, pos)
   local p = makeUnit("prop_shell", pos, { team = 2 })
   return p
  end,
  log = function() end,
  release = function(u, mod) if mod and mod.Destroy then mod:Destroy() end end,
  all = function(h, p, r)
   local out = {}
   for _, u in ipairs(allUnits) do
    if u:IsAlive() and u._team ~= h:GetTeamNumber() then
     local d = (u:GetAbsOrigin() - p):Length2D()
     if r < 0 or d <= r then out[#out + 1] = u end
    end
   end
   table.sort(out, function(a, b)
    return (a:GetAbsOrigin() - p):Length2D() < (b:GetAbsOrigin() - p):Length2D()
   end)
   return out
  end,
  timer = function(_, delay, fn, done)
   local t = { due = simTime + (delay or 0), fn = fn, done = done, alive = true }
   timers[#timers + 1] = t
   return t
  end,
 }
 function X.hurt(h, a, u, n, physical)
  if not X.live(u) then return end
  ApplyDamage({
   victim = u,
   attacker = h,
   ability = a,
   damage = n,
   damage_type = physical and DAMAGE_TYPE_PHYSICAL or DAMAGE_TYPE_MAGICAL,
  })
 end
 function X.area(h, a, p, r, n)
  for _, u in ipairs(X.all(h, p, r)) do
   if u.winterFoe then X.hurt(h, a, u, n, false) end
  end
 end

 local R = {
  X = X,
  config = { earth = {} },
  modules = {},
  spells = {},
  mods = {},
 }
 for k, v in pairs(moreCfg.earth) do R.config.earth[k] = v end
 function R.mod(name)
  local k = "modifier_wc_" .. name
  local b = {}
  _G[k] = b
  R.mods[#R.mods + 1] = k
  return b
 end
 function R.buff(h, u, key, _, a)
  return u:AddNewModifier(h, a, "modifier_wc_" .. key, {})
 end
 function R.val(a, k, f)
  local n = a and a:GetSpecialValueFor(k) or 0
  return n > 0 and n or f
 end
 function R.foes(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r)) do
   if u.winterFoe then fn(u) end
  end
 end
 function R.skill(key, base, cast)
  R.spells[key] = { base = base, cast = cast }
 end
 function R.swap() end
 function R.line() return 1 end
 function R.flash() end

 local savedES = package.loaded["winter.earth_spirit"]
 package.loaded["winter.earth_spirit"] = nil
 require("winter.earth_spirit")(R)
 local ES = R.modules.earth_spirit
 assert(ES, "earth_spirit module must register on R.modules.earth_spirit")

 local savedRandom = math.random

 local function advance(dt, steps)
  for _ = 1, (steps or 1) do
   simTime = simTime + dt
   local i = 1
   while i <= #timers do
    local t = timers[i]
    if t.alive and simTime >= t.due then
     local nxt = t.fn()
     if nxt == nil then
      t.alive = false
      if t.done then t.done() end
     else
      t.due = simTime + nxt
     end
    end
    i = i + 1
   end
  end
 end

 local function addFoe(pos, hp)
  local f = makeUnit("npc_dota_creep_badguys_melee", pos, { team = 3, winterFoe = true, hp = hp or 10000, maxHp = hp or 10000 })
  allUnits[#allUnits + 1] = f
  return f
 end

 local function makeHero(rockLevel, rockDamage, atk)
  local h = makeUnit("npc_dota_hero_earth_spirit", makeVec(0, 0, 0), { team = 2, isHero = true, atk = atk or 100, hp = 1000, maxHp = 2000 })
  h._abilities["earth_spirit_boulder_smash"] = makeAbility("earth_spirit_boulder_smash", rockLevel, {
   rock_damage = rockDamage,
   rock_distance = 2000,
   speed = 900,
   radius = 180,
   duration = 2,
  })
  h._abilities["earth_spirit_rolling_boulder"] = makeAbility("earth_spirit_rolling_boulder", 1, {
   damage = 90,
  })
  h._abilities["earth_spirit_stone_caller"] = makeAbility("earth_spirit_stone_caller", 1, {})
  allUnits[#allUnits + 1] = h
  return h
 end

 local function restore()
  math.random = savedRandom
  package.loaded["winter.wardrobe"] = savedWardrobe
  package.loaded["winter.earth_spirit"] = savedES
  for _, modName in ipairs(R.mods) do _G[modName] = nil end
  for k, entry in pairs(savedGlobals) do
   if entry.present then _G[k] = entry.value else _G[k] = nil end
  end
 end

 return {
  ES = ES,
  R = R,
  X = X,
  damageLog = damageLog,
  allUnits = allUnits,
  advance = advance,
  addFoe = addFoe,
  makeHero = makeHero,
  resetDamageLog = function()
   for i = #damageLog, 1, -1 do damageLog[i] = nil end
  end,
  setNow = function(t) simTime = t end,
  getNow = function() return simTime end,
  restore = restore,
 }
end

local function run()
 -- (a) Formula, fallback & decay (direct helpers + runtime G1 pierce & manual Boulder Smash)
 local env = makeHarness()
 local ok, err = pcall(function()
  local ES, R = env.ES, env.R

  assert(ES.CFG and approx(ES.CFG.g1HandRatio, 0.25), "ES.CFG.g1HandRatio must be 0.25")
  assert(approx(ES.CFG.g1FallbackRockDamage, 120), "ES.CFG.g1FallbackRockDamage must be 120")
  assert(approx(ES.CFG.g1LifestealEfficiency, 0.40), "ES.CFG.g1LifestealEfficiency must be 0.40")
  assert(approx(ES.CFG.g1HandCapMultiplier, 1.50), "ES.CFG.g1HandCapMultiplier must be 1.50")

  assert(approx(ES.computeG1StoneDamage(110, 80), 130), "Lvl 1 stone dmg: 110 + 0.25*80 = 130")
  assert(approx(ES.computeG1StoneDamage(320, 200), 370), "Lvl 4 stone dmg: 320 + 0.25*200 = 370")
  assert(approx(ES.computeG1StoneDamage(0, 100), 145), "Fallback stone dmg: 120 + 0.25*100 = 145")
  assert(approx(ES.computeG1StoneDamage(180, 0), 180), "Zero atk stone dmg must equal rock_damage")

  local expectedDecay = { 1.0, 0.85, 0.7225, 0.614125, 0.52200625, 0.4437053125, 0.44 }
  for i, exp in ipairs(expectedDecay) do
   assert(approx(ES.stoneDecayMultiplier(i), exp, 1e-6), "Decay mismatch at hit " .. i)
  end

  -- Runtime test: level 0 Boulder Smash fallback (120 + 0.25*100 = 145)
  local hero0 = env.makeHero(0, 0, 100)
  local foe0 = env.addFoe(makeVec(220, 0, 0), 5000)
  local m0 = { h = hero0, kind = "earth_spirit", on = { 1, 0, 0, 0 } }
  ES.sync(m0, nil, hero0, m0.on)
  ES.attack(m0, { target = foe0 }, hero0, m0.on)
  env.advance(0.02, 15)
  assert(#env.damageLog == 1, "Level-0 G1 stone must hit target once")
  assert(env.damageLog[1].damage_type == DAMAGE_TYPE_PHYSICAL, "G1 stone must deal physical damage")
  assert(env.damageLog[1].damage_flags == (rawget(_G, "DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL") or 512), "G1 stone must set DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL")
  assert(approx(env.damageLog[1].raw, 145), "Level-0 G1 stone must use fallback 120 + 0.25*100 = 145")
  ES.cleanup(m0); m0.on = nil

  -- Runtime test: level 4 Boulder Smash (320 + 0.25*200 = 370) piercing 7 foes (no target cap)
  env.resetDamageLog()
  local hero4 = env.makeHero(4, 320, 200)
  local lineFoes = {}
  for i = 1, 7 do
   lineFoes[i] = env.addFoe(makeVec(200 + i * 210, 0, 0), 10000)
  end
  foe0:RemoveSelf()
  local m4 = { h = hero4, kind = "earth_spirit", on = { 1, 0, 0, 0 } }
  ES.sync(m4, nil, hero4, m4.on)
  ES.attack(m4, { target = lineFoes[1] }, hero4, m4.on)
  env.advance(0.02, 120)
  assert(#env.damageLog == 7, "G1 stone must hit all 7 lined foes without target cap, got " .. #env.damageLog)
  for i = 1, 7 do
   assert(approx(env.damageLog[i].raw, 370 * expectedDecay[i], 1e-2),
    "Hit " .. i .. " decay mismatch: got " .. env.damageLog[i].raw .. " expected " .. (370 * expectedDecay[i]))
  end
  assert(#hero4._heals == 0, "Hero without lifesteal items must heal 0 on G1 hits")

  -- Manual Boulder Smash cast deals magical rock_damage with NO 0.25*atk, NO decay, NO crit, NO lifesteal
  env.resetDamageLog()
  math.random = function() return 0.05 end
  hero4._items[0] = makeItem("item_greater_crit")
  hero4._items[1] = makeItem("item_satanic")
  hero4:AddNewModifier(hero4, nil, "modifier_item_satanic_unholy", {})
  local manualTarget = env.addFoe(makeVec(320, 0, 0), 10000)
  for _, f in ipairs(lineFoes) do f:RemoveSelf() end
  local manualStone = CreateUnitByName("npc_dota_earth_spirit_stone", makeVec(100, 0, 0))
  m4.on = { 1, 1, 0, 0 }
  m4.rocks = { { u = manualStone, v = makeVec(0, 0, 0), contacts = {}, hits = {}, t = env.getNow() } }
  ES.cast(m4, { unit = hero4, ability = hero4._abilities["earth_spirit_boulder_smash"], target = manualStone }, hero4, m4.on)
  env.advance(0.02, 30)
  assert(#env.damageLog == 1, "Manual Boulder Smash must hit target once")
  assert(env.damageLog[1].damage_type == DAMAGE_TYPE_MAGICAL, "Manual Boulder Smash must be magical")
  assert(approx(env.damageLog[1].raw, 320), "Manual Boulder Smash must deal pure rock_damage (320), no crit/hand ratio")
  assert(#hero4._heals == 0, "Manual Boulder Smash must NOT lifesteal")
  ES.cleanup(m4); m4.on = nil

  -- (b) Crit helper rules (highest multiplier wins, Bloodthorn debuff on target, Revenant's Brooch excluded)
  local ch = env.makeHero(4, 320, 200)
  local vt = env.addFoe(makeVec(200, 0, 0), 10000)
  local m00 = function() return 0.10 end
  local m99 = function() return 0.99 end

  assert(approx(ES.rollG1Crit(ch, vt, m00), 1.0), "No crit items must return 1.0")
  ch._items[0] = makeItem("item_revenants_brooch")
  assert(approx(ES.rollG1Crit(ch, vt, m00), 1.0), "item_revenants_brooch must be excluded from physical G1 crits")

  ch._items[0] = makeItem("item_lesser_crit")
  local cm, isC = ES.rollG1Crit(ch, vt, m00)
  assert(isC and approx(cm, 1.60), "Crystalys must crit for 1.60x")
  assert(approx(ES.rollG1Crit(ch, vt, m99), 1.0), "Crystalys must not crit when roll >= 0.30")

  ch._items[0] = makeItem("item_greater_crit")
  local dm, isD = ES.rollG1Crit(ch, vt, m00)
  assert(isD and approx(dm, 2.25), "Daedalus must crit for 2.25x")

  ch._items[1] = makeItem("item_lesser_crit")
  local bothM = ES.rollG1Crit(ch, vt, m00)
  assert(approx(bothM, 2.25), "Daedalus + Crystalys must pick highest (2.25x), never multiply (3.60x)")

  vt:AddNewModifier(ch, nil, "modifier_item_bloodthorn_debuff", {})
  assert(approx(ES.rollG1Crit(ch, vt, m99), 1.40), "Bloodthorn debuff on target must guarantee 1.40x crit")
  assert(approx(ES.rollG1Crit(ch, vt, m00), 2.25), "Daedalus proc (2.25x) must beat Bloodthorn debuff (1.40x)")

  -- Runtime G1 crit ONCE on physical hit, NEVER on magical billiard shockwave
  env.resetDamageLog()
  manualTarget:RemoveSelf()
  vt:RemoveModifierByName("modifier_item_bloodthorn_debuff")
  local critHero = env.makeHero(4, 320, 200)
  critHero._items[0] = makeItem("item_greater_crit")
  local critFoe = env.addFoe(makeVec(220, 0, 0), 10000)
  vt:RemoveSelf()
  local mc = { h = critHero, kind = "earth_spirit", on = { 1, 1, 0, 0 } }
  math.random = function() return 0.10 end
  ES.sync(mc, nil, critHero, mc.on)
  ES.attack(mc, { target = critFoe }, critHero, mc.on)
  env.advance(0.02, 15)
  assert(#env.damageLog == 1, "Expected 1 crit stone hit")
  assert(env.damageLog[1].damage_type == DAMAGE_TYPE_PHYSICAL, "Crit stone hit must be physical")
  assert(approx(env.damageLog[1].raw, 370 * 2.25), "Crit G1 stone must deal 370 * 2.25 = 832.5 once")

  -- Billiard shockwave with Daedalus + Satanic active -> pure magical 110, no crit, no heal
  env.resetDamageLog()
  critFoe:RemoveSelf()
  critHero._items[1] = makeItem("item_satanic")
  critHero:AddNewModifier(critHero, nil, "modifier_item_satanic_unholy", {})
  local bFoe = env.addFoe(makeVec(260, 40, 0), 10000)
  local sA = CreateUnitByName("npc_dota_earth_spirit_stone", makeVec(200, 0, 0))
  local sB = CreateUnitByName("npc_dota_earth_spirit_stone", makeVec(280, 0, 0))
  mc.rocks = {
   { u = sA, v = makeVec(900, 0, 0), left = 1000, contacts = {}, hits = {}, t = env.getNow() },
   { u = sB, v = makeVec(0, 0, 0), left = 0, contacts = {}, hits = {}, t = env.getNow() },
  }
  env.advance(0.02, 4)
  assert(#env.damageLog >= 1, "Billiard collision shockwave must damage nearby foe")
  for _, ev in ipairs(env.damageLog) do
   assert(ev.damage_type == DAMAGE_TYPE_MAGICAL, "Billiard shockwave must remain magical")
   assert(approx(ev.raw, 110), "Billiard shockwave must NOT crit (expected 110, got " .. ev.raw .. ")")
  end
  assert(#critHero._heals == 0, "Billiard shockwave must NOT trigger lifesteal heal")
  bFoe:RemoveSelf()
  ES.cleanup(mc); mc.on = nil

  -- (c) Lifesteal percentages helper checks
  local lh = env.makeHero(4, 320, 200)
  assert(approx(ES.computeLifestealPct(lh), 0), "Empty hero must have 0 lifesteal")
  lh._items[0] = makeItem("item_voodoo_mask")
  assert(approx(ES.computeLifestealPct(lh), 0), "item_voodoo_mask (spell lifesteal) must be excluded")
  lh._items[0] = makeItem("item_lifesteal")
  assert(approx(ES.computeLifestealPct(lh), 0.18), "Morbid Mask must be 18%")
  lh._items[0] = makeItem("item_mask_of_madness")
  assert(approx(ES.computeLifestealPct(lh), 0.24), "MoM must be 24%")
  lh._items[0] = makeItem("item_satanic")
  assert(approx(ES.computeLifestealPct(lh), 0.30), "Satanic passive must be 30%")
  lh:AddNewModifier(lh, nil, "modifier_item_satanic_unholy", {})
  assert(approx(ES.computeLifestealPct(lh), 2.00), "Satanic + Unholy Rage must be 200%")
  lh:RemoveModifierByName("modifier_item_satanic_unholy")
  lh._items[0] = makeItem("item_vladmir")
  assert(approx(ES.computeLifestealPct(lh), 0.20), "Vladmir item must be 20%")
  lh:AddNewModifier(lh, nil, "modifier_item_vladmir_aura", {})
  assert(approx(ES.computeLifestealPct(lh), 0.20), "Vladmir item + aura must NOT double-count (stay 20%)")
  lh._items[0] = nil
  assert(approx(ES.computeLifestealPct(lh), 0.20), "Vladmir aura alone (from ally) must be 20%")
  lh:RemoveModifierByName("modifier_item_vladmir_aura")
  lh._items[16] = makeItem("item_paladin_sword")
  assert(approx(ES.computeLifestealPct(lh), 0.16), "Paladin Sword in neutral slot 16 must be 16%")
  lh._items[16] = nil
  lh._items[6] = makeItem("item_lifesteal")
  assert(approx(ES.computeLifestealPct(lh), 0), "Backpack slot 6 item must NOT grant lifesteal without Roomy Backpack")
  -- With CommonGifts Roomy Backpack active, backpack slots 6..8 DO grant lifesteal!
  local savedCG = package.loaded["winter.common_gifts"]
  package.loaded["winter.common_gifts"] = { getExtraBackpackSlots = function(pid) return pid == 0 and 3 or 0 end }
  lh.GetPlayerOwnerID = function() return 0 end
  assert(approx(ES.computeLifestealPct(lh), 0.18), "Backpack slot 6 must grant lifesteal when Roomy Backpack is active")
  lh._items[6] = nil
  lh._items[8] = makeItem("item_mask_of_madness")
  assert(approx(ES.computeLifestealPct(lh), 0.24), "Backpack slot 8 must grant lifesteal when Roomy Backpack is active (3 slots)")
  package.loaded["winter.common_gifts"] = savedCG
  lh.GetPlayerOwnerID = nil
  lh._items[8] = nil

  -- Fallback HasItemInInventory mock compatibility
  local minimalHero = { HasItemInInventory = function(_, name) return name == "item_lifesteal" end }
  assert(approx(ES.computeLifestealPct(minimalHero), 0.18), "HasItemInInventory fallback must work when GetItemInSlot is absent")

  -- Runtime lifesteal heal amounts * 0.40 efficiency (no crit)
  local lsCases = {
   { label = "none", items = {}, mods = {}, expectedPct = 0 },
   { label = "morbid", items = { [0] = "item_lifesteal" }, mods = {}, expectedPct = 0.18 },
   { label = "mom", items = { [0] = "item_mask_of_madness" }, mods = {}, expectedPct = 0.24 },
   { label = "satanic_passive", items = { [0] = "item_satanic" }, mods = {}, expectedPct = 0.30 },
   { label = "satanic_active", items = { [0] = "item_satanic" }, mods = { "modifier_item_satanic_unholy" }, expectedPct = 2.00 },
   { label = "vladmir_dedup", items = { [0] = "item_vladmir" }, mods = { "modifier_item_vladmir_aura" }, expectedPct = 0.20 },
  }
  for _, tc in ipairs(lsCases) do
   env.resetDamageLog()
   local h = env.makeHero(4, 320, 200)
   for slot, itemName in pairs(tc.items) do h._items[slot] = makeItem(itemName) end
   for _, modName in ipairs(tc.mods) do h:AddNewModifier(h, nil, modName, {}) end
   local target = env.addFoe(makeVec(220, 0, 0), 10000)
   local m = { h = h, kind = "earth_spirit", on = { 1, 0, 0, 0 } }
   ES.sync(m, nil, h, m.on)
   ES.attack(m, { target = target }, h, m.on)
   env.advance(0.02, 15)
   assert(#env.damageLog == 1, tc.label .. ": expected 1 hit")
   local totalHeal = 0
   for _, hl in ipairs(h._heals) do totalHeal = totalHeal + hl.amount end
   local expectedHeal = env.damageLog[1].dealt * tc.expectedPct * 0.40
   assert(approx(totalHeal, expectedHeal, 1e-2),
    tc.label .. ": expected heal " .. expectedHeal .. ", got " .. totalHeal)
   target:RemoveSelf()
   ES.cleanup(m); m.on = nil
  end

  -- (d) Rolling Boulder collision still adds rollBonusDmg (+110) without extending duration
  local rollHero = env.makeHero(4, 320, 200)
  local rollFoe = env.addFoe(makeVec(320, 0, 0), 10000)
  local mr = { h = rollHero, kind = "earth_spirit", on = { 1, 1, 0, 1 } }
  local rollStone = CreateUnitByName("npc_dota_earth_spirit_stone", makeVec(150, 0, 0))
  mr.rocks = { { u = rollStone, v = makeVec(0, 0, 0), left = 0, contacts = {}, hits = {}, t = env.getNow() } }
  ES.sync(mr, nil, rollHero, mr.on)
  R.spells.rolling.cast(mr, rollHero._abilities["earth_spirit_rolling_boulder"], rollHero._abilities["earth_spirit_rolling_boulder"], rollHero, nil, makeVec(500, 0, 0))
  assert(rollHero.wcRoll, "Rolling Boulder must initialize h.wcRoll")
  local origFinish = rollHero.wcRoll.finish
  -- Step forward so hero hits stone at x=150 (contact radius 105)
  env.resetDamageLog()
  env.advance(0.02, 5)
  assert(approx(rollHero.wcRoll.rollBonusDmg, 110), "Rolling stone collision must add C.impact (110) to rollBonusDmg")
  assert(approx(rollHero.wcRoll.finish, origFinish), "Rolling stone collision must NOT extend roll finish duration")
  -- Place foe directly in front of bounced rolling hero to verify amplified damage application
  rollFoe:SetAbsOrigin(rollHero:GetAbsOrigin())
  env.resetDamageLog()
  env.advance(0.02, 2)
  local foundRollHit = false
  for _, ev in ipairs(env.damageLog) do
   if ev.victim == rollFoe and ev.damage_type == DAMAGE_TYPE_MAGICAL then
    assert(approx(ev.raw, 90 + 110), "Amplified Rolling Boulder must deal 90 + 110 = 200, got " .. ev.raw)
    foundRollHit = true
   end
  end
  assert(foundRollHit, "Expected amplified Rolling Boulder hit on foe")
  -- Rolling Boulder reflects cleanly at ArenaCfg.courtLimit()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  rollHero:SetAbsOrigin(makeVec(lim - 2, 0, 0))
  rollHero.wcRoll.v = makeVec(900, 0, 0)
  rollHero.wcRoll.aim = makeVec(1, 0, 0)
  env.advance(0.02, 2)
  assert(rollHero:GetAbsOrigin().x <= lim + 0.01 and rollHero.wcRoll.v.x < 0,
   "Rolling Boulder must reflect inward at ArenaCfg.courtLimit() (" .. tostring(lim) .. ")")
  ES.cleanup(mr); mr.on = nil

  -- Gripstone: skip ally pull arc on BossImmunity.isBoss(u)
  local gHero = env.makeHero(4, 320, 200)
  local bossAlly = makeUnit("npc_winter_ogre_brute", makeVec(300, 0, 0), { team = 2, boss = true })
  local bAlly0 = bossAlly:GetAbsOrigin()
  R.spells.gripstone.cast(mr, gHero._abilities["earth_spirit_boulder_smash"], gHero._abilities["earth_spirit_boulder_smash"], gHero, bossAlly, bossAlly:GetAbsOrigin())
  assert(not bossAlly:HasModifier("modifier_wc_flight") and (bossAlly:GetAbsOrigin() - bAlly0):Length2D() == 0,
   "Gripstone ally pull must NOT displace BossImmunity.isBoss(u)")
  ES.cleanup({ h = gHero })
 end)
 env.restore()
 if not ok then error(err) end

 -- Post-mitigation lifesteal verification (50% armor reduction -> heal uses dealt = 185, not raw = 370)
 local envMit = makeHarness(function(spec)
  return spec.damage_type == DAMAGE_TYPE_PHYSICAL and 0.50 or 1.0
 end)
 local ok2, err2 = pcall(function()
  local ES = envMit.ES
  local h = envMit.makeHero(4, 320, 200)
  h._items[0] = makeItem("item_satanic")
  local target = envMit.addFoe(makeVec(220, 0, 0), 10000)
  local m = { h = h, kind = "earth_spirit", on = { 1, 0, 0, 0 } }
  ES.sync(m, nil, h, m.on)
  ES.attack(m, { target = target }, h, m.on)
  envMit.advance(0.02, 15)
  assert(#envMit.damageLog == 1 and approx(envMit.damageLog[1].raw, 370) and approx(envMit.damageLog[1].dealt, 185))
  local expectedHeal = 185 * 0.30 * 0.40
  assert(#h._heals == 1 and approx(h._heals[1].amount, expectedHeal, 1e-2),
   "Lifesteal must scale from post-mitigation dealt damage (185 * 0.30 * 0.40 = 22.2)")
  ES.cleanup(m); m.on = nil
 end)
 envMit.restore()
 if not ok2 then error(err2) end

 print("[WC] Earth Spirit G1 R7 self-tests passed")
end

return { run = run }
