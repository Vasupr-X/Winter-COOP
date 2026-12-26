-- Client-VM safe runtime modifiers for Batrider R7 visual cohesion & boss reverse-spin Flaming Lasso.
-- ZERO top-level require() calls or enum reads; server-only ArenaCfg lookup inside IsServer() guards.
--   modifier_wc_lasso_reverse_orbit (LUA_MODIFIER_MOTION_HORIZONTAL): Batrider orbits live boss position; boss is NEVER moved/stunned/rooted.
--   modifier_wc_lasso_reverse_throw (LUA_MODIFIER_MOTION_BOTH): throws Batrider outward along tangent safely inside ArenaCfg + GridNav.
--   modifier_wc_bat_burn            (LUA_MODIFIER_MOTION_NONE): Flamebreak enemy burn DoT using native batrider_flamebreak_debuff.vpcf.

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

local function stripNativeLasso(boss, me)
 if boss and (not boss.IsNull or not boss:IsNull()) and boss.RemoveModifierByName then
  if not boss.HasModifier or boss:HasModifier("modifier_batrider_flaming_lasso") then
   boss:RemoveModifierByName("modifier_batrider_flaming_lasso")
  end
 end
 if me and (not me.IsNull or not me:IsNull()) and me.RemoveModifierByName then
  if not me.HasModifier or me:HasModifier("modifier_batrider_flaming_lasso_self") then
   me:RemoveModifierByName("modifier_batrider_flaming_lasso_self")
  end
 end
end

local function isHardInterrupted(me)
 if not me or (me.IsNull and me:IsNull()) then return true end
 if me.wcGone then return true end
 if me.IsAlive and not me:IsAlive() then return true end
 if me.IsStunned and me:IsStunned() then return true end
 if me.IsHexed and me:IsHexed() then return true end
 if me.IsOutOfGame and me:IsOutOfGame() then return true end
 return false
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
-- modifier_wc_lasso_reverse_orbit: Batrider orbits live boss origin safely
-- =========================================================================
modifier_wc_lasso_reverse_orbit = class({})

function modifier_wc_lasso_reverse_orbit:IsHidden() return false end
function modifier_wc_lasso_reverse_orbit:IsDebuff() return false end
function modifier_wc_lasso_reverse_orbit:IsPurgable() return false end
function modifier_wc_lasso_reverse_orbit:RemoveOnDeath() return true end
function modifier_wc_lasso_reverse_orbit:GetTexture() return "batrider_flaming_lasso" end

function modifier_wc_lasso_reverse_orbit:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
 }
end

function modifier_wc_lasso_reverse_orbit:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.duration = math.max(0.1, tonumber(kv and kv.duration) or 7.5)
 self.rope = tonumber(kv and kv.rope) or 420
 self.growth = tonumber(kv and kv.growth) or 100
 self.spin = tonumber(kv and kv.spin) or 4
 self.tickInterval = math.max(0.1, tonumber(kv and kv.tick_interval) or 0.5)
 self.tickDmg = tonumber(kv and kv.tick_dmg) or 40
 self.ang = tonumber(kv and kv.initial_angle) or 0
 self.initialAngle = self.ang
 self.elapsed = 0
 self.lastSpeed = self.rope * self.spin
 self.cleaned = false
 self._hActive = false
 self._interrupted = false
 self.boss = (kv and kv.boss_entindex and EntIndexToHScript and EntIndexToHScript(kv.boss_entindex)) or nil
 if not self.parent or self.parent:IsNull() or not self.boss or self.boss:IsNull() or not self.boss:IsAlive() then
  self:_finish(false)
  self:Destroy()
  return
 end
 stripNativeLasso(self.boss, self.parent)
 self.lastSafePos = clampPoint(self.parent:GetAbsOrigin())
 if self.ApplyHorizontalMotionController then
  if not self:ApplyHorizontalMotionController() then
   self._interrupted = true
   self:_finish(false)
   self:Destroy()
   return
  end
  self._hActive = true
 end
 if self.StartIntervalThink then
  self:StartIntervalThink(self.tickInterval)
 end
end

