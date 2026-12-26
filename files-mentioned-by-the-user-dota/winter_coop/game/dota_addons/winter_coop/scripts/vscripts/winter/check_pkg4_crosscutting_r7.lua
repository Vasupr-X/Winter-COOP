-- Self-contained Lua 5.1 / LuaJIT behavioral L2 tests for Package 4 cross-cutting fixes:
--   (a) Enigma: unique IDs on same-timestamp casts (with and without DoUniqueString),
--       merged eidolon immediately swept from mgr.arena.foes, Black Hole pull skips
--       non-traversable / blocked GridNav cells (with positive control).
--   (b) Evacuation: respects IsReincarnating() (does not finish early while reincarnating outside),
--       Greevil drag skips non-traversable / blocked GridNav cells (with positive control).
--   (c) Duels: clears stale runState.dead / runState.waiting on tournament start,
--       returns all participants to H.pads (and A.center fallback) with full HP/MP & reset CDs on finish.
--   (d) ai_r6_test_tools: boss.extra.aa_blasts and boss.extra.razor_plasma propagate false
--       when underlying cast returns false, and default count cleanly when nil.

local function snapshotTable(t)
 local s = {}
 for k, v in pairs(t) do s[k] = v end
 return s
end

local function restoreAll(origG, origLoaded)
 for k in pairs(_G) do
  if origG[k] == nil then _G[k] = nil end
 end
 for k, v in pairs(origG) do _G[k] = v end
 for k in pairs(package.loaded) do
  if origLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(origLoaded) do package.loaded[k] = v end
end

