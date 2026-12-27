-- Package 5 §21 Evacuation System: 3 Equidistant Safe Rooms (Left, Right, Bottom),
-- Old Year (Winter Wraith King) at top gate, and 16 Tactical Unkillable Greevils.
-- Arena geometry parameterized via winter.arena_cfg; dragging & latch follow use
-- native LUA_MODIFIER_MOTION_HORIZONTAL controllers in Client-VM safe wc_evacuation.lua.
local ArenaCfg = require("winter.arena_cfg")
local GreevilAI = require("winter.ai.greevil_ai")
local Trace = require("winter.trace")

local Evac = {}

local function buildSafeRoomSpecs(prof)
 local r = prof and prof.rooms or {}
 local left = r.left or { x = -4550, y = 0, z = 0, radius = 540 }
 local right = r.right or { x = 4550, y = 0, z = 0, radius = 540 }
 local bottom = r.bottom or { x = 0, y = -4550, z = 0, radius = 540 }
 return {
  left = { id = "left", label = "Левая безопасная комната", x = left.x, y = left.y, z = left.z or 0, radius = left.radius },
  right = { id = "right", label = "Правая безопасная комната", x = right.x, y = right.y, z = right.z or 0, radius = right.radius },
  bottom = { id = "bottom", label = "Нижняя безопасная комната", x = bottom.x, y = bottom.y, z = bottom.z or 0, radius = bottom.radius },
 }
end

local function buildArenaGeometry()
 local prof = ArenaCfg.active()
 local r = prof and prof.rooms or {}
 local north = r.north or { x = 0, y = 4720, z = 36, killRadius = 330 }
 local c = prof and prof.combat or {}
 local radii = c.greevilRadii or { 1550, 2100 }
 return {
  profileId = prof and prof.id or "current_6000",
  scaleFactor = prof and prof.scaleFactor or 1.0,
  safeRooms = buildSafeRoomSpecs(prof),
  oldYearPos = { x = north.x or 0, y = north.y or 4720, z = north.z or 36 },
  oldYearKillRadius = north.killRadius or 330,
  greevilRadii = { radii[1] or 1550, radii[2] or 2100 },
 }
end

local _initialGeom = buildArenaGeometry()

Evac.CFG = {
 safeRooms = _initialGeom.safeRooms,
 oldYearPos = _initialGeom.oldYearPos,
 oldYearKillRadius = _initialGeom.oldYearKillRadius,
 greevilRadii = _initialGeom.greevilRadii,
 oldYearUnitName = "npc_winter_old_year",
 greevilUnitName = "npc_winter_greevil",
 greevilCount = 16, -- 4 visual colors x 4
 greevilColors = {
  { name = "red", rgb = { 235, 75, 75 } },
  { name = "blue", rgb = { 75, 145, 245 } },
  { name = "green", rgb = { 80, 220, 115 } },
  { name = "gold", rgb = { 245, 200, 65 } },
 },
 maxLatchedPerHero = 4,
 freeSpeed = 440, -- Package 5 §21: free-roaming Greevil speed = 440 u/s
 dragSpeed = 440, -- Package 5 §21: constant drag speed = 440 u/s for 1..4 Greevils (0 scaling)
 maxDragSpeed = 440, -- Package 5 §21: kept equal to dragSpeed for backwards compatibility
 hitsToDetach = 1, -- Package 5 §21: strictly 1 valid auto-attack detaches
 detachHits = 1, -- Package 5 §21: alias for external callers
 detachStunDuration = 1.0, -- Package 5 §21: 1.0s stun on detach
 detachStun = 1.0, -- Package 5 §21: alias for external callers
 aiTickInterval = 0.15,
 dragTickInterval = 0.05,
}

-- Lifecycle hooks for winter/old_year.lua (registered via Evac.setHooks).
Evac.hooks = {
 onEvacStart = nil,
 onHeroLatched = nil,
 onHeroDetached = nil,
 onOldYearDelivery = nil, -- return true to override default kill execution
 onEvacCleanup = nil,
}

function Evac.setHooks(hooks)
 if type(hooks) ~= "table" then return end
 for k, fn in pairs(hooks) do
  if Evac.hooks[k] ~= nil or k == "onEvacStart" or k == "onHeroLatched"
   or k == "onHeroDetached" or k == "onOldYearDelivery" or k == "onEvacCleanup" then
   Evac.hooks[k] = type(fn) == "function" and fn or nil
  end
 end
end

function Evac.clearHooks()
 Evac.hooks = {
  onEvacStart = nil,
  onHeroLatched = nil,
  onHeroDetached = nil,
  onOldYearDelivery = nil,
  onEvacCleanup = nil,
 }
end

local function invokeHook(name, payload)
 local fn = Evac.hooks and Evac.hooks[name]
 if type(fn) ~= "function" then return nil end
 local ok, res = pcall(fn, payload)
 if not ok then
  Trace.log("greevil", 1, "EVAC_HOOK_ERR", name, tostring(res))
  return nil
 end
 return res
end

function Evac.getActiveArenaCfg()
 return buildArenaGeometry()
end

function Evac.getOldYear()
 return Evac.state.oldYear
end

function Evac.getOldYearKillRadius()
 return buildArenaGeometry().oldYearKillRadius
end

Evac.ASSETS = {
 beaconFx = "particles/ui_mouseactions/range_finder_aoe.vpcf",
 latchFx = "particles/units/heroes/hero_slark/slark_pounce_leash.vpcf",
 soundEvac = "Hero_SkeletonKing.Reincarnate",
 soundJump = "Hero_Slark.Pounce.Cast",
 soundDetach = "Hero_Slark.Pounce.Impact",
}

