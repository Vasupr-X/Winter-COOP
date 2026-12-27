-- Singleton Old Year on the North Throne (Owner Package 5 §22 + Package 6 §10).
-- Wraith King Arcana base + Frostivus 2023 King Kringle Arcana _refit wearable set + real seated throne pose.
-- 5-step FSM: SEATED -> RISING -> EVACUATING -> RETURNING -> SEATED.
-- Client-VM safe: no top-level require() and no server-only calls executed at module load.
-- Strictly zero camera takeover (SetCameraTarget NEVER called), zero player input lock, zero cutscenes.
--
-- KV NOTE (Coordinator follow-up): update npc_winter_old_year "Model" in npc_units_custom.txt to
-- models/items/wraith_king/arcana/wraith_king_arcana.vmdl (runtime applyBaseModel() also sets it safely).
-- MovementCapabilities=DOTA_UNIT_CAP_MOVE_GROUND and MovementSpeed=320 are already present in KV,
-- and ensureMoveCapability() keeps safe runtime fallbacks.

local function mkClass()
 if class then return class({}) end
 return {}
end

modifier_wc_old_year_seated = modifier_wc_old_year_seated or mkClass()
function modifier_wc_old_year_seated:IsHidden() return true end
function modifier_wc_old_year_seated:IsPurgable() return false end
function modifier_wc_old_year_seated:IsDebuff() return false end
function modifier_wc_old_year_seated:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_ROOTED] = true,
 }
end

modifier_wc_old_year_active = modifier_wc_old_year_active or mkClass()
function modifier_wc_old_year_active:IsHidden() return true end
function modifier_wc_old_year_active:IsPurgable() return false end
function modifier_wc_old_year_active:IsDebuff() return false end
function modifier_wc_old_year_active:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

local OldYear = {}

OldYear.ASSETS = {
 -- resource_references.csv:5975,7092,7208 (proven on npc_dota_creature in Valve aghanim2020/continuum);
 -- Coordinator vpk_paths.txt:16722 (vpk_paths.txt not stored in this worktree).
 baseModel = "models/items/wraith_king/arcana/wraith_king_arcana.vmdl",
 -- Coordinator vpk_paths.txt:16715.
 thronePrimary = "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl",
 throneFallback = "models/events/crownfall/survivors/imperia_throne/imperia_throne.vmdl",
 -- Frostivus 2023 King Kringle Arcana-compatible _refit set (exact VPK directory models/items/wraith_king/frostivus_wraith_king/,
 -- verified against local_vpk_cache/auto-7052/auto/vpk_paths.txt and Codex L3 items_game.txt check).
 wearableArmor = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_armor_refit.vmdl",
 wearableArms = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_arms_refit.vmdl",
 wearableBack = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_back.vmdl",
 wearableHead = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_head.vmdl",
 wearableShoulder = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_shoulder.vmdl",
 wearableSword = "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_sword.vmdl",
 -- VERIFIED_L3: frostivus_wraith_king_ambient.vpcf attaches to attach_weapon on wraith_king_arcana.vmdl.
 ambientFx = "particles/econ/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_ambient.vpcf",
 ambientAttachPoint = "attach_weapon",
 soundFile = "soundevents/game_sounds_heroes/game_sounds_skeletonking.vsndevts",
 soundRise = "Hero_SkeletonKing.Reincarnate", -- UNVERIFIED_VPK: confirm volume/timing fits rising cue in L4
}

