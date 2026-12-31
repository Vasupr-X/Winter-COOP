local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=require("winter.second_cfg").lycan
local L={}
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

local function own(h,u)
 return X.live(u) and not u.wcGhost and (u:GetUnitName():find("^npc_dota_lycan_wolf%d+$") or u:GetUnitName()=="npc_dota_lycan_spirit_wolf") and u:GetTeamNumber()==h:GetTeamNumber()
  and u:GetPlayerOwnerID()==h:GetPlayerOwnerID() and not u:IsIllusion() and not u.wcSpent
end
L.own=own

function L.wolf(m)
 local h=m.h
 if not m:has("lycan",2) or not X.live(h) then return end
 -- R7 §17.3.4: Sacrifice uses a nearby normal active wolf (~600 radius [П]), never ghost wolves!
 local sacRadius=600
 if own(h,m.sacrifice) and (m.sacrifice:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()<=sacRadius then return m.sacrifice end
 m.sacrifice=nil
 for _,u in ipairs(FindUnitsInRadius(h:GetTeamNumber(),h:GetAbsOrigin(),nil,sacRadius,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC,0,FIND_CLOSEST,false)) do
  if own(h,u) then m.sacrifice=u return u end
 end
end

function L.wolves(h,radius)
 local out={}
 if not X.live(h) then return out end
 local r=radius or FIND_UNITS_EVERYWHERE
 for _,u in ipairs(FindUnitsInRadius(h:GetTeamNumber(),h:GetAbsOrigin(),nil,r,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC,0,FIND_CLOSEST,false)) do
  if own(h,u) then out[#out+1]=u end
 end
 return out
end

function L.immortal(h)
 -- R7 §17.3.4: Howl Frenzy grants no death immunity; Gift 2 Wolf Sacrifice & Lich rescue stay allowed.
 return false
end

-- =========================================================================
-- R7 Innate: Shared Vampiric Utility Mark on Lycan's attacked enemy target
-- =========================================================================

if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_vampiric_mark","wc_second",LUA_MODIFIER_MOTION_NONE)
 LinkLuaModifier("modifier_wc_pounce_leap","winter/modifier_wc_pounce_leap",LUA_MODIFIER_MOTION_BOTH or 3)
 LinkLuaModifier("modifier_wc_lycan_feral_pounce","winter/modifier_wc_lycan_feral_pounce",LUA_MODIFIER_MOTION_NONE or 0)
 LinkLuaModifier("modifier_wc_lycan_feral_pounce_buff","winter/modifier_wc_lycan_feral_pounce",LUA_MODIFIER_MOTION_NONE or 0)
end
require("winter.modifier_wc_pounce_leap")
require("winter.modifier_wc_lycan_feral_pounce")

local function feralAbility(h)
 if not h or not h.FindAbilityByName then return nil end
 local p=h:FindAbilityByName("wc_lycan_pounce")
 if p and (not p.GetLevel or p:GetLevel()>0) and (not p.IsHidden or not p:IsHidden()) then
  local bd=p.GetSpecialValueFor and tonumber(p:GetSpecialValueFor("bonus_damage")) or nil
  if bd and bd>0 then return p end
 end
 local fi=h:FindAbilityByName("lycan_feral_impulse")
 if fi and (not fi.GetLevel or fi:GetLevel()>0) then return fi end
 return p or fi
end

modifier_wc_vampiric_mark=class({})
local VM=modifier_wc_vampiric_mark
function VM:IsHidden() return false end
function VM:IsDebuff() return true end
function VM:IsPurgable() return true end
function VM:GetTexture() return "lycan_feral_impulse" end
function VM:DeclareFunctions() return {MODIFIER_EVENT_ON_TAKEDAMAGE} end
function VM:OnTakeDamage(e)
 if not IsServer() or not e or self.healing then return end
 local parent=self:GetParent()
 local caster=self:GetCaster()
 local attacker=e.attacker
 local dmg=e.damage or 0
 if e.unit~=parent or dmg<=0 or not X.valid(parent) or not X.valid(caster) or not X.live(attacker) then return end
 if attacker==parent or attacker:GetTeamNumber()~=caster:GetTeamNumber() or parent:GetTeamNumber()==caster:GetTeamNumber() then return end
 -- Allied heroes and allied player-owned summons only (skip towers/buildings/wards/lane creeps).
 if (attacker.IsBuilding and attacker:IsBuilding()) or (attacker.IsWard and attacker:IsWard()) or (attacker.IsOther and attacker:IsOther()) then return end
 local hasTypeQuery=attacker.IsHero or attacker.IsSummoned or attacker.IsCreep or attacker.GetPlayerOwnerID
 if hasTypeQuery then
  local isHero=attacker.IsHero and attacker:IsHero()
  local isSummon=(attacker.IsSummoned and attacker:IsSummoned()) or (attacker.GetPlayerOwnerID and attacker:GetPlayerOwnerID()>=0)
  if not isHero and not isSummon then return end
 end
 -- Attack/physical damage only; reject spell-category damage even when inflictor is nil.
 local isAttack
 if DOTA_DAMAGE_CATEGORY_ATTACK~=nil and e.damage_category~=nil then
  isAttack=(e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK)
 else
  isAttack=(e.inflictor==nil) and (e.damage_type==nil or e.damage_type==DAMAGE_TYPE_PHYSICAL)
 end
 if not isAttack then return end
 local heal=dmg*(C.vampiricMarkPct or 0.10)
 if heal<=0 or not attacker.Heal then return end
 self.healing=true
 local ok,err=pcall(attacker.Heal,attacker,heal,self:GetAbility())
 self.healing=false
 if not ok then error(err,0) end
end

function L.onAttackLanded(m,target)
 if not m or not X.live(m.h) or not X.live(target) then return false end
 local h=m.h
 if target==h or target:GetTeamNumber()==h:GetTeamNumber() then return false end
 if h.IsIllusion and h:IsIllusion() then return false end
 if (target.IsBuilding and target:IsBuilding()) or (target.IsWard and target:IsWard()) or (target.IsOther and target:IsOther()) then return false end
 if target.IsOutOfGame and target:IsOutOfGame() then return false end
 local dur=C.vampiricMarkDuration or 1.5
 local ab=feralAbility(h)
 local existing=target.FindModifierByName and target:FindModifierByName("modifier_wc_vampiric_mark")
 if existing and existing.GetCaster and existing:GetCaster()==h and existing.SetDuration then
  existing:SetDuration(dur,true)
  return true
 end
 local mod=target.AddNewModifier and target:AddNewModifier(h,ab,"modifier_wc_vampiric_mark",{duration=dur})
 return mod~=nil
end

function L.save(m)
 local h=m.h
 if h:GetHealth()>1 or L.immortal(h) or h:HasModifier("modifier_wc_rescue") or h.wcSavedAt==X.now() then return end
 local u=L.wolf(m)
 if not u then return end
 u.wcSpent=true m.sacrifice=nil
 local p=u:GetAbsOrigin()
 X.pop("wolves",nil,nil,u)
 u:ForceKill(false)
 h:SetHealth(math.max(2,math.floor(h:GetMaxHealth()*C.heal)))
 h.wcSavedAt=X.now()
 X.pop("wolves",nil,nil,h) h:EmitSound("Hero_Lycan.SummonWolves")
 X.log("SACRIFICE",h,u,p,h:GetHealth(),u:IsAlive())
end

-- =========================================================================
-- Gift 4: Predator Pounce (Напрыгивание) + Phantom Rush-style Auto-Cast
-- =========================================================================

modifier_wc_pounce_rush=class({})
function modifier_wc_pounce_rush:IsPurgable() return true end
function modifier_wc_pounce_rush:GetTexture() return "lycan_feral_impulse" end
function modifier_wc_pounce_rush:DeclareFunctions() return {MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT} end
function modifier_wc_pounce_rush:GetModifierAttackSpeedBonus_Constant() return C.pounce.rushAsBonus end

local function pounceValidTarget(unit,target)
 if not X.live(unit) or not X.live(target) or unit==target then return false end
 if target.wcInside or target:IsOutOfGame() or target:IsInvulnerable() or target:IsAttackImmune() then return false end
 if target:GetTeamNumber()==unit:GetTeamNumber() then return false end
 return target.winterFoe or target:IsHero() or target:IsCreep()
end

-- R7 §17.3.4: Pounce bonus damage equals regular Feral Impulse bonus damage for the leaper (NOT doubling total damage!).
function L.computePounceDamage(ownerHero,leaper,target)
 local baseAtk=leaper.GetAverageTrueAttackDamage and leaper:GetAverageTrueAttackDamage(target) or 60
 local fi=feralAbility(ownerHero)
 local fiPct=(fi and fi:GetLevel()>0) and (fi:GetSpecialValueFor("bonus_damage") or 24) or 24
 if fiPct<=0 then fiPct=24 end
 fiPct=fiPct+sfStat(ownerHero,"lycan_7")+sfStat(ownerHero,"lycan_16")
 return math.max(1,math.floor(baseAtk*(fiPct/100)+0.5))
end

function L.canPounce(leaper,target,ownerHero,nowTime,opts)
 opts=opts or {}
 local pc=C.pounce
 if not pounceValidTarget(leaper,target) then return false,"invalid_target" end
 if leaper:IsStunned() or leaper:IsRooted() or leaper:IsHexed() or leaper:IsChanneling() then return false,"cc" end
 if leaper:HasModifier("modifier_wc_pounce_leap") or leaper:HasModifier("modifier_wc_flight") then return false,"already_leaping" end
 if leaper:IsCurrentlyHorizontalMotionControlled() or leaper:IsCurrentlyVerticalMotionControlled() then return false,"motion_controlled" end
 local t=nowTime or X.now()
 local cdUntil=leaper.wcPounceCdUntil or 0
 if t<cdUntil then return false,"cooldown" end
 if leaper==ownerHero and not opts.ignoreAbilityCd then
  local ab=ownerHero:FindAbilityByName("wc_lycan_pounce")
  if ab and ab:GetCooldownTimeRemaining()>0.05 then return false,"ability_cooldown" end
 end
 local d=(target:GetAbsOrigin()-leaper:GetAbsOrigin()):Length2D()
 local minR=opts.minRangeOverride or pc.minRange
 local maxR=opts.maxRangeOverride or (pc.maxRange+sfStat(ownerHero,"lycan_15"))
 if not opts.ignoreMinRange then
  local meleeGuard=(leaper.Script_GetAttackRange and leaper:Script_GetAttackRange() or 150)+55
  if d<math.max(minR,meleeGuard) then return false,"too_close" end
 end
 if d>maxR then return false,"too_far" end
 return true,nil,d
end

function L.isAutoPounceEnabled(h)
 if not X.valid(h) then return false end
 local a=h:FindAbilityByName("wc_lycan_pounce")
 if not a or a:IsHidden() or not a:IsActivated() then return false end
 if a.GetAutoCastState then return a:GetAutoCastState() end
 return h.wcPounceAuto~=false
end

function L.setAutoPounce(h,enabled)
 if not X.valid(h) then return false end
 local a=h:FindAbilityByName("wc_lycan_pounce")
 local want=enabled
 if want==nil then want=not L.isAutoPounceEnabled(h) end
 h.wcPounceAuto=want
 if a and a.GetAutoCastState and a.ToggleAutoCast then
  if a:GetAutoCastState()~=want then a:ToggleAutoCast() end
 end
 return want
end

function L.startPounce(ownerHero,leaper,target,ability,opts)
 opts=opts or {}
 local pc=C.pounce
 local tNow=X.now()
 local ok,reason,dist=L.canPounce(leaper,target,ownerHero,tNow,opts)
 if not ok then return false,reason end
 local isWolf=(leaper~=ownerHero)
 local cd=isWolf and pc.wolfCooldown or pc.cooldown
 leaper.wcPounceCdUntil=tNow+cd
 leaper.wcPounceLastOrderAt=tNow
 if not isWolf and X.valid(ability) and not opts.alreadyStartedCd then
  ability:StartCooldown(cd)
 end
 local startPos=leaper:GetAbsOrigin()
 local targetPos=target:GetAbsOrigin()
 local delta=targetPos-startPos
 delta.z=0
 local dir=delta:Length2D()>1 and delta:Normalized() or leaper:GetForwardVector()
 local travelDist=math.max(1,delta:Length2D()-pc.landingOffset)
 local duration=math.max(pc.minTime,math.min(pc.maxTime,travelDist/pc.speed))
 local arcH=isWolf and pc.wolfArcHeight or pc.arcHeight
 local lastGoal=X.safe(leaper,startPos,targetPos-dir*pc.landingOffset)
 local pounceToken=(leaper.wcPounceToken or 0)+1
 leaper.wcPounceToken=pounceToken
 local leapAct=isWolf and ACT_DOTA_RUN or (leaper:HasModifier("modifier_lycan_shapeshift") and ACT_DOTA_RUN or ACT_DOTA_CAST_ABILITY_4)
 local lock=leaper:AddNewModifier(ownerHero,ability,"modifier_wc_pounce_leap",{
  duration=duration+0.25,
  start_x=startPos.x,start_y=startPos.y,start_z=startPos.z,
  goal_x=lastGoal.x,goal_y=lastGoal.y,goal_z=lastGoal.z,
  leap_duration=duration,
  arc_height=arcH,
  landing_offset=pc.landingOffset,
  max_range=pc.maxRange+sfStat(ownerHero,"lycan_15"),
  token=pounceToken,
 })
 if not lock or (lock.IsNull and lock:IsNull()) then
  leaper.wcPounceCdUntil=0
  if not isWolf and X.valid(ability) and not opts.alreadyStartedCd and ability.EndCooldown then
   ability:EndCooldown()
  end
  return false,"lock_failed"
 end
 lock.wcTarget=target
 lock.wcLeapAct=leapAct
 lock.wcSafeFn=function(from,to) return X.safe(leaper,from,to) end
 lock.wcOnLand=function(arrived)
  if not arrived or not X.live(leaper) then return end
  if not X.live(target) or target:IsOutOfGame() or target:IsInvulnerable() then return end
  local landDist=(target:GetAbsOrigin()-leaper:GetAbsOrigin()):Length2D()
  if landDist>pc.landingHitRadius+pc.landingOffset then
   X.log("POUNCE_MISS",leaper,target,landDist)
   return
  end
  local face=target:GetAbsOrigin()-leaper:GetAbsOrigin()
  face.z=0
  if face:Length2D()>1 then leaper:SetForwardVector(face:Normalized()) end
  leaper:StartGesture(ACT_DOTA_ATTACK)
  leaper:AddNewModifier(ownerHero,ability,"modifier_wc_pounce_rush",{duration=pc.rushDuration})
  X.pop("wolves",nil,nil,target)
  leaper:EmitSound(isWolf and "Lycan_Wolf.Attack" or "Hero_Lycan.Attack")
  local dmg=L.computePounceDamage(ownerHero,leaper,target)
  local wasAlive=X.live(target)
  X.hurt(leaper,ability or feralAbility(ownerHero),target,dmg,true)
  local killed=wasAlive and not X.live(target)
  X.log("POUNCE_LAND",leaper,target,dmg,killed,isWolf)
  if killed then
   leaper.wcPounceCdUntil=0
   if not isWolf and X.valid(ability) then ability:EndCooldown() end
   X.log("POUNCE_KILL_RESET",leaper,target,isWolf)
  elseif X.live(target) and not leaper:HasModifier("modifier_wc_rage") then
   leaper:MoveToTargetToAttack(target)
  end
 end
 leaper:Stop()
 leaper:SetForwardVector(dir)
 leaper:StartGestureWithPlaybackRate(leapAct,math.max(0.8,math.min(2.4,0.55/duration)))
 X.pop("wolves",startPos,nil,nil)
 leaper:EmitSound(isWolf and "Lycan_Wolf.Attack" or (pc.pounceSound or "Hero_Lycan.PreAttack"))
 X.log("POUNCE_START",leaper,target,dist,duration,isWolf)
 return true,"ok"
end

function L.packPounce(ownerHero,target,ability)
 local pc=C.pounce
 local count=0
 local rangeBonus=sfStat(ownerHero,"lycan_15")
 for _,wolf in ipairs(L.wolves(ownerHero,pc.wolfAssistRange)) do
  local ok=L.startPounce(ownerHero,wolf,target,ability,{minRangeOverride=pc.minRange*0.75,maxRangeOverride=pc.maxRange+150+rangeBonus})
  if ok then count=count+1 end
 end
 return count
end

function L.onAttackOrder(unit,target)
 if not X.live(unit) or not X.live(target) then return false end
 local ownerHero=unit
 local isWolf=false
 if not unit:IsRealHero() then
  local pid=unit.GetPlayerOwnerID and unit:GetPlayerOwnerID() or -1
  if pid>=0 and PlayerResource then
   local h=PlayerResource:GetSelectedHeroEntity(pid)
   if X.live(h) and own(h,unit) then ownerHero=h isWolf=true else return false end
  else return false end
 end
 local m=ownerHero:FindModifierByName("modifier_winter_gifts")
 if not m or not m:has("lycan",4) then return false end
 if not L.isAutoPounceEnabled(ownerHero) then return false end
 local t=X.now()
 if t-(unit.wcPounceLastOrderAt or -100)<C.pounce.orderThrottle then return false end
 local ab=ownerHero:FindAbilityByName("wc_lycan_pounce")
 local ok=L.startPounce(ownerHero,unit,target,ab)
 if ok and not isWolf then
  L.packPounce(ownerHero,target,ab)
 end
 return ok
end

function L.tick(m)
 local h=m.h
 if not X.live(h) then return end
 if m:has("lycan",4) then
  local auraMod=h.FindModifierByName and h:FindModifierByName("modifier_wc_lycan_feral_pounce")
  if auraMod and auraMod.SetStackCount then
   local stacks=math.max(0,math.floor(sfStat(h,"lycan_7")*100+0.5))
   if (auraMod.GetStackCount and auraMod:GetStackCount() or 0)~=stacks then
    auraMod:SetStackCount(stacks)
   end
  end
 end
 if not m:has("lycan",4) then return end
 if not L.isAutoPounceEnabled(h) then return end
 local ab=h:FindAbilityByName("wc_lycan_pounce")
 if not ab or ab:IsHidden() then return end
 local t=X.now()
 -- Check Lycan if actively chasing an attack target
 local target=h:GetAttackTarget()
 if X.live(target) and not h:HasModifier("modifier_wc_pounce_leap") and t-(h.wcPounceLastOrderAt or -100)>=C.pounce.orderThrottle then
  if L.startPounce(h,h,target,ab) then
   L.packPounce(h,target,ab)
  end
 end
 -- Check wolves independently for their own attack targets
 for _,wolf in ipairs(L.wolves(h,C.pounce.wolfAssistRange+350)) do
  if not wolf:HasModifier("modifier_wc_pounce_leap") and t-(wolf.wcPounceLastOrderAt or -100)>=C.pounce.orderThrottle then
   local wt=wolf:GetAttackTarget()
   if X.live(wt) then
    L.startPounce(h,wolf,wt,ab)
   end
  end
 end
end

wc_lycan_pounce=class({})
function wc_lycan_pounce:GetIntrinsicModifierName() return "modifier_wc_lycan_feral_pounce" end
function wc_lycan_pounce:GetCastRange()
 local c=self.GetCaster and self:GetCaster() or nil
 return C.pounce.maxRange+sfStat(c,"lycan_15")
end
function wc_lycan_pounce:GetCooldown() return C.pounce.cooldown end
function wc_lycan_pounce:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if not u or (u.IsNull and u:IsNull()) or (u.IsAlive and not u:IsAlive()) then return UF_FAIL_CUSTOM end
 if u==h or (u.GetTeamNumber and h and h.GetTeamNumber and u:GetTeamNumber()==h:GetTeamNumber()) then return UF_FAIL_FRIENDLY end
 if u.wcInside or (u.IsOutOfGame and u:IsOutOfGame()) then return UF_FAIL_CUSTOM end
 if u.IsInvulnerable and u:IsInvulnerable() then return UF_FAIL_CUSTOM end
 if u.IsAttackImmune and u:IsAttackImmune() then return UF_FAIL_CUSTOM end
 if (u.IsMagicImmune and u:IsMagicImmune()) or (u.IsDebuffImmune and u:IsDebuffImmune()) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function wc_lycan_pounce:OnSpellStart()
 if not IsServer() then return end
 local h=self:GetCaster()
 local u=self:GetCursorTarget()
 if not X.live(h) or not X.live(u) then self:EndCooldown() return end
 local ok=L.startPounce(h,h,u,self,{ignoreMinRange=true,ignoreAbilityCd=true,alreadyStartedCd=true})
 if not ok then
  self:EndCooldown()
  return
 end
 L.packPounce(h,u,self)
end

-- =========================================================================
-- Gift 1: Frenzy (Бешенство) — Fixed ally/enemy targeting & attack animation sync
-- =========================================================================

local function candidate(h,u)
 return X.live(u) and h~=u and not u.wcInside and not u:IsOutOfGame() and not u:IsInvulnerable()
  and (u.winterFoe or u:IsRealHero()) and not u:IsAttackImmune()
end

function L.selectRageTarget(h,units,currentTarget,searchRadius,closeRadius)
 local closeR=closeRadius or C.rageCloseRange
 local maxR=searchRadius or C.search
 local closePool,farPool={},{}
 local hPos=h:GetAbsOrigin()
 for _,u in ipairs(units or {}) do
  if candidate(h,u) then
   local d=(u:GetAbsOrigin()-hPos):Length2D()
   if d<=maxR then
    if d<=closeR then closePool[#closePool+1]=u else farPool[#farPool+1]=u end
   end
  end
 end
 local pool=#closePool>0 and closePool or farPool
 if #pool==0 then return nil end
 if #pool==1 then return pool[1] end
 -- Avoid getting stuck forever on the same allied target when other valid targets exist
 if X.valid(currentTarget) and currentTarget:GetTeamNumber()==h:GetTeamNumber() then
  local alt={}
  for _,u in ipairs(pool) do if u~=currentTarget then alt[#alt+1]=u end end
  if #alt>0 then return alt[RandomInt(1,#alt)] end
 end
 return pool[RandomInt(1,#pool)]
end

modifier_wc_rage=class({})
local R=modifier_wc_rage
function R:IsPurgable() return false end
function R:GetTexture() return "troll_warlord_battle_trance" end
function R:GetEffectName() return X.fx.rage end
function R:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
-- R7 §17.3.4: Frenzy moved from Shapeshift to Howl (applies to Lycan + active wolves for Howl duration, no MinHealth=1).
function L.onHowl(m,a)
 local hasGift=m and ((m.has and m:has("lycan",1)) or (not m.has and m.on and m.on[1]==1))
 if not hasGift or not X.live(m.h) then return end
 local h=m.h
 local dur=math.max(0.1,math.max(4,a and a:GetSpecialValueFor("howl_duration") or 6)+sfStat(h,"lycan_6"))
 h:AddNewModifier(h,a,"modifier_wc_rage",{duration=dur})
 for _,w in ipairs(L.wolves(h,2000)) do
  w:AddNewModifier(h,a,"modifier_wc_rage",{duration=dur})
 end
 X.log("HOWL_FRENZY",h,nil,dur)
end

function R:DeclareFunctions() return {MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,MODIFIER_EVENT_ON_ATTACK_LANDED} end
function R:GetModifierPreAttack_BonusDamage()
 local c=self.GetCaster and self:GetCaster() or nil
 return C.damage*(1+sfStat(c,"lycan_12")/100)
end
function R:GetModifierAttackSpeedBonus_Constant() return 80 end
function R:CheckState() return {[MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_TAUNTED]=true} end
function R:OnCreated(k)
 if not IsServer() then return end
 self.epoch=X.epoch
 self.swing=nil self.target=nil self.retargetAt=0
 self.lastOrderAt=0 self.lastOrderTarget=nil
 local h=self:GetParent()
 h:Stop() h:EmitSound("Hero_TrollWarlord.BattleTrance.Cast")
 X.pop("ragecast",nil,nil,h)
 self:StartIntervalThink(.05)
 X.log("RAGE",self:GetCaster(),h)
end
function R:OnDestroy()
 if not IsServer() then return end
 local h=self:GetParent()
 if X.valid(h) then
  h.wcRageUntil=X.now()+C.immune
  if h.SetForceAttackTarget then h:SetForceAttackTarget(nil) end
  h:FadeGesture(ACT_DOTA_ATTACK)
  if X.live(h) then h:Stop() end
 end
 self.swing=nil
 X.log("RAGE_END",self:GetCaster(),h)
end
function R:spread(u)
 local h=self:GetParent()
 if not candidate(h,u) or BossImmunity.isBoss(u) or u:HasModifier("modifier_wc_rage") or (u.wcRageUntil or -100)>X.now() then return end
 if RollPercentage(C.spread) and X.valid(self:GetCaster()) then
  u:AddNewModifier(self:GetCaster(),self:GetAbility(),"modifier_wc_rage",{duration=C.infected,origin=0})
  X.log("INFECT",h,u)
 end
end
function R:OnAttackLanded(e)
 if IsServer() and e.attacker==self:GetParent() then self:spread(e.target) end
end

function R:cancelSwing(h)
 if self.swing then
  self.swing=nil
  if X.valid(h) then h:FadeGesture(ACT_DOTA_ATTACK) end
 end
end

function R:Drive()
 local h=self:GetParent()
 local t=X.now()
 if self.epoch~=X.epoch or not X.valid(self:GetCaster()) or self:GetCaster().wcGone then self:Destroy() return end
 if h:IsStunned() or h:IsOutOfGame() or h:IsHexed() or h:HasModifier("modifier_wc_pounce_leap") or h:HasModifier("modifier_wc_flight") then
  self:cancelSwing(h)
  return
 end

 -- Resolve in-progress synchronized ally attack swing before issuing any movement/retarget orders
 if self.swing then
  local sw=self.swing
  if not candidate(h,sw.target) or h:IsDisarmed() then
   self:cancelSwing(h)
  else
   if not sw.hit and t>=sw.hitAt then
    sw.hit=true
    local u=sw.target
    local reach=h:Script_GetAttackRange()+C.rageAllyHitLeeway
    if (u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()<=reach then
     local dmg=h:GetAverageTrueAttackDamage(u)
     local function strike()
      if not X.valid(self) or not X.live(h) or not candidate(h,u) then return end
      X.pop("ragecast",nil,nil,u)
      u:EmitSound("Hero_Lycan.Attack")
      X.hurt(h,self:GetAbility(),u,dmg,true)
      self:spread(u)
     end
     if h:IsRangedAttacker() then
      local fx=X.particle("ragecast",h:GetAbsOrigin())
      local start=X.now() local from=h:GetAbsOrigin()
      local d=(from-u:GetAbsOrigin()):Length2D()/math.max(500,h:GetProjectileSpeed())
      X.timer(h,0,function()
       if not X.live(u) then return end
       local f=math.min(1,(X.now()-start)/math.max(.04,d))
       ParticleManager:SetParticleControl(fx,0,from+(u:GetAbsOrigin()-from)*f+Vector(0,0,80))
       if f<1 then return .025 end
       strike()
      end,function() X.cut(fx) end)
     else
      strike()
     end
    end
   end
   if t<sw.endAt then return end
   self.swing=nil
  end
 end

 local needPick=not candidate(h,self.target)
 if not needPick then
  local curDist=(self.target:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()
  if curDist>C.search+150 then needPick=true
  elseif t>=(self.retargetAt or 0) then needPick=true end
 end
 if needPick then
  h:SetForceAttackTarget(nil)
  local units=X.all(h,h:GetAbsOrigin(),C.search,true)
  local chosen=L.selectRageTarget(h,units,self.target,C.search,C.rageCloseRange)
  if not chosen then self.target=nil return end
  if chosen~=self.target then
   self.target=chosen
   self.lastOrderTarget=nil
   X.log("RAGE_TARGET",h,self.target)
  end
  self.retargetAt=t+C.rageRetargetInterval
 end

 local u=self.target
 if not candidate(h,u) then return end

 -- Enemy target: use native Dota 2 attack cycle via ForceAttackTarget without order spam
 if u:GetTeamNumber()~=h:GetTeamNumber() then
  h:SetForceAttackTarget(u)
  if self.lastOrderTarget~=u or (t-(self.lastOrderAt or 0))>=C.rageEnemyOrderGap then
   if h:GetAttackTarget()~=u then
    h:MoveToTargetToAttack(u)
   end
   self.lastOrderTarget=u
   self.lastOrderAt=t
  end
  return
 end

 -- Allied target (approved feature): chase smoothly with throttled move orders, then run synced attack-point swing
 h:SetForceAttackTarget(nil)
 local p=u:GetAbsOrigin()
 local dist=(p-h:GetAbsOrigin()):Length2D()
 local atkRange=h:Script_GetAttackRange()+35
 if dist>atkRange then
  if (t-(self.lastOrderAt or 0))>=C.rageMoveOrderGap or self.lastOrderTarget~=u then
   h:MoveToPosition(p)
   self.lastOrderAt=t
   self.lastOrderTarget=u
  end
  return
 end
 if h:IsDisarmed() or t<(self.next or -100) then return end
 local spa=math.max(.25,h:GetSecondsPerAttack(false))
 local bat=math.max(.5,h:GetBaseAttackTime())
 local rawPoint=(h.GetAttackAnimationPoint and h:GetAttackAnimationPoint()) or .33
 local animPoint=math.max(.12,math.min(spa*.48,rawPoint*(spa/bat)))
 local rate=math.min(3.5,math.max(.85,bat/spa))
 self.next=t+spa
 self.swing={target=u,hitAt=t+animPoint,endAt=t+spa,hit=false}
 h:Stop()
 h:FaceTowards(p)
 h:StartGestureWithPlaybackRate(ACT_DOTA_ATTACK,rate)
end

function L.activate(m,manual)
 local hasGift=m and ((m.has and m:has("lycan",1)) or (not m.has and m.on and m.on[1]==1))
 if not hasGift or manual~=C.manual or not X.live(m.h) then return end
 local h=m.h
 if h:HasModifier("modifier_wc_rage") or X.now()<(m.rageAt or -100) then return end
 m.rageAt=X.now()+C.cooldown
 L.onHowl(m,h.FindAbilityByName and h:FindAbilityByName("lycan_howl") or nil)
end

local function removeMod(u,name)
 if not X.valid(u) then return end
 if u.RemoveModifierByName then
  u:RemoveModifierByName(name)
 elseif u.FindModifierByName then
  local mod=u:FindModifierByName(name)
  if mod and mod.Destroy then mod:Destroy() end
 end
end

function L.cleanup(m)
 if not m then return end
 local h=m.h
 m.sacrifice=nil
 m.rageAt=nil
 if m.ghosts then
  for i=#m.ghosts,1,-1 do
   X.remove(m.ghosts[i])
   m.ghosts[i]=nil
  end
  m.ghosts=nil
 end
 m.wolfCount=nil
 if not X.valid(h) then return end
 local mods={"modifier_wc_rage","modifier_wc_pounce_leap","modifier_wc_pounce_rush","modifier_wc_packwolf"}
 h.wcPounceToken=(h.wcPounceToken or 0)+1
 for _,name in ipairs(mods) do removeMod(h,name) end
 local auraMod=h.FindModifierByName and h:FindModifierByName("modifier_wc_lycan_feral_pounce")
 if auraMod and auraMod.SetStackCount and (auraMod.GetStackCount and auraMod:GetStackCount() or 0)~=0 then
  auraMod:SetStackCount(0)
 end
 h.wcPounceCdUntil=nil
 h.wcPounceLastOrderAt=nil
 h.wcRageOrder=nil
 h.wcRageUntil=nil
 h.wcSavedAt=nil
 if h.SetForceAttackTarget then h:SetForceAttackTarget(nil) end
 if FindUnitsInRadius and FIND_UNITS_EVERYWHERE and DOTA_UNIT_TARGET_TEAM_FRIENDLY and DOTA_UNIT_TARGET_BASIC and FIND_CLOSEST
  and h.GetTeamNumber and h.GetAbsOrigin and h.GetPlayerOwnerID then
  local list=FindUnitsInRadius(h:GetTeamNumber(),h:GetAbsOrigin(),nil,FIND_UNITS_EVERYWHERE,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC,0,FIND_CLOSEST,false)
  for _,u in ipairs(list or {}) do
   if own(h,u) then
    u.wcPounceToken=(u.wcPounceToken or 0)+1
    for _,name in ipairs(mods) do removeMod(u,name) end
    u.wcPounceCdUntil=nil
    u.wcPounceLastOrderAt=nil
    u.wcRageOrder=nil
    u.wcRageUntil=nil
    if u.SetForceAttackTarget then u:SetForceAttackTarget(nil) end
   elseif u.wcGhost and u.GetTeamNumber and u:GetTeamNumber()==h:GetTeamNumber()
    and u.GetPlayerOwnerID and u:GetPlayerOwnerID()==h:GetPlayerOwnerID() then
    X.remove(u)
   end
  end
 end
end

function R:OnIntervalThink()
 local h=self:GetParent()
 h.wcRageOrder=true
 local ok,msg=pcall(self.Drive,self)
 if X.valid(h) then h.wcRageOrder=nil end
 if not ok then
  print("[WC] ERROR rage "..tostring(msg))
  if X.valid(self) then self:Destroy() end
 end
end

return L
