-- Normal Encounter #8: Mechanical (§2.3.8) — Galvanite Gaoler, Clockwerk, Tinker.
-- Built on winter/encounters/* infrastructure + integrated with Universal Test Tools (winter/test_tools.lua).
-- Supports both full encounter waves and standalone unit/ability testing without starting a full encounter.
local C=require("winter.encounters.mechanical_cfg")
local E=require("winter.encounters.common")
local Mods=require("winter.encounters.mechanical_modifiers")
local Registry=require("winter.encounters.registry")
local Spatial=require("winter.spatial")

local SESSION="mechanical"

local Mechanical={
 runtime={
  seq=0,
  projectiles={},   -- active cogs & rockets (for deterministic cleanup in both encounter & standalone test mode)
  tinkerStates={},  -- [unit] = { step, busy, busyToken, cycleRunning, cancel, actionCancel, actionCleanup, rearmFx, rearmSoundRec }
  timers={},        -- standalone cancel callbacks
  eventTokens={},
 },
}

local function now()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

local function isValid(u)
 return u~=nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
 if not isValid(u) then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive~=false
end

local function getPos(u)
 if not isValid(u) then return {x=0,y=0,z=0} end
 if u.GetAbsOrigin then
  local p=u:GetAbsOrigin()
  return {x=p.x,y=p.y,z=p.z}
 end
 return u.pos or {x=0,y=0,z=0}
end

local function toVector(p)
 if Vector then return Vector(p.x or 0,p.y or 0,p.z or 0) end
 return {x=p.x or 0,y=p.y or 0,z=p.z or 0}
end

local function groundPos(p,unit)
 local v=toVector(p)
 if GetGroundPosition then return GetGroundPosition(v,unit) end
 return v
end

local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end

local function flatDir(from,to)
 local dx=(to.x or 0)-(from.x or 0)
 local dy=(to.y or 0)-(from.y or 0)
 local len=math.sqrt(dx*dx+dy*dy)
 if len<1 then return {x=1,y=0,z=0} end
 return {x=dx/len,y=dy/len,z=0}
end

local function getEM()
 return GameRules and GameRules.WinterEncounters or nil
end

local function createParticle(path,pos,owner,radius)
 return E.createParticle(path,pos,owner,radius,SESSION)
end

local function popParticle(path,pos,owner,radius)
 return E.popParticle(path,pos,owner,radius)
end

local function cutParticle(id,immediate)
 return E.cutParticle(id,immediate~=false)
end

local function playSound(soundName,unit,pos,trackLoop)
 return E.playSound(soundName,unit,pos,SESSION,trackLoop)
end

local function stopSound(soundName,unit)
 return E.stopSound(soundName,unit)
end

local function scheduleTimer(delay,fn,finish)
 return E.scheduleTimer(Mechanical.runtime.timers,delay,fn,finish,SESSION)
end

-- =========================================================================
-- Pure / Testable Core Mechanics (exercised by check_mechanical.lua)
-- =========================================================================

-- Strict Tinker ability cycle: Cog -> Rearm -> Rocket -> Rearm -> Cog (§2.3.8).
function Mechanical.nextCycleStep(step)
 if step=="cog" then return "rearm_after_cog"
 elseif step=="rearm_after_cog" then return "rocket"
 elseif step=="rocket" then return "rearm_after_rocket"
 else return "cog" end
end

-- Step a fixed straight-line projectile (no homing, no overshoot, optional terrain stop).
-- proj = { pos={x,y,z}, dir={x,y,z}, speed, traveled, maxDistance, moving }
function Mechanical.stepLinearProjectile(proj,dt,canStepFn)
 if not proj or not proj.moving then return false end
 local step=math.max(0,(proj.speed or 0)*(dt or 0))
 local remain=math.max(0,(proj.maxDistance or 0)-(proj.traveled or 0))
 if step>=remain then
  step=remain
  proj.moving=false
 end
 local nextPos={
  x=(proj.pos.x or 0)+(proj.dir.x or 0)*step,
  y=(proj.pos.y or 0)+(proj.dir.y or 0)*step,
  z=proj.pos.z or 0,
 }
 if canStepFn and not canStepFn(nextPos,proj.pos) then
  proj.moving=false
  return false
 end
 proj.prevPos={x=proj.pos.x or 0,y=proj.pos.y or 0,z=proj.pos.z or 0}
 proj.pos=nextPos
 proj.traveled=(proj.traveled or 0)+step
 return proj.moving
end

-- Resolve discrete Cog shock interaction when a unit enters cog.shockRadius (§2.3.8).
-- Returns:
--   { action="heal", heal=N, knockback=bool } for Clockwerk
--   { action="damage", damage=N, manaBurn=N, knockback=true } for Hero
--   nil if unit is already shocked by this cog or unaffected.
function Mechanical.resolveCogInteraction(cogState,target,cfg)
 local K=cfg or C.cog
 if not cogState or not target then return nil end
 local key=target.entindex and target:entindex() or target.id or tostring(target)
 cogState.shocked=cogState.shocked or {}
 if cogState.shocked[key] then return nil end

 local pos=getPos(target)
 if dist2D(cogState.pos,pos)>(K.shockRadius or 185) then return nil end

 local kind=target.wcTestKind or target.wc or target.kind
 local isHero=target.IsRealHero and target:IsRealHero() or target.isHero==true
 local sameTeam=(cogState.team~=nil and target.GetTeamNumber and target:GetTeamNumber()==cogState.team)
  or (cogState.team~=nil and target.team~=nil and target.team==cogState.team)

 -- Clockwerk receives an electrical discharge that HEALS instead of damaging (discrete shock, not aura)
 if kind=="clockwerk" and (sameTeam or cogState.team==nil) then
  cogState.shocked[key]=true
  return {
   action="heal",
   heal=K.clockwerkHeal or 240,
   knockback=K.knockbackClockwerkOnHeal==true,
  }
 end

 -- Opposing heroes take electrical shock damage + knockback (+ optional mana burn)
 if isHero and not sameTeam then
  cogState.shocked[key]=true
  return {
   action="damage",
   damage=K.heroDamage or 135,
   manaBurn=K.manaBurn or 0,
   knockback=true,
  }
 end
 return nil
end

-- Straight-line Rocket collision check against opposing heroes (no homing).
-- R7 + CIA Technical Research: swept segment-circle hit detection prevents fast rockets from tunneling between ticks
-- and deterministically picks the FIRST hero along prevPos -> pos.
function Mechanical.checkRocketHit(proj,heroes,hitRadius)
 local r=hitRadius or C.rocket.hitRadius or 115
 local startPos=proj.prevPos or proj.pos
 local hitHero=Spatial.firstSweptHit(startPos,proj.pos,heroes,r,function(h)
  if not isAlive(h) then return false end
  return not (h.IsInvulnerable and h:IsInvulnerable())
 end,getPos)
 return hitHero
end

-- =========================================================================
-- Smooth Knockback & Visual Telegraph Helpers
-- =========================================================================

local function applySmoothKnockback(source,victim,fromPos,distance,duration)
 if not isAlive(victim) then return end
 if victim.IsInvulnerable and victim:IsInvulnerable() then return end
 local okX,X=pcall(require,"winter.pack_common")
 local startPos=getPos(victim)
 local dir=flatDir(fromPos,startPos)
 local dest={
  x=startPos.x+dir.x*distance,
  y=startPos.y+dir.y*distance,
  z=startPos.z,
 }
 if okX and X and X.lock and X.safe and X.release then
  local m=X.lock(source,nil,victim,duration)
  if not m then return end
  local targetVec=X.safe(victim,toVector(startPos),toVector(dest))
  local p0=toVector(startPos)
  local t0=now()
  scheduleTimer(0,function()
   if not isAlive(victim) or not isValid(m) then return nil end
   local frac=math.min(1,(now()-t0)/math.max(0.05,duration))
   local cur=p0+(targetVec-p0)*frac
   cur=groundPos(cur,victim)
   if victim.SetAbsOrigin then victim:SetAbsOrigin(cur) end
   if frac<1 then return 0.03 end
   return nil
  end,function()
   X.release(victim,m)
  end)
 elseif victim.SetAbsOrigin then
  victim:SetAbsOrigin(groundPos(dest,victim))
  if FindClearSpaceForUnit then FindClearSpaceForUnit(victim,groundPos(dest,victim),true) end
 end
end

local function createLineTelegraph(startPos,dir,length,radius,count)
 local fxs={}
 local n=math.max(3,count or 5)
 for i=1,n do
  local frac=i/n
  local p=groundPos({
   x=startPos.x+dir.x*(length*frac),
   y=startPos.y+dir.y*(length*frac),
   z=startPos.z,
  },nil)
  local fx=createParticle(C.assets.particles.telegraph,p,nil,radius)
  if fx then fxs[#fxs+1]=fx end
 end
 return fxs
end

local function destroyTelegraph(fxs)
 for i=1,#(fxs or {}) do cutParticle(fxs[i]) end
end

local function cleanupProjectile(proj,reason)
 if not proj or proj.cleaned then return end
 proj.cleaned=true
 if proj.cancel then pcall(proj.cancel) proj.cancel=nil end
 for i=1,#(proj.particles or {}) do cutParticle(proj.particles[i]) end
 proj.particles={}
 if isValid(proj.entity) and UTIL_Remove then pcall(UTIL_Remove,proj.entity) end
 proj.entity=nil
 local EM=getEM()
 if proj.hazardId and EM and EM.objects then
  EM:removeHazard(proj.hazardId,reason or "proj_ended")
 end
 if proj.objectId and EM and EM.objects then
  EM:destroyObject(proj.objectId,reason or "proj_ended",nil)
 end
 Mechanical.runtime.projectiles[proj.id]=nil
end

local function findOpposingHeroes(teamNum)
 local out={}
 local EM=getEM()
 if EM and EM.team then
  for _,h in pairs(EM.team) do
   if isAlive(h) and (not h.GetTeamNumber or h:GetTeamNumber()~=teamNum) then
    out[#out+1]=h
   end
  end
 end
 if FindUnitsInRadius then
  local all=FindUnitsInRadius(teamNum,Vector(0,0,0),nil,FIND_UNITS_EVERYWHERE,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_NONE,FIND_CLOSEST,false)
  local seen={}
  for _,h in ipairs(out) do seen[h]=true end
  for _,h in ipairs(all or {}) do
   if isAlive(h) and h:IsRealHero() and not seen[h] then
    seen[h]=true
    out[#out+1]=h
   end
  end
 end
 return out
end

local function findNearbyClockwerks(origin,radius,teamNum)
 local out={}
 if FindUnitsInRadius then
  local units=FindUnitsInRadius(teamNum,toVector(origin),nil,radius,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_NONE,FIND_ANY_ORDER,false)
  for _,u in ipairs(units or {}) do
   if isAlive(u) and (u.wc=="clockwerk" or u.wcTestKind=="clockwerk") then
    out[#out+1]=u
   end
  end
 end
 return out
end

-- =========================================================================
-- Tinker Abilities: Cog (linear + 2s dwell), Rocket (linear), Rearm (anim+sound)
-- =========================================================================

local function pickAimPoint(tinker,explicitPos)
 if explicitPos then return explicitPos end
 local tPos=getPos(tinker)
 local teamNum=tinker.GetTeamNumber and tinker:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local heroes=findOpposingHeroes(teamNum)
 local best,bestD=nil,math.huge
 for _,h in ipairs(heroes) do
  local d=dist2D(tPos,getPos(h))
  if d<bestD then bestD=d best=h end
 end
 if best then return getPos(best) end
 -- Fallback: aim along Tinker's facing direction (useful in standalone sandbox tests)
 local fwd=tinker.GetForwardVector and tinker:GetForwardVector() or {x=1,y=0,z=0}
 return {x=tPos.x+(fwd.x or 1)*600,y=tPos.y+(fwd.y or 0)*600,z=tPos.z}
end

local function spawnCogProjectile(tinker,startPos,dir)
 Mechanical.runtime.seq=Mechanical.runtime.seq+1
 local id="mech_cog_"..Mechanical.runtime.seq
 local teamNum=tinker.GetTeamNumber and tinker:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local gp=groundPos(startPos,tinker)
 local ent=nil
 if CreateUnitByName then
  ent=CreateUnitByName(C.cog.unitName,gp,false,tinker,tinker,teamNum)
  if isValid(ent) then
   if ent.SetForwardVector then ent:SetForwardVector(toVector(dir)) end
   if ent.AddNewModifier then
    ent:AddNewModifier(tinker,nil,"modifier_wc_mech_projectile",{})
   end
  end
 end
 local fx=createParticle(C.assets.particles.cogAmbient,gp,ent,C.cog.shockRadius)
 playSound(C.assets.sounds.cogLaunch,ent or tinker,gp)

 local proj={
  id=id,
  kind="cog",
  owner=tinker,
  team=teamNum,
  entity=ent,
  pos={x=gp.x or startPos.x,y=gp.y or startPos.y,z=gp.z or startPos.z or 0},
  dir=dir,
  speed=C.cog.speed,
  traveled=0,
  maxDistance=C.cog.distance,
  moving=true,
  dwellEndsAt=nil,
  shocked={},
  particles=fx and {fx} or {},
  cleaned=false,
 }
 Mechanical.runtime.projectiles[id]=proj

 local EM=getEM()
 if EM and EM.objects then
  local hz=EM:registerHazard({
   id=id.."_hz",
   kind="tinker_cog",
   shape="circle",
   pos=proj.pos,
   radius=C.cog.shockRadius,
   owner=tinker,
   expiresAt=now()+(C.cog.distance/C.cog.speed)+C.cog.dwellDuration+1.0,
   dps=0,
   severity=3,
   telegraph=false,
   tags={"mechanical","cog"},
  })
  if hz then proj.hazardId=hz.id end
 end

 local function triggerShockOnUnit(u,res)
  if not res then return end
  local uPos=getPos(u)
  -- Burst FX (never tracked in E.createParticle session, avoiding double-release on clearAll).
  -- vpcf_raw_meta_s2v.json confirms rattletrap_cog_attack.vpcf binds CP1 via CreateOnModel/LockToBone.
  -- Exact attach_hitloc / CP8 / CP9 semantics remain L3-unverified.
  if ParticleManager then
   local cogEnt=isValid(ent) and ent or nil
   local shockFx=ParticleManager:CreateParticle(C.assets.particles.cogShock,cogEnt and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,cogEnt)
   if shockFx~=nil and shockFx~=false then
    if cogEnt and ParticleManager.SetParticleControlEnt then
     ParticleManager:SetParticleControlEnt(shockFx,0,cogEnt,PATTACH_ABSORIGIN_FOLLOW,"attach_hitloc",toVector(proj.pos),true)
    else
     ParticleManager:SetParticleControl(shockFx,0,toVector(proj.pos))
    end
    if isValid(u) and ParticleManager.SetParticleControlEnt then
     ParticleManager:SetParticleControlEnt(shockFx,1,u,PATTACH_POINT_FOLLOW,"attach_hitloc",toVector(uPos),true)
    else
     ParticleManager:SetParticleControl(shockFx,1,toVector(uPos))
    end
    ParticleManager:ReleaseParticleIndex(shockFx)
   end
  end
  playSound(C.assets.sounds.cogShock,u,uPos)

  local dmgAttacker=(isValid(tinker) and tinker) or u
  local lockSrc=(isValid(tinker) and tinker) or nil
  if res.action=="heal" then
   if u.Heal then u:Heal(res.heal,dmgAttacker)
   elseif u.SetHealth and u.GetMaxHealth then u:SetHealth(math.min(u:GetMaxHealth(),u:GetHealth()+res.heal)) end
   popParticle(C.assets.particles.cogHeal,uPos,u,120)
   if res.knockback then
    applySmoothKnockback(lockSrc,u,proj.pos,C.cog.knockbackDistance,C.cog.knockbackDuration)
   end
   if EM and EM.events then
    EM.events:emit("mech_cog_heal_clockwerk",{cogId=id,clockwerk=u,heal=res.heal,knockback=res.knockback})
   end
  elseif res.action=="damage" then
   if ApplyDamage then
    ApplyDamage({victim=u,attacker=dmgAttacker,damage=res.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if res.manaBurn and res.manaBurn>0 and u.Script_ReduceMana then
    pcall(function() u:Script_ReduceMana(res.manaBurn,nil) end)
   end
   if res.knockback then
    applySmoothKnockback(lockSrc,u,proj.pos,C.cog.knockbackDistance,C.cog.knockbackDuration)
   end
   if EM and EM.events then
    EM.events:emit("mech_cog_hit_hero",{cogId=id,hero=u,damage=res.damage,manaBurn=res.manaBurn})
   end
  end
 end

 local lastT=now()
 proj.cancel=scheduleTimer(C.cog.stepInterval,function()
  if proj.cleaned then return nil end
  if proj.entity and not isValid(proj.entity) then
   cleanupProjectile(proj,"entity_removed")
   return nil
  end
  local t=now()
  local dt=math.max(0.01,math.min(0.1,t-lastT))
  lastT=t

  if proj.moving then
   local canStep=nil
   if GridNav and GridNav.IsTraversable then
    canStep=function(np,prevP)
     local gpNext=groundPos(np,nil)
     return GridNav:IsTraversable(gpNext) and (not GridNav.IsBlocked or not GridNav:IsBlocked(gpNext)) and math.abs((gpNext.z or 0)-(prevP.z or 0))<=115
    end
   end
   Mechanical.stepLinearProjectile(proj,dt,canStep)
   local gpNow=groundPos(proj.pos,ent)
   proj.pos={x=gpNow.x or proj.pos.x,y=gpNow.y or proj.pos.y,z=gpNow.z or proj.pos.z or 0}
   if isValid(ent) and ent.SetAbsOrigin then ent:SetAbsOrigin(gpNow)
   elseif fx and ParticleManager then ParticleManager:SetParticleControl(fx,0,gpNow) end
   if proj.hazardId and EM and EM.objects then
    EM.objects:updateHazard(proj.hazardId,{pos=proj.pos})
   end
   if not proj.moving then
    -- Cog finished moving: remains stationary for exactly 2.0 seconds (§2.3.8)
    proj.dwellEndsAt=t+C.cog.dwellDuration
   end
  elseif proj.dwellEndsAt and t>=proj.dwellEndsAt then
   cleanupProjectile(proj,"cog_dwell_expired")
   return nil
  end

  -- Check electrical discharge against heroes AND friendly Clockwerk units
  for _,h in ipairs(findOpposingHeroes(teamNum)) do
   local res=Mechanical.resolveCogInteraction(proj,h,C.cog)
   if res then triggerShockOnUnit(h,res) end
  end
  for _,cw in ipairs(findNearbyClockwerks(proj.pos,C.cog.shockRadius+40,teamNum)) do
   local res=Mechanical.resolveCogInteraction(proj,cw,C.cog)
   if res then triggerShockOnUnit(cw,res) end
  end

  return C.cog.stepInterval
 end,function()
  cleanupProjectile(proj,"cog_stopped")
 end)
 return proj
end

local function spawnRocketProjectile(tinker,startPos,dir)
 Mechanical.runtime.seq=Mechanical.runtime.seq+1
 local id="mech_rocket_"..Mechanical.runtime.seq
 local teamNum=tinker.GetTeamNumber and tinker:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local gp=groundPos(startPos,tinker)
 local ent=nil
 if CreateUnitByName then
  ent=CreateUnitByName(C.rocket.unitName,gp,false,tinker,tinker,teamNum)
  if isValid(ent) then
   if ent.SetForwardVector then ent:SetForwardVector(toVector(dir)) end
   if ent.AddNewModifier then
    ent:AddNewModifier(tinker,nil,"modifier_wc_mech_projectile",{})
   end
  end
 end
 local trailFx=createParticle(C.assets.particles.rocketTrail,gp,ent,nil)
 playSound(C.assets.sounds.rocketLaunch,ent or tinker,gp)

 local proj={
  id=id,
  kind="rocket",
  owner=tinker,
  team=teamNum,
  entity=ent,
  pos={x=gp.x or startPos.x,y=gp.y or startPos.y,z=gp.z or startPos.z or 0},
  dir=dir,
  speed=C.rocket.speed,
  traveled=0,
  maxDistance=C.rocket.distance,
  moving=true,
  particles=trailFx and {trailFx} or {},
  cleaned=false,
 }
 Mechanical.runtime.projectiles[id]=proj

 local EM=getEM()
 if EM and EM.objects then
  local endPos={
   x=proj.pos.x+dir.x*C.rocket.distance,
   y=proj.pos.y+dir.y*C.rocket.distance,
   z=proj.pos.z,
  }
  local hz=EM:registerHazard({
   id=id.."_hz",
   kind="tinker_rocket",
   shape="line",
   pos=proj.pos,
   endPos=endPos,
   width=C.rocket.hitRadius*2,
   radius=C.rocket.hitRadius,
   owner=tinker,
   expiresAt=now()+(C.rocket.distance/C.rocket.speed)+0.5,
   severity=4,
   telegraph=false,
   tags={"mechanical","rocket"},
  })
  if hz then proj.hazardId=hz.id end
 end

 local lastT=now()
 proj.cancel=scheduleTimer(C.rocket.stepInterval,function()
  if proj.cleaned then return nil end
  if proj.entity and not isValid(proj.entity) then
   cleanupProjectile(proj,"entity_removed")
   return nil
  end
  local t=now()
  local dt=math.max(0.01,math.min(0.1,t-lastT))
  lastT=t

  local canStep=nil
  if GridNav and GridNav.IsTraversable then
   canStep=function(np,prevP)
    local gpNext=groundPos(np,nil)
    return GridNav:IsTraversable(gpNext) and (not GridNav.IsBlocked or not GridNav:IsBlocked(gpNext)) and math.abs((gpNext.z or 0)-(prevP.z or 0))<=115
   end
  end
  local stillMoving=Mechanical.stepLinearProjectile(proj,dt,canStep)
  local gpNow=groundPos(proj.pos,ent)
  proj.pos={x=gpNow.x or proj.pos.x,y=gpNow.y or proj.pos.y,z=gpNow.z or proj.pos.z or 0}
  local flyPos=toVector({x=proj.pos.x,y=proj.pos.y,z=proj.pos.z+(C.rocket.heightOffset or 75)})
  if isValid(ent) and ent.SetAbsOrigin then
   ent:SetAbsOrigin(flyPos)
   if ent.SetForwardVector then ent:SetForwardVector(toVector(dir)) end
  elseif trailFx and ParticleManager then
   ParticleManager:SetParticleControl(trailFx,0,flyPos)
  end

  local hitHero=Mechanical.checkRocketHit(proj,findOpposingHeroes(teamNum),C.rocket.hitRadius)
  if hitHero then
   popParticle(C.assets.particles.rocketExplode,gpNow,nil,C.rocket.hitRadius)
   playSound(C.assets.sounds.rocketExplode,hitHero,gpNow)
   if ApplyDamage then
    ApplyDamage({victim=hitHero,attacker=(isValid(tinker) and tinker) or hitHero,damage=C.rocket.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if isAlive(hitHero) and hitHero.AddNewModifier then
    hitHero:AddNewModifier((isValid(tinker) and tinker) or nil,nil,"modifier_stunned",{duration=C.rocket.stunDuration})
   end
   if EM and EM.events then
    EM.events:emit("mech_rocket_hit_hero",{rocketId=id,hero=hitHero,damage=C.rocket.damage,stun=C.rocket.stunDuration})
   end
   cleanupProjectile(proj,"rocket_hit")
   return nil
  end

  if not stillMoving then
   popParticle(C.assets.particles.rocketExplode,gpNow,nil,C.rocket.hitRadius)
   playSound(C.assets.sounds.rocketExplode,nil,gpNow)
   cleanupProjectile(proj,"rocket_max_range")
   return nil
  end
  return C.rocket.stepInterval
 end,function()
  cleanupProjectile(proj,"rocket_stopped")
 end)
 return proj
end

local function ensureTinkerState(tinker)
 local st=Mechanical.runtime.tinkerStates[tinker]
 if not st then
  st={step="cog",busy=false,busyToken=nil,cycleRunning=false,cancel=nil,actionCancel=nil,actionCleanup=nil}
  Mechanical.runtime.tinkerStates[tinker]=st
 end
 return st
end

local function abortPendingTinkerAction(tinker,st)
 if not st then return end
 local cleanup=st.actionCleanup
 st.actionCleanup=nil
 if st.actionCancel then pcall(st.actionCancel) st.actionCancel=nil end
 if cleanup then pcall(cleanup) end
 st.busy=false
 if st.busyToken then
  E.releaseBusy(tinker,st.busyToken)
  st.busyToken=nil
 elseif isValid(tinker) then
  E.releaseBusy(tinker,tinker.wcBusyToken)
 end
end

local function stopRearmMedia(tinker,rearmFx,rearmSoundRec)
 if rearmFx then cutParticle(rearmFx,true) end
 if rearmSoundRec then
  E.stopTrackedSound(rearmSoundRec)
 else
  stopSound(C.assets.sounds.rearm,tinker)
 end
end

function Mechanical.castCog(tinker,aimPos,onDone)
 if not isAlive(tinker) then return false,"Tinker мёртв" end
 local st=ensureTinkerState(tinker)
 abortPendingTinkerAction(tinker,st)
 local busyToken=E.acquireBusy(tinker,"tinker_cog")
 st.busy=true
 st.busyToken=busyToken

 local origin=getPos(tinker)
 local targetPos=pickAimPoint(tinker,aimPos)
 local dir=flatDir(origin,targetPos)
 if tinker.Stop then tinker:Stop() end
 if tinker.FaceTowards then tinker:FaceTowards(toVector(targetPos)) end
 if tinker.StartGesture then pcall(function() tinker:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end

 local teleFx=createLineTelegraph(origin,dir,C.cog.distance,C.cog.shockRadius*0.55,5)
 local cleaned=false
 local function finishAction()
  if cleaned then return end
  cleaned=true
  destroyTelegraph(teleFx)
  if st.busyToken==busyToken then
   st.actionCancel=nil
   st.actionCleanup=nil
   st.busy=false
   st.busyToken=nil
   E.releaseBusy(tinker,busyToken)
  end
 end
 st.actionCleanup=finishAction
 st.actionCancel=scheduleTimer(C.cog.windup,function()
  finishAction()
  if isAlive(tinker) and not (tinker.IsStunned and tinker:IsStunned()) and not (tinker.IsHexed and tinker:IsHexed()) then
   local launchPos={x=origin.x+dir.x*90,y=origin.y+dir.y*90,z=origin.z}
   spawnCogProjectile(tinker,launchPos,dir)
  end
  if onDone then pcall(onDone) end
  return nil
 end,function()
  finishAction()
 end)
 return true,"Tinker запускает ког"
end

function Mechanical.castRocket(tinker,aimPos,onDone)
 if not isAlive(tinker) then return false,"Tinker мёртв" end
 local st=ensureTinkerState(tinker)
 abortPendingTinkerAction(tinker,st)
 local busyToken=E.acquireBusy(tinker,"tinker_rocket")
 st.busy=true
 st.busyToken=busyToken

 local origin=getPos(tinker)
 local targetPos=pickAimPoint(tinker,aimPos)
 local dir=flatDir(origin,targetPos)
 if tinker.Stop then tinker:Stop() end
 if tinker.FaceTowards then tinker:FaceTowards(toVector(targetPos)) end
 if tinker.StartGesture then pcall(function() tinker:StartGesture(ACT_DOTA_CAST_ABILITY_2) end) end

 local teleFx=createLineTelegraph(origin,dir,C.rocket.distance,C.rocket.hitRadius*0.85,6)
 local cleaned=false
 local function finishAction()
  if cleaned then return end
  cleaned=true
  destroyTelegraph(teleFx)
  if st.busyToken==busyToken then
   st.actionCancel=nil
   st.actionCleanup=nil
   st.busy=false
   st.busyToken=nil
   E.releaseBusy(tinker,busyToken)
  end
 end
 st.actionCleanup=finishAction
 st.actionCancel=scheduleTimer(C.rocket.windup,function()
  finishAction()
  if isAlive(tinker) and not (tinker.IsStunned and tinker:IsStunned()) and not (tinker.IsHexed and tinker:IsHexed()) then
   local launchPos={x=origin.x+dir.x*90,y=origin.y+dir.y*90,z=origin.z}
   spawnRocketProjectile(tinker,launchPos,dir)
  end
  if onDone then pcall(onDone) end
  return nil
 end,function()
  finishAction()
 end)
 return true,"Tinker запускает ракету"
end

-- Level-1 Rearm animation + sound ONLY (does NOT reset cooldowns, §2.3.8).
-- Guarantees StopSoundOn + particle destroy on natural end, interrupt, Tinker death, cycle stop, and clearAll.
function Mechanical.castRearm(tinker,onDone)
 if not isAlive(tinker) then return false,"Tinker мёртв" end
 local st=ensureTinkerState(tinker)
 abortPendingTinkerAction(tinker,st)
 local busyToken=E.acquireBusy(tinker,"tinker_rearm")
 st.busy=true
 st.busyToken=busyToken

 if tinker.Stop then tinker:Stop() end
 if tinker.StartGesture then
  local act=ACT_DOTA_TINKER_REARM1 or ACT_DOTA_CHANNEL_ABILITY_4 or ACT_DOTA_CAST_ABILITY_4
  pcall(function() tinker:StartGesture(act) end)
 end
 local rearmFx=createParticle(C.assets.particles.rearm,getPos(tinker),tinker,nil)
 local rearmSoundRec=playSound(C.assets.sounds.rearm,tinker,getPos(tinker),true)
 local cleaned=false
 local function finishRearm()
  if cleaned then return end
  cleaned=true
  stopRearmMedia(tinker,rearmFx,rearmSoundRec)
  rearmFx=nil
  rearmSoundRec=nil
  if st.busyToken==busyToken then
   st.actionCancel=nil
   st.actionCleanup=nil
   st.busy=false
   st.busyToken=nil
   E.releaseBusy(tinker,busyToken)
  end
 end
 st.actionCleanup=finishRearm

 local endAt=now()+C.tinker.rearmDuration
 st.actionCancel=scheduleTimer(0.15,function()
  if cleaned then return nil end
  if not isAlive(tinker) then
   finishRearm()
   if onDone then pcall(onDone,true) end
   return nil
  end
  if C.tinker.rearmInterruptibleByControl and ((tinker.IsStunned and tinker:IsStunned()) or (tinker.IsHexed and tinker:IsHexed()) or (tinker.IsSilenced and tinker:IsSilenced())) then
   finishRearm()
   if onDone then pcall(onDone,true) end
   return nil
  end
  if now()>=endAt then
   finishRearm()
   if onDone then pcall(onDone,false) end
   return nil
  end
  return 0.15
 end,function()
  finishRearm()
 end)
 return true,"Tinker выполняет Rearm (1 ур.)"
end

function Mechanical.stopTinkerCycle(tinker)
 local st=Mechanical.runtime.tinkerStates[tinker]
 if not st then
  stopSound(C.assets.sounds.rearm,tinker)
  return true,"Цикл уже остановлен"
 end
 st.cycleRunning=false
 if st.cancel then pcall(st.cancel) st.cancel=nil end
 abortPendingTinkerAction(tinker,st)
 stopSound(C.assets.sounds.rearm,tinker)
 return true,"Цикл Tinker остановлен"
end

function Mechanical.startTinkerCycle(tinker,ignoreAiPause)
 if not isAlive(tinker) then return false,"Tinker мёртв" end
 local st=ensureTinkerState(tinker)
 if st.cycleRunning then return true,"Цикл Tinker уже запущен" end
 st.cycleRunning=true
 st.forcedCycle=ignoreAiPause==true
 st.nextActionAt=now()+(ignoreAiPause and 0.1 or C.tinker.initialCastDelay)

 st.cancel=scheduleTimer(C.tinker.thinkInterval,function()
  if not st.cycleRunning or not isAlive(tinker) then
   st.cycleRunning=false
   abortPendingTinkerAction(tinker,st)
   stopSound(C.assets.sounds.rearm,tinker)
   return nil
  end
  local A=require("winter.arena")
  if not st.forcedCycle and (A.aiPaused or tinker.wcAiPaused) then
   return C.tinker.thinkInterval
  end
  if st.busy then return C.tinker.thinkInterval end
  if (tinker.IsStunned and tinker:IsStunned()) or (tinker.IsHexed and tinker:IsHexed()) then
   return C.tinker.thinkInterval
  end

  local t=now()
  if t<(st.nextActionAt or 0) then
   -- Keep Tinker comfortably within preferred firing band without attacking
   local aim=pickAimPoint(tinker,nil)
   local d=dist2D(getPos(tinker),aim)
   if d>C.tinker.preferredMaxRange and tinker.MoveToPosition then
    tinker:MoveToPosition(groundPos(aim,tinker))
   elseif d<=C.tinker.preferredMaxRange and tinker.Stop then
    tinker:Stop()
   end
   return C.tinker.thinkInterval
  end

  local curStep=st.step
  st.step=Mechanical.nextCycleStep(curStep)
  if curStep=="cog" then
   Mechanical.castCog(tinker,nil,function() st.nextActionAt=now()+0.15 end)
  elseif curStep=="rocket" then
   Mechanical.castRocket(tinker,nil,function() st.nextActionAt=now()+0.15 end)
  else
   -- rearm_after_cog or rearm_after_rocket
   Mechanical.castRearm(tinker,function() st.nextActionAt=now()+C.tinker.postRearmGap end)
  end
  return C.tinker.thinkInterval
 end,function()
  st.cycleRunning=false
 end)
 return true,"Запущен цикл Tinker (Ког -> Rearm -> Ракета -> Rearm)"
end

function Mechanical.clearAll(reason)
 local projIds={}
 for id in pairs(Mechanical.runtime.projectiles) do projIds[#projIds+1]=id end
 for i=1,#projIds do cleanupProjectile(Mechanical.runtime.projectiles[projIds[i]],reason or "clear_all") end
 Mechanical.runtime.projectiles={}

 local tinkers={}
 for u in pairs(Mechanical.runtime.tinkerStates) do tinkers[#tinkers+1]=u end
 for i=1,#tinkers do
  Mechanical.stopTinkerCycle(tinkers[i])
 end
 Mechanical.runtime.tinkerStates={}

 E.cancelBucket(Mechanical.runtime.timers)
 E.clearSession(SESSION,true)
 local EM=getEM()
 if EM and EM.events then
  for _,rec in ipairs(Mechanical.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Mechanical.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration (§2.3.8 + §5)
-- =========================================================================

function Mechanical.buildDefinition()
 return {
  id=C.encounter.id,
  title=C.encounter.title,
  kind="normal",
  useActDensity=true,
  duration=C.encounter.duration,
  pool=C.encounter.pool,
  captain="tinker",
  captainAt=C.encounter.captainAt,
  limits={
   maxTotalEnemies=C.encounter.maxTotalEnemies,
   perKindCap={tinker=C.encounter.maxTinkers},
  },
  onStart=function(manager,state)
   Mechanical.clearAll("encounter_start")
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit and (d.kind=="tinker" or d.unit.wc=="tinker" or Mechanical.runtime.tinkerStates[d.unit]) then
     Mechanical.stopTinkerCycle(d.unit)
    end
   end)
   Mechanical.runtime.eventTokens[#Mechanical.runtime.eventTokens+1]={kind="unit_died",token=tok}
   state.mechCtx={nextExtraTinkerAt=now()+C.encounter.captainAt+C.encounter.tinkerReinforceInterval}
   manager:queueGroup({
    groupId="mech_start",
    waveIndex=0,
    count=C.encounter.initialWaveCount+(state.participants or 1),
    pool=C.encounter.pool,
    category="ordinary",
    telegraphed=true,
   })
   manager:scheduleCaptain("tinker",C.encounter.captainAt)
   manager:setReinforcementPolicy({
    enabled=true,
    useActDensity=true,
    baseCount=C.encounter.reinforceBase,
    interval=C.encounter.reinforceInterval,
    minInterval=C.encounter.reinforceMinInterval,
    cap=state.liveCap or C.encounter.maxTotalEnemies,
    pool=C.encounter.pool,
    firstDelay=C.encounter.reinforceInterval,
   })
  end,
  onTick=function(manager,state,dt,world)
   -- Stop any Tinker state whose unit died without firing unit_died
   local known={}
   for u in pairs(Mechanical.runtime.tinkerStates) do known[#known+1]=u end
   for i=1,#known do
    if not isAlive(known[i]) then Mechanical.stopTinkerCycle(known[i]) end
   end
   -- Ensure every active Tinker in the arena runs its strict Cog -> Rearm -> Rocket -> Rearm cycle
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if isAlive(u) and u.wc=="tinker" then
     local st=Mechanical.runtime.tinkerStates[u]
     if not st then
      Mechanical.startTinkerCycle(u,false)
     end
    end
   end
   -- Spawn additional rare Tinker captains up to maxTinkers (4-5)
   local mc=state.mechCtx
   local t=now()
   if mc and t>=mc.nextExtraTinkerAt then
    mc.nextExtraTinkerAt=t+C.encounter.tinkerReinforceInterval
    local curTinkers=(world and world.enemyCountsByKind and world.enemyCountsByKind.tinker) or 0
    if curTinkers<C.encounter.maxTinkers then
     manager:queueGroup({
      groupId="mech_tinker",
      waveIndex=(state.wave or 0)+1,
      count=1,
      unitKind="tinker",
      category="captain",
      telegraphed=true,
     })
    end
   end
  end,
  onCleanup=function(manager,state,reason)
   Mechanical.clearAll(reason)
  end,
 }
end

function Mechanical.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({
  kind="gaoler",
  unitName="npc_winter_gaoler",
  title="Galvanite Gaoler (Мелкий)",
  encounterId="mechanical",
  category="ordinary",
  supportsAlly=true,
  supportsEnemy=true,
  abilities={},
 })
 TT:registerUnit({
  kind="clockwerk",
  unitName="npc_winter_clockwerk",
  title="Clockwerk (Средний)",
  encounterId="mechanical",
  category="medium",
  supportsAlly=true,
  supportsEnemy=true,
  abilities={},
 })
 TT:registerUnit({
  kind="tinker",
  unitName="npc_winter_tinker",
  title="Tinker (Капитан)",
  encounterId="mechanical",
  category="captain",
  supportsAlly=true,
  supportsEnemy=true,
  abilities={
   {id="cog",label="Запустить ког",run=function(u,ctx) return Mechanical.castCog(u,nil) end},
   {id="rocket",label="Запустить ракету",run=function(u,ctx) return Mechanical.castRocket(u,nil) end},
   {id="rearm",label="Rearm (анимация 1 ур.)",run=function(u,ctx) return Mechanical.castRearm(u) end},
   {id="cycle_start",label="Запустить цикл Tinker",run=function(u,ctx) return Mechanical.startTinkerCycle(u,true) end},
   {id="cycle_stop",label="Остановить цикл Tinker",run=function(u,ctx) return Mechanical.stopTinkerCycle(u) end},
  },
 })

 local function findSelectedTinker(ctx)
  if isAlive(ctx.targetUnit) and (ctx.targetUnit.wc=="tinker" or ctx.targetUnit.wcTestKind=="tinker") then
   return ctx.targetUnit
  end
  for _,u in ipairs((ctx.tools and ctx.tools.spawnedUnits) or {}) do
   if isAlive(u) and (u.wc=="tinker" or u.wcTestKind=="tinker") then return u end
  end
  for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
   if isAlive(u) and u.wc=="tinker" then return u end
  end
  return nil
 end

 TT:registerProvider({
  id="mechanical",
  title=C.encounter.title,
  category="encounters",
  kind="encounter",
  getState=function(ctx)
   local cogs,rockets,tinkers=0,0,0
   for _,p in pairs(Mechanical.runtime.projectiles) do
    if p.kind=="cog" then cogs=cogs+1 elseif p.kind=="rocket" then rockets=rockets+1 end
   end
   for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
    if isAlive(u) and u.wc=="tinker" then tinkers=tinkers+1 end
   end
   return {activeCogs=cogs,activeRockets=rockets,tinkerCount=tinkers,maxTinkers=C.encounter.maxTinkers}
  end,
  actions={
   {
    id="mech.start",label="Запустить Механическую комнату",
    run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="mechanical"}) end,
   },
   {
    id="mech.stop",label="Остановить Механическую комнату",requiresTarget="encounter",
    run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end,
   },
   {
    id="mech.restart",label="Перезапустить Механическую комнату",
    run=function(ctx)
     ctx.tools.selectedEncounter[ctx.playerId]="mechanical"
     return ctx.tools:execute(ctx.playerId,"encounter.restart",{})
    end,
   },
   {
    id="mech.spawn_gaoler",label="Создать Galvanite Gaoler",
    params={{name="count",type="number",default=1,min=1,max=10},{name="side",type="string",default="enemy"}},
    run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="gaoler",side=p.side or "enemy",count=p.count or 1}) end,
   },
   {
    id="mech.spawn_clockwerk",label="Создать Clockwerk",
    params={{name="count",type="number",default=1,min=1,max=10},{name="side",type="string",default="enemy"}},
    run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="clockwerk",side=p.side or "enemy",count=p.count or 1}) end,
   },
   {
    id="mech.spawn_tinker",label="Создать Tinker",
    params={{name="count",type="number",default=1,min=1,max=5},{name="side",type="string",default="enemy"}},
    run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="tinker",side=p.side or "enemy",count=p.count or 1}) end,
   },
   {
    id="mech.cast_cog",label="Tinker: запустить ког",requiresTarget="none",
    isAvailable=function(ctx) return findSelectedTinker(ctx)~=nil end,
    run=function(ctx)
     local t=findSelectedTinker(ctx)
     if not t then return false,"Сначала создайте или выберите Tinker" end
     return Mechanical.castCog(t,nil)
    end,
   },
   {
    id="mech.cast_rocket",label="Tinker: запустить ракету",requiresTarget="none",
    isAvailable=function(ctx) return findSelectedTinker(ctx)~=nil end,
    run=function(ctx)
     local t=findSelectedTinker(ctx)
     if not t then return false,"Сначала создайте или выберите Tinker" end
     return Mechanical.castRocket(t,nil)
    end,
   },
   {
    id="mech.cast_rearm",label="Tinker: воспроизвести Rearm",requiresTarget="none",
    isAvailable=function(ctx) return findSelectedTinker(ctx)~=nil end,
    run=function(ctx)
     local t=findSelectedTinker(ctx)
     if not t then return false,"Сначала создайте или выберите Tinker" end
     return Mechanical.castRearm(t)
    end,
   },
   {
    id="mech.cycle_start",label="Tinker: запустить полный цикл",requiresTarget="none",
    isAvailable=function(ctx) return findSelectedTinker(ctx)~=nil end,
    run=function(ctx)
     local t=findSelectedTinker(ctx)
     if not t then return false,"Сначала создайте или выберите Tinker" end
     return Mechanical.startTinkerCycle(t,true)
    end,
   },
   {
    id="mech.cycle_stop",label="Tinker: остановить цикл",requiresTarget="none",
    isAvailable=function(ctx) return findSelectedTinker(ctx)~=nil end,
    run=function(ctx)
     local t=findSelectedTinker(ctx)
     if not t then return false,"Нет активного Tinker" end
     return Mechanical.stopTinkerCycle(t)
    end,
   },
   {
    id="mech.toggle_ai",label="Механика: вкл/выкл ИИ",
    params={{name="enabled",type="string",default="toggle"}},
    run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"rule.toggle_enemy_ai",p) end,
   },
   {
    id="mech.heal_all",label="Механика: восстановить HP",
    run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.heal_foes",{}) end,
   },
   {
    id="mech.clear_all",label="Очистить юнитов, коги и ракеты",
    run=function(ctx)
     Mechanical.clearAll("mech_clear_all")
     ctx.tools:execute(ctx.playerId,"unit.clear_all",{})
     return ctx.tools:execute(ctx.playerId,"encounter.clear",{})
    end,
   },
  },
 })
end

function Mechanical.precache(ctx)
 for _,unitName in ipairs(C.assets.units) do
  PrecacheUnitByNameSync(unitName,ctx)
 end
 for _,modelPath in pairs(C.assets.models) do
  PrecacheResource("model",modelPath,ctx)
 end
 for _,fxPath in pairs(C.assets.particles) do
  PrecacheResource("particle",fxPath,ctx)
 end
 for _,snd in ipairs(C.assets.soundfiles) do
  PrecacheResource("soundfile",snd,ctx)
 end
end

function Mechanical.init(testTools)
 Mods.init()
 Registry.register(Mechanical.buildDefinition())
 Mechanical.registerTestTools(testTools or (GameRules and GameRules.WinterTestTools))
end

return Mechanical
