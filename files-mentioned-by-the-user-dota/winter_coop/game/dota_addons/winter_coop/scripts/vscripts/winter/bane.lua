return function(R)
local BossImmunity=require("winter.boss_immunity")
local M,X,C={},R.X,R.config.bane
R.modules.bane=M
local function calc(x)
 local values={x=x}
 for k,p in pairs(C.powers) do values[k]=x*10^p end
 for _,band in ipairs(C.bands) do
  if x>=band.min then for k,p in pairs(band) do if k~="min" then values[k]=x*10^p end end end
 end
 return values
end
R.symCalc=calc
local sym=R.mod("symmetry",{
 MODIFIER_PROPERTY_HEALTH_BONUS,MODIFIER_PROPERTY_MANA_BONUS,MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
 MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
 MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE,MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE,
 MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
 MODIFIER_PROPERTY_MAGICAL_RESISTANCE_DIRECT_MODIFICATION,MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE})
function sym:GetModifierHealthBonus() return self.hp or 0 end
function sym:GetModifierManaBonus() return self.mp or 0 end
function sym:GetModifierPhysicalArmorBonus() return self.armor or 0 end
function sym:GetModifierPreAttack_BonusDamage() return self.damage or 0 end
function sym:GetModifierAttackSpeedBonus_Constant() return self.as or 0 end
function sym:GetModifierAttackRangeBonus() return self.range or 0 end
function sym:GetModifierMoveSpeed_Absolute() return self.move end
function sym:GetModifierMoveSpeed_MaxOverride() return self.move end
function sym:GetModifierConstantHealthRegen() return self.regen or 0 end
function sym:GetModifierConstantManaRegen() return self.manaRegen or 0 end
function sym:GetModifierMagicalResistanceDirectModification() return self.mr or 0 end
local function special(self,e)
 if not e.ability or self:GetStackCount()<1 then return end
 local k=e.ability:GetAbilityName()
 if not k:find("^bane_") then return end
 local v=calc(self:GetStackCount()) local key=e.ability_special_value
 if key=="AbilityManaCost" then return v.cost end
 if key=="AbilityCooldown" then return k=="bane_fiends_grip" and v.ult or v.cd end
 if key=="AbilityCastRange" then return v.cast end
 if key=="fiend_grip_damage" then return v.grip end
 if key=="brain_sap_damage" then return v.sap end
end
function sym:GetModifierOverrideAbilitySpecial(e) return special(self,e) and 1 or 0 end
function sym:GetModifierOverrideAbilitySpecialValue(e) return special(self,e) or 0 end
function sym:AddCustomTransmitterData() return self.data or {} end
function sym:HandleCustomTransmitterData(d) for k,n in pairs(d) do self[k]=n end end
function sym:IsHidden() return false end
function sym:GetTexture() return "bane_ichor_of_nyctasha" end
function sym:OnCreated() if IsServer() then self:SetHasCustomTransmitterData(true) self:StartIntervalThink(.3) end end
function sym:OnDestroy() if IsServer() then self:GetParent().wcNumbers=nil end end
function sym:OnIntervalThink()
 local h=self:GetParent()
 local x=h.wcEqualX
 if not x then return end
 local v=calc(x) h.wcNumbers=v self:SetStackCount(math.floor(x+.5))
 local actual={hp=h:GetMaxHealth(),mp=h:GetMaxMana(),damage=h:GetAverageTrueAttackDamage(nil),range=h:Script_GetAttackRange(),armor=h:GetPhysicalArmorValue(false),as=h:GetDisplayAttackSpeed(),regen=h:GetHealthRegen(),manaRegen=h:GetManaRegen()}
 local d={move=v.move,mr=v.mr-h:GetBaseMagicalResistanceValue()}
 if h.GetMagicalArmorValue then
  local ok,res=pcall(h.GetMagicalArmorValue,h)
  if ok and type(res)=="number" then d.mr=math.max(-100,math.min(100,(self.mr or 0)+v.mr-res*100)) end
 end
 for k,n in pairs(actual) do
  d[k]=(self[k] or 0)+v[k]-n
  if k=="as" then d[k]=math.max(-700,math.min(700,d[k])) end
 end
 self.data=d self:HandleCustomTransmitterData(d)
 h:CalculateStatBonus(true) self:SendBuffRefreshToClients()
