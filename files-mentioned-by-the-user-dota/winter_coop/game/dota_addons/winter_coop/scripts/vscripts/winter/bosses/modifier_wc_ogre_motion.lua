-- Client-VM safe runtime motion controllers for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
-- STRICTLY ZERO require() calls, ZERO server-only globals, and ZERO top-level enum reads.
-- Arena bounds, timing, and FX/sound overrides are passed via AddNewModifier kv.
--   modifier_wc_ogre_leap_motion (LUA_MODIFIER_MOTION_BOTH): Brute slow parabolic jump + landing callback.
--   modifier_wc_ogre_push_motion (LUA_MODIFIER_MOTION_BOTH): Frost Push 400u knockback + micro-arc + landing frost burst.

local DEFAULT_PUSH_IMPACT_FX = "particles/units/heroes/hero_lich/lich_frost_nova.vpcf"
local DEFAULT_PUSH_IMPACT_SOUND = "Hero_Lich.ChainFrostImpact.Hero"

local function clampCourt(x, y, cx, cy, lim)
 local clampedX = math.max(cx - lim, math.min(cx + lim, x))
 local clampedY = math.max(cy - lim, math.min(cy + lim, y))
 return clampedX, clampedY
end

local function isGridBlocked(pos)
 if not GridNav then return false end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return true end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return true end
 return false
end

local function sweepClampedXY(me, curPos, desiredPos, cx, cy, lim)
 local tx, ty = clampCourt(desiredPos.x or 0, desiredPos.y or 0, cx, cy, lim)
 local sx, sy, sz = curPos.x or 0, curPos.y or 0, curPos.z or 0
 local dx, dy = tx - sx, ty - sy
 local dist = math.sqrt(dx * dx + dy * dy)
 local steps = math.max(1, math.ceil(dist / 32))
 local last = Vector(sx, sy, sz)
 local lastZ = (GetGroundHeight and GetGroundHeight(last, me)) or sz
 for i = 1, steps do
  local f = i / steps
  local cxp, cyp = clampCourt(sx + dx * f, sy + dy * f, cx, cy, lim)
  local cand = Vector(cxp, cyp, lastZ)
  local gp = (GetGroundPosition and GetGroundPosition(cand, me)) or cand
  if isGridBlocked(gp) or math.abs((gp.z or lastZ) - lastZ) > 110 then
   return last, true
  end
  last = gp
  lastZ = gp.z or lastZ
 end
 return last, false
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

local function releaseControllers(mod, me)
 if not IsServer() or not me or (me.IsNull and me:IsNull()) then return end
 if mod._hActive and me.RemoveHorizontalMotionController then
  mod._hActive = false
  me:RemoveHorizontalMotionController(mod)
 end
 if mod._vActive and me.RemoveVerticalMotionController then
  mod._vActive = false
  me:RemoveVerticalMotionController(mod)
 end
end

local function applyBothControllers(mod, tag)
 mod._hActive = false
 mod._vActive = false
 mod._rejected = false
 if mod.ApplyHorizontalMotionController then
  local okH = mod:ApplyHorizontalMotionController()
  if okH == false then
   local uname = (mod.parent and mod.parent.GetUnitName and mod.parent:GetUnitName()) or tostring(mod.parent)
   print("[WC][OgreDuo] " .. tag .. " ApplyHorizontalMotionController rejected on " .. tostring(uname))
   mod._rejected = true
   mod._interrupted = true
   return false
  end
  mod._hActive = (okH == true)
 end
 if mod.ApplyVerticalMotionController then
  local okV = mod:ApplyVerticalMotionController()
  if okV == false then
   local uname = (mod.parent and mod.parent.GetUnitName and mod.parent:GetUnitName()) or tostring(mod.parent)
   print("[WC][OgreDuo] " .. tag .. " ApplyVerticalMotionController rejected on " .. tostring(uname))
   mod._rejected = true
   mod._interrupted = true
   return false
  end
  mod._vActive = (okV == true)
 end
 return true
end

