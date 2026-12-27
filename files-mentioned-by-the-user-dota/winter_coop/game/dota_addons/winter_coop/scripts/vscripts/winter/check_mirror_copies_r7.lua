-- Self-contained Lua 5.1 / LuaJIT behavioral test suite for Mirror Copies Final Boss (R7 Direction B).
-- Covers:
--   (a) Spawned copies set wcDuo=true & wcAiPaused=true (preventing arena.step override)
--   (b) Bounded teamBoard peel_request deduplication (cooldown 1.5s, prune before scoring)
--   (c) Real ability readiness (cooldown, level, mana) replacing hardcoded true flags
--   (d) Stunned / hexed / channeling = 0 orders; silenced = 0 spell casts (move/attack allowed)
--   (e) captureBuildSnapshot captures neutral slot, Scepter, Shard & gift flags; spawn applies Scepter/Shard
--   (f) Source 2 uint64 GetBehavior() safety (including legacy executeAction signature)
--   (g) Profiler.recordMatchAction updates Profiler.shared and guards invalid args
--   (h) Mirror.precache(ctx) safe + executable BossPhase patterns (cast_offense/cast_control/peel_ally/focus_target)

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
  },
 }
 return setmetatable(v, mt)
end

local function makeAbility(name, opts)
 opts = opts or {}
 local level = opts.level
 if level == nil then level = 1 end
 local behaviorInt = opts.behaviorInt or 8
 local targetTeam = opts.targetTeam
 local cd = opts.cooldown or 0
 local manaCost = opts.manaCost or 0
 local castRange = opts.castRange or 700
 local fullyCastable = opts.fullyCastable
 local ab = {
  _name = name,
  _level = level,
  _behaviorInt = behaviorInt,
  _targetTeam = targetTeam,
  _cd = cd,
  _manaCost = manaCost,
  _castRange = castRange,
  _hidden = opts.hidden == true,
  _activated = opts.activated ~= false,
  _passive = opts.passive == true,
  _null = false,
 }
 function ab:GetAbilityName() return self._name end
 function ab:GetName() return self._name end
 function ab:GetLevel() return self._level end
 function ab:SetLevel(lv) self._level = lv end
 function ab:IsNull() return self._null end
 function ab:IsHidden() return self._hidden end
 function ab:IsActivated() return self._activated end
 function ab:IsPassive() return self._passive end
 function ab:GetCooldownTimeRemaining() return self._cd end
 function ab:IsCooldownReady() return self._cd <= 0 end
 function ab:GetManaCost() return self._manaCost end
 function ab:GetCastRange() return self._castRange end
 function ab:IsFullyCastable()
  if fullyCastable ~= nil then return fullyCastable end
  return self._level > 0 and self._cd <= 0
 end
 if not opts.omitBehaviorInt then
  function ab:GetBehaviorInt() return self._behaviorInt end
 end
 function ab:GetBehavior()
  if opts.uint64Table then
   return { _uint64_userdata_sim = self._behaviorInt }
  end
  if opts.uint64Userdata and newproxy then
   return newproxy(false)
  end
  return self._behaviorInt
 end
 if targetTeam ~= nil then
  function ab:GetAbilityTargetTeam() return self._targetTeam end
 end
 return ab
end

local function makeItem(name, opts)
 opts = opts or {}
 local it = makeAbility(name, opts)
 return it
end