end
function M.status(m)
 local h=m.h local v=h.wcNumbers
 if v then return string.format("X %.2f • HP %d • MP %d • Урон %.0f • AS %.0f • Скорость %.0f • Sap %.0f",v.x,h:GetMaxHealth(),h:GetMaxMana(),h:GetAverageTrueAttackDamage(nil),h:GetDisplayAttackSpeed(),h:GetIdealSpeed(),v.sap) end
end
local nightmare=R.mod("mistake",{MODIFIER_PROPERTY_MISS_PERCENTAGE,MODIFIER_EVENT_ON_ATTACK})
function nightmare:GetModifierMiss_Percentage() return 100 end
function nightmare:IsDebuff() return true end
function nightmare:GetEffectName() return X.fx.sleep9 end
function nightmare:OnAttack(e)
 if not IsServer() or e.attacker~=self:GetParent() then return end
 local u=e.attacker local h=self:GetCaster() local victim
 if RollPercentage(C.wrong) then
  for _,v in ipairs(X.all(u,u:GetAbsOrigin(),u:Script_GetAttackRange()+50,true)) do
   if v~=u and v~=e.target and (v.winterFoe or v:IsRealHero()) and X.live(v) then victim=v break end
  end
 end
 self:Destroy()
 if victim then
  R.flash(h,"sap9",u:GetAbsOrigin(),victim:GetAbsOrigin())
  ApplyDamage({victim=victim,attacker=u,damage=u:GetAverageTrueAttackDamage(victim),damage_type=DAMAGE_TYPE_PHYSICAL})
 end
end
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
 local s=h:GetStrength()-(self.s or 0)
 local a=h:GetAgility()-(self.a or 0)
 local i=h:GetIntellect(false)-(self.i or 0)
 local avg=(s+a+i)/3
 if h:HasModifier("modifier_wc_symmetry") then
  h.wcInitialBase=h.wcInitialBase or (h:GetBaseStrength()+h:GetBaseAgility()+h:GetBaseIntellect())/3
  avg=avg+C.initial-h.wcInitialBase
 end
 h.wcEqualX=math.max(1,avg)
 if self.s and math.abs(avg-s-self.s)+math.abs(avg-a-self.a)+math.abs(avg-i-self.i)<.01 then return end
 self.s=avg-s self.a=avg-a self.i=avg-i
 h:CalculateStatBonus(true) self:SendBuffRefreshToClients()
end
local sleep="modifier_bane_nightmare"
local function hit(h,a,u,n,quiet)
 if not X.live(u) or (u:IsInvulnerable() and not (quiet and u:HasModifier(sleep))) then return end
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
 if not X.valid(h) then return end
 local v=h.wcNumbers local u=self:GetParent()
 hit(h,self:GetAbility(),u,v and v.dot or C.dot,true)
 local m=h:FindModifierByName("modifier_winter_gifts")
 if m and m.on[3]==1 and X.live(u) and not BossImmunity.isBoss(u) and not u:HasModifier("modifier_wc_mistake") and RandomFloat(0,100)<(v and v.chance or C.chance) then
  R.buff(h,u,"mistake",-1,self:GetAbility())
 end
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
    return h:AddNewModifier(b:GetCaster() or h,b:GetAbility(),b:GetName(),{duration=h.wcNumbers and h.wcNumbers.stolen or b:GetRemainingTime()})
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
 local n=h.wcNumbers and h.wcNumbers.sap or o:GetSpecialValueFor("brain_sap_damage")
 local center=u:GetAbsOrigin()
 R.flash(h,"sap9",u:GetAbsOrigin(),h:GetAbsOrigin())
 h:EmitSound("Hero_Bane.BrainSap")
 if m.on[2]==1 then steal(h,u,friend) end
 weaken(h,u) hit(h,a,u,n) h:Heal(n*(friend and C.friend or 1),a)
 if h:HasShard() then
  local r=h.wcNumbers and h.wcNumbers.radius or R.val(o,"shard_radius",550)
  R.foes(h,center,r,function(other)
   if other==u then return end
   R.flash(h,"sap9",other:GetAbsOrigin(),h:GetAbsOrigin())
   weaken(h,other) hit(h,a,other,n)
   h:Heal(n*R.val(o,"shard_secondary_target_heal_pct",30)/100,a)
  end)
 end
