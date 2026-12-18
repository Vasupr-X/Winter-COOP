local X=require("winter.pack_common")
local C=require("winter.third_cfg")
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
 if m.on[3]==1 and m.focus==u and not m.h:PassivesDisabled() then return C.stackDamage*m.chain end
end
local function series(m,u)
 if m.on[3]~=1 or m.h:PassivesDisabled() then return end
 if not X.live(u) then J.reset(m) return end
 m.chain=m.focus==u and math.min(C.maxStacks,m.chain+1) or 1
 m.focus=u
 local b=m.h:FindModifierByName("modifier_wc_series") or m.h:AddNewModifier(m.h,nil,"modifier_wc_series",{})
 if b then b:SetStackCount(m.chain) end
 X.log("SERIES",m.h,u,m.chain)
end
local function ward(m,e)
 local h,user=m.h,e.attacker
 if m.on[4]~=1 or not X.live(user) or not user:IsRealHero() or user:IsIllusion() or user:GetTeamNumber()~=h:GetTeamNumber() or not e.target or e.target:GetTeamNumber()==h:GetTeamNumber() then return end
 local a=h:FindAbilityByName("juggernaut_healing_ward")
 if not a or a:GetLevel()==0 then return end
 local r=a:GetSpecialValueFor("healing_ward_aura_radius")
 for w in pairs(J.wards) do
  if not X.live(w) then J.wards[w]=nil
  elseif (w:GetOwnerEntity()==h or w:GetPlayerOwnerID()==h:GetPlayerOwnerID()) and (w:GetAbsOrigin()-user:GetAbsOrigin()):Length2D()<=r then
   w.wcHits=w.wcHits or {}
   local prev=w.wcHits[user]
   if not prev or ((not e.record or prev.record~=e.record) and X.now()>=prev.at+C.pulseCD) then
    w.wcHits[user]={record=e.record,at=X.now()}
    m:record(4,user)
    w:EmitSound("Hero_Necrolyte.DeathPulse")
    local p=w:GetAbsOrigin()+Vector(0,0,65)
    X.pop("healJ",nil,nil,w) X.pop("ring",w:GetAbsOrigin(),r)
    for _,v in ipairs(FindUnitsInRadius(h:GetTeamNumber(),w:GetAbsOrigin(),nil,r,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_INVULNERABLE,FIND_ANY_ORDER,false)) do
     if v:IsRealHero() and not v:IsIllusion() then
      local before=v:GetHealth()
      v:Heal(C.pulse,a)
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
end
function J.landed(m,e)
 local h,u=m.h,e.attacker
 if u==h and e.target and e.target.winterFoe then series(m,e.target) end
 if e.target==h and m.on[2]==1 and m.stance==1 and h:HasModifier("modifier_wc_stance") and X.live(u) and u.winterFoe and X.live(h)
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
local function spinning(h) return h:HasModifier("modifier_juggernaut_blade_fury") end
function wc_dash:GetCastRange() return C.reach end
function wc_dash:GetCooldown() return 0 end
function wc_dash:GetAbilityChargeRestoreTime(i)
 return self:GetCaster():FindAbilityByName("juggernaut_blade_fury"):GetCooldown(i)*.5
end
function wc_dash:OnAbilityPhaseStart()
 return not self:GetCaster():HasModifier("modifier_wc_dash")
