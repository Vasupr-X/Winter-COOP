-- Client-VM safe runtime modifiers for Brewmaster Package 6 Cyclic Active Ultimate R.
-- ZERO top-level require() calls or enum reads; server-only ArenaCfg lookup inside IsServer() guards.
--   modifier_wc_brew_fire_fury     (LUA_MODIFIER_MOTION_NONE): 10s Fire Brewling Immolation + Phase + MS + Status Resist.
--   modifier_wc_brew_storm_cyclone (LUA_MODIFIER_MOTION_VERTICAL): Invoker-style Tornado vertical lift + ground restore + landing damage.
--   modifier_wc_brew_void_pull     (LUA_MODIFIER_MOTION_HORIZONTAL): Void Brewling vector displacement clamped to ArenaCfg + GridNav.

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

local function isGridBlocked(pos)
 if not GridNav then return false end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return true end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return true end
 return false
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

local function destroyTrackedParticle(fx)
 if fx ~= nil and ParticleManager then
  ParticleManager:DestroyParticle(fx, false)
  ParticleManager:ReleaseParticleIndex(fx)
 end
end

local function popParticle(path, attach, owner, pos, radius)
 if not path or not ParticleManager then return nil end
 local fx = ParticleManager:CreateParticle(path, attach, owner)
 if fx ~= nil then
  if pos then ParticleManager:SetParticleControl(fx, 0, pos) end
  if radius then ParticleManager:SetParticleControl(fx, 1, Vector(radius, radius, radius)) end
  ParticleManager:ReleaseParticleIndex(fx)
 end
 return fx
end

-- =========================================================================
-- modifier_wc_brew_fire_fury: 10s Fire Brewling Immolation + Phase
-- =========================================================================
modifier_wc_brew_fire_fury = class({})

function modifier_wc_brew_fire_fury:IsHidden() return false end
function modifier_wc_brew_fire_fury:IsDebuff() return false end
function modifier_wc_brew_fire_fury:IsPurgable() return false end
function modifier_wc_brew_fire_fury:RemoveOnDeath() return true end
function modifier_wc_brew_fire_fury:GetTexture() return "brewmaster_fire_permanent_immolation" end

function modifier_wc_brew_fire_fury:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
  MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING,
 }
end

function modifier_wc_brew_fire_fury:GetModifierMoveSpeedBonus_Percentage()
 return self.msBonus or 20
end

function modifier_wc_brew_fire_fury:GetModifierStatusResistanceStacking()
 return self.statusResist or 20
end

function modifier_wc_brew_fire_fury:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

function modifier_wc_brew_fire_fury:_clearFx()
 local ownerFx = self.ownerFx
 self.ownerFx = nil
 destroyTrackedParticle(ownerFx)

 local ringFx = self.ringFx
 self.ringFx = nil
 destroyTrackedParticle(ringFx)
end

function modifier_wc_brew_fire_fury:_ensureFx()
 if not IsServer() or not ParticleManager then return end
 local parent = self.parent or self:GetParent()
 if not parent or parent:IsNull() then return end
 local pos = parent.GetAbsOrigin and parent:GetAbsOrigin() or Vector(0, 0, 0)
 -- UNVERIFIED_L3: CP layouts and attachment points for Fire Brewling flame/ring particles pending L3 check.
 if self.ownerFx == nil then
  self.ownerFx = ParticleManager:CreateParticle(self.ownerFxPath, PATTACH_ABSORIGIN_FOLLOW, parent)
  if self.ownerFx ~= nil then
   ParticleManager:SetParticleControl(self.ownerFx, 0, pos)
  end
 end
 if self.ringFx == nil then
  self.ringFx = ParticleManager:CreateParticle(self.ringFxPath, PATTACH_ABSORIGIN_FOLLOW, parent)
  if self.ringFx ~= nil then
   ParticleManager:SetParticleControl(self.ringFx, 0, pos)
   ParticleManager:SetParticleControl(self.ringFx, 1, Vector(self.radius, self.radius, self.radius))
  end
 end
end

function modifier_wc_brew_fire_fury:_applyParams(kv)
 self.radius = math.max(1, tonumber(kv and kv.radius) or self.radius or 220)
 self.dps = math.max(0, tonumber(kv and kv.dps) or self.dps or 40)
 self.tickInterval = math.max(0.1, tonumber(kv and kv.tick_interval) or self.tickInterval or 1.0)
 self.msBonus = tonumber(kv and kv.ms_bonus) or self.msBonus or 20
 self.statusResist = tonumber(kv and kv.status_resist) or self.statusResist or 20
 self.ownerFxPath = (kv and kv.owner_fx) or self.ownerFxPath or "particles/units/heroes/hero_brewmaster/brewmaster_fire_immolation_owner_flame.vpcf"
 self.ringFxPath = (kv and kv.ring_fx) or self.ringFxPath or "particles/units/heroes/hero_brewmaster/brewmaster_drunken_stance_fire_ground_ring.vpcf"
 self.hitFxPath = (kv and kv.hit_fx) or self.hitFxPath or "particles/units/heroes/hero_brewmaster/brewmaster_fire_immolation_child.vpcf"
