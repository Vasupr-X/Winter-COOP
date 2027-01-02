local X=require("winter.pack_common")
local C=require("winter.third_cfg")
local B={}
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
if LinkLuaModifier then
 local mn=rawget(_G,"LUA_MODIFIER_MOTION_NONE") or 0
 LinkLuaModifier("modifier_wc_poison_dot","winter/modifier_wc_bh_poisons",mn)
 LinkLuaModifier("modifier_wc_poison_slow","winter/modifier_wc_bh_poisons",mn)
 LinkLuaModifier("modifier_wc_poison_vuln","winter/modifier_wc_bh_poisons",mn)
end
-- Particle paths from Coordinator brief (vpk_paths.txt:83803/83809/83812/83832/83837; pending local L3 VPK/CP verification).
local FX_TOSS_BOUNCE="particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss_bounce.vpcf"
local FX_SHURIKEN_IMPACT="particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_impact.vpcf"
local FX_TRACK_CAST="particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_cast.vpcf"
local FX_TRACK_SHIELD="particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_shield.vpcf"
local FX_TRACK_TRAIL="particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_trail.vpcf"
local function popFx(path,pos,owner,bindCp)
 if not path or not ParticleManager or not ParticleManager.CreateParticle then return nil end
 local attach=owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN
 local id=ParticleManager:CreateParticle(path,attach,owner)
 if id then
  local cp=bindCp or 0
  if cp==3 and owner and ParticleManager.SetParticleControlEnt then
   local ptAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
   ParticleManager:SetParticleControlEnt(id,3,owner,ptAttach,"attach_hitloc",pos or owner:GetAbsOrigin(),true)
  elseif pos and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(id,cp,pos)
  end
  if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(id) end
 end
 return id
end
local function destroyFxList(list)
 if not list or not ParticleManager then return end
 for i=1,#list do
  local id=list[i]
  if id then
   if ParticleManager.DestroyParticle then ParticleManager:DestroyParticle(id,false) end
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(id) end
  end
 end
end
local function trackAnchor(m,ent)
 if not m or not ent then return end
 m._bhAnchors=m._bhAnchors or {}
 m._bhAnchors[ent]=true
end
local function releaseAnchor(m,ent)
 if not ent then return end
 if m and m._bhAnchors then m._bhAnchors[ent]=nil end
 X.remove(ent)
end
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
-- UNVERIFIED_L3: bounty_hunter_track_shield.vpcf overhead + track_trail.vpcf PATTACH_POINT_FOLLOW attach_hitloc.
function A:GetEffectName() return FX_TRACK_SHIELD end
function A:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end
function A:DeclareFunctions() return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE} end
function A:GetModifierIncomingDamage_Percentage()
 local ab=self:GetAbility()
 if not ab or (ab.IsNull and ab:IsNull()) or type(ab.GetSpecialValueFor)~="function" then return 0 end
 return ab:GetSpecialValueFor("target_damage_amp") or 0
