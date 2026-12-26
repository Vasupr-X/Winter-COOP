-- Client-VM safe linked Lua modifiers for Package 5 §21 Evacuation & 16 Unkillable Greevils.
-- STRICTLY ZERO require() calls; all parameters passed via AddNewModifier kv.
-- Verified Valve API enums/callbacks match tools/schemas/dota_modifier_api.json.

local DEFAULT_FREE_SPEED = 440
local DEFAULT_DRAG_SPEED = 440

local function isWalkable(pos)
 if not GridNav then return true end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return false end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return false end
 return true
end

local function snapGround(pos, unit)
 if GetGroundPosition then
  local gp = GetGroundPosition(pos, unit)
  if gp then return gp end
 end
 if GetGroundHeight then
  pos.z = GetGroundHeight(pos, unit)
 end
 return pos
end

local function isExternalForcedMotion(unit)
 if not unit or unit:IsNull() or not unit.HasModifier then return false end
 return unit:HasModifier("modifier_pudge_meat_hook")
  or unit:HasModifier("modifier_wc_flight")
end

local function releaseHorizontal(mod, parent)
 if IsServer() and mod.ownsMotion then
  mod.ownsMotion = false
  if parent and not parent:IsNull() and parent.RemoveHorizontalMotionController then
   parent:RemoveHorizontalMotionController(mod)
  end
 end
end

local function canClearSpace(mod, unit)
 if not unit or unit:IsNull() then return false end
 if unit.IsAlive and not unit:IsAlive() then return false end
 if mod and mod._interrupted then return false end
 if isExternalForcedMotion(unit) then return false end
 if unit.IsCurrentlyHorizontalMotionControlled and unit:IsCurrentlyHorizontalMotionControlled() then
  return false
 end
 return FindClearSpaceForUnit ~= nil
end

local function stopInterval(mod)
 if mod and mod.StartIntervalThink then
  mod:StartIntervalThink(-1)
 end
end

-- =========================================================================
-- 1. Free-roaming Greevil: 440 MS (matches npc_winter_greevil & Evac.CFG),
--    unkillable (MIN_HEALTH = 1), collision ON.
-- =========================================================================
modifier_wc_greevil_free = class({})
function modifier_wc_greevil_free:IsHidden() return true end
function modifier_wc_greevil_free:IsPurgable() return false end
function modifier_wc_greevil_free:DeclareFunctions()
 return { MODIFIER_PROPERTY_MIN_HEALTH, MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE }
end
function modifier_wc_greevil_free:GetMinHealth() return 1 end
function modifier_wc_greevil_free:GetModifierMoveSpeed_Absolute() return DEFAULT_FREE_SPEED end
-- Collision is ON when free (no NO_UNIT_COLLISION state).
function modifier_wc_greevil_free:CheckState()
 return { [MODIFIER_STATE_MAGIC_IMMUNE] = true }
end

-- =========================================================================
-- 2. Latched Greevil (LUA_MODIFIER_MOTION_HORIZONTAL):
--    Smoothly follows its clickable slot offset around the dragged hero every
--    engine frame, faces exact dragDir, plays ACT_DOTA_RUN (no frozen sliding),
--    remains unkillable, and detaches on 1 valid hero auto-attack (routed
--    without require() via parent.wcEvacOnHit / GameRules.WinterEvacuation).
-- =========================================================================
modifier_wc_greevil_latched = class({})
function modifier_wc_greevil_latched:IsHidden() return false end
function modifier_wc_greevil_latched:IsPurgable() return false end
function modifier_wc_greevil_latched:GetTexture() return "slark_pounce" end
function modifier_wc_greevil_latched:GetMotionPriority()
 return rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_LOW") or 1
end
-- Collision is OFF when latched so heroes can click & hit all 4 Greevils cleanly!
function modifier_wc_greevil_latched:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_MAGIC_IMMUNE] = true,
 }
end
function modifier_wc_greevil_latched:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MIN_HEALTH,
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
  MODIFIER_EVENT_ON_ATTACK_LANDED,
 }
