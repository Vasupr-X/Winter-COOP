-- Standalone Lua 5.1 / LuaJIT behavioral test suite for Package 6 Track 6B-4:
--   Old Year on Throne — Frostivus 2023 Wraith King Arcana King Kringle holiday set,
--   tracked wearable prop_dynamic cleanup, ambient particle lifecycle, real seated throne
--   pose controller (SEATED -> RISING -> EVACUATING -> RETURNING -> SEATED), sitSequence hook,
--   zero camera lock, and ArenaCfg current_6000 / enlarged_9000 coordinate verification.
-- Exposes: return { run = run } and supports direct CLI execution via luajit-cli.exe.

local M = {}

local EXPECTED_BASE_MODEL = "models/items/wraith_king/arcana/wraith_king_arcana.vmdl"
local EXPECTED_THRONE_MODEL = "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl"
local EXPECTED_AMBIENT_FX = "particles/econ/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_ambient.vpcf"
local EXPECTED_WEARABLES = {
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_armor_refit.vmdl",
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_arms_refit.vmdl",
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_back.vmdl",
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_head.vmdl",
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_shoulder.vmdl",
 "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_sword.vmdl",
}
local EXPECTED_ITEM_DEFS = {
 arms = 24202,
 armor = 24229,
 back = 24230,
 head = 24231,
 shoulder = 24282,
 weapon = 24300,
 bundle = 24317,
}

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
  "PATTACH_WORLDORIGIN", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_POINT_FOLLOW", "LUA_MODIFIER_MOTION_NONE",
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
  cameraCalls = {},
  fxList = {},
  fxSeq = 0,
 }

 local function restore()
  local ArenaCfg = package.loaded["winter.arena_cfg"]
  if ArenaCfg then ArenaCfg.ACTIVE_PROFILE = "current_6000" end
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
   _origModel = nil,
   _pos = makeVec(pos.x, pos.y, pos.z),
   _fwd = makeVec(0, -1, 0),
   _null = false,
   _alive = true,
   _mods = {},
   _orders = {},
   _gestures = {},
   _removedGestures = {},
   _fades = {},
   _seqCalls = {},
   _resetSeqCalls = 0,
   _seq = nil,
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
  function e:FollowEntity(parent, boneMerge)
   self._followParent = parent
   self._followBoneMerge = boneMerge
  end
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
  function e:SetSequence(seq)
   self._seq = seq
   self._seqCalls[#self._seqCalls + 1] = seq
  end
  function e:ResetSequence()
   self._seq = nil
   self._resetSeqCalls = self._resetSeqCalls + 1
  end
  function e:EmitSound() end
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
 rawset(_G, "LinkLuaModifier", function() end)
 rawset(_G, "PrecacheModel", function(path) env.precachedModels[#env.precachedModels + 1] = path end)
 rawset(_G, "PrecacheUnitByNameSync", function(name) env.precachedUnits[#env.precachedUnits + 1] = name end)
 rawset(_G, "PrecacheResource", function(kind, path) env.precachedRes[#env.precachedRes + 1] = { kind = kind, path = path } end)
 rawset(_G, "GetGroundPosition", function(p) return makeVec(p.x, p.y, p.z) end)
 rawset(_G, "FindClearSpaceForUnit", function(u, p)
  if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end
 end)
 rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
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
  CreateParticle = function(_, path, attach, owner)
   env.fxSeq = env.fxSeq + 1
   local id = env.fxSeq
   env.fxList[id] = {
    path = path,
    attach = attach,
    owner = owner,
    cpEnts = {},
    destroyCount = 0,
    releaseCount = 0,
   }
   return id
  end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function(_, id, cp, ent, attachType, attachName, vec, lockOrient)
   local fx = env.fxList[id]
   assert(fx ~= nil, "SetParticleControlEnt called on unknown particle id " .. tostring(id))
   fx.cpEnts[cp] = { ent = ent, attachType = attachType, attachName = attachName, vec = vec, lockOrient = lockOrient }
  end,
  DestroyParticle = function(_, id)
   local fx = env.fxList[id]
   assert(fx ~= nil, "DestroyParticle called on unknown particle id " .. tostring(id))
   fx.destroyCount = fx.destroyCount + 1
   assert(fx.destroyCount == 1, "Double DestroyParticle detected for id " .. tostring(id))
  end,
  ReleaseParticleIndex = function(_, id)
   local fx = env.fxList[id]
   assert(fx ~= nil, "ReleaseParticleIndex called on unknown particle id " .. tostring(id))
   fx.releaseCount = fx.releaseCount + 1
   assert(fx.releaseCount == 1, "Double ReleaseParticleIndex detected for id " .. tostring(id))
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
 rawset(_G, "PATTACH_POINT_FOLLOW", 4)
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
  u._pos = makeVec(pos.x, pos.y, pos.z)
 else
  local dir = (pos - cur):Normalized()
  u._pos = makeVec(cur.x + dir.x * step, cur.y + dir.y * step, cur.z)
 end
end

local function testPrecacheAndCosmetics(env)
 local OldYear = require("winter.old_year")
 OldYear.reset()
 env.props, env.units, env.precachedModels, env.precachedRes, env.fxList, env.fxSeq = {}, {}, {}, {}, {}, 0

 assert(type(OldYear.CFG.cosmetics.itemDefs) == "table", "Confirmed King Kringle itemDefs table must be present")
 for slot, expId in pairs(EXPECTED_ITEM_DEFS) do
  assert(OldYear.CFG.cosmetics.itemDefs[slot] == expId, "Unexpected ItemDef for " .. slot .. ": " .. tostring(OldYear.CFG.cosmetics.itemDefs[slot]))
 end

 OldYear.precache({})
 local modelSet = {}
 for _, m in ipairs(env.precachedModels) do modelSet[m] = true end
 assert(modelSet[EXPECTED_BASE_MODEL], "Missing precache for wraith_king_arcana.vmdl")
 assert(modelSet[EXPECTED_THRONE_MODEL], "Missing precache for wk_arc_throne_model.vmdl")
 for _, wm in ipairs(EXPECTED_WEARABLES) do
  assert(modelSet[wm], "Missing precache for King Kringle wearable: " .. wm)
 end
 local ambientPrecached = false
 for _, r in ipairs(env.precachedRes) do
  if r.kind == "particle" and r.path == EXPECTED_AMBIENT_FX then ambientPrecached = true end
 end
 assert(ambientPrecached, "Missing precache for frostivus_wraith_king_ambient.vpcf")

 local oy, throne = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
 assert(oy ~= nil and throne ~= nil)
 assert(oy._origModel == EXPECTED_BASE_MODEL and oy._model == EXPECTED_BASE_MODEL,
  "Old Year base model must be wraith_king_arcana.vmdl")
 assert(throne._model == EXPECTED_THRONE_MODEL, "Throne model must be wk_arc_throne_model.vmdl")

 local wearables = OldYear.getWearables()
 assert(OldYear.CFG.cosmetics.useNativeWearables == true, "Default useNativeWearables must be true")
 assert(OldYear.CFG.cosmetics.attachMode == "native_attach_wearables", "Default attachMode must be native_attach_wearables")
 assert(#wearables == 0, "Expected 0 prop_dynamic wearables in native AttachWearables mode, got " .. #wearables)
 assert(#env.props == 1 and env.props[1] == throne, "Only throne prop should spawn in native AttachWearables mode")

 assert(env.fxSeq == 1, "Expected exactly 1 ambient FX instance, got " .. env.fxSeq)
 local fx = env.fxList[1]
 assert(fx.path == EXPECTED_AMBIENT_FX, "Unexpected ambient FX path: " .. tostring(fx.path))
 assert(fx.attach == PATTACH_POINT_FOLLOW, "Ambient FX must attach with PATTACH_POINT_FOLLOW")
 assert(fx.owner == oy, "Ambient FX must be owned by Old Year unit")
 assert(fx.cpEnts[0] ~= nil and fx.cpEnts[0].ent == oy and fx.cpEnts[0].attachName == "attach_weapon",
  "Ambient FX CP0 must bind to confirmed attach_weapon attachment point")
 assert(fx.destroyCount == 0 and fx.releaseCount == 0)

 local diag = OldYear.getDiagnostics()
 assert(diag.baseModel == EXPECTED_BASE_MODEL)
 assert(diag.wearableCount == 0)
 assert(diag.useNativeWearables == true)
 assert(diag.attachMode == "native_attach_wearables")
 assert(diag.hasAmbientFx == true)
 assert(diag.isSeatedPoseActive == true)

 -- Rollback mode: useNativeWearables = false restores 6 King Kringle _refit prop_dynamic parts
 local savedNative = OldYear.CFG.cosmetics.useNativeWearables
 local rbOk, rbErr = pcall(function()
  OldYear.reset()
  OldYear.CFG.cosmetics.useNativeWearables = false
  local oyRb = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  local rbWearables = OldYear.getWearables()
  assert(#rbWearables == 6, "Expected exactly 6 attached King Kringle wearables in rollback mode, got " .. #rbWearables)
  local foundWearables = {}
  for _, w in ipairs(rbWearables) do
   assert(not w:IsNull(), "Rollback wearable must be valid while spawned")
   assert(w._followParent == oyRb and w._followBoneMerge == true,
    "Rollback wearable must call FollowEntity(unit, true): " .. tostring(w._model))
   foundWearables[w._model] = true
  end
  for _, wm in ipairs(EXPECTED_WEARABLES) do
   assert(foundWearables[wm], "Missing attached King Kringle wearable in rollback mode: " .. wm)
  end
  assert(OldYear.cleanup() == true)
  for _, w in ipairs(rbWearables) do
   assert(w:IsNull(), "Rollback wearable must be removed on cleanup")
  end
 end)
 OldYear.CFG.cosmetics.useNativeWearables = savedNative
 OldYear.reset()
 if not rbOk then error(rbErr, 0) end
end

local function testSeatedPoseFsmAndSequenceHook(env)
 local OldYear = require("winter.old_year")
 OldYear.reset()
 env.props, env.units, env.cameraCalls, env.fxList, env.fxSeq = {}, {}, {}, {}, 0
 env.now = 10.0

 local oy = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
 assert(OldYear.getState() == "SEATED")
 assert(OldYear.isSeatedPoseActive() == true)
 assert(oy:GetAbsOrigin().y == 5022 and oy:GetAbsOrigin().z == 54,
  "Seated Old Year must sit inside throne at seatOffsetY=-18, seatOffsetZ=18 (inner_5280)")
 assert(oy:GetForwardVector().y < -0.99, "Seated Old Year must face south")
 assert(OldYear.CFG.thronePose.sitSequence == "wk_taunt_throne", "Default sitSequence must be confirmed wk_taunt_throne")
 assert(oy._seq == "wk_taunt_throne" and #oy._seqCalls == 1,
  "Seated pose must apply confirmed wk_taunt_throne sequence")
 assert(#oy._gestures == 0, "Confirmed sitSequence must not stack ACT_DOTA_TAUNT gesture")

 -- Periodic sitRefreshInterval keeps seated sequence active without stacking gestures
 env.now = 13.1
 assert(OldYear.tick(env.now) == "SEATED")
 assert(OldYear.isSeatedPoseActive() == true)
 assert(oy._seq == "wk_taunt_throne" and #oy._seqCalls == 2)
 assert(#oy._gestures == 0)

 -- SEATED -> RISING clears pose & steps off throne
 oy._setOriginCalls = {}
 env.now = 15.0
 assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
 assert(OldYear.isSeatedPoseActive() == false)
 assert(oy._resetSeqCalls == 1 and oy._seq == nil, "RISING must call ResetSequence when wk_taunt_throne was applied")
 assert(#oy._setOriginCalls == 1 and oy._setOriginCalls[1].y == 4920 and oy._setOriginCalls[1].z == 36,
  "RISING must step off throne to standOffsetY=-120, standOffsetZ=0")

 -- RISING -> EVACUATING (pose remains inactive, zero SetAbsOrigin)
 oy._setOriginCalls = {}
 env.now = 15.9
 assert(OldYear.tick(env.now) == "EVACUATING")
 assert(OldYear.isSeatedPoseActive() == false)
 assert(#oy._setOriginCalls == 0)

 -- EVACUATING -> RETURNING (walks to throne approach standPos, pose remains inactive)
 env.now = 18.0
 assert(OldYear.onEvacuationEnd({ now = env.now }) == "RETURNING")
 assert(OldYear.isSeatedPoseActive() == false)
 assert(oy._orders[#oy._orders].pos.y == 4920)

 walkUnitToward(oy, makeVec(0, 4920, 36), 600)
 env.now = 19.0
 assert(OldYear.tick(env.now) == "SEATED")
 assert(OldYear.isSeatedPoseActive() == true)
 assert(oy:GetAbsOrigin().y == 5022 and oy:GetAbsOrigin().z == 54)
 assert(oy:GetForwardVector().y < -0.99)
 assert(oy._seq == "wk_taunt_throne", "Returning to throne must re-apply wk_taunt_throne")

 -- Fallback to ACT_DOTA_TAUNT if sitSequence is cleared to nil
 OldYear.reset()
 local savedSeq = OldYear.CFG.thronePose.sitSequence
 local ok, err = pcall(function()
  OldYear.CFG.thronePose.sitSequence = nil
  env.now = 30.0
  local u2 = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  assert(OldYear.isSeatedPoseActive() == true)
  assert(#u2._gestures == 1 and u2._gestures[1] == ACT_DOTA_TAUNT,
   "Fallback seated pose must start ACT_DOTA_TAUNT when sitSequence is nil")

  env.now = 33.1
  assert(OldYear.tick(env.now) == "SEATED")
  assert(#u2._removedGestures == 1 and u2._removedGestures[1] == ACT_DOTA_TAUNT)
  assert(#u2._gestures == 2 and u2._gestures[2] == ACT_DOTA_TAUNT)

  u2._removedGestures = {}
  env.now = 35.0
  assert(OldYear.onEvacuationStart({ now = env.now }) == "RISING")
  assert(OldYear.isSeatedPoseActive() == false)
  assert(#u2._removedGestures == 1 and u2._removedGestures[1] == ACT_DOTA_TAUNT)
 end)
 OldYear.CFG.thronePose.sitSequence = savedSeq
 if not ok then error(err, 0) end

 assert(#env.cameraCalls == 0, "Zero SetCameraTarget calls permitted")
end

local function testCleanupRespawnAndZeroOrphans(env)
 local OldYear = require("winter.old_year")
 OldYear.reset()
 env.props, env.units, env.fxList, env.fxSeq = {}, {}, {}, 0

 for cycle = 1, 3 do
  env.now = 100.0 + cycle * 10
  local oy, throne = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
  assert(oy ~= nil and throne ~= nil)
  assert(#OldYear.getWearables() == 0)
  assert(OldYear.cleanup() == true)
  -- Idempotent second cleanup must not double-destroy FX or error
  assert(OldYear.cleanup() == true)
  assert(OldYear.getUnit() == nil and OldYear.getThrone() == nil)
  assert(#OldYear.getWearables() == 0)
  assert(OldYear.isSeatedPoseActive() == false)
  assert(OldYear.getDiagnostics().hasAmbientFx == false)
 end

 -- Strictly zero orphan props & zero leaked/double-released FX across all 3 cycles
 local liveProps = 0
 for _, p in ipairs(env.props) do
  if not p:IsNull() then liveProps = liveProps + 1 end
 end
 assert(liveProps == 0, "Expected 0 orphan props after repeated cleanup/respawn cycles, got " .. liveProps)
 assert(#env.props == 3, "Expected 3 * (1 throne + 0 native wearables) = 3 total spawned props, got " .. #env.props)
 assert(env.fxSeq == 3, "Expected exactly 3 ambient FX across 3 spawns, got " .. env.fxSeq)
 for id, fx in pairs(env.fxList) do
  assert(fx.destroyCount == 1 and fx.releaseCount == 1,
   "Ambient FX " .. id .. " leaked or double-released (destroy=" .. fx.destroyCount .. ", release=" .. fx.releaseCount .. ")")
 end
end

local function testArenaProfileCoordinates(env)
 local ArenaCfg = require("winter.arena_cfg")
 local Hall = require("winter.hall")
 local OldYear = require("winter.old_year")
 OldYear.reset()

 -- inner_3840 (default)
 local cInner3840 = OldYear.resolveLayout({ x = 0, y = 0, z = 0 })
 assert(cInner3840.profileId == "inner_3840")
 assert(cInner3840.thronePos.y == 5040 and cInner3840.activePos.y == 4600)
 assert(cInner3840.seatPos.y == 5022 and cInner3840.seatPos.z == 54)
 assert(cInner3840.standPos.y == 4920 and cInner3840.standPos.z == 36)
 assert(Hall.getLayout().thronePos.y == 5040)

 -- inner_5280 (legacy preserved)
 local origProfile = ArenaCfg.ACTIVE_PROFILE
 ArenaCfg.ACTIVE_PROFILE = "inner_5280"
 local cInner = OldYear.resolveLayout({ x = 0, y = 0, z = 0 })
 assert(cInner.profileId == "inner_5280")
 assert(cInner.thronePos.y == 5040 and cInner.activePos.y == 4600)
 assert(cInner.seatPos.y == 5022 and cInner.seatPos.z == 54)
 assert(cInner.standPos.y == 4920 and cInner.standPos.z == 36)
 assert(Hall.getLayout().thronePos.y == 5040)

 -- current_6000 (legacy preserved)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 local c6 = OldYear.resolveLayout({ x = 0, y = 0, z = 0 })
 assert(c6.profileId == "current_6000")
 assert(c6.thronePos.y == 5160 and c6.activePos.y == 4720)
 assert(c6.seatPos.y == 5142 and c6.seatPos.z == 54)
 assert(c6.standPos.y == 5040 and c6.standPos.z == 36)
 assert(Hall.getLayout().thronePos.y == 5160)
 ArenaCfg.ACTIVE_PROFILE = origProfile

 -- enlarged_9000
 env.props, env.units, env.fxList, env.fxSeq = {}, {}, {}, 0
 local ok, err = pcall(function()
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  -- Pass real central-court center.z = -128 (from arena.lua / build.cjs) to ensure Old Year never seats underground!
  local c9 = OldYear.resolveLayout({ x = 0, y = 0, z = -128 })
  assert(c9.profileId == "enlarged_9000")
  assert(c9.thronePos.y == 6660 and c9.thronePos.z == 36 and c9.activePos.y == 6220 and c9.activePos.z == 36)
  assert(c9.seatPos.y == 6642 and c9.seatPos.z == 54)
  assert(c9.standPos.y == 6540 and c9.standPos.z == 36)
  Hall.init()
  assert(Hall.throne:GetAbsOrigin().y == 6660, "enlarged_9000 Hall throne Y must be 6660")
  local oy9, t9 = OldYear.ensureSpawned({ x = 0, y = 0, z = -128 })
  assert(t9 == Hall.throne, "OldYear must adopt Hall.throne on enlarged_9000")
  assert(oy9:GetAbsOrigin().y == 6642 and oy9:GetAbsOrigin().z == 54,
   "enlarged_9000 seated Old Year must sit at y=6642, z=54")
  assert(#OldYear.getWearables() == 0)
  OldYear.reset()
  assert(Hall.throne == nil)
 end)
 ArenaCfg.ACTIVE_PROFILE = "current_6000"
 if not ok then error(err, 0) end
end

function M.run()
 local env = makeEnv()
 local ok, err = pcall(function()
  testPrecacheAndCosmetics(env)
  testSeatedPoseFsmAndSequenceHook(env)
  testCleanupRespawnAndZeroOrphans(env)
  testArenaProfileCoordinates(env)
 end)
 env.restore()
 if not ok then error(err, 0) end
 print("[WC] check_pkg6_oldyear_kringle passed (WK Arcana + 6 King Kringle wearables + ambient FX, seated throne pose & sitSequence hook, zero leaks/orphans, zero camera lock, 6000/9000 coords)")
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg6_oldyear_kringle%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg6_oldyear_kringle%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
