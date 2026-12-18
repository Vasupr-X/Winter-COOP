local G={}
local B,J,D,S="bounty_hunter","juggernaut","drow_ranger","silencer"
local names={[B]=true,[J]=true,[D]=true,[S]=true}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function enemy(u) return live(u) and u.winterFoe end
local function skill(h,k)
 local a=h:FindAbilityByName(k)
 if a and a:GetLevel()>0 then return a end
end
local function near(h,p,r,friendly)
 return FindUnitsInRadius(h:GetTeamNumber(),p,nil,r,friendly and DOTA_UNIT_TARGET_TEAM_FRIENDLY or DOTA_UNIT_TARGET_TEAM_ENEMY,
 friendly and DOTA_UNIT_TARGET_HERO or DOTA_UNIT_TARGET_ALL,DOTA_UNIT_TARGET_FLAG_NONE,FIND_CLOSEST,false)
end
local function hit(h,u,n,a,physical)
 if enemy(u) then ApplyDamage({victim=u,attacker=h,damage=n,ability=a,damage_type=physical and DAMAGE_TYPE_PHYSICAL or DAMAGE_TYPE_MAGICAL}) end
end
local function bonus(name,property,method)
 local m=class({})
 _G[name]=m
 function m:IsHidden() return true end
 function m:IsPurgable() return false end
 function m:DeclareFunctions() return {property} end
 m[method]=function(self) return self:GetStackCount() end
end
bonus("modifier_winter_mind",MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,"GetModifierBonusStats_Intellect")

modifier_winter_mute=class({})
function modifier_winter_mute:IsHidden() return true end
function modifier_winter_mute:CheckState() return {[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_SILENCED]=true} end
local function grant(h,u,name,n,d)
 local mod=u:AddNewModifier(h,nil,name,{duration=d})
 if mod then mod:SetStackCount(n) end
end
modifier_winter_gifts=class({})
local M=modifier_winter_gifts
G.classes={modifier_winter_gifts=M,modifier_winter_mind=modifier_winter_mind,modifier_winter_mute=modifier_winter_mute}
function M:IsHidden() return true end
function M:IsPurgable() return false end
function M:RemoveOnDeath() return false end
function M:DeclareFunctions()
 return {MODIFIER_EVENT_ON_ATTACK_LANDED,MODIFIER_EVENT_ON_ATTACK_START,MODIFIER_EVENT_ON_ABILITY_EXECUTED,MODIFIER_EVENT_ON_DEATH,
 MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
 MODIFIER_PROPERTY_MODEL_SCALE,MODIFIER_PROPERTY_EVASION_CONSTANT,MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
 MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE}
end
function M:OnCreated()
 self.h=self:GetParent()
 self.kind=self.h:GetUnitName():sub(15)
 self.on={1,1,1,1}
 self.stance=1 self.power=false self.temp={} self.perm=0 self.chain=0 self.buff={} self.marks={} self.pockets={} self.frost={} self.pool=0 self.words={}
 if not IsServer() then return end
 self:SetHasCustomTransmitterData(true)
 self:StartIntervalThink(0.2)
