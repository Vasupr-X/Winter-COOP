return function(R)
local X,C=R.X,R.config.chen
local M={} R.modules.chen=M
local range=R.mod("flock",{MODIFIER_PROPERTY_ATTACK_RANGE_BONUS})
function range:GetModifierAttackRangeBonus() return self:GetStackCount() end
local vet=R.mod("vet",{MODIFIER_PROPERTY_HEALTH_BONUS,MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE,MODIFIER_PROPERTY_MODEL_SCALE})
function vet:GetModifierHealthBonus() return self:GetStackCount()*C.hp end
function vet:GetModifierBaseAttack_BonusDamage() return self:GetStackCount()*C.damage end
function vet:GetModifierModelScale() return math.min(60,self:GetStackCount()*C.size) end
local shield=R.mod("excess",{MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT})
function shield:GetTexture() return "chen_hand_of_god" end
function shield:GetModifierIncomingDamageConstant(e)
 local n=self:GetStackCount()
 if not IsServer() then return n end
 local stop=math.min(n,e.damage)
 self:SetStackCount(math.floor(n-stop))
 if self:GetStackCount()==0 then self:Destroy() end
 return -stop
end
local aura=R.mod("favor",{MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS})
function aura:GetTexture() return "chen_divine_favor" end
function aura:GetModifierPhysicalArmorBonus() return self:GetStackCount() end
local favorLink=R.mod("favor_link")
function favorLink:GetTexture() return "chen_divine_favor" end
-- R5 §13.17: tamed creeps receive +25% base HP & +25% base attack damage
local tamedBoost=R.mod("tamed_boost",{MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE,MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE})
function tamedBoost:GetModifierExtraHealthPercentage() return 25 end
function tamedBoost:GetModifierBaseDamageOutgoing_Percentage() return 25 end
local function heal(m,v,n,a,already)
 if not X.live(v) then return end
 local excess=math.max(0,n+v:GetHealth()-v:GetMaxHealth())
 if not already then v:Heal(n,a) end
 if m.on[4]==1 and excess>0 then
  local b=v:FindModifierByName("modifier_wc_excess") or R.buff(m.h,v,"excess",-1,a)
  b:SetStackCount(math.floor(math.min(v:GetMaxHealth()*C.barrier,b:GetStackCount()+excess*C.convert)))
 end
end
local function pen(m,v,from)
 local h=m.h local a=h:FindAbilityByName("chen_penitence")
 local p=v:GetAbsOrigin()
 -- R7 §17.3.14: Explicit visible Penitence projectile particle + cast/impact sounds!
 local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_chen/chen_penitence_proj.vpcf",PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,from+Vector(0,0,85))
 ParticleManager:SetParticleControl(fx,1,p+Vector(0,0,85))
 ParticleManager:SetParticleControl(fx,2,Vector(R.val(a,"speed",1200),0,0))
 h:EmitSound("Hero_Chen.PenitenceCast")
 local last=X.now()
 X.timer(h,0,function()
  if X.live(v) then p=v:GetAbsOrigin() end
  local now=X.now() local d=p-from local step=(now-last)*R.val(a,"speed",1200) last=now
  if d:Length2D()>step+12 then
   from=from+d:Normalized()*step
   ParticleManager:SetParticleControl(fx,0,from+Vector(0,0,85)) return .02
  end
  EmitSoundOnLocationWithCaster(p,"Hero_Chen.PenitenceImpact",h)
  X.pop("penhit",p,C.area)
  local n=C.power*a:GetLevel()
  for _,u in ipairs(X.all(h,p,C.area,true)) do
   if u.winterFoe then
    u:AddNewModifier(h,a,"modifier_chen_penitence",{duration=R.val(a,"duration",6)})
    X.hurt(h,a,u,n)
   elseif u:GetTeamNumber()==h:GetTeamNumber() then heal(m,u,n,a) end
  end
 end,function() X.cut(fx) end)
end
R.skill("pen","chen_penitence",function(m,a,o,h,u) pen(m,u,h:GetAbsOrigin()) end)
local function count(m)
 local n=0 for u in pairs(m.flock or {}) do if X.live(u) then n=n+1 end end return n