end
function A:OnCreated()
 if not IsServer() then return end
 local parent=self:GetParent()
 if not parent or parent:IsNull() or not ParticleManager or not ParticleManager.CreateParticle then return end
 local trailAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
 local pos=parent.GetAbsOrigin and parent:GetAbsOrigin() or nil
 local trailFx=ParticleManager:CreateParticle(FX_TRACK_TRAIL,trailAttach,parent)
 if trailFx then
  if ParticleManager.SetParticleControlEnt then
   ParticleManager:SetParticleControlEnt(trailFx,0,parent,trailAttach,"attach_hitloc",pos,true)
  elseif pos and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(trailFx,0,pos)
  end
  if self.AddParticle then
   self:AddParticle(trailFx,false,false,-1,false,false)
  else
   self._wcFx=self._wcFx or {}
   self._wcFx[#self._wcFx+1]=trailFx
  end
 end
end
function A:OnDestroy()
 if not IsServer() then return end
 if self._wcFx then
  destroyFxList(self._wcFx)
  self._wcFx=nil
 end
 local parent=self:GetParent()
 if X.valid(self:GetCaster()) and X.valid(parent) and parent:IsAlive() and parent:GetHealth()>0 then
  local m=self:GetCaster():FindModifierByName("modifier_winter_gifts")
  if m and m.marks then m.marks[parent]=nil end
 end
end
function modifier_wc_slow3:IsDebuff() return true end
function modifier_wc_slow3:GetTexture() return "bounty_hunter_shuriken_toss" end
function modifier_wc_slow3:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_slow3:GetModifierMoveSpeedBonus_Percentage()
 local ab=self:GetAbility()
 if not ab or (ab.IsNull and ab:IsNull()) or type(ab.GetSpecialValueFor)~="function" then return 0 end
 return -(ab:GetSpecialValueFor("slow") or 0)
end
function B.discount(h)
 local m=h:FindModifierByName("modifier_winter_gifts")
 return math.min(C.discountCap,(m and m.clients or 0)*C.discountStep)
end
function B.reset(m)
 if C.resetDiscount then m.clients=0 end
 m.marks={}
 m.bhWheelOpen=false
 m.bhWheelUntil=0
end
function B.getMix(m)
 local src=(m and m.mix and #m.mix>0) and m.mix or {1,2,3}
 return {src[1] or 1,src[2] or 2,src[3] or 3}
end
function B.status(m)
 return "Скидка "..B.discount(m.h).."% • Крит +"..(m.shadow or 0).."%"
end
function B.cleanup(m)
 if not m then return end
 if m._bhAnchors then
  for ent in pairs(m._bhAnchors) do
   m._bhAnchors[ent]=nil
   X.remove(ent)
  end
  m._bhAnchors=nil
 end
 if m._bhFlights then
  for ab,ids in pairs(m._bhFlights) do
   if X.valid(ab) and ab.flights then
    for id in pairs(ids) do
     local s=ab.flights[id]
     if s and s.anchor then
      X.remove(s.anchor)
      s.anchor=nil
     end
     ab.flights[id]=nil
    end
   end
   m._bhFlights[ab]=nil
  end
  m._bhFlights=nil
 end
 if m.h and X.valid(m.h) and m.h.FindAbilityByName then
  local tossAb=m.h:FindAbilityByName("wc_toss")
  if tossAb and tossAb.flights then
   for id,s in pairs(tossAb.flights) do
    if s and s.m==m then
     if s.anchor then X.remove(s.anchor); s.anchor=nil end
     tossAb.flights[id]=nil
    end
   end
  end
 end
 m.marks={}
 m.jinPending=nil
 m.strike=nil
 m.nativeWalkBreak=nil
 m.shadow=0
 m.shadowAt=nil
 m.bhWheelOpen=false
 m.bhWheelUntil=0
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
 local cap=C.cap*(1+sfStat(h,"bounty_hunter_11")/100)
 if r then r:SetStackCount(math.floor(math.min(sum,cap)*10+.5)) end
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
 local rate=math.min(C.perPayment,n*C.regen)*(1+sfStat(h,"bounty_hunter_11")/100)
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
 local coinPath=X.fx.coin
 if coinPath and ParticleManager and ParticleManager.CreateParticle then
  local coinPos=h.GetAbsOrigin and h:GetAbsOrigin() or nil
  local coinFx=ParticleManager:CreateParticle(coinPath,PATTACH_ABSORIGIN_FOLLOW,h)
  if coinFx then
   if ParticleManager.SetParticleControlEnt then
    local ptAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
    ParticleManager:SetParticleControlEnt(coinFx,1,h,ptAttach,"attach_hitloc",coinPos,true)
   elseif coinPos and ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(coinFx,1,coinPos)
   end
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(coinFx) end
  end
 end
end
local function mark(m,u)
 local h=m.h
 local a=h:FindAbilityByName("bounty_hunter_track")
 if not a or a:GetLevel()<1 or h:PassivesDisabled() or u.wcPractice then return end
 local fresh=not m.marks[u] or m.marks[u]<X.now()
 local markDur=C.mark+sfStat(h,"bounty_hunter_10")
 m.marks[u]=X.now()+markDur
 if X.live(u) then
  u:AddNewModifier(h,a,"modifier_wc_mark",{duration=markDur})
  if fresh then
   u:EmitSound("Hero_BountyHunter.Target")
   if ParticleManager and ParticleManager.CreateParticle then
    local castAttach=rawget(_G,"PATTACH_CUSTOMORIGIN") or PATTACH_WORLDORIGIN
    local ptAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
    local castFx=ParticleManager:CreateParticle(FX_TRACK_CAST,castAttach,h)
    if castFx then
     if ParticleManager.SetParticleControlEnt then
      ParticleManager:SetParticleControlEnt(castFx,0,h,ptAttach,"attach_attack1",h:GetAbsOrigin(),true)
      ParticleManager:SetParticleControlEnt(castFx,1,u,ptAttach,"attach_hitloc",u:GetAbsOrigin(),true)
     elseif ParticleManager.SetParticleControl then
      ParticleManager:SetParticleControl(castFx,0,h:GetAbsOrigin())
      ParticleManager:SetParticleControl(castFx,1,u:GetAbsOrigin())
     end
     if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(castFx) end
    end
   end
  end
 end
 X.log("TRACK",h,u,markDur)
end
-- Legacy backward-compat shim; active Jinada poisons use the 3 independent modifiers in winter/modifier_wc_bh_poisons.lua.
modifier_wc_poison=class({})
local toxin=modifier_wc_poison
function toxin:IsDebuff() return true end
function toxin:GetTexture() return "bounty_hunter_jinada" end
function toxin:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE} end
function toxin:GetModifierMoveSpeedBonus_Percentage() return -15*(self:GetStackCount()%10) end
function toxin:GetModifierIncomingDamage_Percentage() return 10*math.floor(self:GetStackCount()/10) end
function B.mix(m,n)
 if not m or m.kind~="bounty_hunter" or not m.on or m.on[2]~=1 or not n or n~=n or n<1 or n>3 or n%1~=0 then return end
 m.mix=m.mix or {1,2,3}
 while #m.mix>=3 do table.remove(m.mix,1) end
 table.insert(m.mix,n)
end
local function applyPoisonMod(u,caster,a,modName,countVal,extraKv)
 local stacks=math.max(0,math.floor(tonumber(countVal) or 0))
 local kv={duration=4.0,stacks=stacks}
 if extraKv then for k,v in pairs(extraKv) do kv[k]=v end end
 local mod=u:AddNewModifier(caster,a,modName,kv)
 if mod and mod.SetStackCount then mod:SetStackCount(stacks) end
 return mod
end
local function jin(m,u,a,fromAttack)
 if not u.wcPractice then pay(m,u,a:GetSpecialValueFor("gold_steal"),"jinada") end
 if fromAttack and X.live(u) then
  local jinBonus=sfStat(m.h,"bounty_hunter_4")
  if jinBonus>0 then X.hurt(m.h,a,u,jinBonus,true) end
 end
 if m.on[2]~=1 or not X.live(u) then return end
 local count={0,0,0}
 for _,i in ipairs(B.getMix(m)) do count[i]=count[i]+1 end
 -- Apply each poison color in the active 3-slot mix with its exact current count (never inflates past the 3-slot cap).
 local effMult=1+sfStat(m.h,"bounty_hunter_6")/100
 if count[1]>0 then
  local avgAtk=(m.h.GetAverageTrueAttackDamage and m.h:GetAverageTrueAttackDamage(u)) or 0
  local dmgPerStack=(tonumber(avgAtk) or 0)*0.20*effMult
  applyPoisonMod(u,m.h,a,"modifier_wc_poison_dot",count[1],{dmg_per_stack=dmgPerStack,eff_mult=effMult})
 end
 if count[2]>0 then
  applyPoisonMod(u,m.h,a,"modifier_wc_poison_slow",count[2],{eff_mult=effMult})
 end
 if count[3]>0 then
  applyPoisonMod(u,m.h,a,"modifier_wc_poison_vuln",count[3],{eff_mult=effMult})
 end
 m:record(2,u)
end
function B.start(m,e)
 if B.walk(m) then m.strike={target=e.target,record=e.record,bonus=m.shadow or 0,at=X.now()} end
 if m.h and m.h.HasModifier and m.h:HasModifier("modifier_bounty_hunter_wind_walk") and m.h.IsInvisible and m.h:IsInvisible() then
  m.nativeWalkBreak={target=e.target,record=e.record,at=X.now()}
 else
  m.nativeWalkBreak=nil
 end
 local a=m.h:FindAbilityByName("bounty_hunter_jinada")
 m.jinPending=nil
 if a and a:GetLevel()>0 and a:IsCooldownReady() and not m.h:PassivesDisabled() and e.target and (e.target.winterFoe or e.target.wcPractice) then
  m.jinPending={target=e.target,record=e.record,a=a,enabled=a:GetAutoCastState() or m.h:GetCurrentActiveAbility()==a,expires=X.now()+2}
 end
end
function B.landed(m,e)
 local hadGiftStrike=m.strike and e.target==m.strike.target
 local hadNativeWalk=m.nativeWalkBreak and e.target==m.nativeWalkBreak.target
 if hadGiftStrike or hadNativeWalk then
  local u=e.target
  if hadGiftStrike then m.strike=nil m.shadow=0 end
  if hadNativeWalk then m.nativeWalkBreak=nil end
  local stunBonus=sfStat(m.h,"bounty_hunter_7")
  if stunBonus>0 and X.live(u) and not (X.isBoss and X.isBoss(u)) then
   -- UNVERIFIED_L3: confirm patch 7052 Shadow Walk applies modifier_stunned with ability bounty_hunter_wind_walk.
   X.timer(m.h,0.01,function()
    if not X.live(u) or (X.isBoss and X.isBoss(u)) or not u.FindModifierByName then return end
    local st=u:FindModifierByName("modifier_stunned")
    if st and st.GetRemainingTime and st.SetDuration and (not st.GetCaster or st:GetCaster()==m.h) then
     local ab=st.GetAbility and st:GetAbility() or nil
     if ab and ab.GetAbilityName and ab:GetAbilityName()=="bounty_hunter_wind_walk" then
      local rem=st:GetRemainingTime() or 0
      if rem>0 then st:SetDuration(math.max(0.1,rem+stunBonus),true) end
     end
    end
   end)
  end
  if hadGiftStrike then
   X.timer(m.h,.03,function()
    if not X.live(u) and X.live(m.h) then
     local a=m.h:FindAbilityByName("bounty_hunter_wind_walk")
     if a and (not a.IsNull or not a:IsNull()) then
      m.h:AddNewModifier(m.h,a,"modifier_bounty_hunter_wind_walk",{duration=a:GetSpecialValueFor("duration")})
     end
    end
   end)
  end
 end
 local j=m.jinPending
 if not j or j.target~=e.target or (j.record and e.record and e.record~=j.record) then return end
 m.jinPending=nil
 if not j.a or (j.a.IsNull and j.a:IsNull()) or (m.h.PassivesDisabled and m.h:PassivesDisabled()) then return end
 if j.a:IsCooldownReady() and not j.enabled then return end
 mark(m,e.target)
 jin(m,e.target,j.a,true)
 adjustNativeCooldown(m.h,j.a,"bounty_hunter_5")
 if not X.live(e.target) then B.kill(m,e.target) end
end
function B.walk(m)
 return m.on[3]==1 and m.h:HasModifier("modifier_bounty_hunter_wind_walk") and m.h:IsInvisible()
end
function B.tick(m)
 local h=m.h
 if m.bhWheelOpen and (not X.live(h) or not m.on or m.on[2]~=1 or X.now()>(m.bhWheelUntil or 0)) then
  m.bhWheelOpen=false
  m.bhWheelUntil=0
 end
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
 if m.nativeWalkBreak and X.now()-m.nativeWalkBreak.at>2 then m.nativeWalkBreak=nil end
 if not B.walk(m) then m.shadow=0 m.shadowAt=nil return end
 for _,u in ipairs(X.all(h,h:GetAbsOrigin(),C.pocketRange)) do if u.winterFoe then
  m.shadowAt=m.shadowAt or X.now()+1
  if X.now()>=m.shadowAt then m.shadow=(m.shadow or 0)+C.shadow*(1+sfStat(h,"bounty_hunter_9")/100) m.shadowAt=X.now()+1 end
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
local TOSS_KV_RANGE={375,425,475,525}
local TOSS_KV_CD={5}
local TOSS_KV_MANA={75,85,95,105}
local function tossKvAt(tbl,lvl)
 local idx=math.floor(tonumber(lvl) or 0)+1
 if idx<1 then idx=1 elseif idx>#tbl then idx=#tbl end
 return tbl[idx]
end
local function tossLevelArg(ab,i)
 if type(i)=="number" and i>=0 then return i end
 return math.max(0,(tonumber(ab and ab.GetLevel and ab:GetLevel()) or 1)-1)
end
local function native(a)
 local c=a and a.GetCaster and a:GetCaster()
 if not c or (c.IsNull and c:IsNull()) or not c.FindAbilityByName then return nil end
 return c:FindAbilityByName("bounty_hunter_shuriken_toss")
end
function wc_toss:GetCastRange(p,u)
 local c=self and self.GetCaster and self:GetCaster() or nil
 local orig=(not IsServer or IsServer()) and native(self) or nil
 local base
 if orig and type(orig.GetCastRange)=="function" then
  base=orig:GetCastRange(p,u)
 elseif self and self.BaseClass and type(self.BaseClass.GetCastRange)=="function" then
  base=self.BaseClass.GetCastRange(self,p,u)
 end
 if type(base)~="number" or base<=0 then base=tossKvAt(TOSS_KV_RANGE,tossLevelArg(self,nil)) end
 return base+sfStat(c,"bounty_hunter_2")
end
function wc_toss:GetCooldown(i)
 local c=self and self.GetCaster and self:GetCaster() or nil
 local orig=(not IsServer or IsServer()) and native(self) or nil
 local base
 if orig and type(orig.GetCooldown)=="function" then
  base=orig:GetCooldown(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,i)
 end
 if type(base)~="number" then base=tossKvAt(TOSS_KV_CD,tossLevelArg(self,i)) end
 if base<=0 then return 0 end
 return math.max(0.1,base+sfStat(c,"bounty_hunter_3"))
end
function wc_toss:GetManaCost(i)
 local orig=(not IsServer or IsServer()) and native(self) or nil
 local mc
 if orig and type(orig.GetManaCost)=="function" then
  mc=orig:GetManaCost(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetManaCost)=="function" then
  mc=self.BaseClass.GetManaCost(self,i)
 end
 if type(mc)=="number" then return mc end
 return tossKvAt(TOSS_KV_MANA,tossLevelArg(self,i))
end
local function impact(a,s,u,path)
 if not X.live(u) or u:IsMagicImmune() or (u.IsInvulnerable and u:IsInvulnerable()) or (u.IsOutOfGame and u:IsOutOfGame()) or s.hits[u] then return end
 s.hits[u]=true
 local m,o=s.m,native(a)
 if not o or (o.IsNull and o:IsNull()) then return end
 local h=m.h
 if not path or C.pathMarks then mark(m,u) end
 if path then m:record(1,u) end
 local j=h:FindAbilityByName("bounty_hunter_jinada")
 local damage=o:GetSpecialValueFor("bonus_damage")+sfStat(h,"bounty_hunter_1")
 if h:HasScepter() and j and j:GetLevel()>0 then
  jin(m,u,j)
  damage=damage+j:GetSpecialValueFor("bonus_damage")+sfStat(h,"bounty_hunter_4")
  X.pop("cut",nil,nil,u)
 else
  popFx(FX_SHURIKEN_IMPACT,u:GetAbsOrigin(),u,3)
 end
 u:EmitSound("Hero_BountyHunter.Shuriken.Impact")
 u:AddNewModifier(h,o,"modifier_wc_slow3",{duration=o:GetSpecialValueFor("slow_duration")})
 X.log("TOSS_HIT",h,u,s.id,path,damage)
 X.hurt(h,a,u,damage)
end
local function clearFlightRecord(a,m,id,s)
 if s and s.anchor then
  releaseAnchor(m,s.anchor)
  s.anchor=nil
 end
 if X.valid(a) and a.flights then a.flights[id]=nil end
 if m and m._bhFlights and m._bhFlights[a] then
  m._bhFlights[a][id]=nil
  if not next(m._bhFlights[a]) then m._bhFlights[a]=nil end
 end
end
local function fly(a,m,from,target,visited,isBounce,originPos)
 local h=m.h
 a.serial=(a.serial or 0)+1
 local id=a.serial
 visited[target]=true
 a.flights=a.flights or {}
 local startPos=originPos or (X.valid(from) and from:GetAbsOrigin()) or h:GetAbsOrigin()
 local srcEnt
 local srcAttach=DOTA_PROJECTILE_ATTACHMENT_NONE
 local useSourceLoc=false
 local anchor
 if X.live(from) then
  srcEnt=from
  srcAttach=from==h and DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 or DOTA_PROJECTILE_ATTACHMENT_HITLOCATION
 elseif CreateModifierThinker or CreateUnitByName then
  local anchorPos=startPos+Vector(0,0,80)
  local aEnt
  -- UNVERIFIED_L3: CreateModifierThinker with built-in "modifier_kill" gives an engine-timed 8s safety net; falls back to CreateUnitByName if unavailable or rejected.
  if CreateModifierThinker then
   local okT,tEnt=pcall(CreateModifierThinker,h,a,"modifier_kill",{duration=8.0},anchorPos,h:GetTeamNumber(),false)
   if okT and X.valid(tEnt) then aEnt=tEnt end
  end
  if not aEnt and CreateUnitByName then
   local uEnt=CreateUnitByName("npc_dota_thinker",anchorPos,false,h,h,h:GetTeamNumber())
   if X.valid(uEnt) then aEnt=uEnt end
  end
  if X.valid(aEnt) then
   anchor=aEnt
   trackAnchor(m,aEnt)
   if aEnt.SetAbsOrigin then aEnt:SetAbsOrigin(anchorPos) end
   srcEnt=aEnt
   srcAttach=DOTA_PROJECTILE_ATTACHMENT_NONE
  else
   useSourceLoc=true
  end
 else
  useSourceLoc=true
 end
 local s={m=m,id=id,target=target,prev=startPos,hits={},visited=visited,epoch=X.epoch,anchor=anchor,isBounce=isBounce==true}
 a.flights[id]=s
 m._bhFlights=m._bhFlights or {}
 m._bhFlights[a]=m._bhFlights[a] or {}
 m._bhFlights[a][id]=true
 local nat=native(a)
 local opts={Ability=a,Target=target,EffectName=isBounce and FX_TOSS_BOUNCE or X.fx.toss,
  iMoveSpeed=(nat and nat.GetSpecialValueFor and nat:GetSpecialValueFor("speed")) or 1000,bDodgeable=true,bIsAttack=false,bVisibleToEnemies=true,
  ExtraData={flight=id}}
 if srcEnt then
  opts.Source=srcEnt
  opts.iSourceAttachment=srcAttach
 end
 -- Omit vSourceLoc when launching from a live entity so Source + iSourceAttachment never force Z=0 feet origin.
 if useSourceLoc then opts.vSourceLoc=startPos+Vector(0,0,80) end
 local handle=require("winter.io_r7").track(opts)
 if not handle then
  clearFlightRecord(a,m,id,s)
  return nil
 end
 X.log("TOSS",h,target,id,handle,startPos,isBounce==true)
 X.timer(h,8,function() end,function()
  if X.valid(a) and a.flights and a.flights[id]==s then
   clearFlightRecord(a,m,id,s)
  elseif s.anchor then
   releaseAnchor(m,s.anchor)
   s.anchor=nil
  end
 end)
 return handle
end
function wc_toss:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or not X.live(u) then return end
 h:EmitSound("Hero_BountyHunter.Shuriken")
 fly(self,m,h,u,{},false,nil)
end
function wc_toss:OnProjectileThink_ExtraData(p,k)
 local s=self.flights and self.flights[tonumber(k.flight)]
 if not s or s.epoch~=X.epoch or not X.valid(s.m) or s.m.h.wcGone then return end
 local exit
 p,exit=require("winter.io_r7").thinkTracking(p,k)
 if not p then return end
 if not s.prev then s.prev=exit or p return end
 local h=s.m.h
 local nat=native(self)
 local width=(nat and nat.GetSpecialValueFor and nat:GetSpecialValueFor("passthrough_width")) or 150
 for _,u in ipairs(FindUnitsInLine(h:GetTeamNumber(),s.prev,p,nil,width,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
  if u.winterFoe and u~=s.target then impact(self,s,u,true) end
 end
 s.prev=exit or p
end
function wc_toss:OnProjectileHit_ExtraData(u,p,k)
 if not require("winter.io_r7").endTracking(k) then return true end
 local id=tonumber(k.flight)
 local s=self.flights and self.flights[id]
 if not s then return true end
 local m=s.m
 clearFlightRecord(self,m,id,s)
 if not X.live(u) or s.epoch~=X.epoch or not X.valid(m) or m.h.wcGone or u:TriggerSpellAbsorb(self) then return true end
 local hitPos=p or u:GetAbsOrigin()
 local wasTracked=(m.marks[u] or -1)>X.now()
 impact(self,s,u,false)
 if not X.live(m.h) or s.epoch~=X.epoch or not X.valid(m) or m.h.wcGone then return true end
 local nextTargets={}
 local nat=native(self)
 local bounceAoe=(nat and nat.GetSpecialValueFor and nat:GetSpecialValueFor("bounce_aoe")) or 1200
 for _,v in ipairs(X.all(m.h,hitPos,bounceAoe)) do
  if not s.visited[v] and v.winterFoe and (m.marks[v] or -1)>X.now() and not v:IsMagicImmune() then table.insert(nextTargets,v) end
 end
 -- Only the direct hit may fork. Each sibling can independently
 -- revisit the other sibling's target, never its own previous hits.
 if #nextTargets>=2 and not s.isBounce and m.on[1]==1 and wasTracked then
  for i=1,2 do
   local copy={}
   for v in pairs(s.visited) do copy[v]=true end
   fly(self,m,u,nextTargets[i],copy,true,hitPos)
  end
 elseif #nextTargets>0 then
  fly(self,m,u,nextTargets[1],s.visited,true,hitPos)
 end
 return true
end
return B
