local Spirit={}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function sound(u,name)
 if u and not u:IsNull() then u:EmitSound("Hero_ElderTitan.AncestralSpirit."..name) end
end

local function tooCloseToStompingSpirit(st,sp,pos)
 local minSep=(st.cfg and st.cfg.minSpiritStompSeparation) or 260
 for _,other in ipairs(st.spirits or {}) do
  if other~=sp and other.state=="stomp" and other.stompRecord then
   if (other.stompRecord.pos-pos):Length2D()<minSep then return true end
  end
 end
 return false
end

function Spirit.countStompHits(sp)
 local n=0
 for _ in pairs((sp and sp.stompHits) or {}) do n=n+1 end
 return n
end

function Spirit.send(st,plan)
 local b=st.boss
 local isTablePlan=type(plan)=="table" and plan.dest~=nil
 local dest=GetGroundPosition(isTablePlan and plan.dest or plan,nil)
 local u=CreateUnitByName(st.cfg.spiritUnitName,b:GetAbsOrigin(),false,b,b,b:GetTeamNumber())
 if not live(u) then error("Astral Spirit spawn failed") end
 local tNow=now()
 local sp={
  unit=u,
  dest=dest,
  mode=(isTablePlan and plan.mode) or (isTablePlan and plan.targetHero and "pursue" or "anchor"),
  targetHero=isTablePlan and plan.targetHero or nil,
  index=(isTablePlan and plan.index) or (#st.spirits+1),
  anchorDelay=(isTablePlan and plan.anchorDelay) or 0,
  state="seek",
  spawnAt=tNow,
  last=tNow,
  arrivedAt=nil,
  touched={},
  stompHits={},
  stompRecord=nil,
  stompDue=nil,
  stompCycleId=nil,
  cycleId=st.floorCycle or 1,
  _st=st,
 }
 table.insert(st.spirits,sp)
 u:AddNewModifier(b,nil,"modifier_wc_boss_no_hpbar",{})
 sp.pose=u:AddNewModifier(b,nil,"modifier_wc_et_projection",{})
 if sp.pose then sp.pose:SetStackCount(1) end
 sp.ambient=ParticleManager:CreateParticle(st.fx.ambient,PATTACH_ABSORIGIN_FOLLOW,u)
 sound(u,"Spawn")
 sound(u,"Loop")
 return sp
end

function Spirit.move(st,sp,goal)
 local u=sp.unit
 if not live(u) then return true end
 local p=u:GetAbsOrigin()
 local delta=goal-p
 local dist=delta:Length2D()
 local step=math.max(0,now()-sp.last)*st.cfg.speed
 sp.last=now()
 local q=goal
 if dist>.01 then
  u:SetForwardVector(Vector(delta.x/dist,delta.y/dist,0))
  q=GetGroundPosition(p+delta*math.min(1,step/dist),u)
 end
 u:SetAbsOrigin(q)
 local v=q-p
 local length=v.x*v.x+v.y*v.y
 for _,h in pairs(st.team) do
  if live(h) and not sp.touched[h] then
   local r=h:GetAbsOrigin()-p
   local f=math.max(0,math.min(1,(v.x*r.x+v.y*r.y)/math.max(.001,length)))
   if (r-v*f):Length2D()<=st.cfg.touchRadius then
    sp.touched[h]=true
    if (st.cfg.touchDamage or 0)>0 then
     sound(h,"Damage")
     st.damage({victim=h,attacker=st.boss,damage=st.cfg.touchDamage,damage_type=DAMAGE_TYPE_MAGICAL})
    end
   end
  end
 end
 local done=dist<=step+.01
 if sp.pose and not sp.pose:IsNull() then
  sp.pose:SetStackCount(done and 0 or 1)
 end
 return done
end

function Spirit.windup(st,u,isSpirit,radius,windup,hazardKind,severity)
 local isSpiritFlag=isSpirit and true or false
 local c=st.cfg
 radius=radius or c.echoStompRadius
 windup=windup or c.echoStompWindup
 hazardKind=hazardKind or "et_echo_stomp"
 severity=severity or 3
 local pos=u:GetAbsOrigin()
 local record={
  unit=u,
  pos=pos,
  spirit=isSpiritFlag,
  radius=radius,
  windup=windup,
  cycleId=st.floorCycle or 1,
  tiles={},
  effects={},
  id=DoUniqueString(hazardKind),
  cleaned=false,
 }
 st.manager.objects:registerHazard({
  id=record.id,
  kind=hazardKind,
  shape="circle",
  pos=pos,
  radius=radius,
  severity=severity,
  telegraph=true,
  expiresAt=now()+windup,
 })
 u:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_1,(isSpiritFlag and 72 or 62)/(30*windup))
 u:EmitSound("Hero_ElderTitan.EchoStomp.Channel")
 record.effects[1]=ParticleManager:CreateParticle(isSpiritFlag and st.fx.spiritCast or st.fx.bodyCast,PATTACH_ABSORIGIN_FOLLOW,u)
 local ring=ParticleManager:CreateParticle(st.fx.ring,PATTACH_WORLDORIGIN,nil)
 record.effects[2]=ring
 ParticleManager:SetParticleControl(ring,0,pos)
 ParticleManager:SetParticleControl(ring,1,Vector(radius,radius,0))
 if isSpiritFlag then
  for _,t in ipairs(st.floor.tilesInArea(st,pos,radius)) do
   if not t.collapsed and not (live(st.boss) and st.inside(st.boss:GetAbsOrigin(),t)) then
    if st.floor.warn(t,record.id,st.manager) then
     record.tiles[t]=true
    end
   end
  end
 end
 return record
