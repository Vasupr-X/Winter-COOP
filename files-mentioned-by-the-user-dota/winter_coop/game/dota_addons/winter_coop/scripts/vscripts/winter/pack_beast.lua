local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
local C=X.cfg.primal_beast
local P={}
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
local activeByHero=setmetatable({},{__mode="k"})
local function getState(h)
 local state=activeByHero[h]
 if not state then state={pushes={},cancelled=false,leaping=false} activeByHero[h]=state end
 return state
end
local function clearIfIdle(h,state)
 if not state.cancelled and not state.leaping and not state.detachRider and not next(state.pushes) and activeByHero[h]==state then
  activeByHero[h]=nil
 end
end
local function isMotionControlled(v)
 return (v.IsCurrentlyHorizontalMotionControlled and v:IsCurrentlyHorizontalMotionControlled())
  or (v.IsCurrentlyVerticalMotionControlled and v:IsCurrentlyVerticalMotionControlled())
end
local function isBossUnit(v)
 return BossImmunity.isBoss(v)
end
local function clampStepToCourt(cur,dest,unit)
 if not dest or not cur then return dest end
 local center=(unit and unit._wcArenaCenter) or Vector(0,0,dest.z or 0)
 local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
 if math.abs(cur.x-center.x)>lim or math.abs(cur.y-center.y)>lim then return cur end
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  return ArenaCfg.clampPointToCourt(center,dest)
 end
 return dest
end
local function pushUnit(h,state,v,dir)
 if isBossUnit(v) or not X.live(v) or isMotionControlled(v) then return end
 local prev=state.pushes[v]
 if prev then prev.cancelled=true end
 local rec={cancelled=false}
 state.pushes[v]=rec
 local totalDist=C.tramplePushDist or 145
 local dur=math.max(0.02,C.tramplePushDur or 0.22)
 local tick=math.max(0.01,C.tramplePushTick or 0.02)
 local maxStep=C.tramplePushMaxStep or 28
 local speed=totalDist/dur
 local moved=0
 local startAt=X.now()
 local lastAt=startAt
 local maxDur=dur*2.5
 local settle=true
 X.timer(h,tick,function()
  if state.cancelled or rec.cancelled or isBossUnit(v) or not X.live(v) or isMotionControlled(v) then settle=false return end
  local nowT=X.now()
  local dt=math.max(0,nowT-lastAt)
  lastAt=nowT
  if nowT-startAt>maxDur then return end
  local rem=totalDist-moved
  if rem<=0.1 then return end
  local step=math.min(rem,maxStep,speed*dt)
  if step<=0 then return tick end
  local cur=v:GetAbsOrigin()
  local safeDest=X.safe(v,cur,clampStepToCourt(cur,cur+dir*step,h))
  local navOk=not GridNav or ((not GridNav.IsTraversable or GridNav:IsTraversable(safeDest)) and (not GridNav.IsBlocked or not GridNav:IsBlocked(safeDest)))
  local actual=(safeDest-cur):Length2D()
  if not navOk or actual<=0.1 then return end
  v:SetAbsOrigin(safeDest)
  moved=moved+actual
  if moved>=totalDist-0.1 then return end
  return tick
 end,function()
  if state.pushes[v]==rec then state.pushes[v]=nil end
  if settle and not rec.cancelled and not state.cancelled and not isBossUnit(v) and X.live(v) and not isMotionControlled(v) then
   FindClearSpaceForUnit(v,GetGroundPosition(v:GetAbsOrigin(),v),false)
  end
  clearIfIdle(h,state)
 end)
end
function P.cleanup(m)
 local h=m and m.h
 if not h then return end
 local state=activeByHero[h]
 activeByHero[h]=nil
 if state then
  state.cancelled=true
  if state.detachRider then
   local detach=state.detachRider
   state.detachRider=nil
   detach()
  end
  if state.leaping and X.valid(h) and h.HasModifier and h:HasModifier("modifier_wc_flight") and h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_flight")
  end
  state.leaping=false
  state.leapToken=nil
  for v,rec in pairs(state.pushes) do
   rec.cancelled=true
   state.pushes[v]=nil
   if X.valid(v) and X.live(v) and not isMotionControlled(v) then
    FindClearSpaceForUnit(v,GetGroundPosition(v:GetAbsOrigin(),v),false)
   end
  end
 end
 if X.valid(h) and h.wcPassenger then h.wcPassenger=nil end