Evac.state = {
 active = false,
 gen = 0,
 center = nil,
 team = nil,
 runState = nil,
 runModule = nil,
 safeRoomId = nil,
 safeRoom = nil,
 oldYear = nil,
 oldYearOwned = false,
 beaconFx = nil,
 greevils = {}, -- list of records
 greevilByEnt = {}, -- [ent] = rec
 ai = GreevilAI.new(),
 lastAiTick = 0,
 lastDragTick = 0,
 lastTickAt = 0,
 contextThinkActive = false,
 contextThinkDrivenAt = nil,
 lastAllSafe = false,
 lastSafeCount = 0,
 lastAliveCount = 0,
 startedAt = 0,
 deliveries = 0,
 rescues = 0,
}

local EVAC_THINK_KEY = "wc_evac_drag_think"
local TICK_EPS = 1e-4

local function getModeEntity()
 if GameRules and GameRules.GetGameModeEntity then
  local ok, mode = pcall(GameRules.GetGameModeEntity, GameRules)
  if ok and mode and mode.SetContextThink then return mode end
 end
 return nil
end

local function isAlive(u)
 return u ~= nil and (not u.IsNull or not u:IsNull()) and u.IsAlive and u:IsAlive()
end

local function isFiniteTime(t)
 return type(t) == "number" and t == t and t ~= math.huge and t ~= -math.huge
end

local function resolveTime(t)
 if isFiniteTime(t) then return t end
 if GameRules and GameRules.GetGameTime then
  local gt = GameRules:GetGameTime()
  if isFiniteTime(gt) then return gt end
 end
 return 0
end

local function isValidFx(fx)
 return fx ~= nil and fx ~= false and (type(fx) ~= "number" or fx >= 0)
end

local function dist2D(a, b)
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function isMotionControlledMod(mod)
 if not mod then return false end
 return mod.wcMotionDriven == true
  or type(mod.UpdateHorizontalMotion) == "function"
  or type(mod.ApplyHorizontalMotionController) == "function"
end

local function resolveOldYearPos(geom)
 geom = geom or buildArenaGeometry()
 if Evac.state.oldYear and not Evac.state.oldYear:IsNull() then
  return Evac.state.oldYear:GetAbsOrigin()
 end
 local c = Evac.state.center
 local cx, cy = c and c.x or 0, c and c.y or 0
 return Vector(cx + geom.oldYearPos.x, cy + geom.oldYearPos.y, geom.oldYearPos.z or 36)
end

local function isInsideAnySafeRoom(pos)
 if not pos then return false end
 if Evac.state.safeRoom and Evac.state.safeRoom.pos then
  if dist2D(pos, Evac.state.safeRoom.pos) <= Evac.state.safeRoom.radius then
   return true
  end
 end
 local geom = buildArenaGeometry()
 local c = Evac.state.center
 local cx, cy = c and c.x or 0, c and c.y or 0
 for _, spec in pairs(geom.safeRooms) do
  local roomPos = { x = cx + spec.x, y = cy + spec.y }
  if dist2D(pos, roomPos) <= spec.radius then
   return true
  end
 end
 return false
end

function Evac.getSafeRoomPositions(center)
 local geom = buildArenaGeometry()
 local cx, cy = center and center.x or 0, center and center.y or 0
 local out = {}
 for id, spec in pairs(geom.safeRooms) do
  out[id] = { x = cx + spec.x, y = cy + spec.y, z = spec.z or 0 }
 end
 return out
end

-- Package 5 §21: constant 440 u/s drag speed for any latched count 1..4 (0 when unlatched; zero scaling).
function Evac.computeDragSpeed(latchedCount)
 local n = math.max(0, math.min(Evac.CFG.maxLatchedPerHero, math.floor(tonumber(latchedCount) or 0)))
 if n <= 0 then return 0 end
 return Evac.CFG.dragSpeed
end

function Evac.precache(ctx)
 PrecacheUnitByNameSync(Evac.CFG.oldYearUnitName, ctx)
 PrecacheUnitByNameSync(Evac.CFG.greevilUnitName, ctx)
 PrecacheResource("particle", Evac.ASSETS.beaconFx, ctx)
 PrecacheResource("particle", Evac.ASSETS.latchFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_skeletonking.vsndevts", ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_slark.vsndevts", ctx)
end

function Evac.init()
 local geom = buildArenaGeometry()
 Evac.CFG.safeRooms = geom.safeRooms
 Evac.CFG.oldYearPos = geom.oldYearPos
 Evac.CFG.oldYearKillRadius = geom.oldYearKillRadius
 Evac.CFG.greevilRadii = geom.greevilRadii
 if LinkLuaModifier then
  local motionH = LUA_MODIFIER_MOTION_HORIZONTAL or 1
  local motionNone = LUA_MODIFIER_MOTION_NONE or 0
  LinkLuaModifier("modifier_wc_greevil_free", "wc_evacuation", motionNone)
  LinkLuaModifier("modifier_wc_greevil_latched", "wc_evacuation", motionH)
  LinkLuaModifier("modifier_wc_greevil_stunned", "wc_evacuation", motionNone)
  LinkLuaModifier("modifier_wc_greevil_drag", "wc_evacuation", motionH)
 end
 if GameRules then
  GameRules.WinterEvacuation = Evac
 end
end

local function heroKey(h)
 if not h then return nil end
 return h.entindex and h:entindex() or h.id or tostring(h)
end

