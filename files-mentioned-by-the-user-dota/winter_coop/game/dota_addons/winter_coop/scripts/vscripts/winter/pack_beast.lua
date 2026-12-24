local X=require("winter.pack_common")
local C=X.cfg.primal_beast
local P={}
function P.tick(m)
 local h=m.h
 if m.on[1]~=1 or not (h:HasModifier("modifier_primal_beast_onslaught_movement_adjustable") or h:HasModifier("modifier_primal_beast_onslaught_movement")) then return end
 local a=h:FindAbilityByName("primal_beast_onslaught")
 local p=h:GetAbsOrigin()
 for _,u in ipairs(X.all(h,p,C.eat)) do
  if X.ordinary(u) and not u.wcEaten then
   u.wcEaten=true
   m:record(1,u)
   X.pop("eat",u:GetAbsOrigin(),C.eat)
   u:EmitSound("Hero_PrimalBeast.Onslaught.Hit")
   u:AddNoDraw() u:Kill(a,h)
   if not X.live(u) then
    local b=h:AddNewModifier(h,a,"modifier_wc_feast",{duration=C.life})
    b:SetStackCount(b:GetStackCount()+C.str) h:CalculateStatBonus(true)
    X.log("EAT",h,u,b:GetStackCount(),h:GetStrength())
    X.timer(h,C.life,function()
     if X.valid(b) then b:SetStackCount(math.max(0,b:GetStackCount()-C.str)) h:CalculateStatBonus(true) end
    end)
   else u:RemoveNoDraw() u.wcEaten=nil end
  end
 end
end
local function rider(h,a,v)
 if v.wcRiding or v:HasModifier("modifier_wc_flight") then return false end
 local lock=v:AddNewModifier(h,a,"modifier_wc_passenger",{duration=C.ride+.15})
 if not lock then return false end
 local endTime=X.now()+C.ride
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
 X.timer(h,.03,function()
  if not X.live(h) or not X.live(v) or not X.valid(lock) or X.now()>=endTime or not h.wcPassenger then return end
  last=h:GetAbsOrigin()
  return .03
 end,function()
  if X.valid(h) then h.wcPassenger=nil last=h:GetAbsOrigin() end
  if X.valid(v) then
   v.wcRiding=nil v:SetParent(nil,"") v:SetAbsOrigin(last)
   X.release(v,lock)
   X.log("RELEASE",h,v,v:GetAbsOrigin())
  end
 end)
 return true
end
function P.leap(a)
 local h=a:GetCaster()
 local o=X.original(a)
 local q=X.safe(h,h:GetAbsOrigin(),a:GetCursorPosition())
 h:StartGesture(ACT_DOTA_CAST_ABILITY_4)
 X.arc(h,a,h,q,C.time,C.height,function(p)
  local duration=o:GetSpecialValueFor("duration")
  local r=o:GetSpecialValueFor("effect_radius")
  -- R7 §17.3.1: Heavy Trample jump landing pushes enemies aside and deals 3x normal trample stomp damage!
  X.pop("slam",p,r) X.pop("step",p,r)
  h:EmitSound("Hero_PrimalBeast.Pulverize.Impact")
  h:EmitSound("Hero_PrimalBeast.Trample")
  local singleStomp=o:GetSpecialValueFor("base_damage")+h:GetAverageTrueAttackDamage(nil)*o:GetSpecialValueFor("attack_damage")/100
  X.area(h,a,p,r,singleStomp*3)
  for _,v in ipairs(X.all(h,p,r)) do
   if v.winterFoe and not v.boss and X.live(v) then
    local rel=v:GetAbsOrigin()-p rel.z=0
    local pushDir=rel:Length2D()>1 and rel:Normalized() or RandomVector(1)
    FindClearSpaceForUnit(v,GetGroundPosition(v:GetAbsOrigin()+pushDir*145,v),false)
   end
  end
  local candidates=X.all(h,p,C.pick,true)
  if not C.nearest then
   table.sort(candidates,function(x,y) return x:entindex()<y:entindex() end)
  end
  for _,u in ipairs(candidates) do
   if h~=u and u:GetTeamNumber()==h:GetTeamNumber() and u:IsRealHero() and not u:IsIllusion() and rider(h,a,u) then duration=duration+C.ride break end
  end
  local m=h:AddNewModifier(h,o,"modifier_primal_beast_trample",{duration=duration})
  X.log("TRAMPLE",h,nil,X.valid(m),duration)
 end)