end
local function rider(h,a,v,state)
 if v.wcRiding or v:HasModifier("modifier_wc_flight") then return false,0 end
 local rideDur=C.ride+sfStat(h,"primal_beast_10")
 local lock=v:AddNewModifier(h,a,"modifier_wc_passenger",{duration=rideDur+.15})
 if not lock then return false,0 end
 local endTime=X.now()+rideDur
 h.wcPassenger=v v.wcRiding=true v:Stop()
 v:SetParent(h,"")
 local seat=Vector(C.seatX,0,C.seat)
 local idx=h:ScriptLookupAttachment("attach_hitloc")
 if idx and idx>0 then
  local z=h:GetAttachmentOrigin(idx).z-h:GetAbsOrigin().z
  if z>60 and z<220 then seat.z=math.max(145,math.min(C.seat,z+62)) end
 end
 v:SetLocalOrigin(seat)
 X.log("MOUNT",h,v,v:GetAbsOrigin())
 local last=h:GetAbsOrigin()
 local detached=false
 local function detach()
  if detached then return end
  detached=true
  if state.detachRider==detach then state.detachRider=nil end
  if X.valid(h) then
   if h.wcPassenger==v then h.wcPassenger=nil end
   last=h:GetAbsOrigin()
  end
  if X.valid(v) then
   v.wcRiding=nil v:SetParent(nil,"") v:SetAbsOrigin(last)
   X.release(v,lock)
   X.log("RELEASE",h,v,v:GetAbsOrigin())
  end
  clearIfIdle(h,state)
 end
 state.detachRider=detach
 X.timer(h,.03,function()
  if state.cancelled or detached or not X.live(h) or not X.live(v) or not X.valid(lock) or X.now()>=endTime or not h.wcPassenger then return end
  last=h:GetAbsOrigin()
  return .03
 end,detach)
  return true,rideDur
end
function P.leap(a)
 local h=a:GetCaster()
 local o=X.original(a)
 if not o then return end
 local q=X.safe(h,h:GetAbsOrigin(),a:GetCursorPosition())
 local state=getState(h)
 local leapToken={}
 state.leaping=true
 state.leapToken=leapToken
 h:StartGesture(ACT_DOTA_CAST_ABILITY_4)
 local started=X.arc(h,a,h,q,C.time,C.height,function(p)
  if state.cancelled or not X.live(h) then return end
  if not activeByHero[h] then activeByHero[h]=state end
  local duration=o:GetSpecialValueFor("duration")+sfStat(h,"primal_beast_7")
  local r=o:GetSpecialValueFor("effect_radius")
  -- R7 §17.3.1: Heavy Trample jump landing smoothly pushes normal enemies aside and deals 3x normal trample stomp damage!
  X.pop("slam",p,r) X.pop("step",p,r)
  h:EmitSound("Hero_PrimalBeast.Pulverize.Impact")
  h:EmitSound("Hero_PrimalBeast.Trample")
  if ScreenShake then ScreenShake(p,8,90,0.28,700,0,true) end
  local singleStomp=o:GetSpecialValueFor("base_damage")+h:GetAverageTrueAttackDamage(nil)*(o:GetSpecialValueFor("attack_damage")+sfStat(h,"primal_beast_6"))/100
  X.area(h,a,p,r,singleStomp*3)
  for _,v in ipairs(X.all(h,p,r)) do
   if v.winterFoe and not isBossUnit(v) and not v.wcPractice and not v.wcDummy and X.live(v) and not isMotionControlled(v) then
    local rel=v:GetAbsOrigin()-p rel.z=0
    local pushDir=rel:Length2D()>1 and rel:Normalized() or (RandomVector and RandomVector(1) or Vector(1,0,0))
    pushDir.z=0
    pushDir=pushDir:Length2D()>0.01 and pushDir:Normalized() or Vector(1,0,0)
    pushUnit(h,state,v,pushDir)
   end
  end
  local candidates=X.all(h,p,C.pick,true)
  if not C.nearest then
   table.sort(candidates,function(x,y) return x:entindex()<y:entindex() end)
  end
  for _,u in ipairs(candidates) do
   if h~=u and u:GetTeamNumber()==h:GetTeamNumber() and u:IsRealHero() and not u:IsIllusion() then
    local mounted,rideDur=rider(h,a,u,state)
    if mounted then duration=duration+rideDur break end
   end
  end
  local m=h:AddNewModifier(h,o,"modifier_primal_beast_trample",{duration=duration})
  X.log("TRAMPLE",h,nil,X.valid(m),duration)
  clearIfIdle(h,state)
 end,function()
  if state.leapToken==leapToken then state.leaping=false state.leapToken=nil end
  clearIfIdle(h,state)
 end)
 if not started then
  if state.leapToken==leapToken then state.leaping=false state.leapToken=nil end
  clearIfIdle(h,state)
 end