end

function modifier_wc_brew_fire_fury:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.caster = self:GetCaster()
 self.ability = self:GetAbility()
 self:_applyParams(kv)
 if not self.parent or self.parent:IsNull() then
  self:Destroy()
  return
 end
 self:_ensureFx()
 if self.StartIntervalThink then
  self:StartIntervalThink(self.tickInterval)
 end
end

function modifier_wc_brew_fire_fury:OnRefresh(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.caster = self:GetCaster()
 self.ability = self:GetAbility()
 self:_applyParams(kv)
 self:_ensureFx()
 if self.StartIntervalThink then
  self:StartIntervalThink(self.tickInterval)
 end
end

function modifier_wc_brew_fire_fury:OnIntervalThink()
 if not IsServer() then return end
 local parent = self.parent or self:GetParent()
 if not parent or parent:IsNull() or not parent:IsAlive() then
  self:_clearFx()
  self:Destroy()
  return
 end
 if not FindUnitsInRadius or not ApplyDamage or self.dps <= 0 then return end
 local origin = parent:GetAbsOrigin()
 local enemies = FindUnitsInRadius(
  parent:GetTeamNumber(),
  origin,
  nil,
  self.radius,
  DOTA_UNIT_TARGET_TEAM_ENEMY,
  DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
  DOTA_UNIT_TARGET_FLAG_NONE,
  FIND_CLOSEST,
  false
 )
 local attacker = (self.caster and not self.caster:IsNull()) and self.caster or parent
 local ab = (self.ability and not self.ability:IsNull()) and self.ability or nil
 for _, u in ipairs(enemies or {}) do
  if u and u ~= parent and not u:IsNull() and u:IsAlive() and not (u.IsMagicImmune and u:IsMagicImmune()) then
   -- UNVERIFIED_L3: CP layout for brewmaster_fire_immolation_child.vpcf pending L3 check.
   popParticle(self.hitFxPath, PATTACH_ABSORIGIN_FOLLOW, u, u.GetAbsOrigin and u:GetAbsOrigin() or nil, nil)
   ApplyDamage({
    victim = u,
    attacker = attacker,
    ability = ab,
    damage = self.dps,
    damage_type = DAMAGE_TYPE_MAGICAL,
   })
  end
 end
end

function modifier_wc_brew_fire_fury:OnDestroy()
 if not IsServer() then return end
 self:_clearFx()
end

-- =========================================================================
-- modifier_wc_brew_storm_cyclone: Vertical Tornado lift + landing damage
-- =========================================================================
modifier_wc_brew_storm_cyclone = class({})

function modifier_wc_brew_storm_cyclone:IsHidden() return false end
function modifier_wc_brew_storm_cyclone:IsDebuff() return true end
function modifier_wc_brew_storm_cyclone:IsPurgable() return true end
function modifier_wc_brew_storm_cyclone:IsStunDebuff() return true end
function modifier_wc_brew_storm_cyclone:RemoveOnDeath() return true end
function modifier_wc_brew_storm_cyclone:GetTexture() return "brewmaster_storm_cyclone" end

function modifier_wc_brew_storm_cyclone:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function modifier_wc_brew_storm_cyclone:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_brew_storm_cyclone:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_INVULNERABLE] = not self._landed,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

function modifier_wc_brew_storm_cyclone:_clearFx()
 local fx = self.cycloneFx
 self.cycloneFx = nil
 destroyTrackedParticle(fx)
end

local function applyLandingDamageSafe(me, caster, ab, dmg, dealt, allowDefer)
 if not dealt or dealt.done or not dmg or dmg <= 0 then return end
 if not me or me:IsNull() or not me:IsAlive() then return end
 if me.IsInvulnerable and me:IsInvulnerable() then
  if allowDefer and GameRules and GameRules.GetGameModeEntity then
   local mode = GameRules:GetGameModeEntity()
   if mode and mode.SetContextThink then
    local key = DoUniqueString and DoUniqueString("wc_brew_cyclone_land") or ("wc_brew_cyclone_land_" .. tostring(me:entindex()))
    mode:SetContextThink(key, function()
     applyLandingDamageSafe(me, caster, ab, dmg, dealt, false)
    end, 0.01)
   end
  end
  return
 end
 if not ApplyDamage then return end
 dealt.done = true
 local attacker = (caster and not caster:IsNull()) and caster or me
 local ability = (ab and not ab:IsNull()) and ab or nil
 ApplyDamage({
  victim = me,
  attacker = attacker,
  ability = ability,
  damage = dmg,
  damage_type = DAMAGE_TYPE_MAGICAL,
 })