end
function P.throw(a)
 local h=a:GetCaster()
 local o=X.original(a)
 local p=h:GetAbsOrigin()
 local d=a:GetCursorPosition()-p d.z=0
 local min=o:GetSpecialValueFor("min_range")
 local range=math.min(C.range,math.max(min,d:Length2D()))
 local dir=d:Length2D()>1 and d:Normalized() or h:GetForwardVector()
 local step=math.min(math.rad(C.fan)/5,C.spacing/range)
 local lo=o:GetSpecialValueFor("min_travel_time")
 local duration=lo+(o:GetSpecialValueFor("max_travel_time")-lo)*(range-min)/(C.range-min)
 local damage=o:GetSpecialValueFor("base_damage")+h:GetStrength()*o:GetSpecialValueFor("damage_str_pct")/100
 local units={}
 for _,v in ipairs(X.all(h,p,C.grab,true)) do
  if #units<6 and v~=h and not v.wcRiding and not v.wcInside and not v:HasModifier("modifier_wc_flight") and (X.ordinary(v) or (v:IsRealHero() and v:GetTeamNumber()==h:GetTeamNumber())) then table.insert(units,v) end
 end
 local function hit(q,second)
  local r=o:GetSpecialValueFor("impact_radius")
  X.pop("crash",q,r)
  EmitSoundOnLocationWithCaster(q,"Hero_PrimalBeast.RockThrow.Impact",h)
  X.area(h,a,q,r,damage*(second and C.bounceFactor or 1),o:GetSpecialValueFor("stun_duration"))
  X.log("ROCK_LAND",h,nil,q,second)
 end
 local function stone(from,to,time,height,land)
  local obj=X.prop("stone",from,1)
  local fx=X.particle("rock",from)
  local start=X.now()
  X.timer(h,0,function()
   local k=math.min(1,(X.now()-start)/time)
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
  local q=GetGroundPosition(p+axis*range,h)
  if GridNav:IsBlocked(q) or not GridNav:IsTraversable(q) then q=X.safe(h,p,q) end
  local function first(pos)
   hit(pos,false)
   -- R7 §17.3.1: second bounce travels slightly farther (1.25x [П]) with heavier impact feel
   local to=X.safe(h,pos,pos+axis*(C.bounce*1.25))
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
 local a=h:FindAbilityByName("wc_primal_beast_pulverize")
 if not a or a:GetLevel()<1 or m.grabbing or not X.live(u) or u.boss or not RollPercentage(C.chance) then return end
 local lock=X.lock(h,a,u,C.slam)
 if not lock then return end
 local own=X.lock(h,a,h,C.slam)
 if not own then lock:Destroy() return end
 local o=X.original(a)
 m.grabbing=true
 m:record(4,u)
 h:StartGesture(ACT_DOTA_CAST_ABILITY_5)
 h:EmitSound("Hero_PrimalBeast.Pulverize.Cast")
 local p=u:GetAbsOrigin()
 local start=X.now()
 local channel=false
 local hit=false
 X.timer(h,0,function()
  if not X.live(u) or not X.live(h) or not X.valid(own) or not X.valid(lock) then return end
  local t=math.min(1,(X.now()-start)/C.slam)
  if t>.2 and not channel then
   channel=true
   h:StartGestureWithPlaybackRate(ACT_DOTA_CHANNEL_ABILITY_5,o:GetSpecialValueFor("animation_rate"))
   u:StartGesture(ACT_DOTA_FLAIL)
  end
  local goal=h:GetAbsOrigin()+h:GetForwardVector()*155
  local lift=t<.68 and math.sin(t/.68*math.pi/2) or 1-((t-.68)/.32)^2
  u:SetAbsOrigin(p+(goal-p)*t+Vector(0,0,C.lift*lift))
  if t<1 then return .02 end
  hit=true
 end,function()
  m.grabbing=false
  X.release(u,lock) X.release(h,own)
  if X.valid(h) then h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_5) end
  if X.valid(u) then u:FadeGesture(ACT_DOTA_FLAIL) end
  if hit and X.live(u) then
   local q=u:GetAbsOrigin()
   local r=o:GetSpecialValueFor("splash_radius")
   X.pop("slam",q,r) h:EmitSound("Hero_PrimalBeast.Pulverize.Impact")
   X.log("SLAM_ONCE",h,u,q)
   X.area(h,a,q,r,o:GetSpecialValueFor("damage"),o:GetSpecialValueFor("ministun"))
  end
 end)
end
return P

