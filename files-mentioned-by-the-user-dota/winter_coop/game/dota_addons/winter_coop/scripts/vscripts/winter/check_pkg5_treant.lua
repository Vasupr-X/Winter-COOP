-- Behavioral regression & verification suite for Wave 5B Track 2 (Boss 2.4.2 Treant Protector Pkg5).
-- Covers:
--   (a) Procedural forest labyrinth scaled via winter.arena_cfg.active() (current_6000 & enlarged_9000):
--       0 trees inside central clearing, >= 20 navigable pines outside clearing, clear cardinal corridors,
--       tree_pine_01_heavysnow.vmdl model (+ CreateTempTree fallback), destructible with zero regrow.
--   (b) Enchanting ONLY existing standing normal trees at their exact coordinates -> frostivus_tree.vmdl
--       + treant_eyesintheforest.vpcf (tracked via mgr:trackParticle) + cast gesture/sound + MIN_HEALTH=1;
--       partial cut during cast skips cut slot; 0 normal trees (or empty GridNav trees) spawns 0 enchanted trees.
--   (c) Tree-dependent native Nature's Guise invisibility: fades in after ~1.0s near live tree (normal or enchanted),
--       emits naturesguise_cast & naturesguise_pulse, respects ~1.0s grace delay when nearby trees are cut,
--       loses invisibility after grace, cannot re-stealth or ambush without a nearby tree.
--   (d) Full FX lifecycle cleanup (0 leaked particles, 0 double-releases on abort AND boss death)
--       + strict Client-VM load of treant_modifiers.lua.
-- Exposes: return { run = run } and supports direct CLI execution via luajit-cli.exe.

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
 function mt:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function mt:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
 return setmetatable(v, mt)
end

