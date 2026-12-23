local X=require("winter.pack_common")
local C=require("winter.third_cfg")
local B={}
wc_client=class({})
wc_track=class({})
wc_toss=class({})
modifier_wc_client=class({})
modifier_wc_cheese=class({})
modifier_wc_mark=class({})
modifier_wc_slow3=class({})
local R=modifier_wc_cheese
local A=modifier_wc_mark
function modifier_wc_client:IsPurgable() return false end
function modifier_wc_client:RemoveOnDeath() return false end
function modifier_wc_client:GetTexture() return "bounty_hunter_track" end
function R:IsPurgable() return false end
function R:GetTexture() return "item_cheese" end
function R:DeclareFunctions() return {MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_MODEL_SCALE} end
function R:GetModifierConstantHealthRegen() return self:GetStackCount()/10 end
function R:GetModifierMoveSpeedBonus_Percentage() return math.min(C.maxSpeed,self:GetStackCount()/10*C.speedPer) end
function R:GetModifierModelScale() return -math.min(100*(1-C.minSize),self:GetStackCount()/10*C.shrinkPer) end
function A:IsDebuff() return true end
function A:GetTexture() return "bounty_hunter_track" end
function A:GetEffectName() return X.fx.scroll end
function A:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end
function A:DeclareFunctions() return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE} end
function A:GetModifierIncomingDamage_Percentage() return self:GetAbility():GetSpecialValueFor("target_damage_amp") end
function A:OnDestroy()
 if IsServer() and X.valid(self:GetCaster()) and self:GetParent():IsAlive() and self:GetParent():GetHealth()>0 then
  local m=self:GetCaster():FindModifierByName("modifier_winter_gifts")
  if m then m.marks[self:GetParent()]=nil end
 end
end
function modifier_wc_slow3:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_slow3:GetModifierMoveSpeedBonus_Percentage() return -self:GetAbility():GetSpecialValueFor("slow") end
function B.discount(h)
 local m=h:FindModifierByName("modifier_winter_gifts")
 return math.min(C.discountCap,(m and m.clients or 0)*C.discountStep)
end
function B.reset(m)
 if C.resetDiscount then m.clients=0 end
 m.marks={}