-- =========================================================================
-- 1. modifier_wc_ogre_leap_motion: Brute slow parabolic jump to target point
-- =========================================================================
modifier_wc_ogre_leap_motion = class({})

function modifier_wc_ogre_leap_motion:IsHidden() return true end
function modifier_wc_ogre_leap_motion:IsDebuff() return false end
function modifier_wc_ogre_leap_motion:IsPurgable() return false end
function modifier_wc_ogre_leap_motion:RemoveOnDeath() return true end

function modifier_wc_ogre_leap_motion:GetMotionPriority()
 return rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGH") or 3
end

function modifier_wc_ogre_leap_motion:DeclareFunctions()
 return { MODIFIER_PROPERTY_OVERRIDE_ANIMATION }
end

function modifier_wc_ogre_leap_motion:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_ogre_leap_motion:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
 }
end

function modifier_wc_ogre_leap_motion:OnCreated(kv)
 if not IsServer() then return end
 kv = kv or {}
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv.leap_duration) or tonumber(kv.duration) or 1.15)
 self.height = math.max(0, tonumber(kv.arc_height) or 340)
 self.centerX = tonumber(kv.center_x) or 0
 self.centerY = tonumber(kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv.court_limit) or 2440)
 self.elapsed = 0
 self.arrived = false
 self.cleaned = false
 self._interrupted = false
 self._rejected = false
 self._hActive = false
 self._vActive = false
 self._hTicked = false

 if not self.parent or (self.parent.IsNull and self.parent:IsNull()) then
  self.cleaned = true
  self._interrupted = true
  if self.Destroy then self:Destroy() end
  return
 end

 local p = self.parent:GetAbsOrigin()
 self.startPos = Vector(p.x or 0, p.y or 0, p.z or 0)
 local dx, dy = clampCourt(tonumber(kv.dest_x) or self.startPos.x, tonumber(kv.dest_y) or self.startPos.y, self.centerX, self.centerY, self.courtLimit)
 local dz = tonumber(kv.dest_z) or self.startPos.z
 self.destPos = Vector(dx, dy, dz)

 if not applyBothControllers(self, "leap") then
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_leap_motion:_finish()
 if not IsServer() or self.cleaned then return end
 self.cleaned = true
 local me = self.parent or self:GetParent()
 local cb = self.wcOnLand
 self.wcOnLand = nil
 releaseControllers(self, me)
 if me and (not me.IsNull or not me:IsNull()) then
  local wasInterrupted = self._interrupted or self._rejected
  if self.arrived and not wasInterrupted and canSettleClearSpace(me, wasInterrupted) then
   local landPos = (GetGroundPosition and GetGroundPosition(self.destPos, me)) or self.destPos
   if isGridBlocked(landPos) then
    landPos = (GetGroundPosition and GetGroundPosition(me:GetAbsOrigin(), me)) or self.startPos
   end
   if FindClearSpaceForUnit then
    FindClearSpaceForUnit(me, landPos, true)
   else
    me:SetAbsOrigin(landPos)
   end
  end
  if cb and not self._rejected then
   local okCb, errCb = pcall(cb, self.arrived == true and not wasInterrupted)
   if not okCb then
    print("[WC][OgreDuo] leap wcOnLand error: " .. tostring(errCb))
   end
  end
 end
end

