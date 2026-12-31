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
 if not IsServer() or not self.ownsMotion or not self.start or not h or h:IsNull() or not h:IsAlive() then return end
 self.elapsed=self.elapsed+dt
 local k=math.min(1,self.elapsed/cfg.dropTime)
 h:SetAbsOrigin(self.start-Vector(0,0,cfg.dropDepth*k*k))
end
function modifier_wc_et_fall:OnVerticalMotionInterrupted()
 self.ownsMotion=false
 if IsServer() then self:Destroy() end
end
function modifier_wc_et_fall:OnDestroy()
 if IsServer() and self.ownsMotion then
  local p=self:GetParent()
  if p and not p:IsNull() then p:RemoveVerticalMotionController(self) end
 end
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

-- Dec 28 Design §3.3 [У]: Elder Titan basic-attack physical Cleave (pure trapezoid cone).
-- Uses pure-data elder_titan_cfg values marked [TRIAL_PARAM]; Client-VM safe.
modifier_wc_et_cleave=class({})
function modifier_wc_et_cleave:IsHidden() return true end
function modifier_wc_et_cleave:IsPurgable() return false end
function modifier_wc_et_cleave:DeclareFunctions()
 return {MODIFIER_EVENT_ON_ATTACK_LANDED}
end
function modifier_wc_et_cleave:OnAttackLanded(e)
 if not IsServer() or self._cleaving then return end
 local parent=self:GetParent()
 if not parent or parent:IsNull() or not e or e.attacker~=parent then return end
 local primary=e.target
 if not primary or primary:IsNull() then return end
 if primary.GetTeamNumber and parent.GetTeamNumber and primary:GetTeamNumber()==parent:GetTeamNumber() then return end
 local pct=cfg.cleavePct or 45
 if pct<=0 or not FindUnitsInRadius or not ApplyDamage then return end
 local rStart=cfg.cleaveStartRadius or 150
 local rEnd=cfg.cleaveEndRadius or 320
 local maxDist=cfg.cleaveDistance or 520
 if maxDist<=0 then return end
 local origin=parent:GetAbsOrigin()
 local pPos=primary:GetAbsOrigin()
 local dx,dy=(pPos.x or 0)-(origin.x or 0),(pPos.y or 0)-(origin.y or 0)
 local dLen=math.sqrt(dx*dx+dy*dy)
 if dLen>0.01 then
  dx,dy=dx/dLen,dy/dLen
 else
  local fwd=parent.GetForwardVector and parent:GetForwardVector() or Vector(1,0,0)
  dx,dy=fwd.x or 1,fwd.y or 0
  local fl=math.sqrt(dx*dx+dy*dy)
  if fl>0.01 then dx,dy=dx/fl,dy/fl else dx,dy=1,0 end
 end
 local baseDmg=tonumber(e.original_damage) or tonumber(e.damage) or 0
 if baseDmg<=0 and parent.GetAverageTrueAttackDamage then
  baseDmg=tonumber(parent:GetAverageTrueAttackDamage(primary)) or 0
 end
 if baseDmg<=0 then return end
 local cleaveDmg=baseDmg*(pct/100)
 local units=FindUnitsInRadius(
  parent:GetTeamNumber(),origin,nil,maxDist+rEnd,
  DOTA_UNIT_TARGET_TEAM_ENEMY,
  DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,
  DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
  FIND_ANY_ORDER,false
 )
 self._cleaving=true
 local ok,err=pcall(function()
  for _,v in ipairs(units or {}) do
   if v and v~=primary and not v:IsNull() and (not v.IsAlive or v:IsAlive()) then
    local vp=v:GetAbsOrigin()
    local rx,ry=(vp.x or 0)-(origin.x or 0),(vp.y or 0)-(origin.y or 0)
    local along=rx*dx+ry*dy
    if along>=0 and along<=maxDist then
     local lateral=math.abs(rx*(-dy)+ry*dx)
     local maxLat=rStart+(rEnd-rStart)*(along/maxDist)
     if lateral<=maxLat then
      ApplyDamage({
       victim=v,
       attacker=parent,
       damage=cleaveDmg,
       damage_type=DAMAGE_TYPE_PHYSICAL,
      })
     end
    end
   end
  end
 end)
 self._cleaving=false
 if not ok then print("[WC][ET] cleave error: "..tostring(err)) end
end