end
function P.throw(a)
 local h=a:GetCaster()
 local o=X.original(a)
 if not o then return end
 local p=h:GetAbsOrigin()
 local d=a:GetCursorPosition()-p d.z=0
 local min=o:GetSpecialValueFor("min_range")
 local range=math.min(C.range,math.max(1,min,d:Length2D()))
 local dir=d:Length2D()>1 and d:Normalized() or h:GetForwardVector()
 local step=math.min(math.rad(C.fan)/5,C.spacing/range)
 local lo=o:GetSpecialValueFor("min_travel_time")
 local span=math.max(1,C.range-min)
 local duration=math.max(0.05,lo+(o:GetSpecialValueFor("max_travel_time")-lo)*(range-min)/span)
 local damage=o:GetSpecialValueFor("base_damage")+h:GetStrength()*o:GetSpecialValueFor("damage_str_pct")/100+sfStat(h,"primal_beast_13")
 local units={}
 for _,v in ipairs(X.all(h,p,C.grab,true)) do
  if #units<6 and v~=h and not v.wcRiding and not v.wcInside and not v:HasModifier("modifier_wc_flight") and (X.ordinary(v) or (v:IsRealHero() and v:GetTeamNumber()==h:GetTeamNumber())) then table.insert(units,v) end
 end
 local shaken={}
 local function hit(q,second)
  local r=o:GetSpecialValueFor("impact_radius")
  X.pop("crash",q,r) X.pop("slam",q,second and r*0.85 or r)
  EmitSoundOnLocationWithCaster(q,"Hero_PrimalBeast.RockThrow.Impact",h)
  local key=second and true or false
  if not shaken[key] and ScreenShake then
   shaken[key]=true
   ScreenShake(q,second and 6 or 8,90,second and 0.20 or 0.28,700,0,true)
  end
  local hitDmg=damage*(second and C.bounceFactor or 1)
  local stunDur=o:GetSpecialValueFor("stun_duration")
  local hitCount=0
  for _,u in ipairs(X.all(h,q,r)) do
   if u.winterFoe and not u:IsMagicImmune() then
    if stunDur and not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,"modifier_stunned",{duration=stunDur}) end
    X.hurt(h,a,u,hitDmg,true) hitCount=hitCount+1
   end
  end
  X.log("AREA",h,nil,(a and a.GetAbilityName and a:GetAbilityName()) or "-",q,r,hitCount)
  X.log("ROCK_LAND",h,nil,q,second)
 end
 local function stone(from,to,time,height,land)
  local dur=math.max(0.05,time)
  local obj=X.prop("stone",from,1)
  local fx=X.particle("rock",from)
  local start=X.now()
  X.timer(h,0,function()
   local k=math.min(1,(X.now()-start)/dur)
   local q=from+(to-from)*k+Vector(0,0,height*4*k*(1-k))
   if X.valid(obj) then obj:SetAbsOrigin(q) obj:SetAngles(540*k,270*k,0) end
   ParticleManager:SetParticleControl(fx,0,q)
   if k<1 then return .02 end
   land(to)
  end,function() X.remove(obj) X.cut(fx) end)
 end
 local function launch(i,u)
  local angle=(i-3.5)*step
  local axis=dir*math.cos(angle)+Vector(-dir.y,dir.x,0)*math.sin(angle)
  local q=GetGroundPosition(clampStepToCourt(p,p+axis*range,h),h)
  if GridNav:IsBlocked(q) or not GridNav:IsTraversable(q) then q=X.safe(h,p,q) end
  local function first(pos)
   hit(pos,false)
   -- R7 §17.3.1: second bounce travels slightly farther (1.25x [П]) with heavier impact feel
   local to=X.safe(h,pos,clampStepToCourt(pos,pos+axis*(C.bounce*1.25),h))
   if (to-pos):Length2D()<20 then return end
   local function second(goal) hit(goal,true) end
   if u then
    if X.live(u) then X.arc(h,a,u,to,C.bounceTime,C.bounceHeight,second) end
   else stone(pos,to,C.bounceTime,C.bounceHeight,second) end
  end
  X.ring(h,q,o:GetSpecialValueFor("impact_radius"),duration)
  if u and X.arc(h,a,u,q,duration,C.tossHeight,first,function() if X.valid(u) then u:FadeGesture(ACT_DOTA_FLAIL) end end) then
   u:StartGesture(ACT_DOTA_FLAIL) X.pop("pickup",u:GetAbsOrigin())
  else
   u=nil stone(p+Vector(0,0,180),q,duration,C.tossHeight,first)
  end
  X.log("FAN",h,u,i,q)
 end
 h:EmitSound("Hero_PrimalBeast.RockThrow.Cast")
 for i=1,6 do launch(i,units[i]) end
