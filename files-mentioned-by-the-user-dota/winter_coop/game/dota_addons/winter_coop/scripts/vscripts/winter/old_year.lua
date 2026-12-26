-- Singleton Old Year on the North Throne (Owner Package 5 §22).
-- 5-step FSM: SEATED -> STANDING_UP -> ACTIVE_EVAC -> RETURNING -> SEATED.
-- Client-VM safe: no top-level require() and no server-only calls executed at module load.
-- Strictly zero camera takeover (SetCameraTarget NEVER called), zero player input lock, zero cutscenes.
--
-- KV NOTE (Coordinator follow-up): npc_winter_old_year in npc_units_custom.txt currently declares
-- MovementCapabilities=DOTA_UNIT_CAP_MOVE_NONE and MovementSpeed=0. Until KV is updated to
-- DOTA_UNIT_CAP_MOVE_GROUND + speed > 0, ensureMoveCapability() applies safe runtime fallbacks when present.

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

OldYear.CFG = {
 unitName = "npc_winter_old_year",
 moveSpeed = 320,            -- [П] ground walk speed during evacuation/return (coordinate with KV update)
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
}

OldYear.ASSETS = {
 thronePrimary = "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl",
 throneFallback = "models/events/crownfall/survivors/imperia_throne/imperia_throne.vmdl",
 soundFile = "soundevents/game_sounds_heroes/game_sounds_skeletonking.vsndevts",
 soundRise = "Hero_WraithKing.Reincarnate", -- UNVERIFIED_VPK: confirm volume/timing fits rising cue in L4
}

