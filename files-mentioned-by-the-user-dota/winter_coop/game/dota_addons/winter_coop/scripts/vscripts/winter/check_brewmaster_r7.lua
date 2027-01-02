-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Brewmaster R7 fixes (§17.3.16).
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
 local sounds = {}
 local pops = {}
 local arcs = {}
 local swaps = {}
 local createdUnits = {}
 local removedUnits = {}
 local allUnits = {}
 local entMap = {}
 local failNextSpawn = false
 local rollPctResult = 100
 local rollIntOverrides = nil
 local rollFloatOverrides = nil

 local function makeMod(name, parent, caster, ability, duration)
  local mod = {
   _name = name,
   _parent = parent,
   _caster = caster,
   _ability = ability,
   _duration = duration,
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
   _activated = true,
   _caster = opts.caster,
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
  function ab:SetHidden(b) self._hidden = b end
  function ab:SetActivated(b) self._activated = b end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return nil end
  function ab:GetCursorPosition() return makeVec(0, 0, 0) end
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
   _pos = pos or makeVec(0, 0, 0),
   _fwd = opts.fwd or makeVec(1, 0, 0),
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or opts.hp or 1000,
   _alive = opts.alive ~= false,
   _null = false,
   _noDraw = false,
   _moving = opts.moving or false,
   _stunned = opts.stunned or false,
   _rooted = opts.rooted or false,
   _scepter = opts.scepter or false,
   _passivesDisabled = opts.passivesDisabled or false,
   _mods = {},
   _abilities = {},
   _playerId = opts.playerId or 0,
   _moveOrders = 0,
   _forceKills = 0,
   _sounds = {},
   winterFoe = opts.winterFoe or false,
   boss = opts.boss or false,
  }
  function u:entindex() return self._idx end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._playerId end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return self._fwd end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:AddNoDraw() self._noDraw = true end
  function u:RemoveNoDraw() self._noDraw = false end
  function u:IsMoving() return self._moving end
  function u:IsStunned() return self._stunned end
  function u:IsRooted() return self._rooted end
  function u:IsOutOfGame() return self._mods["modifier_wc_element"] ~= nil end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:HasScepter() return self._scepter end
  function u:PassivesDisabled() return self._passivesDisabled end
  function u:IsRealHero() return opts.isHero ~= false end
  function u:IsIllusion() return false end
  function u:SetOwner(o) self._owner = o end
  function u:SetControllableByPlayer(pid) self._ctrlPlayer = pid end
  function u:GetAverageTrueAttackDamage() return opts.atk or 100 end
  function u:Script_GetAttackRange() return 150 end
  function u:PerformAttack() end
  function u:MoveToPosition() self._moveOrders = self._moveOrders + 1 end
  function u:ForceKill()
   self._forceKills = self._forceKills + 1
   self._alive = false
   self._hp = 0
  end
  function u:EmitSound(name)
   self._sounds[#self._sounds + 1] = name
   sounds[#sounds + 1] = { unit = self, sound = name }
  end
  function u:FindAbilityByName(name) return self._abilities[name] end
  function u:GetAbilityByIndex(i) return self._abilities["__slot_" .. tostring(i)] end
  function u:AddAbility(name)
   local ab = makeAbility(name, 1, {}, { caster = self })
   self._abilities[name] = ab
   return ab
  end
  function u:AddNewModifier(caster, ability, name, params)
   local mod = makeMod(name, self, caster, ability, params and params.duration or -1)
   self._mods[name] = mod
   return mod
  end
  function u:FindModifierByName(name) return self._mods[name] end
  function u:HasModifier(name) return self._mods[name] ~= nil end
  function u:RemoveModifierByName(name)
   local mod = self._mods[name]
   if mod then mod:Destroy() end
  end
  entMap[idx] = u
  allUnits[#allUnits + 1] = u
  return u
 end

 -- Install minimal Dota 2 globals
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.Vector = makeVec
 _G.class = function(base)
  local c = {}
  if base then setmetatable(c, { __index = base }) end
  c.__index = c
  return c
 end
 _G.DoUniqueString = function(p)
  nextFxId = nextFxId + 1
  return (p or "u") .. "_" .. tostring(nextFxId)
 end
 _G.EntIndexToHScript = function(id) return entMap[id] end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, 0) end
 _G.GetGroundHeight = function() return 0 end
 _G.FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(p) end
 _G.UTIL_Remove = function(u)
  if u and not u._null then
   u._null = true
   u._alive = false
   removedUnits[#removedUnits + 1] = u
  end
 end
 _G.RollPercentage = function(pct) return rollPctResult <= pct end
 _G.RandomInt = function(a, b)
  if rollIntOverrides and #rollIntOverrides > 0 then
   return table.remove(rollIntOverrides, 1)
  end
  return a
 end
 _G.RandomFloat = function(a, b)
  if rollFloatOverrides and #rollFloatOverrides > 0 then
   return table.remove(rollFloatOverrides, 1)
  end
  return (a + b) * 0.5
 end
 _G.CreateUnitByName = function(unitName, pos, _, _, _, team)
  if failNextSpawn then
   failNextSpawn = false
   return nil
  end
  local u = makeUnit(unitName, team, makeVec(pos.x, pos.y, pos.z), { isHero = false, hp = 500, maxHp = 500 })
  u._abilities["__slot_0"] = makeAbility(unitName .. "_ab0", 0, {}, { caster = u })
  createdUnits[#createdUnits + 1] = u
  return u
 end
 _G.ApplyDamage = function(tbl)
  damageLog[#damageLog + 1] = tbl
  local v = tbl.victim
  if v and v:IsAlive() then
   local dmg = tbl.damage or 0
   local flags = tbl.damage_flags or 0
   if flags % 2 == 1 or (flags >= 128 and math.floor(flags / 128) % 2 == 1) then
    -- Respect NON_LETHAL flag (we set it to 128 below)
    v._hp = math.max(1, v._hp - dmg)
   else
    v._hp = v._hp - dmg
    if v._hp <= 0 then
     v._hp = 0
     v._alive = false
    end
   end
  end
  return tbl.damage or 0
 end
 _G.GridNav = {
  IsTraversable = function() return true end,
  IsBlocked = function() return false end,
 }
 _G.ParticleManager = {
  CreateParticle = function() nextFxId = nextFxId + 1 return nextFxId end,
  SetParticleControl = function() end,
  DestroyParticle = function() end,
  ReleaseParticleIndex = function() end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, name, fn, delay)
     timers[name] = { fn = fn, at = now + (delay or 0) }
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
 _G.MODIFIER_PROPERTY_MODEL_SCALE = 14
 _G.MODIFIER_PROPERTY_MOVESPEED_LIMIT = 15
 _G.MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT = 16
 _G.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 17
 _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 20
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 21
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 22
 _G.DAMAGE_TYPE_PURE = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 3
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 16
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 32
 _G.DOTA_DAMAGE_FLAG_NON_LETHAL = 128
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3

 local function advanceTo(targetTime)
  local guard = 0
  while guard < 2000 do
   guard = guard + 1
   local nextName, nextAt = nil, nil
   for name, rec in pairs(timers) do
    if rec.at <= targetTime and (not nextAt or rec.at < nextAt) then
     nextName, nextAt = name, rec.at
    end
   end
   if not nextName then break end
   local rec = timers[nextName]
   now = rec.at
   local dt = rec.fn()
   if dt then
    rec.at = now + dt
   else
    timers[nextName] = nil
   end
  end
  now = targetTime
 end

 local function activeTimerCount()
  local c = 0
  for _ in pairs(timers) do c = c + 1 end
  return c
 end

 -- Stub wardrobe & minimal fake R registry to load real winter/support.lua
 package.loaded["winter.wardrobe"] = { hide = function() end }
 local X = {
  epoch = 1,
  fx = {},
  now = function() return now end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  remove = function(u) _G.UTIL_Remove(u) end,
  particle = function() nextFxId = nextFxId + 1 return nextFxId end,
  pop = function(key, p, r) pops[#pops + 1] = { key = key, pos = p, r = r } end,
  cut = function() end,
  log = function() end,
  safe = function(_, p, q) return q end,
  hurt = function(h, a, u, n)
   _G.ApplyDamage({ victim = u, attacker = h, ability = a, damage = n, damage_type = _G.DAMAGE_TYPE_MAGICAL })
  end,
  release = function(u, mod) if mod and not mod:IsNull() then mod:Destroy() end end,
  all = function(h, p, r)
   local out = {}
   for _, u in ipairs(allUnits) do
    if u:IsAlive() and not u:IsNull() and u:GetTeamNumber() ~= h:GetTeamNumber() then
     if (u:GetAbsOrigin() - p):Length2D() <= r then out[#out + 1] = u end
    end
   end
   return out
  end,
  arc = function(h, a, u, q, d, height)
   arcs[#arcs + 1] = { unit = u, dest = q, dur = d, height = height }
   return true
  end,
  timer = function(h, delay, f, finish)
   local epoch = 1
   local name = _G.DoUniqueString("wc_pack")
   timers[name] = {
    at = now + (delay or 0),
    fn = function()
     if epoch == 1 and h and not h:IsNull() then
      local ok, nextTime = pcall(f)
      if not ok then error(nextTime) end
      if nextTime then return nextTime end
     end
     if finish then finish() end
     return nil
    end,
   }
  end,
 }
 local C = require("winter.roster_cfg")
 local R
 R = {
  X = X,
  C = C,
  modules = {},
  spells = {},
  mods = {},
  mod = function(name, props, state)
   local k = "modifier_wc_" .. name
   local b = _G.class({})
   _G[k] = b
   function b:IsPurgable() return false end
   function b:DeclareFunctions() return props or {} end
   function b:CheckState() return state or {} end
   return b
  end,
  buff = function(h, u, key, d, a)
   return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d })
  end,
  val = function(a, k, f)
   local n = a and a:GetSpecialValueFor(k) or 0
   return n > 0 and n or f
  end,
  allies = function() end,
  line = function() nextFxId = nextFxId + 1 return nextFxId end,
  skill = function(key, base, cast)
   local cl = _G.class({})
   _G["wc_" .. key] = cl
   R.spells[key] = base
   cl.OnSpellStart = function(self)
    local h = self:GetCaster()
    local m = h._m
    local o = h:FindAbilityByName(base)
    cast(m, self, o, h, nil, makeVec(0, 0, 0))
   end
   return cl
  end,
  swap = function(m, key, on)
   swaps[#swaps + 1] = { key = key, on = on }
  end,
 }

 -- Load real support.lua directly
 local supportFn = assert(require("winter.support"))
 supportFn(R)
 local B = assert(R.modules.brewmaster, "R.modules.brewmaster must exist")

 -- 1. API compatibility check
 assert(type(B.SHELL_ORDER) == "table" and #B.SHELL_ORDER == 4, "SHELL_ORDER must define 4 entries")
 local seqNoScep = B.getShellSequence(false)
 assert(#seqNoScep == 3 and seqNoScep[1].key == "earth" and seqNoScep[2].key == "fire" and seqNoScep[3].key == "storm")
 local seqScep = B.getShellSequence(true)
 assert(#seqScep == 4 and seqScep[4].key == "void" and seqScep[4].evasion == 50 and seqScep[4].dr == 75)
 local imm0, del0, dur0 = B.computeDelayedDamage(1000, false)
 assert(approx(imm0, 700) and approx(del0, 300) and approx(dur0, 5.0))
 local imm1, del1, dur1 = B.computeDelayedDamage(1000, true)
 assert(approx(imm1, 500) and approx(del1, 500) and approx(dur1, 5.0))

 local function newBrew(opts)
  opts = opts or {}
  local h = makeUnit("npc_dota_hero_brewmaster", _G.DOTA_TEAM_GOODGUYS, opts.pos or makeVec(0, 0, 0), opts)
  h._abilities["brewmaster_thunder_clap"] = makeAbility("brewmaster_thunder_clap", 4, { radius = 400 }, { caster = h, cd = 12 })
  h._abilities["brewmaster_drunken_brawler"] = makeAbility("brewmaster_drunken_brawler", 4, {}, { caster = h })
  h._abilities["brewmaster_primal_split"] = makeAbility("brewmaster_primal_split", opts.splitLvl or 3, { duration = opts.splitDur or 16.0 }, { caster = h, cd = 100 })
  local m = { h = h, kind = "brewmaster", on = opts.on or { 0, 0, 0, 1 } }
  h._m = m
  swaps = {}
  B.sync(m, nil, h, m.on)
  return h, m
 end

 -- 2. B.sync MUST NOT swap brewmaster_primal_split to wc_element
 do
  local h, m = newBrew({ on = { 1, 0, 0, 1 } })
  local sawElementTrue, sawElementFalse, sawClapTrue = false, false, false
  for _, sw in ipairs(swaps) do
   if sw.key == "element" and sw.on == true then sawElementTrue = true end
   if sw.key == "element" and sw.on == false then sawElementFalse = true end
   if sw.key == "clap" and sw.on == true then sawClapTrue = true end
  end
  assert(not sawElementTrue and sawElementFalse, "B.sync must keep native brewmaster_primal_split (R.swap element false)")
  assert(sawClapTrue, "B.sync must swap clap when on[1]==1")
  local guard = h:FindModifierByName("modifier_wc_brew_shell_guard")
  assert(guard and guard:GetMinHealth() == 1, "brew_shell_guard must return 1 when G4 is active and Primal Split ready")
  h._passivesDisabled = true
  assert(guard:GetMinHealth() == nil, "brew_shell_guard must not protect when PassivesDisabled")
  h._passivesDisabled = false
  h._abilities["brewmaster_primal_split"]:StartCooldown(50)
  assert(guard:GetMinHealth() == nil, "brew_shell_guard must not protect when Primal Split is on CD")
  B.cleanup(m)
  assert(not h:HasModifier("modifier_wc_brew_shell_guard"), "B.cleanup must remove brew_shell_guard")
 end

 -- 3. G4 Non-Scepter Spirit Shells: earth -> fire -> storm, shared non-resetting timer expires -> returns alive!
 do
  now = 200.0
  local h, m = newBrew({ hp = 500, maxHp = 1000, on = { 0, 0, 0, 1 }, splitDur = 16.0 })
  local ft = { entindex_victim_const = h:entindex(), damage = 800 } -- 30% delayed=240, imm=560 >= 500 -> lethal!
  local res = B.filterDamage(m, ft)
  assert(res.allow == false and res.triggeredShells == true and ft.damage == 0, "Lethal hit must trigger G4 Spirit Shells and suppress damage")
  assert(h._noDraw and h:HasModifier("modifier_wc_element"), "Hero must be hidden with modifier_wc_element")
  assert(h._abilities["brewmaster_primal_split"]:GetCooldownTimeRemaining() == 100, "Primal Split cooldown must be consumed")
  local st = m.shellState
  assert(st and st.index == 1 and approx(st.endTime, 216.0), "Shared endTime must be 216.0")
  local earth = st.unit
  assert(earth:GetUnitName() == "npc_dota_brewmaster_earth_3" and earth:GetMaxHealth() == 750, "Shell 1 must be earth at 75% HP")

  -- Kill earth at t=205 at (300, 100, 0) -> advances to fire (50% = 500 HP) WITHOUT resetting endTime!
  advanceTo(205.0)
  earth:SetAbsOrigin(makeVec(300, 100, 0))
  earth:ForceKill()
  B.death(m, { unit = earth }, h, m.on)
  assert(m.shellState == st and st.index == 2 and approx(st.endTime, 216.0), "endTime must NOT reset on transition to fire")
  local fire = st.unit
  assert(fire:GetUnitName() == "npc_dota_brewmaster_fire_3" and fire:GetMaxHealth() == 500, "Shell 2 must be fire at 50% HP")
  assert(approx(fire:GetAbsOrigin().x, 300) and approx(fire:GetAbsOrigin().y, 100), "Fire must spawn at dead earth position")

  -- Kill fire at t=210 at (450, -50, 0) -> advances to storm (25% = 250 HP)
  advanceTo(210.0)
  fire:SetAbsOrigin(makeVec(450, -50, 0))
  fire:ForceKill()
  B.death(m, { unit = fire }, h, m.on)
  assert(st.index == 3 and approx(st.endTime, 216.0), "endTime must NOT reset on transition to storm")
  local storm = st.unit
  assert(storm:GetUnitName() == "npc_dota_brewmaster_storm_3" and storm:GetMaxHealth() == 250, "Shell 3 must be storm at 25% HP")
  storm:SetAbsOrigin(makeVec(600, 200, 0))
  storm:SetHealth(180)

  -- Shared timer expires at t=216 -> Brewmaster returns ALIVE at storm position with storm HP!
  advanceTo(216.2)
  assert(m.shellState == nil, "shellState must clear on shared timer expiry")
  assert(storm:IsNull(), "Active storm shell must be removed on expiry")
  assert(not h._noDraw and not h:HasModifier("modifier_wc_element") and h:IsAlive(), "Brewmaster must return alive and visible")
  assert(approx(h:GetAbsOrigin().x, 600) and approx(h:GetAbsOrigin().y, 200), "Brewmaster must return at surviving shell position")
  assert(h:GetHealth() == 180 and h._forceKills == 0, "Brewmaster must not die when shared timer expires")
  assert(activeTimerCount() == 0, "Zero timers may leak after Spirit Shells expiry")
 end

 -- 4. G4 Non-Scepter last shell (storm) dies BEFORE timer expires -> Brewmaster ForceKill(false)!
 do
  now = 300.0
  local h, m = newBrew({ hp = 300, maxHp = 1000, on = { 0, 0, 0, 1 }, splitDur = 16.0 })
  assert(B.enterSpiritShells(m, h._abilities["brewmaster_primal_split"]))
  local st = m.shellState
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- earth -> fire
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- fire -> storm
  advanceTo(304.0)
  st.unit:SetAbsOrigin(makeVec(123, 456, 0))
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- storm dies -> hero dies!
  assert(m.shellState == nil and h._forceKills == 1 and not h:IsAlive(), "Death of last shell before expiry must ForceKill Brewmaster")
  assert(not h._noDraw and not h:HasModifier("modifier_wc_element"), "Brewmaster must be unhidden & unlocked on last shell death")
  assert(approx(h:GetAbsOrigin().x, 123) and approx(h:GetAbsOrigin().y, 456))
  advanceTo(304.1)
  assert(activeTimerCount() == 0, "Zero timers may leak after last shell death")
 end

 -- 5. G4 Scepter 4th shell: void (5% HP, 50% evasion, -75% incoming damage DR)
 do
  now = 400.0
  local h, m = newBrew({ hp = 300, maxHp = 1000, on = { 0, 0, 0, 1 }, scepter = true, splitDur = 16.0 })
  assert(B.enterSpiritShells(m, h._abilities["brewmaster_primal_split"]))
  local st = m.shellState
  assert(#st.seq == 4, "Scepter must produce 4-shell sequence")
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- earth -> fire
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- fire -> storm
  st.unit:ForceKill(); B.death(m, { unit = st.unit }, h, m.on) -- storm -> void (NOT dead yet!)
  assert(m.shellState == st and st.index == 4 and h:IsAlive(), "With Scepter, storm death must transition to void")
  local voidU = st.unit
  assert(voidU:GetUnitName() == "npc_dota_brewmaster_void_3" and voidU:GetMaxHealth() == 50, "Void shell must have 5% of max HP (50)")
  local vm = voidU:FindModifierByName("modifier_wc_brew_void_shell")
  assert(vm ~= nil, "Void shell must carry modifier_wc_brew_void_shell")
  assert(vm:GetModifierEvasion_Constant() == 50, "Void shell must grant 50% evasion")
  assert(vm:GetModifierIncomingDamage_Percentage() == -75, "Void shell must grant -75% incoming damage DR")
  assert(approx(st.endTime, 416.0), "Void shell must share the original non-resetting timer")
  -- Kill void -> NOW Brewmaster dies!
  voidU:ForceKill(); B.death(m, { unit = voidU }, h, m.on)
  assert(h._forceKills == 1 and not h:IsAlive() and voidU:IsNull(), "Void shell death must kill Brewmaster and clean void unit")
  advanceTo(404.1)
  assert(activeTimerCount() == 0, "Zero timers may leak after void shell death")
 end

 -- 6. G4 Spawn failure safety guard
 do
  now = 450.0
  local h, m = newBrew({ hp = 400, maxHp = 1000, on = { 0, 0, 0, 1 } })
  failNextSpawn = true
  assert(not B.enterSpiritShells(m, h._abilities["brewmaster_primal_split"]))
  assert(not h._noDraw and not h:HasModifier("modifier_wc_element") and m.shellState == nil, "Spawn failure must not hide or lock Brewmaster")
 end

 -- 7. Innate delayed damage: 30% base / 50% Shard saves from lethal hit, updates stagger stacks, drains non-lethally, no double-deferral!
 do
  now = 500.0
  damageLog = {}
  local h, m = newBrew({ hp = 500, maxHp = 1000, on = { 0, 0, 0, 0 } })
  -- 600 raw, no Shard -> imm=420 (<500), deferred=180!
  local ft = { entindex_victim_const = h:entindex(), damage = 600 }
  local res = B.filterDamage(m, ft)
  assert(res.allow and approx(ft.damage, 420) and approx(res.deferredDamage, 180), "Base innate must defer 30% pre-damage")
  local sm = h:FindModifierByName("modifier_wc_brew_stagger")
  assert(sm and sm:GetStackCount() == 180 and sm:GetTexture() == "brewmaster_drunken_brawler" and sm:IsDebuff() and not sm:IsHidden())
  h:SetHealth(h:GetHealth() - ft.damage)
  assert(h:GetHealth() == 80, "Brewmaster must survive lethal 600 dmg hit at 80 HP via 30% deferral")
  -- Calling B.hurt while m.brewFilterWired must NOT double-defer!
  local prePool = m.staggerPool
  B.hurt(m, { unit = h, damage = 600 }, h, m.on)
  assert(approx(m.staggerPool, prePool) and h:GetHealth() == 80, "B.hurt must skip when m.brewFilterWired == true")

  -- Second hit shares the SAME single stagger timer
  local timerCountBefore = activeTimerCount()
  local ft2 = { entindex_victim_const = h:entindex(), damage = 100 }
  B.filterDamage(m, ft2)
  assert(activeTimerCount() == timerCountBefore, "Multiple hits must share ONE stagger thinker")
  assert(sm:GetStackCount() == 210, "Stacks must accumulate both hits")

  -- Drain over 5.5s: non-lethal ticks, reaches 0 and removes modifier
  advanceTo(506.0)
  assert(not h:HasModifier("modifier_wc_brew_stagger"), "Stagger modifier must be removed once drained")
  assert((m.staggerPool or 0) <= 0.01 and h:IsAlive() and h:GetHealth() == 1, "Non-lethal stagger drain must leave Brewmaster alive at >=1 HP")
  assert(#damageLog > 0 and damageLog[1].damage_flags == (_G.DOTA_DAMAGE_FLAG_NON_LETHAL + _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + _G.DOTA_DAMAGE_FLAG_HPLOSS))

  -- Shard test: 50% deferral saves from 800 dmg at 500 HP even when G4 is active!
  now = 520.0
  local h2, m2 = newBrew({ hp = 500, maxHp = 1000, on = { 0, 0, 0, 1 } })
  h2:AddNewModifier(h2, nil, "modifier_item_aghanims_shard", { duration = -1 })
  local ftShard = { entindex_victim_const = h2:entindex(), damage = 800 }
  local resS = B.filterDamage(m2, ftShard)
  assert(resS.allow and not resS.triggeredShells and approx(ftShard.damage, 400) and approx(resS.deferredDamage, 400), "Shard 50% deferral must save Brewmaster without wasting Spirit Shells")
  assert(h2:FindModifierByName("modifier_wc_brew_stagger"):GetStackCount() == 400)

  -- Entering Spirit Shells clears stagger cleanly
  local ftLethal = { entindex_victim_const = h2:entindex(), damage = 2000 }
  local resL = B.filterDamage(m2, ftLethal)
  assert(not resL.allow and resL.triggeredShells and not h2:HasModifier("modifier_wc_brew_stagger") and m2.staggerPool == 0, "Entering Spirit Shells must clear stagger pool and modifier")
  B.cleanup(m2)

  -- PassivesDisabled skips both delayed damage and Spirit Shells
  now = 540.0
  local h3, m3 = newBrew({ hp = 500, maxHp = 1000, on = { 0, 0, 0, 1 }, passivesDisabled = true })
  local ftBrk = { entindex_victim_const = h3:entindex(), damage = 600 }
  local resB = B.filterDamage(m3, ftBrk)
  assert(resB.allow and not resB.triggeredShells and approx(ftBrk.damage, 600) and resB.deferredDamage == 0, "PassivesDisabled must bypass deferral and shells")
  B.cleanup(m3)

  -- Fallback B.hurt when filter NOT wired: HP<=1 + shells ready -> enters shells instead of healing!
  now = 560.0
  local h4, m4 = newBrew({ hp = 1, maxHp = 1000, on = { 0, 0, 0, 1 } })
  B.hurt(m4, { unit = h4, damage = 900 }, h4, m4.on)
  assert(m4.shellState ~= nil, "Unwired B.hurt at HP<=1 with shell guard must enter Spirit Shells without healing")
  B.cleanup(m4)

  -- Fallback B.hurt when filter NOT wired and NO shells: HP<=1 must NOT heal from lethal hit!
  now = 570.0
  local h5, m5 = newBrew({ hp = 1, maxHp = 1000, on = { 0, 0, 0, 0 } })
  B.hurt(m5, { unit = h5, damage = 900 }, h5, m5.on)
  assert(h5:GetHealth() == 1 and not h5:HasModifier("modifier_wc_brew_stagger"), "Unwired B.hurt at HP<=1 without shells must not heal Brewmaster")
  B.cleanup(m5)
 end

 -- 8. G1 wc_clap: sound, VFX pops, bonus damage, launch non-bosses only, backward kick!
 do
  now = 600.0
  sounds, pops, arcs, damageLog = {}, {}, {}, {}
  local h, m = newBrew({ pos = makeVec(0, 0, 0), fwd = makeVec(1, 0, 0), on = { 1, 0, 0, 0 } })
  local foe = makeUnit("npc_dota_creep_badguys", _G.DOTA_TEAM_BADGUYS, makeVec(150, 0, 0), { isHero = false, hp = 500, winterFoe = true })
  local boss = makeUnit("npc_wc_boss_dummy", _G.DOTA_TEAM_BADGUYS, makeVec(200, 0, 0), { isHero = false, hp = 2000, winterFoe = true, boss = true })
  local clapAb = h:AddAbility("wc_clap")
  setmetatable(clapAb, { __index = _G.wc_clap })
  _G.wc_clap.OnSpellStart(clapAb)
  local sawPunchSfx, sawKickSfx = false, false
  for _, s in ipairs(sounds) do
   if s.sound == "Hero_Tusk.WalrusPunch.Target" then sawPunchSfx = true end
   if s.sound == "Hero_Tusk.WalrusKick.Target" then sawKickSfx = true end
  end
  assert(sawPunchSfx and sawKickSfx, "wc_clap must emit Hero_Tusk.WalrusPunch.Target and Hero_Tusk.WalrusKick.Target")
  assert(#pops >= 4, "wc_clap must emit burst VFX pops (slam, ring, walrusPunch, walrusKick)")
  assert(foe:GetHealth() == 500 - B.CFG.clapBonusDamage, "wc_clap must deal clapBonusDamage to nearby foes")
  assert(boss:GetHealth() == 2000 - B.CFG.clapBonusDamage, "wc_clap must deal clapBonusDamage to bosses too")
  local foeLaunched = foe:HasModifier("modifier_wc_walrus_launch")
  local bossLaunched = boss:HasModifier("modifier_wc_walrus_launch")
  local heroKicked = h:HasModifier("modifier_wc_walrus_kick")
  assert(foeLaunched and not bossLaunched and heroKicked,
   "Package 5 §15: wc_clap must apply walrus launch (VERTICAL) to non-boss foes and walrus kick (BOTH) to Brewmaster")

  -- Verify centralized LinkModifiers registration & survival when native thunder clap errors
  local prevLink = _G.LinkLuaModifier
  local linkedMap = {}
  _G.LinkLuaModifier = function(name, file, motion) linkedMap[name] = { file = file, motion = motion } end
  local LM = require("winter.link_modifiers")
  LM.registerAll()
  _G.LinkLuaModifier = prevLink
  assert(linkedMap.modifier_wc_walrus_launch and linkedMap.modifier_wc_walrus_launch.motion == 2,
   "link_modifiers must register modifier_wc_walrus_launch as LUA_MODIFIER_MOTION_VERTICAL (2)")
  assert(linkedMap.modifier_wc_walrus_kick and linkedMap.modifier_wc_walrus_kick.motion == 3,
   "link_modifiers must register modifier_wc_walrus_kick as LUA_MODIFIER_MOTION_BOTH (3)")

  local foe2 = makeUnit("npc_dota_creep_badguys", _G.DOTA_TEAM_BADGUYS, makeVec(120, 0, 0), { isHero = false, hp = 500, winterFoe = true })
  local h2, m2 = newBrew({ pos = makeVec(0, 0, 0), fwd = makeVec(1, 0, 0), on = { 1, 0, 0, 0 } })
  h2._abilities["brewmaster_thunder_clap"].OnSpellStart = function() error("simulated native clap throw") end
  local clapAb2 = h2:AddAbility("wc_clap")
  setmetatable(clapAb2, { __index = _G.wc_clap })
  _G.wc_clap.OnSpellStart(clapAb2)
  assert(foe2:HasModifier("modifier_wc_walrus_launch") and h2:HasModifier("modifier_wc_walrus_kick"),
   "wc_clap must survive native OnSpellStart error and still launch creep + kick Brewmaster")
  B.cleanup(m2)
  B.cleanup(m)
 end

 -- 9. G3 Drunken Stagger: NO MoveToPosition, smooth lateral drift, B.land safe on dead target!
 do
  now = 700.0
  local h, m = newBrew({ pos = makeVec(0, 0, 0), fwd = makeVec(1, 0, 0), moving = true, on = { 0, 0, 1, 0 } })
  rollPctResult = 10 -- triggers 22% stagger roll
  rollFloatOverrides = { 28.0, 0.6 }
  rollIntOverrides = { 10, 0 } -- drunk stack=10, sign=+1
  B.tick(m, nil, h, m.on)
  local dm = h:FindModifierByName("modifier_wc_drunk")
  assert(dm and dm:GetModifierIncomingDamage_Percentage() == -10, "Drunken Brawler -10% DR must stay intact")
  advanceTo(700.7)
  assert(h._moveOrders == 0, "G3 Drunken Stagger must NEVER call MoveToPosition!")
  assert(approx(h:GetAbsOrigin().x, 0) and h:GetAbsOrigin().y > 5, "Lateral drift must move perpendicular to forward vector")
  assert(activeTimerCount() == 0, "Drift timer must self-terminate after drift window")

  -- B.land dead target safety
  sounds = {}
  local deadFoe = makeUnit("npc_dota_creep_dead", _G.DOTA_TEAM_BADGUYS, makeVec(50, 0, 0), { isHero = false, alive = false, winterFoe = true })
  m.roll = 5
  B.land(m, { attacker = h, target = deadFoe, damage = 100 }, h, m.on)
  assert(#sounds == 0 and not deadFoe:HasModifier("modifier_stunned"), "B.land must not emit sound or stun dead target")
  -- B.land live target sound
  local liveFoe = makeUnit("npc_dota_creep_live", _G.DOTA_TEAM_BADGUYS, makeVec(50, 0, 0), { isHero = false, alive = true, winterFoe = true })
  m.roll = 1
  B.land(m, { attacker = h, target = liveFoe, damage = 100 }, h, m.on)
  assert(#sounds == 1 and sounds[1].sound == "Hero_Hoodwink.AcornShot.Target", "B.land roll 1 must play AcornShot.Target on live foe")
  B.cleanup(m)
 end

 -- 10. B.cleanup tears down active shell, stagger, void mod, element mod, and timers!
 do
  now = 800.0
  local h, m = newBrew({ hp = 500, maxHp = 1000, on = { 0, 0, 0, 1 }, scepter = true })
  -- Queue stagger first
  B.filterDamage(m, { entindex_victim_const = h:entindex(), damage = 200 })
  assert(h:HasModifier("modifier_wc_brew_stagger"))
  assert(B.enterSpiritShells(m, h._abilities["brewmaster_primal_split"]))
  local shell = m.shellState.unit
  B.cleanup(m)
  assert(m.shellState == nil and shell:IsNull(), "B.cleanup must remove active shell")
  for _, mn in ipairs({ "modifier_wc_element", "modifier_wc_brew_stagger", "modifier_wc_brew_void_shell", "modifier_wc_brew_shell_guard", "modifier_wc_drunk", "modifier_wc_brewclock" }) do
   assert(not h:HasModifier(mn), "B.cleanup must remove " .. mn)
  end
  advanceTo(820.0)
  assert(activeTimerCount() == 0, "Zero timers may leak after B.cleanup")
 end

 -- 11. Snowflakes R7 exclusion checks
 do
  local Snowflakes = require("winter.snowflakes")
  for _, id in ipairs({ "sf_brewmaster_4" }) do
   local ok, why = Snowflakes.isCompatible(id, { hero = "brewmaster", personalGifts = { true, true, true, true } })
   assert(not ok and why == "excluded_in_r7", id .. " must be excluded in R7")
  end
  for i=11,15 do
   local id="sf_brewmaster_"..i
   assert(Snowflakes.isCompatible(id,{hero="brewmaster",personalGifts={}})==(i~=11))
   assert(Snowflakes.isCompatible(id,{hero="brewmaster",personalGifts={[3]=1,[4]=1}})==(i==11))
  end
  local ok9WithG3, why9WithG3 = Snowflakes.isCompatible("sf_brewmaster_9", { hero = "brewmaster", personalGifts = { [3] = true } })
  assert(not ok9WithG3 and why9WithG3 == "forbidden_by_gift", "sf_brewmaster_9 must be forbidden when Gift 3 replaces Drunken Brawler stances")
  local ok9NoG3 = Snowflakes.isCompatible("sf_brewmaster_9", { hero = "brewmaster", personalGifts = {} })
  assert(ok9NoG3, "sf_brewmaster_9 must remain compatible when Gift 3 is absent")
 end

 -- 12. potions.lua on Lich Vital Mana (modifier_wc_blue) + Tipsy duration scaling with brewmaster_8
 do
  now = 900.0
  local origModels = X.models
  local origProp = X.prop
  X.models = X.models or {}
  local droppedProps = {}
  X.prop = function(k, p)
   local obj = {
    _null = false,
    _pos = p,
    IsNull = function(s) return s._null end,
    SetAbsOrigin = function(s, np) s._pos = np end,
   }
   droppedProps[#droppedProps + 1] = obj
   return obj
  end
  local origAll = X.all
  X.all = function(h, p, r, both)
   local out = {}
   for _, u in ipairs(allUnits) do
    if u:IsAlive() and not u:IsNull() and (both or u:GetTeamNumber() ~= h:GetTeamNumber()) then
     if (u:GetAbsOrigin() - p):Length2D() <= r then out[#out + 1] = u end
    end
   end
   return out
  end
  local prevPack = package.loaded["winter.pack_common"]
  local prevPot = package.loaded["winter.potions"]
  local prevSf = package.loaded["winter.snowflakes"]
  local prevRandVec = _G.RandomVector
  _G.RandomVector = function() return makeVec(0, 0, 0) end
  local brew8Bonus = 20
  package.loaded["winter.pack_common"] = X
  package.loaded["winter.potions"] = nil
  package.loaded["winter.snowflakes"] = {
   getStat = function(_, key) return key == "brewmaster_8" and brew8Bonus or 0 end,
  }
  local Potions = require("winter.potions")
  local DrinkCfg = require("winter.complex_cfg").drink

  local function makeLich(pos, mana, maxMana)
   local u = makeUnit("npc_dota_hero_lich", _G.DOTA_TEAM_GOODGUYS, pos, { isHero = true, hp = mana, maxHp = maxMana })
   u._mana = mana
   u._maxMana = maxMana
   u._heals = {}
   u._manaGains = {}
   function u:GetMana() return self._mana end
   function u:GetMaxMana() return self._maxMana end
   function u:SetMana(v) self._mana = math.max(0, math.min(self._maxMana, v)) end
   function u:Heal(amt)
    self._heals[#self._heals + 1] = amt
    self._hp = math.min(self._maxHp, self._hp + amt)
   end
   function u:GiveMana(amt)
    self._manaGains[#self._manaGains + 1] = amt
    self._mana = math.min(self._maxMana, self._mana + amt)
   end
   local blue = u:AddNewModifier(u, nil, "modifier_wc_blue", { duration = -1 })
   blue._vital = mana
   blue._maxMana = maxMana
   blue._syncedHp = mana
   blue._syncedMana = mana
   function blue:SyncVitalMana()
    local delta = u._mana - (self._syncedMana or u._mana)
    if delta > 0 then self._vital = math.min(self._maxMana, self._vital + delta) end
    self._syncedMana = u._mana
    self._syncedHp = math.floor(self._vital + 0.5)
    u:SetHealth(self._syncedHp)
    u:SetMana(self._vital)
   end
   return u, blue
  end

  local brewer = makeUnit("npc_dota_hero_brewmaster", _G.DOTA_TEAM_GOODGUYS, makeVec(500, 0, 0), { isHero = true })

  -- k==1 HP potion: MUST NOT heal or restore Lich Vital Mana
  allUnits = { brewer }
  local lich1, blue1 = makeLich(makeVec(10, 0, 0), 400, 1000)
  allUnits[#allUnits + 1] = lich1
  rollIntOverrides = { 10 } -- weight 35 -> k=1
  Potions.drop(brewer, makeVec(10, 0, 0))
  advanceTo(902.0)
  assert(#lich1._heals == 0 and #lich1._manaGains == 0 and approx(blue1._vital, 400), "k==1 HP potion must NOT restore Lich Vital Mana")

  -- k==2 Mana potion: MUST restore Lich Vital Mana via GiveMana (with brewmaster_8 +20% scaling!) and NO Heal
  allUnits = { brewer }
  local lich2, blue2 = makeLich(makeVec(10, 0, 0), 400, 1000)
  allUnits[#allUnits + 1] = lich2
  rollIntOverrides = { 50 } -- 50 > 35, 15 <= 25 -> k=2
  Potions.drop(brewer, makeVec(10, 0, 0))
  advanceTo(904.0)
  local expectedManaGain = 1000 * DrinkCfg.restore * 1.2
  assert(#lich2._heals == 0, "k==2 Mana potion must NEVER call Heal on Lich")
  assert(#lich2._manaGains == 1 and approx(lich2._manaGains[1], expectedManaGain), "k==2 must scale mana restore with brewmaster_8 (+20%)")
  assert(approx(blue2._vital, 400 + expectedManaGain) and lich2:GetHealth() == math.floor(400 + expectedManaGain + 0.5),
   "k==2 Mana potion must update Lich Vital Mana immediately")

  -- k==3 Tipsy potion: duration MUST scale with eff (brewmaster_8 +20% -> 30 * 1.2 = 36s)
  allUnits = { brewer }
  local lich3 = makeLich(makeVec(10, 0, 0), 500, 1000)
  allUnits[#allUnits + 1] = lich3
  rollIntOverrides = { 70 } -- 70-35=35, 35-25=10 <= 15 -> k=3
  Potions.drop(brewer, makeVec(10, 0, 0))
  advanceTo(906.0)
  local tipsyMod = lich3:FindModifierByName("modifier_wc_tipsy")
  assert(tipsyMod and approx(tipsyMod._duration, DrinkCfg.time * 1.2), "k==3 Tipsy duration must scale with brewmaster_8 eff")

  -- k==4 Mixed regen potion: MUST restore ONLY mana component on Lich (0 Heal calls, mana synced to Vital Mana)
  allUnits = { brewer }
  local lich4, blue4 = makeLich(makeVec(10, 0, 0), 400, 1000)
  allUnits[#allUnits + 1] = lich4
  rollIntOverrides = { 90 } -- k=4
  Potions.drop(brewer, makeVec(10, 0, 0))
  advanceTo(910.0)
  assert(#lich4._heals == 0, "k==4 mixed potion must NEVER call Heal on Lich")
  assert(#lich4._manaGains >= 2 and blue4._vital > 400, "k==4 mixed potion must restore ONLY its mana component into Lich Vital Mana")

  package.loaded["winter.pack_common"] = prevPack
  package.loaded["winter.potions"] = prevPot
  package.loaded["winter.snowflakes"] = prevSf
  _G.RandomVector = prevRandVec
  X.models = origModels
  X.prop = origProp
  X.all = origAll
  allUnits = {}
  timers = {}
 end

 -- 13. Drunken Stagger: ArenaCfg court clamp, GridNav:IsTraversable guard, and HMC skip
 do
  now = 1000.0
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  local hEdge, mEdge = newBrew({ pos = makeVec(0, lim - 3, 0), fwd = makeVec(1, 0, 0), moving = true, on = { 0, 0, 1, 0 } })
  rollPctResult = 10
  rollFloatOverrides = { 30.0, 0.6 }
  rollIntOverrides = { 10, 0 } -- +y drift right toward edge
  B.tick(mEdge, nil, hEdge, mEdge.on)
  advanceTo(1000.7)
  assert(hEdge:GetAbsOrigin().y <= lim + 1e-3, "Drunken Stagger must clamp inside ArenaCfg court limit (got y=" .. tostring(hEdge:GetAbsOrigin().y) .. ")")
  B.cleanup(mEdge)

  -- Blocked GridNav stops drift cleanly
  local origTrav = _G.GridNav.IsTraversable
  _G.GridNav.IsTraversable = function(_, p) return p.y <= 5 end
  local hWall, mWall = newBrew({ pos = makeVec(0, 0, 0), fwd = makeVec(1, 0, 0), moving = true, on = { 0, 0, 1, 0 } })
  rollPctResult = 10
  rollFloatOverrides = { 30.0, 0.6 }
  rollIntOverrides = { 10, 0 }
  B.tick(mWall, nil, hWall, mWall.on)
  advanceTo(1000.7)
  assert(hWall:GetAbsOrigin().y <= 5 + 1e-3, "Drunken Stagger must respect GridNav:IsTraversable")
  _G.GridNav.IsTraversable = origTrav
  B.cleanup(mWall)

  -- Horizontal motion control skips stagger completely
  local hHmc, mHmc = newBrew({ pos = makeVec(0, 0, 0), fwd = makeVec(1, 0, 0), moving = true, on = { 0, 0, 1, 0 } })
  hHmc.IsCurrentlyHorizontalMotionControlled = function() return true end
  rollPctResult = 10
  rollFloatOverrides = { 30.0, 0.6 }
  rollIntOverrides = { 10, 0 }
  B.tick(mHmc, nil, hHmc, mHmc.on)
  advanceTo(1000.7)
  assert(hHmc:GetAbsOrigin().x == 0 and hHmc:GetAbsOrigin().y == 0, "Drunken Stagger must skip while IsCurrentlyHorizontalMotionControlled")
  B.cleanup(mHmc)
 end

 print("[WC] Brewmaster R7 behavioral tests passed")
end

return {
 run = function()
  local savedG = {}
  local keys = {
   "IsServer", "IsClient", "Vector", "class", "DoUniqueString", "EntIndexToHScript",
   "GetGroundPosition", "GetGroundHeight", "FindClearSpaceForUnit", "UTIL_Remove",
   "RollPercentage", "RandomInt", "RandomFloat", "CreateUnitByName", "ApplyDamage", "LinkLuaModifier",
   "GridNav", "ParticleManager", "GameRules",
   "MODIFIER_STATE_OUT_OF_GAME", "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_UNSELECTABLE",
   "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_DISARMED", "MODIFIER_STATE_NO_UNIT_COLLISION", "MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY",
   "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
   "MODIFIER_PROPERTY_EVASION_CONSTANT", "MODIFIER_PROPERTY_MIN_HEALTH",
   "MODIFIER_PROPERTY_MODEL_SCALE", "MODIFIER_PROPERTY_MOVESPEED_LIMIT",
   "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT", "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
   "MODIFIER_EVENT_ON_HEALTH_GAINED", "MODIFIER_EVENT_ON_MANA_GAINED", "MODIFIER_EVENT_ON_TAKEDAMAGE",
   "DAMAGE_TYPE_PURE", "DAMAGE_TYPE_MAGICAL", "DAMAGE_TYPE_PHYSICAL",
   "DOTA_DAMAGE_FLAG_HPLOSS", "DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION", "DOTA_DAMAGE_FLAG_NON_LETHAL",
   "UF_SUCCESS", "UF_FAIL_CUSTOM", "FIND_UNITS_EVERYWHERE", "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS",
   "modifier_wc_element", "modifier_wc_drunk", "modifier_wc_brewclock", "modifier_wc_tipsy",
   "modifier_wc_brew_shell_guard", "modifier_wc_brew_stagger", "modifier_wc_brew_void_shell",
   "modifier_wc_charge", "modifier_wc_link", "modifier_wc_portal_pair", "modifier_wc_flightfire",
   "wc_clap", "wc_element", "wc_charge", "wc_link", "wc_fire", "wc_napalm", "wc_flame", "wc_lasso", "wc_relocate",
  }
  local prevGlobals = {}
  for _, k in ipairs(keys) do prevGlobals[k] = _G[k] end
  for k, v in pairs(_G) do savedG[k] = v end

  local savedLoaded = {}
  for k, v in pairs(package.loaded) do savedLoaded[k] = v end

  package.loaded["winter.support"] = nil
  package.loaded["winter.wardrobe"] = nil
  package.loaded["winter.link_modifiers"] = nil

  local ok, err = pcall(runSuite)

  -- Restore package.loaded strictly
  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end

  -- Restore _G strictly
  for k in pairs(_G) do
   if savedG[k] == nil then _G[k] = nil end
  end
  for k, v in pairs(savedG) do _G[k] = v end
  for _, k in ipairs(keys) do _G[k] = prevGlobals[k] end

  if not ok then error(err, 0) end
 end,
}
