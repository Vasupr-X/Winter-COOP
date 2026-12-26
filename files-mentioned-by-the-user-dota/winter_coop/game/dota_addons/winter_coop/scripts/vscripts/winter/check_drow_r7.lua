-- Self-contained behavioral checks for Drow Ranger R7 G2/G3 + Marksmanship invariants.
-- Exposes return { run = function() ... end }.

local function run()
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
  function mt:Normalized()
   local len = math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
   if len <= 1e-8 then return makeVec(0, 0, 0) end
   return makeVec(self.x / len, self.y / len, self.z / len)
  end
  function mt:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
  return setmetatable(v, mt)
 end

 local saved = {
  IsServer = _G.IsServer,
  class = _G.class,
  Vector = _G.Vector,
  VectorToAngles = _G.VectorToAngles,
  DoUniqueString = _G.DoUniqueString,
  GameRules = _G.GameRules,
  ParticleManager = _G.ParticleManager,
  GridNav = _G.GridNav,
  GetGroundPosition = _G.GetGroundPosition,
  FindClearSpaceForUnit = _G.FindClearSpaceForUnit,
  FindUnitsInRadius = _G.FindUnitsInRadius,
  CreateUnitByName = _G.CreateUnitByName,
  SpawnEntityFromTableSynchronous = _G.SpawnEntityFromTableSynchronous,
  DoEntFireByInstanceHandle = _G.DoEntFireByInstanceHandle,
  EmitSoundOnLocationWithCaster = _G.EmitSoundOnLocationWithCaster,
  UTIL_Remove = _G.UTIL_Remove,
  ApplyDamage = _G.ApplyDamage,
  DAMAGE_TYPE_PHYSICAL = _G.DAMAGE_TYPE_PHYSICAL,
  DAMAGE_TYPE_MAGICAL = _G.DAMAGE_TYPE_MAGICAL,
  RandomInt = _G.RandomInt,
  RandomFloat = _G.RandomFloat,
  DOTA_TEAM_NEUTRALS = _G.DOTA_TEAM_NEUTRALS,
  DOTA_UNIT_TARGET_TEAM_BOTH = _G.DOTA_UNIT_TARGET_TEAM_BOTH,
  DOTA_UNIT_TARGET_TEAM_ENEMY = _G.DOTA_UNIT_TARGET_TEAM_ENEMY,
  DOTA_UNIT_TARGET_BASIC = _G.DOTA_UNIT_TARGET_BASIC,
  DOTA_UNIT_TARGET_HERO = _G.DOTA_UNIT_TARGET_HERO,
  DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
  FIND_CLOSEST = _G.FIND_CLOSEST,
  PATTACH_ABSORIGIN_FOLLOW = _G.PATTACH_ABSORIGIN_FOLLOW,
  PATTACH_WORLDORIGIN = _G.PATTACH_WORLDORIGIN,
  MODIFIER_STATE_INVULNERABLE = _G.MODIFIER_STATE_INVULNERABLE,
  MODIFIER_STATE_UNSELECTABLE = _G.MODIFIER_STATE_UNSELECTABLE,
  MODIFIER_STATE_NO_HEALTH_BAR = _G.MODIFIER_STATE_NO_HEALTH_BAR,
  MODIFIER_STATE_ROOTED = _G.MODIFIER_STATE_ROOTED,
  MODIFIER_STATE_DISARMED = _G.MODIFIER_STATE_DISARMED,
  MODIFIER_STATE_MAGIC_IMMUNE = _G.MODIFIER_STATE_MAGIC_IMMUNE,
  drow_pkg = package.loaded["winter.second_drow"],
  pack_pkg = package.loaded["winter.pack_common"],
 }

 local function restore()
  _G.IsServer = saved.IsServer
  _G.class = saved.class
  _G.Vector = saved.Vector
  _G.VectorToAngles = saved.VectorToAngles
  _G.DoUniqueString = saved.DoUniqueString
  _G.GameRules = saved.GameRules
  _G.ParticleManager = saved.ParticleManager
  _G.GridNav = saved.GridNav
  _G.GetGroundPosition = saved.GetGroundPosition
  _G.FindClearSpaceForUnit = saved.FindClearSpaceForUnit
  _G.FindUnitsInRadius = saved.FindUnitsInRadius
  _G.CreateUnitByName = saved.CreateUnitByName
  _G.SpawnEntityFromTableSynchronous = saved.SpawnEntityFromTableSynchronous
  _G.DoEntFireByInstanceHandle = saved.DoEntFireByInstanceHandle
  _G.EmitSoundOnLocationWithCaster = saved.EmitSoundOnLocationWithCaster
  _G.UTIL_Remove = saved.UTIL_Remove
  _G.ApplyDamage = saved.ApplyDamage
  _G.DAMAGE_TYPE_PHYSICAL = saved.DAMAGE_TYPE_PHYSICAL
  _G.DAMAGE_TYPE_MAGICAL = saved.DAMAGE_TYPE_MAGICAL
  _G.RandomInt = saved.RandomInt
  _G.RandomFloat = saved.RandomFloat
  _G.DOTA_TEAM_NEUTRALS = saved.DOTA_TEAM_NEUTRALS
  _G.DOTA_UNIT_TARGET_TEAM_BOTH = saved.DOTA_UNIT_TARGET_TEAM_BOTH
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = saved.DOTA_UNIT_TARGET_TEAM_ENEMY
  _G.DOTA_UNIT_TARGET_BASIC = saved.DOTA_UNIT_TARGET_BASIC
  _G.DOTA_UNIT_TARGET_HERO = saved.DOTA_UNIT_TARGET_HERO
  _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = saved.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES
  _G.FIND_CLOSEST = saved.FIND_CLOSEST
  _G.PATTACH_ABSORIGIN_FOLLOW = saved.PATTACH_ABSORIGIN_FOLLOW
  _G.PATTACH_WORLDORIGIN = saved.PATTACH_WORLDORIGIN
  _G.MODIFIER_STATE_INVULNERABLE = saved.MODIFIER_STATE_INVULNERABLE
  _G.MODIFIER_STATE_UNSELECTABLE = saved.MODIFIER_STATE_UNSELECTABLE
  _G.MODIFIER_STATE_NO_HEALTH_BAR = saved.MODIFIER_STATE_NO_HEALTH_BAR
  _G.MODIFIER_STATE_ROOTED = saved.MODIFIER_STATE_ROOTED
  _G.MODIFIER_STATE_DISARMED = saved.MODIFIER_STATE_DISARMED
  _G.MODIFIER_STATE_MAGIC_IMMUNE = saved.MODIFIER_STATE_MAGIC_IMMUNE
  package.loaded["winter.second_drow"] = saved.drow_pkg
  package.loaded["winter.pack_common"] = saved.pack_pkg
 end

 local ok, err = pcall(function()
  local now = 10.0
  local uniq = 0
  local timers = {}
  local particles = { nextId = 0, alive = {}, created = {}, destroyed = {}, released = {}, forwards = {} }
  local unitsPool = {}
  local spawnedModels = {}
  local unstuckCalls = {}
  local entSeq = 0

  _G.IsServer = function() return true end
  _G.class = function()
   local cls = {}
   cls.__index = cls
   return cls
  end
  _G.Vector = makeVec
  _G.VectorToAngles = function(v)
   local yaw = math.deg(math.atan2(v.y, v.x))
   return { x = 0, y = yaw, z = 0 }
  end
  _G.DoUniqueString = function(prefix)
   uniq = uniq + 1
   return tostring(prefix or "u") .. "_" .. uniq
  end
  _G.DOTA_TEAM_NEUTRALS = 4
  _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
  _G.DOTA_UNIT_TARGET_BASIC = 18
  _G.DOTA_UNIT_TARGET_HERO = 1
  _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
  _G.FIND_CLOSEST = 1
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_WORLDORIGIN = 2
  _G.MODIFIER_STATE_INVULNERABLE = 1
  _G.MODIFIER_STATE_UNSELECTABLE = 2
  _G.MODIFIER_STATE_NO_HEALTH_BAR = 3
  _G.MODIFIER_STATE_ROOTED = 4
  _G.MODIFIER_STATE_DISARMED = 5
  _G.MODIFIER_STATE_MAGIC_IMMUNE = 6

  local gameMode = {}
  function gameMode:SetContextThink(name, fn, delay)
   timers[name] = { fn = fn, at = now + (delay or 0) }
  end
  _G.GameRules = {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return gameMode end,
  }

  local function advanceTime(totalSec, step)
   step = step or 0.03
   local target = now + totalSec
   local guard = 0
   while now < target - 1e-6 do
    guard = guard + 1
    assert(guard < 1000, "timer advance guard triggered")
    now = math.min(target, now + step)
    local due = {}
    for name, entry in pairs(timers) do
     if entry.at <= now + 1e-6 then due[#due + 1] = name end
    end
    table.sort(due)
    for _, name in ipairs(due) do
     local entry = timers[name]
     if entry and entry.at <= now + 1e-6 then
      local nextDelay = entry.fn()
      if nextDelay then
       entry.at = now + nextDelay
      else
       timers[name] = nil
      end
     end
    end
   end
  end

  local function activeParticleCount()
   local n = 0
   for _ in pairs(particles.alive) do n = n + 1 end
   return n
  end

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
   SetParticleControlForward = function(_, id, cp, vec)
    particles.forwards[id] = { cp = cp, vec = vec }
   end,
   DestroyParticle = function(_, id, immediate)
    particles.destroyed[id] = true
    particles.alive[id] = nil
   end,
   ReleaseParticleIndex = function(_, id)
    particles.released[id] = true
    particles.alive[id] = nil
   end,
  }

  _G.GridNav = {
   IsTraversable = function() return true end,
   IsBlocked = function() return false end,
  }
  _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, 0) end
  _G.FindClearSpaceForUnit = function(u, q)
   unstuckCalls[#unstuckCalls + 1] = { unit = u, pos = q }
  end
  _G.FindUnitsInRadius = function(_, center, _, radius)
   local out = {}
   for _, u in ipairs(unitsPool) do
    if (u:GetAbsOrigin() - center):Length2D() <= radius then
     out[#out + 1] = u
    end
   end
   return out
  end
  _G.CreateUnitByName = function(name, pos)
   entSeq = entSeq + 1
   local id = entSeq
   local model = {
    name = name,
    pos = makeVec(pos.x, pos.y, pos.z),
    angles = nil,
    removed = false,
    IsNull = function(self) return self.removed end,
    IsAlive = function(self) return not self.removed end,
    entindex = function() return id end,
    GetUnitName = function(self) return self.name end,
    AddNewModifier = function() end,
    SetHullRadius = function() end,
    SetAbsOrigin = function(self, p) self.pos = makeVec(p.x, p.y, p.z) end,
    GetAbsOrigin = function(self) return self.pos end,
    SetAngles = function(self, p, y, r) self.angles = { p = p, y = y, r = r } end,
   }
   spawnedModels[#spawnedModels + 1] = model
   return model
  end
  _G.SpawnEntityFromTableSynchronous = function(kind, kv)
   entSeq = entSeq + 1
   local id = entSeq
   return {
    kind = kind,
    origin = kv.origin,
    removed = false,
    IsNull = function(self) return self.removed end,
    entindex = function() return id end,
   }
  end
  _G.DoEntFireByInstanceHandle = function() end
  _G.EmitSoundOnLocationWithCaster = function() end
  _G.UTIL_Remove = function(o) if o then o.removed = true end end
  _G.DAMAGE_TYPE_PHYSICAL = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.ApplyDamage = function(t)
   if t and t.victim and t.victim.hp then
    t.victim.hp = math.max(0, t.victim.hp - (t.damage or 0))
   end
   return t and t.damage or 0
  end
  _G.RandomInt = function(a) return a end
  _G.RandomFloat = function(a) return a end

  local function makeHero(pos, fwd)
   entSeq = entSeq + 1
   local id = entSeq
   local hero = {
    pos = makeVec(pos.x, pos.y, pos.z),
    fwd = makeVec(fwd.x, fwd.y, fwd.z),
    alive = true,
    channeling = true,
    stunned = false,
    rooted = false,
    idealSpeed = 350,
   }
   function hero:IsNull() return false end
   function hero:IsAlive() return self.alive end
   function hero:IsChanneling() return self.channeling end
   function hero:IsStunned() return self.stunned end
   function hero:IsRooted() return self.rooted end
   function hero:GetIdealSpeed() return self.idealSpeed end
   function hero:GetAbsOrigin() return self.pos end
   function hero:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
   function hero:GetForwardVector() return self.fwd end
   function hero:GetTeamNumber() return 2 end
   function hero:entindex() return id end
   function hero:GetUnitName() return "npc_dota_hero_drow_ranger" end
   function hero:HasModifier() return false end
   return hero
  end

  local function makeAbility(cursor)
   return {
    GetCursorPosition = function() return cursor end,
    GetSpecialValueFor = function(_, key)
     if key == "wave_speed" then return 1200 end
     if key == "wave_width" then return 250 end
     if key == "wave_length" then return 900 end
     return 0
    end,
    GetLevel = function() return 4 end,
    GetAbilityName = function() return "drow_ranger_wave_of_silence" end,
   }
  end

  -- Reload pack_common & second_drow cleanly against our mock API.
  package.loaded["winter.pack_common"] = nil
  package.loaded["winter.second_drow"] = nil
  local X = require("winter.pack_common")
  -- Mirror precached particle keys declared by winter/second.lua.
  X.fx.shardBase = "particles/units/heroes/hero_tusk/tusk_ice_shards_base.vpcf"
  X.fx.shardCrystal = "particles/units/heroes/hero_tusk/tusk_ice_shards_crystal.vpcf"
  X.fx.shard = "particles/units/heroes/hero_tusk/tusk_ice_shards_model.vpcf"
  X.fx.snowend = "particles/units/heroes/hero_tusk/tusk_snowball_destroy.vpcf"
  X.fx.frosthit = "particles/units/heroes/hero_drow/drow_frost_arrow_explosion.vpcf"
  X.fx.frostbite = "particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf"
  X.fx.scroll = "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_scroll.vpcf"
  X.fx.flashJ = "particles/units/heroes/hero_juggernaut/juggernaut_crit_tgt.vpcf"
  local D = require("winter.second_drow")

  -- (a) Channel interrupt stops G3 slide immediately & cleans up trail particles/state.
  local heroA = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  local mA = { h = heroA, on = { 0, 0, 1, 0 }, marks = {} }
  local createdBeforeA = #particles.created
  D.startSlideMultishot(mA, makeAbility(makeVec(500, 0, 0)))
  assert(mA.slideState and mA.slideState.active, "slideState must start active")
  advanceTime(0.30, 0.03)
  assert(heroA.pos.x < -100, "hero must slide backwards opposite facing (+X -> -X)")
  local spawnedA = #particles.created - createdBeforeA
  assert(spawnedA >= 2, "periodic ground trail bursts must spawn during slide")
  local posAtInterrupt = heroA.pos.x
  heroA.channeling = false
  advanceTime(0.03, 0.03)
  assert(mA.slideState == nil, "slideState must clear immediately on channel interrupt")
  assert(activeParticleCount() == 0, "all trail particles must be destroyed on interrupt")
  for i = createdBeforeA + 1, #particles.created do
   local pid = particles.created[i].id
   assert(particles.destroyed[pid] and particles.released[pid], "trail particle must be destroyed & released")
  end
  advanceTime(0.30, 0.03)
  assert(math.abs(heroA.pos.x - posAtInterrupt) < 1e-6, "hero must stop sliding immediately after channel interrupt")

  -- (a2) Trail burst count stays capped over full 2.5s slide and cleans up on natural end.
  local heroCap = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  local mCap = { h = heroCap, on = { 0, 0, 1, 0 }, marks = {} }
  local maxAliveSeen = 0
  local createdBeforeCap = #particles.created
  D.startSlideMultishot(mCap, makeAbility(makeVec(500, 0, 0)))
  for _ = 1, 90 do
   advanceTime(0.03, 0.03)
   local alive = activeParticleCount()
   if alive > maxAliveSeen then maxAliveSeen = alive end
  end
  assert(#particles.created - createdBeforeCap >= 12, "full slide must emit periodic trail bursts")
  assert(maxAliveSeen <= 6, "active icy trail particles must stay capped (<= 6), got " .. maxAliveSeen)
  assert(mCap.slideState == nil and activeParticleCount() == 0, "full slide must finish cleanly with 0 leaks")

  -- (a3) Grace window (15 ticks / ~0.45s) waits for delayed IsChanneling() (e.g. tick 5); staying false aborts cleanly.
  local heroLate = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  heroLate.channeling = false
  local mLate = { h = heroLate, on = { 0, 0, 1, 0 }, marks = {} }
  D.startSlideMultishot(mLate, makeAbility(makeVec(500, 0, 0)))
  advanceTime(0.12, 0.03)
  assert(mLate.slideState ~= nil and heroLate.pos.x == 0, "grace window must wait through tick 4 without premature movement or cancel")
  heroLate.channeling = true
  advanceTime(0.06, 0.03)
  assert(heroLate.pos.x < -10, "slide must begin once channeling flips true on tick 5")
  heroLate.channeling = false
  advanceTime(0.03, 0.03)
  assert(mLate.slideState == nil and activeParticleCount() == 0, "interrupt after late start must clean up")

  local heroNoCh = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  heroNoCh.channeling = false
  local mNoCh = { h = heroNoCh, on = { 0, 0, 1, 0 }, marks = {} }
  D.startSlideMultishot(mNoCh, makeAbility(makeVec(500, 0, 0)))
  advanceTime(0.51, 0.03)
  assert(mNoCh.slideState == nil and heroNoCh.pos.x == 0 and activeParticleCount() == 0, "non-channeling cast must abort after 15-tick grace window with 0 movement")

  -- (b) Changing hero forward vector mid-channel updates slideDir opposite new facing (+ fallback on zero vector).
  local heroB = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  local mB = { h = heroB, on = { 0, 0, 1, 0 }, marks = {} }
  D.startSlideMultishot(mB, makeAbility(makeVec(500, 0, 0)))
  advanceTime(0.15, 0.03)
  local beforeTurn = makeVec(heroB.pos.x, heroB.pos.y, 0)
  assert(beforeTurn.x < -50 and math.abs(beforeTurn.y) < 1e-6, "initial slide must move along -X")
  heroB.fwd = makeVec(0, 1, 0)
  advanceTime(0.15, 0.03)
  local afterTurn = makeVec(heroB.pos.x, heroB.pos.y, 0)
  assert(math.abs(afterTurn.x - beforeTurn.x) < 1e-4 and afterTurn.y < -50, "mid-channel turn to +Y must slide along -Y")
  assert(math.abs(mB.slideState.slideDir.x) < 1e-6 and math.abs(mB.slideState.slideDir.y + 1) < 1e-6, "slideDir must equal (0,-1,0)")
  -- Zero forward vector keeps last valid slideDir instead of NaN or (0,0,0).
  heroB.fwd = makeVec(0, 0, 0)
  advanceTime(0.06, 0.03)
  assert(heroB.pos.y < afterTurn.y - 10, "zero forward vector must preserve last valid slideDir")
  heroB.alive = false
  advanceTime(0.03, 0.03)
  assert(mB.slideState == nil and activeParticleCount() == 0, "hero death must stop slide and leak 0 trail particles")

  -- (c) G2 "П"-wall orients side wings perpendicular to crossbar & unstucks front crossbar + both side wings.
  local cfg = require("winter.second_cfg").drow_ranger
  local halfW = (math.max(5, cfg.segments) - 1) / 2 * cfg.spacing
  local center = makeVec(cfg.wallDistance, 0, 0)
  local function makeDummy(pos, flying)
   entSeq = entSeq + 1
   local id = entSeq
   return {
    pos = makeVec(pos.x, pos.y, 0),
    hp = 1000,
    winterFoe = true,
    IsNull = function() return false end,
    IsAlive = function() return true end,
    entindex = function() return id end,
    GetUnitName = function() return "npc_dota_creature_dummy" end,
    GetHealth = function(self) return self.hp end,
    GetAbsOrigin = function(self) return self.pos end,
    HasModifier = function(_, name) return flying and name == "modifier_wc_flight" or false end,
   }
  end
  local uCross = makeDummy(makeVec(center.x + 10, 0, 0), false)
  local uLeft = makeDummy(makeVec(center.x - 120, -halfW + 10, 0), false)
  local uRight = makeDummy(makeVec(center.x - 120, halfW - 10, 0), false)
  local uPocket = makeDummy(makeVec(center.x - 120, 0, 0), false)
  local uFarBack = makeDummy(makeVec(center.x - 320, halfW, 0), false)
  local uFlight = makeDummy(makeVec(center.x - 120, -halfW, 0), true)
  unitsPool = { uCross, uLeft, uRight, uPocket, uFarBack, uFlight }
  spawnedModels = {}
  unstuckCalls = {}
  particles.forwards = {}
  local heroC = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  local mC = { h = heroC, on = { 0, 1, 0, 0 }, marks = {} }
  local wallCreatedBefore = #particles.created
  D.wall(mC, makeAbility(makeVec(cfg.wallDistance, 0, 0)))
  advanceTime(cfg.wallDistance / 1200 + 0.05, 0.03)
  local crossModels, leftModels, rightModels = 0, 0, 0
  for _, mdl in ipairs(spawnedModels) do
   if math.abs(mdl.pos.x - center.x) < 1e-3 then
    assert(math.abs(mdl.angles.y - 0) <= 12.01, "crossbar model yaw must face +X (0 +/- 12 deg), got " .. tostring(mdl.angles.y))
    crossModels = crossModels + 1
   elseif mdl.pos.y < -halfW + 1e-3 then
    assert(math.abs(mdl.angles.y + 90) <= 12.01, "left wing model yaw must face -Y (-90 +/- 12 deg), got " .. tostring(mdl.angles.y))
    leftModels = leftModels + 1
   elseif mdl.pos.y > halfW - 1e-3 then
    assert(math.abs(mdl.angles.y - 90) <= 12.01, "right wing model yaw must face +Y (90 +/- 12 deg), got " .. tostring(mdl.angles.y))
    rightModels = rightModels + 1
   end
  end
  assert(crossModels == cfg.segments, "expected " .. cfg.segments .. " crossbar models, got " .. crossModels)
  assert(leftModels == 3 and rightModels == 3, "expected 3 left & 3 right wing models")
  local sawLeftFwd, sawRightFwd = false, false
  for _, f in pairs(particles.forwards) do
   if math.abs(f.vec.x) < 1e-3 and math.abs(f.vec.y + 1) < 1e-3 then sawLeftFwd = true end
   if math.abs(f.vec.x) < 1e-3 and math.abs(f.vec.y - 1) < 1e-3 then sawRightFwd = true end
  end
  assert(sawLeftFwd and sawRightFwd, "shard particle forwards must orient perpendicular along -side and +side")
  local unstuckSet = {}
  for _, c in ipairs(unstuckCalls) do unstuckSet[c.unit] = true end
  assert(unstuckSet[uCross], "unit overlapping front crossbar must be unstucked")
  assert(unstuckSet[uLeft], "unit overlapping left side wing must be unstucked")
  assert(unstuckSet[uRight], "unit overlapping right side wing must be unstucked")
  assert(not unstuckSet[uPocket], "unit inside open pocket must not be unstucked")
  assert(not unstuckSet[uFarBack], "unit behind wing tip must not be unstucked")
  assert(not unstuckSet[uFlight], "flying unit must not be unstucked")

  -- Wait for wall expiration and verify every persistent wall particle is destroyed & released (one-shot burst released immediately).
  advanceTime(cfg.wallTime + 0.5, 0.05)
  for i = wallCreatedBefore + 1, #particles.created do
   local rec = particles.created[i]
   local pid = rec.id
   if rec.path and rec.path:find("tusk_ice_shards_ground_burst", 1, true) then
    assert(particles.released[pid], "one-shot wall burst particle must be released")
   else
    assert(particles.destroyed[pid] and particles.released[pid], "persistent wall particle must be destroyed & released")
   end
  end
  assert(activeParticleCount() == 0, "wall cleanup must destroy and release all shard particles")

  -- (d) Multishot does NOT consume or proc Marksmanship 500% marks (only direct auto-attack does).
  local heroD = makeHero(makeVec(0, 0, 0), makeVec(1, 0, 0))
  local foe = makeDummy(makeVec(400, 0, 0), false)
  local mD = { h = heroD, on = { 0, 0, 1, 1 }, marks = {} }
  local markFx = X.particle("scroll", nil, nil, foe)
  mD.marks[foe] = { at = now + 5.0, fx = markFx }
  assert(D.bonus(mD, foe) == 400, "marked target must have +400% (500% total) Marksmanship bonus")
  D.startSlideMultishot(mD, makeAbility(makeVec(500, 0, 0)))
  advanceTime(0.45, 0.03)
  heroD.channeling = false
  advanceTime(0.03, 0.03)
  assert(mD.marks[foe] ~= nil, "sliding Multishot must NOT consume Marksmanship mark")
  assert(D.bonus(mD, foe) == 400, "Marksmanship mark bonus must remain intact after sliding Multishot")
  -- Direct auto-attack consume clears mark cleanly.
  D.consume(mD, foe)
  assert(mD.marks[foe] == nil and D.bonus(mD, foe) == 0, "direct auto-attack consume must clear mark")
  assert(particles.destroyed[markFx] and particles.released[markFx], "mark particle must be destroyed & released")
  assert(activeParticleCount() == 0, "all particles must be released after mark consume")
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] check_drow_r7 passed")
 return true
end

return { run = run }
