local cfg=require("winter.bosses.elder_titan_cfg")
local root="particles/units/heroes/hero_elder_titan/elder_titan_"

modifier_wc_et_projection=class({})
function modifier_wc_et_projection:IsHidden() return true end
function modifier_wc_et_projection:IsPurgable() return false end
function modifier_wc_et_projection:DeclareFunctions() return {MODIFIER_PROPERTY_OVERRIDE_ANIMATION} end
function modifier_wc_et_projection:GetOverrideAnimation()
 if self:GetStackCount()>0 then return ACT_DOTA_RUN end
end
function modifier_wc_et_projection:CheckState()
 return {[MODIFIER_STATE_COMMAND_RESTRICTED]=true,[MODIFIER_STATE_DISARMED]=true,
  [MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING]=true}
end

modifier_wc_et_return=class({})
function modifier_wc_et_return:IsPurgable() return false end
function modifier_wc_et_return:GetTexture() return "elder_titan_ancestral_spirit" end
function modifier_wc_et_return:GetEffectName() return root.."ancestral_spirit_buff.vpcf" end
function modifier_wc_et_return:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function modifier_wc_et_return:DeclareFunctions()
 return {MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE}
end
function modifier_wc_et_return:GetModifierPhysicalArmorBonus() return (cfg.bonusArmorPerHero or 0)*self:GetStackCount() end
function modifier_wc_et_return:GetModifierPreAttack_BonusDamage() return (cfg.bonusDamagePerHero or cfg.bonusDamage or 35)*self:GetStackCount() end

local function order(effect)
 local m=class({})
 function m:IsDebuff() return true end
 function m:IsPurgable() return false end
 function m:GetTexture() return "elder_titan_natural_order" end
 function m:GetEffectName() return root.."natural_order_"..effect..".vpcf" end
 function m:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
 return m
end
modifier_wc_et_order_body=order("physical")
function modifier_wc_et_order_body:DeclareFunctions() return {MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE} end
function modifier_wc_et_order_body:GetModifierPhysicalArmorBase_Percentage() return math.max(0,100-(cfg.orderPct or 100)) end
modifier_wc_et_order_spirit=order("magical")
function modifier_wc_et_order_spirit:DeclareFunctions() return {MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION} end
function modifier_wc_et_order_spirit:GetModifierMagicalResistanceBaseReduction() return cfg.orderPct end

modifier_wc_et_slow=class({})
function modifier_wc_et_slow:IsDebuff() return true end
function modifier_wc_et_slow:GetTexture() return "elder_titan_earth_splitter" end
function modifier_wc_et_slow:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_et_slow:GetModifierMoveSpeedBonus_Percentage() return -self:GetStackCount() end

-- The encounter owns loss of support and death. Only this modifier drives Z.
modifier_wc_et_fall=class({})
function modifier_wc_et_fall:IsHidden() return true end
function modifier_wc_et_fall:IsPurgable() return false end
function modifier_wc_et_fall:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true}
end
function modifier_wc_et_fall:OnCreated()
 if not IsServer() then return end
 self.start=self:GetParent():GetAbsOrigin()
 self.elapsed=0
 self.ownsMotion=self:ApplyVerticalMotionController()
end
function modifier_wc_et_fall:UpdateVerticalMotion(h,dt)
 self.elapsed=self.elapsed+dt
 local k=math.min(1,self.elapsed/cfg.dropTime)
 h:SetAbsOrigin(self.start-Vector(0,0,cfg.dropDepth*k*k))
end
function modifier_wc_et_fall:OnVerticalMotionInterrupted()
 self.ownsMotion=false
end
function modifier_wc_et_fall:OnDestroy()
 if IsServer() and self.ownsMotion then self:GetParent():RemoveVerticalMotionController(self) end
end

-- Prevent native acquisition during windup. This does not stun or change facing.
modifier_wc_et_cast_lock=class({})
function modifier_wc_et_cast_lock:IsHidden() return true end
function modifier_wc_et_cast_lock:IsPurgable() return false end
function modifier_wc_et_cast_lock:CheckState()
 return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true}
end

-- Titan's Restorative Echo Stomp true stun (does NOT wake on damage).
modifier_wc_et_stun=class({})
function modifier_wc_et_stun:IsDebuff() return true end
function modifier_wc_et_stun:IsStunDebuff() return true end
function modifier_wc_et_stun:IsPurgable() return false end
function modifier_wc_et_stun:IsPurgeException() return true end
function modifier_wc_et_stun:GetTexture() return "elder_titan_echo_stomp" end
function modifier_wc_et_stun:GetEffectName() return "particles/generic_gameplay/generic_stunned.vpcf" end
function modifier_wc_et_stun:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end
function modifier_wc_et_stun:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true}
end
function modifier_wc_et_stun:DeclareFunctions()
 return {MODIFIER_PROPERTY_OVERRIDE_ANIMATION}
