local X=require("winter.pack_common")
local C=require("winter.third_cfg")
local Spatial=require("winter.spatial")
local J={wards={}}
wc_dash=class({})
wc_dance=class({})
modifier_wc_series=class({})
modifier_wc_dash=class({})
modifier_wc_stance=class({})
local S=modifier_wc_stance
function S:IsPurgable() return false end
function S:RemoveOnDeath() return false end
local icons={"juggernaut_omni_slash","windrunner_windrun","juggernaut_blade_dance"}
function S:GetTexture() return icons[self:GetStackCount()] or icons[1] end
function S:DeclareFunctions() return {MODIFIER_PROPERTY_EVASION_CONSTANT} end
function S:GetModifierEvasion_Constant()
 if self:GetStackCount()==2 and not self:GetParent():PassivesDisabled() then return C.evasion end
end
function S:OnDestroy() if IsServer() then X.cut(self.wind) end end
function modifier_wc_series:GetTexture() return "juggernaut_blade_dance" end
function modifier_wc_series:IsPurgable() return false end
function modifier_wc_dash:IsPurgable() return false end
function modifier_wc_dash:GetTexture() return "juggernaut_blade_fury" end
function modifier_wc_dash:DeclareFunctions() return {MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE} end
function modifier_wc_dash:GetModifierTotalDamageOutgoing_Percentage(e)
 if self.auto and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then return self.auto-100 end