end
local tame=R.skill("tame","chen_holy_persuasion",function(m,a,o,h,u)
 if not X.ordinary(u) or count(m)>=(m.on[2]==1 and C.max or C.base) then a:EndCooldown() h:GiveMana(a:GetManaCost(a:GetLevel()-1)) return end
 u:Stop() u:SetTeam(h:GetTeamNumber()) u:SetIdleAcquire(false)
 u.winterFoe=nil u.wcTamed=h u.wcChenState="FOLLOW"
 R.buff(h,u,"tamed_boost",-1,a)
 if u.SetHealth and u.GetMaxHealth then u:SetHealth(u:GetMaxHealth()) end
 for _,list in ipairs({m.arena.foes,m.arena.units}) do for i=#list,1,-1 do if list[i]==u then table.remove(list,i) end end end
 m.flock=m.flock or {} m.flock[u]=0
 X.pop("penhit",u:GetAbsOrigin(),120) X.log("TAME",h,u,count(m))
end)
function tame:CastFilterResultTarget(u)
 if IsServer() and (not X.ordinary(u) or u.wcTamed) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function tame:GetCustomCastErrorTarget() return "Нужен обычный противник" end
local function clearBless(m)
 local u=m.bless
 if u and X.valid(u) then u:RemoveModifierByName("modifier_wc_favor_link") end
 if m.blessFx then X.cut(m.blessFx) m.blessFx=nil end
 m.bless=nil m.favorEnd=nil m.blessLink=nil
end
R.skill("favor","chen_divine_favor",function(m,a,o,h,u)
 clearBless(m)
 if not X.live(u) then return end
 m.bless=u m.favorEnd=X.now()+(o and R.val(o,"duration",8) or 8)
 -- R5/R6 explicit 30s cooldown when Gift 3 link is active
 if m.on[3]==1 then
  m.blessLink=true
  R.buff(h,u,"favor_link",-1,a)
  if a and a.EndCooldown and a.StartCooldown then
   a:EndCooldown()
   a:StartCooldown(30)
  end
 else
  m.blessLink=false
 end
 X.pop("healJ",nil,nil,u)
end,true)
function M.sync(m,e,h,on)
 for _,k in ipairs({"pen","tame","favor"}) do R.swap(m,k,true) end
 local o=h:FindAbilityByName("chen_zealot")
 if o and o:IsActivated() then o:SetActivated(false) h:RemoveModifierByName("modifier_chen_zealot_aura") end
 h:RemoveModifierByName("modifier_chen_divine_favor_aura")
 if (on[3]~=1 and m.blessLink~=false) or not X.live(m.bless) or (on[3]~=1 and X.now()>=(m.favorEnd or 0)) then clearBless(m) end
end
function M.death(m,e,h,on)
 local u=e.unit
 if u and u==m.bless then clearBless(m) end
 if not m.flock then return end
 if m.flock[u] then
  m.flock[u]=nil
  if on[1]==1 then
   local p=u:GetAbsOrigin()
   for _,v in ipairs(X.all(h,p,C.reach)) do if v.winterFoe then pen(m,v,p) break end end
  end
 elseif e.attacker and m.flock[e.attacker] and u.winterFoe and not u.wcPractice and on[2]==1 then
  local v=e.attacker m.flock[v]=m.flock[v]+1
  X.log("VETERAN",h,v,m.flock[v])
 end
end
function M.hurt(m,e,h,on)
 if on[3]~=1 then
  if m.bless and m.blessLink~=false then clearBless(m) end
  return
 end
 if m.bless and not X.live(m.bless) then clearBless(m) return end
 if X.live(m.bless) and e.unit.winterFoe and (e.attacker==h or (m.flock and m.flock[e.attacker])) then
  heal(m,m.bless,e.damage*C.link,h:FindAbilityByName("chen_divine_favor"))
 end
end
function M.cast(m,e,h,on)
 local a=e.ability
 if e.unit==h and a:GetAbilityName()=="chen_hand_of_god" and on[4]==1 then
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
   heal(m,v,a:GetSpecialValueFor("heal_amount"),a,true)
  end)
 end
