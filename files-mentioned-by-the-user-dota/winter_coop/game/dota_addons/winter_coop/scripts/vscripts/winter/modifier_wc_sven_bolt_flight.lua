-- Client-VM safe LUA_MODIFIER_MOTION_BOTH modifier for Sven Aghanim's Scepter Storm Hammer.
-- Drives Sven himself as the flying Storm Hammer across the initial hit and all 4 bounces.
-- Zero require() calls anywhere so strict Client VM loading always succeeds.

local BOLT_FX_DEFAULT = "particles/units/heroes/hero_sven/sven_spell_storm_bolt.vpcf"
local LIGHTNING_FX_DEFAULT = "particles/units/heroes/hero_sven/sven_spell_storm_bolt_lightning.vpcf"
local DEFAULT_SPEED = 1300
local DEFAULT_ARRIVAL_DIST = 64
local DEFAULT_ARC_HEIGHT = 90
local DEFAULT_SEG_TIMEOUT = 4.0
local DEFAULT_MAX_TIME = 10.0

modifier_wc_sven_bolt_flight = class({})
local M = modifier_wc_sven_bolt_flight

local function canSettleClearSpace(unit, interrupted)
 if interrupted then return false end
 if not unit or (unit.IsNull and unit:IsNull()) then return false end
 if unit.wcGone then return false end
 if unit.IsAlive and not unit:IsAlive() then return false end
 if unit.HasModifier then
  if unit:HasModifier("modifier_pudge_meat_hook") then return false end
  if unit:HasModifier("modifier_wc_flight") then return false end
 end
 if unit.IsCurrentlyHorizontalMotionControlled and unit:IsCurrentlyHorizontalMotionControlled() then
  return false
 end
 if unit.IsCurrentlyVerticalMotionControlled and unit:IsCurrentlyVerticalMotionControlled() then
  return false
 end
 return true
end

function M:IsHidden() return true end
function M:IsDebuff() return false end
function M:IsPurgable() return false end
function M:IsPurgeException() return false end
function M:RemoveOnDeath() return true end

function M:GetMotionPriority()
 return rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGHEST") or 4
end

function M:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_UNTARGETABLE] = true,
  [MODIFIER_STATE_UNSELECTABLE] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
  [MODIFIER_STATE_STUNNED] = true,
 }
end

function M:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function M:GetOverrideAnimation()
 -- ACT_DOTA_OVERRIDE_ABILITY_1 fallback (1516) used only if engine enum is absent in minimal mocks.
 return rawget(_G, "ACT_DOTA_OVERRIDE_ABILITY_1") or 1516
end

function M:_now()
 if GameRules and GameRules.GetGameTime then
  return GameRules:GetGameTime()
 end
 return 0
end

function M:_clamp(pos)
 local ctx = self._ctx
 if ctx and ctx.clampFn and pos then
  local ok, res = pcall(ctx.clampFn, pos)
  if ok and res then return res end
 end
 return pos
end

function M:_groundPos(unit, pos)
 if not pos then return pos end
 if GetGroundPosition and unit and not unit:IsNull() then
  local ok, gp = pcall(GetGroundPosition, pos, unit)
  if ok and gp then return gp end
 end
 return pos
end

function M:_groundZ(unit, x, y, fallbackZ)
 local probe = Vector and Vector(x, y, fallbackZ or 0) or { x = x, y = y, z = fallbackZ or 0 }
 if GetGroundHeight and unit and not unit:IsNull() then
  local ok, gh = pcall(GetGroundHeight, probe, unit)
  if ok and type(gh) == "number" then return gh end
 end
 if GetGroundPosition and unit and not unit:IsNull() then
  local ok, gp = pcall(GetGroundPosition, probe, unit)
  if ok and gp and type(gp.z) == "number" then return gp.z end
 end
 return fallbackZ or 0
end

function M:_destroyFx()
 local list = self._fxList
 self._fxList = nil
 if not list or not ParticleManager then return end
 for i = 1, #list do
  local id = list[i]
  if id then
   if ParticleManager.DestroyParticle then
    ParticleManager:DestroyParticle(id, false)
   end
   if ParticleManager.ReleaseParticleIndex then
    ParticleManager:ReleaseParticleIndex(id)
   end
  end
 end
