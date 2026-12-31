return function(R)
local BossImmunity=require("winter.boss_immunity")
local X,C=R.X,R.config.chen
local M={} R.modules.chen=M
X.fx.excessBarrier=X.fx.excessBarrier or "particles/items2_fx/medallion_of_courage_friend_shield.vpcf"
X.fx.favorLink=X.fx.favorLink or X.fx.link or "particles/units/heroes/hero_wisp/wisp_tether.vpcf"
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
local function sfCooldown(self,baseName,key,i)
 local h=self:GetCaster()
 local o=h and h:FindAbilityByName(baseName)
 local base=(o and o.GetCooldown and o:GetCooldown(i)) or (self.BaseClass and self.BaseClass.GetCooldown and self.BaseClass.GetCooldown(self,i)) or 0
 if base<=0 then return 0 end
 local delta=sfStat(h,key)
 return delta~=0 and math.max(0.1,base+delta) or base
end
local function adjustNativeCooldown(h,ab,key)
 local delta=sfStat(h,key)
 if delta==0 or not X.valid(ab) or not ab.GetCooldownTimeRemaining then return end
 X.timer(h,0.01,function()
  if not X.valid(ab) or not ab.EndCooldown or not ab.StartCooldown then return end
  local rem=ab:GetCooldownTimeRemaining() or 0
  if rem>0 then
   ab:EndCooldown()
   ab:StartCooldown(math.max(0.1,rem+delta))
  end
 end)
end
-- chen_penitence_proj_hit.vpcf spawns & locks particles on CP3 (C_INIT_CreateWithinSphere + C_OP_PositionLock).
local function popPenHit(pos,r)
 local path=X.fx.penhit
 if not path then return end
 local id=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(id,0,pos)
 if r then ParticleManager:SetParticleControl(id,1,Vector(r,r,r)) end
 ParticleManager:SetParticleControl(id,3,pos)
 ParticleManager:ReleaseParticleIndex(id)
end
local range=R.mod("flock",{MODIFIER_PROPERTY_ATTACK_RANGE_BONUS})
function range:GetModifierAttackRangeBonus() return self:GetStackCount() end
local vet=R.mod("vet",{MODIFIER_PROPERTY_HEALTH_BONUS,MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE,MODIFIER_PROPERTY_MODEL_SCALE})
function vet:GetModifierHealthBonus() return self:GetStackCount()*C.hp*(1+sfStat(self:GetCaster(),"chen_7")/100) end
function vet:GetModifierBaseAttack_BonusDamage() return self:GetStackCount()*C.damage*(1+sfStat(self:GetCaster(),"chen_7")/100) end
function vet:GetModifierModelScale() return math.min(60,self:GetStackCount()*C.size) end
local shield=R.mod("excess",{MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT})
function shield:GetTexture() return "chen_hand_of_god" end
function shield:OnCreated()
 if IsServer() then
  local p=self:GetParent()
  -- UNVERIFIED_L3: confirm medallion_of_courage_friend_shield.vpcf attachment/scale on allies in live Dota 2.
  if X.valid(p) and not self.fx then
   self.fx=X.particle("excessBarrier",nil,nil,p)
  end
 end
end
function shield:OnDestroy()
 if IsServer() and self.fx then X.cut(self.fx) self.fx=nil end
end
function shield:GetModifierIncomingDamageConstant(e)
 local n=self:GetStackCount()
 if not IsServer() then return n end
 if not e or not e.damage or e.damage<=0 then return 0 end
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
function tamedBoost:GetModifierExtraHealthPercentage() return 25+sfStat(self:GetCaster(),"chen_5") end
function tamedBoost:GetModifierBaseDamageOutgoing_Percentage() return 25+sfStat(self:GetCaster(),"chen_5") end
local function trackHp(m,v)
 if not m or not X.live(v) or not v.GetHealth then return end
 m.lastHp=m.lastHp or {}
 m.lastHp[v]=v:GetHealth()