local function dist2D(a, b)
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function runSuite()
 local now = 50.0
 local uniq = 0
 local timers = {}
 local particles = { nextId = 1, active = {}, created = {}, doubleOps = {} }
 local createdTrees = {}
 local createdUnits = {}
 local gestures = {}
 local sounds = {}
 local regrowCalls = 0
 local gameEventHandlers = {}
 local nextListenerId = 1
 local useTreeGridNav = false
 local treeGridFilter = nil

 local function resetEnv()
  now = 50.0
  uniq = 0
  timers = {}
  particles = { nextId = 1, active = {}, created = {}, doubleOps = {} }
  createdTrees = {}
  createdUnits = {}
  gestures = {}
  sounds = {}
  regrowCalls = 0
  gameEventHandlers = {}
  nextListenerId = 1
  useTreeGridNav = false
  treeGridFilter = nil
 end

 local function countLiveParticles()
  local n = 0
  for _, p in pairs(particles.active) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 local function countCreatedFx(path)
  local n = 0
  for _, c in ipairs(particles.created) do
   if c.path == path then n = n + 1 end
  end
  return n
 end

 local function advance(totalSec, step, mgr)
  step = step or 0.1
  local target = now + totalSec
  local guard = 0
  while now < target - 1e-6 do
   guard = guard + 1
   assert(guard < 5000, "timer advance guard triggered")
   now = math.min(target, now + step)
   local due = {}
   for name, entry in pairs(timers) do
    if entry.active and entry.at <= now + 1e-6 then due[#due + 1] = name end
   end
   table.sort(due)
   for _, name in ipairs(due) do
    local entry = timers[name]
    if entry and entry.active and entry.at <= now + 1e-6 then
     local ok, nxt = pcall(entry.fn)
     if not ok then error(nxt, 0) end
     if nxt then
      entry.at = now + nxt
     else
      entry.active = false
     end
    end
   end
   if mgr then mgr:update(now) end
  end
 end

 local function makeEntity(name, pos, team, opts)
  opts = opts or {}
  local ent = {
   _name = name,
   _pos = makeVec(pos.x, pos.y, pos.z),
   _team = team,
   _alive = opts.alive ~= false,
   _null = false,
   _hp = opts.hp or 2000,
   _maxHp = opts.maxHp or opts.hp or 2000,
   _model = opts.model,
   _origModel = opts.model,
   _mods = {},
   _isHero = opts.isHero == true,
   _playerId = opts.playerId or 0,
   _standing = true,
  }
  function ent:IsNull() return self._null end
  function ent:IsAlive() return (not self._null) and self._alive end
  function ent:IsStanding() return (not self._null) and self._standing end
  function ent:GetUnitName() return self._name end
  function ent:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function ent:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function ent:GetTeamNumber() return self._team end
  function ent:GetHealth() return self._hp end
  function ent:GetMaxHealth() return self._maxHp end
  function ent:SetBaseMaxHealth(v) self._maxHp = v end
  function ent:SetMaxHealth(v) self._maxHp = v end
  function ent:SetHealth(v) self._hp = v; if v <= 0 then self._alive = false end end
  function ent:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp) * 100 or 0 end
  function ent:SetModel(m) self._model = m end
  function ent:SetOriginalModel(m) self._origModel = m end
  function ent:GetModelName() return self._model end
  function ent:IsRealHero() return self._isHero end
  function ent:IsHero() return self._isHero end
  function ent:IsInvulnerable() return false end
  function ent:IsStunned() return self._stunned == true end
  function ent:IsHexed() return false end
  function ent:Stop() end
  function ent:FaceTowards() end
  function ent:MoveToPosition(p) self._moveDest = makeVec(p.x, p.y, p.z) end
  function ent:StartGesture(act) gestures[#gestures + 1] = { unit = self, act = act } end
  function ent:EmitSound(s) sounds[#sounds + 1] = { unit = self, sound = s } end
  function ent:entindex() return opts.entindex or 1 end
  function ent:GetPlayerID() return self._playerId end
  function ent:GetPlayerOwnerID() return self._playerId end
  function ent:AddNewModifier(caster, ability, modName, params)
   local m = {
    _name = modName,
    _stacks = 0,
    _params = params,
    _caster = caster,
    _parent = self,
   }
   local cls = _G[modName]
   if type(cls) == "table" then setmetatable(m, { __index = cls }) end
   function m:GetParent() return self._parent end
   function m:GetCaster() return self._caster end
   function m:SetStackCount(n) self._stacks = n end
   function m:GetStackCount() return self._stacks end
   function m:Destroy() self._parent._mods[modName] = nil end
   self._mods[modName] = m
   return m
  end
  function ent:FindModifierByName(modName) return self._mods[modName] end
  function ent:HasModifier(modName) return self._mods[modName] ~= nil end
  function ent:RemoveModifierByName(modName) self._mods[modName] = nil end
  function ent:ForceKill() self._alive = false; self._hp = 0 end
  return ent
 end

 _G.class = function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end
 _G.Vector = makeVec
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_TEAM_NEUTRALS = 4
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.ACT_DOTA_ATTACK = 1503
 _G.ACT_DOTA_CAST_ABILITY_4 = 1513
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.MODIFIER_PROPERTY_INVISIBILITY_LEVEL = 1
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 2
 _G.MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK = 3
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 4
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL = 5
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE = 6
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 7
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 8
 _G.MODIFIER_STATE_INVISIBLE = 101
 _G.MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES = 102
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 103
 _G.MODIFIER_STATE_ROOTED = 104
 _G.MODIFIER_STATE_DISARMED = 105
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 106
 _G.DoUniqueString = function(prefix) uniq = uniq + 1; return tostring(prefix or "u") .. "_" .. uniq end
 _G.GetGroundPosition = function(v) return makeVec(v.x, v.y, -128) end
 _G.LinkLuaModifier = function() end
 _G.PrecacheUnitByNameSync = function() end
 _G.PrecacheResource = function() end
 _G.EmitSoundOnLocationWithCaster = function(pos, s) sounds[#sounds + 1] = { pos = pos, sound = s } end
 _G.UTIL_Remove = function(ent)
  if ent then
   ent._null = true
   ent._alive = false
   ent._standing = false
  end
 end
 _G.ApplyDamage = function(info)
  if info and info.victim and info.victim.GetHealth then
   local dmg = info.damage or 0
   info.victim:SetHealth(math.max(0, info.victim:GetHealth() - dmg))
  end
 end
 _G.ListenToGameEvent = function(ev, fn)
  local id = nextListenerId
  nextListenerId = nextListenerId + 1
  gameEventHandlers[id] = { event = ev, fn = fn }
  return id
 end
 _G.StopListeningToGameEvent = function(id) gameEventHandlers[id] = nil end
 _G.CreateTempTreeWithModel = function(pos, dur, model)
  local t = makeEntity("temp_tree", pos, DOTA_TEAM_NEUTRALS, { model = model })
  t._duration = dur
  createdTrees[#createdTrees + 1] = { entity = t, pos = makeVec(pos.x, pos.y, pos.z), model = model, via = "CreateTempTreeWithModel" }
  return t
 end
 _G.CreateTempTree = function(pos, dur)
  local t = makeEntity("temp_tree", pos, DOTA_TEAM_NEUTRALS, { model = "default_tree" })
  t._duration = dur
  createdTrees[#createdTrees + 1] = { entity = t, pos = makeVec(pos.x, pos.y, pos.z), model = "default_tree", via = "CreateTempTree" }
  return t
 end
 _G.CreateUnitByName = function(name, pos, findClear, npcOwner, entOwner, team)
  local u = makeEntity(name, pos, team or DOTA_TEAM_BADGUYS, { hp = 15000, maxHp = 15000 })
  createdUnits[#createdUnits + 1] = u
  return u
 end
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   local id = particles.nextId
   particles.nextId = particles.nextId + 1
   particles.active[id] = { path = path, destroyed = false, released = false }
   particles.created[#particles.created + 1] = { id = id, path = path }
   return id
  end,
  SetParticleControl = function() end,
  DestroyParticle = function(_, id)
   local p = particles.active[id]
   if not p then return end
   if p.destroyed then particles.doubleOps[#particles.doubleOps + 1] = { id = id, op = "destroy", path = p.path } end
   p.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local p = particles.active[id]
   if not p then return end
   if p.released then particles.doubleOps[#particles.doubleOps + 1] = { id = id, op = "release", path = p.path } end
   p.released = true
  end,
 }
 _G.GridNav = {
  IsTraversable = function() return true end,
  IsBlocked = function() return false end,
  CanFindPath = function() return true end,
  DestroyTreesAroundPoint = function() end,
  RegrowAllTrees = function() regrowCalls = regrowCalls + 1 end,
  GetAllTreesAroundPoint = function(_, pos, radius)
   if not useTreeGridNav then
    local out = {}
    for _, ct in ipairs(createdTrees) do
     if ct.entity:IsStanding() and dist2D(ct.pos, pos) <= radius then
      out[#out + 1] = ct.entity
     end
    end
    return out
   end
   if treeGridFilter then return treeGridFilter(pos, radius) end
   return {}
  end,
 }
 local modeEnt = {
  SetContextThink = function(_, name, fn, delay)
   timers[name] = { active = true, at = now + (delay or 0), fn = fn }
   return name
  end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return modeEnt end,
 }

 -- Fresh load of Treant + ArenaCfg + EncounterManager
 for _, m in ipairs({ "winter.bosses.treant", "winter.bosses.treant_cfg", "winter.bosses.treant_modifiers", "winter.arena_cfg" }) do
  package.loaded[m] = nil
 end
 local ArenaCfg = require("winter.arena_cfg")
 local TreantCfg = require("winter.bosses.treant_cfg")
 local Treant = require("winter.bosses.treant")
 local Manager = require("winter.encounters.manager")
 local Registry = require("winter.encounters.registry")

 local function makeManager(heroPos)
  local hero = makeEntity("npc_dota_hero_sven", heroPos or { x = 180, y = 0, z = -128 }, DOTA_TEAM_GOODGUYS, { isHero = true, hp = 1800, maxHp = 1800, entindex = 10 })
  local arena
  arena = {
   center = makeVec(0, 0, -128),
   foes = {},
   pending = {},
   units = {},
   clear = function()
    for _, u in ipairs(arena.foes) do
     if not u:IsNull() and UTIL_Remove then UTIL_Remove(u) end
    end
    arena.foes = {}; arena.pending = {}; arena.units = {}
   end,
   spawn = function(kind, idx, total, radius, pos, opts)
    local p = pos or arena.center
    local u = CreateUnitByName("npc_winter_" .. tostring(kind), p, true, nil, nil, DOTA_TEAM_BADGUYS)
    u.kind = kind
    arena.foes[#arena.foes + 1] = u
    return u
   end,
  }
  local combat = {}
  local mgr = Manager.new({ timeFn = function() return now end, traceEnabled = false })
  mgr:bind({ arena = arena, combat = combat, run = { new = function() return {} end, hearts = function() return 0 end }, runState = {}, team = { [0] = hero } })
  return mgr, hero
 end

 -- ========================================================================
 -- (a) Procedural forest labyrinth (current_6000 & enlarged_9000) + fallback + zero regrow
 -- ========================================================================
 do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  Treant.init()
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local bounds = Treant.getArenaBounds(TreantCfg.forest)
  assert(bounds.clearingRadius >= 460 and bounds.clearingRadius <= 540,
   "Central clearing radius must be 460..540u, got " .. tostring(bounds.clearingRadius))
  assert(#ctx.forestTrees >= 20, "Labyrinth must spawn >= 20 trees, got " .. tostring(#ctx.forestTrees))
  assert(#createdTrees == #ctx.forestTrees, "Every tracked tree must be created in engine")
  for i, ct in ipairs(createdTrees) do
   assert(ct.via == "CreateTempTreeWithModel", "Must prefer CreateTempTreeWithModel")
   assert(ct.model == "models/props_tree/tree_pine_01_heavysnow.vmdl",
    "Ordinary tree must use tree_pine_01_heavysnow.vmdl, got " .. tostring(ct.model))
   local dCenter = dist2D(ct.pos, { x = 0, y = 0 })
   assert(dCenter >= bounds.clearingRadius, "Tree spawned inside central clearing at dist " .. tostring(dCenter))
   assert(math.abs(ct.pos.x) >= TreantCfg.forest.cardinalCorridorHalf and math.abs(ct.pos.y) >= TreantCfg.forest.cardinalCorridorHalf,
    "Tree blocked cardinal corridor at (" .. ct.pos.x .. "," .. ct.pos.y .. ")")
   assert(math.abs(ct.pos.x) <= bounds.maxCoord and math.abs(ct.pos.y) <= bounds.maxCoord,
    "Tree escaped current_6000 playable bounds")
   for j = i + 1, #createdTrees do
    assert(dist2D(ct.pos, createdTrees[j].pos) >= TreantCfg.forest.minTreeSpacing - 0.1,
     "Trees violate minTreeSpacing")
   end
  end
  -- Boss spawned near north flanking labyrinth pines so stealth cover exists naturally
  local bossPos = ctx.boss:GetAbsOrigin()
  assert(Treant.isUnderTreeCover(bossPos, Treant.getAllLiveTrees(ctx), TreantCfg.ambush.guiseTreeRadius),
   "Treant spawn on current_6000 should lie within guiseTreeRadius of a flanking labyrinth pine")

  -- Destructibility: cutting a tree spawns 1 Ent, keeps tree dead, and NEVER regrows
  local treeBefore = #ctx.forestTrees
  local cutTree = ctx.forestTrees[1]
  local okCut, ent = Treant.destroyOrdinaryTree(ctx, cutTree, "quelling_blade", nil)
  assert(okCut == true and ent ~= nil, "Cutting normal tree must succeed and spawn 1 Ent")
  assert(cutTree.alive == false and cutTree.entity == nil, "Cut tree must stay destroyed")
  advance(3.0, 0.5, mgr)
  assert(#Treant.getAllLiveTrees(ctx) == treeBefore - 1, "Cut tree must never regrow")
  assert(regrowCalls == 0, "GridNav:RegrowAllTrees must never be called")
  mgr:abort("pkg5_test_a1")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after (a1) leaked or double-released FX")

  -- enlarged_9000 scaling check
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local mgrBig = makeManager({ x = 180, y = 0, z = -128 })
  mgrBig:start("treant", 1, now)
  local ctxBig = mgrBig.active.treantCtx
  local boundsBig = Treant.getArenaBounds(TreantCfg.forest)
  assert(boundsBig.courtHalf == 4500, "enlarged_9000 courtHalf mismatch")
  assert(boundsBig.clearingRadius >= 460 and boundsBig.clearingRadius <= 540,
   "enlarged_9000 clearingRadius must stay compact in 460..540u")
  assert(#ctxBig.forestTrees > treeBefore, "enlarged_9000 labyrinth must scale up with more trees")
  local maxAbs = 0
  for _, tr in ipairs(ctxBig.forestTrees) do
   maxAbs = math.max(maxAbs, math.abs(tr.pos.x), math.abs(tr.pos.y))
   assert(math.abs(tr.pos.x) <= boundsBig.maxCoord and math.abs(tr.pos.y) <= boundsBig.maxCoord)
   assert(dist2D(tr.pos, { x = 0, y = 0 }) >= boundsBig.clearingRadius)
  end
  assert(maxAbs > 2800, "enlarged_9000 labyrinth must expand beyond current_6000 bounds, maxAbs=" .. maxAbs)
  assert(Treant.isUnderTreeCover(ctxBig.boss:GetAbsOrigin(), Treant.getAllLiveTrees(ctxBig), TreantCfg.ambush.guiseTreeRadius),
   "Treant spawn on enlarged_9000 should lie within guiseTreeRadius of a flanking labyrinth pine")
  mgrBig:abort("pkg5_test_a2")
  ArenaCfg.ACTIVE_PROFILE = "current_6000"

  -- CreateTempTree fallback when CreateTempTreeWithModel is absent
  resetEnv()
  local savedCTWM = _G.CreateTempTreeWithModel
  _G.CreateTempTreeWithModel = nil
  local mgrFb = makeManager({ x = 180, y = 0, z = -128 })
  mgrFb:start("treant", 1, now)
  assert(#createdTrees >= 20 and createdTrees[1].via == "CreateTempTree", "Fallback to CreateTempTree failed")
  mgrFb:abort("pkg5_test_a3")
  _G.CreateTempTreeWithModel = savedCTWM
 end

 -- ========================================================================
 -- (b) Enchanting ONLY existing standing normal trees -> frostivus_tree.vmdl + eyes FX
 -- ========================================================================
 do
  resetEnv()
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local ordinaryById = {}
  for _, tr in ipairs(ctx.forestTrees) do
   ordinaryById[tr.id] = { x = tr.pos.x, y = tr.pos.y, z = tr.pos.z }
  end
  local eyesBefore = countCreatedFx(TreantCfg.assets.particles.enchantEyes)
  local gestBefore = #gestures
  local sndBefore = #sounds

  local w = mgr:getWorldSnapshot(true)
  mgr.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", { pos = Vector(0, 0, -128) }, w, now)
  assert(#gestures > gestBefore and gestures[#gestures].act == ACT_DOTA_CAST_ABILITY_4, "Enchant cast gesture missing")
  assert(#sounds > sndBefore, "Enchant cast sound missing")
  -- Cut 1 chosen tree during cast windup -> it must NOT transform into an enchanted tree!
  local chosenAtStart = Treant.selectEnchantedTrees(ctx.forestTrees, TreantCfg.enchanted.treeCount, TreantCfg.enchanted)
  local cutDuringCast = chosenAtStart[1]
  UTIL_Remove(cutDuringCast.entity)
  advance(TreantCfg.enchanted.castDuration + 0.25, 0.1, mgr)

  local encCount = Treant.countActiveEnchantedTrees(ctx)
  assert(encCount == 2, "Expected 2 enchanted trees after cutting 1 during cast, got " .. tostring(encCount))
  for _, et in pairs(ctx.enchantedTrees) do
   local origPos = ordinaryById[et.treeReplaced]
   assert(origPos ~= nil, "Enchanted tree must replace an existing ordinary tree ID")
   assert(dist2D(et.pos, origPos) < 1.0, "Enchanted tree must spawn at exact replaced tree coordinates")
   assert(et.treeReplaced ~= cutDuringCast.id, "Tree cut during cast must NOT become enchanted")
   assert(et.model == "models/props_tree/frostivus_tree.vmdl", "Enchanted tree must use frostivus_tree.vmdl")
   assert(et.entity:GetModelName() == "models/props_tree/frostivus_tree.vmdl", "Enchanted unit model mismatch")
   local mod = et.entity:FindModifierByName("modifier_wc_treant_enchanted_tree")
   assert(mod ~= nil, "modifier_wc_treant_enchanted_tree missing on enchanted tree")
   assert(mod:GetMinHealth() == 1, "Enchanted tree must be hardened with MIN_HEALTH=1 against executes")
   assert(mod:GetAbsoluteNoDamageMagical() == 1 and mod:GetAbsoluteNoDamagePhysical() == 1 and mod:GetAbsoluteNoDamagePure() == 1)
   assert(et.eyesFx ~= nil, "Enchanted tree must hold tracked treant_eyesintheforest.vpcf handle")
  end
  assert(countCreatedFx(TreantCfg.assets.particles.enchantEyes) - eyesBefore == 2,
   "Expected 1 treant_eyesintheforest.vpcf per enchanted tree")
  mgr:abort("pkg5_test_b1")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after (b1) leaked or double-released FX")

  -- Zero normal trees remaining -> enchant MUST skip and spawn 0 enchanted trees!
  resetEnv()
  local mgrEmpty = makeManager({ x = 180, y = 0, z = -128 })
  mgrEmpty:start("treant", 1, now)
  local ctxEmpty = mgrEmpty.active.treantCtx
  local skippedEvents = 0
  mgrEmpty.events:on("treant_enchant_skipped", function() skippedEvents = skippedEvents + 1 end)
  for _, tr in ipairs(ctxEmpty.forestTrees) do
   tr.alive = false
   tr.entSpawned = true
   if tr.entity then UTIL_Remove(tr.entity) end
   tr.entity = nil
  end
  useTreeGridNav = true
  treeGridFilter = function() return {} end
  local unitsBefore = #createdUnits
  local tbEmpty = mgrEmpty.bosses:getBoss(TreantCfg.boss.id)
  assert(tbEmpty.patterns.enchant_trees.canExecute(tbEmpty, mgrEmpty:getWorldSnapshot(true)) == false,
   "enchant_trees.canExecute must be false when 0 ordinary trees remain")
  mgrEmpty.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", {}, mgrEmpty:getWorldSnapshot(true), now)
  advance(TreantCfg.enchanted.castDuration + 1.0, 0.2, mgrEmpty)
  assert(Treant.countActiveEnchantedTrees(ctxEmpty) == 0, "Must spawn 0 enchanted trees when no normal trees remain")
  assert(#createdUnits == unitsBefore, "No npc_winter_enchanted_tree unit may be spawned in empty space")
  assert(skippedEvents >= 1, "treant_enchant_skipped event must fire when 0 normal trees remain")
  mgrEmpty:abort("pkg5_test_b2")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after (b2) leaked or double-released FX")
 end

 -- ========================================================================
 -- (c) Tree-dependent native Nature's Guise invisibility (fade, pulse, grace, cut)
 -- ========================================================================
 do
  resetEnv()
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local boss = ctx.boss

  -- Keep only one normal tree within 150u of Treant; remove all other trees far away
  local keeper = ctx.forestTrees[1]
  for i = 2, #ctx.forestTrees do
   local tr = ctx.forestTrees[i]
   tr.alive = false
   tr.entSpawned = true
   UTIL_Remove(tr.entity)
   tr.entity = nil
  end
  boss:SetAbsOrigin(makeVec(keeper.pos.x + 150, keeper.pos.y, keeper.pos.z))
  assert(TreantCfg.ambush.guiseTreeRadius == 265, "Expected guiseTreeRadius=265u")
  local brokenEvents = 0
  mgr.events:on("treant_guise_broken", function() brokenEvents = brokenEvents + 1 end)

  -- Start near tree: NOT invisible immediately or at 0.5s (fade delay ~1.0s)
  mgr:update(now)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Must NOT be invisible at t=0 before fade delay")
  advance(0.5, 0.1, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Must NOT be invisible at t=0.5s before fade delay")
  local castBefore = countCreatedFx(TreantCfg.assets.particles.guiseCast)
  local pulseBefore = countCreatedFx(TreantCfg.assets.particles.guisePulse)
  advance(0.65, 0.1, mgr) -- total 1.15s >= 1.0s
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Must become invisible after fade delay near live tree")
  assert(countCreatedFx(TreantCfg.assets.particles.guiseCast) > castBefore, "treant_naturesguise_cast.vpcf must emit on entry")
  assert(countCreatedFx(TreantCfg.assets.particles.guisePulse) > pulseBefore, "treant_naturesguise_pulse.vpcf must emit on entry/pulse")

  -- Pulse repeats while remaining near tree
  local pulseAfterEntry = countCreatedFx(TreantCfg.assets.particles.guisePulse)
  advance(TreantCfg.ambush.guisePulseInterval + 0.15, 0.15, mgr)
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Must remain invisible near live tree")
  assert(countCreatedFx(TreantCfg.assets.particles.guisePulse) > pulseAfterEntry, "Nature's Guise pulse FX must repeat while stealthed")

  -- Cut the last nearby tree -> holds through grace (~0.4s < 1.0s), breaks after grace (~1.1s >= 1.0s)
  UTIL_Remove(keeper.entity)
  advance(0.4, 0.1, mgr)
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Must stay invisible during grace window after tree cut")
  advance(0.8, 0.1, mgr) -- total 1.2s >= 1.0s grace
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Must lose invisibility after grace when all nearby trees are cut")
  assert(brokenEvents == 1, "treant_guise_broken must emit when stealth breaks")

  -- Cannot re-stealth or ambush without a nearby tree!
  advance(3.0, 0.2, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Must NOT re-enter invisibility with 0 nearby trees")
  local ambushAborted = nil
  mgr.events:on("treant_ambush_aborted", function(ev) ambushAborted = ev.data.reason end)
  mgr.bosses:executeAttack(TreantCfg.boss.id, "ambush", {}, mgr:getWorldSnapshot(true), now)
  assert(ambushAborted == "no_nearby_tree", "Ambush without nearby tree must abort with no_nearby_tree, got " .. tostring(ambushAborted))
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Forced ambush without nearby tree must NOT grant invisibility")

  -- Enchanted tree alone grants Nature's Guise cover; destroying it breaks stealth after grace
  local encPos = makeVec(boss:GetAbsOrigin().x + 120, boss:GetAbsOrigin().y, -128)
  ctx.enchantedTrees.enc_cover = { id = "enc_cover", pos = { x = encPos.x, y = encPos.y, z = -128 }, alive = true }
  advance(TreantCfg.ambush.guiseFadeDelay + 0.2, 0.1, mgr)
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Enchanted tree within 265u must enable Nature's Guise")
  ctx.enchantedTrees.enc_cover.alive = false
  advance(TreantCfg.ambush.guiseGraceDuration + 0.2, 0.1, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Destroying last nearby enchanted tree must break Nature's Guise after grace")

  mgr:abort("pkg5_test_c")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after (c) leaked or double-released FX")
 end

 -- ========================================================================
 -- (d) Full FX lifecycle cleanup (abort + boss death) & Client-VM modifier load
 -- ========================================================================
 do
  -- Abort mid-enchant-cast + after passive guise
  resetEnv()
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  advance(1.3, 0.1, mgr) -- Treant fades into passive Nature's Guise near north gate tree
  mgr.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", {}, mgr:getWorldSnapshot(true), now)
  advance(0.4, 0.1, mgr) -- Mid-cast windup with enchantCastFx active
  mgr:abort("pkg5_abort_mid_cast")
  assert(countLiveParticles() == 0, "Leaked particles on abort mid-enchant cast: " .. countLiveParticles())
  assert(#particles.doubleOps == 0, "Double particle release on abort mid-enchant cast")

  -- Boss death during active enchanted grove + vines + ambush telegraph
  resetEnv()
  local mgr2, hero2 = makeManager({ x = 220, y = 200, z = -128 })
  mgr2:start("treant", 1, now)
  local ctx2 = mgr2.active.treantCtx
  mgr2.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", {}, mgr2:getWorldSnapshot(true), now)
  advance(TreantCfg.enchanted.castDuration + TreantCfg.enchanted.vineInterval + 0.9, 0.1, mgr2)
  assert(Treant.countActiveEnchantedTrees(ctx2) == 3, "Expected 3 enchanted trees active before boss death")
  -- Kill boss -> triggers boss_died cleanup
  ctx2.boss:ForceKill()
  advance(0.5, 0.1, mgr2)
  mgr2:abort("pkg5_post_death_cleanup")
  assert(countLiveParticles() == 0, "Leaked particles after boss death + cleanup: " .. countLiveParticles())
  assert(#particles.doubleOps == 0, "Double particle release after boss death + cleanup")
  assert(hero2 ~= nil)

  -- Strict Client-VM load of treant_modifiers.lua
  local savedIsServer, savedIsClient = _G.IsServer, _G.IsClient
  local savedPM, savedGN, savedGR = _G.ParticleManager, _G.GridNav, _G.GameRules
  local savedLoaded = {}
  for k, v in pairs(package.loaded) do savedLoaded[k] = v end
  local savedMod = {}
  for _, n in ipairs({
   "modifier_wc_treant_guise", "modifier_wc_treant_ambush_root",
   "modifier_wc_treant_living_armor", "modifier_wc_treant_enchanted_tree",
   "modifier_wc_treant_vine_slow",
  }) do
   savedMod[n] = rawget(_G, n)
   rawset(_G, n, nil)
  end

  local okClient, errClient = pcall(function()
   package.loaded["winter.bosses.treant"] = nil
   package.loaded["winter.bosses.treant_modifiers"] = nil
   package.loaded["winter.bosses.treant_cfg"] = nil
   _G.IsServer = function() return false end
   _G.IsClient = function() return true end
   _G.ParticleManager = nil
   _G.GridNav = nil
   _G.GameRules = nil
   require("winter.bosses.treant_modifiers")
   for _, n in ipairs({
    "modifier_wc_treant_guise", "modifier_wc_treant_ambush_root",
    "modifier_wc_treant_living_armor", "modifier_wc_treant_enchanted_tree",
    "modifier_wc_treant_vine_slow",
   }) do
    assert(type(rawget(_G, n)) == "table", "Client VM failed to register " .. n)
   end
   assert(rawget(_G, "modifier_wc_treant_enchanted_tree"):GetMinHealth() == 1,
    "Client VM modifier_wc_treant_enchanted_tree:GetMinHealth() must return 1")
   assert(package.loaded["winter.bosses.treant"] == nil, "Client VM must NOT pull server treant.lua")
  end)

  _G.IsServer, _G.IsClient = savedIsServer, savedIsClient
  _G.ParticleManager, _G.GridNav, _G.GameRules = savedPM, savedGN, savedGR
  for k in pairs(package.loaded) do package.loaded[k] = nil end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end
  for n, v in pairs(savedMod) do rawset(_G, n, v) end
  assert(okClient, "Strict Client-VM check failed: " .. tostring(errClient))
 end

 -- ========================================================================
 -- (e) W1-2 Forensic Regressions: isValid table-handle, groundPos z=256,
 --     CanFindPath fallback, nil/error CreateTempTree*, GridNav self-wipe guard,
 --     onStart resilience, and inner_5280 full encounter + abort cleanup.
 -- ========================================================================
 do
  -- (e1) isValid rejects Lua table entity with IsNull()==true
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local firstTree = ctx.forestTrees[1]
  assert(type(firstTree.entity) == "table", "Mock entity handle must be a Lua table")
  firstTree.entity._null = true -- IsNull()==true while IsStanding() stays true!
  firstTree.entity.IsStanding = function() return true end
  assert(#Treant.getAllLiveTrees(ctx) == #ctx.forestTrees - 1,
   "isValid must reject Lua table entity handle with IsNull()==true")
  mgr:abort("w1_2_isvalid")

  -- (e2) groundPos always queries from z = 256 (matching arena.lua:30 & hall.lua:59)
  resetEnv()
  local groundQueriesZ = {}
  local savedGP = _G.GetGroundPosition
  _G.GetGroundPosition = function(v)
   groundQueriesZ[#groundQueriesZ + 1] = v.z
   return makeVec(v.x, v.y, -128)
  end
  local okGP, errGP = pcall(function()
   local mgrGP = makeManager({ x = 180, y = 0, z = -128 })
   mgrGP:start("treant", 1, now)
   assert(#groundQueriesZ > 0, "Expected GetGroundPosition queries during Treant start")
   for idx, qz in ipairs(groundQueriesZ) do
    assert(qz == 256, "groundPos query #" .. idx .. " must use z=256, got " .. tostring(qz))
   end
   mgrGP:abort("w1_2_groundpos")
  end)
  _G.GetGroundPosition = savedGP
  assert(okGP, errGP)

  -- (e3) CanFindPath rejecting >80% of traversable points falls back cleanly to IsTraversable + elevation
  resetEnv()
  local savedCFP = _G.GridNav.CanFindPath
  _G.GridNav.CanFindPath = function() return false end
  local okCFP, errCFP = pcall(function()
   local mgrCFP = makeManager({ x = 180, y = 0, z = -128 })
   mgrCFP:start("treant", 1, now)
   assert(#mgrCFP.active.treantCtx.forestTrees >= 100,
    "CanFindPath rejecting 100% of traversable points must fall back to IsTraversable+elevation filter")
   mgrCFP:abort("w1_2_canfindpath_fb")
  end)
  _G.GridNav.CanFindPath = savedCFP
  assert(okCFP, errCFP)

  -- (e4) isTreeStillStanding must NOT self-wipe when GetAllTreesAroundPoint(..., false) returns {}
  resetEnv()
  local queriedFullCollision = {}
  local savedGATA = _G.GridNav.GetAllTreesAroundPoint
  _G.GridNav.GetAllTreesAroundPoint = function(_, pos, radius, includeFull)
   queriedFullCollision[#queriedFullCollision + 1] = includeFull == true
   if not includeFull then return {} end -- old broken bIncludeFullCollision=false returns {}!
   return {} -- simulate temp trees not indexed in GridNav at spawn time
  end
  local okNoWipe, errNoWipe = pcall(function()
   local mgrNW = makeManager({ x = 180, y = 0, z = -128 })
   mgrNW:start("treant", 1, now)
   local ctxNW = mgrNW.active.treantCtx
   local initialCount = #ctxNW.forestTrees
   assert(initialCount >= 100, "Expected full forest spawned")
   for _, tr in ipairs(ctxNW.forestTrees) do
    assert(tr.gridIndexed == false, "Tree not seen in GridNav at spawn must record gridIndexed=false")
   end
   advance(2.0, 0.25, mgrNW)
   assert(#Treant.getAllLiveTrees(ctxNW) == initialCount,
    "Forest must NOT self-wipe when GetAllTreesAroundPoint(..., false) or unindexed temp trees return {}")
   mgrNW:abort("w1_2_no_self_wipe")
  end)
  _G.GridNav.GetAllTreesAroundPoint = savedGATA
  assert(okNoWipe, errNoWipe)
  assert(#queriedFullCollision > 0, "Expected GetAllTreesAroundPoint probe calls")
  for _, flag in ipairs(queriedFullCollision) do
   assert(flag == true, "All GetAllTreesAroundPoint calls must pass bIncludeFullCollision=true")
  end

  -- (e4b) gridIndexed=true tree does NOT self-wipe before 0.5s, and DOES detect cut after >= 0.5s
  resetEnv()
  local returnEmptyGrid = false
  _G.GridNav.GetAllTreesAroundPoint = function(_, pos, radius, includeFull)
   if returnEmptyGrid then return {} end
   local out = {}
   for _, ct in ipairs(createdTrees) do
    if includeFull and ct.entity:IsStanding() and dist2D(ct.pos, pos) <= radius then
     out[#out + 1] = ct.entity
    end
   end
   return out
  end
  local okGraceWipe, errGraceWipe = pcall(function()
   local mgrGW = makeManager({ x = 180, y = 0, z = -128 })
   mgrGW:start("treant", 1, now)
   local ctxGW = mgrGW.active.treantCtx
   local nGW = #ctxGW.forestTrees
   assert(nGW >= 100 and ctxGW.forestTrees[1].gridIndexed == true, "Expected gridIndexed=true when visible at spawn")
   returnEmptyGrid = true
   advance(0.25, 0.1, mgrGW)
   assert(#Treant.getAllLiveTrees(ctxGW) == nGW,
    "gridIndexed=true tree must NOT self-wipe during first 0.5s after spawn")
   advance(0.5, 0.1, mgrGW) -- total 0.75s >= 0.5s
   assert(#Treant.getAllLiveTrees(ctxGW) == 0,
    "gridIndexed=true tree missing from GridNav(true) after >=0.5s must be detected as cut")
   mgrGW:abort("w1_2_grid_cut_after_grace")
  end)
  _G.GridNav.GetAllTreesAroundPoint = savedGATA
  assert(okGraceWipe, errGraceWipe)

  -- (e5) CreateTempTreeWithModel returning nil + GridNav discovery binds handle (no fallback duplicate)
  resetEnv()
  local fallbackCalls = 0
  local savedCTWM2, savedCT2 = _G.CreateTempTreeWithModel, _G.CreateTempTree
  _G.CreateTempTreeWithModel = function(pos, dur, model)
   local t = makeEntity("temp_tree", pos, DOTA_TEAM_NEUTRALS, { model = model })
   t._duration = dur
   createdTrees[#createdTrees + 1] = { entity = t, pos = makeVec(pos.x, pos.y, pos.z), model = model, via = "CreateTempTreeWithModel" }
   return nil -- older Dota 2 return-nil behavior
  end
  _G.CreateTempTree = function(pos, dur)
   fallbackCalls = fallbackCalls + 1
   return savedCT2(pos, dur)
  end
  local okGridFind, errGridFind = pcall(function()
   local mgrGF = makeManager({ x = 180, y = 0, z = -128 })
   local spawnedEv = nil
   mgrGF.events:on("treant_forest_spawned", function(ev) spawnedEv = ev.data end)
   mgrGF:start("treant", 1, now)
   local ctxGF = mgrGF.active.treantCtx
   assert(fallbackCalls == 0, "Must NOT call fallback CreateTempTree when GridNav found tree spawned by CreateTempTreeWithModel")
   assert(spawnedEv ~= nil and spawnedEv.gridFound == #ctxGF.forestTrees and spawnedEv.failed == 0,
    "Expected all trees bound via gridFound with failed=0")
   assert(#ctxGF.forestTrees >= 100 and ctxGF.forestTrees[1].entity ~= nil)
   mgrGF:abort("w1_2_grid_found")
  end)
  _G.CreateTempTreeWithModel, _G.CreateTempTree = savedCTWM2, savedCT2
  assert(okGridFind, errGridFind)

  -- (e5b) A-M4: CreateTempTreeWithModel returning nil with delayed GridNav indexing must NOT call CreateTempTree duplicate
  resetEnv()
  local delayedFallbackCalls = 0
  local gridReady = false
  local savedGATA_def = _G.GridNav.GetAllTreesAroundPoint
  _G.GridNav.GetAllTreesAroundPoint = function(_, pos, radius, includeFull)
   if not gridReady then return {} end
   local out = {}
   for _, ct in ipairs(createdTrees) do
    if includeFull and ct.entity:IsStanding() and dist2D(ct.pos, pos) <= radius then
     out[#out + 1] = ct.entity
    end
   end
   return out
  end
  _G.CreateTempTreeWithModel = function(pos, dur, model)
   local t = makeEntity("temp_tree", pos, DOTA_TEAM_NEUTRALS, { model = model })
   t._duration = dur
   createdTrees[#createdTrees + 1] = { entity = t, pos = makeVec(pos.x, pos.y, pos.z), model = model, via = "CreateTempTreeWithModel" }
   return nil
  end
  _G.CreateTempTree = function(pos, dur)
   delayedFallbackCalls = delayedFallbackCalls + 1
   return savedCT2(pos, dur)
  end
  local okDeferred, errDeferred = pcall(function()
   local mgrDef = makeManager({ x = 180, y = 0, z = -128 })
   local spawnedEv, defEv = nil, nil
   mgrDef.events:on("treant_forest_spawned", function(ev) spawnedEv = ev.data end)
   mgrDef.events:on("treant_forest_deferred_bind", function(ev) defEv = ev.data end)
   mgrDef:start("treant", 1, now)
   local ctxDef = mgrDef.active.treantCtx
   assert(delayedFallbackCalls == 0, "Must NEVER call CreateTempTree duplicate when CreateTempTreeWithModel succeeded with nil return")
   assert(#ctxDef.forestTrees == 0, "Must NOT append phantom entity=nil tree records before deferred GridNav bind")
   assert(spawnedEv ~= nil and spawnedEv.pendingBind == spawnedEv.positions and spawnedEv.failed == 0 and spawnedEv.createdFallback == 0,
    "Expected all positions queued in pendingBind with 0 fallback and 0 failed on frame 0")
   gridReady = true
   advance(0.10, 0.05, mgrDef)
   assert(defEv ~= nil and defEv.bound == spawnedEv.positions and defEv.missing == 0,
    "Deferred 1-tick scan must bind all spawned trees cleanly")
   assert(#ctxDef.forestTrees == spawnedEv.positions and ctxDef.forestTrees[1].entity ~= nil and ctxDef.forestTrees[1].gridIndexed == true,
    "All deferred-bound trees must have valid entity handles and gridIndexed=true")
   assert(delayedFallbackCalls == 0, "Fallback CreateTempTree must remain 0 after deferred bind")
   mgrDef:abort("w1_2_deferred_bind")

   -- Verify abort before 0.05s cancels deferred bind cleanly with zero bound/errors
   gridReady = false
   createdTrees = {}
   defEv = nil
   mgrDef:start("treant", 1, now)
   mgrDef:abort("w1_2_deferred_abort")
   gridReady = true
   advance(0.10, 0.05, mgrDef)
   assert(defEv == nil, "Aborted deferred bind timer must NOT run after cleanup")
  end)
  _G.GridNav.GetAllTreesAroundPoint = savedGATA_def
  _G.CreateTempTreeWithModel, _G.CreateTempTree = savedCTWM2, savedCT2
  assert(okDeferred, errDeferred)

  -- (e6) No phantom entity=nil tree records when BOTH CreateTempTreeWithModel & CreateTempTree fail/return nil
  resetEnv()
  _G.CreateTempTreeWithModel = function() error("mock temp tree model failure") end
  _G.CreateTempTree = function() return nil end
  local okNoPhantom, errNoPhantom = pcall(function()
   local mgrNP = makeManager({ x = 180, y = 0, z = -128 })
   local spawnedEv = nil
   mgrNP.events:on("treant_forest_spawned", function(ev) spawnedEv = ev.data end)
   mgrNP:start("treant", 1, now)
   assert(#mgrNP.active.treantCtx.forestTrees == 0, "Must NEVER append phantom entity=nil tree records")
   assert(spawnedEv ~= nil and spawnedEv.failed == spawnedEv.positions and spawnedEv.positions > 0,
    "Expected failed count == positions when all spawns fail")
   assert(mgrNP.bosses:getBoss(TreantCfg.boss.id) ~= nil, "Boss must still be registered when forest spawn fails")
   mgrNP:abort("w1_2_no_phantom")
  end)
  _G.CreateTempTreeWithModel, _G.CreateTempTree = savedCTWM2, savedCT2
  assert(okNoPhantom, errNoPhantom)

  -- (e7) onStart resilience: error in spawnArenaForest cannot block registerBoss or listeners
  resetEnv()
  local savedIsTrav = _G.GridNav.IsTraversable
  _G.GridNav.IsTraversable = function() error("boom traversable") end
  local okRes, errRes = pcall(function()
   local mgrRes = makeManager({ x = 180, y = 0, z = -128 })
   local failedEv = nil
   mgrRes.events:on("treant_forest_spawn_failed", function(ev) failedEv = ev.data end)
   mgrRes:start("treant", 1, now)
   assert(mgrRes.bosses:getBoss(TreantCfg.boss.id) ~= nil, "Boss must remain registered even if spawnArenaForest throws")
   assert(failedEv ~= nil, "treant_forest_spawn_failed must emit on forest spawn crash")
   mgrRes:abort("w1_2_onstart_resilience")
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0)
  end)
  _G.GridNav.IsTraversable = savedIsTrav
  assert(okRes, errRes)

  -- (e8) inner_5280 full labyrinth, enchant swap, living ent spawn, guise failure & 100% abort cleanup
  resetEnv()
  local savedInnerProf = ArenaCfg.PROFILES.inner_5280
  ArenaCfg.PROFILES.inner_5280 = {
   id = "inner_5280",
   scaleFactor = 1.0,
   map = { courtHalf = 2640, courtZ = -128 },
   combat = { courtPlayableMargin = 220 },
   bossSpawns = { treantOffsetY = 760 },
  }
  local okInnerRun, errInnerRun = pcall(function()
   ArenaCfg.ACTIVE_PROFILE = "inner_5280"
   local mgrIn = makeManager({ x = 180, y = 0, z = -128 })
   mgrIn:start("treant", 1, now)
   local ctxIn = mgrIn.active.treantCtx
   local nTrees = #ctxIn.forestTrees
   assert(nTrees >= 150 and nTrees <= 220, "inner_5280 must spawn 150..220 trees, got " .. tostring(nTrees))
   for _, ct in ipairs(createdTrees) do
    assert(ct.model == "models/props_tree/tree_pine_01_heavysnow.vmdl")
    assert(dist2D(ct.pos, { x = 0, y = 0 }) >= 500, "inner_5280 clearing must be 500u")
    assert(math.abs(ct.pos.x) >= 210 and math.abs(ct.pos.y) >= 210, "inner_5280 cardinal corridor must be 210u half")
    assert(math.abs(math.abs(ct.pos.x) - math.abs(ct.pos.y)) / math.sqrt(2) >= 129.5,
     "inner_5280 diagonal corridor must stay open")
    assert(math.abs(ct.pos.x) <= 2240 and math.abs(ct.pos.y) <= 2240, "inner_5280 maxCoord must be 2240")
   end
   -- Enchant 3 standing ordinary trees -> frostivus_tree.vmdl
   mgrIn.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", {}, mgrIn:getWorldSnapshot(true), now)
   advance(TreantCfg.enchanted.castDuration + 0.2, 0.1, mgrIn)
   assert(Treant.countActiveEnchantedTrees(ctxIn) == 3, "inner_5280 must enchant 3 standing trees")
   for _, et in pairs(ctxIn.enchantedTrees) do
    assert(et.model == "models/props_tree/frostivus_tree.vmdl")
   end
   -- Cut 1 ordinary tree -> walking winter ent (treant_cis.vmdl)
   local cutTarget = nil
   for _, tr in ipairs(ctxIn.forestTrees) do
    if tr.alive and not tr.enchanted then cutTarget = tr break end
   end
   local okCutIn, entIn = Treant.destroyOrdinaryTree(ctxIn, cutTarget, "tree_cut", nil)
   assert(okCutIn and entIn and entIn:GetModelName() == "models/items/furion/treant/treant_cis/treant_cis.vmdl",
    "Cut tree on inner_5280 must spawn walking winter ent treant_cis.vmdl")
   -- Abort removes 100% of temp trees, enchanted trees, living ents & FX
   mgrIn:abort("w1_2_inner_5280_cleanup")
   for _, ct in ipairs(createdTrees) do
    assert(ct.entity:IsNull(), "Abort must remove all spawned temp trees")
   end
   assert(entIn:IsNull(), "Abort must remove spawned living ents via arena.clear")
   assert(#ctxIn.livingEnts == 0 and #ctxIn.forestTrees == 0 and next(ctxIn.enchantedTrees) == nil,
    "Abort must clear livingEnts, forestTrees, and enchantedTrees tables")
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0,
    "Abort on inner_5280 leaked or double-released FX")
  end)
  ArenaCfg.PROFILES.inner_5280 = savedInnerProf
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  assert(okInnerRun, errInnerRun)

  -- (e9) inner_3840 (Option A 8x8) full labyrinth, corridors, enchant swap & 100% abort cleanup
  resetEnv()
  local ok3840Run, err3840Run = pcall(function()
   ArenaCfg.ACTIVE_PROFILE = "inner_3840"
   local mgr38 = makeManager({ x = 180, y = 0, z = -128 })
   mgr38:start("treant", 1, now)
   local ctx38 = mgr38.active.treantCtx
   local nTrees38 = #ctx38.forestTrees
   assert(nTrees38 >= 40 and nTrees38 <= 140, "inner_3840 must spawn 40..140 trees, got " .. tostring(nTrees38))
   for _, ct in ipairs(createdTrees) do
    assert(ct.model == "models/props_tree/tree_pine_01_heavysnow.vmdl")
    assert(dist2D(ct.pos, { x = 0, y = 0 }) >= 460, "inner_3840 clearing must be 460u")
    assert(math.abs(ct.pos.x) >= 210 and math.abs(ct.pos.y) >= 210, "inner_3840 cardinal corridor must be 210u half")
    assert(math.abs(math.abs(ct.pos.x) - math.abs(ct.pos.y)) / math.sqrt(2) >= 129.5,
     "inner_3840 diagonal corridor must stay open")
    assert(math.abs(ct.pos.x) <= 1540 and math.abs(ct.pos.y) <= 1540, "inner_3840 maxCoord must be 1540")
   end
   mgr38:abort("w1_c_inner_3840_cleanup")
   for _, ct in ipairs(createdTrees) do assert(ct.entity:IsNull()) end
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Abort on inner_3840 leaked FX")
  end)
  ArenaCfg.ACTIVE_PROFILE = "inner_3840"
  assert(ok3840Run, err3840Run)
 end

 print("[WC] check_pkg5_treant passed")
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

if arg and arg[0] and arg[0]:match("check_pkg5_treant%.lua$") then
 local dir = arg[0]:gsub("[/\\][^/\\]+$", "")
 local vscripts = dir:gsub("[/\\]winter$", "")
 package.path = vscripts .. "/?.lua;" .. package.path
 run()
end

return { run = run }
