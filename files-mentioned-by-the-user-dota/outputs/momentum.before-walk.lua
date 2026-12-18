return function(R)
local X=R.X
local cfg=require("winter.complex_cfg")
local C=cfg.run
X.fx.rush="particles/units/heroes/hero_primal_beast/primal_beast_onslaught_charge_active.vpcf"
local P,S={},{}
R.modules.primal_beast=P R.modules.sven=S
R.skill("momentum","primal_beast_onslaught",function() end,true)
local M=R.mod("momentum",{MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,MODIFIER_PROPERTY_MOVESPEED_LIMIT,MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE,MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS,MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,MODIFIER_PROPERTY_OVERRIDE_ANIMATION})
function M:GetTexture() return "primal_beast_onslaught" end
function M:GetModifierMoveSpeedBonus_Constant() return self:GetStackCount() end
function M:GetModifierMoveSpeed_Limit() return C.cap end
function M:GetActivityTranslationModifiers() if self.active then return "onslaught" end end
function M:GetModifierMoveSpeed_MaxOverride() return C.cap end
function M:GetModifierIgnoreMovespeedLimit() return 1 end
function M:GetOverrideAnimation() if self.active then return ACT_DOTA_RUN end end
function M:CheckState() return {[MODIFIER_STATE_NO_UNIT_COLLISION]=self.active==true} end
local run=R.mod("running",{MODIFIER_PROPERTY_OVERRIDE_ANIMATION,MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS},{[MODIFIER_STATE_NO_UNIT_COLLISION]=true})
function run:GetOverrideAnimation() return ACT_DOTA_RUN end
function run:GetActivityTranslationModifiers() return "onslaught" end
function run:IsHidden() return true end
local function stop(b)
 if b.active then
  b.active=false X.cut(b.fx) b:GetParent():RemoveModifierByName("modifier_wc_running")
  b:GetParent():StopSound("Hero_PrimalBeast.Onslaught")
 end
end
function M:OnDestroy() if IsServer() then stop(self) end end
local shard=R.mod("uproarShard",{MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE,MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING})
function shard:GetModifierOverrideAbilitySpecial(e)
 if e.ability and e.ability:GetAbilityName()=="primal_beast_uproar" and e.ability_special_value=="stack_limit" then return 1 end
 return 0
end
function shard:GetModifierOverrideAbilitySpecialValue(e)
 return e.ability:GetLevelSpecialValueNoOverride("stack_limit",e.ability_special_level)+2
end
function shard:GetModifierStatusResistanceStacking()
 local h=self:GetParent()
 return 8*h:GetModifierStackCount("modifier_primal_beast_uproar",h)
end
function P.sync(m,e,h,on)
 if h:HasShard() and not h:HasModifier("modifier_wc_uproarShard") then R.buff(h,h,"uproarShard",-1,h:FindAbilityByName("primal_beast_uproar")) end
 local a=R.swap(m,"momentum",on[1]==1)
 local o=h:FindAbilityByName("primal_beast_onslaught")
 if a and o and on[1]==1 and a:GetLevel()>o:GetLevel() then o:SetLevel(a:GetLevel()) end
 if on[1]~=1 then h:RemoveModifierByName("modifier_wc_momentum") end
 local rock=h:FindAbilityByName("primal_beast_rock_throw")
 if rock and on[3]~=1 then rock:SetHidden(false) rock:SetActivated(true) if rock:GetLevel()==0 then rock:SetLevel(1) end end
