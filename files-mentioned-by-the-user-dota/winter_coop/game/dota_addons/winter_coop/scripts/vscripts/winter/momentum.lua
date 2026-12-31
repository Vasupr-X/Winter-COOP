return function(R)
local X=R.X
local cfg=require("winter.complex_cfg")
local BossImmunity=require("winter.boss_immunity")
local C=cfg.run
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 return (okV and type(val)=="number") and val or 0
end
X.fx.rush="particles/units/heroes/hero_primal_beast/primal_beast_onslaught_charge_active.vpcf"
local P,S={},{}
R.modules.primal_beast=P R.modules.sven=S
R.skill("momentum","primal_beast_onslaught",function() end,true)
local M=R.mod("momentum",{MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,MODIFIER_PROPERTY_MOVESPEED_LIMIT,MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE,MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS,MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,MODIFIER_PROPERTY_OVERRIDE_ANIMATION})
function M:OnCreated()
 self.cap=C.cap
 if IsServer() and self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
end
function M:AddCustomTransmitterData()
 return {cap=self.cap or C.cap}
end
function M:HandleCustomTransmitterData(d)
 if not d then return end
 self.cap=tonumber(d.cap) or C.cap
end
function M:GetTexture() return "primal_beast_onslaught" end
function M:GetModifierMoveSpeedBonus_Constant() return self:GetStackCount() end
function M:GetModifierMoveSpeed_Limit() return self.cap or C.cap end
function M:GetActivityTranslationModifiers() if self.active then return "onslaught" end end
function M:GetModifierMoveSpeed_MaxOverride() return self.cap or C.cap end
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
 if e and e.ability and (not e.ability.IsNull or not e.ability:IsNull()) and e.ability.GetAbilityName and e.ability:GetAbilityName()=="primal_beast_uproar" and e.ability_special_value=="stack_limit" then return 1 end
 return 0
end
function shard:GetModifierOverrideAbilitySpecialValue(e)
 if not e or not e.ability or (e.ability.IsNull and e.ability:IsNull()) or not e.ability.GetLevelSpecialValueNoOverride then return 0 end
 return (e.ability:GetLevelSpecialValueNoOverride("stack_limit",e.ability_special_level or 0) or 0)+2
end
function shard:GetModifierStatusResistanceStacking()
 local h=self.GetParent and self:GetParent()
 if not h or (h.IsNull and h:IsNull()) or not h.GetModifierStackCount then return 0 end
 return 8*(h:GetModifierStackCount("modifier_primal_beast_uproar",h) or 0)
end
local colossal=R.mod("colossalSf",{MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE})
local COLOSSAL_KEYS={base_slow_resist=true,slow_resistance_per_threshold=true,aoe_per_threshold=true}
-- UNVERIFIED_L3: confirm live patch-7052 primal_beast_colossal KV keys & dynamic refresh under OVERRIDE_ABILITY_SPECIAL.
function colossal:IsHidden() return true end
function colossal:IsPurgable() return false end
function colossal:RemoveOnDeath() return false end
function colossal:OnCreated()
 self.pct=0
 if IsServer() and self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
end
function colossal:AddCustomTransmitterData() return {pct=self.pct or 0} end
function colossal:HandleCustomTransmitterData(d) if d then self.pct=tonumber(d.pct) or 0 end end
function colossal:GetModifierOverrideAbilitySpecial(e)
 if e and e.ability and (not e.ability.IsNull or not e.ability:IsNull()) and e.ability.GetAbilityName
  and e.ability:GetAbilityName()=="primal_beast_colossal" and COLOSSAL_KEYS[e.ability_special_value] then
  return (self.pct or 0)>0 and 1 or 0
 end
 return 0
end
function colossal:GetModifierOverrideAbilitySpecialValue(e)
 if not e or not e.ability or (e.ability.IsNull and e.ability:IsNull()) or not e.ability.GetLevelSpecialValueNoOverride then return 0 end
 local base=e.ability:GetLevelSpecialValueNoOverride(e.ability_special_value,e.ability_special_level or 0) or 0
 return base*(1+(self.pct or 0)/100)
end
local function syncColossal(h)
 if not X.live(h) or not h.FindModifierByName then return end
 local colPct=sfStat(h,"primal_beast_18")
 if colPct>0 then
  local ab=h.FindAbilityByName and h:FindAbilityByName("primal_beast_colossal") or nil
  local cb=h:FindModifierByName("modifier_wc_colossalSf") or R.buff(h,h,"colossalSf",-1,ab)
  if cb then
   local changed=math.abs((cb.pct or 0)-colPct)>=0.05
   cb.pct=colPct
   if changed and cb.SendBuffRefreshToClients then cb:SendBuffRefreshToClients() end
  end
 elseif h.RemoveModifierByName then
  h:RemoveModifierByName("modifier_wc_colossalSf")
 end