OldYear.STATES = {
 SEATED = "SEATED",
 STANDING_UP = "STANDING_UP",
 ACTIVE_EVAC = "ACTIVE_EVAC",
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
 thronePos = nil,
 stagingPos = nil,
 activePos = nil,
 patrolPoints = {},
 patrolIdx = 1,
 stateStartedAt = 0,
 riseEndsAt = 0,
 returnDeadline = 0,
 lastOrderAt = 0,
 stepOffOrdered = false,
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
 -- UNVERIFIED_VPK: confirm best rising animation on wraith_king.vmdl during L4 playtest.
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
 fadeRiseGesture(u)
 if u.Stop then u:Stop() end
 applySeatedModifiers(u)
 if u.SetForwardVector then u:SetForwardVector(makeVec(0, -1, 0)) end
 OldYear.state.fsm = OldYear.STATES.SEATED
 OldYear.state.stateStartedAt = now
 OldYear.state.stepOffOrdered = false
 OldYear.state.lastOrderAt = now
end

function OldYear.resolveLayout(center)
 local arenaCfg = getArenaCfg()
 local prof = arenaCfg and arenaCfg.active and arenaCfg.active() or nil
 local north = (prof and prof.rooms and prof.rooms.north) or { x = 0, y = 4720, z = 36, throneY = 5160, killRadius = 330 }
 local cx = center and center.x or 0
 local cy = center and center.y or 0
 local cz = center and center.z or 0
 local nx = cx + (north.x or 0)
 local nz = cz + (north.z or 36)
 local throneY = cy + (north.throneY or 5160)
 local activeY = cy + (north.y or 4720)
 local stagingY = math.max(activeY, throneY - (OldYear.CFG.stagingOffsetY or 200))
 local pw = OldYear.CFG.patrolHalfWidth or 160
 return {
  profileId = prof and prof.id or "current_6000",
  thronePos = makeVec(nx, throneY, nz),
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
  PrecacheModel(OldYear.ASSETS.thronePrimary, ctx)
  PrecacheModel(OldYear.ASSETS.throneFallback, ctx)
 end
 if PrecacheUnitByNameSync then
  PrecacheUnitByNameSync(OldYear.CFG.unitName, ctx)
 end
 if PrecacheResource then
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

 -- 2. Strictly singleton npc_winter_old_year unit seated at the north throne facing south.
 local spawnedNewUnit = false
 if not isValidUnit(st.unit) then
  if st.unit and isValidEnt(st.unit) and UTIL_Remove then
   pcall(UTIL_Remove, st.unit)
  end
  st.unit = nil
  if CreateUnitByName then
   local team = (DOTA_TEAM_BADGUYS ~= nil) and DOTA_TEAM_BADGUYS or 3
   local spawnPos = groundPos(layout.thronePos, nil)
   local u = CreateUnitByName(OldYear.CFG.unitName, spawnPos, true, nil, nil, team)
   if isValidEnt(u) then
    u.wcOldYear = true
    ensureMoveCapability(u)
    st.unit = u
    st.spawnCount = (st.spawnCount or 0) + 1
    spawnedNewUnit = true
   end
  end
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
 if st.fsm == OldYear.STATES.STANDING_UP or st.fsm == OldYear.STATES.ACTIVE_EVAC then
  return st.fsm
 end

 ensureMoveCapability(unit)
 applyActiveModifiers(unit)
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

 local wasReturning = (st.fsm == OldYear.STATES.RETURNING)
 st.fsm = OldYear.STATES.STANDING_UP
 st.stateStartedAt = now
 st.riseEndsAt = now + (OldYear.CFG.standUpDuration or 0.8)
 st.stepOffOrdered = false
 st.patrolIdx = 1
 st.lastOrderAt = now
 if wasReturning then
  -- Already off the throne: step directly toward activePos once standing transition completes.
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

 fadeRiseGesture(st.unit)
 ensureMoveCapability(st.unit)
 applyActiveModifiers(st.unit)
 st.fsm = OldYear.STATES.RETURNING
 st.stateStartedAt = now
 st.returnDeadline = now + (OldYear.CFG.returnTimeout or 12.0)
 st.stepOffOrdered = false
 safeMoveTo(st.unit, st.thronePos)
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
  if prevFsm == OldYear.STATES.ACTIVE_EVAC then
   applyActiveModifiers(u)
   st.fsm = OldYear.STATES.ACTIVE_EVAC
   st.lastOrderAt = now
   safeMoveTo(u, st.activePos)
  elseif prevFsm == OldYear.STATES.RETURNING then
   applyActiveModifiers(u)
   st.fsm = OldYear.STATES.RETURNING
   st.returnDeadline = now + (OldYear.CFG.returnTimeout or 12.0)
   st.lastOrderAt = now
   safeMoveTo(u, st.thronePos)
  elseif prevFsm == OldYear.STATES.STANDING_UP then
   applyActiveModifiers(u)
   st.fsm = OldYear.STATES.STANDING_UP
   st.riseEndsAt = now + (OldYear.CFG.standUpDuration or 0.8)
   st.stepOffOrdered = false
   st.lastOrderAt = now
  end
  return st.fsm
 end

 local u = st.unit
 if st.fsm == OldYear.STATES.SEATED then
  return st.fsm
 end

 if st.fsm == OldYear.STATES.STANDING_UP then
  if not st.stepOffOrdered and now >= (st.stateStartedAt or 0) + (OldYear.CFG.stepOffDelay or 0.25) then
   safeMoveTo(u, st.stagingPos)
   st.stepOffOrdered = true
   st.lastOrderAt = now
  end
  if now >= (st.riseEndsAt or 0) then
   fadeRiseGesture(u)
   st.fsm = OldYear.STATES.ACTIVE_EVAC
   st.stateStartedAt = now
   st.patrolIdx = 1
   safeMoveTo(u, st.activePos)
   st.lastOrderAt = now
  end
  return st.fsm
 end

 if st.fsm == OldYear.STATES.ACTIVE_EVAC then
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
  local uPos = u.GetAbsOrigin and u:GetAbsOrigin() or st.thronePos
  local d = dist2D(uPos, st.thronePos)
  if d <= (OldYear.CFG.arrivalRadius or 48) then
   seatUnitCleanly(u, now)
   st.cycleCount = (st.cycleCount or 0) + 1
   return st.fsm
  end
  if now >= (st.returnDeadline or (now + 1)) then
   -- Last-resort anti-deadlock fallback if path back to throne is permanently obstructed.
   st.returnTimeoutFallbacks = (st.returnTimeoutFallbacks or 0) + 1
   print("[WC] OldYear return timeout fallback -> SEATED")
   local dest = groundPos(st.thronePos, u)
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
   safeMoveTo(u, st.thronePos)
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
  spawnCount = st.spawnCount or 0,
  cycleCount = st.cycleCount or 0,
  returnTimeoutFallbacks = st.returnTimeoutFallbacks or 0,
  recoveryCount = st.recoveryCount or 0,
  thronePos = st.thronePos and { x = st.thronePos.x, y = st.thronePos.y, z = st.thronePos.z } or nil,
  activePos = st.activePos and { x = st.activePos.x, y = st.activePos.y, z = st.activePos.z } or nil,
 }
end

function OldYear.reset()
 local st = OldYear.state
 if isValidEnt(st.unit) then
  fadeRiseGesture(st.unit)
  if st.unit.RemoveModifierByName then
   st.unit:RemoveModifierByName("modifier_wc_old_year_seated")
   st.unit:RemoveModifierByName("modifier_wc_old_year_active")
  end
  if UTIL_Remove then pcall(UTIL_Remove, st.unit) end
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
 st.stagingPos = nil
 st.activePos = nil
 st.patrolPoints = {}
 st.patrolIdx = 1
 st.stateStartedAt = 0
 st.riseEndsAt = 0
 st.returnDeadline = 0
 st.lastOrderAt = 0
 st.stepOffOrdered = false
 st.riseGesture = nil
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