end
function modifier_wc_greevil_latched:GetMinHealth() return 1 end
-- UNVERIFIED_VPK: confirm ACT_DOTA_RUN sequence loops cleanly on models/courier/greevil/greevil.vmdl in L3/L4.
function modifier_wc_greevil_latched:GetOverrideAnimation() return ACT_DOTA_RUN end

function modifier_wc_greevil_latched:ApplyParams(kv)
 local heroIdx = tonumber(kv and kv.hero_ent)
 if heroIdx and EntIndexToHScript then
  self.heroEnt = EntIndexToHScript(heroIdx)
 end
 if not self.heroEnt then
  local parent = self:GetParent()
  if parent and not parent:IsNull() then
   self.heroEnt = parent.wcLatchedHero
  end
 end
 if kv and kv.offset_x ~= nil then self.offsetX = tonumber(kv.offset_x) end
 if kv and kv.offset_y ~= nil then self.offsetY = tonumber(kv.offset_y) end
 if kv and kv.target_x ~= nil then self.targetX = tonumber(kv.target_x) end
 if kv and kv.target_y ~= nil then self.targetY = tonumber(kv.target_y) end
 self.offsetX = self.offsetX or 72
 self.offsetY = self.offsetY or 0
 self.targetX = self.targetX or 0
 self.targetY = self.targetY or 4720
end

function modifier_wc_greevil_latched:OnCreated(kv)
 if not IsServer() then return end
 self.wcMotionDriven = true
 self._interrupted = false
 self:ApplyParams(kv)
 self.ownsMotion = false
 local parent = self:GetParent()
 if parent and not parent:IsNull() then
  if self.ApplyHorizontalMotionController then
   self.ownsMotion = self:ApplyHorizontalMotionController() == true
  end
  if not self.ownsMotion and self.StartIntervalThink then
   self:StartIntervalThink(0.05)
  end
 end
end

function modifier_wc_greevil_latched:OnRefresh(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
end

function modifier_wc_greevil_latched:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() then
  self:Destroy()
  return
 end
 local hero = self.heroEnt or me.wcLatchedHero
 if not hero or hero:IsNull() or not hero:IsAlive() then
  self:Destroy()
  return
 end
 local heroPos = hero:GetAbsOrigin()
 local desired = Vector(
  (heroPos.x or 0) + (self.offsetX or 72),
  (heroPos.y or 0) + (self.offsetY or 0),
  heroPos.z or 0
 )
 desired = snapGround(desired, me)
 me:SetAbsOrigin(desired)

 -- Face exact dragDir published by modifier_wc_greevil_drag (or fallback vector to target)
 local dir = hero.wcGreevilDragDir
 local dx, dy
 if dir and dir.x ~= nil and dir.y ~= nil then
  dx, dy = dir.x, dir.y
 else
  dx = (self.targetX or 0) - (heroPos.x or 0)
  dy = (self.targetY or 4720) - (heroPos.y or 0)
 end
 local len = math.sqrt(dx * dx + dy * dy)
 if len > 0.001 and me.SetForwardVector then
  me:SetForwardVector(Vector(dx / len, dy / len, 0))
 end
end

function modifier_wc_greevil_latched:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 self.ownsMotion = false
 self._interrupted = true
 if self.StartIntervalThink then
  self:StartIntervalThink(0.05)
 end
end

function modifier_wc_greevil_latched:OnIntervalThink()
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() then
  stopInterval(self)
  return
 end
 if self.ownsMotion then
  stopInterval(self)
  return
 end
 if parent.IsCurrentlyHorizontalMotionControlled and parent:IsCurrentlyHorizontalMotionControlled() then
  return
 end
 if self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController() == true
 end
 if self.ownsMotion then
  self._interrupted = false
  stopInterval(self)
 end
end

function modifier_wc_greevil_latched:OnDestroy()
 if not IsServer() then return end
 stopInterval(self)
 local parent = self:GetParent()
 releaseHorizontal(self, parent)
 if parent and not parent:IsNull() then
  parent.wcLatchedHero = nil
  if canClearSpace(self, parent) then
   FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
  end
 end
end

-- Package 5 §21: Strictly 1 valid hero auto-attack detaches a latched Greevil (stunning it for 1.0s).
function modifier_wc_greevil_latched:OnAttackLanded(e)
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() or not e or e.target ~= parent then return end
 local atk = e.attacker
 if not atk or atk:IsNull() or not atk.IsRealHero or not atk:IsRealHero() then return end
 if atk.GetTeamNumber and parent.GetTeamNumber and atk:GetTeamNumber() == parent:GetTeamNumber() then
  return
 end
 local cb = parent.wcEvacOnHit
 if type(cb) == "function" then
  cb(parent, atk)
 elseif GameRules and GameRules.WinterEvacuation and GameRules.WinterEvacuation.onGreevilAutoAttackHit then
  GameRules.WinterEvacuation.onGreevilAutoAttackHit(parent, atk)
 else
  print("[WC] WARN modifier_wc_greevil_latched:OnAttackLanded missing handler (no parent.wcEvacOnHit or GameRules.WinterEvacuation)")
 end
end

-- =========================================================================
-- 3. Detached Stunned Greevil: 1.0s stun with disabled animation, unkillable.
-- =========================================================================
modifier_wc_greevil_stunned = class({})
function modifier_wc_greevil_stunned:IsHidden() return false end
function modifier_wc_greevil_stunned:IsDebuff() return true end
function modifier_wc_greevil_stunned:IsPurgable() return false end
function modifier_wc_greevil_stunned:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true }
end
function modifier_wc_greevil_stunned:DeclareFunctions()
 return { MODIFIER_PROPERTY_MIN_HEALTH, MODIFIER_PROPERTY_OVERRIDE_ANIMATION }
