-- Pure-Lua + faithful Mock-Dota regression self-test for Techies Gift 4 (Mine Pinball, R7 §17.3.15).
-- Covers:
--   1. Dead/removed mine blast center uses exact cached origin (not victim pos, not neighboring live mine).
--   2. 0-enemy detonation detected in W.tick / W.observe launches Techies + allies with strictly 0 damage;
--      deduplication prevents double launch across W.hurt / W.tick / W.observe; reused entindex still fires.
--   3. Mid-flight pinball chaining cleanly replaces prior modifier_wc_flight via real X.arc / X.lock,
--      projects mid-flight Z to ground before X.safe, caps at maxChainHops = 6, resets on clean landing,
--      and never overwrites a foreign (non-pinball) modifier_wc_flight.
--   4. Negative cases: G4 disabled, boss/illusion targets, foreign hero mine, simultaneous dual-mine death.

local function makeVecClass()
 local Vec = {}
 Vec.__index = Vec
 local function newVec(x, y, z)
  return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, Vec)
 end
 function Vec.__add(a, b) return newVec(a.x + b.x, a.y + b.y, a.z + b.z) end
 function Vec.__sub(a, b) return newVec(a.x - b.x, a.y - b.y, a.z - b.z) end
 function Vec.__mul(a, s)
  if type(a) == "number" then return newVec(a * s.x, a * s.y, a * s.z) end
  return newVec(a.x * s, a.y * s, a.z * s)
 end
 function Vec:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function Vec:Normalized()
  local l = math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
  if l < 1e-6 then return newVec(0, 0, 0) end
  return newVec(self.x / l, self.y / l, self.z / l)
 end
 return newVec
end

