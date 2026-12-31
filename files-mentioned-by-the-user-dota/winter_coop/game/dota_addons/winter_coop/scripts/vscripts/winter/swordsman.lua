local X=require("winter.pack_common")
local C=require("winter.third_cfg")
local Spatial=require("winter.spatial")
local J={wards={}}
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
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
 if self:GetStackCount()==2 then
  local p=self and self.GetParent and self:GetParent() or nil
  if not p or (p.IsNull and p:IsNull()) then return 0 end
  if not p.PassivesDisabled or not p:PassivesDisabled() then return C.evasion+sfStat(p,"juggernaut_10") end
 end
end
function S:OnDestroy() if IsServer() then X.cut(self.wind) end end
function modifier_wc_series:IsHidden() return false end
function modifier_wc_series:GetTexture() return "juggernaut_duelist" end
function modifier_wc_series:IsPurgable() return false end
function modifier_wc_series:IsDebuff() return (self.dull or 0)==1 end
function modifier_wc_series:OnCreated(kv)
 if IsServer() then
  self.dull=(kv and tonumber(kv.dull)==1) and 1 or 0
  if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 end
end
function modifier_wc_series:AddCustomTransmitterData()
 return {dull=self.dull or 0}
end
function modifier_wc_series:HandleCustomTransmitterData(d)
 self.dull=(d and d.dull==1) and 1 or 0
end
function modifier_wc_dash:IsPurgable() return false end
function modifier_wc_dash:GetTexture() return "juggernaut_blade_fury" end
function modifier_wc_dash:DeclareFunctions() return {MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE} end
function modifier_wc_dash:GetModifierTotalDamageOutgoing_Percentage(e)
 if self.auto and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then return self.auto-100 end
