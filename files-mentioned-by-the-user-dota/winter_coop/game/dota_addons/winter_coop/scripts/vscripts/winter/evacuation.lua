-- R6 §16 Evacuation System: 3 Equidistant Safe Rooms (Left, Right, Bottom),
-- Old Year (Winter Wraith King) at top gate, and 16 Tactical Unkillable Greevils.
-- Replaces the cancelled center-platform return & Krampus.
local GreevilAI = require("winter.ai.greevil_ai")
local Trace = require("winter.trace")

local Evac = {}

Evac.CFG = {
 safeRooms = {
  left = { id = "left", label = "Левая безопасная комната", x = -4550, y = 0, z = 0, radius = 540 },
  right = { id = "right", label = "Правая безопасная комната", x = 4550, y = 0, z = 0, radius = 540 },
  bottom = { id = "bottom", label = "Нижняя безопасная комната", x = 0, y = -4550, z = 0, radius = 540 },
 },
 oldYearPos = { x = 0, y = 4720, z = 36 },
 oldYearKillRadius = 330,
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
 hitsToDetach = 3, -- R6 §16.6: 3 valid auto-attacks detach
 detachStunDuration = 1.0, -- R6 §16.6: 1s stun on detach
 maxDragSpeed = 550, -- R6 §16.6: 25% per Greevil -> 550 u/s at 4 Greevils
 aiTickInterval = 0.15,
 dragTickInterval = 0.05,
}