local function makeVec(x, y, z)
 local v = { x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = s:Length2D()
    if l < 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(s.x / l, s.y / l, 0)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function assertNear(actual, expected, tol, msg)
 assert(math.abs(actual - expected) <= tol,
  string.format("%s (expected=%.3f, actual=%.3f, tol=%.3f)", msg, expected, actual, tol))
end

local function runTests()
 local now = 10.0
 local uidSeq = 0
 local entSeq = 0
 local entById = {}
 local fxSeq = 0
 local modeThinks = {}
 local unitThinks = {}
 local travFn = function() return true end
 local blockFn = function() return false end

 local function advance(dt)
  local target = now + dt
  while now + 1e-6 < target do
   now = math.min(target, now + 0.05)
   local guard = 0
   while guard < 60 do
    guard = guard + 1
    local due = {}
    for _, r in pairs(modeThinks) do if r.nextAt and now >= r.nextAt then due[#due + 1] = r end end
    for _, r in pairs(unitThinks) do if r.nextAt and now >= r.nextAt then due[#due + 1] = r end end
    if #due == 0 then break end
    for _, r in ipairs(due) do
     if r.map[r.key] == r and r.nextAt and now >= r.nextAt then
      r.nextAt = nil
      local nextDelay = r.fn()
      if type(nextDelay) == "number" and r.map[r.key] == r then
       r.nextAt = now + math.max(0, nextDelay)
      elseif r.map[r.key] == r then
       r.map[r.key] = nil
      end
     end
    end
   end
  end
 end

 local function makeAbility(name, level, cd)
  return {
   _name = name, _level = level or 1, _cd = cd or 0,
   GetAbilityName = function(s) return s._name end,
   GetName = function(s) return s._name end,
   GetLevel = function(s) return s._level end,
   IsNull = function() return false end,
   IsHidden = function() return false end,
   IsActivated = function() return true end,
   IsPassive = function() return false end,
   GetCooldownTimeRemaining = function(s) return s._cd end,
   IsCooldownReady = function(s) return s._cd <= 0 end,
   EndCooldown = function(s) s._cd = 0 end,
   GetManaCost = function() return 0 end,
   GetCastRange = function() return 600 end,
   GetBehaviorInt = function() return 8 end,
   GetBehavior = function() return 8 end,
   IsFullyCastable = function(s) return s._level > 0 and s._cd <= 0 end,
  }
 end

 local function makeUnit(name, pos, team, opts)
  opts = opts or {}
  entSeq = entSeq + 1
  local id = entSeq
  local u = {
   _id = id,
   _name = name,
   _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 128),
   _fwd = makeVec(1, 0, 0),
   _team = team or 2,
   _alive = opts.alive ~= false,
   _reincarnating = opts.reincarnating == true,
   _null = false,
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or 1000,
   _mana = opts.mana or 400,
   _maxMana = opts.maxMana or 400,
   _mods = {},
   _abilities = {},
   _items = {},
   _respawnCalls = 0,
   _purgeCalls = 0,
  }
  function u:entindex() return self._id end
  function u:GetUnitName() return self._name end
  function u:GetName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:SetTeam(t) self._team = t end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsReincarnating() return self._reincarnating end
  function u:IsHero() return true end
  function u:IsRealHero() return true end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:SetForwardVector(v) self._fwd = v end
  function u:FaceTowards() end
  function u:GetHullRadius() return 24 end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:GetMana() return self._mana end
  function u:GetMaxMana() return self._maxMana end
  function u:SetMana(v) self._mana = math.max(0, math.min(self._maxMana, v)) end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:RespawnHero() self._respawnCalls = self._respawnCalls + 1; self._alive = true; self._hp = self._maxHp; self._mana = self._maxMana end
  function u:Purge() self._purgeCalls = self._purgeCalls + 1 end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:Kill() self._alive = false; self._hp = 0 end
  function u:Stop() end
  function u:MoveToPosition() end
  function u:MoveToTargetToAttack() end
  function u:SetRenderColor() end
  function u:SetControllableByPlayer() end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:GetBaseDamageMin() return 80 end
  function u:GetBaseDamageMax() return 96 end
  function u:SetBaseDamageMin() end
  function u:SetBaseDamageMax() end
  function u:SetModelScale() end
  function u:StartGesture() end
  function u:EmitSound() end
  function u:StopSound() end
  function u:GetAbilityByIndex(slot) return self._abilities[slot] end
  function u:GetItemInSlot(slot) return self._items[slot] end
  function u:AddNewModifier(_, _, mname, kv)
   local m = {
    _name = mname, _owner = self, _kv = kv, _stacks = 0, _null = false,
    IsNull = function(s) return s._null end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, v) s._stacks = v end,
    AddParticle = function() end,
    Destroy = function(s) s._null = true; if s._owner._mods[mname] == s then s._owner._mods[mname] = nil end end,
   }
   self._mods[mname] = m
   return m
  end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:RemoveModifierByName(mname)
   local m = self._mods[mname]
   if m then m:Destroy() end
  end
  function u:SetContextThink(key, fn, delay)
   local k = tostring(self._id) .. ":" .. tostring(key)
   if fn == nil then unitThinks[k] = nil; return end
   unitThinks[k] = { map = unitThinks, key = k, fn = fn, nextAt = now + math.max(0, delay or 0) }
  end
  entById[id] = u
  return u
 end

 local modeEnt = {
  SetContextThink = function(_, key, fn, delay)
   if fn == nil then modeThinks[key] = nil; return end
   modeThinks[key] = { map = modeThinks, key = key, fn = fn, nextAt = now + math.max(0, delay or 0) }
  end,
 }

 _G.Vector = makeVec
 _G.EntIndexToHScript = function(idx) return entById[idx] end
 _G.RandomVector = function(len) return makeVec(len or 1, 0, 0) end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
 _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
 _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
 _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_ITEM_NEUTRAL_SLOT = 16
 _G.DAMAGE_TYPE_PURE = 4
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.PATTACH_WORLDORIGIN = 2
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_POINT_FOLLOW = 3
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.ACT_DOTA_CAST_ABILITY_1 = 1510
 _G.ACT_DOTA_CAST_ABILITY_3 = 1512
 _G.ACT_DOTA_CAST_ABILITY_4 = 1513
 _G.class = function(base) return base or {} end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.LinkLuaModifier = function() end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheResource = function() end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z or 128) end
 _G.FindClearSpaceForUnit = function(u, p) if u and not u:IsNull() then u:SetAbsOrigin(p) end end
 _G.UTIL_Remove = function(u) if u then u._null = true; u._alive = false end end
 _G.CreateUnitByName = function(name, pos, _, _, _, team) return makeUnit(name, pos, team or 3) end
 _G.StopSoundOn = function() end
 _G.DoUniqueString = function(p) uidSeq = uidSeq + 1; return tostring(p or "u") .. "_" .. uidSeq end
 _G.ApplyDamage = function(spec)
  if spec and spec.victim and spec.victim:IsAlive() then
   spec.victim:SetHealth(spec.victim:GetHealth() - (spec.damage or 0))
  end
  return spec and spec.damage or 0
 end
 _G.GridNav = {
  IsTraversable = function(_, p) return travFn(p) end,
  IsBlocked = function(_, p) return blockFn(p) end,
 }
 _G.ParticleManager = {
  CreateParticle = function() fxSeq = fxSeq + 1; return fxSeq end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function() end,
  DestroyParticle = function() end,
  ReleaseParticleIndex = function() end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return modeEnt end,
 }

 -- Force fresh loads for modules under test
 for _, mod in ipairs({
  "winter.bosses.enigma", "winter.evacuation", "winter.duels",
  "winter.ai_r6_test_tools", "winter.bosses.pack_extra",
 }) do
  package.loaded[mod] = nil
 end

 -- =========================================================================
 -- (a) Enigma: unique IDs, merged eidolon swept from arena.foes, BH pull GridNav
 -- =========================================================================
 do
  local Manager = require("winter.encounters.manager")
  local Combat = require("winter.combat")
  local Run = require("winter.run")
  local Enigma = require("winter.bosses.enigma")
  Enigma.init()

  local hero = makeUnit("npc_dota_hero_sven", makeVec(200, 0, 128), 2)
  local arena = { center = makeVec(0, 0, 128), foes = {}, pending = {}, units = {}, clear = function() end }
  local mgr = Manager.new({ timeFn = function() return now end })
  mgr:bind({ arena = arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
  mgr:start("boss_enigma", 1, now)
  local st = assert(mgr.active.enigmaState)

  -- Same-timestamp casts must produce distinct hazard IDs (with DoUniqueString)
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(0, 0, 128)) == true)
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(50, 0, 128)) == true)
  local pulses = mgr.objects:getHazards({ kind = "enigma_midnight_pulse" })
  assert(#pulses == 2 and pulses[1].id ~= pulses[2].id,
   "Two Midnight Pulse casts at same timestamp must have unique hazard IDs, got " .. #pulses)

  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(0, 0, 128), makeVec(0, 0, 128)) == true)
  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(10, 0, 128), makeVec(10, 0, 128)) == true)
  local holes = mgr.objects:getHazards({ kind = "enigma_black_hole" })
  assert(#holes == 2 and holes[1].id ~= holes[2].id,
   "Two Black Hole casts at same timestamp must have unique hazard IDs, got " .. #holes)

  -- Fallback counter when DoUniqueString is nil must still produce unique hazard IDs
  local Driver = require("winter.bosses.cast_driver")
  local origUnique = _G.DoUniqueString
  local origThink = Driver.think
  local fallbackIds = {}
  local origRegHz = mgr.objects.registerHazard
  mgr.objects.registerHazard = function(self, spec)
   fallbackIds[#fallbackIds + 1] = spec.id
   return origRegHz(self, spec)
  end
  Driver.think = function() end
  _G.DoUniqueString = nil
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(25, 0, 128)) == true)
  assert(Enigma.castMidnightPulse(mgr, st, makeVec(35, 0, 128)) == true)
  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(0, 0, 128), makeVec(0, 0, 128)) == true)
  assert(Enigma.castMovingBlackHole(mgr, st, makeVec(5, 0, 128), makeVec(5, 0, 128)) == true)
  _G.DoUniqueString = origUnique
  Driver.think = origThink
  mgr.objects.registerHazard = origRegHz
  assert(#fallbackIds == 4, "Expected 4 fallback hazard IDs, got " .. #fallbackIds)
  local seenFb = {}
  for _, hid in ipairs(fallbackIds) do
   assert(type(hid) == "string" and hid ~= "" and not seenFb[hid],
    "Fallback hazard ID collision or empty ID: " .. tostring(hid))
   seenFb[hid] = true
  end
  mgr:abort("enigma_pkg4_ids")

  -- Owner-approved Enigma merge (>=5 pairs / 10+ live eidolons, 1.4s cadence):
  -- 11 normal eidolons (5 pairs + 1 unpaired) -> consumed eidolons swept from mgr.arena.foes immediately,
  -- leaving 1 unpaired + 1 tier-1 + 2 tier-2 + boss = 5 entries in arena.foes.
  arena.foes = {}
  mgr:start("boss_enigma", 1, now)
  local st2 = assert(mgr.active.enigmaState)
  local origEidolons = {}
  for i = 1, 11 do
   local e = Enigma.spawnEidolon(mgr, st2, makeVec((i - 1) * 20, 0, 128), false)
   origEidolons[e] = true
  end
  local foesBefore = #arena.foes
  assert(foesBefore == 12, "Expected boss + 11 eidolons in arena.foes, got " .. foesBefore)
  local okMerge, groups = Enigma.tryEidolonMerge(mgr, st2)
  assert(okMerge and groups == 5, "Expected 5 planned eidolon pairs from 11 eidolons")
  -- Advance past 7 x 1.4s = 9.8s merge cadence so sequential pairwise merges execute & sweep consumed eidolons from arena.foes
  advance(10.5)
  assert(not st2.merging, "Merge phase must finish after sequential 1.4s merges complete")
  local aliveOrig = 0
  for _, f in ipairs(arena.foes) do
   if origEidolons[f] then aliveOrig = aliveOrig + 1 end
   assert(not f:IsNull(), "Null entity remained in mgr.arena.foes")
  end
  assert(aliveOrig == 1, "Expected exactly 1 unpaired eidolon left in arena.foes after pairwise merge, got " .. aliveOrig)
  assert(#arena.foes == 5, "Expected boss + 1 unpaired + 1 tier-1 + 2 tier-2 Greater Eidolons in arena.foes, got " .. #arena.foes)

  -- Package 5 §10.3: Black Hole pull is driven by LUA_MODIFIER_MOTION_HORIZONTAL (modifier_wc_enigma_bh_victim)
  -- and respects GridNav:IsTraversable & GridNav:IsBlocked on every motion step!
  require("winter.bosses.modifier_wc_enigma_motion")
  hero:SetAbsOrigin(makeVec(200, 0, 128))
  travFn = function(p) return p.x >= 199 end
  blockFn = function() return false end
  assert(Enigma.castMovingBlackHole(mgr, st2, makeVec(0, 0, 128), makeVec(0, 0, 128)) == true)
  advance(Enigma.CFG.blackHoleWindup + 0.3)
  local victimMod = hero:FindModifierByName("modifier_wc_enigma_bh_victim")
  assert(victimMod ~= nil, "Black Hole must attach modifier_wc_enigma_bh_victim on caught hero")
  local function stepMotion(dt, steps)
   local mInst = setmetatable({ _parent = hero }, { __index = _G.modifier_wc_enigma_bh_victim })
   function mInst:GetParent() return self._parent end
   function mInst:ApplyHorizontalMotionController() return true end
   function mInst:Destroy() end
   mInst:OnCreated(victimMod._kv or {})
   for _ = 1, steps do mInst:UpdateHorizontalMotion(hero, dt) end
  end
  stepMotion(0.05, 4)
  assertNear(hero:GetAbsOrigin().x, 200, 0.01, "Black Hole pull must NOT move hero into untraversable GridNav cell")

  -- Blocked GridNav cell also prevents pull
  travFn = function() return true end
  blockFn = function(p) return p.x < 199 end
  stepMotion(0.05, 4)
  assertNear(hero:GetAbsOrigin().x, 200, 0.01, "Black Hole pull must NOT move hero into GridNav:IsBlocked cell")

  -- Positive control: once traversable & unblocked, hero IS smoothly pulled toward Black Hole
  blockFn = function() return false end
  stepMotion(0.05, 6)
  assert(hero:GetAbsOrigin().x < 195, "Black Hole pull positive control failed: x=" .. hero:GetAbsOrigin().x)
  mgr:abort("enigma_pkg4_done")
 end

 -- =========================================================================
 -- (b) Evacuation: IsReincarnating guard + Greevil drag GridNav check
 -- =========================================================================
 do
  local Evac = require("winter.evacuation")
  local ArenaCfg = require("winter.arena_cfg")
  travFn = function() return true end
  blockFn = function() return false end
  now = 50.0
  local heroSafe = makeUnit("npc_dota_hero_sven", makeVec(ArenaCfg.active().rooms.left.x, 0, 128), 2)
  local heroReinc = makeUnit("npc_dota_hero_wraith_king", makeVec(0, 0, 128), 2, { alive = false, reincarnating = true })
  local team = { [0] = heroSafe, [1] = heroReinc }

  Evac.start({ center = { x = 0, y = 0, z = 0 }, safeRoomId = "left", now = now, team = team })
  local allSafe, safeCount, aliveCount = Evac.tick(team, nil, nil, now)
  assert(allSafe == false, "Evacuation must NOT finish while a hero is reincarnating outside the safe room")
  assert(aliveCount == 2 and safeCount == 1,
   string.format("Expected alive=2, safe=1 during reincarnation, got alive=%d safe=%d", aliveCount, safeCount))

  -- Once reincarnation ends without reviving (actually dead), evacuation may finish
  heroReinc._reincarnating = false
  local allSafe2, safeCount2, aliveCount2 = Evac.tick(team, nil, nil, now)
  assert(allSafe2 == true and safeCount2 == 1 and aliveCount2 == 1,
   "Evacuation should finish once only safe hero remains alive")

  -- Greevil drag must skip non-traversable GridNav cell
  local heroDrag = makeUnit("npc_dota_hero_lina", makeVec(0, 0, 128), 2)
  for i = 1, 4 do
   assert(Evac.latchGreevil(Evac.state.greevils[i], heroDrag, now))
  end
  travFn = function(p) return p.y <= 0 end
  blockFn = function() return false end
  now = now + 0.1
  Evac.tick({ [0] = heroDrag }, nil, nil, now)
  assertNear(heroDrag:GetAbsOrigin().y, 0, 0.01, "Greevil drag must NOT move hero into non-traversable GridNav cell")

  -- Blocked cell also stops drag
  travFn = function() return true end
  blockFn = function(p) return p.y > 0 end
  now = now + 0.1
  Evac.tick({ [0] = heroDrag }, nil, nil, now)
  assertNear(heroDrag:GetAbsOrigin().y, 0, 0.01, "Greevil drag must NOT move hero into blocked GridNav cell")

  -- Positive control: open ground drags hero toward Old Year (+Y)
  blockFn = function() return false end
  now = now + 0.1
  Evac.tick({ [0] = heroDrag }, nil, nil, now)
  assert(heroDrag:GetAbsOrigin().y > 10, "Greevil drag positive control failed: y=" .. heroDrag:GetAbsOrigin().y)
  Evac.cleanup("pkg4_test")
 end

 -- =========================================================================
 -- (c) Duels: clears stale dead/waiting on start; returns & refreshes on end
 -- =========================================================================
 do
  local Duels = require("winter.duels")
  local h1 = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, { hp = 200, maxHp = 1200, mana = 10, maxMana = 500 })
  local h2 = makeUnit("npc_dota_hero_lycan", makeVec(50, 0, 128), 2, { hp = 300, maxHp = 1000, mana = 20, maxMana = 400 })
  h1._abilities[0] = makeAbility("sven_storm_bolt", 4, 14)
  h1._items[0] = makeAbility("item_bkb", 1, 50)
  h2._abilities[0] = makeAbility("lycan_summon_wolves", 4, 30)
  local team = { [0] = h1, [1] = h2 }

  local rs = { dead = { [0] = true, [1] = true }, waiting = { [0] = 999, [1] = 999 } }
  local hall = {
   pads = {
    { v = makeVec(-420, -4408, 19) },
    { v = makeVec(-140, -4408, 19) },
    { v = makeVec(140, -4408, 19) },
    { v = makeVec(420, -4408, 19) },
   },
  }
  _G.GameRules.WinterEncounters = { runState = rs, arena = { center = makeVec(0, 200, 128) } }
  _G.GameRules.WinterTestTools = { hall = hall, s = rs }

  Duels.start(team, 100.0, makeVec(0, 200, 128))
  assert(rs.dead[0] == nil and rs.dead[1] == nil, "Duels.start must clear stale runState.dead entries")
  assert(rs.waiting[0] == nil and rs.waiting[1] == nil, "Duels.start must clear stale runState.waiting entries")

  -- Finish all 3 rounds; kill h2 & drain h1 HP/MP/put CDs on before final tick
  Duels.tick(team, Duels.state.roundEndsAt + 1)
  Duels.tick(team, Duels.state.roundEndsAt + 1)
  h1:SetHealth(150); h1:SetMana(5); h1._abilities[0]._cd = 12; h1._items[0]._cd = 45
  h2:ForceKill(); h2._abilities[0]._cd = 25
  Duels.tick(team, Duels.state.roundEndsAt + 1)

  assert(not Duels.state.active, "Tournament must be inactive after round 3")
  assert(h1:IsAlive() and h2:IsAlive(), "All duel participants must be alive after tournament finish")
  assertNear(h1:GetAbsOrigin().x, -420, 0.1, "Player 0 must return to H.pads[1]")
  assertNear(h1:GetAbsOrigin().y, -4408, 0.1, "Player 0 must return to H.pads[1].y")
  assertNear(h2:GetAbsOrigin().x, -140, 0.1, "Player 1 must return to H.pads[2]")
  assertNear(h2:GetAbsOrigin().y, -4408, 0.1, "Player 1 must return to H.pads[2].y")
  assert(h1:GetHealth() == 1200 and h1:GetMana() == 500, "Winner HP/MP must be restored on tournament finish")
  assert(h1._abilities[0]._cd == 0 and h1._items[0]._cd == 0 and h2._abilities[0]._cd == 0,
   "Ability and item cooldowns must reset on tournament finish")

  -- Fallback when H.pads is unavailable: returns near A.center
  _G.GameRules.WinterTestTools = nil
  package.loaded["winter.hall"] = nil
  _G.GameRules.WinterEncounters = nil
  local centerFallback = makeVec(100, 300, 128)
  Duels.start(team, 300.0, centerFallback)
  for _ = 1, 3 do
   Duels.tick(team, Duels.state.roundEndsAt + 1)
  end
  assert(not Duels.state.active)
  assert(math.abs(h1:GetAbsOrigin().x - centerFallback.x) <= 200 and math.abs(h1:GetAbsOrigin().y - centerFallback.y) <= 10,
   "Fallback return without H.pads must move participants back to A.center")
  assert(math.abs(h2:GetAbsOrigin().x - centerFallback.x) <= 200 and math.abs(h2:GetAbsOrigin().y - centerFallback.y) <= 10,
   "Fallback return without H.pads must move player 1 back to A.center")
 end

 -- =========================================================================
 -- (d) ai_r6_test_tools: aa_blasts & razor_plasma propagate false cleanly
 -- =========================================================================
 do
  local TT = require("winter.test_tools")
  local Mode = require("winter.mode_cfg")
  local ExtraBosses = require("winter.bosses.pack_extra")
  local prevMode = Mode.current
  Mode.current = "test"
  local hero = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2)
  local fakeEnc = { active = { aaState = {}, razorState = {} }, getState = function() return {} end }
  local tools = TT.new({
   team = { [0] = hero },
   runState = { lives = { [0] = 3 }, phase = "rest" },
   run = { hearts = function(s, id) return s.lives[id] or 0 end },
   encounters = fakeEnc,
   arena = { foes = {}, units = {}, center = makeVec(0, 0, 128) },
  })
  require("winter.ai_r6_test_tools").init(tools)

  local origAA = ExtraBosses.ancient_apparition.castMiniIceBlasts
  local origRazor = ExtraBosses.razor.castSyncedPlasmaField
  local seenCount = nil
  ExtraBosses.ancient_apparition.castMiniIceBlasts = function(_, _, c) seenCount = c; return false end
  ExtraBosses.razor.castSyncedPlasmaField = function() return false end

  local okAA, msgAA = tools:execute(0, "boss.extra.aa_blasts", {})
  assert(okAA == false and seenCount == 3 and type(msgAA) == "string",
   "aa_blasts must propagate false and default count to 3 when nil")
  local okRazor, msgRazor = tools:execute(0, "boss.extra.razor_plasma", {})
  assert(okRazor == false and type(msgRazor) == "string",
   "razor_plasma must propagate false when underlying cast returns false")

  ExtraBosses.ancient_apparition.castMiniIceBlasts = function(_, _, c) seenCount = c; return true end
  ExtraBosses.razor.castSyncedPlasmaField = function() return true end
  assert(tools:execute(0, "boss.extra.aa_blasts", { count = 5 }) == true and seenCount == 5)
  assert(tools:execute(0, "boss.extra.razor_plasma", {}) == true)

  ExtraBosses.ancient_apparition.castMiniIceBlasts = origAA
  ExtraBosses.razor.castSyncedPlasmaField = origRazor
  Mode.current = prevMode
 end
end

local M = {}
function M.run()
 local origG = snapshotTable(_G)
 local origLoaded = snapshotTable(package.loaded)
 local ok, err = pcall(runTests)
 restoreAll(origG, origLoaded)
 if not ok then error(err, 0) end
 print("[WC] check_pkg4_crosscutting_r7 passed (Enigma, Evacuation, Duels, TestTools)")
 return true
end

return M