end
function P.sync(m,e,h,on)
 local a=R.swap(m,"momentum",on[1]==1)
 local o=h:FindAbilityByName("primal_beast_onslaught")
 if a and o and on[1]==1 and a:GetLevel()>o:GetLevel() then o:SetLevel(a:GetLevel()) end
 if on[1]~=1 then h:RemoveModifierByName("modifier_wc_momentum") m.running=false m.speed=nil end
 if h:HasModifier("modifier_item_aghanims_shard") and not h:HasModifier("modifier_wc_uproarShard") then R.buff(h,h,"uproarShard",-1,h:FindAbilityByName("primal_beast_uproar")) end
 syncColossal(h)
 local rock=h:FindAbilityByName("primal_beast_rock_throw")
 if rock and on[3]~=1 then rock:SetHidden(false) rock:SetActivated(true) if rock:GetLevel()==0 then rock:SetLevel(1) end end
end
function P.tick(m,e,h,on)
 if not X.live(h) then return end
 syncColossal(h)
 if on[1]~=1 then return end
 local a=h:FindAbilityByName("primal_beast_onslaught")
 if not a or a:GetLevel()==0 then return end
 local passive=h:FindAbilityByName("wc_momentum")
 local b=h:FindModifierByName("modifier_wc_momentum") or R.buff(h,h,"momentum",-1,passive or a)
 if not b then return end
 local t,p=X.now(),h:GetAbsOrigin()
 local dt=math.max(0,math.min(.2,t-(b.t or t)))
 b.t=t
 -- Position updates and modifier ticks can occur on different frames.
 local elapsed=t-(b.sampleAt or t)
 local distance=(p-(b.samplePos or p)):Length2D()
 local cap=C.cap+sfStat(h,"primal_beast_5")
 local prevCap=b.cap or C.cap
 b.cap=cap
 if math.abs(prevCap-cap)>=0.05 and b.SendBuffRefreshToClients then b:SendBuffRefreshToClients() end
 local rampMult=1+sfStat(h,"primal_beast_4")/100
 if rampMult<=0 then rampMult=1 end
 local effSeconds=C.seconds/rampMult
 local effGain=C.gain*rampMult
 local forced=h:HasModifier("modifier_wc_flight") or h:HasModifier("modifier_knockback") or h:IsStunned() or h:IsRooted() or (h.IsHexed and h:IsHexed()) or h:IsCurrentlyHorizontalMotionControlled() or h:IsCurrentlyVerticalMotionControlled() or h:PassivesDisabled()
 local moved=distance>.5 and distance<=cap*elapsed+24 and elapsed<=.25
 if forced or not b.samplePos or distance>.5 or elapsed>.15 then
  b.sampleAt=t b.samplePos=Vector(p.x,p.y,p.z)
 end
 if forced or (distance>.5 and not moved) then b.lastWalk=nil
 elseif moved then b.lastWalk=t end
 local moving=b.lastWalk~=nil and t-b.lastWalk<=.15
 local actual=h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)
 local baseWithoutMomentum=math.max(100,actual-(b:GetStackCount() or 0))
 if not b.initial then b.initial=baseWithoutMomentum end
 if moving then
  local first=math.min(effSeconds,(b.time or 0)+dt)-math.min(effSeconds,b.time or 0)
  b.time=math.min(effSeconds+1,(b.time or 0)+dt)
  local rate=math.max(0,C.threshold-b.initial)/effSeconds
  local maxBonus=math.max(0,cap-baseWithoutMomentum)
  b.bonus=math.min(maxBonus,(b.bonus or 0)+first*rate+(dt-first)*effGain)
 else
  b.time=0 b.bonus=math.max(0,(b.bonus or 0)-C.loss*dt)
  if b.bonus==0 then b.initial=nil end
 end
 local stacks=math.floor(b.bonus+.5)
 if stacks~=b:GetStackCount() then b:SetStackCount(stacks) end
 m.walkTime=b.time
 m.cap=cap
 m.effSeconds=effSeconds
 m.speed=h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)
 m.running=moving and b.time>=effSeconds and m.speed>=C.threshold
 if not m.running then stop(b) return end
 if not b.active then
  R.buff(h,h,"running",-1,a) b.active=true b.fx=X.particle("rush",nil,nil,h)
  h:EmitSound("Hero_PrimalBeast.Onslaught.Cast") h:EmitSound("Hero_PrimalBeast.Onslaught") m:record(1)
 end
 b.hit=b.hit or {}
 local touching={}
 local shaken=false
 R.foes(h,p,R.val(a,"knockback_radius",190),function(u)
  touching[u]=true
  if (b.touch and b.touch[u]) or (b.hit[u] or 0)>t then return end
  b.hit[u]=t+C.recontact
  local upos=u:GetAbsOrigin()
  -- R7 §17.3.1: Heavy Onslaught collision feedback (impact + shockwave FX, camera shake, hit SFX)
  X.pop("eat",upos,190) X.pop("slam",upos,190) u:EmitSound("Hero_PrimalBeast.Onslaught.Hit")
  if not shaken and ScreenShake then shaken=true ScreenShake(upos,8,90,0.28,700,0,true) end
  h._wcMomentumDmgActive=true
  local okCol,errCol=pcall(function()
   X.hurt(h,a,u,(a:GetSpecialValueFor("knockback_damage") or 0)+sfStat(h,"primal_beast_1"),true)
   if X.live(u) and not BossImmunity.isBoss(u) then
    local d=R.val(a,"knockback_duration",.2)
    u:AddNewModifier(h,a,"modifier_knockback",{duration=d,knockback_duration=d,knockback_distance=R.val(a,"knockback_distance",200),knockback_height=60,center_x=p.x,center_y=p.y,center_z=p.z})
    u:AddNewModifier(h,a,"modifier_stunned",{duration=(a:GetSpecialValueFor("stun_duration") or 0)+sfStat(h,"primal_beast_2")})
   end
  end)
  h._wcMomentumDmgActive=nil
  if not okCol then error(errCol,0) end
 end)
 b.touch=touching
 for u,v in pairs(b.hit) do if v<=t then b.hit[u]=nil end end