end
function modifier_wc_greevil_stunned:GetMinHealth() return 1 end
-- UNVERIFIED_VPK: confirm ACT_DOTA_DISABLED sequence exists on models/courier/greevil/greevil.vmdl in L3/L4.
function modifier_wc_greevil_stunned:GetOverrideAnimation() return ACT_DOTA_DISABLED end

-- =========================================================================
-- 4. Unified Drag + Leash Modifier (LUA_MODIFIER_MOTION_HORIZONTAL):
--    Smoothly drags the hero toward the north Old Year kill zone at constant
--    440 u/s regardless of whether 1, 2, 3, or 4 Greevils are latched.
--    Respects GridNav:IsTraversable & not GridNav:IsBlocked & GetGroundPosition,
--    leaves hero facing free for self-rescue, and releases cleanly during Pudge Hook
--    or any external forced motion without detaching Greevils!
-- =========================================================================
modifier_wc_greevil_drag = class({})
function modifier_wc_greevil_drag:IsHidden() return false end
function modifier_wc_greevil_drag:IsDebuff() return true end
function modifier_wc_greevil_drag:IsPurgable() return false end
function modifier_wc_greevil_drag:GetTexture() return "slark_pounce" end
function modifier_wc_greevil_drag:GetMotionPriority()
 return rawget(_G, "DOTA_MOTION_CONTROLLER_PRIORITY_LOW") or 1
end
function modifier_wc_greevil_drag:CheckState()
 -- Leash restricts blink/movement spells while latched (R6 §16.6 / Package 5 §21).
 return { [MODIFIER_STATE_TETHERED] = true }
end
function modifier_wc_greevil_drag:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_greevil_drag:GetModifierMoveSpeedBonus_Percentage()
 -- Constant lock regardless of 1..4 latched Greevils (no per-Greevil scaling).
 return -100
end

