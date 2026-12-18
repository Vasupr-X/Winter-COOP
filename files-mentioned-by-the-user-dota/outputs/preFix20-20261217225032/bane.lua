return function(R)
local M,X,C={},R.X,R.config.bane
R.modules.bane=M
local stats=R.mod("equal9",{MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,MODIFIER_PROPERTY_STATS_AGILITY_BONUS,MODIFIER_PROPERTY_STATS_INTELLECT_BONUS})
function stats:GetModifierBonusStats_Strength() return self.s or 0 end
function stats:GetModifierBonusStats_Agility() return self.a or 0 end
function stats:GetModifierBonusStats_Intellect() return self.i or 0 end
function stats:AddCustomTransmitterData() return {s=self.s,a=self.a,i=self.i} end
function stats:HandleCustomTransmitterData(d) self.s=d.s self.a=d.a self.i=d.i end
function stats:OnCreated()
 if IsServer() then self:SetHasCustomTransmitterData(true) self:StartIntervalThink(.25) end
end
function stats:OnIntervalThink()
 local h=self:GetParent()
 local s=h:GetStrength()-h:GetBaseStrength()-(self.s or 0)
 local a=h:GetAgility()-h:GetBaseAgility()-(self.a or 0)
 local i=h:GetIntellect()-h:GetBaseIntellect()-(self.i or 0)
 local avg=(s+a+i)/3
 if self.s and math.abs(avg-s-self.s)+math.abs(avg-a-self.a)<.01 then return end
 self.s=avg-s self.a=avg-a self.i=avg-i
 h:CalculateStatBonus(true) self:SendBuffRefreshToClients()
end
local sleep="modifier_bane_nightmare"
local function hit(h,a,u,n,quiet)
 if not X.live(u) or u:IsInvulnerable() then return end
 if quiet and u:HasModifier(sleep) and u:GetHealth()>n then
  u:SetHealth(math.max(1,u:GetHealth()-n)) X.log("SLEEP_HIT",h,u,n)
 else
  ApplyDamage({attacker=h,victim=u,ability=a,damage=n,damage_type=DAMAGE_TYPE_PURE})
 end
end
R.skill("weak","bane_enfeeble",function() end)
local curse=R.mod("curse9",{MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING})
function curse:IsDebuff() return true end
function curse:IsPurgable() return true end
function curse:GetModifierPreAttack_BonusDamage() return -C.reduce end
function curse:GetModifierStatusResistanceStacking() return -C.status end
function curse:GetEffectName() return X.fx.weak9 end
function curse:OnCreated() if IsServer() then self:StartIntervalThink(1) end end
function curse:OnIntervalThink()
 local h=self:GetCaster()
 if X.valid(h) then hit(h,self:GetAbility(),self:GetParent(),C.dot,true) end
end
local function weaken(h,u)
 if X.live(u) and u:GetTeamNumber()~=h:GetTeamNumber() and not h:PassivesDisabled() then
  R.buff(h,u,"curse9",C.life,h:FindAbilityByName("wc_weak"))
 end
end
local allowed={}
for _,k in ipairs({"stunned","silence","disarmed","rooted","sven_warcry","sven_gods_strength","item_mask_of_madness_berserk","rune_haste","rune_doubledamage","rune_regen","rune_arcane","ogre_magi_bloodlust","windrunner_windrun","lycan_howl","crystal_maiden_frostbite","lich_frost_shield","drow_ranger_frost_arrows_slow","wc_rockslow","wc_curse9"}) do allowed["modifier_"..k]=true end
local function steal(h,u,friend)
 for _,b in ipairs(u:FindAllModifiers()) do
  if X.valid(b) and allowed[b:GetName()] and b:IsDebuff()==friend and b:GetRemainingTime()>0 and not h:HasModifier(b:GetName()) then
   local ok,copy=pcall(function()
    return h:AddNewModifier(b:GetCaster() or h,b:GetAbility(),b:GetName(),{duration=b:GetRemainingTime()})
   end)
   if ok and X.valid(copy) and X.valid(b) then
    copy:SetStackCount(b:GetStackCount()) X.log("SAP_TRANSFER",h,u,b:GetName()) b:Destroy()
   end
  end
 end
end
local sap=R.skill("sap","bane_brain_sap",function(m,a,o,h,u)
 if not X.live(u) or u==h then return end
 local friend=h:GetTeamNumber()==u:GetTeamNumber()
 if not friend and u:TriggerSpellAbsorb(a) then return end
 local n=o:GetSpecialValueFor("brain_sap_damage")
 R.flash(h,"sap9",u:GetAbsOrigin(),h:GetAbsOrigin())
 h:EmitSound("Hero_Bane.BrainSap")
 if m.on[2]==1 then steal(h,u,friend) end
 weaken(h,u) hit(h,a,u,n) h:Heal(n*(friend and C.friend or 1),a)
end)
function sap:CastFilterResultTarget(u)
 if u==self:GetCaster() then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function sap:GetCustomCastErrorTarget() return "#dota_hud_error_cant_cast_on_self" end