end
function M.tick(m,e,h,on)
 local p=h:GetAbsOrigin() local t=X.now() local n=0 local i=0
 local a=h:FindAbilityByName("chen_divine_favor")
 local pulse=t>=(m.pulse or -1)
 if pulse then m.pulse=t+1 end
 for u,kills in pairs(m.flock or {}) do
  if not X.live(u) then m.flock[u]=nil
  else
   i=i+1
   local size=math.floor(kills/C.threshold)
   if size>0 and on[2]==1 then
    local b=u:FindModifierByName("modifier_wc_vet") or R.buff(h,u,"vet",-1)
    if b:GetStackCount()~=size then b:SetStackCount(size) end
   elseif on[2]==0 then u:RemoveModifierByName("modifier_wc_vet") end
   local d=(u:GetAbsOrigin()-p):Length2D()
   if d<=C.aura then n=n+C.creep end
   -- 05_ALLIES.md + R7 §17.3.14: 4-state Discipline FSM strictly within 1200 radius with widened loose formation!
   local leash=1200
   local totalFlock=math.max(1,count(m))
   local angle=(i-1)/totalFlock*math.pi*2
   local ringRadius=(i%2==0) and 480 or 370 -- R7 widened staggered spacing (prevents tight clumping)
   local formPos=p+Vector(math.cos(angle),math.sin(angle),0)*ringRadius
   if u:IsStunned() or u:IsHexed() or u:IsRooted() then
    u.wcChenState="SUSPENDED"
   elseif d>leash then
    u.wcChenState="RETURN"
    u:MoveToPosition(formPos)
   else
    local target,bestD=nil,1e9
    for _,v in ipairs(X.all(h,p,leash)) do
     if v.winterFoe and not v.wcPractice and X.live(v) then
      local vd=(v:GetAbsOrigin()-u:GetAbsOrigin()):Length2D()
      if vd<bestD then bestD=vd target=v end
     end
    end
    if target then
     u.wcChenState="ENGAGE"
     if u:GetAttackTarget()~=target then u:MoveToTargetToAttack(target) end
    else
     u.wcChenState="FOLLOW"
     if (u:GetAbsOrigin()-formPos):Length2D()>85 then u:MoveToPosition(formPos) end
    end
   end
  end
 end
 if m.bless then
  if not X.live(m.bless) then clearBless(m)
  elseif on[3]~=1 and (m.blessLink~=false or t>=(m.favorEnd or 0)) then clearBless(m)
  elseif on[3]==1 and not m.blessLink then
   m.blessLink=true
   R.buff(h,m.bless,"favor_link",-1,a)
  end
 end
 if not h:IsAlive() then return end
 local favorOn=a and a:GetLevel()>0
 local auraRadius=a and R.val(a,"aura_radius",1200) or 1200
 local searchRadius=math.max(C.aura,auraRadius)
 local activeFavor={}
 if not favorOn and m.favorUnits then
  for u in pairs(m.favorUnits) do
   if X.valid(u) then u:RemoveModifierByName("modifier_wc_favor") end
  end
  m.favorUnits=nil
 end
 for _,u in ipairs(X.all(h,p,searchRadius,true)) do
  if u:GetTeamNumber()==h:GetTeamNumber() then
   local d=(u:GetAbsOrigin()-p):Length2D()
   if u~=h and u:IsRealHero() and not u:IsIllusion() and d<=C.aura then n=n+C.hero end
   if favorOn and d<=auraRadius then
    local mult=(on[3]==0 and u==m.bless and m.favorEnd and t<m.favorEnd) and C.favor or 1
    local fb=R.buff(h,u,"favor",.45,a)
    if fb then fb:SetStackCount(R.val(a,"armor",3)*mult) end
    if pulse then heal(m,u,R.val(a,"heal_rate",6)*mult,a) end
    activeFavor[u]=true
   elseif not favorOn then
    u:RemoveModifierByName("modifier_wc_favor")
   end
  end
 end
 if favorOn then
  for u in pairs(m.favorUnits or {}) do
   if not activeFavor[u] and X.valid(u) then u:RemoveModifierByName("modifier_wc_favor") end
  end
  m.favorUnits=activeFavor
 end
 R.buff(h,h,"flock",.5):SetStackCount(n)
end
function M.cleanup(m)
 clearBless(m)
 for u in pairs(m.favorUnits or {}) do
  if X.valid(u) then u:RemoveModifierByName("modifier_wc_favor") end
 end
 m.favorUnits=nil
 for u in pairs(m.flock or {}) do X.remove(u) end
end
function M.status(m) return "Паства  "..count(m).."  •  Дальность +"..m.h:GetModifierStackCount("modifier_wc_flock",m.h) end
end