function modifier_wc_ogre_leap_motion:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self.cleaned then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self._interrupted = true
  self:_finish()
  if self.Destroy then self:Destroy() end
  return
 end
 self._hTicked = true
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local f = math.max(0, math.min(1, self.elapsed / self.duration))
 local nx, ny = clampCourt(
  self.startPos.x + (self.destPos.x - self.startPos.x) * f,
  self.startPos.y + (self.destPos.y - self.startPos.y) * f,
  self.centerX, self.centerY, self.courtLimit
 )
 local cur = me:GetAbsOrigin()
 me:SetAbsOrigin(Vector(nx, ny, cur.z or self.startPos.z or 0))
 if f >= 1 and not self.arrived then
  self.arrived = true
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_leap_motion:UpdateVerticalMotion(me, dt)
 if not IsServer() or self.cleaned then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self._interrupted = true
  self:_finish()
  if self.Destroy then self:Destroy() end
  return
 end
 if not self._hActive and not self._hTicked then
  self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 end
 local f = math.max(0, math.min(1, self.elapsed / self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.startPos.z or cur.z or 0
 local z = groundZ + 4 * self.height * f * (1 - f)
 me:SetAbsOrigin(Vector(cur.x, cur.y, z))
 if not self._hTicked and f >= 1 and not self.arrived then
  self.arrived = true
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_leap_motion:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_finish()
 if self.Destroy then self:Destroy() end
end

function modifier_wc_ogre_leap_motion:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_finish()
 if self.Destroy then self:Destroy() end
end

function modifier_wc_ogre_leap_motion:OnDestroy()
 if not IsServer() then return end
 if not self.arrived then
  self._interrupted = true
 end
 self:_finish()
end

-- =========================================================================
-- 2. modifier_wc_ogre_push_motion: Frost Push smooth knockback + micro-arc
--    Clamped by GridNav + arena bounds; pops frost burst FX & sound on land.
-- =========================================================================
modifier_wc_ogre_push_motion = class({})

function modifier_wc_ogre_push_motion:IsHidden() return true end
function modifier_wc_ogre_push_motion:IsDebuff() return true end
function modifier_wc_ogre_push_motion:IsStunDebuff() return true end
function modifier_wc_ogre_push_motion:IsPurgable() return false end
function modifier_wc_ogre_push_motion:RemoveOnDeath() return true end

function modifier_wc_ogre_push_motion:GetMotionPriority()
 return rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_HIGH") or 3
end

function modifier_wc_ogre_push_motion:DeclareFunctions()
 return { MODIFIER_PROPERTY_OVERRIDE_ANIMATION }
end

function modifier_wc_ogre_push_motion:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_ogre_push_motion:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
 }
end

function modifier_wc_ogre_push_motion:_initParams(kv)
 kv = kv or {}
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv.push_duration) or tonumber(kv.duration) or 0.42)
 self.distance = math.max(0, tonumber(kv.distance) or 400)
 self.height = math.max(0, tonumber(kv.arc_height) or 95)
 self.centerX = tonumber(kv.center_x) or 0
 self.centerY = tonumber(kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv.court_limit) or 2440)
 self.impactFx = (type(kv.impact_fx) == "string" and kv.impact_fx ~= "") and kv.impact_fx or DEFAULT_PUSH_IMPACT_FX
 self.impactSound = (type(kv.impact_sound) == "string" and kv.impact_sound ~= "") and kv.impact_sound or DEFAULT_PUSH_IMPACT_SOUND
 self.impactRadius = math.max(60, tonumber(kv.impact_radius) or 140)
 local p = self.parent:GetAbsOrigin()
 self.startPos = Vector(p.x or 0, p.y or 0, p.z or 0)
 self.lastSafePos = Vector(p.x or 0, p.y or 0, p.z or 0)
 local dx = tonumber(kv.dir_x) or 1
 local dy = tonumber(kv.dir_y) or 0
 local len = math.sqrt(dx * dx + dy * dy)
 if len < 1e-4 then dx, dy = 1, 0 else dx, dy = dx / len, dy / len end
 self.dirX = dx
 self.dirY = dy
 self.elapsed = 0
 self.blocked = false
 self.arrived = false
 self._hTicked = false
end

function modifier_wc_ogre_push_motion:OnCreated(kv)
 if not IsServer() then return end
 self.cleaned = false
 self._interrupted = false
 self._rejected = false
 self._hActive = false
 self._vActive = false
 local parent = self:GetParent()
 if not parent or (parent.IsNull and parent:IsNull()) then
  self.cleaned = true
  self._interrupted = true
  if self.Destroy then self:Destroy() end
  return
 end
 self:_initParams(kv)
 if not applyBothControllers(self, "push") then
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_push_motion:OnRefresh(kv)
 if not IsServer() or self.cleaned then return end
 self:_initParams(kv)
end