end

function Spirit.cleanupWindup(st,record)
 if not record or record.cleaned then return end
 record.cleaned=true
 if st and st.manager and st.manager.objects then
  st.manager.objects:removeHazard(record.id,"stomp_end")
 end
 if record.unit and not record.unit:IsNull() then
  record.unit:StopSound("Hero_ElderTitan.EchoStomp.Channel")
 end
 for _,fx in ipairs(record.effects or {}) do
  ParticleManager:DestroyParticle(fx,true)
  ParticleManager:ReleaseParticleIndex(fx)
 end
 record.effects={}
 if st and st.floor then
  for tile in pairs(record.tiles or {}) do
   st.floor.cancel(tile,record.id,st.manager)
  end
 end
 record.tiles={}
end

function Spirit.canStartStomp(st,sp,arrived)
 local u=sp.unit
 if not live(u) then return false end
 local c=st.cfg
 local tNow=now()
 local age=tNow-(sp.spawnAt or tNow)
 local pos=u:GetAbsOrigin()
 if sp.mode=="pursue" then
  local triggerRange=c.spiritStompTriggerRange or 240
  local minSeek=c.spiritMinSeekTime or 0.45
  local maxChase=c.spiritMaxChaseTime or 3.2
  if age>=maxChase then return true end
  if not live(sp.targetHero) then
   return arrived==true
  end
  if age>=minSeek then
   local close=(sp.targetHero:GetAbsOrigin()-pos):Length2D()<=triggerRange
   if not close then
    for _,h in pairs(st.team) do
     if live(h) and (h:GetAbsOrigin()-pos):Length2D()<=triggerRange then
      close=true
      break
     end
    end
   end
   if close and not tooCloseToStompingSpirit(st,sp,pos) then return true end
  end
  return false
 end
 if arrived then
  sp.arrivedAt=sp.arrivedAt or tNow
  if (tNow-sp.arrivedAt)>=(sp.anchorDelay or 0) then
   return true
  end
 end
 return false
end

function Spirit.startStomp(st,sp)
 if not sp or not live(sp.unit) or sp.stompRecord then return false end
 sp.state="stomp"
 if sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(0) end
 sp.stompDue=now()+st.cfg.echoStompWindup
 sp.stompRecord=Spirit.windup(st,sp.unit,true,st.cfg.echoStompRadius,st.cfg.echoStompWindup,"et_echo_stomp",3)
 return true
end

