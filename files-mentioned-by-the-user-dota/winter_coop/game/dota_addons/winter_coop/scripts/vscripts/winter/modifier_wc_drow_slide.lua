-- Client-VM safe Horizontal Motion Controller for Drow Ranger Backwards Sliding Multishot (R7/Pkg5).
-- ZERO require() calls; all server logic guarded by `if not IsServer() then return end`.
-- Uses only verified Valve modifier API (tools/schemas/dota_modifier_api.json).
-- NOTE (L3): Exact modifier name `modifier_drow_ranger_multishot` is UNVERIFIED_IN_LOCAL_CATALOG.

modifier_wc_drow_slide = class({})

function modifier_wc_drow_slide:IsHidden() return true end
function modifier_wc_drow_slide:IsDebuff() return false end
function modifier_wc_drow_slide:IsPurgable() return false end
function modifier_wc_drow_slide:RemoveOnDeath() return true end
function modifier_wc_drow_slide:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end
-- Smooth cursor-steered facing: do NOT apply MODIFIER_PROPERTY_DISABLE_TURNING (fights SetForwardVector).
function modifier_wc_drow_slide:DeclareFunctions()
 return {}
end

local function flatNorm(v)
 if not v then return nil end
 local x = tonumber(v.x) or 0
 local y = tonumber(v.y) or 0
 local len = math.sqrt(x * x + y * y)
 if len <= 1e-3 then return nil end
 return Vector(x / len, y / len, 0)
end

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

local function isChannelOrMultishot(me)
 if not me or (me.IsNull and me:IsNull()) then return false end
 local ch = (me.IsChanneling and me:IsChanneling()) and true or false
 local hasMod = (me.HasModifier and me:HasModifier("modifier_drow_ranger_multishot")) and true or false
 return ch or hasMod
end

local function safeStep(me, cur, desired)
 local dx = desired.x - cur.x
 local dy = desired.y - cur.y
 local dist = math.sqrt(dx * dx + dy * dy)
 if dist <= 1e-4 then return cur end
 local steps = math.max(1, math.ceil(dist / 32))
 local last = cur
 for i = 1, steps do
  local frac = i / steps
  local probe = Vector(cur.x + dx * frac, cur.y + dy * frac, cur.z)
  if GetGroundPosition then
   probe = GetGroundPosition(probe, me)
  end
  local blocked = false
  local bounds = me and me.wcArenaBounds
  if bounds then
   if (bounds.minX and probe.x < bounds.minX) or (bounds.maxX and probe.x > bounds.maxX)
    or (bounds.minY and probe.y < bounds.minY) or (bounds.maxY and probe.y > bounds.maxY) then
    blocked = true
   end
  end
  if not blocked and GridNav then
   if GridNav.IsTraversable and not GridNav:IsTraversable(probe) then blocked = true end
   if GridNav.IsBlocked and GridNav:IsBlocked(probe) then blocked = true end
  end
  if not blocked and math.abs((probe.z or 0) - (last.z or 0)) <= 110 then
   last = probe
  else
   break
  end
 end
 return last
end

function modifier_wc_drow_slide:OnCreated(kv)
 if not IsServer() then return end
 self._bonusSpeed = tonumber(kv and kv.bonus_speed) or 150
 self._duration = tonumber(kv and kv.duration) or 1.75
 local dir = nil
 if kv and (kv.dir_x ~= nil or kv.dir_y ~= nil) then
  dir = flatNorm(Vector(tonumber(kv.dir_x) or 0, tonumber(kv.dir_y) or 0, 0))
 end
 if not dir then
  local p = self:GetParent()
  local fwd = p and p.GetForwardVector and flatNorm(p:GetForwardVector()) or nil
  if fwd then dir = Vector(-fwd.x, -fwd.y, 0) end
 end
 self._slideDir = dir or Vector(-1, 0, 0)
 self._customMultishot = (tonumber(kv and kv.custom_multishot) == 1)
 self._sawChannel = false
 self._stopped = false
 self._stopReason = nil
 self._superseded = false
 self._interrupted = false
 self._motionActive = false
 self._motionRejected = false
 self._state = nil
 self._onStop = nil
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

