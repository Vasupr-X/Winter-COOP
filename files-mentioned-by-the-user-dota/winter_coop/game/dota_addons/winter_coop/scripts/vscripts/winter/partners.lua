local X=require("winter.pack_common")
local C=require("winter.second_cfg").partners
local Mode=require("winter.mode_cfg")
local T=require("winter.trace")
local P={enabled=true,units={}}
function P.precache(ctx)
 for _,k in ipairs(C.heroes) do PrecacheUnitByNameSync("npc_dota_hero_"..k,ctx) end
end
local function reset(u,p)
 u:SetIdleAcquire(false)
 u:SetAcquisitionRange(0)
 u:SetBaseMaxHealth(C.health) u:SetMaxHealth(C.health) u:SetHealth(C.health)
 for i=0,u:GetAbilityCount()-1 do
  local a=u:GetAbilityByIndex(i)
  if a then a:SetActivated(false) end
 end
 FindClearSpaceForUnit(u,p,true)
 u:Stop()
end
local function tickOne(s,t)
 local u=s.unit
 if not X.live(u) then
  s.dead=s.dead or t+C.revive
  if t>=s.dead then
   u:RespawnHero(false,false)
   if X.live(u) then reset(u,s.home) s.dead=nil X.log("PARTNER_UP",u,nil,s.home) end
  end
  return
 end
 if u:HasModifier("modifier_wc_rage") or u:HasModifier("modifier_wc_flight") or u:IsStunned() or u:IsOutOfGame() or u:IsCurrentlyHorizontalMotionControlled() or u:IsCurrentlyVerticalMotionControlled() then return end
 if not u.wcRiding and (u:GetAbsOrigin()-s.home):Length2D()>C.tolerance then
  if not u:IsRooted() and t>=(s.order or 0) then u:MoveToPosition(s.home) s.order=t+.45 end
  s.returning=true
  return
 end
 if not u.wcRiding and (s.returning or u:GetAttackTarget() or u:IsMoving()) then u:Stop() s.returning=false end
 if u:IsDisarmed() or t<(s.attack or 0) then return end
 for _,v in ipairs(X.all(u,u:GetAbsOrigin(),u:Script_GetAttackRange())) do
  if v.winterFoe and not v.wcPractice and not v.wcInside and not v:IsAttackImmune() then
   s.attack=t+u:GetSecondsPerAttack(false)
   u:FaceTowards(v:GetAbsOrigin()) u:StartGesture(ACT_DOTA_ATTACK)
   u:PerformAttack(v,true,true,true,false,true,false,false)
   X.log("PARTNER_ATTACK",u,v)
   break
  end
 end
end
function P.spawnDummy(A,pos)
 local cfg=Mode.cfg()
 if not cfg.dummy then return nil end
 X.remove(P.dummy) P.dummy=nil P.respawn=nil
 local where=pos or (A.center+Vector(0,250,0))
 local u=CreateUnitByName("npc_wc_practice",where,true,nil,nil,DOTA_TEAM_BADGUYS)
 if u then
  local hp=cfg.dummyHP or 20000
  P.dummy=u u.winterFoe=true u.wcPractice=true u.boss=true
  u:SetBaseMaxHealth(hp) u:SetMaxHealth(hp) u:SetHealth(hp)
  u:SetIdleAcquire(false)
  T.entityCreate(u,"dummy",nil)
  X.log("PRACTICE",u,nil,u:GetHealth())
 end
 return u
end
function P.tick(A,count,phase,t)
 local cfg=Mode.cfg()
 if cfg.dummy then
  if not X.live(P.dummy) then
   if not P.respawn then P.respawn=t+(P.dummy and 3 or 0) end
   if t>=P.respawn then P.spawnDummy(A) end
  end
 elseif P.dummy then
  X.remove(P.dummy) P.dummy=nil P.respawn=nil
 end
 local active=cfg.partners and P.enabled and count==1 and PlayerResource:GetPlayerCountForTeam(DOTA_TEAM_GOODGUYS)==1 and phase~="lost" and phase~="won"
 for i,k in ipairs(C.heroes) do
  local s=P.units[i]
  if not active then
   if s then X.remove(s.unit) P.units[i]=nil end
  elseif not s or not X.valid(s.unit) then
   local p=GetGroundPosition(A.center+Vector(i%2==1 and -C.offset or C.offset,i<=2 and -C.offset or C.offset,0),nil)
   local u=CreateUnitByName("npc_dota_hero_"..k,p,true,nil,nil,DOTA_TEAM_GOODGUYS)
   if u then
    u.wcPartner=true P.units[i]={unit=u,home=p} reset(u,p)
    T.entityCreate(u,"partner:"..k,nil)
    X.log("PARTNER",u,nil,i,p,u:IsRealHero())
   end
  else
   local ok,msg=pcall(tickOne,s,t)
   if not ok and msg~=s.err then s.err=msg print("[WC] ERROR partner "..k.." "..tostring(msg)) end
  end
 end
end
return P
