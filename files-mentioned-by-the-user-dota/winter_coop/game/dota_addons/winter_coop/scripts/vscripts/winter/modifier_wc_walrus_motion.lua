-- Client-VM safe runtime modifiers for Brewmaster R7 Thunder Clap (KB §17.3.16).
-- ZERO top-level require() calls or enum reads; server-only ArenaCfg lookup inside IsServer() guards.
--   modifier_wc_walrus_launch (LUA_MODIFIER_MOTION_VERTICAL): enemy vertical parabolic launch + 360 pitch flip, NO ice/crit.
--   modifier_wc_walrus_kick   (LUA_MODIFIER_MOTION_BOTH): Brewmaster self-knockback arc (~750u) clamped by GridNav + ArenaCfg.

local function getArenaCfg()
 if not IsServer() then return nil end
 local ok, mod = pcall(require, "winter.arena_cfg")
 if ok and type(mod) == "table" then return mod end
 return nil
end

local function clampPoint(pos)
 local ArenaCfg = getArenaCfg()
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  return ArenaCfg.clampPointToCourt(Vector(0, 0, 0), pos)
 end
 return pos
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

local function isGridBlocked(pos)
 if not GridNav then return false end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return true end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return true end
 return false
end

local function sweepClampedXY(me, curPos, targetPos)
 local clamped = clampPoint(targetPos)
 local dx = (clamped.x or 0) - (curPos.x or 0)
 local dy = (clamped.y or 0) - (curPos.y or 0)
 local dist = math.sqrt(dx * dx + dy * dy)
 local steps = math.max(1, math.ceil(dist / 32))
 local last = Vector(curPos.x or 0, curPos.y or 0, curPos.z or 0)
 for i = 1, steps do
  local f = i / steps
  local cand = clampPoint(Vector((curPos.x or 0) + dx * f, (curPos.y or 0) + dy * f, curPos.z or 0))
  local gp = (GetGroundPosition and GetGroundPosition(cand, me)) or cand
  if isGridBlocked(gp) then
   return last, true
  end
  last = gp
 end
 return last, false
end

-- =========================================================================
-- modifier_wc_walrus_launch: Enemy vertical launch (0.75s, 380u, 360 pitch flip)
-- =========================================================================
modifier_wc_walrus_launch = class({})

function modifier_wc_walrus_launch:IsHidden() return true end
function modifier_wc_walrus_launch:IsDebuff() return true end
function modifier_wc_walrus_launch:IsPurgable() return false end
function modifier_wc_walrus_launch:IsStunDebuff() return true end
function modifier_wc_walrus_launch:RemoveOnDeath() return true end

function modifier_wc_walrus_launch:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function modifier_wc_walrus_launch:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_walrus_launch:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

function modifier_wc_walrus_launch:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.75)
 self.height = math.max(0, tonumber(kv and kv.height) or 380)
 self.elapsed = 0
 self.restored = false
 self._vActive = false
 self._interrupted = false
 if not self.parent or self.parent:IsNull() then
  self.restored = true
  self:Destroy()
  return
 end
 local p = self.parent:GetAbsOrigin()
 self.baseZ = (GetGroundHeight and GetGroundHeight(p, self.parent)) or p.z or 0
 local ang = self.parent.GetAnglesAsVector and self.parent:GetAnglesAsVector() or nil
 self.baseYaw = ang and ang.y or 0
 if self.ApplyVerticalMotionController then
  local okV = self:ApplyVerticalMotionController()
  if okV == false then
   local uname = self.parent.GetUnitName and self.parent:GetUnitName() or tostring(self.parent)
   print("[WC][Brewmaster] ApplyVerticalMotionController rejected on " .. tostring(uname))
   self._interrupted = true
   self:_restore()
   self:Destroy()
   return
  end
  self._vActive = (okV == true)
 end
end

function modifier_wc_walrus_launch:_restore()
 if not IsServer() or self.restored then return end
 self.restored = true
 local me = self.parent or self:GetParent()
 if not me or me:IsNull() then return end
 if self._vActive and me.RemoveVerticalMotionController then
  self._vActive = false
  me:RemoveVerticalMotionController(self)
 end
 if me.SetAngles then
  me:SetAngles(0, self.baseYaw or 0, 0)
 end
 if canSettleClearSpace(me, self._interrupted) then
  local cur = me:GetAbsOrigin()
  local gp = (GetGroundPosition and GetGroundPosition(cur, me)) or Vector(cur.x, cur.y, self.baseZ or cur.z or 0)
  if FindClearSpaceForUnit then
   FindClearSpaceForUnit(me, gp, true)
  else
   me:SetAbsOrigin(gp)
  end
 end
end

