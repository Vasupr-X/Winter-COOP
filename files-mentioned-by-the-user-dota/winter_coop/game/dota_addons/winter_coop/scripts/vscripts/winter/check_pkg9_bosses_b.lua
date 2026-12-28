-- Standalone & harness-compatible L2 behavioral test suite for Package 9 Track Bosses B:
--   1. Treant Protector (Sprout real non-enchantable ring + exact 1 Ent per destroy/expire + zero on cleanup;
--      Leech Seed debuff pulsing around the MOVING hero healing Treant & nearby Ents).
--   2. Ancient Apparition (wcBehaviorHook no-chase, range 1200, single-step Mini Ice Blast w/ ice_blast_initial FX,
--      Snowman death -> Crystal Nova slow-only NOT Frostbite, Big Ice Blast self-flight & safe abort, Cold Feet conflict gate off).
--   3. Jakiro (wcBehaviorHook + disarm, sequential Fire->Ice alternation, 1.5s trails, Ice Wall slow-only NO stun,
--      circular 10s ring + 5s post-expire gap + center 360 deg unified Dual Breath single revolution).
--   4. Razor (Zeus Arc Lightning repairing live & never resurrecting dead, Ball Lightning 3-flight recovery +
--      other-7-nodes blocked + occupied-node destruction stun bypassing BossImmunity & full abort,
--      scaling multi-target chains 8->0 including 0-node 4th-hit rule != 3rd target, non-recursive).
-- Exposes: return { run = run } and auto-runs when executed directly via LuaJIT CLI.

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = s:Length()
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function makeEnv()
 local savedG = {}
 local savedLoaded = {}
 local savedPath = package.path
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local scriptPath = (debug and debug.getinfo and debug.getinfo(1, "S").source) or ""
 scriptPath = scriptPath:gsub("^@", ""):gsub("\\", "/")
 local vscriptsDir = scriptPath:match("^(.*)/winter/check_pkg9_bosses_b%.lua$")
  or "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
 package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path

 local keys = {
  "IsServer", "IsClient", "Vector", "class", "DoUniqueString", "LinkLuaModifier",
  "PrecacheResource", "PrecacheUnitByNameSync", "PrecacheModel", "GetGroundPosition",
  "UTIL_Remove", "CreateTempTreeWithModel", "CreateTempTree", "CreateUnitByName",
  "EmitSoundOnLocationWithCaster", "StopSoundOn", "ApplyDamage", "ListenToGameEvent",
  "StopListeningToGameEvent", "EntIndexToHScript", "GridNav", "ParticleManager", "GameRules",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL", "DAMAGE_TYPE_PURE",
  "DOTA_DAMAGE_FLAG_NONE", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_POINT_FOLLOW", "PATTACH_WORLDORIGIN",
  "PATTACH_CUSTOMORIGIN", "LUA_MODIFIER_MOTION_NONE",
  "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_FROZEN", "MODIFIER_STATE_ATTACK_IMMUNE",
  "MODIFIER_STATE_UNTARGETABLE", "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_DISARMED",
  "MODIFIER_STATE_MAGIC_IMMUNE", "MODIFIER_STATE_NO_HEALTH_BAR", "MODIFIER_STATE_UNSELECTABLE",
  "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_NO_UNIT_COLLISION", "MODIFIER_STATE_NIGHTMARED",
  "MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_INVISIBLE", "MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES",
  "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT", "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE", "MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL",
  "MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL", "MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE",
  "MODIFIER_PROPERTY_MIN_HEALTH", "MODIFIER_PROPERTY_DISABLE_HEALING", "MODIFIER_PROPERTY_OVERRIDE_ANIMATION",
  "MODIFIER_PROPERTY_INVISIBILITY_LEVEL", "MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK",
  "MODIFIER_EVENT_ON_ATTACK_LANDED", "MODIFIER_EVENT_ON_TAKEDAMAGE",
  "ACT_DOTA_ATTACK", "ACT_DOTA_ATTACK2", "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_CAST_ABILITY_2",
  "ACT_DOTA_CAST_ABILITY_3", "ACT_DOTA_CAST_ABILITY_4", "ACT_DOTA_FLAIL",
 }
 for _, k in ipairs(keys) do savedG[k] = rawget(_G, k) end
 for k in pairs(package.loaded) do
  if k:match("^winter%.") or k == "wc_bosses_extra" or k == "wc_treant" then
   package.loaded[k] = nil
  end
 end

 local env = {
  now = 10.0,
  nextEnt = 1,
  nextFx = 1,
  nextTimer = 1,
  nextListener = 1,
  timers = {},
  createdFx = {},
  liveFx = {},
  destroyedFx = {},
  doubleDestroyed = {},
  damageEvents = {},
  sounds = {},
  stoppedSounds = {},
  trees = {},
  entsByIdx = {},
  listeners = {},
 }

 rawset(_G, "IsServer", function() return true end)
 rawset(_G, "IsClient", function() return false end)
 rawset(_G, "Vector", makeVec)
 rawset(_G, "class", function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end)
 rawset(_G, "DoUniqueString", function(p)
  env.nextTimer = env.nextTimer + 1
  return (p or "u") .. "_" .. env.nextTimer
 end)
 rawset(_G, "LinkLuaModifier", function() end)
 rawset(_G, "PrecacheResource", function() end)
 rawset(_G, "PrecacheUnitByNameSync", function() end)
 rawset(_G, "PrecacheModel", function() end)
 rawset(_G, "GetGroundPosition", function(pos) return makeVec(pos.x, pos.y, 128) end)
 rawset(_G, "UTIL_Remove", function(e)
  if type(e) == "table" then e._null = true; e._standing = false end
 end)
 rawset(_G, "EmitSoundOnLocationWithCaster", function(pos, snd, caster)
  env.sounds[#env.sounds + 1] = { snd = snd, pos = pos, unit = caster, t = env.now }
 end)
 rawset(_G, "StopSoundOn", function(snd, u)
  env.stoppedSounds[#env.stoppedSounds + 1] = { snd = snd, unit = u }
 end)
 rawset(_G, "ApplyDamage", function(spec)
  env.damageEvents[#env.damageEvents + 1] = spec
  return spec.damage or 0
 end)
 rawset(_G, "ListenToGameEvent", function(name, fn)
  local id = env.nextListener
  env.nextListener = env.nextListener + 1
  env.listeners[id] = { name = name, fn = fn }
  return id
 end)
 rawset(_G, "StopListeningToGameEvent", function(id) env.listeners[id] = nil end)
 rawset(_G, "EntIndexToHScript", function(idx) return env.entsByIdx[idx] end)
 rawset(_G, "GridNav", nil)

 local enums = {
  DOTA_TEAM_GOODGUYS = 2, DOTA_TEAM_BADGUYS = 3,
  DAMAGE_TYPE_PHYSICAL = 1, DAMAGE_TYPE_MAGICAL = 2, DAMAGE_TYPE_PURE = 4, DOTA_DAMAGE_FLAG_NONE = 0,
  PATTACH_ABSORIGIN_FOLLOW = 1, PATTACH_POINT_FOLLOW = 2, PATTACH_WORLDORIGIN = 3, PATTACH_CUSTOMORIGIN = 4,
  LUA_MODIFIER_MOTION_NONE = 0,
  MODIFIER_STATE_STUNNED = 1, MODIFIER_STATE_FROZEN = 2, MODIFIER_STATE_ATTACK_IMMUNE = 3,
  MODIFIER_STATE_UNTARGETABLE = 4, MODIFIER_STATE_ROOTED = 5, MODIFIER_STATE_DISARMED = 6,
  MODIFIER_STATE_MAGIC_IMMUNE = 7, MODIFIER_STATE_NO_HEALTH_BAR = 8, MODIFIER_STATE_UNSELECTABLE = 9,
  MODIFIER_STATE_INVULNERABLE = 10, MODIFIER_STATE_NO_UNIT_COLLISION = 11, MODIFIER_STATE_NIGHTMARED = 12,
  MODIFIER_STATE_COMMAND_RESTRICTED = 13, MODIFIER_STATE_INVISIBLE = 14, MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES = 15,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 20, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 21,
  MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 22, MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 23,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL = 24, MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE = 25,
  MODIFIER_PROPERTY_MIN_HEALTH = 26, MODIFIER_PROPERTY_DISABLE_HEALING = 27, MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 28,
  MODIFIER_PROPERTY_INVISIBILITY_LEVEL = 29, MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK = 30,
  MODIFIER_EVENT_ON_ATTACK_LANDED = 40, MODIFIER_EVENT_ON_TAKEDAMAGE = 41,
  ACT_DOTA_ATTACK = 1500, ACT_DOTA_ATTACK2 = 1501, ACT_DOTA_CAST_ABILITY_1 = 1510, ACT_DOTA_CAST_ABILITY_2 = 1511,
  ACT_DOTA_CAST_ABILITY_3 = 1512, ACT_DOTA_CAST_ABILITY_4 = 1513, ACT_DOTA_FLAIL = 1520,
 }
 for k, v in pairs(enums) do rawset(_G, k, v) end

 rawset(_G, "ParticleManager", {
  CreateParticle = function(_, path)
   local id = env.nextFx
   env.nextFx = env.nextFx + 1
   local rec = { id = id, path = path, cps = {} }
   env.createdFx[#env.createdFx + 1] = rec
   env.liveFx[id] = rec
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   if env.liveFx[id] then env.liveFx[id].cps[cp] = val end
  end,
  SetParticleControlEnt = function(_, id, cp, ent, _, _, vec)
   if env.liveFx[id] then env.liveFx[id].cps[cp] = vec or (ent and ent:GetAbsOrigin()) end
  end,
  ReleaseParticleIndex = function(_, id) env.liveFx[id] = nil end,
  DestroyParticle = function(_, id)
   if env.destroyedFx[id] then env.doubleDestroyed[#env.doubleDestroyed + 1] = id; return end
   env.destroyedFx[id] = true
   env.liveFx[id] = nil
  end,
 })

 local gameModeEnt = {
  SetContextThink = function(_, key, fn, delay)
   env.timers[key] = { fn = fn, at = env.now + (delay or 0) }
  end,
 }
 rawset(_G, "GameRules", {
  GetGameTime = function() return env.now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return gameModeEnt end,
 })

 local function makeTree(pos, dur, model)
  local id = env.nextEnt
  env.nextEnt = env.nextEnt + 1
  local t = {
   _id = id, _pos = makeVec(pos.x, pos.y, pos.z), _dur = dur, _model = model,
   _standing = true, _null = false,
  }
  function t:entindex() return self._id end
  function t:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function t:IsStanding() return self._standing and not self._null end
  function t:IsNull() return self._null end
  env.trees[#env.trees + 1] = t
  return t
 end
 rawset(_G, "CreateTempTreeWithModel", function(pos, dur, model) return makeTree(pos, dur, model) end)
 rawset(_G, "CreateTempTree", function(pos, dur) return makeTree(pos, dur, nil) end)

 function env.makeUnit(name, pos, team, isHero, playerId)
  local id = env.nextEnt
  env.nextEnt = env.nextEnt + 1
  local u = {
   _id = id, _name = name, _pos = makeVec(pos.x, pos.y, pos.z), _team = team or 3,
   _isHero = isHero == true, _playerId = playerId, _alive = true, _null = false,
   _hp = 5000, _maxHp = 5000, _mods = {}, _nodraw = false, _gestures = {}, _faceCalls = {},
  }
  function u:GetEntityIndex() return self._id end
  function u:entindex() return self._id end
  function u:GetUnitName() return self._name end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(1, 0, 0) end
  function u:GetTeamNumber() return self._team end
  function u:IsHero() return self._isHero end
  function u:IsRealHero() return self._isHero end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsStunned() return false end
  function u:IsHexed() return false end
  function u:IsInvulnerable() return self._mods["modifier_wc_aa_ice_blast_flight"] ~= nil or self._mods["modifier_wc_razor_ball_flight"] ~= nil end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = v end
  function u:Heal(amt) self._hp = math.min(self._maxHp, self._hp + amt) end
  function u:ForceKill() self._alive = false; self._hp = 0 end
  function u:AddNoDraw() self._nodraw = true end
  function u:RemoveNoDraw() self._nodraw = false end
  function u:SetRenderColor(r, g, b) self._color = { r, g, b } end
  function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function u:FaceTowards(pt) self._faceCalls[#self._faceCalls + 1] = pt end
  function u:Stop() end
  function u:EmitSound(snd) env.sounds[#env.sounds + 1] = { snd = snd, unit = self, t = env.now } end
  function u:StopSound(snd) env.stoppedSounds[#env.stoppedSounds + 1] = { snd = snd, unit = self, t = env.now } end
  function u:SetOriginalModel(m) self._origModel = m end
  function u:SetModel(m) self._model = m end
  function u:SetModelScale(s) self._scale = s end
  function u:ScriptLookupAttachment() return 0 end
  function u:SetContextThink(key, fn, delay) env.timers[key] = { fn = fn, at = env.now + (delay or 0) } end
  function u:AddNewModifier(caster, _, mname, kv)
   local cls = rawget(_G, mname)
   local ex = self._mods[mname]
   if ex then
    ex._kv = kv
    if ex.OnRefresh then ex:OnRefresh(kv) end
    return ex
   end
   local m = {
    _name = mname, _parent = u, _caster = caster, _stacks = 0, _kv = kv, _null = false,
   }
   function m:GetName() return self._name end
   function m:GetParent() return self._parent end
   function m:GetCaster() return self._caster end
   function m:GetStackCount() return self._stacks end
   function m:SetStackCount(v) self._stacks = v end
   function m:SetDuration(d) self._dur = d end
   function m:ForceRefresh() end
   function m:IsNull() return self._null end
   function m:StartIntervalThink() end
   function m:Destroy()
    if self._null then return end
    self._null = true
    self._parent._mods[self._name] = nil
    if self.OnDestroy then self:OnDestroy() end
   end
   if cls then setmetatable(m, { __index = cls }) end
   self._mods[mname] = m
   if m.OnCreated then m:OnCreated(kv) end
   return m
  end
  function u:FindModifierByName(n) return self._mods[n] end
  function u:HasModifier(n) return self._mods[n] ~= nil end
  function u:RemoveModifierByName(n) if self._mods[n] then self._mods[n]:Destroy() end end
  env.entsByIdx[id] = u
  return u
 end
 rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team or 3, false, nil)
 end)

 function env.fireGameEvent(evName, payload)
  for _, l in pairs(env.listeners) do
   if l.name == evName then l.fn(payload) end
  end
 end

 function env.advance(dt, step, mgr)
  step = step or 0.05
  local target = env.now + dt
  while env.now < target - 1e-9 do
   env.now = math.min(target, env.now + step)
   local due = {}
   for k, t in pairs(env.timers) do
    if t.at <= env.now + 1e-9 then due[#due + 1] = k end
   end
   table.sort(due)
   for _, k in ipairs(due) do
    local t = env.timers[k]
    if t then
     env.timers[k] = nil
     local nxt = t.fn()
     if type(nxt) == "number" and nxt >= 0 then
      env.timers[k] = { fn = t.fn, at = env.now + nxt }
     end
    end
   end
   if mgr then mgr:update(env.now) end
  end
 end

 function env.liveFxCount()
  local n = 0; for _ in pairs(env.liveFx) do n = n + 1 end; return n
 end
 function env.hasFx(substr)
  for _, r in ipairs(env.createdFx) do if r.path and r.path:find(substr, 1, true) then return true end end
  return false
 end
 function env.resetEvents()
  env.createdFx = {}; env.damageEvents = {}; env.sounds = {}; env.stoppedSounds = {}
 end

 function env.makeManager(heroes)
  local Manager = require("winter.encounters.manager")
  local Run = require("winter.run")
  local mgr = Manager.new({ timeFn = function() return env.now end, traceEnabled = false })
  local team = {}
  for i, h in ipairs(heroes) do team[i - 1] = h end
  local arena = {
   center = makeVec(0, 0, 128), foes = {}, pending = {}, units = {}, combatAllies = {},
   spawn = function(kind, _, _, _, pos) return env.makeUnit("npc_winter_" .. kind, pos, 3, false, nil) end,
   clear = function(s) s.foes = {}; s.pending = {}; s.units = {} end,
  }
  arena.clear = function() arena.foes = {}; arena.pending = {}; arena.units = {} end
  mgr:bind({ arena = arena, combat = {}, run = Run, runState = Run.new(), team = team })
  return mgr, arena
 end

 function env.restore()
  for k, v in pairs(savedG) do rawset(_G, k, v) end
  for k in pairs(package.loaded) do package.loaded[k] = nil end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end
  package.path = savedPath
 end

 return env
end

function M.run()
 local passed, failed = 0, 0
 local function test(name, fn)
  local env = makeEnv()
  local ok, err = pcall(fn, env)
  env.restore()
  if ok then
   passed = passed + 1
   print("[PASS] " .. name)
  else
   failed = failed + 1
   print("[FAIL] " .. name .. " -> " .. tostring(err))
  end
 end

 -- 1. Treant Sprout: non-enchantable real trees, exact 1 Ent on destroy AND expire, 0 on cleanup/death
 test("TREANT_SPROUT_NON_ENCHANT_AND_SINGLE_ENT", function(env)
  local Treant = require("winter.bosses.treant")
  local C = require("winter.bosses.treant_cfg")
  require("wc_treant")
  Treant.init()
  local h = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
  local mgr, arena = env.makeManager({ h })
  local spawnedEnts = 0
  arena.spawn = function(kind, _, _, _, pos)
   if kind == "treant_ent" then spawnedEnts = spawnedEnts + 1 end
   return env.makeUnit("npc_winter_" .. kind, pos, 3, false, nil)
  end
  mgr:start("treant", 1, env.now)
  local ctx = assert(mgr.active.treantCtx)

  local ok, sTrees = Treant.castSprout(ctx, h)
  assert(ok and #sTrees == C.sprout.treeCount and #sTrees == 8, "Expected 8 Sprout trees")
  for _, tr in ipairs(sTrees) do
   assert(tr.isSproutTree == true, "Sprout tree missing isSproutTree=true")
   assert(tr.entity ~= nil and tr.entity:IsStanding(), "Sprout tree must be a real standing tree entity")
   assert(Treant.canEnchantTree(tr) == false, "Sprout tree MUST NEVER be enchantable!")
  end
  local chosen = Treant.selectEnchantedTrees(sTrees, 3, C.enchanted)
  assert(#chosen == 0, "selectEnchantedTrees must exclude ALL Sprout trees!")

  -- Destroy tree #1 early via tree_cut -> exact 1 Ent; duplicate tree_cut -> still 1 Ent
  env.fireGameEvent("tree_cut", { tree_x = sTrees[1].pos.x, tree_y = sTrees[1].pos.y })
  env.fireGameEvent("tree_cut", { tree_x = sTrees[1].pos.x, tree_y = sTrees[1].pos.y })
  assert(spawnedEnts == 1, "Expected 1 Ent after early tree_cut (got " .. spawnedEnts .. ")")

  -- Expire remaining 7 trees after duration -> exact 8 total (zero double-spawn for tree #1!)
  env.advance(C.sprout.duration + 0.2, 0.1, mgr)
  assert(spawnedEnts == 8, "Expected exactly 8 total Ents after expiry (got " .. spawnedEnts .. ")")

  -- Cast another Sprout ring and abort/cleanup -> ZERO Ents spawned!
  local ok2, sTrees2 = Treant.castSprout(ctx, h)
  assert(ok2 and #sTrees2 == 8)
  mgr:abort("sprout_cleanup_check")
  env.advance(C.sprout.duration + 0.5, 0.1, mgr)
  assert(spawnedEnts == 8, "Cleanup must NOT spawn Sprout Ents! got=" .. spawnedEnts)
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)

 -- 2. Treant Leech Seed: moving-radius pulse heals Treant & Ents around hero, stops on dispel
 test("TREANT_LEECH_SEED_MOVING_RADIUS", function(env)
  local Treant = require("winter.bosses.treant")
  local C = require("winter.bosses.treant_cfg")
  require("wc_treant")
  Treant.init()
  local h = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, true, 0)
  local mgr = env.makeManager({ h })
  mgr:start("treant", 1, env.now)
  local ctx = assert(mgr.active.treantCtx)
  ctx.boss:SetAbsOrigin(makeVec(200, 0, 128))
  ctx.boss:SetHealth(1000)
  local entNear = env.makeUnit("npc_winter_treant_ent", makeVec(100, 0, 128), 3, false, nil)
  local entFar = env.makeUnit("npc_winter_treant_ent", makeVec(1500, 0, 128), 3, false, nil)
  entNear:SetHealth(500); entFar:SetHealth(500)
  ctx.livingEnts = { { entity = entNear }, { entity = entFar } }
  ctx.livingEntSet = { [entNear] = ctx.livingEnts[1], [entFar] = ctx.livingEnts[2] }

  assert(Treant.castLeechSeed(ctx, h) == true)
  assert(h:HasModifier("modifier_wc_treant_leech_seed"), "Target missing Leech Seed debuff")

  -- Pulse 1: hero at (0,0) -> heals boss (200,0) & entNear (100,0), NOT entFar (1500,0)
  env.advance(C.leechSeed.tickInterval + 0.05, 0.05, mgr)
  assert(ctx.boss:GetHealth() == 1000 + C.leechSeed.healAmount, "Boss did not heal on pulse 1")
  assert(entNear:GetHealth() == 500 + C.leechSeed.healAmount, "entNear did not heal on pulse 1")
  assert(entFar:GetHealth() == 500, "entFar erroneously healed on pulse 1")

  -- Move hero to (1400, 0) -> pulse 2 MUST heal entFar ONLY, NOT boss or entNear!
  h:SetAbsOrigin(makeVec(1400, 0, 128))
  env.advance(C.leechSeed.tickInterval, 0.05, mgr)
  assert(ctx.boss:GetHealth() == 1000 + C.leechSeed.healAmount, "Boss erroneously healed after hero moved away")
  assert(entNear:GetHealth() == 500 + C.leechSeed.healAmount, "entNear erroneously healed after hero moved away")
  assert(entFar:GetHealth() == 500 + C.leechSeed.healAmount, "entFar did not heal when hero moved beside it")

  -- Dispel stops future pulses cleanly
  h:RemoveModifierByName("modifier_wc_treant_leech_seed")
  local hpAfterDispel = entFar:GetHealth()
  env.advance(C.leechSeed.tickInterval * 2, 0.05, mgr)
  assert(entFar:GetHealth() == hpAfterDispel, "Leech Seed kept pulsing after dispel!")
  mgr:abort("leech_seed_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)

 -- 3. AA: wcBehaviorHook no-chase, range 1200, single-step Mini Ice Blast, Cold Feet flag off,
 --    Snowman Crystal Nova (slow-only NOT Frostbite), Big Ice Blast self-flight & safe abort
 test("AA_PKG9_NO_CHASE_NOVA_BIG_BLAST_AND_CONFLICT_FLAG", function(env)
  require("wc_bosses_extra")
  local AA = require("winter.bosses.ancient_apparition")
  AA.init()
  assert(AA.CFG.miniBlastRange == 1200, "AA range must be 1200")
  assert(AA.CFG.boneChillColdFeetEnabled == false, "Cold Feet conflict flag must default to false")

  local h = env.makeUnit("npc_dota_hero_sven", makeVec(0, 0, 128), 2, true, 0)
  local mgr = env.makeManager({ h })
  mgr:start("boss_ancient_apparition", 1, env.now)
  local st = assert(mgr.active.aaState)
  assert(st.boss.wcBehaviorHook and st.boss.wcBehaviorHook() == true, "AA must register wcBehaviorHook returning true")

  -- Cold Feet gated off even at 25 Bone Chill stacks
  local stacks, triggered = AA.addBoneChill(st.boss, h, 25)
  assert(stacks == 20 and triggered == false and not h:HasModifier("modifier_wc_cold_feet_boss"),
   "Cold Feet must stay disabled while boneChillColdFeetEnabled==false")

  -- Single canonical Mini Ice Blast progression 1..5..1 + ice_blast_initial FX (NOT ice_blast_final)
  env.resetEvents()
  st.miniBlastStep = 1
  local radii = {}
  for i = 1, 6 do
   local ok, step, r = AA.fireMiniIceBlast(mgr, st, h)
   assert(ok)
   radii[i] = r
  end
  assert(radii[1] == 130 and radii[2] == 160 and radii[3] == 190 and radii[4] == 220 and radii[5] == 250 and radii[6] == 130,
   "Mini Ice Blast radii must cycle 130->160->190->220->250->130")
  assert(env.hasFx("ancient_apparition_ice_blast_initial.vpcf"), "Basic shot must use ice_blast_initial fallback")
  for _, rec in ipairs(env.createdFx) do
   assert(not rec.path:find("ice_blast_final.vpcf", 1, true), "Basic Mini Ice Blast must NOT use ice_blast_final.vpcf!")
  end
  -- castMiniIceBlasts must NOT mutate st.miniBlastStep
  local stepBefore = st.miniBlastStep
  assert(AA.castMiniIceBlasts(mgr, st, 3) == true)
  assert(st.miniBlastStep == stepBefore, "castMiniIceBlasts must not duplicate-mutate miniBlastStep!")

  -- Snowman death -> Crystal Nova (radius == 300, damage + MS/AS slow, strictly NOT Frostbite)
  local novaEvents = 0
  mgr.events:on("aa_snowman_crystal_nova", function() novaEvents = novaEvents + 1 end)
  assert(AA.spawnSnowmanVortex(mgr, st, makeVec(100, 0, 128)) == true)
  local rec = st.snowmen[#st.snowmen]
  env.resetEvents()
  rec.unit.wcOnSegmentHit(h, nil)
  for _ = 1, 5 do rec.unit.wcOnSegmentHit(h, nil) end
  assert(not rec.unit:IsAlive(), "Snowman must die after 6 segment hits")
  assert(novaEvents == 1, "Snowman death must trigger exactly 1 Crystal Nova")
  assert(h:HasModifier("modifier_wc_aa_crystal_nova_slow"), "Crystal Nova did not apply slow modifier")
  assert(not h:HasModifier("modifier_wc_boss_frozen"), "Crystal Nova must NOT apply Frostbite/frozen root!")
  assert(#env.damageEvents >= 1, "Crystal Nova did not deal magic damage")

  -- Big Ice Blast self-flight: hidden/invulnerable during flight, lands at target with no-heal & visible again
  env.resetEvents()
  local startPos = st.boss:GetAbsOrigin()
  local dest = makeVec(300, 100, 128)
  h:SetAbsOrigin(dest)
  assert(AA.castBigIceBlast(mgr, st, dest) == true)
  assert(st.bigBlastFlying == true and st.boss._nodraw == true and st.boss:HasModifier("modifier_wc_aa_ice_blast_flight"))
  env.advance(0.5, 0.05, mgr)
  local midPos = st.boss:GetAbsOrigin()
  assert((midPos - startPos):Length2D() > 50, "AA did not move smoothly along Big Ice Blast trajectory")
  env.advance(AA.CFG.bigBlastFlightTime + 0.1, 0.05, mgr)
  assert(st.bigBlastFlying == false and st.boss._nodraw == false and not st.boss:HasModifier("modifier_wc_aa_ice_blast_flight"),
   "AA stayed stuck invisible/invulnerable after Big Ice Blast landing!")
  assert((st.boss:GetAbsOrigin() - dest):Length2D() < 10, "AA did not reappear at Big Ice Blast impact point")
  assert(h:HasModifier("modifier_wc_aa_no_heal"), "Big Ice Blast must apply no-heal debuff")

  -- Mid-flight abort safely restores AA visibility & removes flight modifier
  assert(AA.castBigIceBlast(mgr, st, makeVec(0, 0, 128)) == true)
  assert(st.boss._nodraw == true)
  mgr:abort("aa_mid_flight_abort")
  assert(st.boss._nodraw == false and not st.boss:HasModifier("modifier_wc_aa_ice_blast_flight"))
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)

 -- 4. Jakiro: sequential alternation, 1.5s trails, ice_wall slow-only (no stun),
 --    circular 10s ring + 5s post-expire gap + center 360 deg unified Dual Breath
 test("JAKIRO_PKG9_ALTERNATION_ICEWALL_RING_AND_360_BREATH", function(env)
  require("wc_bosses_extra")
  local Jakiro = require("winter.bosses.jakiro")
  Jakiro.init()
  local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(-120, 0, 128), 2, true, 0)
  local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(120, 0, 128), 2, true, 1)
  local mgr = env.makeManager({ h1, h2 })
  mgr:start("boss_jakiro", 1, env.now)
  local st = assert(mgr.active.jakiroState)
  assert(st.boss.wcBehaviorHook and st.boss.wcBehaviorHook() == true)
  assert(st.boss:HasModifier("modifier_wc_jakiro_disarm"))
  assert(Jakiro.CFG.liquidFireDuration == 1.5 and Jakiro.CFG.liquidFrostDuration == 1.5)

  -- Sequential alternation in onTick (NOT simultaneous!)
  st.nextRingAllowedAt = env.now + 999
  env.advance(Jakiro.CFG.headAttackInterval + 0.05, 0.05, mgr)
  assert(st.nextHead == "ice", "First alternating head shot must be fire (flipping nextHead to ice)")
  assert(env.hasFx("jakiro_base_attack_fire.vpcf") and not env.hasFx("jakiro_liquid_ice_projectile_attack.vpcf"),
   "Fire and Ice fired simultaneously instead of sequentially!")
  env.advance(Jakiro.CFG.headAttackInterval + 0.05, 0.05, mgr)
  assert(st.nextHead == "fire", "Second alternating head shot must be ice (flipping nextHead to fire)")
  assert(env.hasFx("jakiro_liquid_ice_projectile_attack.vpcf"))

  -- Ice Wall slow-only check (no stun!)
  env.resetEvents()
  st.trails = {
   { kind = "ice_wall", pos = h1:GetAbsOrigin(), radius = 150, armedAt = env.now, expiresAt = env.now + 1.5, dps = Jakiro.CFG.iceWallDps },
  }
  st.nextTrailTick = env.now
  mgr:update(env.now)
  assert(h1:HasModifier("modifier_wc_jakiro_ice_wall_slow"), "Basic Ice Wall trail must apply slow")
  assert(not h1:HasModifier("modifier_wc_boss_frozen"), "Basic Ice Wall trail must NOT stun!")

  -- Enclosing check: spread too far -> false; clustered -> true
  h2:SetAbsOrigin(makeVec(1800, 0, 128))
  local _, _, okFar = Jakiro.computeEnclosingRing(mgr, nil)
  assert(okFar == false, "computeEnclosingRing must fail when heroes cannot be enclosed")
  h2:SetAbsOrigin(makeVec(120, 0, 128))
  local rc, rr, okNear = Jakiro.computeEnclosingRing(mgr, nil)
  assert(okNear == true and rr <= Jakiro.CFG.ringRadiusMax)

  -- Circular 10s ring + 5s gap + center unified 360 deg Dual Breath
  env.resetEvents()
  local ringEv = nil
  mgr.events:on("jakiro_ring_formed", function(ev) ringEv = ev.data end)
  assert(Jakiro.castCircularDiveRing(mgr, st, "ice", { ignoreCooldown = true, center = rc, radius = rr }) == true)
  env.advance(Jakiro.CFG.ringDiveDuration + 0.1, 0.05, mgr)
  assert(ringEv ~= nil and ringEv.segments == Jakiro.CFG.ringSegments, "Ring did not form all segments")
  assert(math.abs((st.ringExpiresAt - (ringEv.expiresAt - Jakiro.CFG.ringDuration)) - 10.0) < 0.01, "Ring must persist 10s")
  assert(math.abs((st.nextRingAllowedAt - st.ringExpiresAt) - 5.0) < 0.01, "Must enforce 5s gap AFTER ring expiration")

  -- Move to center and begin 360 deg unified Dual Breath stream
  env.advance(Jakiro.CFG.ringCenterMoveTime + Jakiro.CFG.ringSweepWindup + 0.15, 0.05, mgr)
  assert((st.boss:GetAbsOrigin() - rc):Length2D() < 10, "Jakiro must stand at ring center for Dual Breath")
  assert(st.sweeping == true and math.abs(st.lastSweepArcRad - math.pi * 2) < 0.01, "Dual Breath must perform 360 deg sweep")
  -- Verify fire & ice beams share the exact same unified velocity vector (CP1)
  local fireVel, iceVel = nil, nil
  for _, fx in pairs(env.liveFx) do
   if fx.path == Jakiro.ASSETS.breathFx then fireVel = fx.cps[1] end
   if fx.path == Jakiro.ASSETS.breathIceFx then iceVel = fx.cps[1] end
  end
  assert(fireVel and iceVel, "Both fire and ice Dual Breath FX must be active")
  assert(math.abs(fireVel.x - iceVel.x) < 1e-3 and math.abs(fireVel.y - iceVel.y) < 1e-3,
   "Fire and ice Dual Breath must stream along the exact same unified rotating facing vector!")

  -- Sweep terminates strictly after ONE full revolution
  env.advance(Jakiro.CFG.ringSweepDuration + 0.2, 0.05, mgr)
  assert(st.sweeping == false and st.boss.wcBusy == false, "360 deg Dual Breath must stop after one full turn")
  mgr:abort("jakiro_pkg9_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)

 -- 5. Razor: Arc Lightning (live repair, no resurrect), Ball Lightning 3-flight recovery
 --    (other 7 blocked, stepped % heal, occupied node kill -> stun bypassing BossImmunity & abort),
 --    and scaling multi-target chains 8->0 (0-node 4th hit != 3rd target, non-recursive)
 test("RAZOR_PKG9_ARC_RECOVERY_AND_SCALING_CHAINS", function(env)
  require("wc_bosses_extra")
  local BossImmunity = require("winter.boss_immunity")
  local Razor = require("winter.bosses.razor")
  Razor.init()
  local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(1150, 0, 128), 2, true, 0)
  local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(1250, 0, 128), 2, true, 1)
  local h3 = env.makeUnit("npc_dota_hero_drow_ranger", makeVec(1350, 0, 128), 2, true, 2)
  local mgr = env.makeManager({ h1, h2, h3 })
  mgr:start("boss_razor", 1, env.now)
  local st = assert(mgr.active.razorState)

  -- Arc Lightning repairs living generator, damages hero, NEVER resurrects dead generator!
  local g1, g2 = st.generators[1], st.generators[2]
  g1:SetHealth(400)
  g2:ForceKill()
  env.resetEvents()
  local okArc = Razor.castArcLightning(mgr, st, g1)
  assert(okArc == true)
  assert(g1:GetHealth() == 400 + Razor.CFG.arcLightningGenHeal, "Arc Lightning must repair living generator")
  assert(not g2:IsAlive() and g2:GetHealth() == 0, "Arc Lightning MUST NEVER resurrect dead generator!")
  assert(env.hasFx("zuus_arc_lightning.vpcf"), "Missing verified zuus_arc_lightning.vpcf")
  local heroArcDmg = false
  for _, e in ipairs(env.damageEvents) do if e.victim == h1 then heroArcDmg = true end end
  assert(heroArcDmg, "Arc Lightning must bounce onto nearby hero and deal damage")

  -- Scaling multi-target chain count & 0-node 4th-hit rule (cannot re-hit 3rd target, non-recursive)
  assert(Razor.getAttackChainCount(8) == 1 and Razor.getAttackChainCount(6) == 1)
  assert(Razor.getAttackChainCount(5) == 2 and Razor.getAttackChainCount(3) == 2)
  assert(Razor.getAttackChainCount(2) == 3 and Razor.getAttackChainCount(1) == 3)
  assert(Razor.getAttackChainCount(0) == 4)
  local hits0 = Razor.selectBasicChainTargets(h1, { h1, h2, h3 }, 0, 550)
  assert(#hits0 == 4, "0-node chain must deal 4 total hits (got " .. #hits0 .. ")")
  assert(hits0[1] == h1 and hits0[2] == h2 and hits0[3] == h3, "First 3 hits must be distinct nearest heroes")
  assert(hits0[4] ~= hits0[3], "4th bounce MUST NOT re-hit the 3rd target!")
  assert(hits0[4] == h1 or hits0[4] == h2, "4th bounce should re-hit earlier target h1 or h2")

  -- Ball Lightning 3-flight recovery: full completion heals stepped % max HP (6+8+10 = 24%, NOT reset-to-25%)
  st.boss:SetHealth(2500)
  st.recoveryThresholdsUsed = { [70] = true, [40] = true }
  local blockedCount = 0
  assert(Razor.startRecoveryPhase(mgr, st, { stayDuration = 0.6 }) == true)
  assert(st.recoveryActive == true and st.boss._nodraw == true and st.boss:HasModifier("modifier_wc_razor_ball_flight"))
  for _, g in ipairs(st.generators) do
   if g:IsAlive() and g ~= st.recoveryOccupiedGen and g:HasModifier("modifier_wc_razor_gen_blocked") then
    blockedCount = blockedCount + 1
   end
  end
  assert(blockedCount == 6, "All non-occupied living generators (6 of 7 alive) must be blocked during recovery! got=" .. blockedCount)
  -- Run full 3 flights (each ~1s flight + 0.6s stay)
  env.advance(8.0, 0.05, mgr)
  assert(st.recoveryActive == false and st.boss._nodraw == false and not st.boss:HasModifier("modifier_wc_razor_ball_flight"),
   "Recovery phase did not complete cleanly after 3 flights")
  local expectedHp = 2500 + math.floor(5000 * 0.06) + math.floor(5000 * 0.08) + math.floor(5000 * 0.10)
  assert(st.boss:GetHealth() == expectedHp, string.format("Expected stepped heal HP=%d, got %d", expectedHp, st.boss:GetHealth()))
  for _, g in ipairs(st.generators) do
   assert(not g:HasModifier("modifier_wc_razor_gen_blocked"), "Generator left blocked after recovery ended")
  end

  -- Counterplay: destroy occupied node -> eject, stun bypassing BossImmunity, unblock all, abort remaining flights!
  assert(Razor.startRecoveryPhase(mgr, st, { stayDuration = 1.0 }) == true)
  local occ = assert(st.recoveryOccupiedGen)
  local interrupted = false
  mgr.events:on("razor_recovery_interrupted", function() interrupted = true end)
  occ:ForceKill()
  mgr:update(env.now)
  assert(interrupted == true and st.recoveryActive == false, "Destroying occupied node must abort recovery immediately!")
  assert(st.boss._nodraw == false and not st.boss:HasModifier("modifier_wc_razor_ball_flight"))
  local stunMod = st.boss:FindModifierByName("modifier_wc_razor_overload_stun")
  assert(stunMod ~= nil, "Razor must receive overload stun when occupied node is destroyed")
  assert(BossImmunity.isBlockedModifier("modifier_wc_razor_overload_stun", st.boss, stunMod:GetCaster()) == false,
   "Self-cast mechanic-break stun must bypass BossImmunity!")
  for _, g in ipairs(st.generators) do
   assert(not g:HasModifier("modifier_wc_razor_gen_blocked"), "Remaining generators stayed blocked after interrupt")
  end

  mgr:abort("razor_pkg9_done")
  assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)

 -- 6. RT1 regressions: C1 Razor recovery error, M1 AA Big Ice Blast error/interrupt & OnDestroy RemoveNoDraw,
 --    Jakiro dive error, Treant Sprout dead-boss/cap headroom, BossImmunity 7 self-state mods, AA crystal nova as_slow
 test("RT1_C1_M1_AND_MINORS_REGRESSIONS", function(env)
  require("wc_bosses_extra")
  local BossImmunity = require("winter.boss_immunity")
  local Razor = require("winter.bosses.razor")
  local AA = require("winter.bosses.ancient_apparition")
  local Jakiro = require("winter.bosses.jakiro")
  local Treant = require("winter.bosses.treant")
  require("wc_treant")

  -- BossImmunity: 5 pure self-state modifiers remain allowed even with nil caster;
  -- 2 §3.1 exception stuns are strictly source-verified (nil/hero spoof blocked, exact boss source allowed)
  for _, modName in ipairs({
   "modifier_wc_ogre_cold_embrace",
   "modifier_wc_ogre_enrage",
   "modifier_wc_aa_ice_blast_flight",
   "modifier_wc_jakiro_dive_flight",
   "modifier_wc_razor_ball_flight",
  }) do
   assert(BossImmunity.BOSS_SELF_STATE_MODIFIERS[modName] == true, "Missing self-state modifier: " .. modName)
   local dummyBoss = env.makeUnit("npc_winter_razor_boss", makeVec(0, 0, 128), 3, false, nil)
   assert(BossImmunity.isBlockedModifier(modName, dummyBoss, nil) == false, modName .. " must not be blocked with nil caster")
  end
  do
   assert(type(BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS.modifier_wc_ogre_duo_stun) == "table")
   assert(type(BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS.modifier_wc_razor_overload_stun) == "table")
   local brute = env.makeUnit("npc_winter_ogre_brute", makeVec(0, 0, 128), 3, false, nil)
   local mage = env.makeUnit("npc_winter_ogre_frostmage", makeVec(100, 0, 128), 3, false, nil)
   local razor = env.makeUnit("npc_winter_razor_boss", makeVec(0, 0, 128), 3, false, nil)
   local gen = env.makeUnit("npc_winter_razor_generator", makeVec(100, 0, 128), 3, false, nil)
   local hero = env.makeUnit("npc_dota_hero_sven", makeVec(200, 0, 128), 2, true, 0)
   assert(BossImmunity.isBlockedModifier("modifier_wc_ogre_duo_stun", mage, brute) == false, "Ogre brute->mage stun exception must pass")
   assert(BossImmunity.isBlockedModifier("modifier_wc_ogre_duo_stun", mage, nil) == true, "Ogre duo stun with nil caster must be blocked")
   assert(BossImmunity.isBlockedModifier("modifier_wc_ogre_duo_stun", mage, hero) == true, "Ogre duo stun from hero spoof must be blocked")
   assert(BossImmunity.isBlockedModifier("modifier_wc_razor_overload_stun", razor, razor) == false, "Razor self overload stun exception must pass")
   assert(BossImmunity.isBlockedModifier("modifier_wc_razor_overload_stun", razor, gen) == false, "Razor generator overload stun exception must pass")
   assert(BossImmunity.isBlockedModifier("modifier_wc_razor_overload_stun", razor, nil) == true, "Razor overload stun with nil caster must be blocked")
   assert(BossImmunity.isBlockedModifier("modifier_wc_razor_overload_stun", razor, hero) == true, "Razor overload stun from hero spoof must be blocked")
  end

  -- C1: Razor Ball Lightning recovery callback error cleans state, restores visibility, unblocks all 7 nodes,
  --     and modifier_wc_razor_ball_flight uses a finite safety duration + OnDestroy RemoveNoDraw defense-in-depth
  Razor.init()
  local h = env.makeUnit("npc_dota_hero_sven", makeVec(1150, 0, 128), 2, true, 0)
  local mgr = env.makeManager({ h })
  mgr:start("boss_razor", 1, env.now)
  local rst = assert(mgr.active.razorState)
  assert(Razor.startRecoveryPhase(mgr, rst, { stayDuration = 1.0 }) == true)
  local flightMod = assert(rst.boss:FindModifierByName("modifier_wc_razor_ball_flight"))
  assert(flightMod._kv and type(flightMod._kv.duration) == "number" and flightMod._kv.duration > 0,
   "modifier_wc_razor_ball_flight must have a finite positive safety duration")
  local origSetPos = rst.boss.SetAbsOrigin
  rst.boss.SetAbsOrigin = function() error("injected_razor_recovery_boom") end
  env.advance(0.1, 0.05, mgr)
  rst.boss.SetAbsOrigin = origSetPos
  assert(rst.recoveryActive == false, "Razor recovery must abort cleanly on callback error")
  assert(rst.boss._nodraw == false, "Razor must NOT stay invisible after recovery error")
  assert(not rst.boss:HasModifier("modifier_wc_razor_ball_flight"), "Razor flight modifier must be removed on error")
  assert(not rst.boss.wcBusy, "Razor wcBusy must be cleared on error")
  local blockedAfter = 0
  for _, g in ipairs(rst.generators) do
   if g:HasModifier("modifier_wc_razor_gen_blocked") then blockedAfter = blockedAfter + 1 end
  end
  assert(blockedAfter == 0, "Other generators stayed blocked after Razor recovery error: " .. blockedAfter)
  -- Defense-in-depth OnDestroy restores NoDraw directly
  rst.boss:AddNoDraw()
  local rMod2 = rst.boss:AddNewModifier(rst.boss, nil, "modifier_wc_razor_ball_flight", { duration = 2.0 })
  assert(rst.boss._nodraw == true)
  rMod2:Destroy()
  assert(rst.boss._nodraw == false, "modifier_wc_razor_ball_flight:OnDestroy must call RemoveNoDraw()")
  mgr:abort("rt1_razor_done")

  -- M1: AA Big Ice Blast error, onInterrupt, OnDestroy RemoveNoDraw, and crystal nova kv.as_slow
  AA.init()
  local mgrAA = env.makeManager({ h })
  mgrAA:start("boss_ancient_apparition", 1, env.now)
  local ast = assert(mgrAA.active.aaState)
  assert(AA.castBigIceBlast(mgrAA, ast, makeVec(400, 0, 128)) == true)
  assert(ast.boss._nodraw == true and ast.boss.wcBusy == true)
  local origAASetPos = ast.boss.SetAbsOrigin
  ast.boss.SetAbsOrigin = function() error("injected_aa_blast_boom") end
  env.advance(0.1, 0.05, mgrAA)
  ast.boss.SetAbsOrigin = origAASetPos
  assert(ast.bigBlastFlying == false and ast.boss._nodraw == false and not ast.boss.wcBusy,
   "AA Big Ice Blast error must restore visibility and clear wcBusy")
  assert(not ast.boss:HasModifier("modifier_wc_aa_ice_blast_flight"))
  -- onInterrupt pattern callback
  assert(AA.castBigIceBlast(mgrAA, ast, makeVec(400, 0, 128)) == true)
  assert(ast.boss._nodraw == true)
  local aaBoss = assert(mgrAA.bosses:getBoss("ancient_apparition"))
  assert(type(aaBoss.patterns.big_ice_blast.onInterrupt) == "function", "big_ice_blast missing onInterrupt")
  aaBoss.patterns.big_ice_blast.onInterrupt(aaBoss, "test_interrupt")
  assert(ast.bigBlastFlying == false and ast.boss._nodraw == false and not ast.boss.wcBusy,
   "AA big_ice_blast.onInterrupt must restore visibility and clear wcBusy")
  -- Defense-in-depth OnDestroy restores NoDraw directly
  ast.boss:AddNoDraw()
  local aMod2 = ast.boss:AddNewModifier(ast.boss, nil, "modifier_wc_aa_ice_blast_flight", { duration = 2.0 })
  aMod2:Destroy()
  assert(ast.boss._nodraw == false, "modifier_wc_aa_ice_blast_flight:OnDestroy must call RemoveNoDraw()")
  -- Crystal Nova respects kv.as_slow
  local cnMod = h:AddNewModifier(ast.boss, nil, "modifier_wc_aa_crystal_nova_slow", { duration = 3.0, ms_slow = -22, as_slow = -45 })
  assert(cnMod:GetModifierMoveSpeedBonus_Percentage() == -22)
  assert(cnMod:GetModifierAttackSpeedBonus_Constant() == -45, "Expected -45 AS slow from kv.as_slow")
  cnMod:OnRefresh({ ms_slow = -18, as_slow = -15 })
  assert(cnMod:GetModifierAttackSpeedBonus_Constant() == -15, "Expected -15 AS slow after OnRefresh")
  mgrAA:abort("rt1_aa_done")

  -- Jakiro circular dive callback error cleans diveActive, wcBusy, and flight modifier
  Jakiro.init()
  local mgrJ = env.makeManager({ h })
  mgrJ:start("boss_jakiro", 1, env.now)
  local jst = assert(mgrJ.active.jakiroState)
  assert(Jakiro.castCircularDiveRing(mgrJ, jst, "fire", { ignoreCooldown = true, center = makeVec(0, 0, 128), radius = 400 }) == true)
  assert(jst.diveActive == true and jst.boss.wcBusy == true)
  local origJSetPos = jst.boss.SetAbsOrigin
  jst.boss.SetAbsOrigin = function() error("injected_jakiro_dive_boom") end
  env.advance(0.1, 0.05, mgrJ)
  jst.boss.SetAbsOrigin = origJSetPos
  assert(jst.diveActive == false and not jst.boss.wcBusy and not jst.boss:HasModifier("modifier_wc_jakiro_dive_flight"),
   "Jakiro circular dive error must release diveActive, wcBusy, and flight modifier")
  mgrJ:abort("rt1_jakiro_done")

  -- Treant Sprout dead-boss guard + headroom above 16 forest Ents
  Treant.init()
  local mgrT, arenaT = env.makeManager({ h })
  local spawnedEnts = 0
  arenaT.spawn = function(kind, _, _, _, pos)
   if kind == "treant_ent" then spawnedEnts = spawnedEnts + 1 end
   return env.makeUnit("npc_winter_" .. kind, pos, 3, false, nil)
  end
  mgrT:start("treant", 1, env.now)
  local tctx = assert(mgrT.active.treantCtx)
  -- Fill 16 ordinary forest Ents up to maxEnts cap
  for i = 1, 16 do
   local okOrd, eOrd = Treant.destroyOrdinaryTree(tctx, tctx.forestTrees[i], "cut", nil)
   assert(okOrd and eOrd ~= nil, "Expected forest ent #" .. i)
  end
  assert(spawnedEnts == 16)
  -- Sprout tree MUST still spawn guaranteed Ent above maxEnts=16 cap
  local okSp, spTrees = Treant.castSprout(tctx, h)
  assert(okSp and #spTrees == 8)
  local okSpEnt, spEnt = Treant.destroyOrdinaryTree(tctx, spTrees[1], "cut", nil)
  assert(okSpEnt and spEnt ~= nil, "Sprout tree must have headroom above maxEnts=16 cap!")
  assert(spawnedEnts == 17)
  -- Dead boss blocks Ent spawn from remaining Sprout tree
  tctx.boss:ForceKill()
  local okDead = Treant.destroyOrdinaryTree(tctx, spTrees[2], "cut", nil)
  assert(okDead == false and spawnedEnts == 17, "Dead boss must block Sprout Ent spawning")
  mgrT:abort("rt1_treant_done")
 end)

 print(string.format("[WC] check_pkg9_bosses_b: %d PASSED, %d FAILED", passed, failed))
 if failed > 0 then error("check_pkg9_bosses_b failed: " .. failed) end
 return true
end

-- Auto-run when executed directly via CLI (not require()'d from smoke_mock_dota.lua)
local isDirect = (not ...) or (arg and arg[0] and tostring(arg[0]):find("check_pkg9_bosses_b", 1, true))
if isDirect then
 local ok, err = pcall(M.run)
 if not ok then
  print("[FAIL] " .. tostring(err))
  os.exit(1)
 end
end

return M