end
local function heal(m,v,n,a,already)
 if not X.live(v) or not n or n<=0 then return end
 if v.HasModifier and v:HasModifier("modifier_wc_blue") then return end
 local curHp=v:GetHealth()
 local maxHp=v:GetMaxHealth()
 local excess=0
 if already then
  -- Post-heal callback (e.g., Hand of God): curHp already includes n.
  -- If still below maxHp, overheal is strictly 0; otherwise compute from tracked pre-heal HP.
  if curHp>=maxHp then
   local preHp=(m.lastHp and m.lastHp[v]~=nil) and math.min(m.lastHp[v],curHp) or curHp
   excess=math.max(0,preHp+n-maxHp)
  end
 else
  excess=math.max(0,n+curHp-maxHp)
  v:Heal(n,a)
 end
 trackHp(m,v)
 if m.on[4]==1 and excess>0 then
  local cap=math.floor(maxHp*C.barrier)
  local b=v:FindModifierByName("modifier_wc_excess") or R.buff(m.h,v,"excess",-1,a)
  if b then
   local nextStacks=math.floor(math.min(cap,b:GetStackCount()+excess*C.convert))
   if nextStacks>0 then b:SetStackCount(nextStacks) elseif b.Destroy then b:Destroy() end
  end
 end
end
local function pen(m,v,from)
 local h=m.h local a=h:FindAbilityByName("chen_penitence")
 if not a or not X.live(v) then return end
 local p=v:GetAbsOrigin()
 local area=C.area+sfStat(h,"chen_3")
 -- R7 §17.3.14: Explicit visible Penitence projectile particle + cast/impact sounds!
 -- CP3 drives the end_cap child chen_penitence_proj_hit.vpcf at target position.
 local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_chen/chen_penitence_proj.vpcf",PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,from+Vector(0,0,85))
 ParticleManager:SetParticleControl(fx,1,p+Vector(0,0,85))
 ParticleManager:SetParticleControl(fx,2,Vector(R.val(a,"speed",1200),0,0))
 ParticleManager:SetParticleControl(fx,3,p+Vector(0,0,85))
 h:EmitSound("Hero_Chen.PenitenceCast")
 local last=X.now()
 X.timer(h,0,function()
  if X.live(v) then p=v:GetAbsOrigin() end
  local now=X.now() local d=p-from local step=(now-last)*R.val(a,"speed",1200) last=now
  if d:Length2D()>step+12 then
   from=from+d:Normalized()*step
   ParticleManager:SetParticleControl(fx,0,from+Vector(0,0,85))
   ParticleManager:SetParticleControl(fx,1,p+Vector(0,0,85))
   ParticleManager:SetParticleControl(fx,3,p+Vector(0,0,85)) return .02
  end
  EmitSoundOnLocationWithCaster(p,"Hero_Chen.PenitenceImpact",h)
  popPenHit(p,area)
  local n=C.power*a:GetLevel()+sfStat(h,"chen_1")
  for _,u in ipairs(X.all(h,p,area,true)) do
   if u.winterFoe then
    u:AddNewModifier(h,a,"modifier_chen_penitence",{duration=R.val(a,"duration",6)})
    X.hurt(h,a,u,n)
   elseif u:GetTeamNumber()==h:GetTeamNumber() then heal(m,u,n,a) end
  end
 end,function() X.cut(fx) end)
end
local penAb=R.skill("pen","chen_penitence",function(m,a,o,h,u) pen(m,u,h:GetAbsOrigin()) end)
if penAb then
 function penAb:GetCooldown(i) return sfCooldown(self,"chen_penitence","chen_4",i) end
end
local function count(m)
 local n=0 for u in pairs(m.flock or {}) do if X.live(u) then n=n+1 end end return n