end
function B.status(m)
 local mix={}
 for _,i in ipairs(m.mix or {1,2,3}) do mix[#mix+1]=({"Урон","Холод","Уязвимость"})[i] end
 return "Скидка "..B.discount(m.h).."% • "..table.concat(mix," + ").." • Крит +"..(m.shadow or 0).."%"
end
local function update(m)
 local sum=0
 for i=#m.cheeses,1,-1 do
  local b=m.cheeses[i]
  if b.untilTime<=X.now() then table.remove(m.cheeses,i) else sum=sum+b.rate end
 end
 local h=m.h
 if sum==0 then h:RemoveModifierByName("modifier_wc_cheese") return end
 local r=h:FindModifierByName("modifier_wc_cheese") or h:AddNewModifier(h,nil,"modifier_wc_cheese",{})
 if r then r:SetStackCount(math.floor(math.min(sum,C.cap)*10+.5)) end
end
local function pay(m,u,n,k)
 local h=m.h
 if n<=0 or u.wcPractice then return end
 if not m:has("bounty_hunter",4) then
  local gold=h:GetGold()
  h:ModifyGold(n,true,DOTA_ModifyGold_Unspecified)
  X.log("HUNTER_GOLD",h,u,k,h:GetGold()-gold)
  return
 end
 m:record(4,u)
 m.cheeses=m.cheeses or {}
 local rate=math.min(C.perPayment,n*C.regen)
 table.insert(m.cheeses,{rate=rate,untilTime=X.now()+C.cheeseTime})
 update(m)
 X.log("CHEESE",h,u,k,n,rate)
 if (m.nextCheese or -1)>X.now() then return end
 m.nextCheese=X.now()+.22
 local t=X.now()
 local prop=X.prop("cheese",h:GetAbsOrigin()+Vector(0,0,145),.8)
 h:EmitSound("DOTA_Item.Cheese.Activate")
 X.timer(h,0,function()
  local dt=X.now()-t
  if dt<.65 and X.valid(prop) then
   prop:SetAbsOrigin(h:GetAbsOrigin()+Vector(0,0,135+95*dt))
   prop:SetAngles(0,dt*480,0)
   return .03
  end
 end,function() X.remove(prop) end)
end
function B.kill(m,u)
 if not m.marks[u] or m.marks[u]<X.now() then return end
 m.marks[u]=nil
 if u.wcSettledBy==m then return end
 u.wcSettledBy=m
 local h=m.h
 local a=h:FindAbilityByName("bounty_hunter_track")
 if B.state.phase=="fight" then
  m.clients=(m.clients or 0)+1
  X.log("DISCOUNT",h,u,m.clients,B.discount(h))
 end
 pay(m,u,a:GetSpecialValueFor("bonus_gold_self"),"track")
 local radius=a:GetSpecialValueFor("bonus_gold_radius")
 for _,ally in ipairs(FindUnitsInRadius(h:GetTeamNumber(),u:GetAbsOrigin(),nil,radius,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_HERO,0,FIND_ANY_ORDER,false)) do
  local id=ally:GetPlayerOwnerID()
  if ally~=h and id>=0 and ally:IsRealHero() and not ally:IsIllusion() and PlayerResource:GetSelectedHeroEntity(id)==ally then
   local amount=a:GetSpecialValueFor("bonus_gold")
   ally:ModifyGold(amount,true,DOTA_ModifyGold_Unspecified)
   X.log("TRACK_TEAM",h,ally,amount)
  end
 end
 X.pop("coin",nil,nil,h)
end
local function mark(m,u)
 local h=m.h
 local a=h:FindAbilityByName("bounty_hunter_track")
 if not a or a:GetLevel()<1 or h:PassivesDisabled() or u.wcPractice then return end
 local fresh=not m.marks[u] or m.marks[u]<X.now()
 m.marks[u]=X.now()+C.mark
 if X.live(u) then
  u:AddNewModifier(h,a,"modifier_wc_mark",{duration=C.mark})
  if fresh then u:EmitSound("Hero_BountyHunter.Target") end
 end
 X.log("TRACK",h,u,C.mark)
end
modifier_wc_poison=class({})
local toxin=modifier_wc_poison
function toxin:IsDebuff() return true end
function toxin:GetTexture() return "bounty_hunter_jinada" end
function toxin:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE} end
function toxin:GetModifierMoveSpeedBonus_Percentage() return -15*(self:GetStackCount()%10) end
function toxin:GetModifierIncomingDamage_Percentage() return 10*math.floor(self:GetStackCount()/10) end
function B.mix(m,n)
 if m.kind~="bounty_hunter" or m.on[2]~=1 or not n or n<1 or n>3 or n%1~=0 then return end
 m.mix=m.mix or {}
 if #m.mix==3 then table.remove(m.mix,1) end
 m.mix[#m.mix+1]=n
end
local function jin(m,u,a)
 if not u.wcPractice then pay(m,u,a:GetSpecialValueFor("gold_steal"),"jinada") end
 if m.on[2]~=1 or not X.live(u) then return end
 local count={0,0,0}
 for _,i in ipairs(m.mix or {1,2,3}) do count[i]=count[i]+1 end
 local b=u:AddNewModifier(m.h,a,"modifier_wc_poison",{duration=3})
 if b then b:SetStackCount(count[2]+10*count[3]) end
 local n=m.h:GetAverageTrueAttackDamage(u)*count[1]*.1
 local t=0
 if n>0 then X.timer(m.h,1,function()
  if not X.live(u) then return end
  X.hurt(m.h,a,u,n) t=t+1 if t<3 then return 1 end
 end) end
 m:record(2,u)
end
function B.start(m,e)
 if B.walk(m) then m.strike={target=e.target,bonus=m.shadow or 0,at=X.now()} end
 local a=m.h:FindAbilityByName("bounty_hunter_jinada")
 m.jinPending=nil
 if a and a:GetLevel()>0 and a:IsCooldownReady() and not m.h:PassivesDisabled() and e.target and e.target.winterFoe then
  m.jinPending={target=e.target,record=e.record,a=a,enabled=a:GetAutoCastState() or m.h:GetCurrentActiveAbility()==a,expires=X.now()+2}
 end
end
function B.landed(m,e)
 if m.strike and e.target==m.strike.target then
  local u=e.target m.strike=nil m.shadow=0
  X.timer(m.h,.03,function()
   if not X.live(u) and X.live(m.h) then
    local a=m.h:FindAbilityByName("bounty_hunter_wind_walk")
    m.h:AddNewModifier(m.h,a,"modifier_bounty_hunter_wind_walk",{duration=a:GetSpecialValueFor("duration")})
   end
  end)
 end
 local j=m.jinPending
 if not j or j.target~=e.target or (j.record and e.record and e.record~=j.record) then return end
 m.jinPending=nil
 if j.a:IsCooldownReady() and not j.enabled then return end
 mark(m,e.target)
 jin(m,e.target,j.a)
 if not X.live(e.target) then B.kill(m,e.target) end
end
function B.walk(m)
 return m.on[3]==1 and m.h:HasModifier("modifier_bounty_hunter_wind_walk") and m.h:IsInvisible()
end
function B.tick(m)
 local h=m.h
 if X.now()>=(m.nextSweep or 0) then
  m.nextSweep=X.now()+1
  for u,expires in pairs(m.marks) do if expires<X.now() or not X.valid(u) then m.marks[u]=nil end end
 end
 if m.jinPending and X.now()>m.jinPending.expires then m.jinPending=nil end
 if m.cheeses then
  if not h:IsAlive() or m.on[4]~=1 then m.cheeses={} end
  update(m)
  if #m.cheeses==0 then m.cheeses=nil end
 end
 if m.strike and X.now()-m.strike.at>2 then m.strike=nil end
 if not B.walk(m) then m.shadow=0 m.shadowAt=nil return end
 for _,u in ipairs(X.all(h,h:GetAbsOrigin(),C.pocketRange)) do if u.winterFoe then
  m.shadowAt=m.shadowAt or X.now()+1
  if X.now()>=m.shadowAt then m.shadow=(m.shadow or 0)+C.shadow m.shadowAt=X.now()+1 end
  return
 end end
 m.shadowAt=nil
end
function B.sync(m,swap)
 local h=m.h
 local old=h:FindAbilityByName("bounty_hunter_big_game_hunter")
 if old and old:IsActivated() then
  old:SetActivated(false) old:SetHidden(true)
  h:RemoveModifierByName("modifier_bounty_hunter_big_game_hunter")
 end
 local c=h:FindAbilityByName("wc_client") or h:AddAbility("wc_client")
 if c:GetLevel()==0 then c:SetLevel(1) end
 local mod=h:FindModifierByName("modifier_wc_client") or h:AddNewModifier(h,c,"modifier_wc_client",{})
 if mod then mod:SetStackCount(m.clients or 0) end
 for _,pair in ipairs({{"bounty_hunter_track","wc_track"},{"bounty_hunter_shuriken_toss","wc_toss"}}) do
  local a=swap(h,pair[1],pair[2],true)
  local o=h:FindAbilityByName(pair[1])
  if a and o:GetLevel()~=a:GetLevel() then o:SetLevel(a:GetLevel()) end
 end
end
local function native(a) return a:GetCaster():FindAbilityByName("bounty_hunter_shuriken_toss") end
function wc_toss:GetCastRange(p,u)
 local orig=native(self)
 if orig and orig.GetCastRange then return orig:GetCastRange(p,u) end
 return self.BaseClass.GetCastRange(self,p,u)
end
function wc_toss:GetCooldown(i)
 local orig=native(self)
 if orig and orig.GetCooldown then return orig:GetCooldown(i) end
 return self.BaseClass.GetCooldown(self,i)
end
function wc_toss:GetManaCost(i)
 local orig=native(self)
 if orig and orig.GetManaCost then return orig:GetManaCost(i) end
 return self.BaseClass.GetManaCost(self,i)
end
local function impact(a,s,u,path)
 if not X.live(u) or u:IsMagicImmune() or s.hits[u] then return end
 s.hits[u]=true
 local m,o=s.m,native(a)
 local h=m.h
 if not path or C.pathMarks then mark(m,u) end
 if path then m:record(1,u) end
 local j=h:FindAbilityByName("bounty_hunter_jinada")
 local damage=o:GetSpecialValueFor("bonus_damage")
 if h:HasScepter() and j and j:GetLevel()>0 then
  jin(m,u,j)
  damage=damage+j:GetSpecialValueFor("bonus_damage")
  X.pop("cut",nil,nil,u)
 end
 u:EmitSound("Hero_BountyHunter.Shuriken.Impact")
 u:AddNewModifier(h,o,"modifier_wc_slow3",{duration=o:GetSpecialValueFor("slow_duration")})
 X.log("TOSS_HIT",h,u,s.id,path,damage)
 X.hurt(h,a,u,damage)
end
local function fly(a,m,from,target,visited)
 local h=m.h
 a.serial=(a.serial or 0)+1
 local id=a.serial
 visited[target]=true
 a.flights=a.flights or {}
 local start=from:GetAbsOrigin()
 local s={m=m,id=id,target=target,prev=start,hits={},visited=visited,epoch=X.epoch}
 a.flights[id]=s
 local handle=ProjectileManager:CreateTrackingProjectile({Ability=a,Source=from,Target=target,EffectName=X.fx.toss,
  iMoveSpeed=native(a):GetSpecialValueFor("speed"),bDodgeable=true,bIsAttack=false,
  iSourceAttachment=from==h and DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 or DOTA_PROJECTILE_ATTACHMENT_HITLOCATION,
  vSourceLoc=start,ExtraData={flight=id}})
 X.log("TOSS",h,target,id,handle,start)
 X.timer(h,8,function() end,function() if X.valid(a) then a.flights[id]=nil end end)
end
function wc_toss:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or not X.live(u) then return end
 h:EmitSound("Hero_BountyHunter.Shuriken")
 fly(self,m,h,u,{})
end
function wc_toss:OnProjectileThink_ExtraData(p,k)
 local s=self.flights and self.flights[tonumber(k.flight)]
 if not s or s.epoch~=X.epoch or not X.valid(s.m) or s.m.h.wcGone then return end
 local h=s.m.h
 local width=native(self):GetSpecialValueFor("passthrough_width")
 for _,u in ipairs(FindUnitsInLine(h:GetTeamNumber(),s.prev,p,nil,width,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
  if u.winterFoe and u~=s.target then impact(self,s,u,true) end
 end
 s.prev=p
end
function wc_toss:OnProjectileHit_ExtraData(u,p,k)
 local id=tonumber(k.flight)
 local s=self.flights and self.flights[id]
 if not s then return true end
 self.flights[id]=nil
 if not X.live(u) or s.epoch~=X.epoch or not X.valid(s.m) or s.m.h.wcGone or u:TriggerSpellAbsorb(self) then return true end
 local m=s.m
 local nextTargets={}
 for _,v in ipairs(X.all(m.h,p,native(self):GetSpecialValueFor("bounce_aoe"))) do
  if not s.visited[v] and v.winterFoe and (m.marks[v] or -1)>X.now() and not v:IsMagicImmune() then table.insert(nextTargets,v) end
 end
 if #nextTargets>0 and m.on[1]==1 and not s.visited.split and (m.marks[u] or -1)>X.now() then
  for i=1,2 do
   local copy={split=true} for v in pairs(s.visited) do copy[v]=true end
   fly(self,m,u,nextTargets[i] or nextTargets[1],copy)
  end
 elseif #nextTargets>0 then fly(self,m,u,nextTargets[1],s.visited) end
 impact(self,s,u,false)
 return true
end
return B