end
function modifier_wc_dash:CheckState()
 local st={[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true}
 if C.omniInvuln then st[MODIFIER_STATE_INVULNERABLE]=true end
 return st
end
function wc_dance:GetAbilityTextureName()
 local c=self and self.GetCaster and self:GetCaster() or nil
 if c and (not c.IsNull or not c:IsNull()) and c.FindModifierByName then
  local m=c:FindModifierByName("modifier_wc_stance")
  if m and (not m.IsNull or not m:IsNull()) and type(m.GetTexture)=="function" then
   return m:GetTexture()
  end
 end
 return icons[1]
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
 local wantActive=(not active) or (m.stance==3)
 if o:IsActivated()~=wantActive then o:SetActivated(wantActive) end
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
local function maxOmni() return C.maxCharges or 4 end
local function restoreTime(h) return math.max(1.0,(C.chargeRestoreTime or 20.0)+sfStat(h,"juggernaut_13")) end
local function updateOmni(m)
 if not m then return maxOmni(),nil end
 local cap=maxOmni()
 local step=restoreTime(m.h)
 if m.omniCharges==nil then m.omniCharges=cap m.omniNextRestoreAt=nil end
 local now=X.now()
 while m.omniCharges<cap and m.omniNextRestoreAt and now>=m.omniNextRestoreAt do
  m.omniCharges=m.omniCharges+1
  if m.omniCharges<cap then
   m.omniNextRestoreAt=m.omniNextRestoreAt+step
  else
   m.omniNextRestoreAt=nil
  end
 end
 if m.omniCharges<cap and not m.omniNextRestoreAt then
  m.omniNextRestoreAt=now+step
 end
 if m.omniCharges>=cap then
  m.omniCharges=cap
  m.omniNextRestoreAt=nil
 end
 return m.omniCharges,m.omniNextRestoreAt
end
local function syncSeries(m)
 local h=m.h
 if not X.valid(h) then return end
 local n=m.chain or 0
 local mod=h:FindModifierByName("modifier_wc_series")
 if n==0 or not h:IsAlive() then
  if mod then h:RemoveModifierByName("modifier_wc_series") end
  return
 end
 local wantDull=n<0 and 1 or 0
 local stacks=math.abs(n)
 local changed=false
 if mod and (mod.dull or 0)~=wantDull then
  h:RemoveModifierByName("modifier_wc_series")
  mod=nil
 end
 if not mod then
  mod=h:AddNewModifier(h,nil,"modifier_wc_series",{dull=wantDull})
  changed=true
 end
 if mod then
  if (mod.dull or 0)~=wantDull then mod.dull=wantDull changed=true end
  if mod:GetStackCount()~=stacks then mod:SetStackCount(stacks) changed=true end
  if changed and mod.SendBuffRefreshToClients then mod:SendBuffRefreshToClients() end
 end
end
function J.reset(m)
 m.focus=nil m.chain=0 m.lastEngagedTarget=nil m.lastEngagedAt=nil
 if X.valid(m.h) then m.h:RemoveModifierByName("modifier_wc_series") end
end
function J.bonus(m,u)
 if not m.h:PassivesDisabled() then
  local chain=m.chain or 0
  local mult=chain>0 and (1+sfStat(m.h,"juggernaut_15")/100) or 1
  return C.stackDamage*chain*mult
 end
end
local function series(m,u)
 if m.reply or m.h:PassivesDisabled() then return end
 if m.focus then m.chain=math.max(-C.maxStacks,math.min(C.maxStacks,m.chain+(m.focus==u and -1 or 1))) end
 m.focus=u
 syncSeries(m)
end
local function ward(m,e)
 local h,user=m.h,e.attacker
 if m.reply or m.on[3]~=1 or not X.live(user) or not user:IsRealHero() or user:IsIllusion() or user:GetTeamNumber()~=h:GetTeamNumber() or not X.valid(e.target) or e.target:GetTeamNumber()==h:GetTeamNumber() then return end
 local a=h:FindAbilityByName("juggernaut_healing_ward")
 if not a or a:GetLevel()==0 then return end
 local r=a:GetSpecialValueFor("healing_ward_aura_radius")+sfStat(h,"juggernaut_5")
 for w in pairs(J.wards) do
  if not X.live(w) then J.wards[w]=nil
  elseif (w:GetOwnerEntity()==h or w:GetPlayerOwnerID()==h:GetPlayerOwnerID()) and (w:GetAbsOrigin()-user:GetAbsOrigin()):Length2D()<=r then
   -- R7 §17.3.7: Healing Ward pulses independently on EVERY 3rd auto-attack of EACH ally!
   w.wcAllyHits=w.wcAllyHits or {}
   w.wcAllyRecs=w.wcAllyRecs or {}
   if not (e.record and w.wcAllyRecs[user]==e.record) then
    w.wcAllyRecs[user]=e.record
    w.wcAllyHits[user]=(w.wcAllyHits[user] or 0)+1
    if (w.wcAllyHits[user]%3)==0 then
     local healPct=a:GetSpecialValueFor("healing_ward_heal_amount") or 0
     if healPct<=0 then healPct=a:GetSpecialValueFor("heal_per_sec") or 0 end
     if healPct<=0 then healPct=2 end
     local baseHealPct=math.max(2,healPct)+sfStat(h,"juggernaut_4")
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
       if fx and ParticleManager and ParticleManager.SetParticleControl then
        ParticleManager:SetParticleControl(fx,1,v:GetAbsOrigin()+Vector(0,0,90))
       end
       local t=X.now()
       X.timer(h,0,function()
        if not X.live(v) then return end
        local k=math.min(1,(X.now()-t)/.25)
        local tgt=v:GetAbsOrigin()+Vector(0,0,90)
        if fx and ParticleManager and ParticleManager.SetParticleControl then
         ParticleManager:SetParticleControl(fx,0,p+(tgt-p)*k)
         ParticleManager:SetParticleControl(fx,1,tgt)
        end
        if k<1 then return .025 end
        X.pop("healJ",nil,nil,v)
       end,function() X.cut(fx) end)
      end
     end
    end
   end
  end
 end
end
function J.landed(m,e)
 local h,u=m.h,e.attacker
 if u==h and e.target and e.target.winterFoe then
  if not m.reply then
   m.lastEngagedTarget=e.target
   m.lastEngagedAt=X.now()
  end
  series(m,e.target)
 end
 local engaged=(h.GetAttackTarget and h:GetAttackTarget()==u) or (m.lastEngagedTarget==u and X.now()<=(m.lastEngagedAt or -1)+(C.engageWindow or 3.0))
 if engaged and e.target==h and m.on[2]==1 and m.stance==1 and h:HasModifier("modifier_wc_stance") and X.live(u) and u.winterFoe and X.live(h)
  and not h:IsStunned() and not h:IsDisarmed() and not h:PassivesDisabled() and not m.reply and not u.wcReply
  and (u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()<=C.counterRange and X.now()>=(m.counter or -1) and RollPercentage(C.counterChance) then
  m.counter=X.now()+C.counterCD
  h:StartGesture(ACT_DOTA_ATTACK)
  h:EmitSound("Hero_Juggernaut.BladeDance")
  X.pop("flashJ",nil,nil,u)
  local healPct=sfStat(h,"juggernaut_9")
  local hpBefore=(healPct>0 and u.GetHealth and u:GetHealth()) or nil
  local danceAb=(C.counterBonus>0 or healPct>0) and h:FindAbilityByName("wc_dance") or nil
  m.reply=true h.wcReply=true
  local ok,msg=pcall(function()
   h:PerformAttack(u,true,true,true,false,false,false,false)
   if C.counterBonus>0 then X.hurt(h,danceAb,u,C.counterBonus,true) end
  end)
  h.wcReply=nil m.reply=nil
  if not ok then error(msg) end
  if healPct>0 and hpBefore and X.live(h) then
   local hpAfter=(X.valid(u) and u.GetHealth and math.max(0,u:GetHealth())) or 0
   local actualDmg=math.max(0,hpBefore-hpAfter)
   if actualDmg>0 and h.Heal then
    local healAmt=actualDmg*healPct/100
    h:Heal(healAmt,danceAb)
    X.log("COUNTER_HEAL",h,u,healAmt,actualDmg,healPct)
   end
  end
  X.log("COUNTER",h,u)
 end
 ward(m,e)
end
local function stopFury(m,entry,token)
 if not entry or entry.stopped then return end
 entry.stopped=true
 if m and m.furies then m.furies[token]=nil end
 X.cut(entry.fx)
 if not m or not m.furies or not next(m.furies) then
  if m then m.furies=nil m.sword=nil end
  local h=entry.hero or (m and m.h)
  if X.valid(h) then
   h:StopSound("Hero_Juggernaut.BladeFuryStart")
   h:EmitSound("Hero_Juggernaut.BladeFuryStop")
  end
 end
end
local function stopOmniDash(m,entry,token)
 if not entry or entry.stopped then return end
 entry.stopped=true
 if m and m.omniDashes then m.omniDashes[token]=nil end
 X.cut(entry.fx)
 if X.valid(entry.mod) then entry.mod:Destroy() end
 if m and m.omniDashes and not next(m.omniDashes) then m.omniDashes=nil end
end
function wc_dash:GetManaCost(i)
 local c=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(c) and c.FindAbilityByName and c:FindAbilityByName("juggernaut_blade_fury") or nil
 if o and type(o.GetManaCost)=="function" then
  local v=o:GetManaCost(i)
  if type(v)=="number" then return v end
 end
 if self and self.BaseClass and type(self.BaseClass.GetManaCost)=="function" then
  local v=self.BaseClass.GetManaCost(self,i)
  if type(v)=="number" then return v end
 end
 return 110
end
function wc_dash:GetCooldown(i)
 local c=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(c) and c.FindAbilityByName and c:FindAbilityByName("juggernaut_blade_fury") or nil
 local base
 if o and type(o.GetCooldown)=="function" then
  base=o:GetCooldown(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,i)
 end
 if type(base)~="number" then
  local cds={30,26,22,18}
  local idx=math.floor(tonumber(i) or 0)+1
  base=cds[math.max(1,math.min(#cds,idx))]
 end
 if base<=0 then return 0 end
 return math.max(0.1,base+sfStat(c,"juggernaut_2"))
end
-- R7 §17.3.7: Detached native Blade Fury spinning ring (NO extra sword/hero model!)
-- Moves along an outgoing cubic Bezier arc and smoothly returns to Juggernaut over full Blade Fury duration.
-- [В] Native vector targeting control for arc direction remains pending owner ruling; alternateCurve [П] used meanwhile.
function wc_dash:OnSpellStart()
 local h=self:GetCaster() local startP=h:GetAbsOrigin() local m=h:FindModifierByName("modifier_winter_gifts")
 local o=h:FindAbilityByName("juggernaut_blade_fury")
 local radius=math.max(250,o and o:GetSpecialValueFor("blade_fury_radius") or 260)
 local totalDur=math.max(3.5,o and o:GetSpecialValueFor("duration") or 5.0)
 local dps=math.max(90,o and o:GetSpecialValueFor("blade_fury_damage") or 120)*1.5+sfStat(h,"juggernaut_1") -- R7 §17.3.7 150% [П]
 local dir=(self:GetCursorPosition()-startP) dir.z=0
 dir=dir:Length2D()>1 and dir:Normalized() or h:GetForwardVector()
 local side=Vector(-dir.y,dir.x,0)
 local startGround=GetGroundPosition(startP,h)
 local reach=(C.reach or 900)+sfStat(h,"juggernaut_3")
 local curveSign=(C.dashCurveSign or 1)>=0 and 1 or -1
 if C.alternateCurve and m then
  m.dashCastCount=(m.dashCastCount or 0)+1
  if (m.dashCastCount%2)==0 then curveSign=-curveSign end
 end
 local apex=GetGroundPosition(startGround+dir*reach,h)
 local ctrl1=startGround+dir*(reach*0.38)+side*((C.dashCurveOffset1 or 260)*curveSign)
 local ctrl2=startGround+dir*(reach*0.82)+side*((C.dashCurveOffset2 or 220)*curveSign)
 local p=startGround
 local fxPath=X.fx.spinJ or "particles/units/heroes/hero_juggernaut/juggernaut_blade_fury.vpcf"
 local fx=ParticleManager:CreateParticle(fxPath,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,p+Vector(0,0,70))
 ParticleManager:SetParticleControl(fx,5,Vector(radius,0,0))
 local t0=X.now() local nextDmg=t0 local last=t0
 local token=DoUniqueString("wc_fury")
 local entry={fx=fx,hero=h,stopped=false}
 if m then
  m.furies=m.furies or {}
  m.furies[token]=entry
  m.sword=true
 end
 h:EmitSound("Hero_Juggernaut.BladeFuryStart")
 X.timer(h,0,function()
  if entry.stopped then return end
  local now=X.now() local elapsed=now-t0
  if not X.live(h) or elapsed>=totalDur then return end
  local dt=math.max(0,now-last) last=now
  local half=totalDur*0.52
  if elapsed<=half then
   local frac=elapsed/half
   local b=Spatial.cubicBezier(startGround,ctrl1,ctrl2,apex,frac)
   p=GetGroundPosition(Vector(b.x,b.y,startGround.z),h)
  else
   -- Smooth continuous return toward Juggernaut's current moving position with clamped velocity
   local retFrac=(elapsed-half)/(totalDur-half)
   local target=GetGroundPosition(h:GetAbsOrigin(),h)
   local toH=target-p toH.z=0
   local dist=toH:Length2D()
   local minRet=C.minReturnSpeed or 520
   local maxRet=C.maxReturnSpeed or 1200
   local retSpeed=math.max(minRet,math.min(maxRet,dist/math.max(0.08,totalDur-elapsed)))
   if dt>0 and dist>20 then
    p=GetGroundPosition(p+toH:Normalized()*math.min(dist,retSpeed*dt),h)
   end
   if retFrac>0.96 and dist<=45 then return end
  end
  local pos=p+Vector(0,0,70)
  if fx and ParticleManager and ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx,0,pos) end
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
  stopFury(m,entry,token)
 end)
end
wc_steps=class({})
function wc_steps:GetManaCost(i)
 local c=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(c) and c.FindAbilityByName and c:FindAbilityByName("juggernaut_omni_slash") or nil
 local baseMana
 if o and type(o.GetManaCost)=="function" then
  baseMana=o:GetManaCost(i)
 end
 if type(baseMana)=="number" and baseMana>0 then
  return math.floor(baseMana/maxOmni())
 end
 if self and self.BaseClass and type(self.BaseClass.GetManaCost)=="function" then
  local v=self.BaseClass.GetManaCost(self,i)
  if type(v)=="number" then return v end
 end
 local costs={50,68,87}
 local idx=math.floor(tonumber(i) or 0)+1
 return costs[math.max(1,math.min(#costs,idx))]
end
function wc_steps:GetCooldown(i)
 return restoreTime(self and self.GetCaster and self:GetCaster() or nil)
end
function wc_steps:CastFilterResultLocation(loc)
 if IsServer() then
  local h=self and self.GetCaster and self:GetCaster() or nil
  local m=X.valid(h) and h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts")
  local charges=updateOmni(m)
  if charges<=0 then return UF_FAIL_CUSTOM end
 end
 return UF_SUCCESS
end
function wc_steps:GetCustomCastErrorLocation(loc)
 return "Нет зарядов Omnislash"
end
function wc_steps:OnSpellStart()
 local h=self:GetCaster()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m then return end
 -- R7 §17.3.7: Genuine 4 independent point-target charges, 20s per-charge recovery [П] (no fake 7s window)
 local charges,nextAt=updateOmni(m)
 if charges<=0 then
  if self.RefundManaCost then self:RefundManaCost() end
  if nextAt then self:EndCooldown() self:StartCooldown(math.max(0,nextAt-X.now())) end
  return
 end
 m.omniCharges=charges-1
 if not m.omniNextRestoreAt then
  m.omniNextRestoreAt=X.now()+restoreTime(h)
 end
 self:EndCooldown()
 self:StartCooldown(m.omniCharges>0 and (C.dashGap or .35) or math.max(0,m.omniNextRestoreAt-X.now()))
 local p=GetGroundPosition(h:GetAbsOrigin(),h)
 local delta=self:GetCursorPosition()-p delta.z=0
 local dir=delta:Length2D()>1 and delta:Normalized() or h:GetForwardVector()
 local okA,ArenaCfg=pcall(require,"winter.arena_cfg")
 local center=(m.arena and m.arena.center) or nil
 local rawDest=p+dir*((C.reach or 900)+sfStat(h,"juggernaut_14"))
 local clampedDest=(okA and ArenaCfg and ArenaCfg.clampPointToCourt) and ArenaCfg.clampPointToCourt(center,rawDest) or rawDest
 local q=X.safe(h,p,clampedDest)
 local dashDur=C.omniDashDur or .23
 local hitRadius=C.omniHitRadius or 185
 local mod=h:AddNewModifier(h,self,"modifier_wc_dash",{duration=dashDur+0.05})
 if h.StartGesture then h:StartGesture(ACT_DOTA_ATTACK) end
 h:EmitSound("Hero_Juggernaut.OmniSlash")
 local t=X.now() local seen={} local hitSfx=false local fx=X.particle("lunge",p)
 local token=DoUniqueString("wc_omni")
 local entry={fx=fx,mod=mod,stopped=false}
 m.omniDashes=m.omniDashes or {}
 m.omniDashes[token]=entry
 X.timer(h,0,function()
  if entry.stopped or not X.live(h) then return end
  local f=math.min(1,(X.now()-t)/dashDur)
  local pos=GetGroundPosition(p+(q-p)*f,h)
  h:SetAbsOrigin(pos)
  if fx and ParticleManager and ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx,0,pos) end
  for _,u in ipairs(X.all(h,pos,hitRadius)) do
   if u.winterFoe and not seen[u] then
    seen[u]=true X.pop("flashJ",nil,nil,u)
    if not hitSfx then hitSfx=true h:EmitSound("Hero_Juggernaut.Attack") end
    local bonusDmg=sfStat(h,"juggernaut_11")
    local didAttack=false
    if X.live(u) and h.PerformAttack then
     local okAtk,atkRet=pcall(h.PerformAttack,h,u,true,true,true,false,false,false,true)
     didAttack=(okAtk and atkRet~=false)
    end
    if not didAttack then
     if X.valid(u) then X.hurt(h,self,u,h:GetAverageTrueAttackDamage(u)+bonusDmg,true) end
    elseif bonusDmg>0 and X.live(u) then
     X.hurt(h,self,u,bonusDmg,true)
    end
   end
  end
  if f<1 then return .015 end
 end,function()
  local wasStopped=entry.stopped
  stopOmniDash(m,entry,token)
  if not wasStopped and X.live(h) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
 end)
end
function J.cleanup(m)
 if not m then return end
 if m.furies then
  local tokens={}
  for token in pairs(m.furies) do tokens[#tokens+1]=token end
  for _,token in ipairs(tokens) do stopFury(m,m.furies[token],token) end
 end
 m.sword=nil
 if m.omniDashes then
  local tokens={}
  for token in pairs(m.omniDashes) do tokens[#tokens+1]=token end
  for _,token in ipairs(tokens) do stopOmniDash(m,m.omniDashes[token],token) end
 end
 if X.valid(m.h) then
  m.h:RemoveModifierByName("modifier_wc_dash")
  m.h:StopSound("Hero_Juggernaut.BladeFuryStart")
 end
 m.omniCharges=nil
 m.omniNextRestoreAt=nil
 J.reset(m)
end
function J.tick(m,swap)
 if not X.valid(m.h) then return end
 if not m.h:IsAlive() then J.reset(m) else syncSeries(m) end
 if m.on and m.on[4]==1 then updateOmni(m) end
end
function J.sync(m,swap)
 local h=m.h
 local duel=h:FindAbilityByName("juggernaut_duelist") if duel then duel:SetActivated(false) h:RemoveModifierByName("modifier_juggernaut_duelist") end
 local old=h:FindAbilityByName("juggernaut_bladeform")
 if old then old:SetActivated(false) h:RemoveModifierByName("modifier_juggernaut_bladeform") end
 swap(h,"juggernaut_blade_fury","wc_dash",m.on[1]==1)
 local steps=swap(h,"juggernaut_omni_slash","wc_steps",m.on[4]==1)
 if m.on[4]==1 then
  local charges,nextAt=updateOmni(m)
  if steps then
   local rem=(steps.GetCooldownTimeRemaining and steps:GetCooldownTimeRemaining()) or 0
   if charges==0 and nextAt then
    if rem<=0 then steps:StartCooldown(math.max(0,nextAt-X.now())) end
   elseif charges>0 and rem>(C.dashGap or .35)+0.05 and steps.EndCooldown then
    steps:EndCooldown()
   end
  end
 end
 local o=h:FindAbilityByName("juggernaut_blade_dance")
 local a=swap(h,"juggernaut_blade_dance","wc_dance",m.on[2]==1)
 if a and o and m.on[2]==1 and o:GetLevel()~=a:GetLevel() then o:SetLevel(a:GetLevel()) end
 stance(m)
 J.tick(m,swap)
end
function J.status(m)
 local names={"Контратака","Защита","Критические удары"}
 local parts={}
 if m.on and m.on[2]==1 then parts[#parts+1]=names[m.stance] or names[1] end
 parts[#parts+1]="Острота "..(m.chain or 0)
 if m.on and m.on[4]==1 then
  local charges,nextAt=updateOmni(m)
  local cap=maxOmni()
  if charges<cap and nextAt then
   local rem=math.max(0,math.ceil(nextAt-X.now()))
   parts[#parts+1]=string.format("Omnislash %d/%d (%dс)",charges,cap,rem)
  else
   parts[#parts+1]=string.format("Omnislash %d/%d",charges,cap)
  end
 end
 return table.concat(parts,"  •  ")
end
return J