end
function modifier_wc_et_stun:GetOverrideAnimation()
 return ACT_DOTA_DISABLED
end

local function canSettleSplitterPull(unit)
 if not unit or (unit.IsNull and unit:IsNull()) then return false end
 if unit.wcGone then return false end
 if unit.IsAlive and not unit:IsAlive() then return false end
 if unit.HasModifier then
  if unit:HasModifier("modifier_wc_et_fall")
   or unit:HasModifier("modifier_pudge_meat_hook")
   or unit:HasModifier("modifier_wc_flight") then
   return false
  end
 end
 if unit.IsCurrentlyHorizontalMotionControlled and unit:IsCurrentlyHorizontalMotionControlled() then
  return false
 end
 if unit.IsCurrentlyVerticalMotionControlled and unit:IsCurrentlyVerticalMotionControlled() then
  return false
 end
 return FindClearSpaceForUnit~=nil
end

-- Smooth horizontal pull toward the Earth Splitter crack centerline (never teleports across pits/walls).
modifier_wc_et_splitter_pull=class({})
function modifier_wc_et_splitter_pull:IsHidden() return true end
function modifier_wc_et_splitter_pull:IsDebuff() return true end
function modifier_wc_et_splitter_pull:IsPurgable() return false end
function modifier_wc_et_splitter_pull:OnCreated(kv)
 if not IsServer() then return end
 local parent=self:GetParent()
 self.start=parent:GetAbsOrigin()
 self.target=Vector(
  tonumber(kv and kv.tx) or self.start.x,
  tonumber(kv and kv.ty) or self.start.y,
  tonumber(kv and kv.tz) or self.start.z
 )
 self.duration=math.max(0.05,tonumber(kv and kv.duration) or cfg.splitterPullDuration or 0.22)
 self.elapsed=0
 self.ownsMotion=self:ApplyHorizontalMotionController()
end
function modifier_wc_et_splitter_pull:OnRefresh(kv)
 if not IsServer() then return end
 local parent=self:GetParent()
 self.start=parent:GetAbsOrigin()
 self.target=Vector(
  tonumber(kv and kv.tx) or self.start.x,
  tonumber(kv and kv.ty) or self.start.y,
  tonumber(kv and kv.tz) or self.start.z
 )
 self.duration=math.max(0.05,tonumber(kv and kv.duration) or cfg.splitterPullDuration or 0.22)
 self.elapsed=0
 if not self.ownsMotion then
  self.ownsMotion=self:ApplyHorizontalMotionController()
 end
end
function modifier_wc_et_splitter_pull:UpdateHorizontalMotion(h,dt)
 if not IsServer() or not h or h:IsNull() or not h:IsAlive() then
  self:Destroy()
  return
 end
 if (h.IsInvulnerable and h:IsInvulnerable()) or (h.IsOutOfGame and h:IsOutOfGame())
  or (h.HasModifier and h:HasModifier("modifier_wc_et_fall")) then
  self:Destroy()
  return
 end
 self.elapsed=(self.elapsed or 0)+(dt or 0)
 local k=math.min(1,self.elapsed/math.max(0.05,self.duration or 0.22))
 local ease=1-(1-k)*(1-k)
 local cur=Vector(
  self.start.x+(self.target.x-self.start.x)*ease,
  self.start.y+(self.target.y-self.start.y)*ease,
  h:GetAbsOrigin().z
 )
 local groundPos=GetGroundPosition(cur,h)
 if GridNav and (not GridNav:IsTraversable(groundPos) or GridNav:IsBlocked(groundPos)) then
  self:Destroy()
  return
 end
 local boss=self:GetCaster()
 local st=boss and not boss:IsNull() and boss.wcEtState
 if st and st.floor and st.floor.support and not st.floor.support(st,groundPos) then
  self:Destroy()
  return
 end
 h:SetAbsOrigin(groundPos)
 if k>=1 then self:Destroy() end
end
function modifier_wc_et_splitter_pull:OnHorizontalMotionInterrupted()
 self.ownsMotion=false
 self:Destroy()
end
function modifier_wc_et_splitter_pull:OnDestroy()
 if IsServer() then
  local parent=self:GetParent()
  if self.ownsMotion and parent and not parent:IsNull() then
   parent:RemoveHorizontalMotionController(self)
   if canSettleSplitterPull(parent) then
    FindClearSpaceForUnit(parent,GetGroundPosition(parent:GetAbsOrigin(),parent),true)
   end
  end
  self.ownsMotion=false
 end
end