OldYear.CFG = {
 unitName = "npc_winter_old_year",
 moveSpeed = 320,            -- [П] ground walk speed during evacuation/return (matches KV)
 standUpDuration = 0.8,      -- [П] brief wake/rise transition (no camera lock, no cutscene)
 stepOffDelay = 0.25,        -- [П] delay before stepping off throne toward staging point
 stagingOffsetY = 200,       -- [П] units south of throneY to step down cleanly
 patrolHalfWidth = 160,      -- [П] subtle ground patrol width across north evacuation zone
 patrolInterval = 2.5,       -- [П] re-issue patrol move order interval
 repathInterval = 1.0,       -- [П] repath interval while walking back to throne
 arrivalRadius = 48,         -- [П] arrival threshold without snapping
 returnTimeout = 12.0,       -- [П] safety fallback timeout if pathing back is blocked
 throneScalePrimary = 1.0,   -- UNVERIFIED_VPK: wk_arc_throne_model.vmdl scale requires L4 visual verification
 throneScaleFallback = 0.4,  -- matches existing hall.lua imperia_throne scale
 throneYaw = 0,              -- UNVERIFIED_VPK: wk_arc_throne_model.vmdl front orientation requires L4 check
 modPath = "winter/old_year",
 cosmetics = {
  setName = "King Kringle (Frostivus 2023)",
  baseModel = OldYear.ASSETS.baseModel,
  -- VERIFIED_L3: confirmed from Valve items_game.txt (Codex L3 Package 6.1 report).
  itemDefs = {
   arms = 24202,
   armor = 24229,
   back = 24230,
   head = 24231,
   shoulder = 24282,
   weapon = 24300,
   bundle = 24317,
  },
  -- Rollout from ET native AttachWearables pilot: Creature.AttachWearables in npc_units_custom.txt handles cosmetics.
  -- Rollback coupling: setting useNativeWearables = false requires removing AttachWearables KV from npc_winter_old_year too.
  useNativeWearables = true,
  attachMode = "native_attach_wearables",
  wearables = {
   OldYear.ASSETS.wearableArmor,
   OldYear.ASSETS.wearableArms,
   OldYear.ASSETS.wearableBack,
   OldYear.ASSETS.wearableHead,
   OldYear.ASSETS.wearableShoulder,
   OldYear.ASSETS.wearableSword,
  },
 },
 thronePose = {
  seatOffsetY = -18,         -- [П] seats Old Year inside throne seat facing south Vector(0, -1, 0)
  seatOffsetZ = 18,          -- [П] vertical seat elevation inside throne (L4 visual tuning)
  standOffsetY = -120,       -- [П] steps forward off throne when transitioning SEATED -> RISING
  standOffsetZ = 0,          -- [П] ground level off the throne dais
  -- VERIFIED_L3: wraith_king_arcana.vmdl confirmed sequences: wk_taunt_throne (in-game),
  -- wk_taunt_throne_loadout (loadout screen), wk_taunt_throne_effigy (statue).
  -- Use wk_taunt_throne for live in-game seated pose; ACT_DOTA_TAUNT remains fallback if sitSequence is cleared.
  sitActivity = rawget(_G, "ACT_DOTA_TAUNT") or 1536,
  sitSequence = "wk_taunt_throne",
  sitRefreshInterval = 3.0,  -- [П] keeps seated pose/sequence active while in SEATED
 },
}

OldYear.STATES = {
 SEATED = "SEATED",
 RISING = "RISING",
 EVACUATING = "EVACUATING",
 RETURNING = "RETURNING",
}

OldYear.state = {
 fsm = "SEATED",
 spawned = false,
 linked = false,
 center = nil,
 throne = nil,
 throneModelUsed = nil,
 adoptedHallThrone = false,
 unit = nil,
 wearables = {},
 ambientFx = nil,
 thronePos = nil,
 seatPos = nil,
 standPos = nil,
 stagingPos = nil,
 activePos = nil,
 patrolPoints = {},
 patrolIdx = 1,
 stateStartedAt = 0,
 riseEndsAt = 0,
 returnDeadline = 0,
 lastOrderAt = 0,
 lastSitRefreshAt = 0,
 stepOffOrdered = false,
 isSeatedPoseActive = false,
 sitGesture = nil,
 sitSequenceApplied = nil,
 riseGesture = nil,
 spawnCount = 0,
 cycleCount = 0,
 returnTimeoutFallbacks = 0,
 recoveryCount = 0,
}

local function getArenaCfg()
 local ok, mod = pcall(require, "winter.arena_cfg")
 if ok and mod and mod.active then return mod end
 return nil
end

local function makeVec(x, y, z)
 if Vector then return Vector(x or 0, y or 0, z or 0) end
 return { x = x or 0, y = y or 0, z = z or 0 }
end

local function copyPos(p)
 if not p then return makeVec(0, 0, 0) end
 return makeVec(p.x or 0, p.y or 0, p.z or 0)
end

local function groundPos(p, unit)
 if GetGroundPosition then
  local g = GetGroundPosition(p, unit)
  if g then return g end
 end
 return p
end

local function dist2D(a, b)
 if not a or not b then return math.huge end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function getTime()
 if GameRules and GameRules.GetGameTime then
  local ok, t = pcall(GameRules.GetGameTime, GameRules)
  if ok and type(t) == "number" then return t end
 end
 return 0
end

local function isValidEnt(e)
 if not e then return false end
 if e.IsNull and e:IsNull() then return false end
 return true
end

local function isValidUnit(u)
 if not isValidEnt(u) then return false end
 if u.IsAlive and not u:IsAlive() then return false end
 return true
end

local function registerSingleton()
 if GameRules then
  GameRules.WinterOldYear = OldYear
 end
end

