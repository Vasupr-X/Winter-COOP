-- Self-contained Lua 5.1/LuaJIT behavioral test suite for Io (wisp) R7 fixes (§17.3.17).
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

local function distPointToSegment2D(p, a, b)
 local vx, vy = b.x - a.x, b.y - a.y
 local wx, wy = p.x - a.x, p.y - a.y
 local len2 = vx * vx + vy * vy
 if len2 < 1e-8 then
  local dx, dy = p.x - a.x, p.y - a.y
  return math.sqrt(dx * dx + dy * dy)
 end
 local t = math.max(0, math.min(1, (wx * vx + wy * vy) / len2))
 local px, py = a.x + vx * t, a.y + vy * t
 local dx, dy = p.x - px, p.y - py
 return math.sqrt(dx * dx + dy * dy)
end

local function runSuite()
 local now = 100.0
 local nextEntIdx = 1
 local entMap = {}
 local nextFxId = 1
 local activeFx = {}
 local fxCreated = {}
 local timers = {}
 local damageLog = {}
 local lineQueries = {}
 local allUnits = {}
 local blockedPoints = {}
 local onDamageHook = nil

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
  function mod:GetRemainingTime() return self._duration end
  function mod:SetDuration(d) self._duration=d end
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
   _hidden = opts.hidden or false,
   _activated = true,
   _caster = opts.caster,
   _cursorTarget = nil,
   _cursorPos = makeVec(0, 0, 0),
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
  function ab:GetLevel() return self._level end
  function ab:SetLevel(lv) self._level = lv end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCooldown() return opts.cd or 0 end
  function ab:GetManaCost() return opts.mana or 0 end
  function ab:GetCooldownTimeRemaining() return 0 end
  function ab:StartCooldown() end
  function ab:GetCastRange() return opts.castRange or 1000 end
  function ab:GetCaster() return self._caster end
  function ab:GetCursorTarget() return self._cursorTarget end
  function ab:GetCursorPosition() return self._cursorPos end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(h) self._hidden = h end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(a) self._activated = a end
  function ab:GetBehaviorInt() return self._behavior end
  function ab:GetToggleState() return false end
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
   _alive = (opts.alive ~= false),
   _null = false,
   _invuln = opts.invuln or false,
   _outOfGame = opts.outOfGame or false,
   _shard = opts.shard or false,
   _isHero = (opts.isHero ~= false),
   _isIllusion = opts.isIllusion or false,
   _mods = {},
   _abilities = {},
   _heals = {},
   _manaGained = {},
   _addedMods = {},
   winterFoe = opts.winterFoe or false,
  }
  entMap[idx] = u
  allUnits[#allUnits + 1] = u
  function u:entindex() return self._idx end
  function u:GetUnitName() return self._name end
  function u:GetAbsOrigin() return self._pos end
  function u:SetAbsOrigin(p) self._pos = p end
  function u:GetTeamNumber() return self._team end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetHealth(v)
   self._hp = v
   if v <= 0 then self._hp = 0; self._alive = false end
  end
  function u:Heal(amt)
   self._heals[#self._heals + 1] = amt
   self._hp = math.min(self._maxHp, self._hp + amt)
  end
  function u:GiveMana(amt)
   self._manaGained[#self._manaGained + 1] = amt
  end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsNull() return self._null end
  function u:IsRealHero() return self._isHero end
  function u:IsIllusion() return self._isIllusion end
  function u:IsInvulnerable() return self._invuln end
  function u:IsOutOfGame() return self._outOfGame end
  function u:HasShard() return self._shard end
  function u:HasModifier(n) return self._mods[n] ~= nil end
  function u:FindModifierByName(n) return self._mods[n] end
  function u:AddNewModifier(caster, ability, n, kv)
   local dur = kv and kv.duration or -1
   local mod = makeMod(n, self, caster, ability, dur)
   self._mods[n] = mod
   self._addedMods[#self._addedMods + 1] = { name = n, duration = dur, caster = caster, ability = ability }
   return mod
  end
  function u:RemoveModifierByName(n)
   if self._mods[n] then
    self._mods[n]._null = true
    self._mods[n] = nil
   end
  end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:AddAbility(n)
   local ab = makeAbility(n, 1, {}, { caster = self })
   self._abilities[n] = ab
   return ab
  end
  function u:SwapAbilities() end
  function u:EmitSound() end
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
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.EntIndexToHScript = function(idx) return entMap[idx] end
 _G.DoUniqueString = function(prefix)
  nextFxId = nextFxId + 1
  return (prefix or "u") .. "_" .. tostring(nextFxId)
 end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 0) end
 _G.FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(p) end
 _G.GridNav = {
  IsTraversable = function(_, p)
   for _, bp in ipairs(blockedPoints) do
    if math.abs(p.x - bp.x) < 1 and math.abs(p.y - bp.y) < 1 then return false end
   end
   return true
  end,
  IsBlocked = function(_, p)
   for _, bp in ipairs(blockedPoints) do
    if math.abs(p.x - bp.x) < 1 and math.abs(p.y - bp.y) < 1 then return true end
   end
   return false
  end,
 }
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
   fxCreated[#fxCreated + 1] = { id = id, path = path }
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   for _, rec in ipairs(fxCreated) do
    if rec.id == id then
     rec.cps = rec.cps or {}
     rec.cps[cp] = val
    end
   end
  end,
  DestroyParticle = function(_, id) activeFx[id] = nil end,
  ReleaseParticleIndex = function() end,
 }
 _G.ApplyDamage = function(tbl)
  local dmg = tonumber(tbl.damage) or 0
  damageLog[#damageLog + 1] = { victim = tbl.victim, attacker = tbl.attacker, damage = dmg, flags = tbl.damage_flags }
  if onDamageHook then
   onDamageHook(tbl)
  end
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
    local d = (u:GetAbsOrigin() - pos):Length2D()
    if teamOk and (radius <= 0 or radius >= 99999 or d <= radius) then
     out[#out + 1] = u
    end
   end
  end
  return out
 end
 _G.FindUnitsInLine = function(team, startPos, endPos, _, width)
  lineQueries[#lineQueries + 1] = { startPos = startPos, endPos = endPos, width = width }
  local out = {}
  for _, u in ipairs(allUnits) do
   if u:IsAlive() and u:GetTeamNumber() ~= team then
    if distPointToSegment2D(u:GetAbsOrigin(), startPos, endPos) <= width then
     out[#out + 1] = u
    end
   end
  end
  return out
 end

 -- Constants
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.DAMAGE_TYPE_PURE = 4
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_HPLOSS = 32
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_BASIC = 2
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 128
 _G.FIND_CLOSEST = 0
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 1
 _G.MODIFIER_EVENT_ON_MANA_GAINED = 2
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 3
 _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 4
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 5
 _G.MODIFIER_PROPERTY_MODEL_SCALE = 6
 _G.MODIFIER_STATE_OUT_OF_GAME = 7
 _G.MODIFIER_STATE_INVULNERABLE = 8
 _G.MODIFIER_STATE_STUNNED = 9
 _G.MODIFIER_STATE_UNSELECTABLE = 10
 _G.MODIFIER_STATE_ROOTED = 11
 _G.MODIFIER_STATE_DISARMED = 12
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 13
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 14
 _G.DOTA_ABILITY_BEHAVIOR_AURA = 512

 -- Stub wardrobe & trace so support.lua stays pure in unit test
 package.loaded["winter.wardrobe"] = { refreshIo = function() end, hide = function() end }
 package.loaded["winter.trace"] = {
  event = function() end,
  log = function() end,
  particleCreate = function() end,
  particlePop = function() end,
  particleDestroy = function() end,
  entityCreate = function() end,
  entityRemove = function() end,
 }

 -- Minimal R harness wrapping winter/support.lua
 local X
 X = {
  epoch = 1,
  fx = {
   link = "particles/units/heroes/hero_wisp/wisp_tether.vpcf",
   dome = "particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf",
   rift = "particles/units/heroes/hero_puck/puck_waning_rift.vpcf",
   healJ = "particles/units/heroes/hero_necrolyte/necrolyte_pulse_friend_explosion.vpcf",
  },
  log = function() end,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  particle = function(key, p, r)
   local id = ParticleManager:CreateParticle(X.fx[key] or key)
   if p then ParticleManager:SetParticleControl(id, 0, p) end
   if r then ParticleManager:SetParticleControl(id, 1, makeVec(r, r, r)) end
   return id
  end,
  pop = function(key, p, r)
   local id = ParticleManager:CreateParticle(X.fx[key] or key)
   if p then ParticleManager:SetParticleControl(id, 0, p) end
   if r then ParticleManager:SetParticleControl(id, 1, makeVec(r, r, r)) end
   ParticleManager:DestroyParticle(id, false)
  end,
  cut = function(id) if id then ParticleManager:DestroyParticle(id, false) end end,
  timer = function(h, delay, f, finish)
   local name = DoUniqueString("wc_pack")
   timers[name] = { name = name, fn = f, finish = finish, h = h, nextAt = now + (delay or 0), active = true }
  end,
  all = function(h, p, r, both)
   return FindUnitsInRadius(h:GetTeamNumber(), p, nil, r, both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY)
  end,
  hurt = function(h, a, u, n) return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n }) end,
  release = function(u, m) if m and not m:IsNull() then m:Destroy() end end,
  safe = function(_, _, q) return q end,
  arc = function() end,
 }

 local mods = {}
 local spells = {}
 local R = {
  X = X,
  C = require("winter.roster_cfg"),
  modules = {},
  spells = {},
  mods = mods,
 }
 function R.mod(name)
  local k = "modifier_wc_" .. name
  local b = class({})
  _G[k] = b
  mods[k] = b
  return b
 end
 function R.buff(h, u, key, d, a)
  return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d })
 end
 function R.val(a, k, f)
  local n = a:GetSpecialValueFor(k)
  return n > 0 and n or f
 end
 function R.foes(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r)) do if u.winterFoe then fn(u) end end
 end
 function R.allies(h, p, r, fn)
  for _, u in ipairs(X.all(h, p, r, true)) do
   if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber() == h:GetTeamNumber() then fn(u) end
  end
 end
 function R.line(key)
  return X.particle(key)
 end
 function R.skill(key, base, cast)
  local cl = class({})
  cl._cast = cast
  cl.GetCaster = function(s) return s._caster end
  _G["wc_" .. key] = cl
  spells[key] = cl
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

 local IoR7 = require("winter.io_r7")
 IoR7.clearPortals()
 do
  local prev=ProjectileManager
  local legs={}
  _G.ProjectileManager={CreateLinearProjectile=function(_,opts) legs[#legs+1]=opts end}
  local pair=IoR7.placePortalPair(999,makeVec(400,0,0),makeVec(4000,0,0),0)
  local src={IsNull=function() return false end}
  local function launch()
   IoR7.linear({Source=src,Ability=src,vSpawnOrigin=makeVec(0,0,0),vVelocity=makeVec(1200,0,0),fDistance=900,ExtraData={wave=3}})
  end
  launch()
  local at=makeVec(400-IoR7.CFG.portalTriggerRadius,0,0)
  assert(#legs==1 and math.abs(legs[1].fDistance-at.x)<.001)
  IoR7.resumeLinear(legs[1].ExtraData,at)
  IoR7.resumeLinear(legs[1].ExtraData,at)
  assert(#legs==2 and legs[2].vSpawnOrigin.x==4000 and legs[2].ExtraData.wave==3)
  assert(math.abs(legs[1].fDistance+legs[2].fDistance-900)<.001)
  launch()
  IoR7.clearPortals(999)
  IoR7.resumeLinear(legs[3].ExtraData,at)
  assert(#legs==4 and math.abs(legs[4].vSpawnOrigin.x-at.x)<.001)
  IoR7.placePortalPair(999,makeVec(400,0,0),makeVec(4000,0,0),0)
  local shots,removed={},nil
  ProjectileManager.CreateTrackingProjectile=function(_,opts) shots[#shots+1]=opts return #shots end
  ProjectileManager.DestroyTrackingProjectile=function(_,id) removed=id end
  IoR7.track({Target=src,vSourceLoc=makeVec(0,0,0),ExtraData={flight=17},bDodgeable=true})
  local stop,exit=IoR7.thinkTracking(makeVec(700,0,0),shots[1].ExtraData)
  assert(removed==1 and #shots==2 and shots[2].Target==src and shots[2].bDodgeable)
  assert(stop.x<400 and exit.x==4000 and shots[2].ExtraData.flight==17)
  assert(not IoR7.endTracking(shots[1].ExtraData))
  assert(IoR7.endTracking(shots[2].ExtraData) and not IoR7.endTracking(shots[2].ExtraData))
  IoR7.clearPortals(999)
  _G.ProjectileManager=prev
 end
 require("winter.support")(R)
 local I = R.modules.wisp
 assert(I and I.filterDamage and I.filterModifierGained and I.cast and I.cleanup, "Io module hooks missing")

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

 local function countActiveTimers()
  local c = 0
  for _, t in pairs(timers) do if t.active then c = c + 1 end end
  return c
 end

 local function countActiveFx()
  local c = 0
  for _ in pairs(activeFx) do c = c + 1 end
  return c
 end

 -- Helper to build fresh Io + allies scenario
 local function setupScenario(onFlags, opts)
  opts = opts or {}
  timers = {}
  damageLog = {}
  lineQueries = {}
  allUnits = {}
  entMap = {}
  activeFx = {}
  fxCreated = {}
  blockedPoints = {}
  onDamageHook = nil
  IoR7.clearPortals()
  IoR7.empathyGuard = false
  IoR7.empathyModGuard = false

  local h = makeUnit("npc_dota_hero_wisp", makeVec(0, 0, 0), { team = 2, hp = opts.ioHp or 1000, maxHp = 1000, shard = opts.shard })
  local tether = makeAbility("wisp_tether", 4, { movespeed = 12, tick_rate = 0.5, damage = 120, damage_to_heal = 50 }, { caster = h, castRange = 1000 })
  local spirits = makeAbility("wisp_spirits", 4, { spirit_duration = 15, hero_damage = 90, hero_hit_radius = 110 }, { caster = h })
  local relocate = makeAbility("wisp_relocate", 3, {}, { caster = h })
  local overcharge = makeAbility("wisp_overcharge", 4, {}, { caster = h })
  h._abilities.wisp_tether = tether
  h._abilities.wisp_spirits = spirits
  h._abilities.wisp_relocate = relocate
  h._abilities.wisp_overcharge = overcharge

  local m = { h = h, on = { onFlags[1], onFlags[2], onFlags[3], onFlags[4] }, links = {}, linksExit = {} }
  h._mods.modifier_winter_gifts = m

  local a1 = makeUnit("npc_dota_hero_sven", makeVec(200, 0, 0), { team = 2, hp = opts.a1Hp or 1000, maxHp = 1000 })
  local a2 = makeUnit("npc_dota_hero_pudge", makeVec(250, 0, 0), { team = 2, hp = 1000, maxHp = 1000 })
  local a3 = makeUnit("npc_dota_hero_lich", makeVec(300, 0, 0), { team = 2, hp = 1000, maxHp = 1000 })
  local a4 = makeUnit("npc_dota_hero_chen", makeVec(350, 0, 0), { team = 2, hp = 1000, maxHp = 1000 })
  local foe = makeUnit("npc_dota_creep_badguys_melee", makeVec(150, 0, 0), { team = 3, hp = 1000, maxHp = 1000, isHero = false, winterFoe = true })
  local illu = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 0), { team = 2, hp = 500, maxHp = 500, isHero = true, isIllusion = true })

  I.sync(m, nil, h, m.on)
  return h, m, tether, a1, a2, a3, a4, foe, illu
 end

 local function castAs(spell, caster, target, pos)
  spell._caster = caster
  spell._cursorTarget = target
  spell._cursorPos = pos
  local m = caster:FindModifierByName("modifier_winter_gifts")
  local orig = caster:FindAbilityByName(R.spells[spell._key] or "")
  spell._cast(m, spell, orig, caster, target, pos)
 end

 spells.link._key = "link"
 spells.rotate._key = "rotate"
 spells.move._key = "move"

 -- =========================================================================
 -- (a) G3 Empathy pre-damage filter prevents lethal hit + recursion guard + dead/invuln safety
 -- =========================================================================
 do
  local h, m, tether, a1, a2, a3, _, foe = setupScenario({ 1, 0, 1, 0 }, { a1Hp = 800, ioHp = 1000 })
  castAs(spells.link, h, a1)
  castAs(spells.link, h, a2)
  castAs(spells.link, h, a3)
  assert(h:HasModifier("modifier_wc_charge"), "charge modifier must attach when G1/G3 active")

  -- Nest I.filterDamage inside ApplyDamage hook to verify zero recursion!
  local nestedApplied = false
  onDamageHook = function(tbl)
   local resNested = I.filterDamage(m, { victim = tbl.victim, attacker = tbl.attacker, damage = tbl.damage })
   if resNested.applied then nestedApplied = true end
  end

  local ft = { entindex_victim_const = a1:entindex(), entindex_attacker_const = foe:entindex(), damage = 1000 }
  local res = I.filterDamage(m, ft)
  assert(res.applied, "Empathy pre-damage filter must apply")
  assert(approx(res.primaryDamage, 750) and approx(ft.damage, 750), "3-link ally must take 750 (75%) pre-damage")
  assert(not nestedApplied, "Nested redirect damage must NOT re-trigger Empathy split")
  -- Simulate engine applying filtered primary damage after filter returns
  a1:SetHealth(a1:GetHealth() - ft.damage)
  assert(a1:IsAlive() and approx(a1:GetHealth(), 50), "Ally with 800 HP must survive 1000 raw hit via pre-damage split (50 HP left)")
  assert(approx(h:GetHealth(), 850), "Io must absorb 150 redirected damage")
  assert(approx(a2:GetHealth(), 950) and approx(a3:GetHealth(), 950), "Other 2 allies must absorb 50 each")

  -- Io lethal hit prevented (1 link -> 85% / 15%)
  local h2, m2, _, b1, b2, b3, _, foe2 = setupScenario({ 1, 0, 1, 0 }, { ioHp = 900 })
  castAs(spells.link, h2, b1)
  castAs(spells.link, h2, b2)
  castAs(spells.link, h2, b3)
  b2._alive = false -- dead ally gets 0
  b3._invuln = true -- invulnerable ally gets 0
  local ftIo = { victim = h2, attacker = foe2, damage = 1000 }
  local resIo = I.filterDamage(m2, ftIo)
  h2:SetHealth(h2:GetHealth() - ftIo.damage)
  assert(resIo.applied and approx(ftIo.damage, 850), "Io must keep 850 (85%)")
  assert(h2:IsAlive() and approx(h2:GetHealth(), 50), "Io with 900 HP must survive 1000 raw hit (50 HP left)")
  for _, entry in ipairs(damageLog) do
   assert(entry.victim ~= b2 and entry.victim ~= b3, "Dead/invulnerable allies must receive ZERO redirected damage")
  end
  -- Opus M3: dead b2 and invulnerable b3 excluded before split so 100% of 1000 damage is conserved across deliverable targets (Io 850 + b1 150 = 1000)
  assert(approx(b1:GetHealth(), 850), "Only deliverable ally b1 takes full 150 redirected share (got HP " .. tostring(b1:GetHealth()) .. ")")

  -- Pre-damage reduction via GetModifierIncomingDamage_Percentage when SetDamageFilter NOT wired
  local h3, m3, _, c1, _, _, _, foe3 = setupScenario({ 1, 0, 1, 0 }, { ioHp = 900 })
  castAs(spells.link, h3, c1)
  local charge = h3:FindModifierByName("modifier_wc_charge")
  local pct = charge:GetModifierIncomingDamage_Percentage({ target = h3, attacker = foe3, damage = 1000 })
  assert(approx(pct, -15, 0.01), "Fallback incoming damage % on Io with 1 link must be -15%")
  h3:SetHealth(h3:GetHealth() - 850)
  charge:OnTakeDamage({ unit = h3, attacker = foe3, damage = 850 })
  assert(h3:IsAlive() and approx(h3:GetHealth(), 50), "Fallback pre-reduction saves Io without double-refund")
  assert(approx(c1:GetHealth(), 850), "Fallback OnTakeDamage redirects 150 to c1")
 end

 -- =========================================================================
 -- (b) G3 Empathy standalone (on[3]=1, on[1]=0) + charge modifier lifecycle
 -- =========================================================================
 do
  local h, m, _, a1, _, _, _, foe = setupScenario({ 0, 0, 1, 0 }, { ioHp = 1000 })
  assert(h:HasModifier("modifier_wc_charge"), "charge modifier must stay attached when G3 is ON (G1 OFF)")
  -- Add native wisp_tether_haste on ally cast by Io
  a1:AddNewModifier(h, nil, "modifier_wisp_tether_haste", { duration = -1 })
  local ft = { victim = a1, attacker = foe, damage = 1000 }
  local res = I.filterDamage(m, ft)
  assert(res.applied and approx(ft.damage, 850) and approx(h:GetHealth(), 850), "Standalone G3 must split via native modifier_wisp_tether_haste")

  -- Transfer (G1 150% heal) must NOT trigger when G1 is OFF
  local charge = h:FindModifierByName("modifier_wc_charge")
  local healsBefore = #a1._heals
  charge:OnHealthGained({ unit = h, gain = 100 })
  assert(#a1._heals == healsBefore, "Standalone G3 must NOT run G1 transfer")

  -- Native wisp_tether cast event tracked before modifier lands; wisp_tether_break clears it
  a1:RemoveModifierByName("modifier_wisp_tether_haste")
  local nativeTether = h:FindAbilityByName("wisp_tether")
  I.cast(m, { unit = h, ability = nativeTether, target = a1 }, h, m.on)
  local ft2 = { victim = h, attacker = foe, damage = 100 }
  local res2 = I.filterDamage(m, ft2)
  assert(res2.applied and approx(ft2.damage, 85), "Standalone G3 must track native wisp_tether cast target")
  I.cast(m, { unit = h, ability = makeAbility("wisp_tether_break", 1, {}, { caster = h }) }, h, m.on)
  local ft3 = { victim = h, attacker = foe, damage = 100 }
  local res3 = I.filterDamage(m, ft3)
  assert(not res3.applied and approx(ft3.damage, 100), "wisp_tether_break must stop standalone G3 split")

  -- Charge modifier removed when both G1 and G3 are OFF
  m.on = { 0, 0, 0, 0 }
  I.sync(m, nil, h, m.on)
  assert(not h:HasModifier("modifier_wc_charge"), "charge modifier must be removed when G1 and G3 are both OFF")
 end

 -- =========================================================================
 -- (c) G3 Empathy modifier duration split + exclusions
 -- =========================================================================
 do
  local h, m, _, a1, a2, a3, _, foe = setupScenario({ 1, 0, 1, 0 })
  castAs(spells.link, h, a1)
  castAs(spells.link, h, a2)
  castAs(spells.link, h, a3)
  a3._invuln = true -- must be skipped when copying

  local mft = {
   entindex_parent_const = a1:entindex(),
   entindex_caster_const = foe:entindex(),
   name_const = "modifier_stunned",
   duration = 10.0,
  }
  local allow, plan = I.filterModifierGained(m, mft)
  -- Opus M3: invulnerable a3 excluded before split so 100% of stun duration is conserved across deliverable targets (a1=7.75, Io=1.5, a2=0.75, sum=10.0)
  assert(allow == true and plan and plan.applied, "Eligible stun modifier must split")
  assert(approx(mft.duration, 7.75), "2-deliverable-link original ally stun duration must be 7.75s (got " .. tostring(mft.duration) .. ")")
  assert(h._mods.modifier_stunned and approx(h._mods.modifier_stunned._duration, 1.5), "Io must gain 1.5s stun")
  assert(a2._mods.modifier_stunned and approx(a2._mods.modifier_stunned._duration, 0.75), "a2 must gain 0.75s stun")
  assert(not a3._mods.modifier_stunned, "Invulnerable ally must NOT gain copied stun")

  -- Internal, permanent, aura, and recursive modifier calls must be ignored
  for _, bad in ipairs({
   { name_const = "modifier_wc_charge", duration = 5.0 },
   { name_const = "modifier_winter_gifts", duration = 5.0 },
   { name_const = "modifier_wisp_tether_haste", duration = 5.0 },
   { name_const = "modifier_item_phase_boots", duration = 3.0 },
   { name_const = "modifier_stunned", duration = -1 },
   { name_const = "modifier_stunned", duration = 0 },
   { name_const = "modifier_some_aura_buff", duration = 4.0, ability = makeAbility("aura_spell", 1, {}, { behavior = DOTA_ABILITY_BEHAVIOR_AURA }) },
  }) do
   bad.entindex_parent_const = a1:entindex()
   local origDur = bad.duration
   local okAllow, badPlan = I.filterModifierGained(m, bad)
   assert(okAllow == true and badPlan == nil and bad.duration == origDur, "Excluded modifier must not split: " .. bad.name_const)
  end
 end

 -- =========================================================================
 -- (d) G1 wc_link CastFilter, CD/mana, Tether MS, portal-routed Shard line damage
 -- =========================================================================
 do
  local h, m, _, a1, a2, a3, a4, foe, illu = setupScenario({ 1, 0, 0, 1 }, { shard = true })
  spells.link._caster = h
  assert(approx(spells.link:GetCooldown(1), 0.4), "wc_link cooldown must be 0.4s")
  assert(approx(spells.link:GetManaCost(1), 15), "wc_link mana cost must be 15")
  assert(spells.link:CastFilterResultTarget(h) == UF_FAIL_CUSTOM, "wc_link must reject self")
  assert(spells.link:CastFilterResultTarget(foe) == UF_FAIL_CUSTOM, "wc_link must reject enemy")
  assert(spells.link:CastFilterResultTarget(illu) == UF_FAIL_CUSTOM, "wc_link must reject illusion")
  assert(spells.link:CastFilterResultTarget(a1) == UF_SUCCESS, "wc_link must allow allied hero")

  local charge = h:FindModifierByName("modifier_wc_charge")
  assert(charge:GetModifierMoveSpeedBonus_Percentage() == 0, "Tether MS must be 0 with 0 links")
  castAs(spells.link, h, a1)
  assert(charge:GetModifierMoveSpeedBonus_Percentage() == 12, "Tether MS must equal wisp_tether movespeed (12) when linked")
  castAs(spells.link, h, a2)
  castAs(spells.link, h, a3)
  do
   local ab=h:FindAbilityByName("wisp_overcharge")
   h:AddNewModifier(h,ab,"modifier_wisp_overcharge",{duration=6})
   local other=a3:AddNewModifier(a4,ab,"modifier_wisp_overcharge",{duration=9})
   I.cast(m,{unit=h,ability=ab},h,m.on)
   stepTimers(now+0.02)
   for _,v in ipairs({a1,a2}) do
    local buff=v:FindModifierByName("modifier_wisp_overcharge")
    assert(buff and buff:GetCaster()==h and buff:GetAbility()==ab and buff:GetRemainingTime()==6)
   end
   assert(a3:FindModifierByName("modifier_wisp_overcharge")==other and other:GetRemainingTime()==9)
   assert(not a4:HasModifier("modifier_wisp_overcharge"))
  end
  assert(spells.link:CastFilterResultTarget(a4) == UF_FAIL_CUSTOM, "wc_link must reject 4th ally when at 3/3")
  assert(spells.link:CastFilterResultTarget(a1) == UF_SUCCESS, "wc_link must still allow toggling off linked ally at 3/3")

  -- Portal-routed Shard line damage: Io(0,0) -> PortalA(300,0) | PortalB(5000,0) -> a1(5400,0)
  castAs(spells.link, h, a2) -- toggle off a2
  castAs(spells.link, h, a3) -- toggle off a3
  a1:SetAbsOrigin(makeVec(5400, 0, 0))
  castAs(spells.move, h, nil, makeVec(300, 0, 0))
  castAs(spells.move, h, nil, makeVec(5000, 0, 0))
  foe:SetAbsOrigin(makeVec(150, 0, 0)) -- on segment 1
  local foeSeg2 = makeUnit("npc_dota_creep_badguys_melee", makeVec(5200, 0, 0), { team = 3, hp = 1000, maxHp = 1000, isHero = false, winterFoe = true })
  local foeMid = makeUnit("npc_dota_creep_badguys_melee", makeVec(2500, 0, 0), { team = 3, hp = 1000, maxHp = 1000, isHero = false, winterFoe = true })
  lineQueries = {}
  damageLog = {}
  I.tick(m, nil, h, m.on)
  assert(#lineQueries == 2, "Shard tether through portal must issue exactly 2 line queries (got " .. #lineQueries .. ")")
  local hitSeg1, hitSeg2, hitMid = 0, 0, 0
  for _, d in ipairs(damageLog) do
   if d.victim == foe then hitSeg1 = hitSeg1 + 1 end
   if d.victim == foeSeg2 then hitSeg2 = hitSeg2 + 1 end
   if d.victim == foeMid then hitMid = hitMid + 1 end
  end
  assert(hitSeg1 == 1 and hitSeg2 == 1 and hitMid == 0, "Shard must hit both portal segments once each and skip empty space between portals")

  -- Unlinking last ally drops Tether MS back to 0 (server AND Client-VM stack sync!)
  castAs(spells.link, h, a1)
  assert(charge:GetModifierMoveSpeedBonus_Percentage() == 0, "Tether MS must return to 0 after unlinking last ally")
  assert(charge:GetStackCount() == 0, "Tether MS stack count must return to 0 after unlinking last ally")
  -- Client-VM read check: flipping IsServer -> false still reports synced stack count
  castAs(spells.link, h, a1)
  assert(charge:GetStackCount() == 12, "Tether MS stack count must sync to 12 when linked")
  local origIsServer = _G.IsServer
  _G.IsServer = function() return false end
  assert(charge:GetModifierMoveSpeedBonus_Percentage() == 12, "Client VM must read synced Tether MS stack (12)")
  _G.IsServer = origIsServer
  castAs(spells.link, h, a1)
  _G.IsServer = function() return false end
  assert(charge:GetModifierMoveSpeedBonus_Percentage() == 0, "Client VM must read 0 after unlink")
  _G.IsServer = origIsServer
 end

 -- =========================================================================
 -- (e) G2 wc_rotate CastFilter
 -- =========================================================================
 do
  local h, m, _, a1, _, _, _, foe, illu = setupScenario({ 0, 1, 0, 0 })
  spells.rotate._caster = h
  assert(spells.rotate:CastFilterResultTarget(h) == UF_FAIL_CUSTOM, "wc_rotate must reject self")
  assert(spells.rotate:CastFilterResultTarget(foe) == UF_FAIL_CUSTOM, "wc_rotate must reject enemy")
  assert(spells.rotate:CastFilterResultTarget(illu) == UF_FAIL_CUSTOM, "wc_rotate must reject illusion")
  assert(spells.rotate:CastFilterResultTarget(a1) == UF_SUCCESS, "wc_rotate must accept allied hero")
  m.rotating = true
  assert(spells.rotate:CastFilterResultTarget(a1) == UF_FAIL_CUSTOM, "wc_rotate must reject while already rotating")
 end

 -- =========================================================================
 -- (f) G4 wc_move Package 5 1-cast TI7 Arcana portal pair, CastFilter, cooldown, 20 Hz thinker, I.cleanup
 -- =========================================================================
 do
  local h, m, _, a1, a2 = setupScenario({ 1, 1, 1, 1 })
  h:SetAbsOrigin(makeVec(0, 0, 0))
  spells.move._caster = h
  assert(approx(spells.move:GetCooldown(1), IoR7.CFG.portalCooldown) and IoR7.CFG.portalCooldown == 12.0, "wc_move cooldown must be 12.0s")

  -- Reject too-close placement (<300) and blocked GridNav
  assert(spells.move:CastFilterResultLocation(makeVec(150, 0, 0)) == UF_FAIL_CUSTOM, "Too-close portal B must be rejected by CastFilterResultLocation")
  blockedPoints[#blockedPoints + 1] = makeVec(900, 0, 0)
  assert(spells.move:CastFilterResultLocation(makeVec(900, 0, 0)) == UF_FAIL_CUSTOM, "Blocked point must be rejected by CastFilterResultLocation")
  assert(spells.move:CastFilterResultLocation(makeVec(1000, 0, 0)) == UF_SUCCESS, "Valid distant portal B must pass CastFilterResultLocation")

  -- Single cast places BOTH portal A (near Io) and portal B (at cursor 1000,0,0) immediately with TI7 Arcana markers!
  castAs(spells.move, h, nil, makeVec(1000, 0, 0))
  assert(m.portals and m.portals.active, "Single cast must immediately activate portal pair A+B")
  assert(countActiveFx() == 2, "Pair A+B must have exactly 2 persistent TI7 marker FX")
  assert(fxCreated[1].path == X.fx.portalA and fxCreated[2].path == X.fx.portalB, "Portal FX must use TI7 Arcana wisp_relocate_marker_ti7* particles")
  assert(fxCreated[1].cps and fxCreated[1].cps[0] ~= nil and fxCreated[1].cps[1] == nil, "Portal A must set CP0 only (CP1 NOT polluted with 110)")
  assert(fxCreated[2].cps and fxCreated[2].cps[0] ~= nil and fxCreated[2].cps[1] == nil, "Portal B must set CP0 only (CP1 NOT polluted with 110)")
  assert(countActiveTimers() == 1, "Portal placement must start exactly 1 high-frequency thinker")

  -- Fast hero steps into A; 0.05s thinker teleports hero to B and prevents ping-pong!
  local portalAVec = makeVec(m.portals.a.x, m.portals.a.y, m.portals.a.z)
  a1:SetAbsOrigin(portalAVec)
  a2:SetAbsOrigin(portalAVec)
  a2:AddNewModifier(h, nil, "modifier_wc_greevil_drag", { duration = 5 })
  stepTimers(now + 0.06)
  for _, rec in ipairs(fxCreated) do
   if rec.path == X.fx.portalTp or rec.path == X.fx.portalTpOut then
    assert(rec.cps and rec.cps[1] == nil, "Portal teleport burst must NOT pollute CP1 with 110")
   end
  end
  assert((a1:GetAbsOrigin() - makeVec(1000, 0, 0)):Length2D() < 20, "0.05s portal thinker must teleport a1 from A to B")
  assert((a2:GetAbsOrigin() - portalAVec):Length2D() < 20, "Hero with Greevils must NOT be teleported through portal")
  local posAfterTp = a1:GetAbsOrigin()
  stepTimers(now + 0.15)
  assert((a1:GetAbsOrigin() - posAfterTp):Length2D() < 1, "Exit lockout must prevent ping-pong back to A")

  -- Add tether link + bigspirit + disabled ability then run I.cleanup(m)
  castAs(spells.link, h, a1)
  R.buff(h, h, "bigspirit", 10, nil)
  local oc = h:FindAbilityByName("wisp_overcharge")
  oc:SetActivated(false)
  m.rotating = true
  m.rotatingDisabled = { [oc] = true }

  I.cleanup(m)
  assert(countActiveFx() == 0, "I.cleanup must destroy ALL portal and tether FX (0 leaks)")
  assert(IoR7.activePortals[h:entindex()] == nil and m.portals == nil, "I.cleanup must clear active portals")
  assert(not h:HasModifier("modifier_wc_charge") and not h:HasModifier("modifier_wc_bigspirit"), "I.cleanup must remove charge and bigspirit modifiers")
  assert(oc:IsActivated() == true and m.rotating == nil, "I.cleanup must restore disabled abilities from Spirits form")
  -- Thinker exits cleanly on next tick
  stepTimers(now + 0.10)
  assert(countActiveTimers() == 0, "Portal thinker must auto-stop after cleanup")

  -- Verify BOTH Portal A (blue entrance) and Portal B (endpoint) refresh cleanly every 2.8s across full 25s lifetime + expiry cleanup
  fxCreated = {}
  local destroyOrder = {}
  local origDestroy = ParticleManager.DestroyParticle
  local origCreate = ParticleManager.CreateParticle
  ParticleManager.DestroyParticle = function(self, id, imm)
   if activeFx[id] then destroyOrder[#destroyOrder + 1] = "D:" .. tostring(activeFx[id]) end
   return origDestroy(self, id, imm)
  end
  ParticleManager.CreateParticle = function(self, path, attach, owner)
   destroyOrder[#destroyOrder + 1] = "C:" .. tostring(path)
   return origCreate(self, path, attach, owner)
  end
  castAs(spells.move, h, nil, makeVec(1000, 0, 0))
  assert(countActiveFx() == 2 and countActiveTimers() == 1)
  local portalACreates, portalBCreates = 0, 0
  -- Advance past first 2.8s refresh and verify both portals refreshed with destroy-before-create ordering
  stepTimers(now + 2.9)
  assert(countActiveFx() == 2, "Exactly 2 persistent portal FX must remain after 2.8s refresh")
  local firstRefreshAIdx, firstDestroyAIdx
  for idx, ev in ipairs(destroyOrder) do
   if ev == "D:" .. X.fx.portalA and not firstDestroyAIdx then firstDestroyAIdx = idx end
   if ev == "C:" .. X.fx.portalA and firstDestroyAIdx and not firstRefreshAIdx then firstRefreshAIdx = idx end
  end
  assert(firstDestroyAIdx and firstRefreshAIdx and firstDestroyAIdx < firstRefreshAIdx,
   "Portal A refresh must destroy & release previous handle before recreating")
  for step = 1, 21 do
   stepTimers(now + 1.0)
   assert(countActiveFx() == 2, "Exactly 2 persistent portal FX must stay active across 25s (step " .. step .. ", got " .. countActiveFx() .. ")")
  end
  ParticleManager.DestroyParticle = origDestroy
  ParticleManager.CreateParticle = origCreate
  for _, rec in ipairs(fxCreated) do
   if rec.path == X.fx.portalA then
    portalACreates = portalACreates + 1
    assert(rec.cps and rec.cps[1] == nil, "Refreshed Portal A must NOT pollute CP1 with 110")
   elseif rec.path == X.fx.portalB then
    portalBCreates = portalBCreates + 1
    assert(rec.cps and rec.cps[1] == nil, "Refreshed Portal B must NOT pollute CP1 with 110")
   end
  end
  assert(portalACreates >= 8, "Portal A must seamlessly refresh every 2.8s across 25s lifetime (got " .. portalACreates .. " creates)")
  assert(portalBCreates >= 8, "Portal B must seamlessly refresh across 25s lifetime (got " .. portalBCreates .. " creates)")
  stepTimers(now + IoR7.CFG.portalDuration - 23.9 + 0.2)
  assert(countActiveFx() == 0 and countActiveTimers() == 0 and IoR7.activePortals[h:entindex()] == nil, "Expired portals must clear FX, state, and auto-stop thinker")
 end

 print("[WC] Io R7 regression tests passed (Empathy pre-damage/standalone/duration, Tether filter/MS/portal-Shard, Rotate filter, Portal VFX/filter/CD/20Hz/cleanup)")
end

local function run()
 local savedG = {}
 for k, v in pairs(_G) do savedG[k] = v end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local ok, err = pcall(runSuite)

 -- Strict restoration of _G and package.loaded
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