function modifier_wc_lasso_reverse_orbit:_finish(natural)
 if not IsServer() or self.cleaned then return end
 self.cleaned = true
 local me = self.parent or self:GetParent()
 if self._hActive and me and not me:IsNull() and me.RemoveHorizontalMotionController then
  self._hActive = false
  me:RemoveHorizontalMotionController(self)
 end
 local endCb = self.onEnd
 self.onEnd = nil
 self.onTick = nil
 self.onValidate = nil
 -- Single-owner particle cleanup: when support.lua binds onEnd, it owns X.cut(rec.leash);
 -- standalone modifier usage without onEnd destroys self.leashFx directly here.
 if self.leashFx then
  local fx = self.leashFx
  self.leashFx = nil
  if not endCb and ParticleManager then
   ParticleManager:DestroyParticle(fx, false)
   ParticleManager:ReleaseParticleIndex(fx)
  end
 end
 if endCb then
  endCb(natural == true, self.ang or 0, self.lastSpeed or 0)
 elseif canSettleClearSpace(me, self._interrupted) then
  local clamped = clampPoint(me:GetAbsOrigin())
  local gp = (GetGroundPosition and GetGroundPosition(clamped, me)) or clamped
  if FindClearSpaceForUnit then
   FindClearSpaceForUnit(me, gp, true)
  else
   me:SetAbsOrigin(gp)
  end
 end
end

function modifier_wc_lasso_reverse_orbit:OnIntervalThink()
 if not IsServer() or self.cleaned then return end
 if self.onValidate and not self.onValidate() then
  self:_finish(false)
  self:Destroy()
  return
 end
 local me = self.parent or self:GetParent()
 local boss = self.boss
 if not me or me:IsNull() or not me:IsAlive() or not boss or boss:IsNull() or not boss:IsAlive() then
  self:_finish(false)
  self:Destroy()
  return
 end
 if isHardInterrupted(me) then
  self._interrupted = true
  self:_finish(false)
  self:Destroy()
  return
 end
 stripNativeLasso(boss, me)
 if self.onTick then
  self.onTick()
 elseif ApplyDamage and self.tickDmg and self.tickDmg > 0 then
  ApplyDamage({
   victim = boss,
   attacker = me,
   ability = self:GetAbility(),
   damage = self.tickDmg,
   damage_type = DAMAGE_TYPE_MAGICAL,
  })
 end
end

function modifier_wc_lasso_reverse_orbit:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self.cleaned then return end
 if self.onValidate and not self.onValidate() then
  self:_finish(false)
  self:Destroy()
  return
 end
 local boss = self.boss
 if not me or me:IsNull() or not me:IsAlive() or not boss or boss:IsNull() or not boss:IsAlive() then
  self:_finish(false)
  self:Destroy()
  return
 end
 if isHardInterrupted(me) then
  self._interrupted = true
  self:_finish(false)
  self:Destroy()
  return
 end
 stripNativeLasso(boss, me)
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local t = math.min(self.duration, self.elapsed)
 -- Strictly read-only on boss origin; boss is NEVER moved, stunned, rooted, or passed to FindClearSpaceForUnit.
 local bp = boss:GetAbsOrigin()
 local ang = self.initialAngle + self.spin * (t + 0.095 * t * t)
 local radius = self.rope + self.growth * t
 self.ang = ang
 self.lastSpeed = radius * self.spin * (1 + 0.19 * t)
 local desired = Vector(bp.x + math.cos(ang) * radius, bp.y + math.sin(ang) * radius, bp.z)
 local gp = (GetGroundPosition and GetGroundPosition(desired, me)) or desired
 local cur = me:GetAbsOrigin()
 local safePos = sweepClampedXY(me, cur, gp)
 self.lastSafePos = safePos
 me:SetAbsOrigin(safePos)
 if self.leashFx and not self.leashEntBound and ParticleManager then
  ParticleManager:SetParticleControl(self.leashFx, 0, Vector(safePos.x, safePos.y, (safePos.z or 0) + 100))
  ParticleManager:SetParticleControl(self.leashFx, 1, Vector(bp.x, bp.y, (bp.z or 0) + 80))
 end
 if me.SetForwardVector then
  me:SetForwardVector(Vector(-math.sin(ang), math.cos(ang), 0))
 end
 if self.elapsed >= self.duration then
  self:_finish(true)
  self:Destroy()
 end
end

function modifier_wc_lasso_reverse_orbit:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_finish(false)
 self:Destroy()
end

function modifier_wc_lasso_reverse_orbit:OnDestroy()
 if not IsServer() then return end
 self:_finish(false)
end

-- =========================================================================
-- modifier_wc_lasso_reverse_throw: Outward tangent throw on Batrider only
-- =========================================================================
modifier_wc_lasso_reverse_throw = class({})

function modifier_wc_lasso_reverse_throw:IsHidden() return true end
function modifier_wc_lasso_reverse_throw:IsDebuff() return false end
function modifier_wc_lasso_reverse_throw:IsPurgable() return false end
function modifier_wc_lasso_reverse_throw:RemoveOnDeath() return true end

function modifier_wc_lasso_reverse_throw:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function modifier_wc_lasso_reverse_throw:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_lasso_reverse_throw:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
 }
end