-- Attach a Greevil to a hero in one of 4 distinct clickable offsets.
function Evac.latchGreevil(rec, hero, now)
 if not rec or rec.state == "latched" or not isAlive(hero) then return false end
 if rec.unit and rec.unit.IsNull and rec.unit:IsNull() then return false end
 local t = resolveTime(now)
 local hk = heroKey(hero)
 local slotIdx, offset = Evac.state.ai:allocateLatchSlot(hk, rec.id)
 if not slotIdx then return false end
 local geom = buildArenaGeometry()
 local oyPos = resolveOldYearPos(geom)
 rec.state = "latched"
 rec.latchedHero = hero
 rec.latchedHeroKey = hk
 rec.slotIdx = slotIdx
 rec.offset = offset
 rec.hits = 0
 if rec.unit and not rec.unit:IsNull() then
  rec.unit.wcLatchedHero = hero
  rec.unit.wcEvacOnHit = Evac.onGreevilAutoAttackHit
  if rec.unit.RemoveModifierByName then rec.unit:RemoveModifierByName("modifier_wc_greevil_free") end
  local latchKv = {
   hero_ent = hero.entindex and hero:entindex() or nil,
   offset_x = offset.x,
   offset_y = offset.y,
   target_x = oyPos.x,
   target_y = oyPos.y,
  }
  local latch = rec.unit.AddNewModifier and rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_latched", latchKv) or nil
  -- VERIFIED_VPK (vmdl_meta.json): "attach_hitloc" exists on models/courier/greevil/greevil.vmdl.
  -- UNVERIFIED_L3: slark_pounce_leash child VPCFs (_body, _rope) are not parsed in local VPK cache;
  -- verify CP0/CP1 rope endpoints and hero attach_hitloc visually in L3/L4.
  if latch and latch.AddParticle and ParticleManager then
   local fx = ParticleManager:CreateParticle(Evac.ASSETS.latchFx, PATTACH_ABSORIGIN_FOLLOW, rec.unit)
   if isValidFx(fx) then
    ParticleManager:SetParticleControlEnt(fx, 0, rec.unit, PATTACH_POINT_FOLLOW, "attach_hitloc", rec.unit:GetAbsOrigin(), true)
    ParticleManager:SetParticleControlEnt(fx, 1, hero, PATTACH_POINT_FOLLOW, "attach_hitloc", hero:GetAbsOrigin(), true)
    latch:AddParticle(fx, false, false, -1, false, false)
   end
  end
  local pos = hero:GetAbsOrigin() + Vector(offset.x, offset.y, 0)
  if GetGroundPosition then pos = GetGroundPosition(pos, rec.unit) end
  if rec.unit.SetAbsOrigin and (not isMotionControlledMod(latch) or dist2D(rec.unit:GetAbsOrigin(), pos) > 220) then
   rec.unit:SetAbsOrigin(pos)
  end
 end
 local count = Evac.state.ai:getLatchedCount(hk)
 local dragKv = {
  drag_speed = Evac.CFG.dragSpeed,
  target_x = oyPos.x,
  target_y = oyPos.y,
  target_z = oyPos.z or 36,
  kill_radius = geom.oldYearKillRadius,
 }
 local drag = hero.FindModifierByName and hero:FindModifierByName("modifier_wc_greevil_drag") or nil
 if drag then
  if drag.ApplyParams then drag:ApplyParams(dragKv) end
  if drag.SetStackCount then drag:SetStackCount(count) end
 elseif hero.AddNewModifier then
  drag = hero:AddNewModifier(hero, nil, "modifier_wc_greevil_drag", dragKv)
  if drag and drag.SetStackCount then drag:SetStackCount(count) end
 end
 invokeHook("onHeroLatched", {
  hero = hero,
  greevil = rec.unit,
  greevilId = rec.id,
  slotIdx = slotIdx,
  latchedCount = count,
  now = t,
 })
 Trace.log("greevil", 2, "LATCH", rec.id, "hero=" .. tostring(hk), "slot=" .. slotIdx, "total=" .. count)
 return true
end

function Evac.detachGreevil(rec, stunned, now, attackerHero)
 if not rec then return false end
 if rec.state ~= "latched" and not rec.latchedHeroKey then return false end
 local t = resolveTime(now)
 local hero = rec.latchedHero
 local hk = rec.latchedHeroKey
 local rem = 0
 -- Clear record ownership before hooks/modifier callbacks so re-entrant detach cannot double-release.
 rec.state = "free"
 rec.latchedHero = nil
 rec.latchedHeroKey = nil
 rec.slotIdx = nil
 rec.offset = nil
 rec.hits = 0
 rec.nextJumpAt = t + (stunned and (Evac.CFG.detachStunDuration + 1.5) or 1.0)
 if hk then
  Evac.state.ai:releaseLatchSlot(hk, rec.id)
  rem = Evac.state.ai:getLatchedCount(hk)
  if hero and (not hero.IsNull or not hero:IsNull()) then
   local drag = hero.FindModifierByName and hero:FindModifierByName("modifier_wc_greevil_drag") or nil
   if drag then
    if rem <= 0 then
     if drag.Destroy then drag:Destroy() end
     hero.wcGreevilDragDir = nil
    elseif drag.SetStackCount then
     drag:SetStackCount(rem)
    end
   elseif rem <= 0 then
    hero.wcGreevilDragDir = nil
   end
  end
 end
 if rec.unit and (not rec.unit.IsNull or not rec.unit:IsNull()) then
  rec.unit.wcLatchedHero = nil
  if rec.unit.RemoveModifierByName then rec.unit:RemoveModifierByName("modifier_wc_greevil_latched") end
  if rec.unit.SetBaseMoveSpeed then
   rec.unit:SetBaseMoveSpeed(Evac.CFG.freeSpeed)
  end
  if rec.unit.AddNewModifier then
   rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_free", {})
  end
  if stunned then
   rec.stunnedUntil = t + Evac.CFG.detachStunDuration
   if rec.unit.Stop then rec.unit:Stop() end
   if rec.unit.AddNewModifier then
    rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_stunned", { duration = Evac.CFG.detachStunDuration })
   end
   if rec.unit.EmitSound then rec.unit:EmitSound(Evac.ASSETS.soundDetach) end
  end
 end
 invokeHook("onHeroDetached", {
  hero = hero,
  greevil = rec.unit,
  greevilId = rec.id,
  remainingCount = rem,
  stunned = stunned == true,
  attacker = attackerHero,
  now = t,
 })
 return true
