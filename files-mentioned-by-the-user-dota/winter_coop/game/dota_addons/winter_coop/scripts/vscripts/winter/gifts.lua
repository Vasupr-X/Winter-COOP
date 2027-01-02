local G={}
local Mode=require("winter.mode_cfg")
local R=require("winter.roster")
local Z=require("winter.third")
G.discount=Z.B.discount
local Y=require("winter.second")
local Pack=require("winter.pack")
local T=require("winter.trace")
local BossImmunity=require("winter.boss_immunity")
if LinkLuaModifier then
 for _,name in ipairs({"modifier_wc_warcry_bonus","modifier_wc_gods_strength_bonus","modifier_wc_lycan_wolf_bonus","modifier_wc_frost_arrow_slow_bonus"}) do
  LinkLuaModifier(name,"winter/modifier_wc_sf_bonuses",LUA_MODIFIER_MOTION_NONE or 0)
 end
end
local B,J,D,S="bounty_hunter","juggernaut","drow_ranger","silencer"
local names={bane=true,earth_spirit=true,faceless_void=true,chen=true,wisp=true,puck=true,batrider=true,templar_assassin=true,lycan=true,lich=true,sven=true,primal_beast=true,techies=true,rubick=true,brewmaster=true,pudge=true,[B]=true,[J]=true,[D]=true,[S]=true}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function heroHasActiveSlotItem(h,itemName)
 if not h or (h.IsNull and h:IsNull()) or type(h.GetItemInSlot)~="function" then return false end
 -- Active inventory slots 0..5 only; backpack (6..8) and stash (9..14) grant no active Scepter effect.
 for slot=0,5 do
  local it=h:GetItemInSlot(slot)
  if it and (not it.IsNull or not it:IsNull()) then
   local nm=(it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
   if nm==itemName then return true end
  end
 end
 return false
end
local function heroHasActiveScepter(h)
 if not h or (h.IsNull and h:IsNull()) then return false end
 if h.HasScepter and h:HasScepter() then return true end
 if h.HasModifier and (h:HasModifier("modifier_item_ultimate_scepter_consumed") or h:HasModifier("modifier_item_ultimate_scepter")) then return true end
 return heroHasActiveSlotItem(h,"item_ultimate_scepter")
end
local function heroHasActiveShard(h)
 if not h or (h.IsNull and h:IsNull()) then return false end
 if h.HasShard and h:HasShard() then return true end
 if h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") then return true end
 return false
end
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
local function adjustNativeCooldown(h,ab,key)
 local delta=sfStat(h,key)
 if delta==0 or not R.X.valid(ab) or not ab.GetCooldownTimeRemaining then return end
 R.X.timer(h,0.01,function()
  if not R.X.valid(ab) or not ab.EndCooldown or not ab.StartCooldown then return end
  local rem=ab:GetCooldownTimeRemaining() or 0
  if rem>0 then
   ab:EndCooldown()
   ab:StartCooldown(math.max(0.1,rem+delta))
  end
 end)
end
local function safeInt(u)
 if not u or (u.IsNull and u:IsNull()) or not u.GetIntellect then return 0 end
 local ok,val=pcall(u.GetIntellect,u,false)
 return (ok and type(val)=="number") and val or 0
end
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
 return {MODIFIER_EVENT_ON_SPENT_MANA,MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT,MODIFIER_EVENT_ON_ATTACK,MODIFIER_EVENT_ON_ATTACK_FAIL,MODIFIER_PROPERTY_PROJECTILE_NAME,MODIFIER_PROPERTY_MIN_HEALTH,MODIFIER_EVENT_ON_TAKEDAMAGE,MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,MODIFIER_EVENT_ON_ATTACK_LANDED,MODIFIER_EVENT_ON_ATTACK_START,MODIFIER_EVENT_ON_ABILITY_EXECUTED,MODIFIER_EVENT_ON_DEATH,
 MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
 MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE}
end
local FAST_TICK_HEROES={
 [J]=true,[B]=true,[D]=true,[S]=true,
 sven=true,primal_beast=true,pudge=true,lycan=true,lich=true,wisp=true,
}
G.FAST_TICK_HEROES=FAST_TICK_HEROES
function G.isFastTickHero(kind)
 return FAST_TICK_HEROES[kind]==true
end
function M:OnCreated()
 self.h=self:GetParent()
 self.kind=self.h:GetUnitName():sub(15)
 self.limit=Y.limit[self.kind] or 4
 self.on=Mode.defaultFlags(self.limit)
 for i=self.limit+1,4 do self.on[i]=0 end
 self.stance=1 self.power=false self.temp={} self.perm=0 self.chain=0 self.buff={} self.marks={} self.pockets={} self.frost={} self.words={}
 if not IsServer() then return end
 self:SetHasCustomTransmitterData(true)
 self._thinkInterval=G.isFastTickHero(self.kind) and .03 or .2
 self._lastThinkAt=nil
 self:StartIntervalThink(self._thinkInterval)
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
function M:GetModifierConstantHealthRegen() if self.kind=="pudge" and self.belly then return #self.belly*(Y.cfg.pudge.regen+sfStat(self.h,"pudge_15")) end end
function M:CheckState()
 local h=self.h or (self.GetParent and self:GetParent())
 if self.kind==B and self.on and self.on[3]==1 and h and (not h.IsNull or not h:IsNull()) and h.HasModifier and h:HasModifier("modifier_bounty_hunter_wind_walk") then return {[MODIFIER_STATE_NO_UNIT_COLLISION]=true} end
 return {}
end
function M:GetModifierBonusStats_Intellect() if self.kind==S then return self.perm+#self.temp end end
function M:GetModifierTotalDamageOutgoing_Percentage(e)
 if not IsServer() then return end
 local isDrowPractice=self:has(D,4) and live(e.target) and e.target.wcPractice
 if not enemy(e.target) and not isDrowPractice then return end
 if self.kind==B and self.strike and self.strike.target==e.target and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then return self.strike.bonus end
 if self:has(D,4) and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK and skill(self.h,"drow_ranger_marksmanship") then
  if e.inflictor or (self.h.PassivesDisabled and self.h:PassivesDisabled())
   or self.h.wcDrowSlideSession
   or (self.h.IsChanneling and self.h:IsChanneling())
   or (self.h.HasModifier and self.h:HasModifier("modifier_drow_ranger_multishot")) then
   return 0
  end
  if (e.target.IsAttackImmune and e.target:IsAttackImmune()) or (e.target.IsInvulnerable and e.target:IsInvulnerable()) then return 0 end
  local shot=self.shots and self.shots[e.record]
  if shot then
   if shot.fromMultishot then return 0 end
   return Y.drow.procMark(self,e.target,shot,e.original_damage or e.damage)
  end
  -- Real Source 2 attack events supply e.record; missing e.record fallback preserves legacy check_gifts.lua:35.
  if e.record~=nil then return 0 end
  return Y.drow.bonus(self,e.target)
 end
 if self:has("brewmaster",3) and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then
  if not self.double and live(self.mistake) then return -100 end
  local pct=self.double and 75 or ({50,100,150,200,110,120,75})[self.roll or 2]
  return pct*(1+sfStat(self.h,"brewmaster_11")/100)-100
 end
 if self.kind==J and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then
  return Z.J.bonus(self,e.target)
 end
end
function M:GetMinHealth()
 if IsServer() and self.kind=="lycan" and Y.lycan.wolf(self) then return 1 end
end
function M:OnTakeDamage(e)
 if IsServer() then R.call(self,"hurt",e) end
 if IsServer() and e.unit==self.h and self:has("lycan",2) then Y.lycan.save(self) end
 if IsServer() and e.unit==self.h then self.focusAt=now() end
 if IsServer() and self.kind=="lich" and self.on and self.on[4]==1 and (e.unit==self.h or e.attacker==self.h) then
  local pid=self.h and self.h.GetPlayerOwnerID and self.h:GetPlayerOwnerID()
  if pid~=nil and pid>=0 then pcall(function() require("winter.ui_sync").syncPlayerHud(pid) end) end
 end
end
local Commons=require("winter.common_gifts")
function M:OnSpentMana(e)
 if not IsServer() or e.unit~=self.h or not e.ability or e.ability:IsItem() or (e.cost or 0)<=0 or bit.band(e.ability:GetBehaviorInt(),DOTA_ABILITY_BEHAVIOR_TOGGLE)~=0 then return end
 if self.kind=="lich" and self.on and self.on[4]==1 then return end
 if Commons.spent(self.h:GetPlayerOwnerID(),e.cost or 0,now()) then self.h:GiveMana(e.cost) end
end
function M:GetModifierSpellAmplify_Percentage()
 if not IsServer() then return 0 end
 local h=self.h or (self.GetParent and self:GetParent())
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local st=Commons.playerState[h:GetPlayerOwnerID()]
 local bonus=st and st.amp or 0
 if self:has("rubick",3) and skill(h,"rubick_arcane_supremacy") then bonus=bonus+math.min(R.C.focus,math.floor(now()-(self.focusAt or now()))) end
 return bonus
end
function M:GetModifierBonusStats_Strength() return self:GetStackCount() end
function M:record(i,target)
 if self.arena then T.event("GIFT",self.h,target,i,table.concat(self.on)) end
 self.seen=self.seen or {}
 if not self.arena or self.seen[i] then return end
 self.seen[i]=true
 print("[Winter] effect "..self.kind.." "..i)
end
function M:GetModifierProjectileName()
 if self:has("techies",1) then return require("winter.pack_common").fx.empty end
end
function M:OnAttack(e)
 if IsServer() and self.kind=="sven" and e.target==self.h then R.call(self,"attack",e) end
 if not IsServer() or e.attacker~=self.h then return end
 R.call(self,"attack",e)
 if self:has("brewmaster",2) and not self.double and self.brewAt then self.brewAt=self.brewAt-2 end
 if self.kind==B and self.jinPending and self.jinPending.target==e.target then
  self.jinPending.record=e.record
  self.jinPending.released=true
 end
 if self.kind==D then Y.drow.launch(self,e) else Pack.attack(self,e) end
end
function M:OnAttackFail(e)
 if IsServer() and e.attacker==self.h and self.kind==B then self.jinPending=nil end
 if IsServer() and e.attacker==self.h and self.kind==D then
  if e.record~=nil and self.shots and self.shots[e.record] then
   self.shots[e.record]=nil
  else
   self.pendingArrow=nil
  end
 end
 if IsServer() and e.attacker==self.h and self.bombs and self.bombs[e.record] then self.bombs[e.record].failed=true end
end
function M:GetModifierAttackPointConstant()
end
function M:OnAttackStart(e)
 if not IsServer() or e.attacker~=self.h then return end
 local h=self.h
 R.call(self,"start",e)
 if self:has("techies",1) then require("winter.pack_tech").prime(self) end
 if self.kind==B then Z.B.start(self,e) end
 if self.kind==D then
  local a=skill(h,"drow_ranger_frost_arrows")
  local isIce=(a and (a:GetAutoCastState() or h:GetCurrentActiveAbility()==a) and a:IsFullyCastable()) and true or false
  -- Single latest-windup record: repeated OnAttackStart overwrites cancelled stutter-step windups cleanly.
  self.pendingArrow={ice=isIce,at=now()}
 end
end
function M:OnAttackLanded(e)
 if not IsServer() then return end
 local h,u=self.h,e.target
 R.call(self,"land",e)
 if self.kind==J then Z.J.landed(self,e) end
 if e.attacker~=h or not u or u:IsNull() then return end
 if self.kind=="techies" or u.winterFoe or u.wcDummy then Pack.landed(self,e) end
 if self.kind==B and (u.winterFoe or u.wcPractice) then Z.B.landed(self,e) end
 if not u.winterFoe and not (self.kind==D and u.wcPractice) then return end
 if self.kind==D then
  local shot=self.shots and self.shots[e.record]
  local isDirect=shot and not e.inflictor and not shot.fromMultishot
   if isDirect and self:has(D,4) and skill(h,"drow_ranger_marksmanship")
    and not (h.PassivesDisabled and h:PassivesDisabled())
    and not h.wcDrowSlideSession
    and not (h.IsChanneling and h:IsChanneling())
    and not (h.HasModifier and h:HasModifier("modifier_drow_ranger_multishot"))
    and not (u.IsAttackImmune and u:IsAttackImmune())
    and not (u.IsInvulnerable and u:IsInvulnerable()) then
    Y.drow.procMark(self,u,shot,e.original_damage or e.damage)
   end
   if shot and shot.ice and not shot.landed then
    shot.landed=true
    local frostAb=h:FindAbilityByName("drow_ranger_frost_arrows")
    local frostBonus=sfStat(h,"drow_ranger_1")
    if frostBonus>0 and not (u.IsMagicImmune and u:IsMagicImmune()) then
     if frostAb and frostAb:GetLevel()>0 and (enemy(u) or u.wcPractice) then
      ApplyDamage({victim=u,attacker=h,damage=frostBonus,ability=frostAb,damage_type=DAMAGE_TYPE_PHYSICAL})
     end
    end
    local frostDur=(frostAb and frostAb.GetDuration and frostAb:GetDuration()) or 0
    if frostDur<=0 then frostDur=1.5 end
    Y.drow.applyFrostSlowBonus(h,frostAb,u,frostDur)
    Y.drow.stack(self,u)
   end
 elseif self.kind=="lycan" then Y.lycan.onAttackLanded(self,u) end
end
-- R7 §17.3.11: Pure-Lua diminishing multiplier for Silencer Last Word chain (100/50/25...% capped at 200% total).
function G.lastWordChainScale(hitIndex)
 local k=math.max(1,math.floor(tonumber(hitIndex) or 1))
 if k>5 then return 0 end
 return 0.5^(k-1)
end

function M:word(u,a,seen,chainId,hitCounts)
 if not enemy(u) or seen[u] then return end
 seen[u]=true
 local curse=u:FindModifierByName("modifier_silencer_curse_of_the_silent")
 if curse then curse:SetDuration(curse:GetRemainingTime()+2,true) end
 if self.words[u] then R.X.cut(self.words[u].fx) end
 self.words[u]={at=now()+2,seen=seen,a=a,chainId=chainId or DoUniqueString("lw_chain"),hitCounts=hitCounts or {},fx=R.X.particle("wordfx",nil,nil,u)}
 if not BossImmunity.isBoss(u) then u:AddNewModifier(self.h,a,"modifier_silence",{duration=2}) end
end
function M:OnAbilityExecuted(e)
 if not IsServer() or not e.ability then return end
 if e.ability:IsItem() then
  if self.kind=="lich" and e.unit==self.h then
   R.call(self,"cast",e)
   if self.on and self.on[4]==1 then
    local pid=self.h and self.h.GetPlayerOwnerID and self.h:GetPlayerOwnerID()
    if pid~=nil and pid>=0 then pcall(function() require("winter.ui_sync").syncPlayerHud(pid) end) end
   end
  end
  return
 end
 local h,a,u=self.h,e.ability,e.target
 local k=a:GetAbilityName()
 R.call(self,"cast",e)
 if self.buff[e.unit] then self.buff[e.unit]=math.min(now()+12,self.buff[e.unit]+1.5) end
 if e.unit~=h then return end
 if (k=="pudge_dismember" or k=="lich_frost_shield") and not u then u=a:GetCursorTarget() end
 if k=="sven_warcry" and self.kind=="sven" then
  local castAt=now()
  local baseCryDur=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("duration"))) or 0
  local cryDurBonus=sfStat(h,"sven_12")
  local cryArmorBonus=sfStat(h,"sven_10")
  local cryMsBonus=sfStat(h,"sven_11")
  self.crySeen=false self.cryEnd=castAt+baseCryDur+cryDurBonus
  self.swingAt=castAt
  T.event("WARCRY_START",h,nil,self.cryEnd)
  if cryDurBonus>0 or cryArmorBonus>0 or cryMsBonus>0 then
   local cryRadius=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("radius"))) or 0
   if cryRadius<=0 then cryRadius=700 end
   local srcAb=a
   -- UNVERIFIED_L3: fallback if SetModifierGainedFilter did not fire for modifier_sven_warcry on Sven/allies.
   R.X.timer(h,0.03,function()
    if not live(h) then return end
    local allies={}
    local seenSelf=false
    for _,v in ipairs(near(h,h:GetAbsOrigin(),cryRadius,true)) do
     allies[#allies+1]=v
     if v==h then seenSelf=true end
    end
    if not seenSelf then allies[#allies+1]=h end
    for _,v in ipairs(allies) do
     if live(v) and v.FindModifierByName then
      local wc=v:FindModifierByName("modifier_sven_warcry")
      if wc and (not wc.GetCaster or wc:GetCaster()==h) then
       local rem=(wc.GetRemainingTime and wc:GetRemainingTime()) or 0
       if cryDurBonus>0 and rem>0 and (v._wcWarcryDurAt==nil or v._wcWarcryDurAt<castAt) and wc.SetDuration then
        rem=math.max(0.1,rem+cryDurBonus)
        wc:SetDuration(rem,true)
        v._wcWarcryDurAt=now()
       end
       if (cryArmorBonus>0 or cryMsBonus>0) and (v._wcWarcryBonusAt==nil or v._wcWarcryBonusAt<castAt) and v.AddNewModifier then
        local bonusDur=(rem>0) and rem or math.max(0.1,baseCryDur+cryDurBonus)
        v:AddNewModifier(h,R.X.valid(srcAb) and srcAb or nil,"modifier_wc_warcry_bonus",{duration=bonusDur,armor=cryArmorBonus,ms_pct=cryMsBonus})
        v._wcWarcryBonusAt=now()
       end
      end
     end
    end
   end)
  end
 end
 if self:has("pudge",3) and k=="pudge_dismember" then Y.pudge.eat(self,u,a) end
 if k=="pudge_dismember" then adjustNativeCooldown(h,a,"pudge_14")
 elseif k=="pudge_meat_hook" then adjustNativeCooldown(h,a,"pudge_3")
 elseif k=="pudge_meat_shield" or k=="pudge_flesh_heap" then adjustNativeCooldown(h,a,"pudge_10")
 elseif k=="puck_illusory_orb" then adjustNativeCooldown(h,a,"puck_3")
 elseif k=="puck_phase_shift" then adjustNativeCooldown(h,a,"puck_9")
 elseif k=="puck_dream_coil" then adjustNativeCooldown(h,a,"puck_14")
 elseif k=="faceless_void_chronosphere" then adjustNativeCooldown(h,a,"faceless_void_13")
 elseif k=="wisp_spirits" then adjustNativeCooldown(h,a,"wisp_6")
 elseif k=="sven_storm_bolt" then adjustNativeCooldown(h,a,"sven_3")
 elseif k=="sven_gods_strength" then
  adjustNativeCooldown(h,a,"sven_15")
  local gsCastAt=now()
  local gsDurBonus=sfStat(h,"sven_14")
  local gsDmgBonus=sfStat(h,"sven_13")
  if gsDurBonus>0 or gsDmgBonus>0 then
   local baseGsDur=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("duration"))) or 0
   local srcAb=a
   -- UNVERIFIED_L3: fallback if SetModifierGainedFilter did not fire for modifier_sven_gods_strength.
   R.X.timer(h,0.03,function()
    if not live(h) or not h.FindModifierByName then return end
    local gs=h:FindModifierByName("modifier_sven_gods_strength")
    if not gs then return end
    local rem=(gs.GetRemainingTime and gs:GetRemainingTime()) or 0
    if gsDurBonus>0 and rem>0 and (h._wcGsDurAt==nil or h._wcGsDurAt<gsCastAt) and gs.SetDuration then
     rem=math.max(0.1,rem+gsDurBonus)
     gs:SetDuration(rem,true)
     h._wcGsDurAt=now()
    end
    if gsDmgBonus>0 and (h._wcGsBonusAt==nil or h._wcGsBonusAt<gsCastAt) and h.AddNewModifier then
     local bonusDur=(rem>0) and rem or math.max(0.1,baseGsDur+gsDurBonus)
     h:AddNewModifier(h,R.X.valid(srcAb) and srcAb or nil,"modifier_wc_gods_strength_bonus",{duration=bonusDur,dmg_pct=gsDmgBonus})
     h._wcGsBonusAt=now()
    end
   end)
  end
 elseif k=="primal_beast_onslaught" and not self:has("primal_beast",1) then adjustNativeCooldown(h,a,"primal_beast_3")
 elseif k=="primal_beast_trample" then adjustNativeCooldown(h,a,"primal_beast_8")
 elseif k=="primal_beast_pulverize" and not self:has("primal_beast",4) then adjustNativeCooldown(h,a,"primal_beast_16")
 elseif k=="techies_sticky_bomb" then adjustNativeCooldown(h,a,"techies_3")
 elseif k=="techies_reactive_tazer" then adjustNativeCooldown(h,a,"techies_6")
 elseif k=="lycan_summon_wolves" then adjustNativeCooldown(h,a,"lycan_3")
 elseif k=="lycan_shapeshift" then adjustNativeCooldown(h,a,"lycan_11")
 elseif k=="juggernaut_blade_fury" then adjustNativeCooldown(h,a,"juggernaut_2")
 elseif k=="juggernaut_omni_slash" then adjustNativeCooldown(h,a,"juggernaut_13")
 elseif k=="lich_frost_nova" then adjustNativeCooldown(h,a,"lich_3")
 elseif k=="lich_sinister_gaze" then adjustNativeCooldown(h,a,"lich_10")
 elseif k=="lich_chain_frost" then adjustNativeCooldown(h,a,"lich_14")
 elseif k=="lich_frost_shield" then
  adjustNativeCooldown(h,a,"lich_7")
  local shieldBonus=sfStat(h,"lich_6")
  if self:has("lich",2) and live(u) and u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber()==h:GetTeamNumber() then
   local baseDur=(a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("duration"))) or 0
   if baseDur<=0 then baseDur=5 end
   local dur=math.max(0.1,baseDur+shieldBonus)
   u:AddNewModifier(h,a,"modifier_wc_rescue",{duration=dur,heal_pct=25+sfStat(h,"lich_8")})
  end
  if shieldBonus~=0 and live(u) then
   -- UNVERIFIED_L3: confirm modifier_lich_frost_shield is already attached within 0.03s of OnAbilityExecuted.
   R.X.timer(h,0.03,function()
    if not live(u) or not u.FindModifierByName then return end
    local fs=u:FindModifierByName("modifier_lich_frost_shield")
    if fs and fs.GetRemainingTime and fs.SetDuration and (not fs.GetCaster or fs:GetCaster()==h) then
     local rem=fs:GetRemainingTime() or 0
     if rem>0 then fs:SetDuration(math.max(0.1,rem+shieldBonus),true) end
    end
   end)
  end
 end
 local p=h:GetAbsOrigin()
 if k=="bounty_hunter_wind_walk" then self.pockets={} adjustNativeCooldown(h,a,"bounty_hunter_8")
 elseif k=="lycan_howl" and self:has("lycan",1) then
  Y.lycan.onHowl(self,a)
 elseif k=="drow_ranger_wave_of_silence" or k=="drow_ranger_gust" then
  adjustNativeCooldown(h,a,"drow_ranger_5")
  if self:has(D,2) then Y.drow.wall(self,a) end
 elseif k=="drow_ranger_multishot" then
  adjustNativeCooldown(h,a,"drow_ranger_9")
 elseif k=="silencer_curse_of_the_silent" or k=="silencer_arcane_curse" then
  adjustNativeCooldown(h,a,"silencer_4")
  local q=a:GetCursorPosition()
  local baseCurseR=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("radius"))) or 0
  if baseCurseR<=0 then baseCurseR=425 end
  local radBonus=math.max(0,sfStat(h,"silencer_2"))
  local durBonus=math.max(0,sfStat(h,"silencer_3"))
  local curseR=baseCurseR+radBonus
  local baseCurseDur=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("duration"))) or 0
  if baseCurseDur<=0 then baseCurseDur=6 end
  local curseDur=baseCurseDur+durBonus
  if self:has(S,1) then for _,v in ipairs(near(h,q,curseR,true)) do if v:GetTeamNumber()==h:GetTeamNumber() and not enemy(v) then self.buff[v]=now()+curseDur end end end
  if radBonus>0 or durBonus>0 then
   local srcAb=a
   R.X.timer(h,0.03,function()
    if not live(h) then return end
    for _,v in ipairs(near(h,q,curseR)) do
     if enemy(v) and not (v.IsMagicImmune and v:IsMagicImmune()) then
      local mod=v.FindModifierByName and v:FindModifierByName("modifier_silencer_curse_of_the_silent")
      if mod then
       if durBonus>0 and (not mod.GetCaster or mod:GetCaster()==h) and mod.GetRemainingTime and mod.SetDuration then
        local rem=mod:GetRemainingTime() or 0
        if rem>0 then mod:SetDuration(math.max(0.1,rem+durBonus),true) end
       end
      elseif radBonus>0 and (v:GetAbsOrigin()-q):Length2D()>baseCurseR and v.AddNewModifier then
       v:AddNewModifier(h,R.X.valid(srcAb) and srcAb or nil,"modifier_silencer_curse_of_the_silent",{duration=curseDur})
      end
     end
    end
   end)
  end
  local w=skill(h,"silencer_last_word")
  if w then
   local targets=near(h,q,curseR)
   for _,v in ipairs(targets) do if enemy(v) then self:word(v,w,{}) break end end
  end
 elseif k=="silencer_last_word" then
  adjustNativeCooldown(h,a,"silencer_11")
  if enemy(u) then self:word(u,a,{}) end
 elseif k=="silencer_global_silence" then
  adjustNativeCooldown(h,a,"silencer_13")
  local dur=(a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("AbilityDuration"))) or 0
  if dur<=0 and a and a.GetDuration then dur=tonumber(a:GetDuration()) or 0 end
  if dur<=0 and a and a.GetSpecialValueFor then dur=tonumber(a:GetSpecialValueFor("duration")) or 0 end
  if dur<=0 then
   local lvl=math.max(1,math.min(3,(a and a.GetLevel and a:GetLevel()) or 1))
   dur=({4.5,5.25,6})[lvl]
  end
  local gsBonus=math.max(0,sfStat(h,"silencer_12"))
  dur=dur+gsBonus
  self.global=now()+dur
  self.globalMoveDist=0 self.globalExtUsed=0 self.globalLastPos=h:GetAbsOrigin()
  if gsBonus>0 then
   R.X.timer(h,0.03,function()
    if not live(h) then return end
    R.foes(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
     local mod=v.FindModifierByName and v:FindModifierByName("modifier_silencer_global_silence")
     if mod and (not mod.GetCaster or mod:GetCaster()==h) and mod.GetRemainingTime and mod.SetDuration then
      local rem=mod:GetRemainingTime() or 0
      if rem>0 then mod:SetDuration(math.max(0.1,rem+gsBonus),true) end
     end
    end)
   end)
  end
  if self:has(S,4) then
   R.foes(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v) if not BossImmunity.isBoss(v) then v:AddNewModifier(h,a,"modifier_winter_mute",{duration=dur}) end end)
  end
 end
 if self.kind=="lich" and self.on and self.on[4]==1 then
  local pid=h and h.GetPlayerOwnerID and h:GetPlayerOwnerID()
  if pid~=nil and pid>=0 then pcall(function() require("winter.ui_sync").syncPlayerHud(pid) end) end
 end
