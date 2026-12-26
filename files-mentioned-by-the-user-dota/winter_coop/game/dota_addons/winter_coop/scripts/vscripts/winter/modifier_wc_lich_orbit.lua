-- Client-VM safe Horizontal Motion Controller for Lich native orbital Chain Frost (R7/Pkg5).
-- ZERO require() calls; all server logic guarded by `if not IsServer() then return end`.
-- Uses only verified Valve modifier API (tools/schemas/dota_modifier_api.json).

modifier_wc_lich_orbit = class({})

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

function modifier_wc_lich_orbit:IsHidden() return true end
function modifier_wc_lich_orbit:IsDebuff() return false end
function modifier_wc_lich_orbit:IsPurgable() return false end
function modifier_wc_lich_orbit:RemoveOnDeath() return true end

function modifier_wc_lich_orbit:OnCreated(kv)
 if not IsServer() then return end
 self._orbitRadius = tonumber(kv and kv.radius) or 155
 self._rotation = tonumber(kv and kv.rotation) or 3
 self._center = Vector(
  tonumber(kv and kv.center_x) or 0,
  tonumber(kv and kv.center_y) or 0,
  tonumber(kv and kv.center_z) or 0
 )
 self._angle = 0
 self._stopped = false
 self._stopReason = nil
 self._interrupted = false
 self._motionActive = false
 self._motionRejected = false
 self._state = nil
 self._onFinish = nil
 if self.ApplyHorizontalMotionController then
  local ok = self:ApplyHorizontalMotionController()
  if ok == false then
   self._motionRejected = true
   self._interrupted = true
   self._stopReason = "motion_controller_rejected"
   if self.Destroy then self:Destroy() end
   return
  end
  self._motionActive = (ok == true)
 end
end

function modifier_wc_lich_orbit:BindState(state, onFinish)
 if not IsServer() then return end
 self._state = state
 self._onFinish = onFinish
 if state then
  if state.orbitRadius then self._orbitRadius = state.orbitRadius end
  if state.rotation then self._rotation = state.rotation end
  if state.lastCenter then self._center = state.lastCenter end
 end
end

function modifier_wc_lich_orbit:_finish(reason)
 if self._stopped then return end
 self._stopReason = self._stopReason or reason or "ended"
 if self.Destroy then
  self:Destroy()
 end
end

function modifier_wc_lich_orbit:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if self._stopped then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self:_finish("dead_or_invalid")
  return
 end
 local stepDt = math.max(0, math.min(0.08, tonumber(dt) or 0))
 local s = self._state
 if not s then
  -- Standalone fallback for direct motion-controller tests without bound wcOrbit state.
  self._angle = (self._angle or 0) + (self._rotation or 3) * stepDt
  local c = self._center or me:GetAbsOrigin()
  local r = self._orbitRadius or 155
  local p = Vector(c.x + math.cos(self._angle) * r, c.y + math.sin(self._angle) * r, c.z or 0)
  me:SetAbsOrigin(p)
  return
 end
 if me.wcOrbit ~= s then
  self:_finish("stale_state")
  return
 end
 if s.stepMotion then
  local t = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
  local keepGoing = s.stepMotion(stepDt, t)
  if keepGoing == false then
   self:_finish(s.stopReason or "orbit_complete")
  end
  return
 end
 local center = s.lastCenter or self._center or me:GetAbsOrigin()
 self._angle = (self._angle or 0) + (self._rotation or 3) * stepDt
 local r = self._orbitRadius or 155
 local p = Vector(center.x + math.cos(self._angle) * r, center.y + math.sin(self._angle) * r, center.z or 0)
 me:SetAbsOrigin(p)
end

function modifier_wc_lich_orbit:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 if self._stopped then return end
 self._interrupted = true
 self._stopReason = "interrupted"
 if self.Destroy then self:Destroy() end
end

function modifier_wc_lich_orbit:OnDestroy()
 if not IsServer() then return end
 local p = self:GetParent()
 if self._motionActive and p and (not p.IsNull or not p:IsNull()) and p.RemoveHorizontalMotionController then
  self._motionActive = false
  p:RemoveHorizontalMotionController(self)
 end
 if self._stopped then return end
 self._stopped = true
 local reason = self._stopReason or "destroy"
 local cb = self._onFinish
 local interrupted = self._interrupted or reason == "interrupted"
 self._onFinish = nil
 self._state = nil
 if cb then
  cb(p, reason)
 elseif p and (not p.IsNull or not p:IsNull()) then
  if p.RemoveNoDraw then p:RemoveNoDraw() end
  if p.StopSound then p:StopSound("Hero_Lich.ChainFrostLoop") end
  if canSettleClearSpace(p, interrupted) and FindClearSpaceForUnit and GetGroundPosition then
   FindClearSpaceForUnit(p, GetGroundPosition(p:GetAbsOrigin(), p), true)
  end
 end
end