end

function modifier_wc_brew_storm_cyclone:_dealLandingDamage(me)
 local dealt = self._dealtFlag
 if not dealt then
  dealt = { done = self._damageDealt == true }
  self._dealtFlag = dealt
 end
 applyLandingDamageSafe(me, self.caster, self.ability, self.landingDmg, dealt, true)
 self._damageDealt = dealt.done
end

function modifier_wc_brew_storm_cyclone:_restoreVisualAndPos()
 if not IsServer() or self.restored then return end
 self.restored = true
 self._landed = true
 self:_clearFx()
 local me = self.parent or self:GetParent()
 if not me or me:IsNull() then return end
 if self._vActive and me.RemoveVerticalMotionController then
  self._vActive = false
  me:RemoveVerticalMotionController(self)
 end
 if me.SetAngles then
  me:SetAngles(0, self.baseYaw or 0, 0)
 end
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.baseZ or cur.z or 0
 local groundPos = Vector(cur.x, cur.y, groundZ)
 if not self._interrupted and me.IsAlive and me:IsAlive() then
  me:SetAbsOrigin(groundPos)
  if canSettleClearSpace(me, false) and FindClearSpaceForUnit then
   FindClearSpaceForUnit(me, groundPos, true)
  end
 elseif not self._interrupted and me.SetAbsOrigin then
  me:SetAbsOrigin(groundPos)
 end
end

function modifier_wc_brew_storm_cyclone:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.caster = self:GetCaster()
 self.ability = self:GetAbility()
 self.duration = math.max(0.1, tonumber(kv and kv.duration) or 1.4)
 self.height = math.max(0, tonumber(kv and kv.height) or 240)
 self.landingDmg = math.max(0, tonumber(kv and kv.landing_damage) or 140)
 self.cycloneFxPath = (kv and kv.cyclone_fx) or "particles/units/heroes/hero_brewmaster/brewmaster_cyclone.vpcf"
 self.elapsed = 0
 self.restored = false
 self._landed = false
 self._vActive = false
 self._vStarted = false
 self._interrupted = false
 self._damageDealt = false
 self._dealtFlag = { done = false }
 self._skipDestroyDamage = false
 if not self.parent or self.parent:IsNull() then
  self.restored = true
  self._skipDestroyDamage = true
  self:Destroy()
  return
 end
 local p = self.parent:GetAbsOrigin()
 self.baseZ = (GetGroundHeight and GetGroundHeight(p, self.parent)) or p.z or 0
 local ang = self.parent.GetAnglesAsVector and self.parent:GetAnglesAsVector() or nil
 self.baseYaw = ang and ang.y or 0
 if self.ApplyVerticalMotionController then
  if not self:ApplyVerticalMotionController() then
   self._interrupted = true
   self._skipDestroyDamage = true
   self:_restoreVisualAndPos()
   self:Destroy()
   return
  end
  self._vActive = true
 end
 self._vStarted = true
 -- UNVERIFIED_L3: CP layout for brewmaster_cyclone.vpcf pending L3 check; anchor on ground so funnel stays grounded while unit rises.
 if ParticleManager then
  self.cycloneFx = ParticleManager:CreateParticle(self.cycloneFxPath, PATTACH_WORLDORIGIN, nil)
  if self.cycloneFx ~= nil then
   ParticleManager:SetParticleControl(self.cycloneFx, 0, Vector(p.x, p.y, self.baseZ or p.z or 0))
  end
 end
end

function modifier_wc_brew_storm_cyclone:UpdateVerticalMotion(me, dt)
 if not IsServer() or self.restored then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self._skipDestroyDamage = true
  self:_restoreVisualAndPos()
  self:Destroy()
  return
 end
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local t = math.max(0, math.min(1, self.elapsed / self.duration))
 local cur = me:GetAbsOrigin()
 local groundZ = (GetGroundHeight and GetGroundHeight(cur, me)) or self.baseZ or cur.z or 0
 local z
 if t < 0.15 then
  local u = t / 0.15
  z = groundZ + self.height * math.sin(u * math.pi * 0.5)
 elseif t <= 0.85 then
  z = groundZ + self.height + math.sin(self.elapsed * 8) * 12
 else
  local u = (t - 0.85) / 0.15
  z = groundZ + self.height * math.cos(u * math.pi * 0.5)
 end
 if t >= 1 then
  z = groundZ
 end
 me:SetAbsOrigin(Vector(cur.x, cur.y, z))
 if me.SetAngles then
  me:SetAngles(0, (self.baseYaw or 0) + self.elapsed * 360, 0)
 end
 if t >= 1 then
  local caster, ab, dmg, dealt = self.caster, self.ability, self.landingDmg, self._dealtFlag
  self._skipDestroyDamage = true
  self:_restoreVisualAndPos()
  self:Destroy()
  -- Apply immediately if invulnerability cleared synchronously, else defer 0.01s with plain locals (never dereferencing destroyed CDOTA_Buff).
  applyLandingDamageSafe(me, caster, ab, dmg, dealt, true)
 end