function modifier_wc_greevil_drag:ApplyParams(kv)
 -- Drag speed is strictly constant (440 u/s) regardless of stack count (1..4).
 if kv and kv.drag_speed ~= nil then
  self.dragSpeed = tonumber(kv.drag_speed)
 end
 self.dragSpeed = self.dragSpeed or DEFAULT_DRAG_SPEED
 if kv and kv.target_x ~= nil then self.targetX = tonumber(kv.target_x) end
 if kv and kv.target_y ~= nil then self.targetY = tonumber(kv.target_y) end
 if kv and kv.target_z ~= nil then self.targetZ = tonumber(kv.target_z) end
 if kv and kv.kill_radius ~= nil then self.killRadius = tonumber(kv.kill_radius) end
 self.targetX = self.targetX or 0
 self.targetY = self.targetY or 4720
 self.targetZ = self.targetZ or 36
 self.killRadius = self.killRadius or 330
end

function modifier_wc_greevil_drag:OnCreated(kv)
 if not IsServer() then return end
 self.wcMotionDriven = true
 self._interrupted = false
 self:ApplyParams(kv)
 self.ownsMotion = false
 self.suspended = false
 local parent = self:GetParent()
 if parent and not parent:IsNull() then
  if not isExternalForcedMotion(parent) and self.ApplyHorizontalMotionController then
   self.ownsMotion = self:ApplyHorizontalMotionController() == true
  end
  if not self.ownsMotion then
   self.suspended = true
   if self.StartIntervalThink then
    self:StartIntervalThink(0.05)
   end
  end
 end
end

function modifier_wc_greevil_drag:OnRefresh(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
end

function modifier_wc_greevil_drag:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:Destroy()
  return
 end
 if isExternalForcedMotion(me) then
  -- Release horizontal controller immediately so Pudge Hook / forced flight moves hero freely;
  -- 0.05s OnIntervalThink re-acquires cleanly once external forced motion clears.
  self.suspended = true
  releaseHorizontal(self, me)
  if self.StartIntervalThink then
   self:StartIntervalThink(0.05)
  end
  return
 end
 self.suspended = false

 local cur = me:GetAbsOrigin()
 local dx = (self.targetX or 0) - (cur.x or 0)
 local dy = (self.targetY or 4720) - (cur.y or 0)
 local dist = math.sqrt(dx * dx + dy * dy)
 if dist <= 10 then return end

 local ndx, ndy = dx / dist, dy / dist
 self.dragDirX = ndx
 self.dragDirY = ndy
 me.wcGreevilDragDir = { x = ndx, y = ndy }

 local effDt = math.max(0, math.min(0.1, tonumber(dt) or 0))
 if effDt <= 0 then return end
 local step = math.min(dist, (self.dragSpeed or DEFAULT_DRAG_SPEED) * effDt)
 local nextPos = Vector((cur.x or 0) + ndx * step, (cur.y or 0) + ndy * step, cur.z or 0)
 nextPos = snapGround(nextPos, me)
 if not isWalkable(nextPos) then
  return
 end
 me:SetAbsOrigin(nextPos)
end

function modifier_wc_greevil_drag:OnHorizontalMotionInterrupted()
 if not IsServer() then return end
 -- External forced motion (e.g. Pudge Meat Hook) suspends drag WITHOUT detaching Greevils!
 self.ownsMotion = false
 self.suspended = true
 self._interrupted = true
 if self.StartIntervalThink then
  self:StartIntervalThink(0.05)
 end
end

function modifier_wc_greevil_drag:OnIntervalThink()
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() or not parent:IsAlive() then
  stopInterval(self)
  self:Destroy()
  return
 end
 if self.ownsMotion then
  stopInterval(self)
  return
 end
 if isExternalForcedMotion(parent) then
  self.suspended = true
  return
 end
 if parent.IsCurrentlyHorizontalMotionControlled and parent:IsCurrentlyHorizontalMotionControlled() then
  self.suspended = true
  return
 end
 if self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController() == true
 end
 if self.ownsMotion then
  self.suspended = false
  self._interrupted = false
  stopInterval(self)
 end
end

function modifier_wc_greevil_drag:OnDestroy()
 if not IsServer() then return end
 stopInterval(self)
 local parent = self:GetParent()
 releaseHorizontal(self, parent)
 if parent and not parent:IsNull() then
  parent.wcGreevilDragDir = nil
  if canClearSpace(self, parent) then
   FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
  end
 end
end
