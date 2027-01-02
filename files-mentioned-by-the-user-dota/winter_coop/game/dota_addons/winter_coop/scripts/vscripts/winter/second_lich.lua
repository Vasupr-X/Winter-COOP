local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=require("winter.second_cfg").lich
local L={}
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
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_lich_orbit","winter/modifier_wc_lich_orbit",LUA_MODIFIER_MOTION_HORIZONTAL or 1)
end
-- Complete composite Valve Chain Frost orb & target marker (auto-precached via pack_common pairs(X.fx)).
-- vpk_paths.txt:91231 (lich_chain_frost.vpcf) & :91256 (lich_chain_frost_frostbound_marker.vpcf).
-- Exact world-origin CP layout UNVERIFIED_L3 (requires Particle Editor / live L3 check).
X.fx.orb=X.fx.orb or "particles/units/heroes/hero_lich/lich_chain_frost.vpcf"
X.fx.orbTargetMarker=X.fx.orbTargetMarker or "particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker.vpcf"
local function checkVitalManaAfford(h,ab)
 if not IsServer() or not X.valid(h) or not h.HasModifier or not h:HasModifier("modifier_wc_blue") then return true,0 end
 local okR,R=pcall(require,"winter.roster")
 local lichMod=okR and R and R.modules and R.modules.lich or nil
 if lichMod and type(lichMod.canAffordAbility)=="function" then
  return lichMod.canAffordAbility(h,ab,h.GetPlayerOwnerID and h:GetPlayerOwnerID())
 end
 local okC,ccfg=pcall(require,"winter.complex_cfg")
 local abName=(X.valid(ab) and ab.GetAbilityName and ab:GetAbilityName()) or ""
 if abName=="wc_orbit" and h:HasModifier("modifier_wc_orbit") and not (h.wcOrbit and h.wcOrbit.initialChargePending) then return true,0 end
 local isUlt=(abName=="lich_chain_frost" or abName=="wc_orbit")
 if not isUlt and X.valid(ab) and ab.GetAbilityType then
  local ultType=rawget(_G,"ABILITY_TYPE_ULTIMATE") or 1
  local okT,t=pcall(ab.GetAbilityType,ab)
  if okT and t==ultType then isUlt=true end
 end
 local lichCfg=okC and ccfg and ccfg.lich or nil
 local frac=isUlt and ((lichCfg and lichCfg.ultCost) or 0.25) or ((lichCfg and lichCfg.cost) or 0.15)
 local curHp=math.max(0,math.floor((tonumber(h.GetHealth and h:GetHealth()) or 0)+0.5))
 local cost=math.floor(curHp*frac+0.5)
 return curHp>=cost,cost
end
local function emitVitalManaError(h,cost)
 local pid=h and h.GetPlayerOwnerID and h:GetPlayerOwnerID()
 if pid==nil or pid<0 then return end
 local hp=math.floor(tonumber(h.GetHealth and h:GetHealth()) or 0)
 pcall(function()
  if CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer and PlayerResource and PlayerResource.GetPlayer then
   local pl=PlayerResource:GetPlayer(pid)
   if pl then
    CustomGameEventManager:Send_ServerToPlayer(pl,"wc_ui_feedback",{
     category="vital_mana",
     ok=0,
     reason="not_enough_vital_mana",
     message="Недостаточно маны ("..hp.." / "..tostring(cost)..")",
    })
   end
  end
 end)
end
local function cutFxField(s,field)
 local id=s and s[field]
 if id then
  s[field]=nil
  X.cut(id)
 end
end
local function clearOrbitFx(s)
 if not s then return end
 cutFxField(s,"orbFx")
 cutFxField(s,"targetMarker")
 s.prevWorld=nil