end

-- Called by modifier_wc_greevil_latched:OnAttackLanded for valid hero auto-attacks ONLY.
function Evac.onGreevilAutoAttackHit(greevilUnit, attackerHero)
 local rec = Evac.state.greevilByEnt[greevilUnit]
 if not rec or rec.state ~= "latched" then return false end
 local now = GameRules and GameRules:GetGameTime() or 0
 rec.hits = (rec.hits or 0) + 1
 if attackerHero and attackerHero ~= rec.latchedHero then
  attackerHero.wcLastRescueAt = now
 end
 if rec.hits >= Evac.CFG.hitsToDetach then
  Evac.state.rescues = Evac.state.rescues + 1
  Evac.detachGreevil(rec, true, now, attackerHero)
  Trace.log("greevil", 2, "DETACH_1HIT", rec.id)
  return true
 end
 return false
end

local function spawnGreevil(index, center, geom)
 geom = geom or buildArenaGeometry()
 local color = Evac.CFG.greevilColors[((index - 1) % #Evac.CFG.greevilColors) + 1]
 local angle = (index - 1) / Evac.CFG.greevilCount * math.pi * 2
 local rInner = geom.greevilRadii[1] or 1550
 local rOuter = geom.greevilRadii[2] or 2100
 local radius = (index % 2 == 0) and rInner or rOuter
 local pos = Vector(center.x + math.cos(angle) * radius, center.y + math.sin(angle) * radius, center.z or 0)
 if GetGroundPosition then pos = GetGroundPosition(pos, nil) end
 local u = CreateUnitByName(Evac.CFG.greevilUnitName, pos, true, nil, nil, DOTA_TEAM_BADGUYS)
 if not u or u:IsNull() then return nil end
 u.wcGreevil = true
 u.wcEvacOnHit = Evac.onGreevilAutoAttackHit
 if u.SetBaseMoveSpeed then
  u:SetBaseMoveSpeed(Evac.CFG.freeSpeed)
 end
 if u.SetRenderColor then u:SetRenderColor(color.rgb[1], color.rgb[2], color.rgb[3]) end
 if u.AddNewModifier then u:AddNewModifier(u, nil, "modifier_wc_greevil_free", {}) end
 local rec = {
  id = "greevil_" .. index,
  color = color.name,
  unit = u,
  pos = { x = pos.x, y = pos.y, z = pos.z },
  state = "free",
  hits = 0,
  stunnedUntil = 0,
  nextJumpAt = 0,
  jump = nil,
 }
 Evac.state.greevilByEnt[u] = rec
 return rec
end

function Evac.start(opts)
 opts = opts or {}
 Evac.cleanup("restart")
 local geom = buildArenaGeometry()
 Evac.CFG.safeRooms = geom.safeRooms
 Evac.CFG.oldYearPos = geom.oldYearPos
 Evac.CFG.oldYearKillRadius = geom.oldYearKillRadius
 Evac.CFG.greevilRadii = geom.greevilRadii
 if GameRules then
  GameRules.WinterEvacuation = Evac
 end

 local center = opts.center or { x = 0, y = 0, z = 0 }
 local now = opts.now or (GameRules and GameRules:GetGameTime() or 0)
 local roomId = opts.safeRoomId or (opts.director and opts.director.selectedSafeRoom)
 if not roomId and opts.director and opts.director.selectSafeRoom then
  roomId = opts.director:selectSafeRoom(opts.world)
 end
 roomId = roomId or "bottom"
 local spec = geom.safeRooms[roomId] or geom.safeRooms.bottom
 local roomPos = { x = center.x + spec.x, y = center.y + spec.y, z = spec.z or 0 }

 Evac.state.active = true
 Evac.state.center = { x = center.x or 0, y = center.y or 0, z = center.z or 0 }
 Evac.state.team = opts.team
 Evac.state.runState = opts.runState
 Evac.state.runModule = opts.runModule
 Evac.state.safeRoomId = spec.id
 Evac.state.safeRoom = { id = spec.id, label = spec.label, pos = roomPos, radius = spec.radius }
 Evac.state.startedAt = now
 Evac.state.lastAiTick = now
 Evac.state.lastDragTick = now
 Evac.state.lastTickAt = now
 Evac.state.contextThinkActive = false
 Evac.state.contextThinkDrivenAt = nil
 Evac.state.lastAllSafe = false
 Evac.state.lastSafeCount = 0
 Evac.state.lastAliveCount = 0
 Evac.state.deliveries = 0
 Evac.state.rescues = 0
 Evac.state.ai:reset()

 -- Reveal chosen safe room with bright beacon halo
 if ParticleManager then
  local fx = ParticleManager:CreateParticle(Evac.ASSETS.beaconFx, PATTACH_WORLDORIGIN, nil)
  if isValidFx(fx) then
   -- VERIFIED_VPK (vpcf_raw_meta_s2v.json / vpcf_raw_meta.json): range_finder_aoe.vpcf binds
   -- CP2 = position (C_INIT_CreateWithinSphere + C_OP_PositionLock), CP3 = RemapCPtoScalar
   -- (field_output=null, radius), CP6 = RemapCPtoScalar (field_output="7", alpha).
   -- Previously RGB color was erroneously passed to CP2, misplacing the beacon near (90,255,130).
   -- UNVERIFIED_L3: child range_finder_aoe_glow.vpcf CPs are not parsed in local VPK cache;
   -- verify exact CP3/CP6 component axis & input scale (1 vs 255) and ring color/visibility in L3/L4.
   local beaconPos = Vector(roomPos.x, roomPos.y, roomPos.z + 24)
   ParticleManager:SetParticleControl(fx, 0, beaconPos)
   ParticleManager:SetParticleControl(fx, 2, beaconPos)
   ParticleManager:SetParticleControl(fx, 3, Vector(spec.radius, spec.radius, spec.radius))
   ParticleManager:SetParticleControl(fx, 6, Vector(1, 1, 1))
   Evac.state.beaconFx = fx
  end
 end

 -- Adopt singleton Old Year (Winter Wraith King) if available; only spawn fallback when absent (standalone tests).
 local oy = nil
 local oyOwned = false
 if opts.oldYear and not opts.oldYear:IsNull() then
  oy = opts.oldYear
  oyOwned = false
 elseif GameRules and GameRules.WinterOldYear and GameRules.WinterOldYear.ensureSpawned then
  local okOy, singleton = pcall(GameRules.WinterOldYear.ensureSpawned, center)
  if okOy and singleton and not singleton:IsNull() then
   oy = singleton
   oyOwned = false
  elseif not okOy then
   Trace.log("greevil", 1, "EVAC_OLDYEAR_ERR", tostring(singleton))
  end
 end
 if CreateUnitByName then
  if not oy then
   local oyPos = Vector(center.x + geom.oldYearPos.x, center.y + geom.oldYearPos.y, geom.oldYearPos.z)
   if GetGroundPosition then oyPos = GetGroundPosition(oyPos, nil) end
   local spawned = CreateUnitByName(Evac.CFG.oldYearUnitName, oyPos, true, nil, nil, DOTA_TEAM_BADGUYS)
   if spawned and not spawned:IsNull() then
    spawned.wcOldYear = true
    if spawned.SetForwardVector then spawned:SetForwardVector(Vector(0, -1, 0)) end
    oy = spawned
    oyOwned = true
    if spawned.EmitSound then spawned:EmitSound(Evac.ASSETS.soundEvac) end
   end
  end
  -- Spawn 16 spread unkillable Greevils (4 colors x 4)
  for i = 1, Evac.CFG.greevilCount do
   local rec = spawnGreevil(i, center, geom)
   if rec then Evac.state.greevils[#Evac.state.greevils + 1] = rec end
  end
 end
 Evac.state.oldYear = oy
 Evac.state.oldYearOwned = oyOwned

 local mode = getModeEntity()
 if mode then
  local myGen = Evac.state.gen
  Evac.state.contextThinkActive = true
  mode:SetContextThink(EVAC_THINK_KEY, function()
   if not Evac.state.active or Evac.state.gen ~= myGen then return nil end
   local t = GameRules and GameRules:GetGameTime() or 0
   if Evac.state.team then
    local ok, err = pcall(Evac.tick, Evac.state.team, Evac.state.runState, Evac.state.runModule, t, true)
    if ok then
     Evac.state.contextThinkDrivenAt = t
    else
     Trace.log("greevil", 1, "EVAC_THINK_ERR", tostring(err))
    end
   end
   if not Evac.state.active or Evac.state.gen ~= myGen then return nil end
   return Evac.CFG.dragTickInterval
  end, Evac.CFG.dragTickInterval)
 end

 invokeHook("onEvacStart", {
  oldYear = Evac.state.oldYear,
  safeRoom = Evac.state.safeRoom,
  center = Evac.state.center,
  team = Evac.state.team,
  profileId = geom.profileId,
  now = now,
 })

 Trace.log("greevil", 1, "EVAC_START", "room=" .. spec.id, "profile=" .. geom.profileId, "greevils=" .. #Evac.state.greevils)
 return Evac.state
end

local function checkJumpSegment(unit, fromPos, toPos)
 local dx = toPos.x - fromPos.x
 local dy = toPos.y - fromPos.y
 local segLen = math.sqrt(dx * dx + dy * dy)
 local startZ = fromPos.z or 0
 if GetGroundPosition then
  local gv0 = GetGroundPosition(Vector(fromPos.x, fromPos.y, startZ), unit)
  if gv0 and gv0.z ~= nil then startZ = gv0.z end
 end
 local lastPos = { x = fromPos.x, y = fromPos.y, z = startZ }
 local steps = math.max(1, math.ceil(segLen / 32))
 for i = 1, steps do
  local frac = i / steps
  local sx = fromPos.x + dx * frac
  local sy = fromPos.y + dy * frac
  local sv = Vector(sx, sy, lastPos.z)
  if GetGroundPosition then
   sv = GetGroundPosition(sv, unit)
  end
  local sz = sv.z or lastPos.z
  if GridNav then
   local okTrav = (not GridNav.IsTraversable) or GridNav:IsTraversable(sv)
   local isBlk = GridNav.IsBlocked and GridNav:IsBlocked(sv)
   local tooSteep = math.abs(sz - lastPos.z) > 110
   if not okTrav or isBlk or tooSteep then
    return lastPos, true
   end
  end
  lastPos = { x = sx, y = sy, z = sz }
 end
 return lastPos, false
end

local function stepJump(rec, team, dt, now)
 local j = rec.jump
 if not j then return end
 if rec.unit and rec.unit.IsNull and rec.unit:IsNull() then
  rec.state = "free"
  rec.jump = nil
  return
 end
 if now < j.launchAt then return end -- 0.25s windup
 local step = Evac.state.ai.cfg.jumpSpeed * dt
 local nx = j.pos.x + j.dir.x * step
 local ny = j.pos.y + j.dir.y * step
 local nextPos, hitObstacle = checkJumpSegment(rec.unit, j.pos, { x = nx, y = ny, z = j.pos.z })
 j.traveled = j.traveled + dist2D(j.pos, nextPos)
 j.pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z }
 rec.pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z }
 if rec.unit and not rec.unit:IsNull() and rec.unit.SetAbsOrigin then
  local jp = Vector(nextPos.x, nextPos.y, nextPos.z)
  if GetGroundPosition then jp = GetGroundPosition(jp, rec.unit) end
  rec.unit:SetAbsOrigin(jp)
 end
 -- Check collision with any alive hero outside all safe rooms
 for _, h in pairs(team or {}) do
  if isAlive(h) then
   local hp = h:GetAbsOrigin()
   if not isInsideAnySafeRoom(hp) and dist2D(j.pos, hp) <= 105 then
    local _, blockedLOS = checkJumpSegment(rec.unit, j.pos, { x = hp.x, y = hp.y, z = j.pos.z })
    if not blockedLOS and Evac.latchGreevil(rec, h, now) then
     rec.jump = nil
     return
    end
   end
  end
 end
 if hitObstacle or j.traveled >= j.distance then
  rec.state = "free"
  rec.jump = nil
  rec.nextJumpAt = now + Evac.state.ai.cfg.jumpCooldown
 end
end

-- Main Evacuation tick. Returns allSafe (bool), safeCount, aliveCount.
function Evac.tick(team, runState, runModule, now, fromContextThink)
 if not Evac.state.active then return false, 0, 0 end
 if team ~= nil then Evac.state.team = team end
 if runState ~= nil then Evac.state.runState = runState end
 if runModule ~= nil then Evac.state.runModule = runModule end
 now = resolveTime(now)
 -- Single-clock discipline: when the 20 Hz context think is actively driving Evac.tick,
 -- skip overlapping external 5 Hz calls cleanly instead of relying solely on TICK_EPS jitter.
 -- External calls remain allowed before the thinker's first run (so team binds cleanly) and
 -- if the thinker ever stalls (>= 0.25s without firing).
 local drivenAt = Evac.state.contextThinkDrivenAt
 if not fromContextThink and Evac.state.contextThinkActive and drivenAt ~= nil and now >= drivenAt and (now - drivenAt) < 0.25 then
  return Evac.state.lastAllSafe == true, Evac.state.lastSafeCount or 0, Evac.state.lastAliveCount or 0
 end
 local geom = buildArenaGeometry()
 local room = Evac.state.safeRoom
 if not room or not room.pos then return false, 0, 0 end
 local oyPos = resolveOldYearPos(geom)

 -- Detach any Greevils still latched to heroes who died outside Old Year (or null hero/greevil entity)
 for _, rec in ipairs(Evac.state.greevils) do
  if rec.state == "latched" and (not isAlive(rec.latchedHero) or (rec.unit and rec.unit.IsNull and rec.unit:IsNull())) then
   local deadHk = rec.latchedHeroKey
   Evac.detachGreevil(rec, false, now)
   Trace.log("greevil", 2, "DETACH_HERO_DEAD", "hero=" .. tostring(deadHk))
  end
 end
 if not Evac.state.active then return false, 0, 0 end

 local aliveCount, safeCount = 0, 0
 local heroInfos = {}
 for id, h in pairs(team or {}) do
  local reincarnating = h and (not h.IsNull or not h:IsNull()) and (not h.IsAlive or not h:IsAlive()) and h.IsReincarnating and h:IsReincarnating() == true
  if isAlive(h) or reincarnating then
   aliveCount = aliveCount + 1
   if not reincarnating then
    local hp = h:GetAbsOrigin()
    local hk = heroKey(h)
    local inside = dist2D(hp, room.pos) <= room.radius
    local carrying = Evac.state.ai:getLatchedCount(hk) > 0
    local inSafe = inside and not carrying
    if inside and carrying then
     local hooked = (h.HasModifier and (h:HasModifier("modifier_pudge_meat_hook") or h:HasModifier("modifier_wc_flight")))
      or (h.IsCurrentlyHorizontalMotionControlled and h:IsCurrentlyHorizontalMotionControlled())
     if isAlive(h) and not hooked and FindClearSpaceForUnit then
      local c = Evac.state.center
      local centerVec = Vector(c and c.x or 0, c and c.y or 0, 0)
      local exit = Vector(room.pos.x, room.pos.y, 0)
      local diff = centerVec - exit
      diff.z = 0
      local inward = diff:Length2D() > 0.001 and diff:Normalized() or Vector(0, 1, 0)
      local hull = (h.GetHullRadius and h:GetHullRadius()) or 24
      local edge = exit + inward * (room.radius + hull + 8)
      if GetGroundPosition then edge = GetGroundPosition(edge, h) end
      FindClearSpaceForUnit(h, edge, true)
      hp = h:GetAbsOrigin()
     end
    elseif inSafe then
     safeCount = safeCount + 1
     if h.AddNewModifier then
      h:AddNewModifier(h, nil, "modifier_invulnerable", { duration = 0.35 })
     end
    end
    heroInfos[#heroInfos + 1] = {
     key = hk,
     entity = h,
     pos = { x = hp.x, y = hp.y, z = hp.z },
     alive = true,
     inSafeRoom = inSafe,
     isRescuing = (now - (h.wcLastRescueAt or -10)) < 1.5,
    }
   end
  end
 end

 -- 1. Drag & latch position update (idempotent via lastTickAt so 20 Hz thinker & 5 Hz loop never double-step)
 local rawDt = now - (Evac.state.lastTickAt or now)
 if rawDt >= (Evac.CFG.dragTickInterval - TICK_EPS) then
  local dragDt = math.min(0.25, rawDt)
  Evac.state.lastTickAt = now
  Evac.state.lastDragTick = now
  for _, hInfo in ipairs(heroInfos) do
   if not hInfo.inSafeRoom then
    local h = hInfo.entity
    local hk = hInfo.key
    local latched = Evac.state.ai:getLatchedCount(hk)
    if latched > 0 then
     local hooked = h.HasModifier and (h:HasModifier("modifier_pudge_meat_hook") or h:HasModifier("modifier_wc_flight")) or false
     local drag = h.FindModifierByName and h:FindModifierByName("modifier_wc_greevil_drag") or nil
     local motionDrivenDrag = isMotionControlledMod(drag)
     if motionDrivenDrag then
      -- Native LUA_MODIFIER_MOTION_HORIZONTAL drives smooth frame-by-frame drag at constant 440 u/s;
      -- Evac.tick only keeps the drag target synced (ZERO 20 Hz FindClearSpaceForUnit snapping!).
      if drag.ApplyParams then
       drag:ApplyParams({
        drag_speed = Evac.CFG.dragSpeed,
        target_x = oyPos.x,
        target_y = oyPos.y,
        target_z = oyPos.z or 36,
        kill_radius = geom.oldYearKillRadius,
       })
      end
     elseif not hooked then
      -- Headless mock fallback (when AddNewModifier stub does not instantiate Lua motion controller).
      local speed = Evac.computeDragSpeed(latched)
      local hp = h:GetAbsOrigin()
      local rel = oyPos - hp
      rel.z = 0
      local d = rel:Length2D()
      if d > 10 then
       local nextPos = hp + rel:Normalized() * (speed * dragDt)
       if GetGroundPosition then nextPos = GetGroundPosition(nextPos, h) end
       local canMove = true
       if GridNav then
        if GridNav.IsTraversable and not GridNav:IsTraversable(nextPos) then canMove = false end
        if GridNav.IsBlocked and GridNav:IsBlocked(nextPos) then canMove = false end
       end
       if canMove and FindClearSpaceForUnit then
        FindClearSpaceForUnit(h, nextPos, false)
       end
      end
     end
     -- Keep latched Greevils synced ONLY when headless stub lacks native motion controller.
     local curPos = h:GetAbsOrigin()
     for _, rec in ipairs(Evac.state.greevils) do
      if rec.state == "latched" and rec.latchedHeroKey == hk and rec.unit and not rec.unit:IsNull() then
       local latchMod = rec.unit.FindModifierByName and rec.unit:FindModifierByName("modifier_wc_greevil_latched") or nil
       if isMotionControlledMod(latchMod) then
        if latchMod.ApplyParams then
         latchMod:ApplyParams({ target_x = oyPos.x, target_y = oyPos.y })
        end
        local gp = rec.unit:GetAbsOrigin()
        rec.pos = { x = gp.x, y = gp.y, z = gp.z }
       elseif rec.unit.SetAbsOrigin then
        local off = rec.offset or { x = 72, y = 0 }
        local targetPos = curPos + Vector(off.x, off.y, 0)
        if GetGroundPosition then targetPos = GetGroundPosition(targetPos, rec.unit) end
        rec.unit:SetAbsOrigin(targetPos)
       end
      end
     end
     -- Check delivery to Old Year (1-hit kill -> revive inside open safe room if >= 1 heart!)
     if dist2D(curPos, oyPos) <= geom.oldYearKillRadius then
      Evac.state.deliveries = Evac.state.deliveries + 1
      for _, rec in ipairs(Evac.state.greevils) do
       if rec.state == "latched" and rec.latchedHeroKey == hk then
        Evac.detachGreevil(rec, false, now)
       end
      end
      h.deathPlace = Vector(room.pos.x, room.pos.y, room.pos.z)
      local handled = invokeHook("onOldYearDelivery", {
       hero = h,
       oldYear = Evac.state.oldYear,
       safeRoom = room,
       now = now,
      })
      if not handled and isAlive(h) then
       if Evac.state.oldYear and not Evac.state.oldYear:IsNull() and h.Kill then
        h:Kill(nil, Evac.state.oldYear)
       elseif h.ForceKill then
        h:ForceKill(false)
       end
      end
      Trace.log("greevil", 1, "OLD_YEAR_DELIVERY", "hero=" .. tostring(hk))
      if not Evac.state.active then return false, 0, 0 end
     end
    end
   end
  end

  -- Step active non-homing fixed jumps
  for _, rec in ipairs(Evac.state.greevils) do
   if rec.state == "jumping" then
    stepJump(rec, team, dragDt, now)
   end
  end
 end

 -- 2. Pack Coordinator AI tick
 if (now - (Evac.state.lastAiTick or now)) >= (Evac.CFG.aiTickInterval - TICK_EPS) then
  Evac.state.lastAiTick = now
  for _, rec in ipairs(Evac.state.greevils) do
   if rec.unit and not rec.unit:IsNull() then
    local p = rec.unit:GetAbsOrigin()
    rec.pos = { x = p.x, y = p.y, z = p.z }
   end
  end
  local cmds = Evac.state.ai:planTick(Evac.state.greevils, heroInfos, room.pos, now)
  for _, rec in ipairs(Evac.state.greevils) do
   local cmd = cmds[rec.id]
   if cmd and rec.unit and not rec.unit:IsNull() and rec.state == "free" then
    if cmd.action == "jump" and cmd.dir then
     rec.state = "jumping"
     rec.jump = {
      dir = cmd.dir,
      distance = cmd.distance,
      traveled = 0,
      launchAt = now + (cmd.windup or 0),
      pos = { x = rec.pos.x, y = rec.pos.y, z = rec.pos.z },
     }
     if rec.unit.Stop then rec.unit:Stop() end
     if rec.unit.SetForwardVector then rec.unit:SetForwardVector(Vector(cmd.dir.x, cmd.dir.y, 0)) end
     if rec.unit.EmitSound then rec.unit:EmitSound(Evac.ASSETS.soundJump) end
    elseif cmd.action == "move" and cmd.pos and rec.unit.MoveToPosition then
     rec.unit:MoveToPosition(Vector(cmd.pos.x, cmd.pos.y, cmd.pos.z or 0))
    end
   end
  end
 end

 local allSafe = aliveCount > 0 and safeCount == aliveCount
 Evac.state.lastAllSafe = allSafe
 Evac.state.lastSafeCount = safeCount
 Evac.state.lastAliveCount = aliveCount
 return allSafe, safeCount, aliveCount
end

function Evac.cleanup(reason)
 Evac.state.active = false
 Evac.state.gen = (Evac.state.gen or 0) + 1
 local mode = getModeEntity()
 if mode then
  pcall(mode.SetContextThink, mode, EVAC_THINK_KEY, nil, 0)
 end
 local fx = Evac.state.beaconFx
 local oldYear = Evac.state.oldYear
 local oldYearOwned = Evac.state.oldYearOwned == true
 local greevils = Evac.state.greevils or {}
 local deliveries = Evac.state.deliveries
 local rescues = Evac.state.rescues
 -- Clear state before invoking hooks/removals so re-entrant cleanup or restart cannot double-release or wipe new state.
 Evac.state.center = nil
 Evac.state.team = nil
 Evac.state.runState = nil
 Evac.state.runModule = nil
 Evac.state.safeRoomId = nil
 Evac.state.safeRoom = nil
 Evac.state.lastAiTick = 0
 Evac.state.lastDragTick = 0
 Evac.state.lastTickAt = 0
 Evac.state.contextThinkActive = false
 Evac.state.contextThinkDrivenAt = nil
 Evac.state.lastAllSafe = false
 Evac.state.lastSafeCount = 0
 Evac.state.lastAliveCount = 0
 Evac.state.beaconFx = nil
 Evac.state.oldYear = nil
 Evac.state.oldYearOwned = false
 Evac.state.greevils = {}
 Evac.state.greevilByEnt = {}
 Evac.state.ai:reset()
 if isValidFx(fx) and ParticleManager then
  ParticleManager:DestroyParticle(fx, false)
  ParticleManager:ReleaseParticleIndex(fx)
 end
 invokeHook("onEvacCleanup", {
  reason = reason or "done",
  oldYear = oldYear,
  deliveries = deliveries,
  rescues = rescues,
 })
 if oldYearOwned and oldYear and not oldYear:IsNull() and UTIL_Remove then
  pcall(UTIL_Remove, oldYear)
 end
 for _, rec in ipairs(greevils) do
  local hero = rec.latchedHero
  rec.state = "free"
  rec.latchedHero = nil
  rec.latchedHeroKey = nil
  rec.slotIdx = nil
  rec.offset = nil
  rec.jump = nil
  if hero and (not hero.IsNull or not hero:IsNull()) then
   hero.wcGreevilDragDir = nil
   if hero.RemoveModifierByName then
    hero:RemoveModifierByName("modifier_wc_greevil_drag")
   end
  end
  if rec.unit and (not rec.unit.IsNull or not rec.unit:IsNull()) then
   rec.unit.wcLatchedHero = nil
   rec.unit.wcEvacOnHit = nil
   if rec.unit.RemoveModifierByName then
    rec.unit:RemoveModifierByName("modifier_wc_greevil_latched")
   end
   if UTIL_Remove then
    pcall(UTIL_Remove, rec.unit)
   end
  end
 end
 Trace.log("greevil", 1, "EVAC_CLEANUP", tostring(reason or "done"))
end

function Evac.getDiagnostics()
 local latchedTotal = 0
 for _, rec in ipairs(Evac.state.greevils) do
  if rec.state == "latched" then latchedTotal = latchedTotal + 1 end
 end
 return {
  active = Evac.state.active,
  safeRoomId = Evac.state.safeRoomId,
  greevilCount = #Evac.state.greevils,
  latchedTotal = latchedTotal,
  deliveries = Evac.state.deliveries,
  rescues = Evac.state.rescues,
  ai = Evac.state.ai:getDiagnostics(),
 }
end

return Evac
