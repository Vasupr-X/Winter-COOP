-- Client-VM safe Horizontal Motion Controller for Captain Tiny frontal slam knockback (§2.3.4 / Pkg5 §20.3).
-- STRICTLY ZERO require() calls; arena bounds & target parameters passed via AddNewModifier kv.
-- Uses only verified Valve modifier API callbacks (tools/schemas/dota_modifier_api.json).

local function clampCourt(x, y, cx, cy, lim)
 local clampedX = math.max(cx - lim, math.min(cx + lim, x))
 local clampedY = math.max(cy - lim, math.min(cy + lim, y))
 return clampedX, clampedY
end

local function isWalkable(pos)
 if not GridNav then return true end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return false end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return false end
 return true
end

local function snapGround(pos, unit)
 if GetGroundHeight then
  pos.z = GetGroundHeight(pos, unit)
 end
 return pos
end

local function releaseHorizontal(mod, parent)
 if IsServer() and mod.ownsMotion then
  mod.ownsMotion = false
  if parent and (not parent.IsNull or not parent:IsNull()) and parent.RemoveHorizontalMotionController then
   parent:RemoveHorizontalMotionController(mod)
  end
 end
end

local function canClearSpace(mod, unit)
 if not unit or (unit.IsNull and unit:IsNull()) then return false end
 if unit.IsAlive and not unit:IsAlive() then return false end
 if mod and mod._interrupted then return false end
 if unit.HasModifier then
  if unit:HasModifier("modifier_pudge_meat_hook") or unit:HasModifier("modifier_wc_flight") then
   return false
  end
 end
 if unit.IsCurrentlyHorizontalMotionControlled and unit:IsCurrentlyHorizontalMotionControlled() then
  return false
 end
 return FindClearSpaceForUnit ~= nil
end

modifier_wc_tiny_knockback = class({})

function modifier_wc_tiny_knockback:IsHidden() return true end
function modifier_wc_tiny_knockback:IsDebuff() return true end
function modifier_wc_tiny_knockback:IsPurgable() return false end
function modifier_wc_tiny_knockback:RemoveOnDeath() return true end

function modifier_wc_tiny_knockback:OnCreated(kv)
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or (parent.IsNull and parent:IsNull()) then return end

 local dx = tonumber(kv and kv.dir_x) or 1
 local dy = tonumber(kv and kv.dir_y) or 0
 local len = math.sqrt(dx * dx + dy * dy)
 if len > 1e-3 then
  dx, dy = dx / len, dy / len
 else
  dx, dy = 1, 0
 end

 self.distance = math.max(0, tonumber(kv and kv.distance) or 280)
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.35)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
 self.startPos = parent:GetAbsOrigin()
 self.startZ = self.startPos.z or 0

 local rawTx = (kv and kv.target_x ~= nil) and tonumber(kv.target_x) or (self.startPos.x + dx * self.distance)
 local rawTy = (kv and kv.target_y ~= nil) and tonumber(kv.target_y) or (self.startPos.y + dy * self.distance)
 local tx, ty = clampCourt(rawTx, rawTy, self.centerX, self.centerY, self.courtLimit)
 self.targetX = tx
 self.targetY = ty
 self.elapsed = 0
 self._finished = false
 self._interrupted = false

 if not self.ownsMotion and self.ApplyHorizontalMotionController then
  local ok = self:ApplyHorizontalMotionController()
  if ok == false then
   self.ownsMotion = false
   if self.Destroy then self:Destroy() end
   return
  end
  self.ownsMotion = (ok == true)
 end
end

function modifier_wc_tiny_knockback:OnRefresh(kv)
 if not IsServer() then return end
 self:OnCreated(kv)
end

function modifier_wc_tiny_knockback:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if self._finished then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  if self.Destroy then self:Destroy() end
  return
 end
 self.elapsed = (self.elapsed or 0) + math.max(0, tonumber(dt) or 0)
 local frac = math.min(1, self.elapsed / (self.duration or 0.35))
 -- Smooth ease-out slide: fast initial shove settling cleanly at clamped target.
 local eased = 1 - (1 - frac) * (1 - frac)
 local nx = (self.startPos.x or 0) + ((self.targetX or 0) - (self.startPos.x or 0)) * eased
 local ny = (self.startPos.y or 0) + ((self.targetY or 0) - (self.startPos.y or 0)) * eased
 nx, ny = clampCourt(nx, ny, self.centerX or 0, self.centerY or 0, self.courtLimit or 2780)
 local nextPos = Vector(nx, ny, self.startZ or 0)
 if not isWalkable(nextPos) then
  if self.Destroy then self:Destroy() end
  return
 end
 snapGround(nextPos, me)
 me:SetAbsOrigin(nextPos)
 if frac >= 1 then
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_tiny_knockback:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self.ownsMotion = false
 self._interrupted = true
 if self.Destroy then self:Destroy() end
end

function modifier_wc_tiny_knockback:OnDestroy()
 if not IsServer() then return end
 if self._finished then return end
 self._finished = true
 local parent = self:GetParent()
 releaseHorizontal(self, parent)
 if canClearSpace(self, parent) then
  FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
 end
end