end
local function spawnOrbitFx(h,s,target)
 clearOrbitFx(s)
 local world=h:GetAbsOrigin()+Vector(0,0,110)
 -- UNVERIFIED_L3: PATTACH_WORLDORIGIN CP0=world, CP1=world, CP2=Vector(900,0,0), CP3=world for composite lich_chain_frost.vpcf.
 s.orbFx=X.particle("orb",world)
 if s.orbFx then
  ParticleManager:SetParticleControl(s.orbFx,0,world)
  ParticleManager:SetParticleControl(s.orbFx,1,world)
  ParticleManager:SetParticleControl(s.orbFx,2,Vector(900,0,0))
  ParticleManager:SetParticleControl(s.orbFx,3,world)
 end
 if X.live(target) then
  s.targetMarker=X.particle("orbTargetMarker",nil,nil,target)
  if s.targetMarker and ParticleManager then
   local tPos=target.GetAbsOrigin and target:GetAbsOrigin() or world
   if ParticleManager.SetParticleControlEnt then
    local ptAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
    ParticleManager:SetParticleControlEnt(s.targetMarker,1,target,ptAttach,"attach_hitloc",tPos,true)
   elseif ParticleManager.SetParticleControl and tPos then
    ParticleManager:SetParticleControl(s.targetMarker,1,tPos)
   end
   if ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(s.targetMarker,2,Vector(1,0,0))
   end
  end
 end
 s.prevWorld=world
end
local function updateOrbitFx(s,p,h)
 local world=p+Vector(0,0,110)
 local prev=s.prevWorld or (h:GetAbsOrigin()+Vector(0,0,110))
 local delta=world-prev
 if s.orbFx then
  ParticleManager:SetParticleControl(s.orbFx,0,world)
  ParticleManager:SetParticleControl(s.orbFx,1,world)
  ParticleManager:SetParticleControl(s.orbFx,2,Vector(900,0,0))
  ParticleManager:SetParticleControl(s.orbFx,3,world)
  if delta:Length2D()>1e-3 and ParticleManager.SetParticleControlForward then
   ParticleManager:SetParticleControlForward(s.orbFx,0,delta:Normalized())
  end
 end
 s.prevWorld=world
end
local function legal(h,u)
 return X.live(h) and X.live(u) and not u.wcInside and u~=h and (u.winterFoe or (u:IsRealHero() and u:GetTeamNumber()==h:GetTeamNumber()))
end
local function canSettleClearSpace(u,interrupted)
 if interrupted or not X.live(u) or u.wcGone then return false end
 if u.HasModifier and (u:HasModifier("modifier_pudge_meat_hook") or u:HasModifier("modifier_wc_flight")) then return false end
 if u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled() then return false end
 if u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled() then return false end
 return true
end
wc_snow=class({})
function wc_snow:GetCooldown(l)
 local h=self:GetCaster()
 local o=h and h.FindAbilityByName and h:FindAbilityByName("lich_frost_nova")
 local base=(o and type(o.GetCooldown)=="function" and o:GetCooldown(l))
  or (self.BaseClass and type(self.BaseClass.GetCooldown)=="function" and self.BaseClass.GetCooldown(self,l))
  or 7
 if base<=0 then return 0 end
 return math.max(0.1,base+sfStat(h,"lich_3"))
end
function wc_snow:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if not X.valid(u) or u==h then return UF_FAIL_CUSTOM end
 if IsServer() and (not legal(h,u) or BossImmunity.isBoss(u) or (u.captain and not C.allowCaptain)) then return UF_FAIL_CUSTOM end
 if IsServer() then
  local okA=checkVitalManaAfford(h,self)
  if not okA then return UF_FAIL_CUSTOM end
 end
 return UF_SUCCESS
end
function wc_snow:GetCustomCastErrorTarget(u)
 local h=self:GetCaster()
 if X.valid(u) and BossImmunity.isBoss(u) then return "Нельзя выбрать босса" end
 if X.valid(u) and u.captain and not C.allowCaptain then return "Нельзя выбрать капитана" end
 if IsServer() then
  local okA,cost=checkVitalManaAfford(h,self)
  if not okA then return "Недостаточно маны ("..math.floor(tonumber(h:GetHealth()) or 0).."/"..tostring(cost)..")" end
 end
 return "Недопустимая цель"