local function ensureModifiersLinked()
 if OldYear.state.linked then return end
 if LinkLuaModifier and LUA_MODIFIER_MOTION_NONE ~= nil then
  LinkLuaModifier("modifier_wc_old_year_seated", OldYear.CFG.modPath, LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_old_year_active", OldYear.CFG.modPath, LUA_MODIFIER_MOTION_NONE)
  OldYear.state.linked = true
 end
end

local function ensureMoveCapability(u)
 if not isValidEnt(u) then return end
 if DOTA_UNIT_CAP_MOVE_GROUND ~= nil and u.SetMoveCapability then
  pcall(u.SetMoveCapability, u, DOTA_UNIT_CAP_MOVE_GROUND)
 end
 if u.SetBaseMoveSpeed then
  pcall(u.SetBaseMoveSpeed, u, OldYear.CFG.moveSpeed)
 end
end

local function applyBaseModel(u)
 if not isValidEnt(u) then return end
 local model = OldYear.ASSETS.baseModel
 if u.SetOriginalModel then pcall(u.SetOriginalModel, u, model) end
 if u.SetModel then pcall(u.SetModel, u, model) end
end

local function detachWearables()
 local st = OldYear.state
 if st.wearables then
  for i = 1, #st.wearables do
   local ent = st.wearables[i]
   if isValidEnt(ent) and UTIL_Remove then
    pcall(UTIL_Remove, ent)
   end
  end
 end
 st.wearables = {}
end

local function attachWearables(u)
 detachWearables()
 local cos = OldYear.CFG.cosmetics or {}
 local useNative = cos.useNativeWearables
 if useNative == nil then useNative = (cos.attachMode == "native_attach_wearables") end
 if useNative then return 0 end
 if not isValidEnt(u) or not SpawnEntityFromTableSynchronous then return 0 end
 local origin = u.GetAbsOrigin and u:GetAbsOrigin() or makeVec(0, 0, 0)
 local list = (OldYear.CFG.cosmetics and OldYear.CFG.cosmetics.wearables) or {}
 local attached = {}
 for i = 1, #list do
  local modelPath = list[i]
  local propEnt = SpawnEntityFromTableSynchronous("prop_dynamic", {
   model = modelPath,
   origin = copyPos(origin),
   solid = 0,
  })
  if isValidEnt(propEnt) then
   if propEnt.FollowEntity then
    propEnt:FollowEntity(u, true)
   end
   attached[#attached + 1] = propEnt
  end
 end
 OldYear.state.wearables = attached
 return #attached
end

local function destroyAmbientFx()
 local st = OldYear.state
 local id = st.ambientFx
 if id == nil then return end
 st.ambientFx = nil
 if ParticleManager then
  if ParticleManager.DestroyParticle then
   pcall(ParticleManager.DestroyParticle, ParticleManager, id, true)
  end
  if ParticleManager.ReleaseParticleIndex then
   pcall(ParticleManager.ReleaseParticleIndex, ParticleManager, id)
  end
 end
end

local function attachAmbientFx(u)
 destroyAmbientFx()
 if not isValidEnt(u) or not ParticleManager or not ParticleManager.CreateParticle then return nil end
 local attachPoint = OldYear.ASSETS.ambientAttachPoint or "attach_weapon"
 local pattach = rawget(_G, "PATTACH_POINT_FOLLOW")
  or rawget(_G, "PATTACH_ABSORIGIN_FOLLOW")
  or rawget(_G, "PATTACH_WORLDORIGIN")
  or 1
 local id = ParticleManager:CreateParticle(OldYear.ASSETS.ambientFx, pattach, u)
 if id ~= nil then
  if ParticleManager.SetParticleControlEnt then
   local origin = u.GetAbsOrigin and u:GetAbsOrigin() or makeVec(0, 0, 0)
   pcall(ParticleManager.SetParticleControlEnt, ParticleManager, id, 0, u, pattach, attachPoint, origin, true)
  end
  OldYear.state.ambientFx = id
 end
 return id
end

local function resolveSitActivity()
 local tp = OldYear.CFG.thronePose
 if tp and tp.sitActivity ~= nil then return tp.sitActivity end
 return rawget(_G, "ACT_DOTA_TAUNT") or 1536
end

local function clearSeatedPose(u)
 local st = OldYear.state
 if isValidEnt(u) then
  if st.sitGesture ~= nil then
   if u.RemoveGesture then
    pcall(u.RemoveGesture, u, st.sitGesture)
   elseif u.FadeGesture then
    pcall(u.FadeGesture, u, st.sitGesture)
   end
  end
  if st.sitSequenceApplied ~= nil and u.ResetSequence then
   pcall(u.ResetSequence, u)
  end
 end
 st.sitGesture = nil
 st.sitSequenceApplied = nil
 st.isSeatedPoseActive = false
 st.lastSitRefreshAt = 0
end

local function applySeatedPose(u, now)
 if not isValidUnit(u) then return end
 local tp = OldYear.CFG.thronePose or {}
 local st = OldYear.state
 -- Remove any previous sit gesture before re-applying so periodic refresh never stacks gestures.
 if st.sitGesture ~= nil then
  if u.RemoveGesture then
   pcall(u.RemoveGesture, u, st.sitGesture)
  elseif u.FadeGesture then
   pcall(u.FadeGesture, u, st.sitGesture)
  end
  st.sitGesture = nil
 end
 if type(tp.sitSequence) == "string" and tp.sitSequence ~= "" then
  if u.SetSequence then
   pcall(u.SetSequence, u, tp.sitSequence)
  end
  st.sitSequenceApplied = tp.sitSequence
 else
  if st.sitSequenceApplied ~= nil and u.ResetSequence then
   pcall(u.ResetSequence, u)
  end
  st.sitSequenceApplied = nil
  local act = resolveSitActivity()
  if act ~= nil and u.StartGesture then
   pcall(u.StartGesture, u, act)
   st.sitGesture = act
  end
 end
 st.isSeatedPoseActive = true
 st.lastSitRefreshAt = now or getTime()
end

local function applySeatedModifiers(u)
 if not isValidUnit(u) then return end
 if u.RemoveModifierByName then u:RemoveModifierByName("modifier_wc_old_year_active") end
 if u.AddNewModifier then
  local hasSeated = u.HasModifier and u:HasModifier("modifier_wc_old_year_seated")
  if not hasSeated then
   u:AddNewModifier(u, nil, "modifier_wc_old_year_seated", {})
  end
 end
end

local function applyActiveModifiers(u)
 if not isValidUnit(u) then return end
 if u.RemoveModifierByName then u:RemoveModifierByName("modifier_wc_old_year_seated") end
 if u.AddNewModifier then
  local hasActive = u.HasModifier and u:HasModifier("modifier_wc_old_year_active")
  if not hasActive then
   u:AddNewModifier(u, nil, "modifier_wc_old_year_active", {})
  end
 end
end

local function pickRiseGesture()
 -- UNVERIFIED_L3: confirm best rising animation on wraith_king_arcana.vmdl via resourceinfo.exe / L4 playtest.
 return rawget(_G, "ACT_DOTA_CAST_ABILITY_1")
  or rawget(_G, "ACT_DOTA_SPAWN")
  or rawget(_G, "ACT_DOTA_VICTORY")
end

local function fadeRiseGesture(u)
 if u and isValidEnt(u) and OldYear.state.riseGesture ~= nil and u.FadeGesture then
  pcall(u.FadeGesture, u, OldYear.state.riseGesture)
 end
 OldYear.state.riseGesture = nil
end

local function safeMoveTo(u, pos)
 if not isValidUnit(u) or not pos then return false end
 if u.MoveToPosition then
  u:MoveToPosition(copyPos(pos))
  return true
 end
 return false
end

local function seatUnitCleanly(u, now)
 if not isValidUnit(u) then return end
 local st = OldYear.state
 fadeRiseGesture(u)
 if u.Stop then u:Stop() end
 applySeatedModifiers(u)
 -- Mount Old Year inside the throne seat (seatOffsetY/seatOffsetZ relative to thronePos).
 if st.seatPos and u.SetAbsOrigin then
  u:SetAbsOrigin(copyPos(st.seatPos))
 end
 if u.SetForwardVector then u:SetForwardVector(makeVec(0, -1, 0)) end
 applySeatedPose(u, now)
 st.fsm = OldYear.STATES.SEATED
 st.stateStartedAt = now
 st.stepOffOrdered = false
 st.lastOrderAt = now
end

function OldYear.resolveLayout(center)
 local arenaCfg = getArenaCfg()
 local prof = arenaCfg and arenaCfg.active and arenaCfg.active() or nil
 local north = (prof and prof.rooms and prof.rooms.north) or { x = 0, y = 4720, z = 36, throneY = 5160, killRadius = 330 }
 local tp = OldYear.CFG.thronePose or {}
 local cx = center and center.x or 0
 local cy = center and center.y or 0
 local nx = cx + (north.x or 0)
 -- North dais top sits at absolute world z = +36 (matches hall.lua & evacuation.lua); NEVER add court center.z (-128)!
 local nz = north.z or 36
 local throneY = cy + (north.throneY or 5160)
 local activeY = cy + (north.y or 4720)
 local stagingY = math.max(activeY, throneY - (OldYear.CFG.stagingOffsetY or 200))
 local pw = OldYear.CFG.patrolHalfWidth or 160
 return {
  profileId = prof and prof.id or "current_6000",
  thronePos = makeVec(nx, throneY, nz),
  seatPos = makeVec(nx, throneY + (tp.seatOffsetY or -18), nz + (tp.seatOffsetZ or 18)),
  standPos = makeVec(nx, throneY + (tp.standOffsetY or -120), nz + (tp.standOffsetZ or 0)),
  stagingPos = makeVec(nx, stagingY, nz),
  activePos = makeVec(nx, activeY, nz),
  killRadius = north.killRadius or 330,
  patrolPoints = {
   makeVec(nx - pw, activeY, nz),
   makeVec(nx + pw, activeY, nz),
  },
 }
end

function OldYear.precache(ctx)
 if PrecacheModel then
  PrecacheModel(OldYear.ASSETS.baseModel, ctx)
  PrecacheModel(OldYear.ASSETS.thronePrimary, ctx)
  PrecacheModel(OldYear.ASSETS.throneFallback, ctx)
  PrecacheModel(OldYear.ASSETS.wearableArmor, ctx)
  PrecacheModel(OldYear.ASSETS.wearableArms, ctx)
  PrecacheModel(OldYear.ASSETS.wearableBack, ctx)
  PrecacheModel(OldYear.ASSETS.wearableHead, ctx)
  PrecacheModel(OldYear.ASSETS.wearableShoulder, ctx)
  PrecacheModel(OldYear.ASSETS.wearableSword, ctx)
 end
 if PrecacheUnitByNameSync then
  PrecacheUnitByNameSync(OldYear.CFG.unitName, ctx)
 end
 if PrecacheResource then
  PrecacheResource("particle", OldYear.ASSETS.ambientFx, ctx)
  PrecacheResource("soundfile", OldYear.ASSETS.soundFile, ctx)
 end
end

function OldYear.init()
 registerSingleton()
 ensureModifiersLinked()
 return OldYear
end

local function spawnThroneAt(pos)
 if not SpawnEntityFromTableSynchronous then return nil, nil end
 local primary = SpawnEntityFromTableSynchronous("prop_dynamic", {
  model = OldYear.ASSETS.thronePrimary,
  origin = pos,
  angles = makeVec(0, OldYear.CFG.throneYaw or 0, 0),
  solid = 0,
  modelscale = OldYear.CFG.throneScalePrimary or 1.0,
 })
 if primary then return primary, OldYear.ASSETS.thronePrimary end
 local fallback = SpawnEntityFromTableSynchronous("prop_dynamic", {
  model = OldYear.ASSETS.throneFallback,
  origin = pos,
  angles = makeVec(0, OldYear.CFG.throneYaw or 0, 0),
  solid = 0,
  modelscale = OldYear.CFG.throneScaleFallback or 0.4,
 })
 if fallback then return fallback, OldYear.ASSETS.throneFallback end
 return nil, nil
end

local function updateLayoutPositions(center)
 local c = center or OldYear.state.center or { x = 0, y = 0, z = 0 }
 OldYear.state.center = { x = c.x or 0, y = c.y or 0, z = c.z or 0 }
 local layout = OldYear.resolveLayout(OldYear.state.center)
 OldYear.state.thronePos = layout.thronePos
 OldYear.state.seatPos = layout.seatPos
 OldYear.state.standPos = layout.standPos
 OldYear.state.stagingPos = layout.stagingPos
 OldYear.state.activePos = layout.activePos
 OldYear.state.patrolPoints = layout.patrolPoints
 return layout
end

function OldYear.ensureSpawned(center)
 registerSingleton()
 ensureModifiersLinked()
 local layout = updateLayoutPositions(center)
 local st = OldYear.state
 local now = getTime()

 -- 1. Strictly singleton throne prop (adopt hall.throne if hall.lua already spawned one).
 if not isValidEnt(st.throne) then
  local hall = package and package.loaded and package.loaded["winter.hall"]
  if hall and isValidEnt(hall.throne) then
   st.throne = hall.throne
   st.adoptedHallThrone = true
   st.throneModelUsed = hall.throneModelUsed or OldYear.ASSETS.thronePrimary
  else
   local propEnt, modelUsed = spawnThroneAt(layout.thronePos)
   st.throne = propEnt
   st.adoptedHallThrone = false
   st.throneModelUsed = modelUsed
  end
 elseif center and st.throne.SetAbsOrigin and dist2D(st.throne:GetAbsOrigin(), layout.thronePos) > 1 then
  st.throne:SetAbsOrigin(copyPos(layout.thronePos))
 end

 -- 2. Strictly singleton npc_winter_old_year unit (Wraith King Arcana + King Kringle wearables + ambient FX).
 local spawnedNewUnit = false
 if not isValidUnit(st.unit) then
  detachWearables()
  destroyAmbientFx()
  clearSeatedPose(st.unit)
  if st.unit and isValidEnt(st.unit) and UTIL_Remove then
   pcall(UTIL_Remove, st.unit)
  end
  st.unit = nil
  if CreateUnitByName then
   local team = (DOTA_TEAM_BADGUYS ~= nil) and DOTA_TEAM_BADGUYS or 3
   local spawnPos = groundPos(layout.seatPos, nil)
   local u = CreateUnitByName(OldYear.CFG.unitName, spawnPos, true, nil, nil, team)
   if isValidEnt(u) then
    u.wcOldYear = true
    applyBaseModel(u)
    ensureMoveCapability(u)
    st.unit = u
    attachWearables(u)
    attachAmbientFx(u)
    st.spawnCount = (st.spawnCount or 0) + 1
    spawnedNewUnit = true
   end
  end
 elseif center and st.fsm == OldYear.STATES.SEATED and st.unit.SetAbsOrigin and dist2D(st.unit:GetAbsOrigin(), layout.seatPos) > 1 then
  st.unit:SetAbsOrigin(copyPos(layout.seatPos))
 end

 st.spawned = true
 if spawnedNewUnit then
  seatUnitCleanly(st.unit, now)
 end
 return st.unit, st.throne
end

function OldYear.onEvacuationStart(opts)
 opts = opts or {}
 local now = opts.now or getTime()
 local unit = OldYear.ensureSpawned(opts.center)
 local st = OldYear.state
 if opts.activePos then
  st.activePos = copyPos(opts.activePos)
 end
 if not isValidUnit(unit) then return st.fsm end
 if st.fsm == OldYear.STATES.RISING or st.fsm == OldYear.STATES.EVACUATING then
  return st.fsm
 end

 local wasReturning = (st.fsm == OldYear.STATES.RETURNING)
 clearSeatedPose(unit)
 ensureMoveCapability(unit)
 applyActiveModifiers(unit)
 if not wasReturning and st.standPos and unit.SetAbsOrigin then
  unit:SetAbsOrigin(copyPos(st.standPos))
 end
 if unit.SetForwardVector then unit:SetForwardVector(makeVec(0, -1, 0)) end

 local gesture = pickRiseGesture()
 if gesture ~= nil and unit.StartGesture then
  fadeRiseGesture(unit)
  pcall(unit.StartGesture, unit, gesture)
  st.riseGesture = gesture
 end
 if unit.EmitSound then
  pcall(unit.EmitSound, unit, OldYear.ASSETS.soundRise)
 end

 st.fsm = OldYear.STATES.RISING
 st.stateStartedAt = now
 st.riseEndsAt = now + (OldYear.CFG.standUpDuration or 0.8)
 st.stepOffOrdered = false
 st.patrolIdx = 1
 st.lastOrderAt = now
 if wasReturning then
  -- Already off the throne: step directly toward activePos once rising transition completes.
  safeMoveTo(unit, st.activePos)
  st.stepOffOrdered = true
 end
 return st.fsm
end

function OldYear.onEvacuationEnd(opts)
 opts = opts or {}
 local now = opts.now or getTime()
 local st = OldYear.state
 if opts.center then
  updateLayoutPositions(opts.center)
 end
 if not isValidUnit(st.unit) then
  if st.spawned then
   OldYear.ensureSpawned(opts.center)
  else
   st.fsm = OldYear.STATES.SEATED
  end
  return st.fsm
 end
 if st.fsm == OldYear.STATES.SEATED or st.fsm == OldYear.STATES.RETURNING then
  return st.fsm
 end

 clearSeatedPose(st.unit)
 fadeRiseGesture(st.unit)
 ensureMoveCapability(st.unit)
 applyActiveModifiers(st.unit)
 st.fsm = OldYear.STATES.RETURNING
 st.stateStartedAt = now
 st.returnDeadline = now + (OldYear.CFG.returnTimeout or 12.0)
 st.stepOffOrdered = false
 safeMoveTo(st.unit, st.standPos or st.thronePos)
 st.lastOrderAt = now
 return st.fsm
end

function OldYear.tick(now)
 now = now or getTime()
 local st = OldYear.state
 if not st.spawned then return st.fsm end

 -- Recover gracefully if the Old Year entity was externally removed or killed.
 if not isValidUnit(st.unit) then
  local prevFsm = st.fsm
  st.recoveryCount = (st.recoveryCount or 0) + 1
  print("[WC] OldYear recovered after removal (prev=" .. tostring(prevFsm) .. ")")
  local u = OldYear.ensureSpawned(st.center)
  if not isValidUnit(u) then return st.fsm end
  if prevFsm == OldYear.STATES.EVACUATING then
   clearSeatedPose(u)
   applyActiveModifiers(u)
   if st.standPos and u.SetAbsOrigin then u:SetAbsOrigin(copyPos(st.standPos)) end
   st.fsm = OldYear.STATES.EVACUATING
   st.lastOrderAt = now
   safeMoveTo(u, st.activePos)
  elseif prevFsm == OldYear.STATES.RETURNING then
   clearSeatedPose(u)
   applyActiveModifiers(u)
   if st.standPos and u.SetAbsOrigin then u:SetAbsOrigin(copyPos(st.standPos)) end
   st.fsm = OldYear.STATES.RETURNING
   st.returnDeadline = now + (OldYear.CFG.returnTimeout or 12.0)
   st.lastOrderAt = now
   safeMoveTo(u, st.standPos or st.thronePos)
  elseif prevFsm == OldYear.STATES.RISING then
   clearSeatedPose(u)
   applyActiveModifiers(u)
   if st.standPos and u.SetAbsOrigin then u:SetAbsOrigin(copyPos(st.standPos)) end
   st.fsm = OldYear.STATES.RISING
   st.riseEndsAt = now + (OldYear.CFG.standUpDuration or 0.8)
   st.stepOffOrdered = false
   st.lastOrderAt = now
  end
  return st.fsm
 end

 local u = st.unit
 if st.fsm == OldYear.STATES.SEATED then
  local tp = OldYear.CFG.thronePose or {}
  local refresh = tp.sitRefreshInterval or 3.0
  if not st.isSeatedPoseActive or now >= (st.lastSitRefreshAt or 0) + refresh then
   applySeatedPose(u, now)
  end
  return st.fsm
 end

 if st.fsm == OldYear.STATES.RISING then
  if not st.stepOffOrdered and now >= (st.stateStartedAt or 0) + (OldYear.CFG.stepOffDelay or 0.25) then
   safeMoveTo(u, st.stagingPos)
   st.stepOffOrdered = true
   st.lastOrderAt = now
  end
  if now >= (st.riseEndsAt or 0) then
   fadeRiseGesture(u)
   st.fsm = OldYear.STATES.EVACUATING
   st.stateStartedAt = now
   st.patrolIdx = 1
   safeMoveTo(u, st.activePos)
   st.lastOrderAt = now
  end
  return st.fsm
 end

 if st.fsm == OldYear.STATES.EVACUATING then
  local pts = st.patrolPoints
  local target = (pts and pts[st.patrolIdx]) or st.activePos
  local uPos = u.GetAbsOrigin and u:GetAbsOrigin() or target
  local d = dist2D(uPos, target)
  local elapsed = now - (st.lastOrderAt or now)
  if d <= (OldYear.CFG.arrivalRadius or 48) or elapsed >= (OldYear.CFG.patrolInterval or 2.5) then
   if pts and #pts > 0 then
    st.patrolIdx = (st.patrolIdx % #pts) + 1
    target = pts[st.patrolIdx]
   end
   safeMoveTo(u, target)
   st.lastOrderAt = now
  end
  return st.fsm
 end

 if st.fsm == OldYear.STATES.RETURNING then
  local approachPos = st.standPos or st.thronePos
  local uPos = u.GetAbsOrigin and u:GetAbsOrigin() or approachPos
  local d = dist2D(uPos, approachPos)
  if d <= (OldYear.CFG.arrivalRadius or 48) then
   seatUnitCleanly(u, now)
   st.cycleCount = (st.cycleCount or 0) + 1
   return st.fsm
  end
  if now >= (st.returnDeadline or (now + 1)) then
   -- Last-resort anti-deadlock fallback if path back to throne is permanently obstructed.
   st.returnTimeoutFallbacks = (st.returnTimeoutFallbacks or 0) + 1
   print("[WC] OldYear return timeout fallback -> SEATED")
   local dest = groundPos(approachPos, u)
   if FindClearSpaceForUnit then
    FindClearSpaceForUnit(u, dest, true)
   elseif u.SetAbsOrigin then
    u:SetAbsOrigin(dest)
   end
   seatUnitCleanly(u, now)
   st.cycleCount = (st.cycleCount or 0) + 1
   return st.fsm
  end
  if now - (st.lastOrderAt or now) >= (OldYear.CFG.repathInterval or 1.0) then
   safeMoveTo(u, approachPos)
   st.lastOrderAt = now
  end
  return st.fsm
 end

 return st.fsm
end

function OldYear.getUnit()
 if isValidUnit(OldYear.state.unit) then return OldYear.state.unit end
 return nil
end

function OldYear.getThrone()
 if isValidEnt(OldYear.state.throne) then return OldYear.state.throne end
 return nil
end

function OldYear.getWearables()
 return OldYear.state.wearables or {}
end

function OldYear.isSeatedPoseActive()
 return OldYear.state.isSeatedPoseActive == true
end

function OldYear.getState()
 return OldYear.state.fsm
end

function OldYear.getKillRadius()
 local arenaCfg = getArenaCfg()
 local prof = arenaCfg and arenaCfg.active and arenaCfg.active() or nil
 local north = prof and prof.rooms and prof.rooms.north
 return (north and north.killRadius) or 330
end

function OldYear.getDiagnostics()
 local st = OldYear.state
 return {
  fsm = st.fsm,
  spawned = st.spawned,
  hasUnit = isValidUnit(st.unit),
  hasThrone = isValidEnt(st.throne),
  adoptedHallThrone = st.adoptedHallThrone,
  throneModelUsed = st.throneModelUsed,
  baseModel = OldYear.ASSETS.baseModel,
  wearableCount = st.wearables and #st.wearables or 0,
  useNativeWearables = (OldYear.CFG.cosmetics and OldYear.CFG.cosmetics.useNativeWearables == true) or false,
  attachMode = OldYear.CFG.cosmetics and OldYear.CFG.cosmetics.attachMode or nil,
  hasAmbientFx = st.ambientFx ~= nil,
  isSeatedPoseActive = st.isSeatedPoseActive == true,
  sitGesture = st.sitGesture,
  sitSequenceApplied = st.sitSequenceApplied,
  spawnCount = st.spawnCount or 0,
  cycleCount = st.cycleCount or 0,
  returnTimeoutFallbacks = st.returnTimeoutFallbacks or 0,
  recoveryCount = st.recoveryCount or 0,
  thronePos = st.thronePos and { x = st.thronePos.x, y = st.thronePos.y, z = st.thronePos.z } or nil,
  seatPos = st.seatPos and { x = st.seatPos.x, y = st.seatPos.y, z = st.seatPos.z } or nil,
  standPos = st.standPos and { x = st.standPos.x, y = st.standPos.y, z = st.standPos.z } or nil,
  activePos = st.activePos and { x = st.activePos.x, y = st.activePos.y, z = st.activePos.z } or nil,
 }
end

function OldYear.cleanup()
 local st = OldYear.state
 detachWearables()
 destroyAmbientFx()
 clearSeatedPose(st.unit)
 if isValidEnt(st.unit) then
  fadeRiseGesture(st.unit)
  if st.unit.RemoveModifierByName then
   pcall(st.unit.RemoveModifierByName, st.unit, "modifier_wc_old_year_seated")
   pcall(st.unit.RemoveModifierByName, st.unit, "modifier_wc_old_year_active")
  end
  if UTIL_Remove then pcall(UTIL_Remove, st.unit) end
 else
  st.riseGesture = nil
 end
 if isValidEnt(st.throne) and UTIL_Remove then
  pcall(UTIL_Remove, st.throne)
 end
 if st.adoptedHallThrone then
  local hall = package and package.loaded and package.loaded["winter.hall"]
  if hall and hall.throne == st.throne then
   hall.throne = nil
   hall.throneModelUsed = nil
  end
 end
 st.fsm = OldYear.STATES.SEATED
 st.spawned = false
 st.center = nil
 st.throne = nil
 st.throneModelUsed = nil
 st.adoptedHallThrone = false
 st.unit = nil
 st.thronePos = nil
 st.seatPos = nil
 st.standPos = nil
 st.stagingPos = nil
 st.activePos = nil
 st.patrolPoints = {}
 st.patrolIdx = 1
 st.stateStartedAt = 0
 st.riseEndsAt = 0
 st.returnDeadline = 0
 st.lastOrderAt = 0
 st.lastSitRefreshAt = 0
 st.stepOffOrdered = false
 st.isSeatedPoseActive = false
 st.sitGesture = nil
 st.sitSequenceApplied = nil
 st.riseGesture = nil
 return true
end

function OldYear.reset()
 OldYear.cleanup()
 local st = OldYear.state
 st.spawnCount = 0
 st.cycleCount = 0
 st.returnTimeoutFallbacks = 0
 st.recoveryCount = 0
 if GameRules and GameRules.WinterOldYear == OldYear then
  GameRules.WinterOldYear = nil
 end
 return true
end

if IsServer and IsServer() then
 registerSingleton()
end

return OldYear