function sap:OnProjectileHit_ExtraData(u,p,d)
 local h=self:GetCaster()
 if X.live(u) and X.valid(h) and not h.wcGone and d.epoch==X.epoch then
  local armor=u:GetPhysicalArmorValue(false)
  hit(h,self,u,d.damage*(1-.06*armor/(1+.06*math.abs(armor))),true)
 end
 return true
end
function M.attack(m,e,h,on)
 if on[1]~=1 then return end
 local n=0 local a=h:FindAbilityByName("wc_sap")
 R.foes(h,h:GetAbsOrigin(),h:Script_GetAttackRange(),function(u)
  if u~=e.target and n<C.shots and u:HasModifier(sleep) and h:CanEntityBeSeenByMyTeam(u) then
   n=n+1
   ProjectileManager:CreateTrackingProjectile({Target=u,Source=h,Ability=a,EffectName=X.fx.arrow9,iMoveSpeed=h:GetProjectileSpeed(),bDodgeable=true,iSourceAttachment=DOTA_PROJECTILE_ATTACHMENT_ATTACK_1,ExtraData={damage=h:GetAverageTrueAttackDamage(u)*C.factor,epoch=X.epoch}})
  end
 end)
end
function M.cast(m,e,h,on)
 if e.unit~=h then return end
 local a=e.ability local k=a:GetAbilityName()
 if k~="bane_nightmare" and k~="bane_fiends_grip" then return end
 local u=e.target or a:GetCursorTarget()
 if not X.live(u) then return end
 weaken(h,u)
 if k~="bane_nightmare" or on[1]~=1 then return end
 local seen={[u]=true} local count=0
 X.timer(h,C.delay,function()
  if not X.live(u) or count>=C.bounces then return end
  local p=u:GetAbsOrigin() local nextUnit local best=C.radius+1
  R.foes(h,p,C.radius,function(v)
   local dist=(v:GetAbsOrigin()-p):Length2D()
   if not seen[v] and not v:HasModifier(sleep) and not v:IsMagicImmune() and dist<best then nextUnit=v best=dist end
  end)
  if not nextUnit then return end
  u=nextUnit seen[u]=true count=count+1
  R.flash(h,"sap9",p,u:GetAbsOrigin())
  weaken(h,u)
  u:AddNewModifier(h,a,sleep,{duration=a:GetDuration()})
  u:EmitSound("Hero_Bane.Nightmare")
  return C.delay
 end)
end
local grip=R.skill("gripboss","bane_fiends_grip",function(m,a,o,h,u)
 if not X.live(u) then return end
 o:StartCooldown(a:GetCooldownTimeRemaining())
 a.victim=u a.elapsed=0 a.base=o
 weaken(h,u)
 a.fx=X.particle("grip9",nil,nil,u)
 h:EmitSound("Hero_Bane.FiendsGrip")
end)
function grip:GetChannelTime()
 local o=self:GetCaster():FindAbilityByName("bane_fiends_grip")
 return o and o:GetChannelTime() or 0
end
function grip:OnChannelThink(dt)
 local h=self:GetCaster() local u=self.victim local o=self.base
 if not X.live(u) then h:InterruptChannel() return end
 self.elapsed=self.elapsed+dt
 local step=o:GetSpecialValueFor("fiend_grip_tick_interval")
 if self.elapsed>=step then
  self.elapsed=self.elapsed-step
  h:GiveMana(u:GetMaxMana()*o:GetSpecialValueFor("fiend_grip_mana_drain")*.01*step)
  hit(h,self,u,o:GetSpecialValueFor("fiend_grip_damage")*step)
 end
end
function grip:OnChannelFinish()
 if self.fx then X.cut(self.fx) self.fx=nil end
 self:GetCaster():StopSound("Hero_Bane.FiendsGrip") self.victim=nil
end
function R.bossOrder(e)
 if e.order_type~=DOTA_UNIT_ORDER_CAST_TARGET or (e.entindex_ability or 0)<=0 then return false end
 local o=EntIndexToHScript(e.entindex_ability)
 if not X.valid(o) or o:GetAbilityName()~="bane_fiends_grip" then return false end
 local u=EntIndexToHScript(e.entindex_target)
 if not X.live(u) or not u.boss or u.wcPractice then return false end
 local h=o:GetCaster() local a=h:FindAbilityByName("wc_gripboss")
 if not a or not o:IsCooldownReady() then return true end
 a:SetLevel(o:GetLevel()) a:EndCooldown()
 ExecuteOrderFromTable({UnitIndex=h:entindex(),OrderType=DOTA_UNIT_ORDER_CAST_TARGET,TargetIndex=u:entindex(),AbilityIndex=a:entindex(),Queue=e.queue==1})
 return true
end
function M.sync(m,e,h)
 R.swap(m,"weak",true) R.swap(m,"sap",true)
 local a=h:FindAbilityByName("wc_gripboss") or h:AddAbility("wc_gripboss")
 if a then a:SetHidden(true) a:SetActivated(true) end
 if h:HasAbility("bane_ichor_of_nyctasha") then h:RemoveAbility("bane_ichor_of_nyctasha") end
 if X.live(h) and not h:HasModifier("modifier_wc_equal9") then R.buff(h,h,"equal9",-1,nil) end
end
end