end
function P.slam(m,u)
 local h=m.h
 if h.PassivesDisabled and h:PassivesDisabled() then return end
 local a=h:FindAbilityByName("wc_primal_beast_pulverize")
 if not a or a:GetLevel()<1 or m.grabbing or not X.live(u) or BossImmunity.isBoss(u) or not RollPercentage(math.min(100,C.chance+sfStat(h,"primal_beast_17"))) then return end
 local o=X.original(a)
 if not o then return end
 local lock=X.lock(h,a,u,C.slam)
 if not lock then return end
 local own=X.lock(h,a,h,C.slam)
 if not own then lock:Destroy() return end
 local animRate=o:GetSpecialValueFor("animation_rate")
 local slamRadius=o:GetSpecialValueFor("splash_radius")
 local slamBaseDmg=o:GetSpecialValueFor("damage")
 local slamMini=o:GetSpecialValueFor("ministun")
 m.grabbing=true
 m:record(4,u)
 h:StartGesture(ACT_DOTA_CAST_ABILITY_5)
 h:EmitSound("Hero_PrimalBeast.Pulverize.Cast")
 local p=u:GetAbsOrigin()
 local start=X.now()
 local channel=false
 local hit=false
 X.timer(h,0,function()
  if not X.live(u) or not X.live(h) or isBossUnit(u) or not X.valid(own) or not X.valid(lock) then return end
  local t=math.min(1,(X.now()-start)/C.slam)
  if t>.2 and not channel then
   channel=true
   h:StartGestureWithPlaybackRate(ACT_DOTA_CHANNEL_ABILITY_5,animRate)
   u:StartGesture(ACT_DOTA_FLAIL)
  end
  local hPos=h:GetAbsOrigin()
  local goal=X.safe(h,hPos,clampStepToCourt(hPos,hPos+h:GetForwardVector()*155,h))
  local lift=t<.68 and math.sin(t/.68*math.pi/2) or 1-((t-.68)/.32)^2
  u:SetAbsOrigin(p+(goal-p)*t+Vector(0,0,C.lift*lift))
  if t<1 then return .02 end
  hit=true
 end,function()
  m.grabbing=false
  X.release(u,lock) X.release(h,own)
  if X.valid(h) then h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_5) end
  if X.valid(u) then u:FadeGesture(ACT_DOTA_FLAIL) end
  if hit and X.live(u) and X.live(h) then
   local q=u:GetAbsOrigin()
   X.pop("slam",q,slamRadius) h:EmitSound("Hero_PrimalBeast.Pulverize.Impact")
   X.log("SLAM_ONCE",h,u,q)
   X.area(h,a,q,slamRadius,slamBaseDmg+sfStat(h,"primal_beast_14"),slamMini)
  end
 end)
end
return P