end
function wc_snow:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 if IsServer() then
  local okA,cost=checkVitalManaAfford(h,self)
  if not okA then
   self:EndCooldown()
   emitVitalManaError(h,cost)
   X.log("SNOW_REJECT",h,u,"vital_mana")
   return
  end
 end
 local o=h:FindAbilityByName("lich_frost_nova")
 local point=h.wcVector h.wcVector=nil
 if not h.wcVectorAt or X.now()-h.wcVectorAt>3 then point=nil end
 if not point and X.live(u) then
  local q=self:GetCursorPosition()
  if (q-u:GetAbsOrigin()):Length2D()>8 then point=q end
 end
 X.log("VECTOR_CAST",h,u,point)
 if not legal(h,u) then return end
 local function refundRejectedCast(ab,hero)
  ab:EndCooldown()
  local blue=hero.FindModifierByName and hero:FindModifierByName("modifier_wc_blue")
  if blue then
   local rec=blue._lastCast
   local nowT=X.now()
   if rec and rec.ability==ab and math.abs(nowT-(rec.at or -999))<=0.25 then
    blue._lastCast=nil
    if rec.swConsumed then
     -- Restore Second Wind without granting ANY free Vital Mana!
     local okCG,CG=pcall(require,"winter.common_gifts")
     if okCG and CG and CG.playerState and rec.pid~=nil and CG.playerState[rec.pid] then
      CG.playerState[rec.pid].nextFree=rec.swPrevNextFree
     end
     if blue.SetSecondWindFree then blue:SetSecondWindFree(true) end
     return
    end
    local refund=tonumber(rec.spent) or 0
    if refund>0 and blue.RefundVitalMana then
     -- Credit Vital Mana & engine HP/Mana directly under _syncing=true (bypassing GiveMana/OnManaGained/SoulRing/Tether).
     blue:RefundVitalMana(refund)
    end
    return
   end
   -- Reverse-order fallback (OnSpellStart before OnAbilityExecuted): restore ONLY engine mana (never mutate _vital!).
   ab._wcRejectedAt=nowT
   local curM=(hero.GetMana and tonumber(hero:GetMana())) or 0
   local drop=math.max(0,(blue._syncedMana or curM)-curM)
   if drop>0 and blue.RestoreEngineManaOnly then
    blue:RestoreEngineManaOnly(drop)
   end
   return
  end
  local mc=ab.GetManaCost and ab:GetManaCost(math.max(0,(ab.GetLevel and ab:GetLevel() or 1)-1)) or 0
  if mc>0 and hero.GiveMana then hero:GiveMana(mc) end
 end
 if BossImmunity.isBoss(u) or (u.captain and not C.allowCaptain) then
  refundRejectedCast(self,h)
  X.log("SNOW_REJECT",h,u,BossImmunity.isBoss(u) and "boss" or "captain")
  return
 end
 local p=u:GetAbsOrigin()
 if not point or (point-p):Length2D()<1 then
  refundRejectedCast(self,h)
  print("[WC] ERROR missing vector order") return
 end
 local d=point-p d.z=0 d=d:Normalized()
 local q=X.safe(u,p,p+d*(C.distance+sfStat(h,"lich_4")))
 local len=(q-p):Length2D()
 local held={}
 local function grab(v)
  if held[v] or not v.winterFoe or BossImmunity.isBoss(v) or v.wcInside or (v.captain and not C.allowCaptain) then return end
  local m=X.lock(h,self,v,len/C.speed+.5)
  if not m then return end
  held[v]=m v:AddNoDraw()
  require("winter.wardrobe").hide(v,true)
  X.log("SNOW_GRAB",h,v)
 end
 grab(u)
 if not held[u] then return end
 local ball=CreateUnitByName("npc_wc_ball",p,false,nil,nil,h:GetTeamNumber())
 local fx=X.particle("snowroll",p,C.radius)
 local start=X.now()
 local pos=p
 local hit=false
 X.timer(h,0,function()
  if not X.live(u) or not X.valid(held[u]) then return end
  local s=math.min(len,(X.now()-start)*C.speed)
  local nextPos=GetGroundPosition(p+d*s,h)
  if GridNav:IsBlocked(nextPos) or not GridNav:IsTraversable(nextPos) then hit=true return end
  pos=nextPos
  if X.valid(ball) then
   ball:SetAbsOrigin(pos+Vector(0,0,85))
   ball:SetAngles(s*.65,VectorToAngles(d).y,0)
  end
  if fx and ParticleManager and ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx,0,pos) end
  for _,v in ipairs(X.all(h,pos,C.radius)) do grab(v) end
  for v,m in pairs(held) do if X.live(v) and X.valid(m) then v:SetAbsOrigin(pos) end end
  if s<len then return .02 end
  hit=true
 end,function()
  X.cut(fx) X.remove(ball)
  if X.valid(u) then u:StopSound("Hero_Tusk.Snowball.Loop") end
  local count=0
  for v,m in pairs(held) do
   if X.valid(v) then
    v:RemoveNoDraw() require("winter.wardrobe").hide(v,false)
    local angle=count*2.4 count=count+1
    v:SetAbsOrigin(pos+Vector(math.cos(angle),math.sin(angle),0)*math.min(135,count*18))
    X.release(v,m)
   end
  end
  if hit then
   X.pop("snowend",pos,C.radius) X.pop("nova",pos,C.radius)
   EmitSoundOnLocationWithCaster(pos,"Hero_Tusk.Snowball.ProjectileHit",h)
   X.area(h,self,pos,C.radius,C.damage+(o and o:GetSpecialValueFor("aoe_damage") or 0)+sfStat(h,"lich_1"),C.stun)
  end
  X.log("SNOW_RELEASE",h,nil,count,pos,hit)
 end)
 if X.valid(ball) then ball:AddNewModifier(h,self,"modifier_wc_sticky_visual",{}) end
 u:EmitSound("Hero_Tusk.Snowball.Cast") u:EmitSound("Hero_Tusk.Snowball.Loop")