end
function P.status(m)
 if m.on[1]==1 then
  local cap=m.cap or C.cap
  local secs=m.effSeconds or C.seconds
  local fmt=(secs==math.floor(secs)) and "%.1f / %d s" or "%.1f / %.1f s"
  return ("Onslaught %d / %d  %s"):format(m.speed or 0,cap,m.running and "ON" or fmt:format(math.min(secs,m.walkTime or 0),secs))
 end
end
-- R7 §17.3.2: Sven G4 Innate (sven_wrath_of_god) Armor <-> Attack coupling [П].
-- Cached values updated strictly in S.tick (zero recursion inside modifier property getters).
S.CFG=cfg.pressure
local function clamp(x,lo,hi) return math.max(lo,math.min(hi,x)) end
local function pressureCurve(n)
 local curve=S.CFG.curve
 local v=curve[1][2]
 for i=2,#curve do
  local a,b=curve[i-1],curve[i]
  if n>a[1] then v=a[2]+(b[2]-a[2])*math.min(1,(n-a[1])/(b[1]-a[1])) end
 end
 return v
end
local B=R.mod("pressure",{MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE,MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS})
function B:IsHidden() return false end
function B:GetTexture() return "sven_wrath_of_god" end
function B:OnCreated()
 self.dmgPct=0 self.dmgBonus=0 self.armorBonus=0 self.mrBonus=0
 if IsServer() and self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
end
function B:AddCustomTransmitterData()
 return {dmgPct=self.dmgPct or 0,dmgBonus=self.dmgBonus or 0,armorBonus=self.armorBonus or 0,mrBonus=self.mrBonus or 0}
end
function B:HandleCustomTransmitterData(d)
 if not d then return end
 self.dmgPct=tonumber(d.dmgPct) or 0
 self.dmgBonus=tonumber(d.dmgBonus) or 0
 self.armorBonus=tonumber(d.armorBonus) or 0
 self.mrBonus=tonumber(d.mrBonus) or 0
end
function B:GetModifierBaseDamageOutgoing_Percentage() return self.dmgPct or 0 end
function B:GetModifierPreAttack_BonusDamage() return self.dmgBonus or 0 end
function B:GetModifierPhysicalArmorBonus() return self.armorBonus or 0 end
function B:GetModifierMagicalResistanceBonus() return self.mrBonus or 0 end
function S.attack(m,e,h,on)
 if on[4]==1 and e.target==h and e.attacker and e.attacker.winterFoe then
  m.pressure=m.pressure or {} m.pressure[e.attacker]=X.now()+S.CFG.life
 end
