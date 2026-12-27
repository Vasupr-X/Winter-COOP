-- Behavioral verification suite for Package 6 Track 6A-2:
-- Treant Protector enlarged_9000 dense labyrinth (200-250 trees),
-- Nature's Guise (265u / 1.0s fade / 1.0s grace), and Walking Winter Spruce Living Ents
-- (models/items/furion/treant/treant_cis/treant_cis.vmdl, scale 1.15, spawn burst + ambient FX lifecycle).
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

local function containsValue(list, want)
 for _, v in ipairs(list or {}) do
  if v == want then return true end
 end
 return false
end

local function runSuite()
 local now = 100.0
 local uniq = 0
 local nextEntIndex = 100
 local entByIndex = {}
 local timers = {}
 local particles = { nextId = 1, active = {}, created = {}, doubleOps = {} }
 local createdTrees = {}
 local createdUnits = {}
 local precached = { units = {}, models = {}, modelFn = {}, particles = {}, soundfiles = {} }
 local sounds = {}
 local regrowCalls = 0
 local gameEventHandlers = {}
 local nextListenerId = 1

 local function resetEnv()
  now = 100.0
  uniq = 0
  nextEntIndex = 100
  entByIndex = {}
  timers = {}
  particles = { nextId = 1, active = {}, created = {}, doubleOps = {} }
  createdTrees = {}
  createdUnits = {}
  precached = { units = {}, models = {}, modelFn = {}, particles = {}, soundfiles = {} }
  sounds = {}
  regrowCalls = 0
  gameEventHandlers = {}
  nextListenerId = 1
 end

 local function countLiveParticles()
  local n = 0
  for _, p in pairs(particles.active) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 local function findCreatedFx(path)
  local out = {}
  for _, c in ipairs(particles.created) do
   if c.path == path then out[#out + 1] = c end
  end
  return out
 end

 local function fireGameEvent(evName, payload)
  for _, rec in pairs(gameEventHandlers) do
   if rec.event == evName then
    rec.fn(payload)
   end
  end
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
  local eidx = opts.entindex
  if not eidx then
   eidx = nextEntIndex
   nextEntIndex = nextEntIndex + 1
  end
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
   _scale = opts.scale or 1.0,
   _mods = {},
   _isHero = opts.isHero == true,
   _playerId = opts.playerId or 0,
   _standing = true,
   _entindex = eidx,
  }
  entByIndex[eidx] = ent
  function ent:IsNull() return self._null end
  function ent:IsAlive() return (not self._null) and self._alive end
  function ent:IsStanding() return (not self._null) and self._standing end
  function ent:CutDown() self._standing = false end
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
  function ent:SetModelScale(s) self._scale = s end
  function ent:GetModelScale() return self._scale end
  function ent:IsRealHero() return self._isHero end
  function ent:IsHero() return self._isHero end
  function ent:IsInvulnerable() return false end
  function ent:IsStunned() return self._stunned == true end
  function ent:IsHexed() return false end
  function ent:Stop() end
  function ent:FaceTowards() end
  function ent:MoveToPosition(p) self._moveDest = makeVec(p.x, p.y, p.z) end
  function ent:StartGesture() end
  function ent:EmitSound(s) sounds[#sounds + 1] = { unit = self, sound = s } end
  function ent:entindex() return self._entindex end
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
 _G.EntIndexToHScript = function(idx) return entByIndex[idx] end
 _G.LinkLuaModifier = function() end
 _G.PrecacheUnitByNameSync = function(name) precached.units[#precached.units + 1] = name end
 _G.PrecacheModel = function(path) precached.modelFn[#precached.modelFn + 1] = path end
 _G.PrecacheResource = function(kind, path)
  if kind == "model" then precached.models[#precached.models + 1] = path
  elseif kind == "particle" then precached.particles[#precached.particles + 1] = path
  elseif kind == "soundfile" then precached.soundfiles[#precached.soundfiles + 1] = path end
 end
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
   info.victim:SetHealth(math.max(0, info.victim:GetHealth() - (info.damage or 0)))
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
  createdTrees[#createdTrees + 1] = { entity = t, pos = makeVec(pos.x, pos.y, pos.z), model = model }
  return t
 end
 _G.CreateTempTree = function(pos, dur)
  return _G.CreateTempTreeWithModel(pos, dur, "default_tree")
 end
 _G.CreateUnitByName = function(name, pos, findClear, npcOwner, entOwner, team)
  local u = makeEntity(name, pos, team or DOTA_TEAM_BADGUYS, { hp = 650, maxHp = 650, model = "models/heroes/furion/treant.vmdl" })
  createdUnits[#createdUnits + 1] = u
  return u
 end
 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   local id = particles.nextId
   particles.nextId = particles.nextId + 1
   local rec = { id = id, path = path, attach = attach, owner = owner, destroyed = false, released = false }
   particles.active[id] = rec
   particles.created[#particles.created + 1] = rec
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
   local out = {}
   for _, ct in ipairs(createdTrees) do
    if ct.entity:IsStanding() and dist2D(ct.pos, pos) <= radius then
     out[#out + 1] = ct.entity
    end
   end
   return out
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

 for _, m in ipairs({ "winter.bosses.treant", "winter.bosses.treant_cfg", "winter.bosses.treant_modifiers", "winter.arena_cfg" }) do
  package.loaded[m] = nil
 end
 local ArenaCfg = require("winter.arena_cfg")
 local TreantCfg = require("winter.bosses.treant_cfg")
 local Treant = require("winter.bosses.treant")
 local Manager = require("winter.encounters.manager")

 local function makeManager(heroPos)
  local hero = makeEntity("npc_dota_hero_sven", heroPos or { x = 180, y = 0, z = -128 }, DOTA_TEAM_GOODGUYS, { isHero = true, hp = 1800, maxHp = 1800, entindex = 10 })
  local arena
  arena = {
   center = makeVec(0, 0, -128),
   foes = {},
   pending = {},
   units = {},
   clear = function() arena.foes = {}; arena.pending = {}; arena.units = {} end,
   spawn = function(kind, idx, total, radius, pos)
    local p = pos or arena.center
    local u = CreateUnitByName("npc_winter_" .. tostring(kind), p, true, nil, nil, DOTA_TEAM_BADGUYS)
    u.kind = kind
    arena.foes[#arena.foes + 1] = u
    return u
   end,
  }
  local mgr = Manager.new({ timeFn = function() return now end, traceEnabled = false })
  mgr:bind({ arena = arena, combat = {}, run = { new = function() return {} end, hearts = function() return 0 end }, runState = {}, team = { [0] = hero } })
  return mgr, hero
 end

 -- ========================================================================
 -- 1. Asset separation, Evergreen Stalker contract & Precache verification
 -- ========================================================================
 do
  resetEnv()
  local ordinaryModel = TreantCfg.assets.models.ordinaryTree
  local enchantedModel = TreantCfg.assets.models.enchantedTree
  local entModel = TreantCfg.assets.models.ent
  assert(ordinaryModel == "models/props_tree/tree_pine_01_heavysnow.vmdl", "Ordinary tree model mismatch")
  assert(enchantedModel == "models/props_tree/frostivus_tree.vmdl", "Enchanted tree model mismatch")
  assert(entModel == "models/items/furion/treant/treant_cis/treant_cis.vmdl",
   "Living Ent must use Evergreen Stalker treant_cis.vmdl, got " .. tostring(entModel))
  assert(entModel ~= ordinaryModel and entModel ~= enchantedModel and ordinaryModel ~= enchantedModel,
   "Ordinary trees, Enchanted trees, and Living Ents must use 3 completely distinct models")
  assert(TreantCfg.assets.entModelScale == 1.15, "Living Ent scale must be 1.15")
  assert(containsValue(TreantCfg.assets.entModelFallbacks, "models/creeps/pine_cone/pine_cone.vmdl"),
   "Missing verified fallback pine_cone.vmdl")
  assert(containsValue(TreantCfg.assets.entModelFallbacks, "models/items/furion/treant/father_treant/father_treant.vmdl"),
   "Missing verified fallback father_treant.vmdl")
  assert(TreantCfg.assets.particles.entSpawn == "particles/units/heroes/hero_furion/furion_sprout_treant_spawn.vpcf",
   "entSpawn must use furion_sprout_treant_spawn.vpcf")
  assert(TreantCfg.assets.particles.entAmbient == "particles/units/heroes/hero_furion/natures_prophet_treant_ambient.vpcf",
   "entAmbient must use natures_prophet_treant_ambient.vpcf")
  assert(containsValue(TreantCfg.assets.soundfiles, "soundevents/game_sounds_heroes/game_sounds_furion.vsndevts"),
   "Missing game_sounds_furion.vsndevts in soundfiles")

  Treant.precache({})
  assert(containsValue(precached.models, entModel), "treant_cis.vmdl not precached via PrecacheResource")
  assert(containsValue(precached.modelFn, entModel), "treant_cis.vmdl not precached via PrecacheModel")
  assert(containsValue(precached.particles, TreantCfg.assets.particles.entSpawn), "entSpawn particle not precached")
  assert(containsValue(precached.particles, TreantCfg.assets.particles.entAmbient), "entAmbient particle not precached")
  assert(containsValue(precached.soundfiles, "soundevents/game_sounds_heroes/game_sounds_furion.vsndevts"),
   "game_sounds_furion.vsndevts not precached")
 end

 -- ========================================================================
 -- 2. enlarged_9000 dense labyrinth (200-250 trees, walls/corridors, clearing, bounds, destructible)
 -- ========================================================================
 do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  Treant.init()
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local bounds = Treant.getArenaBounds(TreantCfg.forest)
  local count = #ctx.forestTrees
  assert(bounds.courtHalf == 4500 and bounds.scaleFactor == 1.5, "enlarged_9000 bounds mismatch")
  assert(bounds.clearingRadius >= 480 and bounds.clearingRadius <= 560,
   "Central clearing radius must be 480..560u, got " .. tostring(bounds.clearingRadius))
  assert(count >= 200 and count <= 250,
   "enlarged_9000 labyrinth must have 200..250 trees, got " .. tostring(count))
  assert(#createdTrees == count, "Every tracked tree must be created in engine")

  local maxAbs = 0
  local clustered = 0
  for i, tr in ipairs(ctx.forestTrees) do
   local dCenter = dist2D(tr.pos, { x = 0, y = 0 })
   assert(dCenter >= bounds.clearingRadius, "Tree inside central clearing at dist " .. tostring(dCenter))
   assert(math.abs(tr.pos.x) >= TreantCfg.forest.cardinalCorridorHalf
    and math.abs(tr.pos.y) >= TreantCfg.forest.cardinalCorridorHalf,
    "Tree blocked cardinal avenue at (" .. tr.pos.x .. "," .. tr.pos.y .. ")")
   assert(math.abs(tr.pos.x) <= bounds.maxCoord and math.abs(tr.pos.y) <= bounds.maxCoord,
    "Tree outside enlarged_9000 playable court bounds")
   maxAbs = math.max(maxAbs, math.abs(tr.pos.x), math.abs(tr.pos.y))
   local nn = math.huge
   for j, other in ipairs(ctx.forestTrees) do
    if i ~= j then
     local d = dist2D(tr.pos, other.pos)
     assert(d >= TreantCfg.forest.minTreeSpacing - 0.1,
      "Trees violate minTreeSpacing: " .. tostring(d))
     if d < nn then nn = d end
    end
   end
   if nn <= 320 then clustered = clustered + 1 end
  end
  assert(maxAbs > 2800, "enlarged_9000 labyrinth must span beyond current_6000 bounds, maxAbs=" .. tostring(maxAbs))
  assert(clustered / count >= 0.85,
   string.format("Labyrinth must form dense walls/spurs (not uniform scatter): clustered=%d/%d", clustered, count))

  -- Verify 100% stealth-chain BFS connectivity over chainStepRadius=530 from boss cover tree
  local bossPos = ctx.boss:GetAbsOrigin()
  local underBoss, startTree = Treant.isUnderTreeCover(bossPos, Treant.getAllLiveTrees(ctx), TreantCfg.ambush.guiseTreeRadius)
  assert(underBoss and startTree ~= nil, "Treant spawn on enlarged_9000 must lie within 265u of flanking tree")
  local seen = { [startTree.id] = true }
  local q = { startTree }
  local head = 1
  local stepR = TreantCfg.ambush.chainStepRadius
  while head <= #q do
   local cur = q[head]; head = head + 1
   for _, other in ipairs(ctx.forestTrees) do
    if not seen[other.id] and dist2D(cur.pos, other.pos) <= stepR then
     seen[other.id] = true
     q[#q + 1] = other
    end
   end
  end
  assert(#q == count, string.format("Expected 100%% stealth-connected labyrinth, reached %d/%d", #q, count))

  -- Verify real CutDown destruction + zero regrowth
  ctx.forestTrees[1].entity:CutDown()
  advance(1.0, 0.2, mgr)
  assert(ctx.forestTrees[1].alive == false, "CutDown tree must be detected and destroyed")
  assert(#Treant.getAllLiveTrees(ctx) == count - 1, "Destroyed tree must never regrow")
  assert(regrowCalls == 0, "GridNav:RegrowAllTrees must never be called")

  mgr:abort("pkg6_test_lab_cleanup")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after labyrinth test leaked or double-released FX")

  -- Legacy current_6000 fallback remains well-formed and smaller than enlarged_9000
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  local legacy = Treant.generateForestLayout({ x = 0, y = 0, z = -128 }, { { x = 180, y = 0, z = -128 } }, TreantCfg.forest)
  assert(#legacy >= 100 and #legacy < count, "current_6000 legacy layout must remain well-formed and smaller than enlarged_9000")
 end

 -- ========================================================================
 -- 3. Nature's Guise 265u / 1.0s fade / 1.0s grace boundary & cut behavior
 -- ========================================================================
 do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx
  local boss = ctx.boss
  assert(TreantCfg.ambush.guiseTreeRadius == 265, "guiseTreeRadius must be 265")
  assert(TreantCfg.ambush.guiseFadeDelay == 1.0, "guiseFadeDelay must be 1.0")
  assert(TreantCfg.ambush.guiseGraceDuration == 1.0, "guiseGraceDuration must be 1.0")

  local keeper = ctx.forestTrees[1]
  for i = 2, #ctx.forestTrees do
   local tr = ctx.forestTrees[i]
   tr.alive = false
   tr.entSpawned = true
   UTIL_Remove(tr.entity)
   tr.entity = nil
  end

  -- Outside 265u (275u): must NOT enter invisibility
  boss:SetAbsOrigin(makeVec(keeper.pos.x + 275, keeper.pos.y, -128))
  advance(1.5, 0.1, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Treant at 275u (>265u) must NOT gain Nature's Guise")

  -- Inside 265u (260u): fades in after 1.0s (not at 0.5s)
  boss:SetAbsOrigin(makeVec(keeper.pos.x + 260, keeper.pos.y, -128))
  advance(0.5, 0.1, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Treant must NOT gain Nature's Guise before 1.0s fade")
  advance(0.65, 0.1, mgr)
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Treant at 260u must gain Nature's Guise after 1.0s fade")

  -- Cut last nearby tree -> holds during grace (0.5s), loses invisibility after grace (1.2s total)
  local brokenCount = 0
  mgr.events:on("treant_guise_broken", function() brokenCount = brokenCount + 1 end)
  keeper.entity:CutDown()
  advance(0.5, 0.1, mgr)
  assert(boss:HasModifier("modifier_wc_treant_guise"), "Treant must stay invisible during 1.0s grace window")
  advance(0.7, 0.1, mgr)
  assert(not boss:HasModifier("modifier_wc_treant_guise"), "Treant must lose invisibility after 1.0s grace when nearby tree is cut")
  assert(brokenCount == 1, "treant_guise_broken must fire once")

  mgr:abort("pkg6_test_guise_cleanup")
  assert(countLiveParticles() == 0 and #particles.doubleOps == 0, "Cleanup after guise test leaked or double-released FX")
 end

 -- ========================================================================
 -- 4. Living Ents: Evergreen Stalker model, scale 1.15, spawn/ambient FX & cleanup
 -- ========================================================================
 do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local mgr = makeManager({ x = 180, y = 0, z = -128 })
  mgr:start("treant", 1, now)
  local ctx = mgr.active.treantCtx

  -- Spawn 3 Living Ents by cutting 3 ordinary trees
  local ok1, ent1 = Treant.destroyOrdinaryTree(ctx, ctx.forestTrees[1], "quelling_blade", nil)
  local ok2, ent2 = Treant.destroyOrdinaryTree(ctx, ctx.forestTrees[2], "quelling_blade", nil)
  local ok3, ent3 = Treant.destroyOrdinaryTree(ctx, ctx.forestTrees[3], "quelling_blade", nil)
  assert(ok1 and ok2 and ok3 and ent1 and ent2 and ent3, "All 3 tree cuts must spawn Living Ents")

  local spawnFxList = findCreatedFx(TreantCfg.assets.particles.entSpawn)
  local ambientFxList = findCreatedFx(TreantCfg.assets.particles.entAmbient)
  assert(#spawnFxList == 3, "Expected 3 one-shot entSpawn bursts, got " .. tostring(#spawnFxList))
  assert(#ambientFxList == 3, "Expected 3 attached entAmbient particles, got " .. tostring(#ambientFxList))
  for _, fx in ipairs(spawnFxList) do
   assert(fx.released == true, "One-shot entSpawn burst must be immediately released")
  end

  local ents = { ent1, ent2, ent3 }
  for i, ent in ipairs(ents) do
   assert(ent._origModel == "models/items/furion/treant/treant_cis/treant_cis.vmdl",
    "Ent " .. i .. " SetOriginalModel mismatch: " .. tostring(ent._origModel))
   assert(ent._model == "models/items/furion/treant/treant_cis/treant_cis.vmdl",
    "Ent " .. i .. " SetModel mismatch: " .. tostring(ent._model))
   assert(math.abs(ent._scale - 1.15) < 1e-6,
    "Ent " .. i .. " SetModelScale must be 1.15, got " .. tostring(ent._scale))
   assert(ambientFxList[i].owner == ent and ambientFxList[i].attach == PATTACH_ABSORIGIN_FOLLOW,
    "entAmbient must attach via PATTACH_ABSORIGIN_FOLLOW to Ent " .. i)
   assert(not ambientFxList[i].released and not ambientFxList[i].destroyed,
    "Living Ent " .. i .. " ambient FX must stay alive while Ent lives")
  end

  -- Mock entindex=1 collision guard: firing entity_killed for an unrelated entity with index=1 must NOT clear ent3's FX
  ent3._entindex = 1
  local unrelated = makeEntity("dummy", { x = 0, y = 0, z = -128 }, DOTA_TEAM_BADGUYS, { entindex = 999 })
  unrelated:ForceKill()
  fireGameEvent("entity_killed", { entindex_killed = 999 })
  assert(not ambientFxList[3].released and not ambientFxList[3].destroyed,
   "Killing unrelated entity must NOT destroy live Ent 3 ambient FX")
  fireGameEvent("entity_killed", { entindex_killed = 1 }) -- EntIndexToHScript(1) returns unrelated nil/non-ent3
  assert(not ambientFxList[3].released and not ambientFxList[3].destroyed,
   "entity_killed without matching dead Ent must NOT destroy live Ent 3 ambient FX")

  -- Kill Ent 1 via entity_killed event -> ONLY Ent 1's ambient FX destroyed/released immediately
  ent1:ForceKill()
  fireGameEvent("entity_killed", { entindex_killed = ent1:entindex() })
  assert(ambientFxList[1].destroyed and ambientFxList[1].released,
   "Ent 1 ambient FX must be destroyed & released on entity_killed")
  assert(not ambientFxList[2].released and not ambientFxList[3].released,
   "Other live Ents must keep their ambient FX")

  -- Kill Ent 2 via ForceKill() without event -> cleaned up on next tick poll
  ent2:ForceKill()
  advance(0.2, 0.1, mgr)
  assert(ambientFxList[2].destroyed and ambientFxList[2].released,
   "Ent 2 ambient FX must be destroyed & released on tick after death")
  assert(not ambientFxList[3].released,
   "Ent 3 ambient FX must remain alive until Ent 3 dies or encounter stops")

  -- Encounter abort while Ent 3 is STILL alive -> releases Ent 3 ambient FX with 0 leaks / 0 double-releases
  mgr:abort("pkg6_test_ents_cleanup")
  assert(ambientFxList[3].destroyed and ambientFxList[3].released,
   "Ent 3 ambient FX must be destroyed & released on encounter cleanup")
  assert(countLiveParticles() == 0, "Leaked particles after Living Ent test: " .. countLiveParticles())
  assert(#particles.doubleOps == 0, "Double particle release/destroy in Living Ent test: " .. #particles.doubleOps)

  -- Also verify spawnRegularEntOnDestroy=true path applies Evergreen Stalker & cleans up cleanly
  local savedFlag = TreantCfg.enchanted.spawnRegularEntOnDestroy
  local okEnc, errEnc = pcall(function()
   resetEnv()
   TreantCfg.enchanted.spawnRegularEntOnDestroy = true
   local mgr2 = makeManager({ x = 180, y = 0, z = -128 })
   mgr2:start("treant", 1, now)
   local ctx2 = mgr2.active.treantCtx
   mgr2.bosses:executeAttack(TreantCfg.boss.id, "enchant_trees", {}, mgr2:getWorldSnapshot(true), now)
   advance(TreantCfg.enchanted.castDuration + 0.2, 0.1, mgr2)
   local anyId = next(ctx2.enchantedTrees)
   assert(anyId ~= nil, "Expected at least 1 enchanted tree")
   mgr2:destroyObject(anyId, "destroyed", nil)
   local spawnFx2 = findCreatedFx(TreantCfg.assets.particles.entSpawn)
   local ambientFx2 = findCreatedFx(TreantCfg.assets.particles.entAmbient)
   assert(#spawnFx2 == 1 and #ambientFx2 == 1, "Enchanted-tree Ent path must emit spawn + ambient FX")
   assert(ambientFx2[1].owner._model == "models/items/furion/treant/treant_cis/treant_cis.vmdl",
    "Enchanted-tree Ent path must use treant_cis.vmdl")
   assert(math.abs(ambientFx2[1].owner._scale - 1.15) < 1e-6,
    "Enchanted-tree Ent path must use scale 1.15")
   mgr2:abort("pkg6_test_enc_ent_cleanup")
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0,
    "Enchanted-tree Ent path leaked or double-released FX")
  end)
  TreantCfg.enchanted.spawnRegularEntOnDestroy = savedFlag
  assert(okEnc, errEnc)
 end

 -- ========================================================================
 -- 5. inner_5280 labyrinth (150-220 pines, cardinal/diagonal corridors,
 --    boss cover, stealth connectivity, guise cut fail, ents & full abort cleanup)
 -- ========================================================================
 do
  resetEnv()
  local savedInnerProf = ArenaCfg.PROFILES.inner_5280
  ArenaCfg.PROFILES.inner_5280 = {
   id = "inner_5280",
   scaleFactor = 1.0,
   map = { courtHalf = 2640, courtZ = -128 },
   combat = { courtPlayableMargin = 220 },
   bossSpawns = { treantOffsetY = 760 },
  }
  local okInner, errInner = pcall(function()
   ArenaCfg.ACTIVE_PROFILE = "inner_5280"
   local mgr = makeManager({ x = 180, y = 0, z = -128 })
   local spawnEv = nil
   mgr.events:on("treant_forest_spawned", function(ev) spawnEv = ev.data end)
   mgr:start("treant", 1, now)
   local ctx = mgr.active.treantCtx
   local bounds = Treant.getArenaBounds(TreantCfg.forest)
   local count = #ctx.forestTrees
   assert(bounds.profileId == "inner_5280" and bounds.courtHalf == 2640 and bounds.maxCoord == 2240 and bounds.clearingRadius == 500,
    "inner_5280 bounds contract mismatch")
   assert(count >= 150 and count <= 220, "inner_5280 must spawn 150..220 trees, got " .. tostring(count))
   assert(spawnEv and spawnEv.profile == "inner_5280" and spawnEv.createdModel == count and spawnEv.failed == 0,
    "treant_forest_spawned telemetry mismatch for inner_5280")

   for i, tr in ipairs(ctx.forestTrees) do
    assert(dist2D(tr.pos, { x = 0, y = 0 }) >= 500)
    assert(math.abs(tr.pos.x) >= 210 and math.abs(tr.pos.y) >= 210)
    assert(math.abs(math.abs(tr.pos.x) - math.abs(tr.pos.y)) / math.sqrt(2) >= 129.5)
    assert(math.abs(tr.pos.x) <= 2240 and math.abs(tr.pos.y) <= 2240)
    for j = i + 1, count do
     assert(dist2D(tr.pos, ctx.forestTrees[j].pos) >= TreantCfg.forest.minTreeSpacing - 0.1)
    end
   end

   local bossPos = ctx.boss:GetAbsOrigin()
   local underBoss, startTree = Treant.isUnderTreeCover(bossPos, Treant.getAllLiveTrees(ctx), TreantCfg.ambush.guiseTreeRadius)
   assert(underBoss and startTree ~= nil, "Treant spawn on inner_5280 must lie within 265u of flanking pine")
   local seen = { [startTree.id] = true }
   local q = { startTree }
   local head = 1
   while head <= #q do
    local cur = q[head]; head = head + 1
    for _, other in ipairs(ctx.forestTrees) do
     if not seen[other.id] and dist2D(cur.pos, other.pos) <= TreantCfg.ambush.chainStepRadius then
      seen[other.id] = true
      q[#q + 1] = other
     end
    end
   end
   assert(#q == count, string.format("Expected 100%% stealth-connected inner_5280 labyrinth, reached %d/%d", #q, count))

   -- Verify tree_cut event spawns 1 walking winter ent (treant_cis.vmdl) and never regrows
   local target = ctx.forestTrees[1]
   fireGameEvent("tree_cut", { tree_x = target.pos.x, tree_y = target.pos.y })
   assert(target.alive == false and target.entSpawned == true, "tree_cut event must destroy ordinary tree")
   assert(#ctx.livingEnts == 1 and ctx.livingEnts[1].entity._model == "models/items/furion/treant/treant_cis/treant_cis.vmdl")

   -- Cut all trees -> Nature's Guise fails after grace
   advance(1.2, 0.1, mgr)
   assert(ctx.boss:HasModifier("modifier_wc_treant_guise"), "Treant should enter Nature's Guise near inner_5280 pine")
   for _, tr in ipairs(ctx.forestTrees) do
    if tr.entity then tr.entity:CutDown() end
   end
   advance(1.3, 0.1, mgr)
   assert(not ctx.boss:HasModifier("modifier_wc_treant_guise"), "Nature's Guise must fail once nearby trees are cut")

   mgr:abort("pkg6_test_inner_5280_cleanup")
   for _, ct in ipairs(createdTrees) do
    assert(ct.entity:IsNull(), "All inner_5280 temp trees must be removed on abort")
   end
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0,
    "inner_5280 abort leaked or double-released FX")
  end)
  ArenaCfg.PROFILES.inner_5280 = savedInnerProf
  ArenaCfg.ACTIVE_PROFILE = "current_6000"
  assert(okInner, errInner)
 end

 -- ========================================================================
 -- 6. inner_3840 (Option A 8x8) labyrinth bounds, boss Nature's Guise cover,
 --    100% stealth connectivity & abort cleanup
 -- ========================================================================
 do
  resetEnv()
  local ok38, err38 = pcall(function()
   ArenaCfg.ACTIVE_PROFILE = "inner_3840"
   local mgr = makeManager({ x = 180, y = 0, z = -128 })
   local spawnEv = nil
   mgr.events:on("treant_forest_spawned", function(ev) spawnEv = ev.data end)
   mgr:start("treant", 1, now)
   local ctx = mgr.active.treantCtx
   local bounds = Treant.getArenaBounds(TreantCfg.forest)
   local count = #ctx.forestTrees
   assert(bounds.profileId == "inner_3840" and bounds.courtHalf == 1920 and bounds.maxCoord == 1540 and bounds.clearingRadius == 460,
    "inner_3840 bounds contract mismatch")
   assert(count >= 40 and count <= 140, "inner_3840 must spawn 40..140 trees, got " .. tostring(count))
   assert(spawnEv and spawnEv.profile == "inner_3840" and spawnEv.createdModel == count and spawnEv.failed == 0)
   for i, tr in ipairs(ctx.forestTrees) do
    assert(dist2D(tr.pos, { x = 0, y = 0 }) >= 460)
    assert(math.abs(tr.pos.x) >= 210 and math.abs(tr.pos.y) >= 210)
    assert(math.abs(math.abs(tr.pos.x) - math.abs(tr.pos.y)) / math.sqrt(2) >= 129.5)
    assert(math.abs(tr.pos.x) <= 1540 and math.abs(tr.pos.y) <= 1540)
    for j = i + 1, count do
     assert(dist2D(tr.pos, ctx.forestTrees[j].pos) >= TreantCfg.forest.minTreeSpacing - 0.1)
    end
   end
   local bossPos = ctx.boss:GetAbsOrigin()
   local underBoss, startTree = Treant.isUnderTreeCover(bossPos, Treant.getAllLiveTrees(ctx), TreantCfg.ambush.guiseTreeRadius)
   assert(underBoss and startTree ~= nil, "Treant spawn on inner_3840 must lie within 265u of flanking pine")
   local seen = { [startTree.id] = true }
   local q = { startTree }
   local head = 1
   while head <= #q do
    local cur = q[head]; head = head + 1
    for _, other in ipairs(ctx.forestTrees) do
     if not seen[other.id] and dist2D(cur.pos, other.pos) <= TreantCfg.ambush.chainStepRadius then
      seen[other.id] = true
      q[#q + 1] = other
     end
    end
   end
   assert(#q == count, string.format("Expected 100%% stealth-connected inner_3840 labyrinth, reached %d/%d", #q, count))
   mgr:abort("pkg6_test_inner_3840_cleanup")
   for _, ct in ipairs(createdTrees) do assert(ct.entity:IsNull()) end
   assert(countLiveParticles() == 0 and #particles.doubleOps == 0)
  end)
  ArenaCfg.ACTIVE_PROFILE = "inner_3840"
  assert(ok38, err38)
 end

 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
 print("[WC] check_pkg6_treant_ents passed")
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

if arg and arg[0] and arg[0]:match("check_pkg6_treant_ents%.lua$") then
 local dir = arg[0]:gsub("[/\\][^/\\]+$", "")
 local vscripts = dir:gsub("[/\\]winter$", "")
 package.path = vscripts .. "/?.lua;" .. package.path
 run()
end

return { run = run }