end
function M:OnDeath(e)
 if IsServer() then R.call(self,"death",e) end
 if IsServer() and e.unit==self.h then
  if self.kind==B then self.bhWheelOpen=false self.bhWheelUntil=0 end
  Y.cleanup(self,"death")
 end
 if not IsServer() or e.unit.wcPractice or not e.unit.winterFoe then return end
 local h=self.h
 if self.kind==S then
  if e.attacker==h and skill(h,"silencer_glaives_of_wisdom") then
   local life=35+sfStat(h,"silencer_6")
   local exp=now()+life
   local gainRaw=(self.tempIntFrac or 0)+2+sfStat(h,"silencer_7")
   local gain=math.floor(gainRaw+1e-6)
   self.tempIntFrac=math.max(0,gainRaw-gain)
   for _=1,gain do table.insert(self.temp,exp) end
  end
  h:CalculateStatBonus(true)
 elseif self.kind==B then Z.B.kill(self,e.unit) end
end
function M:OnIntervalThink()
 local h,t=self.h,now()
 local prevT=self._lastThinkAt
 local thinkDt
 if prevT then
  local elapsed=t-prevT
  thinkDt=(elapsed<1e-6) and 0 or math.min(0.25,elapsed)
 else
  thinkDt=self._thinkInterval or 0.2
 end
 self._lastThinkAt=t
 if self.kind=="lycan" then
  if h and h.wcOutfit then require("winter.wardrobe").hide(h,h:HasModifier("modifier_lycan_shapeshift")) end
  Y.lycan.tick(self)
 elseif self.kind=="pudge" then Y.pudge.tick(self) end
 if self.kind=="rubick" then self.focusAt=self.focusAt or t end
 if self:has("brewmaster",2) and live(h) then
  self.brewAt=self.brewAt or t+R.C.brew
  local clock=h:FindModifierByName("modifier_wc_brewclock") or R.buff(h,h,"brewclock",-1,nil)
  if clock then clock:SetStackCount(math.ceil(math.max(0,self.brewAt-t))) end
  if t>=self.brewAt then self.brewAt=t+R.C.brew self:record(2)
   h:StartGesture(ACT_DOTA_CAST_ABILITY_2)
   h:EmitSound("Hero_Brewmaster.Barrel.Cast")
   require("winter.potions").drop(h,h:GetAbsOrigin(),R.C.healthChance)
  end
 end
 if self.kind==D then Y.drow.tick(self) end
 R.call(self,"tick")
 Pack.tick(self)
 if self.kind==B then Z.B.tick(self)
 elseif self.kind==J then Z.J.tick(self,Z.swap)
 elseif self.kind==S then
  local removedInt=false
  for i=#self.temp,1,-1 do if self.temp[i]<=t then table.remove(self.temp,i) removedInt=true end end
  if removedInt then h:CalculateStatBonus(true) end
  if self:has(S,1) then
   local curse=skill(h,"silencer_curse_of_the_silent") or skill(h,"silencer_arcane_curse")
   local sMod=R.modules and R.modules.silencer
   for v,untilTime in pairs(self.buff) do
    if live(v) and t<untilTime then
     self:record(1,v)
     if sMod and sMod.healCurseAlly then sMod.healCurseAlly(h,v,curse,thinkDt) else v:Heal(45*thinkDt+sfStat(h,"silencer_1")*thinkDt,nil) end
    else self.buff[v]=nil end
   end
  else
   for v in pairs(self.buff) do self.buff[v]=nil end
  end
  local curseDpsBonus=sfStat(h,"silencer_1")
  if curseDpsBonus>0 and live(h) then
   self._curseScanAccum=(self._curseScanAccum or 0)+thinkDt
   if self._curseScanAccum>=0.2-1e-6 then
    local scanDt=self._curseScanAccum
    self._curseScanAccum=0
    local curseAb=skill(h,"silencer_curse_of_the_silent") or skill(h,"silencer_arcane_curse")
    local noProcFlags=(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION") or 0)+(rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0)
    R.foes(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
     if live(v) and not (v.IsMagicImmune and v:IsMagicImmune()) and v.FindModifierByName then
      local cMod=v:FindModifierByName("modifier_silencer_curse_of_the_silent")
      if cMod and (not cMod.GetCaster or cMod:GetCaster()==h) then
       pcall(ApplyDamage,{victim=v,attacker=h,ability=curseAb,damage=curseDpsBonus*scanDt,damage_type=DAMAGE_TYPE_MAGICAL,damage_flags=noProcFlags})
      end
     end
    end)
   end
  else
   self._curseScanAccum=0
  end
  -- R7 §17.3.11: Silent Army gentle movement extension (+0.25s per 300u, capped at +1.5s, ignores teleports/forced motion)
  if self:has(S,4) and self.global and t<self.global and live(h) and not h:IsCurrentlyHorizontalMotionControlled() then
   local curPos=h:GetAbsOrigin()
   if self.globalLastPos then
    local step=(curPos-self.globalLastPos):Length2D()
    if step>=350 then
     self.globalLastPos=curPos
    elseif step>5 then
     self.globalLastPos=curPos
     self.globalMoveDist=(self.globalMoveDist or 0)+step
     while self.globalMoveDist>=300 and (self.globalExtUsed or 0)<1.5 do
      self.globalMoveDist=self.globalMoveDist-300
      self.globalExtUsed=(self.globalExtUsed or 0)+0.25
      self.global=self.global+0.25
      R.foes(h,curPos,FIND_UNITS_EVERYWHERE,function(v)
       local mm=v:FindModifierByName("modifier_winter_mute")
       if mm then mm:SetDuration(mm:GetRemainingTime()+0.25,true) end
      end)
     end
    end
   else
    self.globalLastPos=curPos
   end
  end
  local deadWords,dueWords={},{}
  for u,w in pairs(self.words) do
   if not enemy(u) then deadWords[#deadWords+1]={u=u,w=w}
   elseif t>=w.at then dueWords[#dueWords+1]={u=u,w=w} end
  end
  for _,item in ipairs(deadWords) do
   R.X.cut(item.w.fx) self.words[item.u]=nil
  end
  for _,item in ipairs(dueWords) do
   local u,w=item.u,item.w
   if self.words[u]==w then
    if not enemy(u) then
     R.X.cut(w.fx) self.words[u]=nil
    else
     R.X.cut(w.fx) R.X.pop("wordhit",nil,nil,u) u:EmitSound("Hero_Silencer.LastWord.Damage")
     self.words[u]=nil
     for _,v in ipairs(near(h,u:GetAbsOrigin(),390+sfStat(h,"silencer_10"))) do
      if self:has(S,3) then
       if enemy(v) and not w.seen[v] then self:record(3) end
       if not self.words[v] then self:word(v,w.a,w.seen,w.chainId,w.hitCounts) end
      end
      w.hitCounts[v]=(w.hitCounts[v] or 0)+1
      local mult=G.lastWordChainScale(w.hitCounts[v])
      if mult>0 then
       local lwLvl=math.max(1,math.min(4,(w.a and w.a.GetLevel and w.a:GetLevel()) or 1))
       local baseLwDmg=(w.a and w.a.GetSpecialValueFor and tonumber(w.a:GetSpecialValueFor("damage"))) or 0
       if baseLwDmg<=0 then baseLwDmg=({120,160,200,240})[lwLvl] end
       local baseIntMult=(w.a and w.a.GetSpecialValueFor and tonumber(w.a:GetSpecialValueFor("int_multiplier"))) or 0
       if baseIntMult<=0 then baseIntMult=({1,1.5,2,2.5})[lwLvl] end
       local intDiff=math.max(0,safeInt(h)-safeInt(v))
       local lwDmg=baseLwDmg+sfStat(h,"silencer_8")+intDiff*(baseIntMult+sfStat(h,"silencer_9"))
       hit(h,v,lwDmg*mult,w.a)
      end
     end
    end
   end
  end
 end
end
function M:action()
 local h=self.h
 if not live(h) or h:IsStunned() or h:IsHexed() or h:IsChanneling() then return end
 -- KB §17.3.4: Lycan Frenzy moved to Howl; legacy Gift 5 action trigger removed.
end
-- Test-mode-only upgrades (gold, Aghanim's Blessing, Shard). Never applied in game mode.
local function testUpgrades(h)
 local cfg=Mode.cfg()
 if not Mode.isTest() then return end
 if cfg.startGold and not h.wcTestGold and h:GetPlayerOwnerID()>=0 and not h:IsIllusion() then
  h:SetGold(0,false) h:SetGold(cfg.startGold,true) h.wcTestGold=true
 end
 if cfg.autoScepter and not h.wcDisableScepter and not h:HasModifier("modifier_item_ultimate_scepter_consumed") then
  h:AddNewModifier(h,nil,"modifier_item_ultimate_scepter_consumed",{})
 end
 if cfg.autoShard and not h.wcDisableShard and not h:HasModifier("modifier_item_aghanims_shard") then
  h:AddNewModifier(h,nil,"modifier_item_aghanims_shard",{})
 end
end
function G.applyLoadout(h)
 if not h or h:IsNull() then return end
 local cfg=Mode.cfg()
 for level=h:GetLevel()+1,cfg.startLevel do h:HeroLevelUp(false) end
 if cfg.startLevel>1 then
  for i=0,5 do
   local a=h:GetAbilityByIndex(i)
   if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end
  end
 end
 if cfg.hpBonus and cfg.hpBonus>0 then
  local buff=h:AddNewModifier(h,nil,"modifier_wc_vigor",{})
  if buff then buff:SetStackCount(cfg.hpBonus) end
 end
 testUpgrades(h)
 h:CalculateStatBonus(true)
 h:SetHealth(h:GetMaxHealth())
 h:SetMana(h:GetMaxMana())
end
function G.prepare(h)
 if h and (h.wcLab or h.wcSon) then return end
 if not h or h:IsNull() or h.wcGone or not h:IsAlive() then return end
 local ok,err=pcall(testUpgrades,h)
 if not ok and err~=h.wcUpgradeError then h.wcUpgradeError=err T.note("ERROR","testUpgrades",err) end
 local dressed,msg=pcall(require("winter.wardrobe").equip,h,h:GetUnitName():sub(15))
 if not dressed and msg~=h.wcDressError then h.wcDressError=msg T.note("ERROR","wardrobe",msg) end
end
function G.attach(h,arena)
 G.prepare(h)
 h:AddNewModifier(h,nil,"modifier_wc_trace",{})
 local k=h:GetUnitName():sub(15)
 if not names[k] then return end
 local m=h:AddNewModifier(h,nil,"modifier_winter_gifts",{})
 m.arena=arena
 T.gifts(h,m)
 print("[Winter] gifts "..k.." mode="..Mode.current.." flags="..table.concat(m.on))
 return m
end
function G.init(s,team)
 local mods={}
 G.mods=mods
 CustomGameEventManager:RegisterListener("winter_mix",function(_,args)
  if not args then return end
  local id=args.PlayerID
  local part=tonumber(args.part)
  if id==nil or not part or part~=part or part<1 or part>3 or part%1~=0 then return end
  local m=mods[id]
  if m and m.kind=="bounty_hunter" and m.on and m.on[2]==1 and not GameRules:IsGamePaused() and now()>=(m.mixNext or 0) then
   m.mixNext=now()+.02
   Z.B.mix(m,part)
   G.sync(id,m)
   pcall(function() require("winter.ui_sync").syncPlayerHud(id) end)
  end
 end)
 -- Wheel-open suppression signal for Jinada (consumed by second.lua ExecuteOrderFilter with 5s fail-open timeout).
 CustomGameEventManager:RegisterListener("wc_bh_wheel_state",function(_,args)
  if not args then return end
  local id=args.PlayerID
  if id==nil then return end
  local openVal=tonumber(args.open)
  if openVal~=0 and openVal~=1 then return end
  local m=mods[id]
  if not m or m.kind~="bounty_hunter" or not m.on or m.on[2]~=1 then return end
  local isOpen=(openVal==1)
  -- Allow closing (open=0) even while paused so releasing W during pause never leaves bhWheelOpen stale on unpause.
  if isOpen and GameRules:IsGamePaused() then return end
  m.bhWheelOpen=isOpen
  m.bhWheelUntil=isOpen and (now()+5.0) or 0
 end)
 CustomGameEventManager:RegisterListener("winter_action",function(_,args)
  local id=args.PlayerID
  local m=mods[id]
  if not m or not team[id] or GameRules:IsGamePaused() or now()<(m.next or 0) then return end
  m.next=now()+0.12
  local i=tonumber(args.slot)
  local canToggle=Mode.cfg().allowToggleAnytime or s.phase=="lobby"
  if canToggle and i and i>=1 and i<=m.limit and m.on[i] then
   local activeCount=m.on[1]+m.on[2]+m.on[3]+m.on[4]
   if m.on[i]==1 or activeCount<Mode.maxGifts() then m.on[i]=1-m.on[i] end
   if m.kind=="bounty_hunter" and (not m.on or m.on[2]~=1) then m.bhWheelOpen=false m.bhWheelUntil=0 end
  elseif i==5 then m:action() end
  G.sync(id,m)
 end)
end
G.SLOT_META={
 chen={
  {title="Покаяние при гибели",summary="Помощь команде после смерти"},
  {title="Ветераны",summary="До десяти усиленных существ"},
  {title="Связь с союзником",summary="Общая поддержка и защита"},
  {title="Барьер избытка",summary="Щит от избыточного лечения"},
 },
 faceless_void={
  {title="Следы прошлого",summary="Неподконтрольные копии (солдаты MK); возврат при Reverse Time Walk"},
  {title="Слот снят (R7)",summary="Слот освобождён в R7; новый подарок не утверждён",cancelled=1},
  {title="Зона времени",summary="Усиленная длительность отложенного урона и эффектов"},
  {title="Кредит времени",summary="Займ до потолка награды следующего раунда; при невыплате — сердце или шрам"},
 },
 earth_spirit={
  {title="Удар статуей",summary="Спад урона до 44%"},
  {title="Каменный бильярд",summary="Серия отскоков камней"},
  {title="Полярность",summary="Притяжение и отталкивание"},
  {title="Перекат",summary="Усиленный урон от камня"},
 },
 bane={
  {title="Цепной кошмар",summary="Распространение Nightmare"},
  {title="Присвоение эффектов",summary="Перенос баффов и дебаффов"},
  {title="Галлюцинации",summary="Иллюзии врагов"},
  {title="Числовая симметрия",summary="Выравнивание характеристик"},
 },
 rubick={
  {title="Telekinesis",summary="25% шанс при атаке на Rubick"},
  {title="Fade Bolt",summary="Рост числа отскоков"},
  {title="Концентрация",summary="Усиление магии без урона"},
  {title="Spell Steal",summary="Синтез двух заклинаний"},
 },
 puck={
  {title="Illusory Orb",summary="1-й обмен обновляет длительность, далее обратный возврат"},
  {title="Waning Rift",summary="Лечение и купол от снарядов"},
  {title="Phase Shift",summary="Расширенная область"},
  {title="Dream Coil",summary="Возврат целей в точку каста"},
 },
 brewmaster={
  {title="Thunder Clap",summary="Ударная волна и отдача"},
  {title="Зелья",summary="Выпадение каждые 60 с"},
  {title="Хмель",summary="Защита и ритм ударов"},
  {title="Primal Split",summary="Матрёшка 75/50/25/5% и циклическая R (20 с)"},
 },
 wisp={
  {title="Tether",summary="До 3 связей (деление 150%)"},
  {title="Spirits",summary="Один большой дух"},
  {title="Equilibrium",summary="Эмпатия 70/15/15 (урон и дебаффы; без баффов)"},
  {title="Relocate",summary="Пара порталов"},
 },
 batrider={
  {title="Sticky Napalm",summary="Распространение огня"},
  {title="Flamebreak",summary="Бомбардировка области"},
  {title="Firefly",summary="Полёт за здоровье"},
  {title="Flaming Lasso",summary="Вращение и бросок"},
 },
 templar_assassin={
  {title="Refraction",summary="Случайная защита"},
  {title="Meld",summary="Три копии при засаде"},
  {title="Psionic Traps",summary="Псионические призмы"},
  {title="Psi Blades",summary="Стена от реального spill"},
 },
 pudge={
  {title="Meat Hook",summary="Альтернативное применение"},
  {title="Rot",summary="Аура и газовый рывок/облако"},
  {title="Dismember",summary="Поглощение: 4 места, +3 силы за 35 с"},
  {title="Сынок",summary="Компаньон с уровнем и скиллами отца"},
 },
 lycan={
  {title="Howl",summary="Заразное бешенство"},
  {title="Жертва волка",summary="Спасение 40% HP (600r)"},
  {title="Призрачные волки",summary="Призрачная стая"},
  {title="Feral Impulse",summary="Наскок с бонусом FI"},
 },
 lich={
  {title="Frost Blast",summary="Векторный снежный ком"},
  {title="Frost Shield",summary="Однократное спасение союзника"},
  {title="Chain Frost",summary="Шар-орбита после гибели цели"},
  {title="Единая мана",summary="Единый синий ресурс жизненной маны (15% текущей за обычные, 25% за ультимейт)"},
 },
 sven={
  {title="Storm Hammer",summary="4 отскока без доп. маны"},
  {title="Great Cleave",summary="Волна каждый 3-й удар"},
  {title="Warcry",summary="Ускоренные атаки и мягкий проход"},
  {title="Innate",summary="Двунаправленная связь брони и атаки"},
 },
 techies={
  {title="Sticky Bomb",summary="Липучки вместо обычных выстрелов"},
  {title="Reactive Tazer",summary="7 растущих разрядов"},
  {title="Blast Off!",summary="Прыжок к курсору (стоп: -wc stop)"},
  {title="Proximity Mines",summary="Отброс к соседней мине"},
 },
 primal_beast={
  {title="Onslaught",summary="Разгон 400 → 950"},
  {title="Trample",summary="Прыжок (3× урон и толчок)"},
  {title="Rock Throw",summary="Веер из 6 камней"},
  {title="Pulverize",summary="20% на один захват"},
 },
 bounty_hunter={
  {title="Shuriken Toss",summary="Раздвоение сюрикена"},
  {title="Jinada",summary="Смесь ядов (радиальное меню)"},
  {title="Shadow Walk",summary="Критический удар и проход сквозь цели"},
  {title="Скидка и сыр",summary="Скидка магазина (кап 25%) и сыр за серию"},
 },
 juggernaut={
  {title="Blade Fury",summary="Кольцо-дуга с возвратом"},
  {title="Blade Dance",summary="Три боевые стойки"},
  {title="Healing Ward",summary="Импульс каждые 3 атаки союзника"},
  {title="Omnislash",summary="4 заряда перемещения"},
 },
 drow_ranger={
  {title="Frost Arrows",summary="Снеговик из 3 стаков (3 с)"},
  {title="Gust",summary="Ледяная «П»-стена"},
  {title="Multishot",summary="Скольжение назад при залпе"},
  {title="Marksmanship",summary="Метки и крит 500% (автоатака)"},
 },
 silencer={
  {title="Arcane Curse",summary="Лечение союзников"},
  {title="Glaives of Wisdom",summary="Наложение безмолвия"},
  {title="Last Word",summary="Цепь 100/50/25% (кап 200%)"},
  {title="Global Silence",summary="Немая армия (+0.25с/300, кап +1.5с)"},
 },
}
function G.buildSlots(kind,on,limit)
 local meta=G.SLOT_META[kind] or {}
 local count=math.max(0,math.min(4,tonumber(limit) or #meta or 4))
 local out={}
 for i=1,count do
  local info=meta[i] or {title="Подарок "..i,summary=""}
  local isCancelled=(info.cancelled==1) and 1 or 0
  out[i]={
   index=i,
   title=info.title,
   summary=info.summary,
   active=(isCancelled==0 and on and on[i]==1) and 1 or 0,
   cancelled=isCancelled,
  }
 end
 return out
end
local LICH_ABILITY_LABELS={
 lich_frost_nova={slot="Q",label="Q Frost Nova"},
 wc_snow={slot="Q",label="Q Frost Nova"},
 lich_frost_shield={slot="W",label="W Shield"},
 lich_sinister_gaze={slot="E",label="E Gaze"},
 lich_chain_frost={slot="R",label="R Chain Frost"},
 wc_orbit={slot="R",label="R Chain Frost"},
 wc_jump={slot="Q",label="Прыжок"},
}
local SLOT_LETTERS={[0]="Q",[1]="W",[2]="E",[3]="D",[4]="F",[5]="R"}
local function prettifyAbilityName(name)
 local s=tostring(name or ""):gsub("^item_",""):gsub("^lich_",""):gsub("^wc_",""):gsub("_"," ")
 return (s:gsub("(%a)([%w']*)",function(a,b) return a:upper()..b:lower() end))
end
local function sanitizeAbilityCostEntry(entry,idx)
 if type(entry)~="table" then return nil end
 local name=tostring(entry.name or "")
 local slot=entry.slot
 if type(slot)~="string" and type(slot)~="number" then slot=tostring(idx) end
 local label=tostring(entry.label or (LICH_ABILITY_LABELS[name] and LICH_ABILITY_LABELS[name].label) or prettifyAbilityName(name))
 local cost=tonumber(entry.cost) or 0
 if cost~=cost or cost<0 then cost=0 end
 cost=math.floor(cost+0.5)
 local isItem=(entry.isItem==true or entry.isItem==1) and 1 or 0
 local free=(entry.free==true or entry.free==1) and 1 or 0
 local ready=(entry.ready==nil or entry.ready==true or entry.ready==1) and 1 or 0
 local affordable=(entry.affordable==nil or entry.affordable==true or entry.affordable==1) and 1 or 0
 return {slot=slot,name=name,label=label,cost=cost,isItem=isItem,free=free,ready=ready,affordable=affordable}
end
local function computeLichAbilityCosts(h,pid,hp,spellCost,ultCost)
 local fn=(R.modules and R.modules.lich and type(R.modules.lich.computeAbilityCosts)=="function") and R.modules.lich.computeAbilityCosts or nil
 if fn then
  local okRes,raw=pcall(fn,h,pid)
  if okRes and type(raw)=="table" then
   local list=raw.abilities or raw
   if type(list)=="table" then
    local out={}
    for i=1,#list do
     local e=sanitizeAbilityCostEntry(list[i],i)
     if e then out[#out+1]=e end
    end
    return out
   end
  end
 end
 local out={}
 local tNow=now()
 local swState=Commons and Commons.playerState and Commons.playerState[pid]
 local swReady=(swState and swState.active and swState.active.second_wind and tNow>=(swState.nextFree or 0)) and true or false
 local passiveMask=DOTA_ABILITY_BEHAVIOR_PASSIVE or 0
 if h.GetAbilityByIndex then
  for i=0,5 do
   local a=h:GetAbilityByIndex(i)
   if a and (not a.IsNull or not a:IsNull()) then
    local hidden=(a.IsHidden and a:IsHidden())==true
    local lvl=math.floor(tonumber(a.GetLevel and a:GetLevel()) or 0)
    local name=(a.GetAbilityName and a:GetAbilityName()) or ""
    if not hidden and lvl>0 and name~="" and name~="wc_exit" then
     local behavior=(a.GetBehaviorInt and tonumber(a:GetBehaviorInt())) or 0
     local isPassive=(name~="wc_jump") and passiveMask>0 and bit and bit.band and bit.band(behavior,passiveMask)~=0
     if not isPassive then
      local meta=LICH_ABILITY_LABELS[name]
      local slot=meta and meta.slot or (SLOT_LETTERS[i] or tostring(i+1))
      local label=meta and meta.label or (slot.." "..prettifyAbilityName(name))
      local cdReady=true
      if a.IsCooldownReady then cdReady=a:IsCooldownReady()==true
      elseif a.GetCooldownTimeRemaining then cdReady=(tonumber(a:GetCooldownTimeRemaining()) or 0)<=0.05 end
      local cost=0
      local free=0
      if name~="wc_jump" and not (name=="wc_orbit" and h.HasModifier and h:HasModifier("modifier_wc_orbit")) then
       local rawCost=(a.GetManaCost and tonumber(a:GetManaCost(math.max(0,lvl-1)))) or 0
       if rawCost>0 then
        if swReady then cost=0 free=1
        else
         local isUlt=(name=="lich_chain_frost" or name=="wc_orbit")
         if not isUlt and a.GetAbilityType then
          local ultType=rawget(_G,"ABILITY_TYPE_ULTIMATE") or 1
          local okT,t=pcall(a.GetAbilityType,a)
          if okT and t==ultType then isUlt=true end
         end
         cost=isUlt and (ultCost or spellCost) or spellCost
         free=0
        end
       end
      end
      out[#out+1]={slot=slot,name=name,label=label,cost=cost,isItem=0,free=free,affordable=(free==1 or hp>=cost) and 1 or 0,ready=cdReady and 1 or 0}
     end
    end
   end
  end
 end
 if h.GetItemInSlot then
  for slot=0,5 do
   local it=h:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    local lvl=math.max(1,math.floor(tonumber(it.GetLevel and it:GetLevel()) or 1))
    local rawCost=(it.GetManaCost and tonumber(it:GetManaCost(lvl-1))) or 0
    if rawCost>0 then
     local name=(it.GetAbilityName and it:GetAbilityName()) or ("item_"..slot)
     local cdReady=true
     if it.IsCooldownReady then cdReady=it:IsCooldownReady()==true
     elseif it.GetCooldownTimeRemaining then cdReady=(tonumber(it:GetCooldownTimeRemaining()) or 0)<=0.05 end
     local itemCost=math.floor(rawCost+0.5)
     out[#out+1]={
      slot="I"..tostring(slot+1),
      name=name,
      label=prettifyAbilityName(name),
      cost=itemCost,
      isItem=1,
      free=0,
      affordable=(hp>=itemCost) and 1 or 0,
      ready=cdReady and 1 or 0,
     }
    end
   end
  end
 end
 if swReady then
  out[#out+1]={slot="SW",name="second_wind",label="Second Wind",cost=0,isItem=0,free=1,ready=1}
 end
 return out
end
local function getBhPoisonState(m)
 local enabled=(m and m.kind=="bounty_hunter" and m.on and m.on[2]==1) and 1 or 0
 local raw=nil
 if m and m.kind=="bounty_hunter" and Z.B and type(Z.B.getMix)=="function" then
  local okM,resM=pcall(Z.B.getMix,m)
  if okM and type(resM)=="table" then raw=resM end
 end
 if raw==nil and m then raw=m.mix end
 local orbs={}
 if type(raw)=="table" then
  for i=1,3 do
   local v=tonumber(raw[i])
   if v and v>=1 and v<=3 and v%1==0 then
    orbs[#orbs+1]=v
   end
  end
 else
  orbs={1,2,3}
 end
 return enabled,orbs
end
function G.hudData(pid)
 local m=G.mods and G.mods[pid]
 if not m or not m.h or (m.h.IsNull and m.h:IsNull()) then return nil end
 local h=m.h
 local hp=math.floor(tonumber(h.GetHealth and h:GetHealth()) or 0)
 local maxHp=math.max(1,math.floor(tonumber(h.GetMaxHealth and h:GetMaxHealth()) or 1))
 local mp=math.floor(tonumber(h.GetMana and h:GetMana()) or 0)
 local maxMp=math.max(0,math.floor(tonumber(h.GetMaxMana and h:GetMaxMana()) or 0))
 local level=math.floor(tonumber(h.GetLevel and h:GetLevel()) or 1)
 local scepter=heroHasActiveScepter(h) and 1 or 0
 local shard=heroHasActiveShard(h) and 1 or 0
 local vitalActive=(m.kind=="lich" and m.on and m.on[4]==1) and 1 or 0
 local costFrac=0.15
 local ultCostFrac=0.25
 local okCfg,ccfg=pcall(require,"winter.complex_cfg")
 if okCfg and ccfg and ccfg.lich then
  if ccfg.lich.cost then costFrac=ccfg.lich.cost end
  if ccfg.lich.ultCost then ultCostFrac=ccfg.lich.ultCost end
 end
 local curVitalHp=hp
 if vitalActive==1 and h.FindModifierByName then
  local blueMod=h:FindModifierByName("modifier_wc_blue")
  if blueMod and blueMod._vital~=nil then
   local rv=tonumber(blueMod._vital)
   if rv then curVitalHp=(rv<0.5) and 0 or math.max(0,math.floor(rv+0.5)) end
  end
 end
 local spellCost=vitalActive==1 and math.floor(math.max(0,curVitalHp)*costFrac+0.5) or 0
 local ultCost=vitalActive==1 and math.floor(math.max(0,curVitalHp)*ultCostFrac+0.5) or 0
 local vitalAbilities=vitalActive==1 and computeLichAbilityCosts(h,pid,curVitalHp,spellCost,ultCost) or {}
 local manaRegen=math.floor((tonumber(h.GetManaRegen and h:GetManaRegen()) or 0)*10+0.5)/10
 local on=m.on or {0,0,0,0}
 local limit=m.limit or 4
 local canToggle=(Mode.cfg().allowToggleAnytime or (R.game and R.game.phase=="lobby")) and 1 or 0
 local statusText=R.call(m,"status") or Z.status(m) or Y.status(m) or ""
 local voidLoan=nil
 if m.kind=="faceless_void" and R.modules and R.modules.faceless_void and type(R.modules.faceless_void.loanState)=="function" then
  local okL,lState=pcall(R.modules.faceless_void.loanState,m)
  if okL then voidLoan=lState end
 end
 local metrics={}
 if m.kind=="silencer" then metrics.intel=#(m.temp or {})+(m.perm or 0) end
 if m.kind=="bounty_hunter" and type(G.discount)=="function" then
  local okD,dVal=pcall(G.discount,h)
  if okD and type(dVal)=="number" then metrics.shopDiscountPct=dVal end
 end
 if m.kind=="juggernaut" then metrics.stance=m.stance or 1 end
 if m.kind=="lycan" then
  local pounceAb=h.FindAbilityByName and h:FindAbilityByName("wc_lycan_pounce") or nil
  local hasPounce=(m.on and m.on[4]==1) or (pounceAb and (not pounceAb.IsHidden or not pounceAb:IsHidden()))
  if hasPounce then
   local autoOn=false
   if Y.lycan and type(Y.lycan.isAutoPounceEnabled)=="function" then
    local okP,resP=pcall(Y.lycan.isAutoPounceEnabled,h)
    if okP then autoOn=resP==true end
   elseif pounceAb and pounceAb.GetAutoCastState then
    autoOn=pounceAb:GetAutoCastState()==true
   else
    autoOn=h.wcPounceAuto~=false
   end
   metrics.pounceMode=autoOn and "auto" or "manual"
  end
 end
 local abilityState={
  statusText=tostring(statusText),
  metrics=metrics,
 }
 local bhPoison=nil
 if m.kind=="bounty_hunter" then
  local bhWheelEnabled,bhMix=getBhPoisonState(m)
  abilityState.bhMix=bhMix
  abilityState.bhWheelEnabled=bhWheelEnabled
  bhPoison={enabled=bhWheelEnabled,orbs=bhMix}
 end
 return {
  hero={
   kind=m.kind,
   unitName=(h.GetUnitName and h:GetUnitName()) or ("npc_dota_hero_"..tostring(m.kind)),
   level=level,
   hp=hp,
   maxHp=maxHp,
   mana=vitalActive==1 and hp or mp,
   maxMana=vitalActive==1 and maxHp or maxMp,
   scepter=scepter,
   shard=shard,
   vitalMana={
    active=vitalActive,
    current=vitalActive==1 and curVitalHp or mp,
    max=vitalActive==1 and maxHp or maxMp,
    regen=manaRegen,
    spellCost=spellCost,
    ultCost=ultCost,
    orbiting=(h.wcOrbit~=nil) and 1 or 0,
    heroEntIndex=(h.entindex and h:entindex()) or -1,
    abilities=vitalAbilities,
   },
  },
  personalGifts={
   limit=limit,
   maxAllowed=Mode.maxGifts(),
   flags=table.concat({on[1] or 0,on[2] or 0,on[3] or 0,on[4] or 0}),
   canToggle=canToggle,
   slots=G.buildSlots(m.kind,on,limit),
  },
  abilityState=abilityState,
  voidLoan=voidLoan,
  bhPoison=bhPoison,
 }
end
function G.sync(id,m)
 if m.on and id~=nil and m.snowFlags~=table.concat(m.on) then
  m.snowFlags=table.concat(m.on)
  for i=1,4 do
   if m.on[i]==1 then require("winter.snowflakes").onGiftAcquired(id,i,m.kind) end
  end
 end
 local ok,err=pcall(function() Pack.sync(m) Y.sync(m) Z.sync(m) R.call(m,"sync") end)
 if not ok and m.packError~=err then m.packError=err T.note("ERROR","swap",m.kind,err) end
 local scepter=heroHasActiveScepter(m.h) and 1 or 0
 local shard=heroHasActiveShard(m.h) and 1 or 0
 local bhWheelPayload,bhMixPayload=nil,nil
 local bhSig=""
 if m.kind=="bounty_hunter" then
  bhWheelPayload,bhMixPayload=getBhPoisonState(m)
  bhSig=":"..table.concat(bhMixPayload,",")
 end
 local sig=table.concat(m.on)..":"..m.stance..":"..tostring(m.power)..":"..(#m.temp+m.perm)..":"..scepter..":"..shard..bhSig
 if sig~=m.sig then T.event("FLAGS",m.h,nil,sig) T.gifts(m.h,m) m.sig=sig m:SendBuffRefreshToClients() end
 local p=PlayerResource and PlayerResource.GetPlayer and PlayerResource:GetPlayer(id) or nil
 if p and CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer then
  CustomGameEventManager:Send_ServerToPlayer(p,"winter_gifts",{
   hero=m.kind,
   flags=table.concat(m.on),
   stance=m.stance,
   power=m.power and 1 or 0,
   intel=#m.temp+m.perm,
   status=R.call(m,"status") or Z.status(m) or Y.status(m),
   limit=m.limit,
   testMode=Mode.isTest() and 1 or 0,
   maxGifts=Mode.maxGifts(),
   scepter=scepter,
   shard=shard,
   slots=G.buildSlots(m.kind,m.on,m.limit or 4),
   fan=m.kind=="primal_beast" and require("winter.pack_config").primal_beast or nil,
   bhMix=bhMixPayload,
   bhWheelEnabled=bhWheelPayload,
  })
 end
end
for _,key in ipairs({"OnAttack","OnAttackFail","OnAttackStart","OnAttackLanded","OnTakeDamage","OnAbilityExecuted","OnDeath","OnIntervalThink","action"}) do
 local fn=M[key]
 if fn then
  M[key]=function(self,...)
   local ok,err=pcall(fn,self,...)
   if not ok then T.note("ERROR",self.kind,key,err) error(err,0) end
  end
 end
end
return G