function modifier_wc_lasso_reverse_throw:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.68)
 self.distance = math.max(0, tonumber(kv and kv.distance) or 1650)
 self.height = math.max(0, tonumber(kv and kv.height) or 260)
 self.hElapsed = 0
 self.vElapsed = 0
 self.blocked = false
 self.restored = false
 self._hActive = false
 self._vActive = false
 self._interrupted = false
 self._landed = false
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
  dx, dy = fwd.x or 1, fwd.y or 0
  dlen = math.sqrt(dx * dx + dy * dy)
 end
 if dlen < 1e-4 then
  dx, dy = 1, 0
 else
  dx, dy = dx / dlen, dy / dlen
 end
 self.dirX = dx
 self.dirY = dy

 if self.ApplyHorizontalMotionController then
  if not self:ApplyHorizontalMotionController() then
   self._interrupted = true
   self:_restore()
   self:Destroy()
   return
  end
  self._hActive = true
 end
 if self.ApplyVerticalMotionController then
  if not self:ApplyVerticalMotionController() then
   self._interrupted = true
   self:_restore()
   self:Destroy()
   return
  end
  self._vActive = true
 end
end

function modifier_wc_lasso_reverse_throw:_restore()
 if not IsServer() or self.restored then return end
 self.restored = true
 local me = self.parent or self:GetParent()
 local landPos = self.lastGroundPos
 if me and not me:IsNull() then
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
   landPos = (me.GetAbsOrigin and me:GetAbsOrigin()) or gp
  elseif me.GetAbsOrigin then
   landPos = me:GetAbsOrigin()
  end
 end
 local completed = (self._landed == true)
  and (not self._interrupted)
  and me ~= nil
  and (not me.IsNull or not me:IsNull())
  and (not me.wcGone)
  and (not me.IsAlive or me:IsAlive())
 local endCb = self.onEnd
 self.onEnd = nil
 if endCb then endCb(completed, landPos) end
end

function modifier_wc_lasso_reverse_throw:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self.restored then return end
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
 if t >= 1 and (not self._vActive or self.vElapsed >= self.duration - 1e-4) then
  self._landed = true
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_lasso_reverse_throw:UpdateVerticalMotion(me, dt)
 if not IsServer() or self.restored then return end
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
 if t >= 1 and (not self._hActive or self.hElapsed >= self.duration - 1e-4) then
  self._landed = true
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_lasso_reverse_throw:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_lasso_reverse_throw:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_lasso_reverse_throw:OnDestroy()
 if not IsServer() then return end
 self:_restore()
end

-- =========================================================================
-- modifier_wc_bat_burn: Flamebreak enemy burn DoT with native debuff particle
-- =========================================================================
modifier_wc_bat_burn = class({})

function modifier_wc_bat_burn:IsHidden() return false end
function modifier_wc_bat_burn:IsDebuff() return true end
function modifier_wc_bat_burn:IsPurgable() return true end
function modifier_wc_bat_burn:RemoveOnDeath() return true end
function modifier_wc_bat_burn:GetTexture() return "batrider_flamebreak" end

-- UNVERIFIED_VPK_ATTACH: batrider_flamebreak_debuff.vpcf attachment point pending L3 check (VPK vpk_paths.txt:82550)
function modifier_wc_bat_burn:GetEffectName()
 return "particles/units/heroes/hero_batrider/batrider_flamebreak_debuff.vpcf"
end

function modifier_wc_bat_burn:GetEffectAttachType()
 return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_wc_bat_burn:OnCreated(kv)
 if not IsServer() then return end
 self.dps = tonumber(kv and kv.dps) or 0
 self.caster = self:GetCaster()
 self.ability = self:GetAbility()
 if self.dps > 0 and self.StartIntervalThink then
  self:StartIntervalThink(1.0)
 end
end

function modifier_wc_bat_burn:OnRefresh(kv)
 if not IsServer() then return end
 local newDps = tonumber(kv and kv.dps) or 0
 if newDps > 0 then self.dps = newDps end
 if self.dps > 0 and self.StartIntervalThink then
  self:StartIntervalThink(1.0)
 end
end

function modifier_wc_bat_burn:OnIntervalThink()
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() or not parent:IsAlive() then
  self:Destroy()
  return
 end
 local attacker = (self.caster and not self.caster:IsNull()) and self.caster or parent
 local ab = (self.ability and not self.ability:IsNull()) and self.ability or nil
 if ApplyDamage and self.dps and self.dps > 0 then
  ApplyDamage({
   victim = parent,
   attacker = attacker,
   ability = ab,
   damage = self.dps,
   damage_type = DAMAGE_TYPE_MAGICAL,
  })
 end
end