Evac.ASSETS = {
 beaconFx = "particles/ui_mouseactions/range_finder_aoe.vpcf",
 latchFx = "particles/units/heroes/hero_slark/slark_pounce_leash.vpcf",
 soundEvac = "Hero_WraithKing.Reincarnate",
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
 beaconFx = nil,
 greevils = {}, -- list of records
 greevilByEnt = {}, -- [ent] = rec
 ai = GreevilAI.new(),
 lastAiTick = 0,
 lastDragTick = 0,
 lastTickAt = 0,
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
 return u and not u:IsNull() and u:IsAlive()
end

local function dist2D(a, b)
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function isInsideAnySafeRoom(pos)
 if not pos then return false end
 if Evac.state.safeRoom and Evac.state.safeRoom.pos then
  if dist2D(pos, Evac.state.safeRoom.pos) <= Evac.state.safeRoom.radius then
   return true
  end
 end
 local c = Evac.state.center
 local cx, cy = c and c.x or 0, c and c.y or 0
 for _, spec in pairs(Evac.CFG.safeRooms) do
  local roomPos = { x = cx + spec.x, y = cy + spec.y }
  if dist2D(pos, roomPos) <= spec.radius then
   return true
  end
 end
 return false
end

function Evac.getSafeRoomPositions(center)
 local cx, cy = center and center.x or 0, center and center.y or 0
 local out = {}
 for id, spec in pairs(Evac.CFG.safeRooms) do
  out[id] = { x = cx + spec.x, y = cy + spec.y, z = spec.z or 0 }
 end
 return out
end

-- Pure-Lua testable drag speed formula: 25% per Greevil up to 550 u/s at 4 Greevils.
function Evac.computeDragSpeed(latchedCount)
 local n = math.max(0, math.min(Evac.CFG.maxLatchedPerHero, math.floor(tonumber(latchedCount) or 0)))
 return (n / Evac.CFG.maxLatchedPerHero) * Evac.CFG.maxDragSpeed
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
 if LinkLuaModifier then
  for _, name in ipairs({ "modifier_wc_greevil_free", "modifier_wc_greevil_latched", "modifier_wc_greevil_stunned", "modifier_wc_greevil_drag" }) do
   LinkLuaModifier(name, "wc_evacuation", LUA_MODIFIER_MOTION_NONE)
  end
 end
end

local function heroKey(h)
 if not h then return nil end
 return h.entindex and h:entindex() or h.id or tostring(h)
end

-- Attach a Greevil to a hero in one of 4 distinct clickable offsets.
function Evac.latchGreevil(rec, hero, now)
 if not rec or not isAlive(hero) then return false end
 local hk = heroKey(hero)
 local slotIdx, offset = Evac.state.ai:allocateLatchSlot(hk, rec.id)
 if not slotIdx then return false end
 rec.state = "latched"
 rec.latchedHero = hero
 rec.latchedHeroKey = hk
 rec.slotIdx = slotIdx
 rec.offset = offset
 rec.hits = 0
 if rec.unit and not rec.unit:IsNull() then
  rec.unit:RemoveModifierByName("modifier_wc_greevil_free")
  local latch = rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_latched", {})
  -- UNVERIFIED_VPK: verify "attach_hitloc" attachment exists on greevil.vmdl and slark_pounce_leash CP0/CP1 mapping
  if latch and latch.AddParticle and ParticleManager then
   local fx = ParticleManager:CreateParticle(Evac.ASSETS.latchFx, PATTACH_ABSORIGIN_FOLLOW, rec.unit)
   ParticleManager:SetParticleControlEnt(fx, 0, rec.unit, PATTACH_POINT_FOLLOW, "attach_hitloc", rec.unit:GetAbsOrigin(), true)
   ParticleManager:SetParticleControlEnt(fx, 1, hero, PATTACH_POINT_FOLLOW, "attach_hitloc", hero:GetAbsOrigin(), true)
   latch:AddParticle(fx, false, false, -1, false, false)
  end
  local pos = hero:GetAbsOrigin() + Vector(offset.x, offset.y, 0)
  rec.unit:SetAbsOrigin(GetGroundPosition(pos, rec.unit))
 end
 local count = Evac.state.ai:getLatchedCount(hk)
 local drag = hero:FindModifierByName("modifier_wc_greevil_drag")
  or hero:AddNewModifier(hero, nil, "modifier_wc_greevil_drag", {})
 if drag then drag:SetStackCount(count) end
 Trace.log("greevil", 2, "LATCH", rec.id, "hero=" .. tostring(hk), "slot=" .. slotIdx, "total=" .. count)
 return true
end

function Evac.detachGreevil(rec, stunned, now)
 if not rec then return false end
 local hero = rec.latchedHero
 local hk = rec.latchedHeroKey
 if hk then
  Evac.state.ai:releaseLatchSlot(hk, rec.id)
  if hero and not hero:IsNull() then
   local rem = Evac.state.ai:getLatchedCount(hk)
   local drag = hero:FindModifierByName("modifier_wc_greevil_drag")
   if drag then
    if rem <= 0 then drag:Destroy() else drag:SetStackCount(rem) end
   end
  end
 end
 rec.state = "free"
 rec.latchedHero = nil
 rec.latchedHeroKey = nil
 rec.slotIdx = nil
 rec.offset = nil
 rec.hits = 0
 rec.nextJumpAt = (now or 0) + (stunned and (Evac.CFG.detachStunDuration + 1.5) or 1.0)
 if rec.unit and not rec.unit:IsNull() then
  rec.unit:RemoveModifierByName("modifier_wc_greevil_latched")
  rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_free", {})
  if stunned then
   rec.stunnedUntil = (now or 0) + Evac.CFG.detachStunDuration
   rec.unit:AddNewModifier(rec.unit, nil, "modifier_wc_greevil_stunned", { duration = Evac.CFG.detachStunDuration })
   if rec.unit.EmitSound then rec.unit:EmitSound(Evac.ASSETS.soundDetach) end
  end
 end
 return true
end

-- Called by modifier_wc_greevil_latched:OnAttackLanded for valid hero auto-attacks ONLY.
function Evac.onGreevilAutoAttackHit(greevilUnit, attackerHero)
 local rec = Evac.state.greevilByEnt[greevilUnit]
 if not rec or rec.state ~= "latched" then return false end
 rec.hits = (rec.hits or 0) + 1
 if attackerHero and attackerHero ~= rec.latchedHero then
  attackerHero.wcLastRescueAt = GameRules and GameRules:GetGameTime() or 0
 end
 if rec.hits >= Evac.CFG.hitsToDetach then
  Evac.state.rescues = Evac.state.rescues + 1
  Evac.detachGreevil(rec, true, GameRules and GameRules:GetGameTime() or 0)
  Trace.log("greevil", 2, "DETACH_3HITS", rec.id)
  return true
 end
 return false
end

local function spawnGreevil(index, center)
 local color = Evac.CFG.greevilColors[((index - 1) % #Evac.CFG.greevilColors) + 1]
 local angle = (index - 1) / Evac.CFG.greevilCount * math.pi * 2
 local radius = 1550 + ((index % 2) * 550)
 local pos = Vector(center.x + math.cos(angle) * radius, center.y + math.sin(angle) * radius, center.z or 0)
 pos = GetGroundPosition(pos, nil)
 local u = CreateUnitByName(Evac.CFG.greevilUnitName, pos, true, nil, nil, DOTA_TEAM_BADGUYS)
 if not u or u:IsNull() then return nil end
 u.wcGreevil = true
 u:SetRenderColor(color.rgb[1], color.rgb[2], color.rgb[3])
 u:AddNewModifier(u, nil, "modifier_wc_greevil_free", {})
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
 local center = opts.center or { x = 0, y = 0, z = 0 }
 local now = opts.now or (GameRules and GameRules:GetGameTime() or 0)
 local roomId = opts.safeRoomId or (opts.director and opts.director.selectedSafeRoom)
 if not roomId and opts.director and opts.director.selectSafeRoom then
  roomId = opts.director:selectSafeRoom(opts.world)
 end
 roomId = roomId or "bottom"
 local spec = Evac.CFG.safeRooms[roomId] or Evac.CFG.safeRooms.bottom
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
 Evac.state.deliveries = 0
 Evac.state.rescues = 0
 Evac.state.ai:reset()

 -- Reveal chosen safe room with bright beacon halo
 if ParticleManager then
  local fx = ParticleManager:CreateParticle(Evac.ASSETS.beaconFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, Vector(roomPos.x, roomPos.y, roomPos.z + 24))
  ParticleManager:SetParticleControl(fx, 1, Vector(spec.radius, spec.radius, spec.radius))
  ParticleManager:SetParticleControl(fx, 2, Vector(90, 255, 130))
  Evac.state.beaconFx = fx
 end

 -- Spawn Old Year (Winter Wraith King) at top gate
 if CreateUnitByName then
  local oyPos = Vector(center.x + Evac.CFG.oldYearPos.x, center.y + Evac.CFG.oldYearPos.y, Evac.CFG.oldYearPos.z)
  local oy = CreateUnitByName(Evac.CFG.oldYearUnitName, GetGroundPosition(oyPos, nil), true, nil, nil, DOTA_TEAM_BADGUYS)
  if oy and not oy:IsNull() then
   oy.wcOldYear = true
   oy:SetForwardVector(Vector(0, -1, 0))
   Evac.state.oldYear = oy
   if oy.EmitSound then oy:EmitSound(Evac.ASSETS.soundEvac) end
  end
  -- Spawn 16 spread unkillable Greevils (4 colors x 4)
  for i = 1, Evac.CFG.greevilCount do
   local rec = spawnGreevil(i, center)
   if rec then Evac.state.greevils[#Evac.state.greevils + 1] = rec end
  end
 end

 local mode = getModeEntity()
 if mode then
  local myGen = Evac.state.gen
  mode:SetContextThink(EVAC_THINK_KEY, function()
   if not Evac.state.active or Evac.state.gen ~= myGen then return nil end
   local t = GameRules and GameRules:GetGameTime() or 0
   if Evac.state.team then
    local ok, err = pcall(Evac.tick, Evac.state.team, Evac.state.runState, Evac.state.runModule, t)
    if not ok then
     Trace.log("greevil", 1, "EVAC_THINK_ERR", tostring(err))
    end
   end
   if not Evac.state.active or Evac.state.gen ~= myGen then return nil end
   return Evac.CFG.dragTickInterval
  end, Evac.CFG.dragTickInterval)
 end

 Trace.log("greevil", 1, "EVAC_START", "room=" .. spec.id, "greevils=" .. #Evac.state.greevils)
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
 if now < j.launchAt then return end -- 0.25s windup
 local step = Evac.state.ai.cfg.jumpSpeed * dt
 local nx = j.pos.x + j.dir.x * step
 local ny = j.pos.y + j.dir.y * step
 local nextPos, hitObstacle = checkJumpSegment(rec.unit, j.pos, { x = nx, y = ny, z = j.pos.z })
 j.traveled = j.traveled + dist2D(j.pos, nextPos)
 j.pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z }
 rec.pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z }
 if rec.unit and not rec.unit:IsNull() then
  rec.unit:SetAbsOrigin(GetGroundPosition(Vector(nextPos.x, nextPos.y, nextPos.z), rec.unit))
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
function Evac.tick(team, runState, runModule, now)
 if not Evac.state.active then return false, 0, 0 end
 if team ~= nil then Evac.state.team = team end
 if runState ~= nil then Evac.state.runState = runState end
 if runModule ~= nil then Evac.state.runModule = runModule end
 now = now or (GameRules and GameRules:GetGameTime() or 0)
 local room = Evac.state.safeRoom
 local oyPos = Evac.state.oldYear and not Evac.state.oldYear:IsNull() and Evac.state.oldYear:GetAbsOrigin()
  or Vector(Evac.CFG.oldYearPos.x, Evac.CFG.oldYearPos.y, Evac.CFG.oldYearPos.z)

 -- Detach any Greevils still latched to heroes who died outside Old Year (or became null/removed)
 for _, rec in ipairs(Evac.state.greevils) do
  if rec.state == "latched" and not isAlive(rec.latchedHero) then
   local deadHk = rec.latchedHeroKey
   Evac.detachGreevil(rec, false, now)
   Trace.log("greevil", 2, "DETACH_HERO_DEAD", "hero=" .. tostring(deadHk))
  end
 end

 local aliveCount, safeCount = 0, 0
 local heroInfos = {}
 for id, h in pairs(team or {}) do
  local reincarnating = h and not h:IsNull() and not h:IsAlive() and h.IsReincarnating and h:IsReincarnating() == true
  if isAlive(h) or reincarnating then
   aliveCount = aliveCount + 1
   if not reincarnating then
    local hp = h:GetAbsOrigin()
    local hk = heroKey(h)
    local inside = dist2D(hp, room.pos) <= room.radius
    local carrying = Evac.state.ai:getLatchedCount(hk) > 0
    local inSafe = inside and not carrying
    if inside and carrying then
     local c = Evac.state.center
     local centerVec = Vector(c and c.x or 0, c and c.y or 0, 0)
     local exit = Vector(room.pos.x, room.pos.y, 0)
     local diff = centerVec - exit
     diff.z = 0
     local inward = diff:Length2D() > 0.001 and diff:Normalized() or Vector(0, 1, 0)
     local hull = (h.GetHullRadius and h:GetHullRadius()) or 24
     local edge = exit + inward * (room.radius + hull + 8)
     FindClearSpaceForUnit(h, GetGroundPosition(edge, h), true)
     hp = h:GetAbsOrigin()
    elseif inSafe then
     safeCount = safeCount + 1
     h:AddNewModifier(h, nil, "modifier_invulnerable", { duration = 0.35 })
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
     local hooked = h:HasModifier("modifier_pudge_meat_hook") or h:HasModifier("modifier_wc_flight")
     if not hooked then
      local speed = Evac.computeDragSpeed(latched)
      local hp = h:GetAbsOrigin()
      local rel = oyPos - hp
      rel.z = 0
      local d = rel:Length2D()
      if d > 10 then
       local nextPos = GetGroundPosition(hp + rel:Normalized() * (speed * dragDt), h)
       local canMove = true
       if GridNav then
        if GridNav.IsTraversable and not GridNav:IsTraversable(nextPos) then canMove = false end
        if GridNav.IsBlocked and GridNav:IsBlocked(nextPos) then canMove = false end
       end
       if canMove then
        FindClearSpaceForUnit(h, nextPos, false)
       end
      end
     end
     -- Keep all latched Greevils visually anchored on their 4 distinct clickable offsets (even during Pudge Hook!)
     local curPos = h:GetAbsOrigin()
     for _, rec in ipairs(Evac.state.greevils) do
      if rec.state == "latched" and rec.latchedHeroKey == hk and rec.unit and not rec.unit:IsNull() then
       local off = rec.offset or { x = 64, y = 0 }
       rec.unit:SetAbsOrigin(GetGroundPosition(curPos + Vector(off.x, off.y, 0), rec.unit))
      end
     end
     -- Check delivery to Old Year (1-hit kill -> revive inside open safe room if >= 1 heart!)
     if dist2D(curPos, oyPos) <= Evac.CFG.oldYearKillRadius then
      Evac.state.deliveries = Evac.state.deliveries + 1
      for _, rec in ipairs(Evac.state.greevils) do
       if rec.state == "latched" and rec.latchedHeroKey == hk then
        Evac.detachGreevil(rec, false, now)
       end
      end
      h.deathPlace = Vector(room.pos.x, room.pos.y, room.pos.z)
      if Evac.state.oldYear and not Evac.state.oldYear:IsNull() then
       h:Kill(nil, Evac.state.oldYear)
      else
       h:ForceKill(false)
      end
      Trace.log("greevil", 1, "OLD_YEAR_DELIVERY", "hero=" .. tostring(hk))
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
    if cmd.action == "jump" then
     rec.state = "jumping"
     rec.jump = {
      dir = cmd.dir,
      distance = cmd.distance,
      traveled = 0,
      launchAt = now + cmd.windup,
      pos = { x = rec.pos.x, y = rec.pos.y, z = rec.pos.z },
     }
     rec.unit:Stop()
     rec.unit:SetForwardVector(Vector(cmd.dir.x, cmd.dir.y, 0))
     if rec.unit.EmitSound then rec.unit:EmitSound(Evac.ASSETS.soundJump) end
    elseif cmd.action == "move" and cmd.pos then
     rec.unit:MoveToPosition(Vector(cmd.pos.x, cmd.pos.y, cmd.pos.z or 0))
    end
   end
  end
 end

 local allSafe = aliveCount > 0 and safeCount == aliveCount
 return allSafe, safeCount, aliveCount
end

function Evac.cleanup(reason)
 Evac.state.active = false
 Evac.state.gen = (Evac.state.gen or 0) + 1
 local mode = getModeEntity()
 if mode then
  pcall(mode.SetContextThink, mode, EVAC_THINK_KEY, nil, 0)
 end
 Evac.state.center = nil
 Evac.state.team = nil
 Evac.state.runState = nil
 Evac.state.runModule = nil
 Evac.state.safeRoomId = nil
 Evac.state.safeRoom = nil
 Evac.state.lastAiTick = 0
 Evac.state.lastDragTick = 0
 Evac.state.lastTickAt = 0
 if Evac.state.beaconFx and ParticleManager then
  local fx = Evac.state.beaconFx
  Evac.state.beaconFx = nil
  ParticleManager:DestroyParticle(fx, false)
  ParticleManager:ReleaseParticleIndex(fx)
 end
 if Evac.state.oldYear and not Evac.state.oldYear:IsNull() and UTIL_Remove then
  pcall(UTIL_Remove, Evac.state.oldYear)
 end
 Evac.state.oldYear = nil
 for _, rec in ipairs(Evac.state.greevils) do
  if rec.latchedHero and not rec.latchedHero:IsNull() then
   rec.latchedHero:RemoveModifierByName("modifier_wc_greevil_drag")
  end
  if rec.unit and not rec.unit:IsNull() then
   if rec.unit.RemoveModifierByName then
    rec.unit:RemoveModifierByName("modifier_wc_greevil_latched")
   end
   if UTIL_Remove then
    pcall(UTIL_Remove, rec.unit)
   end
  end
 end
 Evac.state.greevils = {}
 Evac.state.greevilByEnt = {}
 Evac.state.ai:reset()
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