end
function wc_dash:OnSpellStart()
 local h=self:GetCaster()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or h:IsRooted() or h:HasModifier("modifier_wc_dash") then return end
 local p=h:GetAbsOrigin()
 local d=self:GetCursorPosition()-p d.z=0
 if d:Length2D()<1 then return end
 local q
 for dist=math.min(C.reach,d:Length2D()),32,-24 do
  local v=GetGroundPosition(p+d:Normalized()*dist,h)
  local x,y=math.abs(v.x),math.abs(v.y)
  local inside=(x<3950 and y<3950 and x+y<5550) or (x<1450 and v.y< -3900 and v.y> -6050)
  if inside and (require("winter.hall").open or v.y< -4100) and GridNav:IsTraversable(v) and not GridNav:IsBlocked(v) and GridNav:CanFindPath(p,v) then q=v break end
 end
 if not q then self:SetCurrentAbilityCharges(math.min(2,self:GetCurrentAbilityCharges()+1)) return end
 local o=h:FindAbilityByName("juggernaut_blade_fury")
 local radius=o:GetSpecialValueFor("blade_fury_radius")
 local amount=.75*o:GetSpecialValueFor("blade_fury_damage")*o:GetSpecialValueFor("duration")
 local seen={} local prev=p
 local duration=(q-p):Length2D()/C.speed
 local lock=h:AddNewModifier(h,self,"modifier_wc_dash",{duration=duration+.15})
 if not lock then return end
 m.left=self:GetCurrentAbilityCharges() m:record(1)
 local spin=X.particle("spinJ",nil,radius,h)
 h:StartGesture(ACT_DOTA_OVERRIDE_ABILITY_1)
 local start=X.now()
 local fx=X.particle("lunge",nil,nil,h)
 ParticleManager:SetParticleControl(fx,1,q)
 h:EmitSound("Hero_Juggernaut.SwiftSlash")
 X.log("FURY_DASH",h,nil,p,q,m.left)
 X.timer(h,0,function()
  if not X.live(h) or not X.valid(lock) or h:IsStunned() then return end
  local f=math.min(1,(X.now()-start)/duration)
  local pos=p+(q-p)*f
  pos.z=math.max(pos.z,GetGroundHeight(pos,h))+50*4*f*(1-f)
  h:SetAbsOrigin(pos)
  for _,u in ipairs(FindUnitsInLine(h:GetTeamNumber(),prev,pos,nil,radius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
   if u.winterFoe and not seen[u] then seen[u]=true u:EmitSound("Hero_Juggernaut.BladeFury.Impact") X.hurt(h,self,u,amount) end
  end
  prev=pos
  if f<1 then return .015 end
 end,function()
  X.cut(fx) X.cut(spin)
  if X.valid(h) then h:FadeGesture(ACT_DOTA_OVERRIDE_ABILITY_1) end
  if X.valid(lock) then lock:Destroy() end
  if X.live(h) then
   local v=GetGroundPosition(h:GetAbsOrigin(),h)
   if not GridNav:IsTraversable(v) or GridNav:IsBlocked(v) then v=p end
   FindClearSpaceForUnit(h,v,true)
  end
 end)
end
function J.tick(m,swap)
 local h=m.h
 if m.duelist and h:IsAlive() and X.now()>=(m.duelCheck or 0) then
  m.duelCheck=X.now()+2
  if not h:HasModifier("modifier_juggernaut_duelist") then h:AddNewModifier(h,m.duelist,"modifier_juggernaut_duelist",{}) end
 end
 local spin=spinning(h) and h:IsAlive()
 if spin and not m.spin then m.left=C.dashes end
 m.spin=spin
 local show=m.on[1]==1
 if show~=(m.showDash or false) then
  swap(h,"juggernaut_blade_fury","wc_dash",show)
  m.showDash=show
 end
 if m.focus and (not X.live(m.focus) or m.on[3]~=1 or not h:IsAlive()) then J.reset(m) end
end
function J.sync(m,swap)
 local h=m.h
 if not m.duelist then
  local old=h:FindAbilityByName("juggernaut_bladeform")
  local duel=h:FindAbilityByName("juggernaut_duelist") or h:AddAbility("juggernaut_duelist")
  if duel then
   if old then
    old:SetActivated(false) old:SetHidden(true)
    h:RemoveModifierByName("modifier_juggernaut_bladeform")
    h:RemoveModifierByName("modifier_juggernaut_bladeform_linger")
   end
   duel:SetLevel(1)
   duel:SetActivated(true)
   m.duelist=duel
   X.log("DUELIST",h,nil,duel:GetSpecialValueFor("front_angle"),duel:GetSpecialValueFor("front_damage_increase"),h:HasModifier("modifier_juggernaut_duelist"))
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
 return (m.on[2]==1 and names[m.stance] or "")..(m.spin and m.on[1]==1 and "  •  Рывки "..m.left or "")..(m.on[3]==1 and "  •  Серия "..m.chain or "")
end
return J