end
function S.tick(m,e,h,on)
 if on[4]~=1 or not X.live(h) then
  m.pressure=nil m.svenInnate=nil
  h:RemoveModifierByName("modifier_wc_pressure")
  return
 end
 if m._inPressureTick then return end
 m._inPressureTick=true
 local ok,err=pcall(function()
  local pc=S.CFG
  local t=X.now()
  local n=0
  for u,exp in pairs(m.pressure or {}) do
   if X.live(u) and exp>t then n=n+1 else m.pressure[u]=nil end
  end
  local v=pressureCurve(n)
  local b=h:FindModifierByName("modifier_wc_pressure") or R.buff(h,h,"pressure",-1,nil)
  if not b then return end
  -- Strip our own modifier's previous contribution so there is zero feedback loop.
  local prevPct=b.dmgPct or 0
  local prevFlat=b.dmgBonus or 0
  local prevArmor=b.armorBonus or 0
  local rawAtk=(h.GetAverageTrueAttackDamage and h:GetAverageTrueAttackDamage(nil)) or 0
  local baseMin=(h.GetBaseDamageMin and h:GetBaseDamageMin()) or rawAtk
  local baseMax=(h.GetBaseDamageMax and h:GetBaseDamageMax()) or baseMin
  local baseAtk=0.5*(baseMin+baseMax)
  local extAtk=rawAtk-prevFlat-baseAtk*(prevPct/100)
  local atkGain=clamp(extAtk-baseAtk,0,pc.maxAtkGain or 600)
  local baseArmor=(h.GetPhysicalArmorBaseValue and h:GetPhysicalArmorBaseValue()) or 0
  local rawArmor=(h.GetPhysicalArmorValue and h:GetPhysicalArmorValue(false)) or baseArmor
  local extArmor=math.max(0,rawArmor-prevArmor)
  local extArmorGain=clamp(extArmor-baseArmor,0,pc.maxArmorInput or 80)
  local baseMR=(h.GetBaseMagicalResistanceValue and h:GetBaseMagicalResistanceValue()) or 25
  local dmgPct=clamp(v,pc.minDmgPct or -50,pc.maxDmgPct or 50)
  local eff=1+sfStat(h,"sven_16")/100
  local dmgBonus=clamp(extArmorGain*(pc.dmgPerArmor or 0)*eff,0,(pc.maxDmgBonus or 120)*eff)
  local armorFromAtk=clamp(atkGain*(pc.armorPerAtkGain or 0)*eff,0,(pc.maxArmorFromAtk or 18)*eff)
  local armorFromCurve=(-v)*(pc.armorPerCurvePct or 0.16)
  local armorBonus=clamp(armorFromAtk+armorFromCurve,pc.minArmorTotal or -8,pc.maxArmorTotal or 28)
  local mrBonus=clamp(baseMR*(-v)/100,-baseMR,baseMR)
  local changed=math.abs((b.dmgPct or 0)-dmgPct)>=0.05
   or math.abs((b.dmgBonus or 0)-dmgBonus)>=0.05
   or math.abs((b.armorBonus or 0)-armorBonus)>=0.05
   or math.abs((b.mrBonus or 0)-mrBonus)>=0.05
  b.dmgPct=dmgPct b.dmgBonus=dmgBonus b.armorBonus=armorBonus b.mrBonus=mrBonus
  local stackChanged=b:GetStackCount()~=n
  if stackChanged then b:SetStackCount(n) end
  m.svenInnate={attackers=n,atkGain=atkGain,extArmorGain=extArmorGain,dmgPct=dmgPct,dmgBonus=dmgBonus,armorBonus=armorBonus,armorFromAtk=armorFromAtk,armorFromCurve=armorFromCurve,eff=eff,mrBonus=mrBonus}
  if (changed or stackChanged) and b.SendBuffRefreshToClients then b:SendBuffRefreshToClients() end
 end)
 m._inPressureTick=nil
 if not ok then error(err,0) end
end
function S.status(m)
 if not m or not m.on or m.on[4]~=1 then return end
 local st=m.svenInnate
 if not st then return "Innate • броня ↔ сила атаки" end
 return ("Innate • %d atk • Урон %+.0f%% / %+.0f • Броня %+.1f • МР %+.1f%%"):format(
  st.attackers or 0,st.dmgPct or 0,st.dmgBonus or 0,st.armorBonus or 0,st.mrBonus or 0)
end
end