function modifier_wc_walrus_launch:UpdateVerticalMotion(me, dt)
 if not IsServer() then return end
 if self.restored then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:_restore()
  self:Destroy()
  return
 end
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local t = math.max(0, math.min(1, self.elapsed / self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.baseZ or cur.z or 0
 local z = groundZ + 4 * self.height * t * (1 - t)
 me:SetAbsOrigin(Vector(cur.x, cur.y, z))
 if me.SetAngles then
  me:SetAngles(t * 360, self.baseYaw or 0, 0)
 end
 if t >= 1 then
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_walrus_launch:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_walrus_launch:OnDestroy()
 if not IsServer() then return end
 self:_restore()
end

-- =========================================================================
-- modifier_wc_walrus_kick: Brewmaster self-knockback arc (0.60s, 750u, 180u)
-- =========================================================================
modifier_wc_walrus_kick = class({})

function modifier_wc_walrus_kick:IsHidden() return true end
function modifier_wc_walrus_kick:IsDebuff() return false end
function modifier_wc_walrus_kick:IsPurgable() return false end
function modifier_wc_walrus_kick:RemoveOnDeath() return true end

function modifier_wc_walrus_kick:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function modifier_wc_walrus_kick:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_walrus_kick:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
 }
end

function modifier_wc_walrus_kick:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.60)
 self.distance = math.max(0, tonumber(kv and kv.distance) or 750)
 self.height = math.max(0, tonumber(kv and kv.height) or 180)
 self.hElapsed = 0
 self.vElapsed = 0
 self.blocked = false
 self.restored = false
 self._hActive = false
 self._vActive = false
 self._interrupted = false
 if not self.parent or self.parent:IsNull() then
  self.restored = true
  self:Destroy()
  return
 end
 local p = self.parent:GetAbsOrigin()
 self.startPos = Vector(p.x, p.y, p.z)
 self.lastGroundPos = clampPoint(Vector(p.x, p.y, p.z))
 self.baseZ = (GetGroundHeight and GetGroundHeight(p, self.parent)) or p.z or 0
 local ang = self.parent.GetAnglesAsVector and self.parent:GetAnglesAsVector() or nil
 self.baseYaw = ang and ang.y or 0

 local dx = tonumber(kv and kv.dir_x) or 0
 local dy = tonumber(kv and kv.dir_y) or 0
 local dlen = math.sqrt(dx * dx + dy * dy)
 if dlen < 1e-4 then
  local fwd = self.parent.GetForwardVector and self.parent:GetForwardVector() or Vector(1, 0, 0)
  dx, dy = -(fwd.x or 1), -(fwd.y or 0)
  dlen = math.sqrt(dx * dx + dy * dy)
 end
 if dlen < 1e-4 then
  dx, dy = -1, 0
 else
  dx, dy = dx / dlen, dy / dlen
 end
 self.dirX = dx
 self.dirY = dy

 if self.ApplyHorizontalMotionController then
  local okH = self:ApplyHorizontalMotionController()
  if okH == false then
   local uname = self.parent.GetUnitName and self.parent:GetUnitName() or tostring(self.parent)
   print("[WC][Brewmaster] ApplyHorizontalMotionController rejected on " .. tostring(uname))
   self._interrupted = true
   self:_restore()
   self:Destroy()
   return
  end
  self._hActive = (okH == true)
 end
 if self.ApplyVerticalMotionController then
  local okV = self:ApplyVerticalMotionController()
  if okV == false then
   local uname = self.parent.GetUnitName and self.parent:GetUnitName() or tostring(self.parent)
   print("[WC][Brewmaster] ApplyVerticalMotionController rejected on " .. tostring(uname))
   self._interrupted = true
   self:_restore()
   self:Destroy()
   return
  end
  self._vActive = (okV == true)
 end
end

function modifier_wc_walrus_kick:_restore()
 if not IsServer() or self.restored then return end
 self.restored = true
 local me = self.parent or self:GetParent()
 if not me or me:IsNull() then return end
 if self._hActive and me.RemoveHorizontalMotionController then
  self._hActive = false
  me:RemoveHorizontalMotionController(self)
 end
 if self._vActive and me.RemoveVerticalMotionController then
  self._vActive = false
  me:RemoveVerticalMotionController(self)
 end
 if me.SetAngles then
  me:SetAngles(0, self.baseYaw or 0, 0)
 end
 if canSettleClearSpace(me, self._interrupted) then
  local cur = me:GetAbsOrigin()
  local clamped = clampPoint(cur)
  local gp = (GetGroundPosition and GetGroundPosition(clamped, me)) or Vector(clamped.x, clamped.y, self.baseZ or clamped.z or 0)
  if isGridBlocked(gp) and self.lastGroundPos then
   gp = self.lastGroundPos
  end
  if FindClearSpaceForUnit then
   FindClearSpaceForUnit(me, gp, true)
  else
   me:SetAbsOrigin(gp)
  end
 end
end

function modifier_wc_walrus_kick:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if self.restored then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:_restore()
  self:Destroy()
  return
 end
 self.hElapsed = self.hElapsed + math.max(0, tonumber(dt) or 0)
 local t = math.max(0, math.min(1, self.hElapsed / self.duration))
 local cur = me:GetAbsOrigin()
 if not self.blocked then
  local desired = Vector(self.startPos.x + self.dirX * self.distance * t, self.startPos.y + self.dirY * self.distance * t, cur.z)
  local safeXY, hitBlock = sweepClampedXY(me, cur, desired)
  if hitBlock then
   self.blocked = true
  end
  self.lastGroundPos = safeXY
  me:SetAbsOrigin(Vector(safeXY.x, safeXY.y, cur.z))
 end
 if t >= 1 and self.vElapsed >= self.duration then
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_walrus_kick:UpdateVerticalMotion(me, dt)
 if not IsServer() then return end
 if self.restored then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:_restore()
  self:Destroy()
  return
 end
 self.vElapsed = self.vElapsed + math.max(0, tonumber(dt) or 0)
 local t = math.max(0, math.min(1, self.vElapsed / self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.baseZ or cur.z or 0
 local z = groundZ + 4 * self.height * t * (1 - t)
 me:SetAbsOrigin(Vector(cur.x, cur.y, z))
 if me.SetAngles then
  me:SetAngles(t * 360, (self.baseYaw or 0) + t * 180, 0)
 end
 if t >= 1 and self.hElapsed >= self.duration then
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_walrus_kick:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_walrus_kick:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_walrus_kick:OnDestroy()
 if not IsServer() then return end
 self:_restore()
end