end

function M:_spawnFx(parent, curPos, goalPos, speed)
 self:_destroyFx()
 if not ParticleManager or not ParticleManager.CreateParticle then return end
 local ctx = self._ctx
 local boltPath = (ctx and ctx.boltFx) or BOLT_FX_DEFAULT
 local lightningPath = (ctx and ctx.lightningFx) or LIGHTNING_FX_DEFAULT
 local attach = rawget(_G, "PATTACH_ABSORIGIN_FOLLOW") or 1
 local list = {}
 local paths = { boltPath, lightningPath }
 for i = 1, #paths do
  local path = paths[i]
  if type(path) == "string" and path ~= "" then
   local id = ParticleManager:CreateParticle(path, attach, parent)
   if id then
    list[#list + 1] = id
    if ParticleManager.SetParticleControl then
     if curPos then ParticleManager:SetParticleControl(id, 0, curPos) end
     if goalPos then ParticleManager:SetParticleControl(id, 1, goalPos) end
     if Vector then ParticleManager:SetParticleControl(id, 2, Vector(speed, 0, 0)) end
    end
   end
  end
 end
 self._fxList = list
 self:_updateFxDir(curPos, goalPos, speed)
end

function M:_updateFxDir(curPos, goalPos, speed)
 local list = self._fxList
 if not list or not ParticleManager then return end
 local dir
 if curPos and goalPos then
  local dx = goalPos.x - curPos.x
  local dy = goalPos.y - curPos.y
  local len = math.sqrt(dx * dx + dy * dy)
  if len > 1e-4 and Vector then
   dir = Vector(dx / len, dy / len, 0)
  end
 end
 for i = 1, #list do
  local id = list[i]
  if id then
   if ParticleManager.SetParticleControl then
    if goalPos then ParticleManager:SetParticleControl(id, 1, goalPos) end
    if speed and Vector then ParticleManager:SetParticleControl(id, 2, Vector(speed, 0, 0)) end
   end
   if dir and ParticleManager.SetParticleControlForward then
    ParticleManager:SetParticleControlForward(id, 0, dir)
   end
  end
 end
end

function M:_beginSegment(parent, startPos, target, fallbackPos)
 local rawTarget = fallbackPos
 if target and not target:IsNull() and target.IsAlive and target:IsAlive() then
  rawTarget = target:GetAbsOrigin()
 end
 if not rawTarget then return false end
 self._target = target
 self._lastPos = rawTarget
 self._goalPos = self:_clamp(rawTarget)
 self._portalUsed = {}
 self._segStartPos = startPos
 self._segStartZ = self:_groundZ(parent, startPos.x, startPos.y, startPos.z)
 self._segGoalZ = self:_groundZ(parent, self._goalPos.x, self._goalPos.y, self._goalPos.z)
 local dx = self._goalPos.x - startPos.x
 local dy = self._goalPos.y - startPos.y
 self._segTotalDist = math.max(1, math.sqrt(dx * dx + dy * dy))
 self._segStartTime = self:_now()
 return true
end

function M:_isValidState(me)
 if self._cleanedUp or self._finished then return false end
 local ctx = self._ctx
 if not ctx then return false end
 if not me or me:IsNull() or not me:IsAlive() or me.wcGone then return false end
 if ctx.getEpoch and ctx.epoch ~= ctx.getEpoch() then return false end
 local ab = ctx.ability
 if ab and (ab:IsNull() or (ab.IsActivated and not ab:IsActivated())) then return false end
 local now = self:_now()
 if self._startTime and (now - self._startTime) > (ctx.maxFlightTime or DEFAULT_MAX_TIME) then
  return false
 end
 if self._segStartTime and (now - self._segStartTime) > (ctx.segmentTimeout or DEFAULT_SEG_TIMEOUT) then
  return false
 end
 return true
end

function M:_cleanup(reason)
 if self._cleanedUp then return end
 self._cleanedUp = true
 self._finished = true

 local ctx = self._ctx
 local parent = self:GetParent()
 local validParent = parent and not parent:IsNull()

 self:_destroyFx()

 if self._hidCaster and validParent and parent.RemoveNoDraw then
  parent:RemoveNoDraw()
 end
 self._hidCaster = false

 if validParent and parent._wcBoltFlightCtx == ctx then
  parent._wcBoltFlightCtx = nil
 end

 if validParent then
  if self._hActive and parent.RemoveHorizontalMotionController then
   self._hActive = false
   pcall(parent.RemoveHorizontalMotionController, parent, self)
  end
  if self._vActive and parent.RemoveVerticalMotionController then
   self._vActive = false
   pcall(parent.RemoveVerticalMotionController, parent, self)
  end
 end

 local settlePos
 if validParent and not parent.wcGone and parent.GetAbsOrigin then
  local cur = parent:GetAbsOrigin()
  local clamped = self:_clamp(cur)
  settlePos = self:_groundPos(parent, clamped)
  local wasInterrupted = self._interrupted or reason == "h_interrupted" or reason == "v_interrupted"
  if canSettleClearSpace(parent, wasInterrupted) and settlePos then
   if FindClearSpaceForUnit then
    FindClearSpaceForUnit(parent, settlePos, true)
   elseif parent.SetAbsOrigin then
    parent:SetAbsOrigin(settlePos)
   end
  end
 end

 if ctx and ctx.onCleanup then
  pcall(ctx.onCleanup, reason, settlePos or self._lastPos)
 end
end

function M:_abort(reason)
 self:_cleanup(reason or "abort")
 if not self:IsNull() and self.Destroy then
  self:Destroy()
 end
end

function M:_finish(reason)
 self:_cleanup(reason or "complete")
 if not self:IsNull() and self.Destroy then
  self:Destroy()
 end
end

function M:OnCreated()
 if not IsServer() then return end
 local parent = self:GetParent()
 local ctx = parent and parent._wcBoltFlightCtx
 if not parent or parent:IsNull() or not parent:IsAlive() or not ctx then
  self._cleanedUp = true
  self._finished = true
  if not self:IsNull() and self.Destroy then self:Destroy() end
  return
 end
 self._ctx = ctx
 self._cleanedUp = false
 self._finished = false
 self._hidCaster = false
 self._hActive = false
 self._vActive = false
 self._interrupted = false
 self._startTime = self:_now()
 self._speed = math.max(DEFAULT_SPEED, tonumber(ctx.speed) or DEFAULT_SPEED)
 self._arrivalDist = math.max(16, tonumber(ctx.arrivalDist) or DEFAULT_ARRIVAL_DIST)
 self._arcHeight = math.max(0, tonumber(ctx.arcHeight) or DEFAULT_ARC_HEIGHT)

 local curPos = parent:GetAbsOrigin()
 if not self:_beginSegment(parent, curPos, ctx.target, ctx.lastPos) then
  self:_abort("no_target")
  return
 end

 if ctx.hideCaster and parent.AddNoDraw then
  parent:AddNoDraw()
  self._hidCaster = true
 end

 self:_spawnFx(parent, curPos, self._goalPos, self._speed)

 if self.ApplyHorizontalMotionController then
  if not self:ApplyHorizontalMotionController() then
   self._interrupted = true
   self:_abort("h_motion_denied")
   return
  end
  self._hActive = true
 end
 if self.ApplyVerticalMotionController then
  if not self:ApplyVerticalMotionController() then
   self._interrupted = true
   self:_abort("v_motion_denied")
   return
  end
  self._vActive = true
 end
end

function M:OnRefresh()
 if not IsServer() then return end
 if self._ctx then
  self:_abort("refresh")
 end
end

function M:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self._finished then return end
 if GameRules and GameRules.IsGamePaused and GameRules:IsGamePaused() then return end
 if not self:_isValidState(me) then
  self:_abort("invalid_state")
  return
 end

 -- Track live target; freeze onto _lastPos if target dies or disappears mid-flight.
 local target = self._target
 if target and not target:IsNull() and target.IsAlive and target:IsAlive() then
  self._lastPos = target:GetAbsOrigin()
  self._goalPos = self:_clamp(self._lastPos)
  self._segGoalZ = self:_groundZ(me, self._goalPos.x, self._goalPos.y, self._goalPos.z)
 end

 local cur = me:GetAbsOrigin()
 local goal = self._goalPos or self._lastPos
 local dx = goal.x - cur.x
 local dy = goal.y - cur.y
 local dist2D = math.sqrt(dx * dx + dy * dy)
 local step = self._speed * math.max(0, tonumber(dt) or 0)

 if dist2D>0 and step>0 then
  local fraction=math.min(1,step/dist2D)
  local q=Vector(cur.x+dx*fraction,cur.y+dy*fraction,cur.z)
  local cross=require("winter.io_r7").crossing(cur,q,self._portalUsed)
  if cross then
   local used=self._portalUsed or {}
   used[cross.pair]=true
   local exit=self:_clamp(cross.dest)
   me:SetAbsOrigin(exit)
   self:_beginSegment(me,exit,target,self._lastPos)
   self._portalUsed=used
   self:_updateFxDir(exit,self._goalPos,self._speed)
   return
  end
 end

 if dist2D <= math.max(self._arrivalDist, step) then
  local landPos = self:_groundPos(me, goal)
  me:SetAbsOrigin(landPos)
  local hitPos = self._lastPos or landPos
  local ctx = self._ctx
  local ok, nextTarget, nextPos = false, nil, nil
  if ctx and ctx.onArrive then
   ok, nextTarget, nextPos = pcall(ctx.onArrive, hitPos, target, self)
  end
  if not ok then
   self:_abort("arrive_error")
   return
  end
  if nextTarget and nextTarget ~= me and not nextTarget:IsNull() and nextTarget.IsAlive and nextTarget:IsAlive() then
   if not self:_isValidState(me) then
    self:_abort("invalid_after_arrive")
    return
   end
   if not self:_beginSegment(me, landPos, nextTarget, nextPos) then
    self:_finish("no_next_pos")
    return
   end
   self:_updateFxDir(landPos, self._goalPos, self._speed)
   return
  end
  self:_finish("complete")
  return
 end

 local inv = 1 / dist2D
 local nx, ny = dx * inv, dy * inv
 local nextRaw = Vector(cur.x + nx * step, cur.y + ny * step, cur.z)
 local nextClamped = self:_clamp(nextRaw)
 nextClamped.z = cur.z
 if me.SetForwardVector then
  me:SetForwardVector(Vector(nx, ny, 0))
 end
 me:SetAbsOrigin(nextClamped)
 self:_updateFxDir(nextClamped, goal, self._speed)
end

function M:UpdateVerticalMotion(me, dt)
 if not IsServer() or self._finished then return end
 if GameRules and GameRules.IsGamePaused and GameRules:IsGamePaused() then return end
 if not self:_isValidState(me) then
  self:_abort("invalid_state")
  return
 end
 local cur = me:GetAbsOrigin()
 local goal = self._goalPos or self._lastPos
 if not goal then return end
 local dx = goal.x - cur.x
 local dy = goal.y - cur.y
 local rem = math.sqrt(dx * dx + dy * dy)
 local total = math.max(1, self._segTotalDist or 1)
 local prog = 1 - math.max(0, math.min(1, rem / total))
 local interpZ = (self._segStartZ or cur.z) + ((self._segGoalZ or cur.z) - (self._segStartZ or cur.z)) * prog
 local groundZ = self:_groundZ(me, cur.x, cur.y, interpZ)
 local arc = 4 * self._arcHeight * prog * (1 - prog)
 me:SetAbsOrigin(Vector(cur.x, cur.y, math.max(interpZ, groundZ) + arc))
end

function M:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_abort("h_interrupted")
end

function M:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_abort("v_interrupted")
end

function M:OnDestroy()
 if not IsServer() then return end
 self:_cleanup("destroy")
end