end
modifier_wc_orbit=class({})
function modifier_wc_orbit:IsPurgable() return false end
function modifier_wc_orbit:GetTexture() return "lich_chain_frost" end
function modifier_wc_orbit:DeclareFunctions() return {MODIFIER_PROPERTY_MODEL_CHANGE} end
function modifier_wc_orbit:GetModifierModelChange() return "models/heroes/tiny/tiny_01/tiny_empty.vmdl" end
function modifier_wc_orbit:CheckState()
 return {[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_INVULNERABLE]=C.invulnerable}
end
modifier_wc_satellite=class({})
local A=modifier_wc_satellite
function A:IsPurgable() return false end
function A:GetTexture() return "lich_chain_frost" end
function A:DeclareFunctions() return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function A:friend() return X.valid(self:GetCaster()) and self:GetCaster():GetTeamNumber()==self:GetParent():GetTeamNumber() end
function A:GetModifierIncomingDamage_Percentage() if self:friend() then return -(C.resist+sfStat(self:GetCaster(),"lich_15")) end end
function A:GetModifierMoveSpeedBonus_Percentage() if not self:friend() then return -C.slow end end
function A:GetModifierAttackSpeedBonus_Constant() if not self:friend() then return -C.slow end end
wc_orbit=class({})
local ORBIT_KV_CD={100,80,60}
local ORBIT_KV_MANA={180,300,420}
local ORBIT_KV_RANGE=750
local function orbitKvAt(tbl,l)
 local idx=math.floor(tonumber(l) or 0)+1
 if idx<1 then idx=1 elseif idx>#tbl then idx=#tbl end
 return tbl[idx]