local function installMockEnv(VectorFn)
 local state = {
  now = 10.0,
  uniqueId = 0,
  units = {},
  thinks = {},
  damageCalls = 0,
  logs = {},
 }

 local gameMode = {}
 function gameMode:SetContextThink(name, fn, delay)
  state.thinks[name] = { fn = fn, at = state.now + (delay or 0) }
 end

 local function advance(dt, step)
  step = step or 0.02
  local target = state.now + dt
  while state.now < target - 1e-6 do
   state.now = math.min(target, state.now + step)
   local due = {}
   for name, th in pairs(state.thinks) do
    if th.at <= state.now + 1e-6 then
     due[#due + 1] = name
    end
   end
   table.sort(due)
   for _, name in ipairs(due) do
    local th = state.thinks[name]
    if th and th.at <= state.now + 1e-6 then
     local nextDelay = th.fn()
     if nextDelay then
      th.at = state.now + nextDelay
     else
      state.thinks[name] = nil
     end
    end
   end
  end
 end

 local function makeModifier(unit, caster, ability, name, kv)
  local mod = {
   _name = name,
   _unit = unit,
   _caster = caster,
   _ability = ability,
   _null = false,
   _expiresAt = (kv and kv.duration and kv.duration > 0) and (state.now + kv.duration) or nil,
  }
  function mod:IsNull() return self._null end
  function mod:GetName() return self._name end
  function mod:Destroy()
   if self._null then return end
   self._null = true
   if unit._mods[name] == self then
    unit._mods[name] = nil
   end
  end
  function mod:has(kind, slot)
   return unit._giftKind == kind and unit._giftOn and unit._giftOn[slot] == 1
  end
  return mod
 end

 local nextEid = 100
 local function makeUnit(opts)
  nextEid = nextEid + 1
  local u = {
   _eid = opts.entindex or nextEid,
   _name = opts.name or "unit",
   _pos = VectorFn(opts.x or 0, opts.y or 0, opts.z or 0),
   _alive = opts.alive ~= false,
   _null = opts.isNull == true,
   _team = opts.team or 2,
   _isRealHero = opts.isRealHero == true,
   _isIllusion = opts.isIllusion == true,
   _owner = opts.owner,
   _ownerID = opts.ownerID,
   _mods = {},
   _abilities = opts.abilities or {},
   _giftKind = opts.giftKind,
   _giftOn = opts.giftOn,
   winterFoe = opts.winterFoe == true,
   boss = opts.boss == true,
   wcPractice = opts.wcPractice == true,
   wcRiding = opts.wcRiding == true,
  }
  function u:entindex() return self._eid end
  function u:GetUnitName() return self._name end
  function u:IsNull() return self._null end
  function u:IsAlive() return (not self._null) and self._alive end
  function u:GetAbsOrigin() return VectorFn(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = VectorFn(p.x, p.y, p.z) end
  function u:GetTeamNumber() return self._team end
  function u:IsRealHero() return self._isRealHero end
  function u:IsIllusion() return self._isIllusion end
  function u:GetOwnerEntity() return self._owner end
  function u:GetPlayerOwnerID()
   if self._ownerID ~= nil then return self._ownerID end
   return -1
  end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:FindAbilityByName(name) return self._abilities[name] end
  function u:FindModifierByName(name)
   local m = self._mods[name]
   if m and m._expiresAt and state.now >= m._expiresAt then
    m:Destroy()
    return nil
   end
   return m
  end
  function u:HasModifier(name) return u:FindModifierByName(name) ~= nil end
  function u:AddNewModifier(caster, ability, name, kv)
   local prev = self._mods[name]
   if prev then prev:Destroy() end
   local m = makeModifier(self, caster, ability, name, kv)
   self._mods[name] = m
   return m
  end
  if opts.register ~= false then
   state.units[#state.units + 1] = u
  end
  return u
 end

 local function makeAbility(name, caster, radius)
  return {
   _name = name,
   _caster = caster,
   _radius = radius or 500,
   IsNull = function() return false end,
   GetAbilityName = function(self) return self._name end,
   GetCaster = function(self) return self._caster end,
   GetSpecialValueFor = function(self, key)
    if key == "radius" then return self._radius end
    if key == "damage" then return 400 end
    return 0
   end,
  }
 end

 local env = {
  Vector = VectorFn,
  DOTA_TEAM_GOODGUYS = 2,
  DOTA_TEAM_BADGUYS = 3,
  DOTA_UNIT_TARGET_TEAM_BOTH = 3,
  DOTA_UNIT_TARGET_TEAM_ENEMY = 2,
  DOTA_UNIT_TARGET_BASIC = 1,
  DOTA_UNIT_TARGET_HERO = 2,
  DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16,
  FIND_CLOSEST = 1,
  DoUniqueString = function(prefix)
   state.uniqueId = state.uniqueId + 1
   return tostring(prefix or "u") .. "_" .. tostring(state.uniqueId)
  end,
  GameRules = {
   GetGameTime = function() return state.now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return gameMode end,
  },
  GetGroundPosition = function(p) return VectorFn(p.x, p.y, 0) end,
  GetGroundHeight = function() return 0 end,
  GridNav = {
   IsTraversable = function() return true end,
   IsBlocked = function() return false end,
  },
  FindClearSpaceForUnit = function(u, p) u:SetAbsOrigin(VectorFn(p.x, p.y, 0)) end,
  FindUnitsInRadius = function(team, center, _, radius, teamFilter)
   local out = {}
   for _, u in ipairs(state.units) do
    if u:IsAlive() then
     local teamOk = (teamFilter == 3) or (u:GetTeamNumber() ~= team)
     if teamOk then
      local dx, dy = u._pos.x - center.x, u._pos.y - center.y
      if math.sqrt(dx * dx + dy * dy) <= radius + 1e-6 then
       out[#out + 1] = u
      end
     end
    end
   end
   return out
  end,
  ApplyDamage = function()
   state.damageCalls = state.damageCalls + 1
   return 0
  end,
 }

 return {
  state = state,
  env = env,
  advance = advance,
  makeUnit = makeUnit,
  makeAbility = makeAbility,
 }
end

local function run()
 local VectorFn = makeVecClass()
 local mock = installMockEnv(VectorFn)
 local saved = {}
 local keys = {}
 for k in pairs(mock.env) do keys[#keys + 1] = k end
 for _, k in ipairs(keys) do
  saved[k] = _G[k]
  _G[k] = mock.env[k]
 end

 local X = require("winter.pack_common")
 local W = require("winter.waves")
 local origEpoch = X.epoch
 local origLog = X.log
 X.log = function(tag, h, u, a, b)
  mock.state.logs[#mock.state.logs + 1] = { tag = tag, h = h, u = u, a = a, b = b }
 end

 local function resetScenario()
  X.epoch = X.epoch + 1
  mock.state.units = {}
  mock.state.thinks = {}
  mock.state.damageCalls = 0
  mock.state.logs = {}
  mock.state.now = mock.state.now + 10.0
 end

 local function makeTechies(x, y, on)
  local flags = on or { 0, 0, 0, 1 }
  local h = mock.makeUnit({
   name = "npc_dota_hero_techies",
   x = x or 0,
   y = y or 0,
   team = 2,
   isRealHero = true,
   ownerID = 0,
   giftKind = "techies",
   giftOn = flags,
  })
  local landMines = mock.makeAbility("techies_land_mines", h, 500)
  h._abilities.techies_land_mines = landMines
  local giftMod = h:AddNewModifier(h, nil, "modifier_winter_gifts", {})
  return h, landMines, giftMod, flags
 end

 local function countPinballLogs(target)
  local n = 0
  for _, rec in ipairs(mock.state.logs) do
   if rec.tag == "MINE_PINBALL" and (not target or rec.u == target) then n = n + 1 end
  end
  return n
 end

 local function lastPinballLog(target)
  for i = #mock.state.logs, 1, -1 do
   local rec = mock.state.logs[i]
   if rec.tag == "MINE_PINBALL" and rec.u == target then return rec end
  end
  return nil
 end

 local ok, err = pcall(function()
  -- 1a. Dead & removed mine blast center via W.hurt (src == h) uses cached origin,
  --     NOT victim position and NOT neighboring live mine.
  resetScenario()
  local h, landMines, giftMod, on = makeTechies(-900, 0)
  local mineA = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  local mineB = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 420, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mineA)
  W.observe(mineB)
  -- enemy1 is closer to LIVE mineB (dist 170) than DEAD mineA (dist 250)!
  local enemy1 = mock.makeUnit({ name = "npc_wc_creep", x = 250, y = 0, team = 3, winterFoe = true })
  local enemy2 = mock.makeUnit({ name = "npc_wc_creep", x = 100, y = 0, team = 3, winterFoe = true })
  local ally1 = mock.makeUnit({ name = "npc_dota_hero_axe", x = -220, y = 0, team = 2, isRealHero = true })

  -- Mine A explodes and is already dead & removed before W.hurt runs.
  mineA._alive = false
  mineA._null = true
  W.hurt(giftMod, { attacker = h, inflictor = landMines, unit = enemy1, original_damage = 400 }, h, on)
  -- Second W.hurt in same frame from same blast (src == h) must NOT double-launch or touch live mineB.
  W.hurt(giftMod, { attacker = h, inflictor = landMines, unit = enemy2, original_damage = 400 }, h, on)
  assert(countPinballLogs(enemy1) == 1, "1a: enemy1 must launch exactly once")
  assert(countPinballLogs(enemy2) == 1, "1a: enemy2 must launch exactly once (no duplicate launch)")
  assert(countPinballLogs(ally1) == 1, "1a: ally1 must launch exactly once")
  assert(lastPinballLog(enemy1).a == "to_mine", "1a: enemy1 must steer toward neighboring live mineB")
  assert(lastPinballLog(ally1).a == "radial", "1a: ally1 must launch radially from cached dead mineA")
  assert(mock.state.damageCalls == 0, "1a: pinball knockback must deal strictly 0 damage")

  mock.advance(0.8)
  -- ally1 at (-220, 0) pushed away from mineA (0, 0) must land well to the left of -220.
  assert(ally1._pos.x < -600, "1a: ally1 must fly radially left from dead mineA (0,0), got x=" .. tostring(ally1._pos.x))
  -- enemy1 steered to live mineB at (420, 0) must land right at mineB (420, 0).
  assert(math.abs(enemy1._pos.x - 420) < 5, "1a: enemy1 must land at untouched live mineB (420,0), got x=" .. tostring(enemy1._pos.x))
  -- W.tick must NOT re-trigger already-processed mineA, and must keep live mineB intact.
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(enemy1) == 1 and countPinballLogs(ally1) == 1, "1a: W.tick must deduplicate processed mineA")

  -- 1b. Dead & null mine passed directly as e.attacker == mineA still resolves cached blastPos and deduplicates.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(0, 0)
  mineA = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 100, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mineA)
  enemy1 = mock.makeUnit({ name = "npc_wc_creep", x = 220, y = 0, team = 3, winterFoe = true })
  mineA._alive = false
  mineA._null = true
  W.hurt(giftMod, { attacker = mineA, inflictor = landMines, unit = enemy1, original_damage = 400 }, h, on)
  W.hurt(giftMod, { attacker = mineA, inflictor = landMines, unit = enemy1, original_damage = 400 }, h, on)
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 1 and countPinballLogs(enemy1) == 1, "1b: null e.attacker mine must launch once from cached pos")
  mock.advance(0.8)
  assert(h._pos.x < -400, "1b: Techies at (0,0) must fly left away from dead mineA at (100,0), got x=" .. tostring(h._pos.x))
  assert(enemy1._pos.x > 600, "1b: enemy1 at (220,0) must fly right away from dead mineA at (100,0), got x=" .. tostring(enemy1._pos.x))
  assert(mock.state.damageCalls == 0, "1b: strictly 0 damage")

  -- 2a. Zero enemies hit: W.tick detects mine death and launches Techies + ally with 0 damage.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(50, 0)
  local mine1 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  local mine2 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 520, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mine1)
  W.observe(mine2)
  ally1 = mock.makeUnit({ name = "npc_dota_hero_cm", x = -220, y = 0, team = 2, isRealHero = true })
  mine1._alive = false
  mine1._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 1 and countPinballLogs(ally1) == 1, "2a: 0-enemy detonation must launch Techies + ally")
  assert(lastPinballLog(h).a == "to_mine", "2a: Techies must steer toward next live mine2")
  assert(lastPinballLog(ally1).a == "radial", "2a: ally1 out of mine2 reach must launch radially")
  -- Late W.hurt and subsequent W.tick must NOT double-launch.
  W.hurt(giftMod, { attacker = mine1, inflictor = landMines, unit = ally1, original_damage = 0 }, h, on)
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 1 and countPinballLogs(ally1) == 1, "2a: deduplication across W.tick/W.hurt")
  mock.advance(0.8)
  assert(math.abs(h._pos.x - 520) < 5, "2a: Techies must land at mine2 (520,0), got x=" .. tostring(h._pos.x))
  assert(ally1._pos.x < -600, "2a: ally1 must fly radially left, got x=" .. tostring(ally1._pos.x))
  assert(mine2:IsAlive(), "2a: neighboring live mine2 must NOT be script-detonated by ally launch")
  assert(mock.state.damageCalls == 0, "2a: strictly 0 ally damage")

  -- 2b. G4 disabled negative case + W.observe death notification + reused entindex.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(50, 0, { 0, 0, 0, 0 })
  local mineOff = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mineOff)
  mineOff._alive = false
  mineOff._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 0, "2b: dead mine with G4 disabled must not launch")
  on[4] = 1
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 0, "2b: pruned dead mine must not trigger after G4 enabled later")

  local mineObs = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, entindex = 777, register = false })
  W.observe(mineObs)
  mineObs._alive = false
  mineObs._null = true
  W.observe(mineObs)
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 1, "2b: W.observe death notification must launch once and dedup with W.tick")
  mock.advance(0.8)
  -- Reused entindex 777 on brand-new mine must NOT be blocked by dedup entry.
  h:SetAbsOrigin(VectorFn(150, 0, 0))
  local mineReused = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 100, y = 0, team = 2, owner = h, ownerID = 0, entindex = 777, register = false })
  W.observe(mineReused)
  mineReused._alive = false
  mineReused._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(h) == 2, "2b: brand-new mine reusing entindex must still trigger pinball")

  -- 2c. Negative cases: boss, illusion, and foreign hero mine are ignored.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(900, 0)
  local otherHero = mock.makeUnit({ name = "npc_dota_hero_lina", x = 0, y = 0, team = 2, isRealHero = true, ownerID = 1 })
  local foreignMine = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = otherHero, ownerID = 1, register = false })
  local boss = mock.makeUnit({ name = "npc_wc_boss", x = 50, y = 0, team = 3, winterFoe = true, boss = true })
  local illusion = mock.makeUnit({ name = "npc_dota_hero_axe", x = -50, y = 0, team = 2, isRealHero = true, isIllusion = true })
  local foe = mock.makeUnit({ name = "npc_wc_creep", x = 60, y = 0, team = 3, winterFoe = true })
  W.observe(foreignMine)
  foreignMine._alive = false
  foreignMine._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(foe) == 0, "2c: foreign mine must not trigger Techies pinball")
  local ownMine = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(ownMine)
  ownMine._alive = false
  ownMine._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(boss) == 0 and countPinballLogs(illusion) == 0 and countPinballLogs(foe) == 1, "2c: boss & illusion must not launch, regular foe must launch")

  -- 3a. Mid-flight pinball chaining through real X.arc / X.lock, mid-flight Z ground projection,
  --     maxChainHops = 6 cap, clean landing reset, and fresh chain afterwards.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(-1500, 0)
  local runner = mock.makeUnit({ name = "npc_wc_creep", x = -1200, y = 0, team = 3, winterFoe = true })
  local mods = {}
  local hopMine = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = -1250, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(hopMine)
  hopMine._alive = false
  hopMine._null = true
  W.tick(giftMod, nil, h, on)
  assert(runner.wcMinePinballActive == true and runner.wcMineChainHops == 1, "3a: hop 1 must activate pinball state")
  mods[1] = runner:FindModifierByName("modifier_wc_flight")
  assert(mods[1] and not mods[1]:IsNull(), "3a: hop 1 modifier must exist")

  for hop = 2, 6 do
   mock.advance(0.20)
   local midPos = runner:GetAbsOrigin()
   assert(midPos.z > 110, "3a: runner must genuinely be airborne (>110z) at hop " .. hop .. " trigger, got z=" .. tostring(midPos.z))
   local prevX = midPos.x
   local m = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = midPos.x - 40, y = midPos.y, team = 2, owner = h, ownerID = 0, register = false })
   W.observe(m)
   m._alive = false
   m._null = true
   W.tick(giftMod, nil, h, on)
   assert(runner.wcMinePinballActive == true and runner.wcMineChainHops == hop, "3a: mid-flight hop " .. hop .. " must chain cleanly")
   assert(mods[hop - 1]:IsNull(), "3a: prior flight modifier must be destroyed on hop " .. hop)
   mods[hop] = runner:FindModifierByName("modifier_wc_flight")
   assert(mods[hop] and mods[hop] ~= mods[hop - 1] and not mods[hop]:IsNull(), "3a: new flight modifier must be active on hop " .. hop)
   -- Advance 0.10s and assert horizontal displacement actually progressed (proves X.safe grounded mid-flight Z!).
   mock.advance(0.10)
   assert(runner:GetAbsOrigin().x > prevX + 50, "3a: hop " .. hop .. " must move horizontally despite mid-flight Z > 110")
  end

  -- 7th mine mid-flight must be blocked by maxChainHops = 6 without disrupting hop 6!
  local posBefore7 = runner:GetAbsOrigin()
  local mine7 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = posBefore7.x - 30, y = posBefore7.y, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mine7)
  mine7._alive = false
  mine7._null = true
  W.tick(giftMod, nil, h, on)
  assert(runner.wcMineChainHops == 6 and countPinballLogs(runner) == 6, "3a: hop 7 mid-flight must be capped at maxChainHops=6")
  assert(not mods[6]:IsNull() and runner:FindModifierByName("modifier_wc_flight") == mods[6], "3a: hop 6 modifier must stay intact when hop 7 is blocked")

  -- Let hop 6 land cleanly -> active flight clears, while hop cap holds until the 4.0s window expires.
  mock.advance(0.8)
  assert(runner.wcMinePinballActive == false, "3a: clean landing must clear wcMinePinballActive")
  assert(runner.wcMineFlightMod == nil, "3a: clean landing must clear wcMineFlightMod")
  assert(runner.wcMineChainHops == 6 and runner.wcMineHops == 6, "3a: clean landing must preserve hop cap during reset window")
  assert(not runner:HasModifier("modifier_wc_flight"), "3a: clean landing must remove modifier_wc_flight")

  -- After the 4.0s reset window expires, fresh mine 8 can launch a new chain at hop 1.
  mock.advance(3.5)
  local landPos = runner:GetAbsOrigin()
  local mine8 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = landPos.x - 40, y = landPos.y, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mine8)
  mine8._alive = false
  mine8._null = true
  W.tick(giftMod, nil, h, on)
  assert(runner.wcMinePinballActive == true and runner.wcMineChainHops == 1 and countPinballLogs(runner) == 7, "3a: fresh mine after reset window must start a new chain at hop 1")

  -- 3b. Foreign (non-pinball) modifier_wc_flight must NOT be overwritten.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(-1500, 0)
  local foreignTarget = mock.makeUnit({ name = "npc_wc_creep", x = 50, y = 0, team = 3, winterFoe = true })
  local foreignMod = foreignTarget:AddNewModifier(h, landMines, "modifier_wc_flight", { duration = 2.0 })
  local fm = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(fm)
  fm._alive = false
  fm._null = true
  W.tick(giftMod, nil, h, on)
  assert(not foreignMod:IsNull() and foreignTarget:FindModifierByName("modifier_wc_flight") == foreignMod, "3b: non-pinball flight must not be destroyed")
  assert(countPinballLogs(foreignTarget) == 0, "3b: non-pinball flight must not be replaced by pinball")

  -- 3b2. If hop 1's own modifier_wc_flight ended externally and a FOREIGN modifier_wc_flight attached before tick cleanup,
  --      mine 2 MUST NOT destroy the foreign modifier_wc_flight.
  resetScenario()
  h, landMines, giftMod, on = makeTechies(-1500, 0)
  local hijackTarget = mock.makeUnit({ name = "npc_wc_creep", x = 50, y = 0, team = 3, winterFoe = true })
  local hm1 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(hm1); hm1._alive = false; hm1._null = true
  W.tick(giftMod, nil, h, on)
  assert(hijackTarget.wcMinePinballActive == true and hijackTarget.wcMineFlightMod ~= nil, "3b2: hop 1 should launch target")
  hijackTarget.wcMineFlightMod:Destroy()
  local foreignMod2 = hijackTarget:AddNewModifier(h, landMines, "modifier_wc_flight", { duration = 2.0 })
  local hm2 = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = hijackTarget:GetAbsOrigin().x - 30, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(hm2); hm2._alive = false; hm2._null = true
  W.tick(giftMod, nil, h, on)
  assert(not foreignMod2:IsNull() and hijackTarget:FindModifierByName("modifier_wc_flight") == foreignMod2, "3b2: foreign modifier_wc_flight must survive stale pinball fallback")
  assert(countPinballLogs(hijackTarget) == 1, "3b2: mine 2 must not hijack unit held by foreign flight")

  -- 3c. Simultaneous dual-mine death in same tick launches BOTH clusters (mineKnockback must not drop unprocessed dead mine).
  resetScenario()
  h, landMines, giftMod, on = makeTechies(-2000, 0)
  local mineX = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 0, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  local mineY = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = 1500, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  W.observe(mineX)
  W.observe(mineY)
  local allyX = mock.makeUnit({ name = "npc_dota_hero_sven", x = 50, y = 0, team = 2, isRealHero = true })
  local allyY = mock.makeUnit({ name = "npc_dota_hero_lina", x = 1550, y = 0, team = 2, isRealHero = true })
  mineX._alive = false
  mineX._null = true
  mineY._alive = false
  mineY._null = true
  W.tick(giftMod, nil, h, on)
  assert(countPinballLogs(allyX) == 1 and countPinballLogs(allyY) == 1, "3c: both simultaneously dead mines must launch their nearby allies")
  assert(mock.state.damageCalls == 0, "3c: strictly 0 ally damage")

  -- 3d. Pinball clamps destination to ArenaCfg.courtLimit() and ignores non-mine W.hurt (k~=4).
  resetScenario()
  local ArenaCfg = require("winter.arena_cfg")
  local lim = ArenaCfg.courtLimit()
  h, landMines, giftMod, on = makeTechies(lim - 250, 0)
  local edgeMine = mock.makeUnit({ name = "npc_dota_techies_land_mine", x = lim - 120, y = 0, team = 2, owner = h, ownerID = 0, register = false })
  local edgeFoe = mock.makeUnit({ name = "npc_wc_creep", x = lim - 40, y = 0, team = 3, winterFoe = true })
  local stickyAb = mock.makeAbility("techies_sticky_bomb", h, 300)
  W.hurt(giftMod, { attacker = h, inflictor = stickyAb, unit = edgeFoe, original_damage = 200 }, h, on)
  assert(countPinballLogs(edgeFoe) == 0, "3d: non-mine W.hurt must be ignored cleanly")
  W.observe(edgeMine)
  edgeMine._alive = false
  edgeMine._null = true
  W.tick(giftMod, nil, h, on)
  mock.advance(0.8)
  assert(edgeFoe._pos.x <= lim + 1e-3, "3d: pinball destination must clamp inside ArenaCfg.courtLimit(), got x=" .. tostring(edgeFoe._pos.x))
 end)

 X.epoch = origEpoch
 X.log = origLog
 for _, k in ipairs(keys) do _G[k] = saved[k] end
 if not ok then error(err, 0) end
 print("[WC] Techies G4 Mine Pinball self-test passed")
 return true
end

return { run = run }