function modifier_wc_drow_slide:BindState(state, onStop)
 if not IsServer() then return end
 self._state = state
 self._onStop = onStop
 if state and state.slideDir then
  local d = flatNorm(state.slideDir)
  if d then self._slideDir = d end
 end
end

function modifier_wc_drow_slide:SetSlideDir(dir)
 if not IsServer() then return end
 local d = flatNorm(dir)
 if d then
  self._slideDir = d
  if self._state then
   self._state.slideDir = d
  end
 end
end

function modifier_wc_drow_slide:_finish(reason)
 if self._stopped then return end
 self._stopReason = self._stopReason or reason or "ended"
 if self.Destroy then
  self:Destroy()
 end
end

function modifier_wc_drow_slide:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if self._stopped then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self:_finish("dead_or_invalid")
  return
 end
 if self._state and (self._state.cleaned or not self._state.active) then
  self:_finish("state_inactive")
  return
 end
 if (me.IsStunned and me:IsStunned()) then
  self:_finish("stunned")
  return
 end
 if (me.IsRooted and me:IsRooted()) then
  self:_finish("rooted")
  return
 end
 if (me.IsSilenced and me:IsSilenced()) then
  self:_finish("silenced")
  return
 end
 if (me.IsHexed and me:IsHexed()) then
  self:_finish("hexed")
  return
 end
 local chNow = isChannelOrMultishot(me)
 if chNow then
  self._sawChannel = true
 end
 if self._customMultishot then
  if self._sawChannel and not chNow then
   self:_finish("channel_ended")
   return
  end
 elseif not chNow then
  self:_finish("channel_ended")
  return
 end
 local stepDt = math.max(0, math.min(0.08, tonumber(dt) or 0))
 if stepDt <= 0 then return end
 local aimPos = me.wcDrowAim and me.wcDrowAim.targetPos or nil
 local liveAim = aimPos and flatNorm(Vector(aimPos.x - me:GetAbsOrigin().x, aimPos.y - me:GetAbsOrigin().y, 0)) or nil
 if liveAim then
  self._slideDir = Vector(-liveAim.x, -liveAim.y, 0)
  if me.SetForwardVector then me:SetForwardVector(liveAim) end
 else
  local liveFwd = me.GetForwardVector and flatNorm(me:GetForwardVector()) or nil
  if liveFwd then
   self._slideDir = Vector(-liveFwd.x, -liveFwd.y, 0)
  end
 end
 if self._state then
  self._state.slideDir = self._slideDir
 end
 local baseSpeed = (me.GetIdealSpeed and me:GetIdealSpeed()) or 320
 local speed = baseSpeed + (self._bonusSpeed or 150)
 local cur = me:GetAbsOrigin()
 local desired = Vector(
  cur.x + self._slideDir.x * speed * stepDt,
  cur.y + self._slideDir.y * speed * stepDt,
  cur.z
 )
 local nextPos = safeStep(me, cur, desired)
 me:SetAbsOrigin(nextPos)
end

function modifier_wc_drow_slide:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 if self._stopped then return end
 self._interrupted = true
 self._stopReason = "interrupted"
 if self.Destroy then self:Destroy() end
end

function modifier_wc_drow_slide:OnDestroy()
 if not IsServer() then return end
 local p = self:GetParent()
 if self._motionActive and p and (not p.IsNull or not p:IsNull()) and p.RemoveHorizontalMotionController then
  self._motionActive = false
  p:RemoveHorizontalMotionController(self)
 end
 if self._stopped then return end
 self._stopped = true
 local reason = self._stopReason or "destroy"
 local cb = self._onStop
 local superseded = self._superseded
 local interrupted = self._interrupted or reason == "interrupted"
 self._onStop = nil
 self._state = nil
 if cb then
  cb(superseded, reason)
 elseif not superseded and canSettleClearSpace(p, interrupted) then
  if FindClearSpaceForUnit and GetGroundPosition then
   FindClearSpaceForUnit(p, GetGroundPosition(p:GetAbsOrigin(), p), true)
  end
 end
end