function Spirit.finishStomp(st,sp,impact)
 local record=sp and sp.stompRecord
 if not record then return 0 end
 sp.stompRecord=nil
 sp.stompDue=nil
 local stale=record.cycleId and record.cycleId<(st.floorCycle or 1)
 local pendingTiles={}
 for tile in pairs(record.tiles or {}) do
  if tile.warnings and tile.warnings[record.id] then
   pendingTiles[#pendingTiles+1]=tile
  end
 end
 table.sort(pendingTiles,function(a,b) return tostring(a.id)<tostring(b.id) end)
 Spirit.cleanupWindup(st,record)
 local strike=impact and not stale and live(sp.unit)
 if not strike then return 0 end
 if live(sp.unit) then
  sp.unit:EmitSound(st.fx.soundStomp)
 elseif live(st.boss) then
  st.boss:EmitSound(st.fx.soundStomp)
 end
 st.effects.stompImpact(record.pos,true,record.radius)
 for _,t in ipairs(pendingTiles) do
  st.floor.drop(st.manager,st,t)
 end
 local hitNew=0
 for _,h in pairs(st.team) do
  if live(h) and (h:GetAbsOrigin()-record.pos):Length2D()<=record.radius then
   if not sp.stompHits[h] then
    sp.stompHits[h]=true
    hitNew=hitNew+1
   end
   st.damage({
    victim=h,
    attacker=st.boss,
    damage=st.cfg.echoStompDamage,
    damage_type=DAMAGE_TYPE_MAGICAL,
   })
   if live(h) then
    h:AddNewModifier(st.boss,nil,"modifier_wc_et_sleep",{duration=st.cfg.echoStompSleep})
   end
  end
 end
 sp.stompCycleId=st.floorCycle or 1
 sp.state="return"
 sp.last=now()
 if sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(1) end
 sound(sp.unit,"Return")
 return hitNew
end

-- Cancel spirits winding up from a prior floorCycle so freshly restored Hammer brushes are not immediately re-broken.
function Spirit.cancelStaleStomps(st)
 local cancelled=0
 local currentCycle=(st and st.floorCycle) or 1
 for _,sp in ipairs((st and st.spirits) or {}) do
  if sp.state=="stomp" and sp.stompRecord and (sp.stompRecord.cycleId or 1)<currentCycle then
   Spirit.finishStomp(st,sp,false)
   if live(sp.unit) and sp.unit.FadeGesture then
    sp.unit:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   end
   sp.state="return"
   sp.last=now()
   if sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(1) end
   sound(sp.unit,"Return")
   cancelled=cancelled+1
  end
 end
 return cancelled
end

function Spirit.tick(st,sp)
 if not sp or not live(sp.unit) then
  if sp then Spirit.dispose(sp,st) end
  return true,0
 end
 if sp.state=="seek" then
  if sp.mode=="pursue" and live(sp.targetHero) then
   sp.dest=GetGroundPosition(sp.targetHero:GetAbsOrigin(),nil)
  end
  local arrived=Spirit.move(st,sp,sp.dest)
  if Spirit.canStartStomp(st,sp,arrived) then
   Spirit.startStomp(st,sp)
  end
  return false,0
 elseif sp.state=="stomp" then
  sp.last=now()
  if now()>=(sp.stompDue or 0) then
   Spirit.finishStomp(st,sp,true)
  end
  return false,0
 elseif sp.state=="return" then
  if not live(st.boss) then
   Spirit.dispose(sp,st)
   return true,0
  end
  if Spirit.move(st,sp,st.boss:GetAbsOrigin()) then
   return true,Spirit.countStompHits(sp)
  end
  return false,0
 end
 return false,0
end

function Spirit.dispose(sp,st)
 if not sp then return end
 st=st or sp._st
 if sp.stompRecord and st then
  Spirit.finishStomp(st,sp,false)
 end
 if sp.ambient then
  ParticleManager:DestroyParticle(sp.ambient,true)
  ParticleManager:ReleaseParticleIndex(sp.ambient)
  sp.ambient=nil
 end
 if sp.unit and not sp.unit:IsNull() then
  sp.unit:StopSound("Hero_ElderTitan.AncestralSpirit.Loop")
  sp.unit:StopSound("Hero_ElderTitan.EchoStomp.Channel")
  UTIL_Remove(sp.unit)
 end
 sp.unit=nil
 sp.disposed=true
end

return Spirit