end
local function orbitLevelArg(ab,l)
 if type(l)=="number" and l>=0 then return l end
 return math.max(0,(tonumber(ab and ab.GetLevel and ab:GetLevel()) or 1)-1)
end
function wc_orbit:GetCooldown(l)
 local h=self:GetCaster()
 local o=h and h.FindAbilityByName and h:FindAbilityByName("lich_chain_frost") or nil
 local lvl=orbitLevelArg(self,l)
 local base
 if (not IsServer or IsServer()) and o and type(o.GetCooldown)=="function" then
  base=o:GetCooldown(l)
 elseif self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,l)
 end
 if type(base)~="number" then base=orbitKvAt(ORBIT_KV_CD,lvl) end
 if base<=0 then return 0 end
 return math.max(0.1,base+sfStat(h,"lich_14"))
end
function wc_orbit:GetManaCost(l)
 local h=self:GetCaster()
 if h and h.HasModifier and h:HasModifier("modifier_wc_orbit") then return C.repeatMana end
 local o=h and h.FindAbilityByName and h:FindAbilityByName("lich_chain_frost") or nil
 local lvl=orbitLevelArg(self,l)
 local mc
 if (not IsServer or IsServer()) and o and type(o.GetManaCost)=="function" then
  mc=o:GetManaCost(l)
 elseif self.BaseClass and type(self.BaseClass.GetManaCost)=="function" then
  mc=self.BaseClass.GetManaCost(self,l)
 end
 if type(mc)=="number" then return mc end
 -- Client VM C_DOTABaseAbility proxy lacks GetManaCost; fall back to wc_orbit KV ("180 300 420").
 return orbitKvAt(ORBIT_KV_MANA,lvl)
end
function wc_orbit:GetCastRange(p,u)
 local h=self:GetCaster()
 if h and h.HasModifier and h:HasModifier("modifier_wc_orbit") then return C.range+sfStat(h,"lich_13") end
 local o=h and h.FindAbilityByName and h:FindAbilityByName("lich_chain_frost") or nil
 local cr
 if (not IsServer or IsServer()) and o and type(o.GetCastRange)=="function" then
  cr=o:GetCastRange(p,u)
 elseif self.BaseClass and type(self.BaseClass.GetCastRange)=="function" then
  cr=self.BaseClass.GetCastRange(self,p,u)
 end
 if type(cr)=="number" and cr>0 then return cr end
 -- Client VM C_DOTABaseAbility proxy lacks GetCastRange; fall back to wc_orbit KV ("750").
 return ORBIT_KV_RANGE
end
function wc_orbit:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if not X.valid(h) or not X.valid(u) or u==h or (u:GetTeamNumber()==h:GetTeamNumber() and not u:IsRealHero()) then return UF_FAIL_CUSTOM end
 if IsServer() and (not legal(h,u) or (h.wcOrbit and (not h.wcOrbit.arrived or h.wcOrbit.target==u))) then return UF_FAIL_CUSTOM end
 if IsServer() and not h.wcOrbit and (not self.GetAbilityName or self:GetAbilityName()=="wc_orbit") then
  local okA=checkVitalManaAfford(h,self)
  if not okA then return UF_FAIL_CUSTOM end
 end
 return UF_SUCCESS
end
function wc_orbit:GetCustomCastErrorTarget()
 local h=self:GetCaster()
 if IsServer() and X.valid(h) and not h.wcOrbit and (not self.GetAbilityName or self:GetAbilityName()=="wc_orbit") then
  local okA,cost=checkVitalManaAfford(h,self)
  if not okA then return "Недостаточно маны ("..math.floor(tonumber(h:GetHealth()) or 0).."/"..tostring(cost)..")" end
 end
 return "Выберите другую цель после прилёта"