end
local tame=R.skill("tame","chen_holy_persuasion",function(m,a,o,h,u)
 if not BossImmunity.isTameableByChen(u,h) or count(m)>=(m.on[2]==1 and C.max or C.base) then a:EndCooldown() h:GiveMana(a:GetManaCost(math.max(0,a:GetLevel()-1))) return end
 u:Stop() u:SetTeam(h:GetTeamNumber()) u:SetIdleAcquire(false)
 if u.SetOwner then u:SetOwner(h) end
 u.winterFoe=nil u.wcTamed=h u.wcChenState="FOLLOW"
 R.buff(h,u,"tamed_boost",-1,a)
 if u.SetHealth and u.GetMaxHealth then u:SetHealth(u:GetMaxHealth()) end
 for _,list in ipairs({m.arena.foes,m.arena.units}) do for i=#list,1,-1 do if list[i]==u then table.remove(list,i) end end end
 m.flock=m.flock or {} m.flock[u]=0
 popPenHit(u:GetAbsOrigin(),120) X.log("TAME",h,u,count(m))
end)
if tame then
 function tame:GetCooldown(i) return sfCooldown(self,"chen_holy_persuasion","chen_6",i) end
end
function tame:CastFilterResultTarget(u)
 if IsServer() and not BossImmunity.isTameableByChen(u,self:GetCaster()) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function tame:GetCustomCastErrorTarget() return "Можно приручать только малых и средних крипов" end
local function clearBless(m)
 local u=m.bless
 if u and X.valid(u) then u:RemoveModifierByName("modifier_wc_favor_link") end
 if m.blessFx then X.cut(m.blessFx) m.blessFx=nil end
 m.bless=nil m.favorEnd=nil m.blessLink=nil
end
local function ensureBlessFx(m,h,u)
 if m.blessFx then return end
 if not X.live(h) or not X.live(u) or not ParticleManager or not ParticleManager.CreateParticle then return end
 -- UNVERIFIED_L3: confirm wisp_tether.vpcf CP0/CP1 attach points and visual color on Chen link in live Dota 2.
 local fx=ParticleManager:CreateParticle(X.fx.favorLink,PATTACH_ABSORIGIN_FOLLOW,h)
 local attach=PATTACH_POINT_FOLLOW or PATTACH_ABSORIGIN_FOLLOW
 if ParticleManager.SetParticleControlEnt then
  ParticleManager:SetParticleControlEnt(fx,0,h,attach,"attach_hitloc",h:GetAbsOrigin(),true)
  ParticleManager:SetParticleControlEnt(fx,1,u,attach,"attach_hitloc",u:GetAbsOrigin(),true)
 elseif ParticleManager.SetParticleControl then
  ParticleManager:SetParticleControl(fx,0,h:GetAbsOrigin()+Vector(0,0,80))
  ParticleManager:SetParticleControl(fx,1,u:GetAbsOrigin()+Vector(0,0,80))
 end
 m.blessFx=fx
end
R.skill("favor","chen_divine_favor",function(m,a,o,h,u)
 clearBless(m)
 if not X.live(u) then return end
 m.bless=u m.favorEnd=X.now()+(o and R.val(o,"duration",8) or 8)
 -- R5/R6 explicit 30s cooldown when Gift 3 link is active
 if m.on[3]==1 then
  m.blessLink=true
  R.buff(h,u,"favor_link",-1,a)
  ensureBlessFx(m,h,u)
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
 if on[4]==1 and X.live(h) then
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v) trackHp(m,v) end)
 end
end
function M.death(m,e,h,on)
 local u=e.unit
 if u and (u==m.bless or u==h) then clearBless(m) end
 if not m.flock then return end
 if m.flock[u] then
  m.flock[u]=nil
  if on[1]==1 and X.valid(u) and X.valid(h) then
   local p=u:GetAbsOrigin()
   for _,v in ipairs(X.all(h,p,C.reach)) do if v.winterFoe and not v.wcPractice and X.live(v) then pen(m,v,p) break end end
  end
 elseif e.attacker and m.flock[e.attacker] and u and u.winterFoe and not u.wcPractice and on[2]==1 then
  local v=e.attacker m.flock[v]=m.flock[v]+1
  X.log("VETERAN",h,v,m.flock[v])
 end
