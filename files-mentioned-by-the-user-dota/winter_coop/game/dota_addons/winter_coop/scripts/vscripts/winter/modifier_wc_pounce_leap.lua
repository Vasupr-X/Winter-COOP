-- Client-VM safe Lua modifier implementing smooth parabolic Predator Pounce motion
-- via native Dota 2 horizontal + vertical motion controllers (LUA_MODIFIER_MOTION_BOTH).
-- Zero require() calls; no Valve enum constants evaluated at module load time.

modifier_wc_pounce_leap = class({})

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

function modifier_wc_pounce_leap:IsHidden() return true end
function modifier_wc_pounce_leap:IsDebuff() return false end
function modifier_wc_pounce_leap:IsPurgable() return false end
function modifier_wc_pounce_leap:IsStunDebuff() return false end
function modifier_wc_pounce_leap:RemoveOnDeath() return true end

function modifier_wc_pounce_leap:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
 }
end

function modifier_wc_pounce_leap:OnCreated(kv)
 if not IsServer() then return end
 kv = kv or {}
 local parent = self:GetParent()
 local origin = (parent and parent.GetAbsOrigin and parent:GetAbsOrigin()) or Vector(0, 0, 0)
 local sx = tonumber(kv.start_x) or origin.x or 0
 local sy = tonumber(kv.start_y) or origin.y or 0
 local sz = tonumber(kv.start_z) or origin.z or 0
 local gx = tonumber(kv.goal_x) or sx
 local gy = tonumber(kv.goal_y) or sy
 local gz = tonumber(kv.goal_z) or sz

 self.startPos = Vector(sx, sy, sz)
 self.goalPos = Vector(gx, gy, gz)
 self.duration = math.max(0.05, tonumber(kv.leap_duration) or tonumber(kv.duration) or 0.35)
 self.arcHeight = math.max(0, tonumber(kv.arc_height) or 130)
 self.landingOffset = tonumber(kv.landing_offset) or 95
 self.maxRange = tonumber(kv.max_range) or 760
 self.token = kv.token
 self.elapsed = 0
 self.arrived = false
 self.interrupted = false
 self._interrupted = false
 self.cleaned = false
 self.hApplied = false
 self.vApplied = false
 self._hTicked = false

 if self.ApplyHorizontalMotionController then
  local okH = self:ApplyHorizontalMotionController()
  if okH == false then
   self.interrupted = true
   self._interrupted = true
   if self.Destroy then self:Destroy() end
   return
  end
  self.hApplied = true
 end

 if self.ApplyVerticalMotionController then
  local okV = self:ApplyVerticalMotionController()
  if okV == false then
   self.interrupted = true
   self._interrupted = true
   if self.Destroy then self:Destroy() end
   return
  end
  self.vApplied = true
 end
end

function modifier_wc_pounce_leap:_isValidLeaper(me)
 if not me or (me.IsNull and me:IsNull()) then return false end
 if me.IsAlive and not me:IsAlive() then return false end
 if self.token ~= nil and me.wcPounceToken ~= self.token then return false end
 if (me.IsStunned and me:IsStunned()) or (me.IsHexed and me:IsHexed()) then return false end
 return true
end

function modifier_wc_pounce_leap:_updateTargetGoal(me)
 local target = self.wcTarget
 if not target or (target.IsNull and target:IsNull()) then return end
 if target.IsAlive and not target:IsAlive() then return end
 if target.IsOutOfGame and target:IsOutOfGame() then return end
 if not target.GetAbsOrigin then return end
 local tp = target:GetAbsOrigin()
 local dVec = tp - self.startPos
 dVec.z = 0
 local len = dVec:Length2D()
 if len <= 1 or len > (self.maxRange + self.landingOffset + 250) then return end
 local nDir = dVec:Normalized()
 local candidateGoal = tp - nDir * self.landingOffset
 local deltaGoal = candidateGoal - self.goalPos
 deltaGoal.z = 0
 if deltaGoal:Length2D() > 24 then
  if self.wcSafeFn then
   candidateGoal = self.wcSafeFn(self.startPos, candidateGoal)
  end
  self.goalPos = candidateGoal
  if me.SetForwardVector then me:SetForwardVector(nDir) end
 end
end

function modifier_wc_pounce_leap:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not self:_isValidLeaper(me) then
  self.interrupted = true
  self._interrupted = true
  if self.Destroy then self:Destroy() end
  return
 end
 self._hTicked = true
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 self:_updateTargetGoal(me)
 local f = math.min(1, self.elapsed / math.max(0.05, self.duration))
 local nx = self.startPos.x + (self.goalPos.x - self.startPos.x) * f
 local ny = self.startPos.y + (self.goalPos.y - self.startPos.y) * f
 local cur = me:GetAbsOrigin()
 me:SetAbsOrigin(Vector(nx, ny, cur.z or 0))
 if f >= 1 and not self.arrived then
  self.arrived = true
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_pounce_leap:UpdateVerticalMotion(me, dt)
 if not IsServer() then return end
 if not self:_isValidLeaper(me) then
  self.interrupted = true
  self._interrupted = true
  if self.Destroy then self:Destroy() end
  return
 end
 if not self.hApplied and not self._hTicked then
  self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 end
 local f = math.min(1, self.elapsed / math.max(0.05, self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or (self.startPos.z or 0)
 local arcZ = 4 * self.arcHeight * f * (1 - f)
 me:SetAbsOrigin(Vector(cur.x, cur.y, groundZ + arcZ))
 if not self._hTicked and f >= 1 and not self.arrived then
  self.arrived = true
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_pounce_leap:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self.interrupted = true
 self._interrupted = true
 if self.Destroy then self:Destroy() end
end

function modifier_wc_pounce_leap:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self.interrupted = true
 self._interrupted = true
 if self.Destroy then self:Destroy() end
end

function modifier_wc_pounce_leap:OnDestroy()
 if not IsServer() or self.cleaned then return end
 self.cleaned = true
 local me = self:GetParent()
 local cb = self.wcOnLand
 self.wcOnLand = nil
 self.wcTarget = nil
 self.wcSafeFn = nil
 if me and (not me.IsNull or not me:IsNull()) then
  if self.hApplied and me.RemoveHorizontalMotionController then
   self.hApplied = false
   me:RemoveHorizontalMotionController(self)
  end
  if self.vApplied and me.RemoveVerticalMotionController then
   self.vApplied = false
   me:RemoveVerticalMotionController(self)
  end
  if self.wcLeapAct and me.FadeGesture then
   me:FadeGesture(self.wcLeapAct)
  end
  local wasInterrupted = self.interrupted or self._interrupted
  if canSettleClearSpace(me, wasInterrupted) and FindClearSpaceForUnit and me.GetAbsOrigin then
   local pos = me:GetAbsOrigin()
   local landPos = (GetGroundPosition and GetGroundPosition(pos, me)) or pos
   FindClearSpaceForUnit(me, landPos, true)
  end
  local tokenValid = (self.token == nil) or (me.wcPounceToken == self.token)
  if cb and tokenValid then
   cb(self.arrived == true and not wasInterrupted)
  end
 end
end