end
wc_jump=class({})
wc_exit=class({})
wc_jump.CastFilterResultTarget=wc_orbit.CastFilterResultTarget
wc_jump.GetCustomCastErrorTarget=wc_orbit.GetCustomCastErrorTarget
function wc_jump:GetCastRange() return C.range+sfStat(self:GetCaster(),"lich_13") end
function wc_exit:OnSpellStart() L.finish(self:GetCaster()) end
local function detach(s)
 if X.valid(s.buff) then s.buff:Destroy() end
 s.buff=nil
 cutFxField(s,"targetMarker")
end
local function panel(h,s)
 s.saved={}
 for i=0,5 do
  local a=h:GetAbilityByIndex(i)
  if a then s.saved[i]={a=a,hidden=a:IsHidden(),active=a:IsActivated()} end
 end
 for i,name in ipairs({"wc_jump","wc_exit"}) do
  local a=h:FindAbilityByName(name) or h:AddAbility(name)
  assert(a and s.saved[i-1],"temporary ability")
  a:SetLevel(1)
  h:SwapAbilities(s.saved[i-1].a:GetAbilityName(),name,false,true)
  s.saved[i-1].replacement=name
  a:SetHidden(false)
 end
 for _,slot in pairs(s.saved) do slot.a:SetHidden(true) slot.a:SetActivated(false) end
 s.jump=h:FindAbilityByName("wc_jump")
 s.jump:SetActivated(false)
end
function L.finish(h,reason)
 local s=h.wcOrbit
 if not s then return end
 h.wcOrbit=nil
 local wasInterrupted=(reason=="interrupted" or reason=="motion_controller_rejected" or s.stopReason=="interrupted")
 if X.valid(s.motionMod) then
  if s.motionMod._interrupted then wasInterrupted=true end
  if not s.motionMod._stopped then
   s.motionMod._stopped=true
   s.motionMod:Destroy()
  end
 end
 s.motionMod=nil
 detach(s)
 clearOrbitFx(s)
 h:RemoveModifierByName("modifier_wc_lich_orbit")
 h:RemoveModifierByName("modifier_wc_orbit")
 h:StopSound("Hero_Lich.ChainFrostLoop")
 h:RemoveNoDraw()
 require("winter.wardrobe").hide(h,false)
 for _,slot in pairs(s.saved or {}) do
  if X.valid(slot.a) then
   if slot.replacement then
    h:SwapAbilities(slot.a:GetAbilityName(),slot.replacement,slot.active,false)
    local rep=h:FindAbilityByName(slot.replacement)
    if rep then rep:SetHidden(true) end
   end
   slot.a:SetHidden(slot.hidden) slot.a:SetActivated(slot.active)
  end
 end
 if canSettleClearSpace(h,wasInterrupted) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
 X.log("ORBIT_END",h,nil,h:GetAbsOrigin())
end
function wc_jump:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local s=h.wcOrbit
 if not s or not s.arrived or s.left<1 or not legal(h,u) or s.target==u then return end
 detach(s) clearOrbitFx(s) s.left=s.left-1 s.target=u s.arrived=nil
 self:SetActivated(false)
 h:EmitSound("Hero_Lich.ChainFrost")