function modifier_wc_ogre_push_motion:_playImpact(me)
 local pos = (me and me.GetAbsOrigin and me:GetAbsOrigin()) or self.lastSafePos
 if ParticleManager and self.impactFx then
  local fx = ParticleManager:CreateParticle(self.impactFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, pos)
  ParticleManager:SetParticleControl(fx, 1, Vector(self.impactRadius, self.impactRadius, self.impactRadius))
  ParticleManager:ReleaseParticleIndex(fx)
 end
 if self.impactSound then
  if me and me.EmitSound then
   me:EmitSound(self.impactSound)
  elseif EmitSoundOnLocationWithCaster then
   EmitSoundOnLocationWithCaster(pos, self.impactSound, self:GetCaster() or me)
  end
 end
end

function modifier_wc_ogre_push_motion:_finish()
 if not IsServer() or self.cleaned then return end
 self.cleaned = true
 local me = self.parent or self:GetParent()
 releaseControllers(self, me)
 if me and (not me.IsNull or not me:IsNull()) then
  local wasInterrupted = self._interrupted or self._rejected
  if self.arrived and not wasInterrupted and (not me.IsAlive or me:IsAlive()) then
   if canSettleClearSpace(me, wasInterrupted) then
    local cur = me:GetAbsOrigin()
    local cx, cy = clampCourt(cur.x or 0, cur.y or 0, self.centerX, self.centerY, self.courtLimit)
    local gp = (GetGroundPosition and GetGroundPosition(Vector(cx, cy, cur.z or 0), me)) or Vector(cx, cy, cur.z or 0)
    if isGridBlocked(gp) and self.lastSafePos then gp = self.lastSafePos end
    if FindClearSpaceForUnit then
     FindClearSpaceForUnit(me, gp, true)
    else
     me:SetAbsOrigin(gp)
    end
   end
   self:_playImpact(me)
  end
 end
end

function modifier_wc_ogre_push_motion:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self.cleaned then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self._interrupted = true
  self:_finish()
  if self.Destroy then self:Destroy() end
  return
 end
 self._hTicked = true
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local f = math.max(0, math.min(1, self.elapsed / self.duration))
 -- Ease-out knockback burst settling cleanly at 400u.
 local eased = 1 - (1 - f) * (1 - f)
 local cur = me:GetAbsOrigin()
 if not self.blocked then
  local desired = Vector(
   self.startPos.x + self.dirX * self.distance * eased,
   self.startPos.y + self.dirY * self.distance * eased,
   cur.z or self.startPos.z or 0
  )
  local safeXY, hitBlock = sweepClampedXY(me, cur, desired, self.centerX, self.centerY, self.courtLimit)
  if hitBlock then self.blocked = true end
  self.lastSafePos = safeXY
  me:SetAbsOrigin(Vector(safeXY.x, safeXY.y, cur.z or safeXY.z or 0))
 end
 if f >= 1 and not self.arrived then
  self.arrived = true
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_push_motion:UpdateVerticalMotion(me, dt)
 if not IsServer() or self.cleaned then return end
 if not me or (me.IsNull and me:IsNull()) or (me.IsAlive and not me:IsAlive()) then
  self._interrupted = true
  self:_finish()
  if self.Destroy then self:Destroy() end
  return
 end
 if not self._hActive and not self._hTicked then
  self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 end
 local f = math.max(0, math.min(1, self.elapsed / self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.startPos.z or cur.z or 0
 local z = groundZ + 4 * self.height * f * (1 - f)
 me:SetAbsOrigin(Vector(cur.x, cur.y, z))
 if not self._hTicked and f >= 1 and not self.arrived then
  self.arrived = true
  self:_finish()
  if self.Destroy then self:Destroy() end
 end
end

function modifier_wc_ogre_push_motion:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_finish()
 if self.Destroy then self:Destroy() end
end

function modifier_wc_ogre_push_motion:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_finish()
 if self.Destroy then self:Destroy() end
end

function modifier_wc_ogre_push_motion:OnDestroy()
 if not IsServer() then return end
 if not self.arrived then
  self._interrupted = true
 end
 self:_finish()
end