end)
function sap:CastFilterResultTarget(u)
 local h=self and self.GetCaster and self:GetCaster()
 if not X.valid(h) or not X.valid(u) then return UF_FAIL_CUSTOM end
 if u==h or (u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()==h:GetTeamNumber() and u.IsRealHero and not u:IsRealHero()) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function sap:GetCustomCastErrorTarget() return "#dota_hud_error_cant_cast_on_self" end
function sap:OnProjectileThink_ExtraData(pos,data)
 require("winter.io_r7").thinkTracking(pos,data)
end
function sap:OnProjectileHit_ExtraData(u,p,d)
 if not require("winter.io_r7").endTracking(d) then return true end
 local h=self:GetCaster()
 if X.live(u) and X.valid(h) and not h.wcGone and tonumber(d.epoch)==X.epoch then
  local armor=u:GetPhysicalArmorValue(false)
  hit(h,self,u,d.damage*(1-.06*armor/(1+.06*math.abs(armor))),true)
 end
 return true
end
function M.attack(m,e,h,on)
 if on[1]~=1 then return end
 local n=0 local a=h:FindAbilityByName("wc_sap")
 if not X.valid(a) then return end
 R.foes(h,h:GetAbsOrigin(),h:Script_GetAttackRange()+200,function(u)
  if u~=e.target and n<C.shots and u:HasModifier(sleep) and not u:IsInvisible() then
   n=n+1
   require("winter.io_r7").track({Target=u,Source=h,Ability=a,EffectName=X.fx.arrow9,iMoveSpeed=h:GetProjectileSpeed(),bDodgeable=true,iSourceAttachment=DOTA_PROJECTILE_ATTACHMENT_ATTACK_1,ExtraData={damage=h:GetAverageTrueAttackDamage(u)*C.factor,epoch=X.epoch}})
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
  R.foes(h,p,h.wcNumbers and h.wcNumbers.radius or C.radius,function(v)
   local dist=(v:GetAbsOrigin()-p):Length2D()
   if not seen[v] and not BossImmunity.isBoss(v) and not v:HasModifier(sleep) and not v:IsMagicImmune() and dist<best then nextUnit=v best=dist end
  end)
  if not nextUnit then return end
  u=nextUnit seen[u]=true count=count+1
  R.flash(h,"sap9",p,u:GetAbsOrigin())
  weaken(h,u)
  if not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,sleep,{duration=a:GetDuration()}) end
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
 local h=self and self.GetCaster and self:GetCaster()
 local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("bane_fiends_grip") or nil
 if o and type(o.GetChannelTime)=="function" then
  local v=o:GetChannelTime()
  if type(v)=="number" then return v end
 end
 if self and self.BaseClass and type(self.BaseClass.GetChannelTime)=="function" then
  local v=self.BaseClass.GetChannelTime(self)
  if type(v)=="number" then return v end
 end
 return 0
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
 if not X.live(u) or not BossImmunity.isBoss(u) or u.wcPractice then return false end
 local h=o:GetCaster() local a=h:FindAbilityByName("wc_gripboss")
 if not a or not o:IsFullyCastable() then return true end
 a:SetLevel(o:GetLevel()) a:SetHidden(false) a:EndCooldown()
 ExecuteOrderFromTable({UnitIndex=h:entindex(),OrderType=DOTA_UNIT_ORDER_CAST_TARGET,TargetIndex=u:entindex(),AbilityIndex=a:entindex(),Queue=e.queue==1})
 return true
end
function M.sync(m,e,h,on)
 if X.live(h) and not h:HasModifier("modifier_wc_equal9") then R.buff(h,h,"equal9",-1,nil) end
 if on[4]==1 and X.live(h) and not h:HasModifier("modifier_wc_symmetry") then R.buff(h,h,"symmetry",-1,nil) elseif on[4]==0 then h:RemoveModifierByName("modifier_wc_symmetry") end
 R.swap(m,"weak",true) R.swap(m,"sap",true)
 local a=h:FindAbilityByName("wc_gripboss") or h:AddAbility("wc_gripboss")
 if a and not h:IsChanneling() and h:GetCurrentActiveAbility()~=a then a:SetHidden(true) a:SetActivated(true) end
 local innate=h:FindAbilityByName("bane_ichor_of_nyctasha")
 if innate then innate:SetActivated(false) h:RemoveModifierByName("modifier_bane_ichor_of_nyctasha") end
end
end