local function makeUnit(unitName, pos, teamNum, isHero, playerId)
 local u = {
  _name = unitName or "npc_dota_hero_sven",
  _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0),
  _team = teamNum or 3,
  _isHero = isHero == true,
  _playerId = playerId or -1,
  _alive = true,
  _null = false,
  _level = 12,
  _hp = 2000,
  _maxHp = 2000,
  _mana = 800,
  _maxMana = 800,
  _stunned = false,
  _hexed = false,
  _channeling = false,
  _silenced = false,
  _hasScepter = false,
  _abilities = {},
  _items = {},
  _modifiers = {},
  _orders = {},
  _casts = {},
  _controlFlags = {},
 }
 function u:GetUnitName() return self._name end
 function u:GetName() return self._name end
 function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
 function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
 function u:GetTeamNumber() return self._team end
 function u:IsAlive() return self._alive and not self._null end
 function u:IsNull() return self._null end
 function u:GetLevel() return self._level end
 function u:HeroLevelUp() self._level = self._level + 1 end
 function u:GetHealth() return self._hp end
 function u:GetMaxHealth() return self._maxHp end
 function u:SetHealth(v) self._hp = v end
 function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp) * 100 or 0 end
 function u:GetMana() return self._mana end
 function u:GetMaxMana() return self._maxMana end
 function u:SetMana(v) self._mana = v end
 function u:IsStunned() return self._stunned end
 function u:IsHexed() return self._hexed end
 function u:IsChanneling() return self._channeling end
 function u:IsSilenced() return self._silenced end
 function u:HasScepter() return self._hasScepter or self._modifiers["modifier_item_ultimate_scepter_consumed"] ~= nil end
 function u:GetCastRangeBonus() return 0 end
 function u:GetAttackTarget() return nil end
 function u:SetControllableByPlayer(pid, allowed) self._controlFlags[pid] = allowed end
 function u:AddNewModifier(_, _, name)
  local m = { _name = name, IsNull = function() return false end }
  self._modifiers[name] = m
  return m
 end
 function u:HasModifier(name) return self._modifiers[name] ~= nil end
 function u:FindModifierByName(name) return self._modifiers[name] end
 function u:GetAbilityCount() return #self._abilities end
 function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
 function u:FindAbilityByName(name)
  for _, a in ipairs(self._abilities) do
   if a._name == name then return a end
  end
  return nil
 end
 function u:AddAbility(name, opts)
  local a = makeAbility(name, opts)
  self._abilities[#self._abilities + 1] = a
  return a
 end
 function u:GetItemInSlot(slot) return self._items[slot] end
 function u:AddItemByName(name)
  local it = makeItem(name)
  local idx = 0
  while self._items[idx] do idx = idx + 1 end
  self._items[idx] = it
  return it
 end
 function u:MoveToPosition(dest)
  self._orders[#self._orders + 1] = { kind = "move", dest = dest }
 end
 function u:MoveToTargetToAttack(target)
  self._orders[#self._orders + 1] = { kind = "attack", target = target }
 end
 function u:CastAbilityNoTarget(ab)
  self._orders[#self._orders + 1] = { kind = "cast_no_target", ability = ab:GetAbilityName() }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:CastAbilityOnTarget(target, ab)
  self._orders[#self._orders + 1] = { kind = "cast_target", ability = ab:GetAbilityName(), target = target }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:CastAbilityOnPosition(pos, ab)
  self._orders[#self._orders + 1] = { kind = "cast_pos", ability = ab:GetAbilityName(), pos = pos }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:clearLogs()
  self._orders = {}
  self._casts = {}
 end
 return u
end

local function makeHarness()
 local savedGlobals = {}
 local savedLoaded = {}
 local savedPath = package.path
 local touchedKeys = {
  "Vector",
  "GameRules",
  "CreateUnitByName",
  "DOTA_TEAM_GOODGUYS",
  "DOTA_TEAM_BADGUYS",
  "DOTA_ABILITY_BEHAVIOR_HIDDEN",
  "DOTA_ABILITY_BEHAVIOR_PASSIVE",
  "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
  "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
  "DOTA_ABILITY_BEHAVIOR_POINT",
  "DOTA_ABILITY_BEHAVIOR_TOGGLE",
  "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
  "DOTA_UNIT_TARGET_TEAM_ENEMY",
  "DOTA_UNIT_TARGET_TEAM_BOTH",
  "DOTA_ITEM_NEUTRAL_SLOT",
 }
 for _, k in ipairs(touchedKeys) do
  savedGlobals[k] = rawget(_G, k)
 end

 local trackModules = {
  "winter.ai.mirror_copies",
  "winter.ai.player_profiler",
  "winter.encounters.registry",
  "winter.encounters.boss_phase",
  "winter.arena",
  "winter.combat",
  "winter.run",
  "winter.gifts",
  "winter.rng",
  "winter.trace",
 }
 for _, m in ipairs(trackModules) do
  savedLoaded[m] = package.loaded[m]
  package.loaded[m] = nil
 end
 package.loaded["winter.combat"] = { order = function() return false end }

 local src = debug.getinfo(1, "S").source or ""
 local dir = src:match("^@(.+[\\/])")
 if dir then
  local vscriptsDir = dir:gsub("winter[\\/]$", "")
  package.path = vscriptsDir .. "?.lua;" .. package.path
 end

 local now = 10.0
 local spawned = {}

 _G.Vector = makeVec
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_ABILITY_BEHAVIOR_HIDDEN = 1
 _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
 _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
 _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_ITEM_NEUTRAL_SLOT = 16
 _G.GameRules = {
  GetGameTime = function() return now end,
 }
 _G.CreateUnitByName = function(unitName, spawnPos, _, _, _, teamNum)
  local u = makeUnit(unitName, spawnPos, teamNum, false, -1)
  spawned[#spawned + 1] = u
  return u
 end

 local function restore()
  for _, k in ipairs(touchedKeys) do
   rawset(_G, k, savedGlobals[k])
  end
  for _, m in ipairs(trackModules) do
   package.loaded[m] = savedLoaded[m]
  end
  package.path = savedPath
 end

 return {
  getTime = function() return now end,
  setTime = function(t) now = t end,
  spawned = spawned,
  restore = restore,
 }
end

local function makeMockMgr(team, center)
 local BossPhase = require("winter.encounters.boss_phase")
 local tracked = {}
 local mgr = {
  arena = { center = center or makeVec(0, 0, 0), foes = {} },
  team = team or {},
  tracked = tracked,
  bosses = BossPhase.new(nil, { timeFn = function() return GameRules:GetGameTime() end }),
 }
 function mgr:trackEntity(ent, tag)
  tracked[#tracked + 1] = { ent = ent, tag = tag }
 end
 function mgr:getWorldSnapshot()
  local heroes = {}
  for pid, h in pairs(self.team) do
   heroes[#heroes + 1] = {
    playerId = pid,
    entity = h,
    pos = h:GetAbsOrigin(),
    alive = h:IsAlive(),
    hpPct = h:GetHealthPercent(),
    recentDamage = 0,
   }
  end
  return { time = GameRules:GetGameTime(), heroes = heroes }
 end
 return mgr
end

local function run()
 local env = makeHarness()
 local ok, err = pcall(function()
  local Mirror = require("winter.ai.mirror_copies")
  local Profiler = require("winter.ai.player_profiler")
  local Registry = require("winter.encounters.registry")
  local Arena = require("winter.arena")

  Profiler.shared:reset()
  Mirror.init()
  local def = Registry.get("boss_mirror_copies")
  assert(def ~= nil, "boss_mirror_copies must be registered")

  -- (a) Spawned copy has wcDuo == true & wcAiPaused == true; arena.step must NOT override orders
  local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
  h0:AddAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY, manaCost = 140 })
  h0:AddAbility("lina_dragon_slave", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY, manaCost = 110 })
  h0:AddAbility("sven_warcry", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET, manaCost = 60 })
  h0._items[0] = makeItem("item_blink")
  h0._items[DOTA_ITEM_NEUTRAL_SLOT] = makeItem("item_keen_optic")
  h0._hasScepter = true
  h0:AddNewModifier(h0, nil, "modifier_item_aghanims_shard", {})
  package.loaded["winter.gifts"] = { mods = { [0] = { on = { 1, 0, 1, 0 } } } }

  local h1 = makeUnit("npc_dota_hero_lina", makeVec(150, 200, 0), DOTA_TEAM_GOODGUYS, true, 1)
  h1.wcGifts = { 0, 1, 0, 1 }

  local mgr = makeMockMgr({ [0] = h0, [1] = h1 })
  local encState = {}
  def.onStart(mgr, encState)

  local st = encState.mirrorState
  assert(st and #st.copies == 0 and #st.pendingSpawns == 2, "Expected 2 pending mirror copies during 1.0s anticipation lead-in")
  env.setTime(env.getTime() + Mirror.CFG.spawnLeadInSec + Mirror.CFG.spawnSoundStaggerSec + 0.1)
  def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
  assert(#st.copies == 2, "Expected 2 spawned mirror copies after anticipation lead-in")
  local copy0, copy1
  for _, cs in ipairs(st.copies) do
   if cs.profilePlayerId == 0 then copy0 = cs end
   if cs.profilePlayerId == 1 then copy1 = cs end
   assert(cs.entity.wcDuo == true, "Spawned copy must set wcDuo=true")
   assert(cs.entity.wcAiPaused == true, "Spawned copy must set wcAiPaused=true")
   assert(cs.entity._controlFlags[0] == false and cs.entity._controlFlags[1] == false, "Radiant players must have zero control rights")
  end
  assert(copy0 and copy1, "Both player copies must exist")

  -- arena.step must leave Mirror Copies untouched
  local prevFoes = Arena.foes
  Arena.foes = { copy0.entity, copy1.entity }
  copy0.entity:clearLogs()
  copy1.entity:clearLogs()
  Arena.step(mgr.team, true)
  assert(#copy0.entity._orders == 0 and #copy1.entity._orders == 0, "arena.step must NOT override Mirror Copy orders")
  Arena.foes = prevFoes

  -- (e) captureBuildSnapshot captures neutral item, Scepter, Shard & gift flags; spawn applies Scepter/Shard
  local snap0 = copy0.snapshot
  assert(snap0.neutralItem == "item_keen_optic", "Snapshot must capture neutral item slot")
  assert(snap0.hasScepter == true, "Snapshot must capture Scepter via HasScepter()")
  assert(snap0.hasShard == true, "Snapshot must capture Shard modifier")
  assert(snap0.giftFlags and snap0.giftFlags[1] == 1 and snap0.giftFlags[3] == 1 and snap0.giftFlags[2] == 0, "Snapshot must capture G.mods gift flags as pure values")
  assert(copy0.entity:HasModifier("modifier_item_ultimate_scepter_consumed"), "Spawned copy must receive Scepter consumed modifier")
  assert(copy0.entity:HasModifier("modifier_item_aghanims_shard"), "Spawned copy must receive Shard modifier")
  assert(copy0.entity.wcMirrorGiftFlags and copy0.entity.wcMirrorGiftFlags[1] == 1, "Spawned copy must carry pure gift flags copy")
  local foundNeutral = false
  for _, it in pairs(copy0.entity._items) do
   if it:GetAbilityName() == "item_keen_optic" then foundNeutral = true end
  end
  assert(foundNeutral, "Spawned copy must receive captured neutral item")

  -- Mutating source G.mods table must NOT mutate snapshot gift flags
  package.loaded["winter.gifts"].mods[0].on[1] = 0
  assert(snap0.giftFlags[1] == 1, "Snapshot giftFlags must be detached copy (no handle/table alias)")

  -- Also verify hero.wcGifts & consumed Scepter modifier capture
  assert(copy1.snapshot.giftFlags[2] == 1 and copy1.snapshot.giftFlags[4] == 1, "Snapshot must capture hero.wcGifts")
  h1._hasScepter = false
  h1:AddNewModifier(h1, nil, "modifier_item_ultimate_scepter_consumed", {})
  local snap1b = Mirror.captureBuildSnapshot(h1, 1)
  assert(snap1b.hasScepter == true, "Snapshot must detect modifier_item_ultimate_scepter_consumed")

  -- (b) teamBoard never accumulates duplicate peel_request entries over 20 consecutive 0.2s ticks at <42% HP
  copy0.entity:SetHealth(600) -- 30%
  copy1.entity:SetHealth(600) -- 30%
  local t = env.getTime()
  local maxBoardLen = 0
  for i = 1, 20 do
   t = t + 0.20
   env.setTime(t)
   def.onTick(mgr, encState, 0.20, mgr:getWorldSnapshot())
   if #st.teamBoard > maxBoardLen then maxBoardLen = #st.teamBoard end
   assert(#st.teamBoard <= 2, "teamBoard must hold at most 1 active peel_request per copy, got " .. tostring(#st.teamBoard))
   local seenFrom = {}
   for _, req in ipairs(st.teamBoard) do
    if req.kind == "peel_request" then
     assert(not seenFrom[req.fromId], "Duplicate active peel_request detected for " .. tostring(req.fromId))
     seenFrom[req.fromId] = true
    end
   end
  end
  assert(maxBoardLen == 2, "Expected 2 unique peel_request entries (1 per low-HP copy), got " .. tostring(maxBoardLen))

  -- Direct scoreActions test: expired entries pruned before scoring + duplicates from same sender counted once
  local dirtyBoard = {
   { fromId = "mirror_1", kind = "peel_request", expiresAt = t - 1.0 },
   { fromId = "mirror_1", kind = "peel_request", expiresAt = t - 0.1 },
  }
  for i = 1, 10 do
   dirtyBoard[#dirtyBoard + 1] = { fromId = "mirror_1", kind = "peel_request", expiresAt = t + 2.0 }
  end
  local _, _, scoresDup = Mirror.scoreActions(
   { id = "mirror_0", profilePlayerId = 0, hpPct = 80 },
   { time = t, targetDist = 450, allyUnderFire = true, hasDamageReady = true, hasControlReady = true },
   Profiler.shared,
   dirtyBoard
  )
  assert(#dirtyBoard == 10, "Expired entries must be pruned before scoring (got " .. tostring(#dirtyBoard) .. ")")
  local singleBoard = { { fromId = "mirror_1", kind = "peel_request", expiresAt = t + 2.0 } }
  local _, _, scoresOne = Mirror.scoreActions(
   { id = "mirror_0", profilePlayerId = 0, hpPct = 80 },
   { time = t, targetDist = 450, allyUnderFire = true, hasDamageReady = true, hasControlReady = true },
   Profiler.shared,
   singleBoard
  )
  assert(math.abs(scoresDup.peel_ally - scoresOne.peel_ally) < 1e-6, "Duplicate active peel_request entries must not amplify peel_ally score")

  -- (c) Real ability readiness (cooldown, unlearned level=0, insufficient mana)
  local readyUnit = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 0), DOTA_TEAM_BADGUYS, false, -1)
  local abDmg = readyUnit:AddAbility("lina_dragon_slave", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, manaCost = 100 })
  local abCtl = readyUnit:AddAbility("sven_storm_bolt", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY, manaCost = 140 })
  local abDef = readyUnit:AddAbility("sven_warcry", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET, manaCost = 60 })
  local r1 = Mirror.getAbilityReadiness(readyUnit, {})
  assert(r1.hasDamageReady and r1.hasControlReady and r1.hasDefensiveReady, "All 3 ready abilities must report ready")
  abDmg._cd = 4.0
  local r2 = Mirror.getAbilityReadiness(readyUnit, {})
  assert(not r2.hasDamageReady and r2.hasControlReady and r2.hasDefensiveReady, "Damage ability on cooldown must set hasDamageReady=false")
  abCtl._level = 0
  local r3 = Mirror.getAbilityReadiness(readyUnit, {})
  assert(not r3.hasDamageReady and not r3.hasControlReady and r3.hasDefensiveReady, "Unlearned control ability must set hasControlReady=false")
  readyUnit:SetMana(20) -- less than warcry manaCost 60 even though mock IsFullyCastable ignores mana
  local r4 = Mirror.getAbilityReadiness(readyUnit, {})
  assert(not r4.hasDefensiveReady, "Insufficient mana must set hasDefensiveReady=false")
  abDmg._cd = 0
  abCtl._level = 2
  readyUnit:SetMana(800)

  -- (d) Stunned / hexed / channeling = 0 orders; silenced = 0 spell casts (move/attack still allowed)
  local enemy = makeUnit("npc_dota_hero_lycan", makeVec(250, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
  readyUnit._stunned = true
  readyUnit:clearLogs()
  assert(Mirror.executeAction({ entity = readyUnit }, "cast_damage", { entity = enemy }, {}) == false)
  assert(#readyUnit._orders == 0, "Stunned copy must execute 0 orders")
  readyUnit._stunned = false

  readyUnit._hexed = true
  readyUnit:clearLogs()
  assert(Mirror.executeAction({ entity = readyUnit }, "kite_range", { entity = enemy }, {}) == false)
  assert(#readyUnit._orders == 0, "Hexed copy must execute 0 orders")
  readyUnit._hexed = false

  readyUnit._channeling = true
  readyUnit:clearLogs()
  assert(Mirror.executeAction({ entity = readyUnit }, "engage_melee", { entity = enemy }, {}) == false)
  assert(#readyUnit._orders == 0, "Channeling copy must execute 0 orders")
  readyUnit._channeling = false

  -- Silenced: 0 spell casts, attack order allowed
  readyUnit._silenced = true
  readyUnit:clearLogs()
  Mirror.executeAction({ entity = readyUnit }, "cast_damage", { entity = enemy }, {})
  assert(#readyUnit._casts == 0, "Silenced copy must execute 0 spell casts")
  assert(#readyUnit._orders == 1 and readyUnit._orders[1].kind == "attack", "Silenced copy may still attack")
  readyUnit:clearLogs()
  Mirror.executeAction({ entity = readyUnit }, "kite_range", { entity = enemy }, {})
  assert(#readyUnit._casts == 0 and #readyUnit._orders == 1 and readyUnit._orders[1].kind == "move", "Silenced copy may still kite")
  readyUnit._silenced = false

  -- Stunned during onTick also executes 0 orders
  copy0.entity._stunned = true
  copy0.entity:clearLogs()
  copy0.nextDecisionAt = t
  env.setTime(t + 0.5)
  def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
  assert(#copy0.entity._orders == 0, "Stunned copy during onTick must execute 0 orders")
  copy0.entity._stunned = false

  -- (f) Source 2 uint64 GetBehavior() safety (both table sim and userdata without GetBehaviorInt)
  local u64Copy = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 0), DOTA_TEAM_BADGUYS, false, -1)
  u64Copy:AddAbility("sven_storm_bolt", {
   level = 1,
   behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET,
   uint64Table = true,
   omitBehaviorInt = true,
  })
  u64Copy:AddAbility("lina_dragon_slave", {
   level = 1,
   behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT,
   uint64Userdata = true,
   omitBehaviorInt = true,
  })
  local u64Readiness = Mirror.getAbilityReadiness(u64Copy, {})
  assert(u64Readiness.hasControlReady and u64Readiness.hasDamageReady, "uint64 GetBehavior() must not crash readiness inspection")
  Mirror.executeAction(u64Copy, "cast_offense", enemy, env.getTime())

  -- (g) Profiler.recordMatchAction safety & recording
  Profiler.shared:reset()
  assert(Profiler.recordMatchAction(nil, "cast_damage", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction(-1, "cast_damage", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction("bad", "cast_damage", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction(1.5, "cast_damage", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction(0 / 0, "cast_damage", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction(0, "invalid_action", "sven_storm_bolt", 1) == false)
  assert(Profiler.recordMatchAction(0, "cast_damage", "sven_storm_bolt", 1.0) == true)
  assert(Profiler.shared:recordMatchAction(0, "cast_control", "sven_storm_bolt", 2.0) == true)
  assert(Profiler.shared:recordMatchAction(0, "kite_range", nil, 3.0) == true)
  local sum0 = Profiler.shared:getSummary(0)
  assert(sum0 and sum0.totalSamples == 3, "Profiler.recordMatchAction must record valid samples, got " .. tostring(sum0 and sum0.totalSamples))
  assert(sum0.castCounts.cast_damage.sven_storm_bolt > 0, "castCounts must record cast_damage ability")
  assert(sum0.castCounts.cast_control.sven_storm_bolt > 0, "castCounts must record cast_control ability")

  -- (h) MC.precache(ctx) + executable BossPhase patterns
  assert(Mirror.precache({}) == true, "Mirror.precache must be safe no-op returning true")
  local boss0 = mgr.bosses:getBoss("mirror_0")
  assert(boss0 and boss0.meta and boss0.meta.localSchedule == true, "Mirror boss must set meta.localSchedule=true")
  copy0.entity:AddAbility("sven_storm_bolt", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
  st.teamBoard = {}
  copy0.requestCooldowns = {}
  for _, patId in ipairs({ "cast_offense", "cast_control", "peel_ally", "focus_target" }) do
   assert(boss0.patterns[patId], "Missing BossPhase pattern: " .. patId)
   copy0.entity:clearLogs()
   local exOk, exErr = mgr.bosses:executeAttack("mirror_0", patId, { forced = true, target = h0 }, mgr:getWorldSnapshot())
   assert(exOk, "BossPhase pattern failed: " .. patId .. " -> " .. tostring(exErr))
   assert(boss0.activeAttack == nil, "Pattern must finish cleanly so repeat cast_pattern is not wedged: " .. patId)
   assert(#copy0.entity._orders >= 1, "Pattern must issue an action order: " .. patId)
  end
  local sawPeel, sawFocus = false, false
  for _, req in ipairs(st.teamBoard) do
   if req.kind == "peel_request" then sawPeel = true end
   if req.kind == "focus_target" then sawFocus = true end
  end
  assert(sawPeel and sawFocus, "peel_ally and focus_target patterns must post teamBoard signals")

  def.onCleanup(mgr, encState)
  assert(encState.mirrorState == nil, "onCleanup must clear mirrorState")

  -- (i) Wave 2B regressions: melee fallback preferredRange, allyUnderFire self-trigger, swapped wc_* mapping
  Profiler.shared:reset()
  local meleeCopy = makeUnit("npc_dota_hero_sven", makeVec(0, 0, 0), DOTA_TEAM_BADGUYS, false, -1)
  meleeCopy.IsRangedAttacker = function() return false end
  meleeCopy.Script_GetAttackRange = function() return 150 end
  local meleeAct, _, meleeScores = Mirror.scoreActions(
   { id = "melee_test", profilePlayerId = 99, entity = meleeCopy, hpPct = 100 },
   { time = 1, targetDist = 260, hasDamageReady = false, hasControlReady = false, hasDefensiveReady = false },
   Profiler.shared,
   {}
  )
  assert(meleeAct ~= "kite_range" and meleeScores.engage_melee > meleeScores.kite_range,
   "Melee copy with no profile samples must NOT kite away at <330u (got " .. tostring(meleeAct) .. ")")

  -- Ranged copy must NOT Blink into melee when executing engage_melee
  local rangedCopy = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, 0, 0), DOTA_TEAM_BADGUYS, false, -1)
  rangedCopy.IsRangedAttacker = function() return true end
  rangedCopy.Script_GetAttackRange = function() return 625 end
  rangedCopy._items[0] = makeItem("item_blink", { behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT })
  rangedCopy:clearLogs()
  Mirror.executeAction({ entity = rangedCopy }, "engage_melee", makeUnit("npc_dota_hero_sven", makeVec(700, 0, 0), DOTA_TEAM_GOODGUYS, true, 0), {}, { now = 20 })
  assert(#rangedCopy._casts == 0, "Ranged copy must NEVER Blink into melee on engage_melee")

  -- Swapped wc_* abilities (including pack.lua swaps) map back to native Dota abilities at the same level; wc_jump is excluded
  local swapHero = makeUnit("npc_dota_hero_lich", makeVec(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 5)
  swapHero:AddAbility("wc_orbit", { level = 2 })
  swapHero:AddAbility("wc_jump", { level = 2 })
  swapHero:AddAbility("wc_drow_slide_multishot", { level = 3 })
  swapHero:AddAbility("wc_reverse_hook", { level = 4 })
  swapHero:AddAbility("wc_sven_storm_bolt", { level = 4 })
  swapHero:AddAbility("wc_techies_sticky_bomb", { level = 3 })
  swapHero:AddAbility("wc_techies_reactive_tazer", { level = 2 })
  swapHero:AddAbility("wc_techies_suicide", { level = 4 })
  swapHero:AddAbility("wc_primal_beast_trample", { level = 3 })
  swapHero:AddAbility("wc_primal_beast_rock_throw", { level = 1 })
  swapHero:AddAbility("wc_primal_beast_pulverize", { level = 2 })
  local swapSnap = Mirror.captureBuildSnapshot(swapHero, 5)
  local swapMap = {}
  for _, ab in ipairs(swapSnap.abilities) do swapMap[ab.name] = ab.level end
  assert(swapMap["lich_chain_frost"] == 2 and swapMap["wc_jump"] == nil, "wc_orbit must map back to lich_chain_frost and wc_jump must be excluded")
  assert(swapMap["drow_ranger_multishot"] == 3 and swapMap["wc_drow_slide_multishot"] == nil, "wc_drow_slide_multishot must map back to drow_ranger_multishot at same level")
  assert(swapMap["pudge_meat_hook"] == 4, "wc_reverse_hook must map back to pudge_meat_hook at same level")
  assert(swapMap["sven_storm_bolt"] == 4 and swapMap["wc_sven_storm_bolt"] == nil, "wc_sven_storm_bolt must map to sven_storm_bolt")
  assert(swapMap["techies_sticky_bomb"] == 3 and swapMap["wc_techies_sticky_bomb"] == nil, "wc_techies_sticky_bomb must map to techies_sticky_bomb")
  assert(swapMap["techies_reactive_tazer"] == 2 and swapMap["wc_techies_reactive_tazer"] == nil, "wc_techies_reactive_tazer must map to techies_reactive_tazer")
  assert(swapMap["techies_suicide"] == 4 and swapMap["wc_techies_suicide"] == nil, "wc_techies_suicide must map to techies_suicide")
  assert(swapMap["primal_beast_trample"] == 3 and swapMap["wc_primal_beast_trample"] == nil, "wc_primal_beast_trample must map to primal_beast_trample")
  assert(swapMap["primal_beast_rock_throw"] == 1 and swapMap["wc_primal_beast_rock_throw"] == nil, "wc_primal_beast_rock_throw must map to primal_beast_rock_throw")
  assert(swapMap["primal_beast_pulverize"] == 2 and swapMap["wc_primal_beast_pulverize"] == nil, "wc_primal_beast_pulverize must map to primal_beast_pulverize")

  -- allyUnderFire must NOT self-trigger when only self is low HP; peel_ally gated on control/ally-defensive
  local noPeelAct, _, noPeelScores = Mirror.scoreActions(
   { id = "self_low", profilePlayerId = 98, entity = meleeCopy, hpPct = 80 },
   { time = 2, targetDist = 400, allyUnderFire = true, hasDamageReady = true, hasControlReady = false, hasDefensiveReady = true, hasAllyDefensiveReady = false },
   Profiler.shared,
   {}
  )
  assert(noPeelScores.peel_ally == nil and noPeelAct ~= "peel_ally", "peel_ally must be illegal without ready control or ally-defensive spell")

  local enc2 = { mirrorLeadIn = false }
  local h2a = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 0), DOTA_TEAM_GOODGUYS, true, 2)
  local h2b = makeUnit("npc_dota_hero_lina", makeVec(200, 0, 0), DOTA_TEAM_GOODGUYS, true, 3)
  local mgr2 = makeMockMgr({ [2] = h2a, [3] = h2b })
  def.onStart(mgr2, enc2)
  local st2 = enc2.mirrorState
  local cLow, cFull = st2.copies[1], st2.copies[2]
  cLow.entity:AddAbility("sven_storm_bolt", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
  cLow.entity:SetHealth(500) -- 25% HP (< 42%)
  cFull.entity:AddAbility("sven_storm_bolt", { level = 2, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
  cFull.entity:SetHealth(2000) -- 100% HP
  cLow.nextDecisionAt = 0
  cFull.nextDecisionAt = 0
  env.setTime(env.getTime() + 1.0)
  def.onTick(mgr2, enc2, 0.2, mgr2:getWorldSnapshot())
  assert(cLow.lastAction ~= "peel_ally", "Low-HP copy must NOT self-trigger allyUnderFire peel_ally on itself")
  def.onCleanup(mgr2, enc2)
 end)
 env.restore()
 if not ok then error(err) end
 print("[WC] Mirror Copies R7 behavioral self-tests passed")
end

return { run = run }