end
function wc_orbit:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 if IsServer() then
  local okA,cost=checkVitalManaAfford(h,self)
  if not okA then
   self:EndCooldown()
   emitVitalManaError(h,cost)
   X.log("ORBIT_REJECT",h,u,"vital_mana")
   return
  end
 end
 local o=h:FindAbilityByName("lich_chain_frost")
 if not o or (o.IsNull and o:IsNull()) or not legal(h,u) then
  self:EndCooldown()
  return
 end
 if h.wcOrbit then L.finish(h,"recast") end
 local initCenter=u:GetAbsOrigin()
 local launchLoc=h:GetAbsOrigin()+Vector(0,0,110)
 local nowT=X.now()
 local blue=h.FindModifierByName and h:FindModifierByName("modifier_wc_blue") or nil
 local rec=blue and blue._lastCast or nil
 local alreadyCharged=false
 if rec and rec.ability==self and not rec.wcOrbitStarted and math.abs(nowT-(rec.at or -999))<=0.25 then
  rec.wcOrbitStarted=true
  alreadyCharged=true
 elseif self._wcLastChargedAt and math.abs(nowT-self._wcLastChargedAt)<=0.25 then
  alreadyCharged=true
 end
 self._wcLastChargedAt=nil
 local s={
  target=u,
  left=o:GetSpecialValueFor("jumps"),
  jumps=0,
  flight=0,
  orbitRadius=C.orbit,
  rotation=C.rotation,
  lastCenter=initCenter,
  launchLoc=launchLoc,
  initialChargePending=not alreadyCharged,
 }
 h.wcOrbit=s
 local ok,msg=pcall(panel,h,s)
 if not ok then L.finish(h) print("[WC] ERROR panel "..tostring(msg)) return end
 local function stepMotion(dt,t)
  local target=s.target
  if h.wcOrbit~=s or not X.live(h) or not h:HasModifier("modifier_wc_orbit") or h:HasModifier("modifier_wc_flight") then
   s.stopReason="interrupted"
   return false
  end
  local p=h:GetAbsOrigin()
  -- R7 §17.3.13: If current target died, orbit smoothly around its death location preserving manual next-target cast!
  local center=s.lastCenter or p
  if not legal(h,target) then
   if s.left<=0 then
    s.stopReason="no_jumps_left"
    return false
   end
   if s.target then
    detach(s)
    s.target=nil
    s.flight=s.jumps
    s.arrived=s.arrived or t
    s.jump:SetActivated(true)
    if not s.orbFx then spawnOrbitFx(h,s,nil) end
   end
   local angle=(t-(s.arrived or t))*C.rotation
   p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit
   h:SetAbsOrigin(p)
   updateOrbitFx(s,p,h)
   return true
  end
  center=target:GetAbsOrigin()
  s.lastCenter=center
  if not s.arrived then
   -- Single native TrackingProjectile carries the flight visual; zero duplicate particles while flying!
   local delta=center-p
   local speed=o:GetSpecialValueFor(s.jumps==0 and "initial_projectile_speed" or "projectile_speed")
   if speed<=0 then speed=900 end
   if s.flight==s.jumps then
    s.flight=s.flight+1
    -- Use explicit cast-time vSourceLoc (UNVERIFIED_L3 visual check) because modifier_wc_orbit swaps to tiny_empty.vmdl (no attach_attack1).
    local srcLoc=(s.jumps==0 and s.launchLoc) or (p+Vector(0,0,110))
    if s.jumps==0 then s.launchLoc=nil end
    local projOpts={
     Target=target,
     Ability=self,
     EffectName=X.fx.orb,
     iMoveSpeed=speed,
     bDodgeable=false,
     bProvidesVision=false,
     vSourceLoc=srcLoc,
    }
    s.visualId=ProjectileManager:CreateTrackingProjectile(projOpts)
    s.portalUsed={}
   end
   local pm=ProjectileManager
   if s.visualId and pm.DestroyTrackingProjectile and delta:Length2D()>0 then
    local q=p+delta:Normalized()*math.min(delta:Length2D(),speed*dt)
    local cross=require("winter.io_r7").crossing(p,q,s.portalUsed)
    if cross then
     local replacement=pm:CreateTrackingProjectile({Target=target,Ability=self,EffectName=X.fx.orb,
      iMoveSpeed=speed,bDodgeable=false,bProvidesVision=false,vSourceLoc=cross.dest+Vector(0,0,110)})
     if replacement then
      pm:DestroyTrackingProjectile(s.visualId)
      s.visualId=replacement
      s.portalUsed[cross.pair]=true
      dt=dt*(1-cross.t)
      p=cross.dest
      delta=center-p
     end
    end
   end
   if delta:Length2D()<=speed*dt+15 then
    s.visualId=nil
    p=center s.arrived=t s.jumps=s.jumps+1
    h:SetAbsOrigin(p)
    if ParticleManager and ParticleManager.CreateParticle and X.fx.orbHit then
     local hitFx=ParticleManager:CreateParticle(X.fx.orbHit,PATTACH_WORLDORIGIN,nil)
     if hitFx~=nil then
      if ParticleManager.SetParticleControl then
       ParticleManager:SetParticleControl(hitFx,0,center)
       ParticleManager:SetParticleControl(hitFx,1,Vector(150,150,150))
       ParticleManager:SetParticleControl(hitFx,3,center)
      end
      local okTr,tr=pcall(require,"winter.trace")
      if okTr and tr and tr.particleCreate then tr.particleCreate(hitFx,"orbHit",X.fx.orbHit,nil,center,150) end
      X.timer(h,0.05,function() end,function() X.cut(hitFx) end)
     end
    else
     X.pop("orbHit",center,150)
    end
    target:EmitSound(target:IsRealHero() and "Hero_Lich.ChainFrostImpact.Hero" or "Hero_Lich.ChainFrostImpact.Creep")
    if target.winterFoe then
     local baseDmg=o:GetSpecialValueFor("damage")+sfStat(h,"lich_12")
     local jumpBonus=o:GetSpecialValueFor("bonus_jump_damage")+sfStat(h,"lich_12_secondary")
     X.hurt(h,self,target,baseDmg+(s.jumps-1)*jumpBonus)
    end
    X.log("ORBIT_TARGET",h,target,s.jumps,s.left)
    if s.left<=0 then
     s.stopReason="no_jumps_left"
     return false
    end
    if not X.live(target) then return true end
    s.buff=target:AddNewModifier(h,self,"modifier_wc_satellite",{})
    spawnOrbitFx(h,s,target)
    s.jump:SetActivated(true)
   else
    p=p+delta:Normalized()*speed*dt
    h:SetAbsOrigin(p)
   end
   return true
  end
  if not s.orbFx then spawnOrbitFx(h,s,target) end
  local angle=(t-s.arrived)*C.rotation
  p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit*math.min(1,(t-s.arrived)*5)
  h:SetAbsOrigin(p)
  updateOrbitFx(s,p,h)
  return true
 end
 s.stepMotion=stepMotion
 h:AddNewModifier(h,self,"modifier_wc_orbit",{})
 local motionMod=h:AddNewModifier(h,self,"modifier_wc_lich_orbit",{
  radius=C.orbit,
  rotation=C.rotation,
  center_x=initCenter.x,
  center_y=initCenter.y,
  center_z=initCenter.z,
 })
 if motionMod then
  if motionMod._motionRejected then
   L.finish(h,"motion_controller_rejected")
   return
  end
  s.motionMod=motionMod
  if motionMod.BindState then
   motionMod:BindState(s,function(unit,reason) L.finish(unit,reason) end)
  end
 end
 h:AddNoDraw() require("winter.wardrobe").hide(h,true)
 h:EmitSound("Hero_Lich.ChainFrost") h:EmitSound("Hero_Lich.ChainFrostLoop")
 local last=X.now()
 X.timer(h,0,function()
  if h.wcOrbit~=s or not X.live(h) or not h:HasModifier("modifier_wc_orbit") or h:HasModifier("modifier_wc_flight") then return end
  if s.motionMod and not X.valid(s.motionMod) then return end
  local t=X.now() local dt=math.max(0,math.min(0.08,t-last)) last=t
  -- Drive orbit directly ONLY as pure-mock fallback when ApplyHorizontalMotionController isn't active.
  if not (s.motionMod and s.motionMod._motionActive) then
   if stepMotion(dt,t)==false then return end
  end
  return .02
 end,function() if X.valid(h) and h.wcOrbit==s then L.finish(h,s.stopReason) end end)
end
return L