end
function P.tick(m,e,h,on)
 if on[1]~=1 or not X.live(h) then return end
 local a=h:FindAbilityByName("primal_beast_onslaught")
 if not a or a:GetLevel()==0 then return end
 local b=h:FindModifierByName("modifier_wc_momentum") or R.buff(h,h,"momentum",-1,a)
 if not b then return end
 local t,p=X.now(),h:GetAbsOrigin()
 local dt=math.min(.15,t-(b.t or t))
 local distance=(p-(b.p or p)):Length2D()
 b.t=t b.p=p
 local moving=h:IsMoving() and distance>.1 and distance<C.cap*dt+16 and not h:HasModifier("modifier_wc_flight") and not h:IsStunned() and not h:IsRooted() and not h:IsCurrentlyHorizontalMotionControlled() and not h:PassivesDisabled()
 local actual=h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)
 local base=b.base or math.min(C.threshold,actual)
 if not b.base then b.base=base b.initial=actual end
 if moving then
  b.time=(b.time or 0)+dt
  local target=base+(C.threshold-base)*math.min(1,b.time/C.seconds)+C.gain*math.max(0,b.time-C.seconds)
  b.bonus=math.max(0,math.min(C.cap,target)-b.initial)
 else
  b.time=0 b.bonus=math.max(0,(b.bonus or 0)-C.loss*dt)
  if b.bonus==0 then b.base=nil end
 end
 b:SetStackCount(math.floor(b.bonus+.5))
 m.speed=h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)
 m.running=moving and b.time>=C.seconds and m.speed>=C.threshold
 if not m.running then stop(b) return end
 if not b.active then
  R.buff(h,h,"running",-1,a) b.active=true b.fx=X.particle("rush",nil,nil,h)
  h:EmitSound("Hero_PrimalBeast.Onslaught.Cast") h:EmitSound("Hero_PrimalBeast.Onslaught") m:record(1)
 end
 b.hit=b.hit or {}
 local touching={}
 R.foes(h,p,R.val(a,"knockback_radius",190),function(u)
  touching[u]=true
  if (b.touch and b.touch[u]) or (b.hit[u] or 0)>t then return end
  b.hit[u]=t+C.recontact
  X.pop("eat",u:GetAbsOrigin(),190) u:EmitSound("Hero_PrimalBeast.Onslaught.Hit")
  X.hurt(h,a,u,a:GetSpecialValueFor("knockback_damage"),true)
  if X.live(u) and not u.boss then
   local d=R.val(a,"knockback_duration",.2)
   u:AddNewModifier(h,a,"modifier_knockback",{duration=d,knockback_duration=d,knockback_distance=R.val(a,"knockback_distance",200),knockback_height=60,center_x=p.x,center_y=p.y,center_z=p.z})
   u:AddNewModifier(h,a,"modifier_stunned",{duration=a:GetSpecialValueFor("stun_duration")})
  end
 end)
 b.touch=touching
 for u,v in pairs(b.hit) do if v<=t then b.hit[u]=nil end end
end
function P.status(m) if m.on[1]==1 then return ("Onslaught %d / 750  %s"):format(m.speed or 0,m.running and "ON" or "...") end end
local B=R.mod("pressure",{MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE,MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS})
function B:GetTexture() return "sven_gods_strength" end
function B:GetModifierBaseDamageOutgoing_Percentage() return self:GetStackCount()-50 end
function B:GetModifierPhysicalArmorBonus() return self:GetParent():GetPhysicalArmorBaseValue()*(50-self:GetStackCount())/100 end
function B:GetModifierMagicalResistanceBonus() return self:GetParent():GetBaseMagicalResistanceValue()*(50-self:GetStackCount())/100 end
function S.attack(m,e,h,on)
 if on[4]==1 and e.target==h and e.attacker and e.attacker.winterFoe then
  m.pressure=m.pressure or {} m.pressure[e.attacker]=X.now()+cfg.pressure.life
 end
end
function S.tick(m,e,h,on)
 if on[4]~=1 or not X.live(h) then h:RemoveModifierByName("modifier_wc_pressure") return end
 local n=0
 for u,t in pairs(m.pressure or {}) do if X.live(u) and t>X.now() then n=n+1 else m.pressure[u]=nil end end
 local v=50 local curve=cfg.pressure.curve
 for i=2,#curve do
  local a,b=curve[i-1],curve[i]
  if n>a[1] then v=a[2]+(b[2]-a[2])*math.min(1,(n-a[1])/(b[1]-a[1])) end
 end
 local b=h:FindModifierByName("modifier_wc_pressure") or R.buff(h,h,"pressure",-1,nil)
 if b then b:SetStackCount(math.floor(50+v+.5)) end
end
end