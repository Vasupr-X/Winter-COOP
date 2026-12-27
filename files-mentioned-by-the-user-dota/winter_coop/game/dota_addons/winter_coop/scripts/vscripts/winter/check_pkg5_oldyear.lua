-- Standalone Lua 5.1 / LuaJIT behavioral test suite for Wave 5C Track 4:
--   (a) OldYear.ensureSpawned singleton contract (strictly 1 throne wk_arc_throne_model.vmdl +
--       1 npc_winter_old_year facing south at ArenaCfg.active().rooms.north, fallback model,
--       enlarged_9000 coordinate scaling, zero SetCameraTarget calls).
--   (b) Full 5-step FSM lifecycle: SEATED -> RISING -> EVACUATING -> RETURNING -> SEATED
--       (smooth MoveToPosition ground walk, seat mount/dismount only, zero camera locks, second cycle &
--       RETURNING interrupt with zero duplicate spawns, returnTimeout anti-deadlock fallback,
--       graceful recovery after external removal, clean reset()).
--   (c) hall.lua ambient tree swap (zero frostivus_tree.vmdl, uses tree_pine_01_heavysnow.vmdl),
--       ArenaCfg parameterization (current_6000 & enlarged_9000), throne deduplication with OldYear,
--       and Client-VM load safety of winter/old_year.lua.
-- Exposes: return { run = run } and supports direct CLI execution via luajit-cli.exe.

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   if type(b) == "number" then return makeVec(a.x * b, a.y * b, a.z * b) end
   return makeVec(a.x * b.x, a.y * b.y, a.z * b.z)
  end,
  __div = function(a, s) return makeVec(a.x / s, a.y / s, a.z / s) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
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
 local savedLoaded = {}
 local savedPath = package.path
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local trackedGlobals = {
  "Vector", "class", "IsServer", "IsClient", "LinkLuaModifier",
  "PrecacheModel", "PrecacheUnitByNameSync", "PrecacheResource",
  "GetGroundPosition", "FindClearSpaceForUnit", "SpawnEntityFromTableSynchronous",
  "CreateUnitByName", "UTIL_Remove", "GridNav", "ParticleManager",
  "GameRules", "PlayerResource",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_UNIT_CAP_MOVE_GROUND",
  "PATTACH_WORLDORIGIN", "PATTACH_ABSORIGIN_FOLLOW", "LUA_MODIFIER_MOTION_NONE",
  "MODIFIER_STATE_INVULNERABLE", "MODIFIER_STATE_NO_HEALTH_BAR",
  "MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_DISARMED",
  "MODIFIER_STATE_ROOTED", "MODIFIER_STATE_NO_UNIT_COLLISION",
  "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_SPAWN", "ACT_DOTA_VICTORY", "ACT_DOTA_TAUNT",
  "modifier_wc_old_year_seated", "modifier_wc_old_year_active",
 }
 local savedG = {}
 for _, k in ipairs(trackedGlobals) do savedG[k] = rawget(_G, k) end

 for k in pairs(package.loaded) do
  if k:match("^winter%.") then package.loaded[k] = nil end
 end

 local env = {
  now = 10.0,
  props = {},
  units = {},
  precachedModels = {},
  precachedUnits = {},
  precachedRes = {},
  linkedMods = {},
  sounds = {},
  cameraCalls = {},
  liveFx = {},
  fxSeq = 0,
  rejectPrimaryThrone = false,
 }

 local function restore()
  local ArenaCfg = package.loaded["winter.arena_cfg"]
  if ArenaCfg then ArenaCfg.ACTIVE_PROFILE = "inner_3840" end
  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do package.loaded[k] = v end
  for _, k in ipairs(trackedGlobals) do rawset(_G, k, savedG[k]) end
  package.path = savedPath
 end

 local function makeEnt(kind, name, pos, extra)
  local e = {
   _kind = kind,
   _name = name,
   _model = extra and extra.model or nil,
   _pos = makeVec(pos.x, pos.y, pos.z),
   _fwd = makeVec(0, -1, 0),
   _null = false,
   _alive = true,
   _mods = {},
   _orders = {},
   _gestures = {},
   _removedGestures = {},
   _resetSeqCalls = 0,
   _fades = {},
   _setOriginCalls = {},
   _followParent = nil,
   _followBoneMerge = nil,
   _moveCap = nil,
   _moveSpeed = 0,
  }
  function e:IsNull() return self._null end
  function e:IsAlive() return self._alive and not self._null end
  function e:GetUnitName() return self._name end
  function e:SetOriginalModel(m) self._origModel = m end
  function e:SetModel(m) self._model = m end
  function e:FollowEntity(parent, boneMerge) self._followParent = parent; self._followBoneMerge = boneMerge end
  function e:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function e:SetAbsOrigin(p)
   self._pos = makeVec(p.x, p.y, p.z)
   self._setOriginCalls[#self._setOriginCalls + 1] = makeVec(p.x, p.y, p.z)
  end
  function e:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function e:SetForwardVector(v)
   local n = makeVec(v.x, v.y, 0):Normalized()
   if n:Length2D() > 0 then self._fwd = n end
  end
  function e:SetMoveCapability(cap) self._moveCap = cap end
  function e:SetBaseMoveSpeed(spd) self._moveSpeed = spd end
  function e:Stop() self._orders[#self._orders + 1] = { kind = "stop" } end
  function e:MoveToPosition(p) self._orders[#self._orders + 1] = { kind = "move", pos = makeVec(p.x, p.y, p.z) } end
  function e:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function e:RemoveGesture(g) self._removedGestures[#self._removedGestures + 1] = g end
  function e:FadeGesture(g) self._fades[#self._fades + 1] = g end
  function e:SetSequence(seq) self._seq = seq end
  function e:ResetSequence() self._seq = nil; self._resetSeqCalls = (self._resetSeqCalls or 0) + 1 end
  function e:EmitSound(s) env.sounds[#env.sounds + 1] = s end
  function e:AddNewModifier(_, _, modName)
   local m = {
    _name = modName,
    IsNull = function() return false end,
    Destroy = function() self._mods[modName] = nil end,
   }
   self._mods[modName] = m
   return m
  end
  function e:HasModifier(modName) return self._mods[modName] ~= nil end
  function e:FindModifierByName(modName) return self._mods[modName] end
  function e:RemoveModifierByName(modName) self._mods[modName] = nil end
  return e
 end

 rawset(_G, "Vector", makeVec)
 rawset(_G, "class", function(base) return base or {} end)
 rawset(_G, "IsServer", function() return true end)
 rawset(_G, "IsClient", function() return false end)
 rawset(_G, "LinkLuaModifier", function(name, path, motion)
  env.linkedMods[name] = { path = path, motion = motion }
 end)
 rawset(_G, "PrecacheModel", function(path) env.precachedModels[#env.precachedModels + 1] = path end)
 rawset(_G, "PrecacheUnitByNameSync", function(name) env.precachedUnits[#env.precachedUnits + 1] = name end)
 rawset(_G, "PrecacheResource", function(kind, path) env.precachedRes[#env.precachedRes + 1] = { kind = kind, path = path } end)
 rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, p.z) end)
 rawset(_G, "FindClearSpaceForUnit", function(u, p)
  if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end
 end)
 rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
  if env.rejectPrimaryThrone and kv and kv.model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then
   return nil
  end
  local ent = makeEnt(cls, cls, kv and kv.origin or makeVec(0, 0, 0), { model = kv and kv.model })
  ent._scale = kv and kv.modelscale
  env.props[#env.props + 1] = ent
  return ent
 end)
 rawset(_G, "CreateUnitByName", function(name, pos)
  local u = makeEnt("unit", name, pos)
  env.units[#env.units + 1] = u
  return u
 end)
 rawset(_G, "UTIL_Remove", function(e)
  if e then e._null = true; e._alive = false end
 end)
 rawset(_G, "GridNav", { CanFindPath = function() return true end })
 rawset(_G, "ParticleManager", {
  CreateParticle = function(_, path)
   env.fxSeq = env.fxSeq + 1
   local id = env.fxSeq
   env.liveFx[id] = { path = path, destroyed = false, released = false }
   return id
  end,
  SetParticleControl = function() end,
  DestroyParticle = function(_, id)
   if env.liveFx[id] then env.liveFx[id].destroyed = true end
  end,
  ReleaseParticleIndex = function(_, id)
   if env.liveFx[id] then env.liveFx[id].released = true end
  end,
 })
 local modeEnt = { SetContextThink = function() end }
 rawset(_G, "GameRules", {
  GetGameTime = function() return env.now end,
  GetGameModeEntity = function() return modeEnt end,
 })
 rawset(_G, "PlayerResource", {
  SetCameraTarget = function(_, id, target)
   env.cameraCalls[#env.cameraCalls + 1] = { id = id, target = target }
  end,
 })
 rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
 rawset(_G, "DOTA_TEAM_BADGUYS", 3)
 rawset(_G, "DOTA_UNIT_CAP_MOVE_GROUND", 1)
 rawset(_G, "PATTACH_WORLDORIGIN", 2)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
 rawset(_G, "MODIFIER_STATE_INVULNERABLE", 1)
 rawset(_G, "MODIFIER_STATE_NO_HEALTH_BAR", 2)
 rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 3)
 rawset(_G, "MODIFIER_STATE_DISARMED", 4)
 rawset(_G, "MODIFIER_STATE_ROOTED", 5)
 rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 6)
 rawset(_G, "ACT_DOTA_CAST_ABILITY_1", 1510)
 rawset(_G, "ACT_DOTA_SPAWN", 1500)
 rawset(_G, "ACT_DOTA_VICTORY", 1508)
 rawset(_G, "ACT_DOTA_TAUNT", 1536)

 env.restore = restore
 return env
end

local function walkUnitToward(u, pos, step)
 local cur = u:GetAbsOrigin()
 local d = (pos - cur):Length2D()
 if d <= step then
  u._pos = makeVec(pos.x, pos.y, pos.z) -- simulate Dota engine ground locomotion (not Lua SetAbsOrigin)
 else
  local dir = (pos - cur):Normalized()
  u._pos = makeVec(cur.x + dir.x * step, cur.y + dir.y * step, cur.z)
 end
end

local function testClientVmSafety()
 local savedIsServer, savedIsClient, savedGR = _G.IsServer, _G.IsClient, _G.GameRules
 local savedLoaded = package.loaded["winter.old_year"]
 local savedSeated, savedActive = _G.modifier_wc_old_year_seated, _G.modifier_wc_old_year_active
 local ok, err = pcall(function()
  package.loaded["winter.old_year"] = nil
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.GameRules = nil
  _G.modifier_wc_old_year_seated = nil
  _G.modifier_wc_old_year_active = nil
  local mod = require("winter.old_year")
  assert(type(mod.ensureSpawned) == "function")
  assert(type(_G.modifier_wc_old_year_seated) == "table", "Seated modifier missing on Client VM")
  assert(type(_G.modifier_wc_old_year_active) == "table", "Active modifier missing on Client VM")
  local seatedState = _G.modifier_wc_old_year_seated:CheckState()
  assert(seatedState[MODIFIER_STATE_INVULNERABLE] == true)
  assert(seatedState[MODIFIER_STATE_NO_HEALTH_BAR] == true)
  assert(seatedState[MODIFIER_STATE_COMMAND_RESTRICTED] == true)
  assert(seatedState[MODIFIER_STATE_DISARMED] == true)
  assert(seatedState[MODIFIER_STATE_ROOTED] == true)
  local activeState = _G.modifier_wc_old_year_active:CheckState()
  assert(activeState[MODIFIER_STATE_INVULNERABLE] == true)
  assert(activeState[MODIFIER_STATE_NO_HEALTH_BAR] == true)
  assert(activeState[MODIFIER_STATE_COMMAND_RESTRICTED] == nil, "Active state must allow MoveToPosition")
 end)
 _G.IsServer, _G.IsClient, _G.GameRules = savedIsServer, savedIsClient, savedGR
 _G.modifier_wc_old_year_seated, _G.modifier_wc_old_year_active = savedSeated, savedActive
 package.loaded["winter.old_year"] = savedLoaded
 if not ok then error(err, 0) end
end

local function testSingletonAndFsm(env)
 local ArenaCfg = require("winter.arena_cfg")
 local OldYear = require("winter.old_year")
 OldYear.reset()
 env.props, env.units, env.sounds, env.cameraCalls = {}, {}, {}, {}

 -- Precache contract
 OldYear.precache({})
 local hasBase, hasPrimary, hasFallback, hasUnit, hasAmbient = false, false, false, false, false
 for _, m in ipairs(env.precachedModels) do
  if m == "models/items/wraith_king/arcana/wraith_king_arcana.vmdl" then hasBase = true end
  if m == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then hasPrimary = true end
  if m == "models/events/crownfall/survivors/imperia_throne/imperia_throne.vmdl" then hasFallback = true end
 end
 for _, u in ipairs(env.precachedUnits) do
  if u == "npc_winter_old_year" then hasUnit = true end
 end
 for _, r in ipairs(env.precachedRes) do
  if r.kind == "particle" and r.path == "particles/econ/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_ambient.vpcf" then
   hasAmbient = true
  end
 end
 assert(hasBase and hasPrimary and hasFallback and hasUnit and hasAmbient,
  "OldYear.precache must precache arcana base, primary/fallback throne, ambient FX, and npc_winter_old_year")

 -- (a) Strictly singleton spawn across 10 calls
 local firstUnit, firstThrone
 for i = 1, 10 do
  local u, t = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  if i == 1 then firstUnit, firstThrone = u, t end
  assert(u == firstUnit, "Call " .. i .. " spawned duplicate Old Year unit")
  assert(t == firstThrone, "Call " .. i .. " spawned duplicate throne prop")
 end
 assert(GameRules.WinterOldYear == OldYear, "GameRules.WinterOldYear must point to singleton")
 local throneCount, wearableCount = 0, 0
 for _, p in ipairs(env.props) do
  if p._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then throneCount = throneCount + 1 end
  if p._followParent == firstUnit then wearableCount = wearableCount + 1 end
 end
 assert(OldYear.CFG.cosmetics.useNativeWearables == true, "OldYear must default to useNativeWearables=true")
 assert(OldYear.CFG.cosmetics.attachMode == "native_attach_wearables", "OldYear must default to native_attach_wearables")
 assert(throneCount == 1, "Expected exactly 1 throne prop, got " .. throneCount)
 assert(wearableCount == 0, "Expected 0 duplicate prop_dynamic wearables in native AttachWearables mode, got " .. wearableCount)
 assert(#env.units == 1, "Expected exactly 1 Old Year unit, got " .. #env.units)
 assert(firstThrone._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl")
 assert(firstThrone:GetAbsOrigin().x == 0 and firstThrone:GetAbsOrigin().y == 5040 and firstThrone:GetAbsOrigin().z == 36)
 assert(env.units[1]:GetUnitName() == "npc_winter_old_year")
 assert(env.units[1]._model == "models/items/wraith_king/arcana/wraith_king_arcana.vmdl")
 assert(env.units[1]:GetAbsOrigin().y == 5022 and env.units[1]:GetAbsOrigin().z == 54)
 assert(math.abs(env.units[1]:GetForwardVector().x) < 1e-4 and env.units[1]:GetForwardVector().y < -0.99, "Seated Old Year must face south")
 assert(env.units[1]:HasModifier("modifier_wc_old_year_seated"))
 assert(not env.units[1]:HasModifier("modifier_wc_old_year_active"))
 assert(OldYear.isSeatedPoseActive() == true, "Seated pose must be active in SEATED")
 assert(env.units[1]._moveCap == DOTA_UNIT_CAP_MOVE_GROUND)
 assert(env.linkedMods.modifier_wc_old_year_seated ~= nil and env.linkedMods.modifier_wc_old_year_active ~= nil)
 assert(OldYear.getState() == "SEATED")
 assert(#env.cameraCalls == 0, "OldYear must NEVER call SetCameraTarget")

 -- (b) Full 5-step FSM lifecycle: SEATED -> RISING -> EVACUATING -> RETURNING -> SEATED
 local oy = OldYear.getUnit()
 oy._orders = {}
 oy._setOriginCalls = {}
 oy._gestures = {}
 oy._removedGestures = {}
 env.sounds = {}
 env.now = 20.0
 assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
 assert(OldYear.getState() == "RISING")
 assert(OldYear.isSeatedPoseActive() == false, "Seated pose must clear on RISING")
 assert(#oy._removedGestures >= 1 or (oy._resetSeqCalls >= 1 and oy._seq == nil), "Sit gesture or wk_taunt_throne sequence must be cleared on RISING")
 assert(#oy._setOriginCalls == 1 and oy._setOriginCalls[1].y == 4920 and oy._setOriginCalls[1].z == 36,
  "SEATED -> RISING must step forward off throne to standPos")
 assert(not oy:HasModifier("modifier_wc_old_year_seated"))
 assert(oy:HasModifier("modifier_wc_old_year_active"))
 assert(#env.sounds == 1 and env.sounds[1] == "Hero_SkeletonKing.Reincarnate")
 assert(#oy._gestures == 1, "Expected rise gesture on RISING")
 -- Repeated onEvacuationStart is idempotent
 assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
 assert(#env.sounds == 1 and #env.units == 1)

 -- Step off throne after 0.25s
 oy._setOriginCalls = {}
 env.now = 20.3
 assert(OldYear.tick(env.now) == "RISING")
 assert(#oy._orders >= 1 and oy._orders[#oy._orders].kind == "move" and oy._orders[#oy._orders].pos.y == 4840)
 assert(#oy._setOriginCalls == 0, "Old Year must walk via MoveToPosition, never SetAbsOrigin during step-off")

 -- Transition to EVACUATING at 0.8s
 env.now = 20.85
 assert(OldYear.tick(env.now) == "EVACUATING")
 assert(oy._orders[#oy._orders].kind == "move" and oy._orders[#oy._orders].pos.y == 4600)
 assert(#oy._fades >= 1, "Rise gesture should fade when entering EVACUATING")

 -- Simulate grounded walk to activePos & verify patrol repath without teleporting
 walkUnitToward(oy, makeVec(0, 4600, 36), 600)
 env.now = 21.2
 assert(OldYear.tick(env.now) == "EVACUATING")
 assert(oy._orders[#oy._orders].kind == "move" and oy._orders[#oy._orders].pos.y == 4600)
 assert(#oy._setOriginCalls == 0, "Active patrol must never call SetAbsOrigin")

 -- Start RETURNING toward throne approach point (standPos)
 env.now = 25.0
 assert(OldYear.onEvacuationEnd({ now = env.now }) == "RETURNING")
 assert(oy._orders[#oy._orders].kind == "move" and oy._orders[#oy._orders].pos.y == 4920)

 -- Partial walk, still RETURNING
 walkUnitToward(oy, makeVec(0, 4920, 36), 200)
 env.now = 25.5
 assert(OldYear.tick(env.now) == "RETURNING")
 assert(#oy._setOriginCalls == 0, "Returning walk must never call SetAbsOrigin")

 -- Finish walk into arrival radius -> clean SEATED transition mounted back onto throne seat
 walkUnitToward(oy, makeVec(0, 4920, 36), 400)
 env.now = 26.2
 assert(OldYear.tick(env.now) == "SEATED")
 assert(#oy._setOriginCalls == 1 and oy._setOriginCalls[1].y == 5022 and oy._setOriginCalls[1].z == 54,
  "Arrival at throne approach must re-align cleanly onto throne seat")
 assert(OldYear.isSeatedPoseActive() == true, "Returned Old Year must re-apply seated pose")
 assert(oy:HasModifier("modifier_wc_old_year_seated"))
 assert(not oy:HasModifier("modifier_wc_old_year_active"))
 assert(oy:GetForwardVector().y < -0.99, "Returned Old Year must face south")
 assert(OldYear.getDiagnostics().cycleCount == 1)

 -- Second cycle + interrupt RETURNING back into RISING -> zero duplicate spawns
 env.now = 30.0
 assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
 env.now = 31.0
 assert(OldYear.tick(env.now) == "EVACUATING")
 env.now = 32.0
 assert(OldYear.onEvacuationEnd({ now = env.now }) == "RETURNING")
 env.now = 32.5
 assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
 env.now = 33.5
 assert(OldYear.tick(env.now) == "EVACUATING")
 env.now = 34.0
 assert(OldYear.onEvacuationEnd({ now = env.now }) == "RETURNING")
 -- Keep unit far away beyond returnTimeout -> anti-deadlock fallback returns to SEATED
 oy._pos = makeVec(0, 4600, 36)
 env.now = 50.0
 assert(OldYear.tick(env.now) == "SEATED")
 assert(OldYear.getDiagnostics().returnTimeoutFallbacks == 1)
 assert(OldYear.getDiagnostics().cycleCount == 2)
 assert(#env.units == 1 and #env.props == 1, "Multiple evacuations must never duplicate Old Year, throne, or spawn prop_dynamic wearables in native mode")
 assert(#env.cameraCalls == 0, "Zero SetCameraTarget calls permitted across full FSM cycles")

 -- Graceful recovery if unit removed externally
 UTIL_Remove(oy)
 assert(OldYear.getUnit() == nil)
 env.now = 51.0
 assert(OldYear.tick(env.now) == "SEATED")
 local recovered = OldYear.getUnit()
 assert(recovered ~= nil and recovered ~= oy and OldYear.getDiagnostics().recoveryCount == 1)
 assert(recovered:HasModifier("modifier_wc_old_year_seated"))

 -- Clean reset removes throne & unit
 OldYear.reset()
 assert(recovered:IsNull() and firstThrone:IsNull(), "OldYear.reset must remove unit and throne")
 assert(GameRules.WinterOldYear == nil, "OldYear.reset must clear GameRules.WinterOldYear")

 -- Fallback throne model & enlarged_9000 coordinates
 env.rejectPrimaryThrone = true
 env.props, env.units = {}, {}
 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local _, ft = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  assert(ft ~= nil and ft._model == "models/events/crownfall/survivors/imperia_throne/imperia_throne.vmdl",
   "Fallback throne model must be used when primary returns nil")
  assert(ft:GetAbsOrigin().y == 6660, "enlarged_9000 throne Y must be 6660, got " .. tostring(ft:GetAbsOrigin().y))
  assert(OldYear.resolveLayout({ x = 0, y = 0, z = 0 }).activePos.y == 6220)
 end)
 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
 env.rejectPrimaryThrone = false
 OldYear.reset()
 if not ok then error(err, 0) end
end

local function testHallTreeSwapAndScaling(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Hall = require("winter.hall")
 local OldYear = require("winter.old_year")
 OldYear.reset()

 -- inner_3840 default check (inner_5280, current_6000 & enlarged_9000 also remain intact)
 env.props, env.units, env.precachedModels, env.cameraCalls = {}, {}, {}, {}
 Hall.precache({})
 for _, m in ipairs(env.precachedModels) do
  assert(not m:find("frostivus_tree", 1, true), "hall.lua must NOT precache frostivus_tree.vmdl: " .. m)
 end
 local hasSnowPine = false
 for _, m in ipairs(env.precachedModels) do
  if m == "models/props_tree/tree_pine_01_heavysnow.vmdl" then hasSnowPine = true end
 end
 assert(hasSnowPine, "hall.lua must precache tree_pine_01_heavysnow.vmdl")

 Hall.init()
 local spawnedSnowPines = 0
 local throneProps = 0
 for _, p in ipairs(env.props) do
  if p._model then
   assert(not p._model:find("frostivus_tree", 1, true), "hall.lua must NOT spawn frostivus_tree.vmdl")
   if p._model == "models/props_tree/tree_pine_01_heavysnow.vmdl" then spawnedSnowPines = spawnedSnowPines + 1 end
   if p._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then throneProps = throneProps + 1 end
  end
 end
 assert(spawnedSnowPines > 0, "Expected ambient tree_pine_01_heavysnow.vmdl props in hall")
 assert(throneProps == 1, "Expected 1 throne prop from Hall.init, got " .. throneProps)
 assert(Hall.throne:GetAbsOrigin().y == 5040)
 assert(Hall.pads[1].v.y == -4288)
 assert(Hall.gates[1].v.y == -3940)

 -- Adopting Hall.throne in OldYear.ensureSpawned spawns ZERO extra throne props and ZERO duplicate prop_dynamic wearables in native mode
 local beforeProps = #env.props
 local oyAdopted, adopted = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
 local throneAfter, wearablesAfter = 0, 0
 for i = beforeProps + 1, #env.props do
  if env.props[i]._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then throneAfter = throneAfter + 1 end
  if env.props[i]._followParent == oyAdopted then wearablesAfter = wearablesAfter + 1 end
 end
 assert(adopted == Hall.throne and throneAfter == 0, "OldYear must adopt existing Hall.throne without duplicating")
 assert(wearablesAfter == 0, "OldYear must attach 0 duplicate prop_dynamic wearables in native AttachWearables mode")
 OldYear.reset()
 assert(Hall.throne == nil, "OldYear.reset must clear adopted Hall.throne")

 -- Rollback toggle check: useNativeWearables = false spawns 6 King Kringle prop_dynamic parts and cleans them up
 local savedNative = OldYear.CFG.cosmetics.useNativeWearables
 local rbOk, rbErr = pcall(function()
  OldYear.CFG.cosmetics.useNativeWearables = false
  local beforeRb = #env.props
  local oyRb, _ = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  local rbWearables = 0
  for i = beforeRb + 1, #env.props do
   if env.props[i]._followParent == oyRb then rbWearables = rbWearables + 1 end
  end
  assert(rbWearables == 6, "Rollback mode (useNativeWearables=false) must attach 6 King Kringle wearables, got " .. rbWearables)
  OldYear.reset()
  for _, w in ipairs(OldYear.getWearables()) do assert(w:IsNull(), "Rollback wearable leaked after reset") end
 end)
 OldYear.CFG.cosmetics.useNativeWearables = savedNative
 if not rbOk then error(rbErr, 0) end

 -- enlarged_9000 parameterization check (always restored)
 env.props, env.units = {}, {}
 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  Hall.init()
  assert(Hall.throne:GetAbsOrigin().y == 6660, "enlarged_9000 Hall throne Y must be 6660")
  assert(Hall.pads[1].v.y == -5908, "enlarged_9000 Hall pad Y must be -5908")
  assert(Hall.gates[1].v.y == -5560, "enlarged_9000 Hall gate Y must be -5560")
  for _, p in ipairs(env.props) do
   if p._model then
    assert(not p._model:find("frostivus_tree", 1, true), "enlarged_9000 hall must NOT spawn frostivus_tree.vmdl")
   end
  end
 end)
 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
 if not ok then error(err, 0) end
end

function M.run()
 local env = makeEnv()
 local ok, err = pcall(function()
  testClientVmSafety()
  testSingletonAndFsm(env)
  testHallTreeSwapAndScaling(env)
 end)
 env.restore()
 if not ok then error(err, 0) end
 print("[WC] check_pkg5_oldyear passed (OldYear singleton 5-step FSM, zero camera lock, fallback throne, Hall pine swap & ArenaCfg 6000/9000 scaling)")
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg5_oldyear%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg5_oldyear%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