end
function M:AddCustomTransmitterData()
 return {bits=table.concat(self.on),stance=self.stance,power=self.power and 1 or 0,extra=self.extra or 0,intel=self.perm+#self.temp}
end
function M:HandleCustomTransmitterData(d)
 self.on={}
 for i=1,4 do self.on[i]=tonumber(tostring(d.bits):sub(i,i)) end
 self.stance=d.stance self.power=d.power==1 self.extra=d.extra self.perm=d.intel
end
function M:has(k,i) return self.kind==k and self.on and self.on[i]==1 end
function M:GetModifierAttackSpeedBonus_Constant() if self.power then return -80 end end
function M:GetModifierPreAttack_BonusDamage() if self.power then return self.extra or 0 end end
function M:GetModifierMoveSpeedBonus_Percentage() if self:has(B,4) then return 18 end end
function M:GetModifierModelScale() if self:has(B,4) then return -28 end end
function M:GetModifierEvasion_Constant() if self:has(J,2) and skill(self.h,"juggernaut_blade_dance") and self.stance==2 then return 50 end end
function M:GetModifierPreAttack_CriticalStrike() if self:has(J,2) and skill(self.h,"juggernaut_blade_dance") and self.stance==3 and RollPercentage(35) then return 220 end end
function M:GetModifierBonusStats_Intellect() if self.kind==S then return self.perm+#self.temp end end
function M:GetModifierTotalDamageOutgoing_Percentage(e)
 if not IsServer() or not enemy(e.target) then return end
 if self:has(D,4) and skill(self.h,"drow_ranger_marksmanship") then return (100-self.h:GetHealthPercent())*0.9 end
 if self.kind==J and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then
  local u=e.target
  local front=u:GetForwardVector():Dot((self.h:GetAbsOrigin()-u:GetAbsOrigin()):Normalized())>0
  return (front and 12 or 0)+(self:has(J,3) and self.focus==u and self.chain*12 or 0)
 end
end
function M:record(i)
 self.seen=self.seen or {}
 if not self.arena or self.seen[i] then return end
 self.seen[i]=true
 print("[Winter] effect "..self.kind.." "..i)
end
function M:pay(n)
 if self:has(B,4) then self:record(4) self.pool=self.pool+n*0.5 self.rate=self.pool/5
 else self.h:ModifyGold(n,true,DOTA_ModifyGold_Unspecified) end
end
function M:mark(u)
 local a=skill(self.h,"bounty_hunter_track")
 if a and enemy(u) then self.marks[u]=now()+9 u:AddNewModifier(self.h,a,"modifier_bounty_hunter_track",{duration=9}) end
end
function M:OnAttackStart(e)
 if not IsServer() or e.attacker~=self.h then return end
 local h=self.h
 if self.kind==B then local a=skill(h,"bounty_hunter_jinada") self.jin=a and a:IsCooldownReady() and not h:PassivesDisabled() end
 if self.kind==D then
  local a=skill(h,"drow_ranger_frost_arrows")
  self.arrow=a and (a:GetAutoCastState() or h:GetCurrentActiveAbility()==a) and a:IsFullyCastable()
 end
end
function M:OnAttackLanded(e)
 if not IsServer() then return end
 local h,u=self.h,e.target
 if self:has(J,4) and e.attacker:IsRealHero() and e.attacker:GetTeamNumber()==h:GetTeamNumber() then
  for _,w in pairs(Entities:FindAllByClassname("npc_dota_juggernaut_healing_ward")) do
   if live(w) and w:GetPlayerOwnerID()==h:GetPlayerOwnerID() and (w:GetAbsOrigin()-e.attacker:GetAbsOrigin()):Length2D()<500 then
    self:record(4)
    for _,v in ipairs(near(h,w:GetAbsOrigin(),500,true)) do v:Heal(35,nil) end
   end
  end
 end
 if u==h and self:has(J,2) and skill(self.h,"juggernaut_blade_dance") and self.stance==1 and enemy(e.attacker) and not h:IsStunned() and now()>(self.counter or 0) then
  self.counter=now()+0.7 h:PerformAttack(e.attacker,true,true,true,false,false,false,true)
 end
 if e.attacker~=h or not u or u:IsNull() or not u.winterFoe then return end
 if self.kind==J then self.chain=self.focus==u and math.min(10,self.chain+1) or 1 self.focus=u end
 if self.kind==B and self.jin and skill(h,"bounty_hunter_jinada") then
  self.jin=false self:mark(u) self:pay(12)
  if self:has(B,2) and RollPercentage(30) then self:record(2) h:AddItemByName(RollPercentage(50) and "item_flask" or "item_clarity") end
 end
 if self:has(D,1) and (self.arrow or u:HasModifier("modifier_drow_ranger_frost_arrows_slow")) and enemy(u) then
  local n=(self.frost[u] or 0)+1
  if n>=3 then self:record(1) u:AddNewModifier(h,nil,"modifier_stunned",{duration=1.5}) n=0 end
  self.frost[u]=n
 end
 if self.power then
  self:record(3)
  local p=h:GetAbsOrigin()
  local dir=(u:GetAbsOrigin()-p):Normalized()
  for _,v in ipairs(FindUnitsInLine(h:GetTeamNumber(),p,p+dir*1450,nil,105,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_ALL,0)) do
   if v~=u then hit(h,v,e.original_damage or e.damage,nil,true) end
  end
 end
end
function M:word(u,a,seen)
 if not enemy(u) or seen[u] then return end
 seen[u]=true
 self.words[u]={at=now()+2,seen=seen,a=a}
 u:AddNewModifier(self.h,a,"modifier_silence",{duration=2})
end
function M:OnAbilityExecuted(e)
 if not IsServer() or not e.ability or e.ability:IsItem() then return end
 local h,a,u=self.h,e.ability,e.target
 local k=a:GetAbilityName()
 if self.buff[e.unit] then self.buff[e.unit]=math.min(now()+12,self.buff[e.unit]+1.5) end
 if e.unit~=h then return end
 local p=h:GetAbsOrigin()
 if k=="bounty_hunter_shuriken_toss" and enemy(u) then
  self:mark(u)
  if self:has(B,1) then
   local q=u:GetAbsOrigin()
   for _,v in ipairs(FindUnitsInLine(h:GetTeamNumber(),p,q,nil,100,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_ALL,0)) do
    if v~=u and enemy(v) then
     self:record(1) self:mark(v)
     hit(h,v,60+50*a:GetLevel(),a)
    end
   end
  end
 elseif (k=="drow_ranger_wave_of_silence" or k=="drow_ranger_gust") and self:has(D,2) then
  local dir=(a:GetCursorPosition()-p):Normalized()
  self:record(2)
  local side=Vector(-dir.y,dir.x,0)
  for _,v in ipairs(FindUnitsInLine(h:GetTeamNumber(),p,p+dir*950,nil,240,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_ALL,0)) do hit(h,v,75*a:GetLevel(),a) end
  for i=-3,3 do
   local q=GetGroundPosition(p+dir*760+side*i*105,nil)
   if GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
    local ice=CreateUnitByName("npc_winter_ice",q,true,nil,nil,h:GetTeamNumber())
    if ice then ice:AddNewModifier(h,nil,"modifier_kill",{duration=4}) table.insert(self.arena.units,ice) end
   end
  end
 elseif k=="silencer_curse_of_the_silent" or k=="silencer_arcane_curse" then
  local q=a:GetCursorPosition()
  if self:has(S,1) then for _,v in ipairs(near(h,q,425,true)) do self.buff[v]=now()+6 end end
  local w=skill(h,"silencer_last_word")
  if w then
   local targets=near(h,q,425)
   for _,v in ipairs(targets) do if enemy(v) then self:word(v,w,{}) break end end
  end
 elseif k=="silencer_last_word" and enemy(u) then self:word(u,a,{})
 elseif k=="silencer_global_silence" then
  self.global=now()+3+a:GetLevel()
  for _,v in ipairs(self.arena.foes) do if enemy(v) then v:AddNewModifier(h,a,"modifier_winter_mute",{duration=3+a:GetLevel()}) end end
 end
end
function M:OnDeath(e)
 if not IsServer() or not e.unit.winterFoe then return end
 local h=self.h
 if self.kind==S then
  if e.attacker==h and skill(h,"silencer_glaives_of_wisdom") then table.insert(self.temp,now()+35) table.insert(self.temp,now()+35) end
  if self:has(S,4) and now()<(self.global or 0) then self:record(4) self.perm=self.perm+1 end
  h:CalculateStatBonus(true)
 elseif self.kind==B and (self.marks[e.unit] or 0)>now() then self:pay(35) end
end
function M:OnIntervalThink()
 local h,t=self.h,now()
 if self.kind==B then
  if self.pool>0 and live(h) then local n=math.min(self.pool,self.rate*0.2) h:Heal(n,nil) self.pool=self.pool-n end
  if self:has(B,3) and h:IsInvisible() and skill(h,"bounty_hunter_wind_walk") then
   for _,v in ipairs(near(h,h:GetAbsOrigin(),200)) do
    if enemy(v) and not self.pockets[v] then self.pockets[v]=true self:record(3) self:pay(v:GetMaxHealth()>600 and 3 or 1) end
   end
  else self.pockets={} end
 elseif self.kind==S then
  while self.temp[1] and self.temp[1]<=t do table.remove(self.temp,1) h:CalculateStatBonus(true) end
  if self:has(S,2) and #self.temp>0 and live(h) then
   for _,v in ipairs(near(h,h:GetAbsOrigin(),900,true)) do if v~=h then self:record(2) grant(h,v,"modifier_winter_mind",math.floor(#self.temp/2),0.45) end end
  end
  for v,untilTime in pairs(self.buff) do
   if live(v) and t<untilTime then self:record(1) v:Heal(9,nil) else self.buff[v]=nil end
  end
  for u,w in pairs(self.words) do
   if not enemy(u) then self.words[u]=nil
   elseif t>=w.at then
    self.words[u]=nil
    for _,v in ipairs(near(h,u:GetAbsOrigin(),390)) do
     if self:has(S,3) then if enemy(v) and not w.seen[v] then self:record(3) end self:word(v,w.a,w.seen) end
     hit(h,v,45*w.a:GetLevel(),w.a)
    end
   end
  end
 end
end
function M:action()
 local h=self.h
 if not live(h) or h:IsStunned() or h:IsHexed() or h:IsChanneling() then return end
 if self:has(J,2) and skill(h,"juggernaut_blade_dance") then self:record(2) self.stance=self.stance%3+1
 elseif self:has(D,3) then
  local a=skill(h,"drow_ranger_multishot")
  if a then
   self.power=not self.power
   self.extra=0
   if self.power then
    local damage=(h:GetBaseDamageMin()+h:GetBaseDamageMax())/2+h:GetAgility()
    local waves=a:GetSpecialValueFor("wave_count")
    local pct=a:GetSpecialValueFor("arrow_damage_pct")
    self.extra=damage*(waves>0 and waves or 3)*(pct>0 and pct or 40+20*a:GetLevel())/100
   end
   a:SetActivated(not self.power)
  end
 end
end
function M:dash()
 local h=self.h
 if not self:has(J,1) or not live(h) or not h:HasModifier("modifier_juggernaut_blade_fury") or now()<(self.dashAt or 0) or h:IsRooted() or h:IsStunned() then return end
 local p=h:GetAbsOrigin()
 local q=GetGroundPosition(p+h:GetForwardVector()*480,nil)
 if not GridNav:IsTraversable(q) or GridNav:IsBlocked(q) or not GridNav:CanFindPath(p,q) then return end
 self:record(1)
 self.dashAt=now()+1.2
 FindClearSpaceForUnit(h,q,true)
end
function G.attach(h,arena)
 local k=h:GetUnitName():sub(15)
 if not names[k] then return end
 local m=h:AddNewModifier(h,nil,"modifier_winter_gifts",{})
 m.arena=arena
 print("[Winter] gifts "..k)
 return m
end
function G.init(s,team)
 local mods={}
 G.mods=mods
 CustomGameEventManager:RegisterListener("winter_action",function(_,args)
  local id=args.PlayerID
  local m=mods[id]
  if not m or not team[id] or GameRules:IsGamePaused() or now()<(m.next or 0) then return end
  m.next=now()+0.12
  local i=tonumber(args.slot)
  if s.phase=="lobby" and m.on[i] then
   m.on[i]=1-m.on[i]
   if i==3 and m.kind==D and m.power then
    m.power=false m.extra=0 m.h:FindAbilityByName("drow_ranger_multishot"):SetActivated(true)
   end
  elseif i==5 then m:action()
  elseif i==6 then m:dash() end
  G.sync(id,m)
 end)
end
function G.sync(id,m)
 local sig=table.concat(m.on)..":"..m.stance..":"..tostring(m.power)..":"..(#m.temp+m.perm)
 if sig~=m.sig then m.sig=sig m:SendBuffRefreshToClients() end
 local p=PlayerResource:GetPlayer(id)
 if p then CustomGameEventManager:Send_ServerToPlayer(p,"winter_gifts",{hero=m.kind,flags=table.concat(m.on),stance=m.stance,power=m.power and 1 or 0,intel=#m.temp+m.perm}) end
end
return G