end
function M.hurt(m,e,h,on)
 if e and e.unit and X.live(e.unit) and e.unit.GetTeamNumber and h and h.GetTeamNumber and e.unit:GetTeamNumber()==h:GetTeamNumber() then
  trackHp(m,e.unit)
 end
 if on[3]~=1 then
  if m.bless and m.blessLink~=false then clearBless(m) end
  return
 end
 if m.bless and not X.live(m.bless) then clearBless(m) return end
 if X.live(m.bless) and e.unit and e.unit.winterFoe and (e.attacker==h or (m.flock and m.flock[e.attacker])) then
  local linkPct=C.link+sfStat(h,"chen_10")/100
  heal(m,m.bless,e.damage*linkPct,h:FindAbilityByName("chen_divine_favor"))
 end
end
function M.cast(m,e,h,on)
 local a=e and e.ability
 if not a or e.unit~=h then return end
 if a:GetAbilityName()=="chen_hand_of_god" then
  adjustNativeCooldown(h,a,"chen_13")
  local bonusHeal=sfStat(h,"chen_11")
  if on[4]==1 or bonusHeal>0 then
   R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
    if on[4]==1 then heal(m,v,a:GetSpecialValueFor("heal_amount"),a,true) end
    if bonusHeal>0 then heal(m,v,bonusHeal,a) end
   end)
  end
  local hot=sfStat(h,"chen_12")
  if hot>0 and X.timer then
   -- UNVERIFIED_L3: confirm chen_hand_of_god hot_duration KV key name in live Dota 2.
   local rawDur=(a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("hot_duration"))) or 0
   local ticks=math.max(1,math.floor((rawDur>0 and rawDur or 10)+0.5))
   local done=0
   local srcAb=a
   X.timer(h,1.0,function()
    if not X.valid(h) then return end
    done=done+1
    R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
     if X.live(v) then heal(m,v,hot,X.valid(srcAb) and srcAb or nil) end
    end)
    if done<ticks then return 1.0 end
   end)
  end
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
   ensureBlessFx(m,h,m.bless)
  elseif on[3]==1 and m.blessLink and not m.blessFx then
   ensureBlessFx(m,h,m.bless)
  end
 end
 if not h:IsAlive() then return end
 if on[4]==1 then
  R.allies(h,p,FIND_UNITS_EVERYWHERE,function(v) trackHp(m,v) end)
 end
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
    -- chen_8/chen_9 are already granted directly to Chen via snowflakes.lua; share with aura allies without double-counting on Chen.
    local bonusArmor=(u~=h) and sfStat(h,"chen_8") or 0
    local bonusRegen=(u~=h) and sfStat(h,"chen_9") or 0
    local fb=R.buff(h,u,"favor",.45,a)
    if fb then fb:SetStackCount((R.val(a,"armor",3)+bonusArmor)*mult) end
    if pulse then heal(m,u,(R.val(a,"heal_rate",6)+bonusRegen)*mult,a) end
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
 local fb=R.buff(h,h,"flock",.5)
 if fb then fb:SetStackCount(n) end
end
function M.cleanup(m)
 clearBless(m)
 for u in pairs(m.favorUnits or {}) do
  if X.valid(u) then u:RemoveModifierByName("modifier_wc_favor") end
 end
 m.favorUnits=nil
 for u in pairs(m.flock or {}) do X.remove(u) end
 m.flock=nil
 m.lastHp=nil
 m.pulse=nil
 if X.valid(m.h) then m.h:RemoveModifierByName("modifier_wc_flock") end
end
function M.status(m)
 local stacks=(m and X.valid(m.h)) and m.h:GetModifierStackCount("modifier_wc_flock",m.h) or 0
 return "Паства  "..count(m).."  •  Дальность +"..stacks
end
end