end
function modifier_wc_dash:CheckState()
 return {[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true}
end
function wc_dance:GetAbilityTextureName()
 local m=self:GetCaster():FindModifierByName("modifier_wc_stance")
 return m and m:GetTexture() or icons[1]
end
local function stance(m)
 local h=m.h
 local o=h:FindAbilityByName("juggernaut_blade_dance")
 if not o or o:GetLevel()==0 then return end
 local active=m.on[2]==1
 local s=h:FindModifierByName("modifier_wc_stance")
 if active then
  s=s or h:AddNewModifier(h,o,"modifier_wc_stance",{})
  if not s then return end
  if s:GetStackCount()~=m.stance then s:SetStackCount(m.stance) end
  if m.stance==2 and h:IsAlive() and not h:PassivesDisabled() then
   if not s.wind then s.wind=X.particle("wind",nil,nil,h) end
  elseif s.wind then X.cut(s.wind) s.wind=nil end
 elseif s then s:Destroy() end
 if active and o:IsActivated()~=(m.stance==3) then o:SetActivated(m.stance==3) end
 local key="modifier_juggernaut_blade_dance"
 if active and m.stance~=3 then
  if h:HasModifier(key) then h:RemoveModifierByName(key) end
 elseif h:IsAlive() and not h:HasModifier(key) then
  h:AddNewModifier(h,o,key,{})
 end
end
function wc_dance:OnSpellStart()
 local h=self:GetCaster()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or m.on[2]~=1 then return end
 m.stance=m.stance%3+1
 stance(m)
 h:EmitSound("Hero_Juggernaut.BladeDance")
 X.pop("swingJ",nil,nil,h)
 m:record(2)
 X.log("STANCE",h,nil,m.stance,h:HasModifier("modifier_juggernaut_blade_dance"))
end
function J.reset(m)
 m.focus=nil m.chain=0
 m.h:RemoveModifierByName("modifier_wc_series")
end
function J.bonus(m,u)
 if not m.h:PassivesDisabled() then return C.stackDamage*m.chain end
end
local function series(m,u)
 if m.reply or m.sword or m.h:PassivesDisabled() then return end
 if m.focus then m.chain=math.max(-C.maxStacks,math.min(C.maxStacks,m.chain+(m.focus==u and -1 or 1))) end
 m.focus=u
end
local function ward(m,e)
 local h,user=m.h,e.attacker
 if m.on[3]~=1 or not X.live(user) or not user:IsRealHero() or user:IsIllusion() or user:GetTeamNumber()~=h:GetTeamNumber() or not e.target or e.target:GetTeamNumber()==h:GetTeamNumber() then return end
 local a=h:FindAbilityByName("juggernaut_healing_ward")
 if not a or a:GetLevel()==0 then return end
 local r=a:GetSpecialValueFor("healing_ward_aura_radius")
 for w in pairs(J.wards) do
  if not X.live(w) then J.wards[w]=nil
  elseif (w:GetOwnerEntity()==h or w:GetPlayerOwnerID()==h:GetPlayerOwnerID()) and (w:GetAbsOrigin()-user:GetAbsOrigin()):Length2D()<=r then
   -- R7 §17.3.7: Healing Ward pulses independently on EVERY 3rd auto-attack of EACH ally!
   w.wcAllyHits=w.wcAllyHits or {}
   w.wcAllyRecs=w.wcAllyRecs or {}
   if e.record and w.wcAllyRecs[user]==e.record then return end
   w.wcAllyRecs[user]=e.record
   w.wcAllyHits[user]=(w.wcAllyHits[user] or 0)+1
   if (w.wcAllyHits[user]%3)~=0 then return end
   local baseHealPct=math.max(2,a:GetSpecialValueFor("heal_per_sec") or 3)
   m:record(3,user)
   w:EmitSound("Hero_Necrolyte.DeathPulse")
   local p=w:GetAbsOrigin()+Vector(0,0,65)
   X.pop("healJ",nil,nil,w) X.pop("ring",w:GetAbsOrigin(),r)
   for _,v in ipairs(FindUnitsInRadius(h:GetTeamNumber(),w:GetAbsOrigin(),nil,r,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_INVULNERABLE,FIND_ANY_ORDER,false)) do
    if v:IsRealHero() and not v:IsIllusion() then
     local before=v:GetHealth()
     local pulseHeal=math.max(C.pulse or 40,v:GetMaxHealth()*(baseHealPct/100)*1.5)
     v:Heal(pulseHeal,a)
     X.log("WARD_PULSE",user,v,e.record,w:entindex(),v:GetHealth()-before)
     local fx=X.particle("pulseJ",p)
     local t=X.now()
     X.timer(h,0,function()
      if not X.live(v) then return end
      local k=math.min(1,(X.now()-t)/.25)
      ParticleManager:SetParticleControl(fx,0,p+(v:GetAbsOrigin()+Vector(0,0,90)-p)*k)
      if k<1 then return .025 end
      X.pop("healJ",nil,nil,v)
     end,function() X.cut(fx) end)
    end
   end
  end
 end
end
function J.landed(m,e)
 local h,u=m.h,e.attacker
 if u==h and e.target and e.target.winterFoe then series(m,e.target) end
 if not m.sword and h:GetAttackTarget()==u and e.target==h and m.on[2]==1 and m.stance==1 and h:HasModifier("modifier_wc_stance") and X.live(u) and u.winterFoe and X.live(h)
  and not h:IsStunned() and not h:IsDisarmed() and not h:PassivesDisabled() and not m.reply and not u.wcReply
  and (u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()<=C.counterRange and X.now()>=(m.counter or -1) and RollPercentage(C.counterChance) then
  m.counter=X.now()+C.counterCD
  h:StartGesture(ACT_DOTA_ATTACK)
  h:EmitSound("Hero_Juggernaut.SwordAttackSpecial")
  X.pop("flashJ",nil,nil,u)
  m.reply=true h.wcReply=true
  local ok,msg=pcall(function() h:PerformAttack(u,true,true,true,false,false,false,false) end)
  h.wcReply=nil m.reply=nil
  if not ok then error(msg) end
  if C.counterBonus>0 then X.hurt(h,h:FindAbilityByName("wc_dance"),u,C.counterBonus,true) end
  X.log("COUNTER",h,u)
 end
 ward(m,e)
end
-- R7 §17.3.7: Detached native Blade Fury spinning ring (NO extra sword/hero model!)
-- Moves along an outgoing cubic Bezier arc and smoothly returns to Juggernaut over full Blade Fury duration.
function wc_dash:OnSpellStart()
 local h=self:GetCaster() local startP=h:GetAbsOrigin() local m=h:FindModifierByName("modifier_winter_gifts")
 local o=h:FindAbilityByName("juggernaut_blade_fury")
 local radius=math.max(250,o and o:GetSpecialValueFor("blade_fury_radius") or 260)
 local totalDur=math.max(3.5,o and o:GetSpecialValueFor("duration") or 5.0)
 local dps=math.max(90,o and o:GetSpecialValueFor("blade_fury_damage") or 120)*1.5 -- R7 §17.3.7 150% [П]
 local dir=(self:GetCursorPosition()-startP) dir.z=0
 dir=dir:Length2D()>1 and dir:Normalized() or h:GetForwardVector()
 local side=Vector(-dir.y,dir.x,0)
 local apex=startP+dir*(C.reach or 750)
 local ctrl1=startP+dir*((C.reach or 750)*0.38)+side*260
 local ctrl2=startP+dir*((C.reach or 750)*0.82)+side*220
 local p=startP
 local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_juggernaut/juggernaut_blade_fury.vpcf",PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,p+Vector(0,0,70))
 ParticleManager:SetParticleControl(fx,5,Vector(radius,0,0))
 local t0=X.now() local nextDmg=t0 local last=t0 m.sword=true
 h:EmitSound("Hero_Juggernaut.BladeFuryStart")
 X.timer(h,0,function()
  local now=X.now() local elapsed=now-t0
  if not X.live(h) or elapsed>=totalDur then return end
  local dt=now-last last=now
  local half=totalDur*0.52
  if elapsed<=half then
   local frac=elapsed/half
   local b=Spatial.cubicBezier(startP,ctrl1,ctrl2,apex,frac)
   p=Vector(b.x,b.y,startP.z)
  else
   -- Smooth continuous return toward Juggernaut's current moving position
   local retFrac=(elapsed-half)/(totalDur-half)
   local target=h:GetAbsOrigin()
   local toH=target-p toH.z=0
   local dist=toH:Length2D()
   local retSpeed=math.max(520,dist/math.max(0.08,totalDur-elapsed))
   if dist>20 then p=p+toH:Normalized()*math.min(dist,retSpeed*dt) end
   if retFrac>0.96 and dist<=45 then return end
  end
  local pos=GetGroundPosition(p,h)+Vector(0,0,70)
  ParticleManager:SetParticleControl(fx,0,pos)
  if now>=nextDmg then
   nextDmg=now+0.25
   for _,u in ipairs(X.all(h,p,radius)) do
    if u.winterFoe and not u:IsMagicImmune() then
     X.hurt(h,self,u,dps*0.25)
    end
   end
  end
  return .03
 end,function()
  X.cut(fx)
  m.sword=nil
  if X.valid(h) then
   h:StopSound("Hero_Juggernaut.BladeFuryStart")
   h:EmitSound("Hero_Juggernaut.BladeFuryStop")
  end
 end)
end
wc_steps=class({})
function wc_steps:GetManaCost(i)
 if self.untilTime and X.now()<self.untilTime and self.remaining>0 then return 0 end
 local o=self:GetCaster():FindAbilityByName("juggernaut_omni_slash")
 return o and o:GetManaCost(i) or 0
end
function wc_steps:OnSpellStart()
 local h=self:GetCaster() local o=h:FindAbilityByName("juggernaut_omni_slash")
 -- R7 §17.3.7: 4 point-target charges with reduced 20s per-charge recovery [П]
 local chargeCd=20.0
 if not self.untilTime or X.now()>=self.untilTime or self.remaining<=0 then
  self.remaining=C.dashes self.untilTime=X.now()+C.window
  self.cd=X.now()+chargeCd*(C.dashes or 4)*0.5
  local stamp=self.untilTime
  X.timer(h,C.window,function() if X.valid(self) and self.untilTime==stamp and self.remaining>0 then self.remaining=0 self:StartCooldown(math.max(0,self.cd-X.now())) end end)
 end
 self.remaining=self.remaining-1
 local p=h:GetAbsOrigin() local q=X.safe(h,p,p+(self:GetCursorPosition()-p):Normalized()*C.reach)
 self:EndCooldown() self:StartCooldown(self.remaining>0 and C.dashGap or math.max(0,self.cd-X.now()))
 local t=X.now() local seen={} local fx=X.particle("lunge",p)
 X.timer(h,0,function()
  if not X.live(h) then return end
  local f=math.min(1,(X.now()-t)/.23)
  local pos=p+(q-p)*f h:SetAbsOrigin(pos) ParticleManager:SetParticleControl(fx,0,pos)
  for _,u in ipairs(X.all(h,pos,185)) do if u.winterFoe and not seen[u] then
   seen[u]=true X.pop("flashJ",nil,nil,u) X.hurt(h,self,u,h:GetAverageTrueAttackDamage(u),true)
  end end
  if f<1 then return .015 end
 end,function() X.cut(fx) if X.live(h) then FindClearSpaceForUnit(h,h:GetAbsOrigin(),true) end end)
end
function J.tick(m,swap)
 if not m.h:IsAlive() then J.reset(m) end
end
function J.sync(m,swap)
 local h=m.h
 local duel=h:FindAbilityByName("juggernaut_duelist") if duel then duel:SetActivated(false) h:RemoveModifierByName("modifier_juggernaut_duelist") end
 local old=h:FindAbilityByName("juggernaut_bladeform")
 if old then old:SetActivated(false) h:RemoveModifierByName("modifier_juggernaut_bladeform") end
 swap(h,"juggernaut_blade_fury","wc_dash",m.on[1]==1)
 swap(h,"juggernaut_omni_slash","wc_steps",m.on[4]==1)
 local o=h:FindAbilityByName("juggernaut_blade_dance")
 local a=swap(h,"juggernaut_blade_dance","wc_dance",m.on[2]==1)
 if a and o and m.on[2]==1 and o:GetLevel()~=a:GetLevel() then o:SetLevel(a:GetLevel()) end
 stance(m)
 J.tick(m,swap)
end
function J.status(m)
 local names={"Контратака","Защита","Критические удары"}
 return (m.on[2]==1 and names[m.stance] or "")..("  •  Острота "..m.chain)
end
return J