end

function modifier_wc_brew_storm_cyclone:OnVerticalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self._skipDestroyDamage = true
 self:_restoreVisualAndPos()
 self:Destroy()
end

function modifier_wc_brew_storm_cyclone:OnDestroy()
 if not IsServer() then return end
 local me = self.parent or self:GetParent()
 local caster, ab, dmg, dealt = self.caster, self.ability, self.landingDmg, self._dealtFlag
 local shouldDamage = (not self._skipDestroyDamage) and (not self._interrupted) and self._vStarted and (not (dealt and dealt.done))
 self:_restoreVisualAndPos()
 if shouldDamage and me and not me:IsNull() and me:IsAlive() and dmg and dmg > 0 then
  -- Capture plain locals only (never capture `self` / destroyed CDOTA_Buff into deferred SetContextThink).
  applyLandingDamageSafe(me, caster, ab, dmg, dealt, true)
 end
end

-- =========================================================================
-- modifier_wc_brew_void_pull: Vector horizontal pull clamped to ArenaCfg
-- =========================================================================
modifier_wc_brew_void_pull = class({})

function modifier_wc_brew_void_pull:IsHidden() return true end
function modifier_wc_brew_void_pull:IsDebuff() return true end
function modifier_wc_brew_void_pull:IsPurgable() return false end
function modifier_wc_brew_void_pull:IsStunDebuff() return true end
function modifier_wc_brew_void_pull:RemoveOnDeath() return true end
function modifier_wc_brew_void_pull:GetTexture() return "brewmaster_void_astral_pulse" end

function modifier_wc_brew_void_pull:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
 }
end

function modifier_wc_brew_void_pull:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_brew_void_pull:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

function modifier_wc_brew_void_pull:OnCreated(kv)
 if not IsServer() then return end
 self.parent = self:GetParent()
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.45)
 self.distance = math.max(0, tonumber(kv and kv.distance) or 320)
 self.elapsed = 0
 self.blocked = false
 self.restored = false
 self._hActive = false
 self._interrupted = false
 if not self.parent or self.parent:IsNull() then
  self.restored = true
  self:Destroy()
  return
 end
 local p = self.parent:GetAbsOrigin()
 self.startPos = Vector(p.x, p.y, p.z)
 self.lastSafePos = clampPoint(Vector(p.x, p.y, p.z))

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
end

function modifier_wc_brew_void_pull:_restore()
 if not IsServer() or self.restored then return end
 self.restored = true
 local me = self.parent or self:GetParent()
 if not me or me:IsNull() then return end
 if self._hActive and me.RemoveHorizontalMotionController then
  self._hActive = false
  me:RemoveHorizontalMotionController(self)
 end
 if canSettleClearSpace(me, self._interrupted) then
  local cur = me:GetAbsOrigin()
  local clamped = clampPoint(cur)
  local gp = (GetGroundPosition and GetGroundPosition(clamped, me)) or clamped
  if isGridBlocked(gp) and self.lastSafePos then
   gp = self.lastSafePos
  end
  if FindClearSpaceForUnit then
   FindClearSpaceForUnit(me, gp, true)
  else
   me:SetAbsOrigin(gp)
  end
 end
end

function modifier_wc_brew_void_pull:UpdateHorizontalMotion(me, dt)
 if not IsServer() or self.restored then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:_restore()
  self:Destroy()
  return
 end
 self.elapsed = self.elapsed + math.max(0, tonumber(dt) or 0)
 local t = math.max(0, math.min(1, self.elapsed / self.duration))
 local ease = 1 - (1 - t) * (1 - t)
 local cur = me:GetAbsOrigin()
 if not self.blocked then
  local desired = Vector(
   self.startPos.x + self.dirX * self.distance * ease,
   self.startPos.y + self.dirY * self.distance * ease,
   cur.z
  )
  local safeXY, hitBlock = sweepClampedXY(me, cur, desired)
  if hitBlock then
   self.blocked = true
  end
  self.lastSafePos = safeXY
  local gz = (GetGroundHeight and GetGroundHeight(safeXY, me)) or safeXY.z or cur.z or 0
  me:SetAbsOrigin(Vector(safeXY.x, safeXY.y, gz))
 end
 if t >= 1 then
  self:_restore()
  self:Destroy()
 end
end

function modifier_wc_brew_void_pull:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self._interrupted = true
 self:_restore()
 self:Destroy()
end

function modifier_wc_brew_void_pull:OnDestroy()
 if not IsServer() then return end
 self:_restore()
end
