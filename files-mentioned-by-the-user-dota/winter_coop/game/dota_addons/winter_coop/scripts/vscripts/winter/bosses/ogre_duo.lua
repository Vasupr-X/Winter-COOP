-- Boss 2.4.1: Ogre Brute & Ogre Frostmage (Громила и Чародей).
-- Built on top of winter/encounters/* infrastructure without implementing AI Director.
local C=require("winter.bosses.ogre_duo_cfg")
local Mods=require("winter.bosses.ogre_duo_modifiers")
local ArenaCfg=require("winter.arena_cfg")
local Registry=require("winter.encounters.registry")
local BossImmunity=require("winter.boss_immunity")

local OgreDuo={}

-- Verified patch-7052 native neutral ogre VFX (replaces stretched wisp_tether ground telegraph).
local POLISH_FX={
 telegraphDebris="particles/neutral_fx/ogre_bruiser_smash_telegraph_debris.vpcf",
 telegraphRocks="particles/neutral_fx/ogre_bruiser_smash_telegraph_rocks.vpcf",
 groundImpact="particles/neutral_fx/ogre_bruiser_smash_ground_impact.vpcf",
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

local function flatDir(from,to)
 local dx=(to.x or 0)-(from.x or 0)
 local dy=(to.y or 0)-(from.y or 0)
 local len=math.sqrt(dx*dx+dy*dy)
 if len<1 then return Vector(1,0,0) end
 return Vector(dx/len,dy/len,0)
end

local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end

local function safeGround(u,from,to,mgr)
 local center=mgr and mgr.arena and mgr.arena.center or nil
 local clamped=center and ArenaCfg.clampPointToCourt(center,to) or to
 if not GridNav then return clamped end
 local X=require("winter.pack_common")
 return X.safe(u,from,clamped)
end

local function createParticle(mgr,path,pos,owner,radius)
 if not ParticleManager then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner and pos then ParticleManager:SetParticleControl(id,0,pos) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 if mgr and mgr.trackParticle then mgr:trackParticle(id) end
 return id
end

local function popParticle(path,pos,owner,radius)
 if not ParticleManager then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner and pos then ParticleManager:SetParticleControl(id,0,pos) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 ParticleManager:ReleaseParticleIndex(id)
 return id
end

local function cutParticle(mgr,id)
 if not id then return end
 if mgr and mgr.releaseParticle then
  mgr:releaseParticle(id)
 elseif ParticleManager then
  if mgr and mgr.untrackParticle then mgr:untrackParticle(id) end
  ParticleManager:DestroyParticle(id,false)
  ParticleManager:ReleaseParticleIndex(id)
 end
end

local function runTimer(ctx,delay,fn,finish)
 local cancelled=false
 local done=false
 local function runFinish(aborted)
  if done then return end
  done=true
  if finish then pcall(finish,aborted) end
 end
 local cancel=function()
  cancelled=true
  runFinish(true)
 end
 ctx.manager:trackTimer(cancel)
 if not GameRules or not GameRules.GetGameModeEntity then return cancel end
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_ogre"),function()
  if cancelled or ctx.cleaned then
   runFinish(true)
   return nil
  end
  if GameRules:IsGamePaused() then return 0.03 end
  local ok,nextDelay=pcall(fn)
  if not ok then
   print("[WC][OgreDuo] timer error: "..tostring(nextDelay))
   runFinish(true)
   return nil
  end
  if nextDelay then return nextDelay end
  runFinish(false)
  return nil
 end,delay)
 return cancel
end

local function aliveHeroesFromWorld(world,team)
 local list={}
 if world and world.heroes then
  for _,hs in ipairs(world.heroes) do
   if hs.alive and isAlive(hs.entity) then list[#list+1]=hs.entity end
  end
 elseif team then
  for _,h in pairs(team) do
   if isAlive(h) then list[#list+1]=h end
  end
 end
 return list
end

local function pickHeroTarget(origin,heroes,hint,minDist,maxDist)
 if hint and hint.target and isAlive(hint.target) then return hint.target end
 local best,bestScore=nil,-math.huge
 for _,h in ipairs(heroes) do
  local p=h.GetAbsOrigin and h:GetAbsOrigin() or h.pos
  local d=dist2D(origin,p)
  if (not minDist or d>=minDist) and (not maxDist or d<=maxDist) then
   -- Prefer targets cleanly in range without omniscience/perfect prediction
   local score=-math.abs(d-((minDist or 0)+(maxDist or 900))*0.5)
   if score>bestScore then bestScore=score best=h end
  end
 end
 if best then return best end
 return heroes[1]
end

-- =========================================================================
-- Pure / Testable Core Helpers (also exercised by check_ogre_duo.lua)
-- =========================================================================

-- Compute 2 rock landing targets per alive hero (8 rocks for 4 heroes).
function OgreDuo.computeRocksForHeroes(origin,heroPositions,cfg)
 local B=cfg or C.brute
 local rocks={}
 local perHero=B.rocksPerHero or 2
 for i,hp in ipairs(heroPositions or {}) do
  for k=1,perHero do
   local angle=(i*1.7+k*2.39996)
   local scatter=(k==1) and 0 or (B.rockScatter or 210)
   local tx=(hp.x or 0)+math.cos(angle)*scatter
   local ty=(hp.y or 0)+math.sin(angle)*scatter
   local tz=hp.z or origin.z or 0
   rocks[#rocks+1]={
    heroIndex=i,
    rockIndex=k,
    from={x=origin.x or 0,y=origin.y or 0,z=origin.z or 0},
    to={x=tx,y=ty,z=tz},
   }
  end
 end
 return rocks
end

-- Compute progressive segment positions for a single growing Fissure.
function OgreDuo.computeFissureSegments(startPos,dir,cfg)
 local B=cfg or C.brute
 local segs={}
 local count=B.fissureSegments or 8
 local step=B.fissureStepLength or 115
 local dx,dy=dir.x or 1,dir.y or 0
 local len=math.sqrt(dx*dx+dy*dy)
 if len<0.001 then dx,dy=1,0 else dx,dy=dx/len,dy/len end
 for i=1,count do
  segs[i]={
   index=i,
   x=(startPos.x or 0)+dx*(i*step),
   y=(startPos.y or 0)+dy*(i*step),
   z=startPos.z or 0,
  }
 end
 return segs
end

-- Decide which boss should receive the single transferable Frost Shield.
-- Returns "ogre_brute" or "ogre_frostmage" or nil.
function OgreDuo.chooseShieldRecipient(currentHolder,bruteAlive,bruteHpPct,mageAlive,mageHpPct,mageChanneling,hint,cfg)
 local M=cfg or C.mage
 if hint and (hint.targetBoss=="ogre_brute" or hint.targetBoss=="ogre_frostmage") then
  if hint.targetBoss=="ogre_brute" and bruteAlive then return "ogre_brute" end
  if hint.targetBoss=="ogre_frostmage" and mageAlive then return "ogre_frostmage" end
 end
 if not bruteAlive and not mageAlive then return nil end
 if bruteAlive and not mageAlive then return "ogre_brute" end
 if mageAlive and not bruteAlive then return "ogre_frostmage" end
 if not currentHolder then
  return (mageHpPct<bruteHpPct) and "ogre_frostmage" or "ogre_brute"
 end
 if mageChanneling and currentHolder~="ogre_frostmage" then
  return "ogre_frostmage"
 end
 local gap=M.shieldSwitchHpGap or 10
 if currentHolder=="ogre_brute" and mageHpPct+gap<bruteHpPct then
  return "ogre_frostmage"
 elseif currentHolder=="ogre_frostmage" and bruteHpPct+gap<mageHpPct then
  return "ogre_brute"
 end
 -- Alternate if current holder is healthy enough and transfer cooldown elapsed
 return currentHolder=="ogre_brute" and "ogre_frostmage" or "ogre_brute"
end

-- Determine whether an event should interrupt Frostmage's Heal Beam.
function OgreDuo.shouldInterruptHeal(reason,damageAccum,cfg)
 local M=cfg or C.mage
 if reason=="brute_friendly_hit" then return M.interruptOnBruteHit~=false end
 if reason=="stun" or reason=="hex" or reason=="silence" then return M.interruptOnStun~=false end
 if reason=="range_break" or reason=="target_dead" or reason=="boss_died" then return true end
 if reason=="hero_damage" then
  local th=M.interruptDamageThreshold or 0
  return th>0 and (damageAccum or 0)>=th
 end
 return false
end

-- =========================================================================
-- Shared Boss Interaction Helpers (Friendly Fire + Single Frost Shield)
-- =========================================================================

local function log(stage,...)
 print("[WC][Duo]",string.format("%.2f",now()),stage,...)
end

local function hit(u,caster,amount,kind,tag)
 local name,p=u:GetUnitName(),u:GetAbsOrigin()
 local actual=ApplyDamage({victim=u,attacker=caster,damage=amount,damage_type=kind})
 log("hit",tag,name,p,actual)
end

local function mark(ctx,p,r,seconds)
 local q=GetGroundPosition(p,nil)
 log("area",q,r,seconds)
 -- The attack timer owns the warning through impact or cancellation.
 return createParticle(ctx.manager,C.assets.ring,q,nil,r)
end

-- Keep the phase manager's attack token until recovery ends.
local function prepare(ctx,boss,point,time,gesture)
 local u=boss.entity
 local atk=boss.activeAttack
 local origin=u:GetAbsOrigin()
 local dir=dist2D(origin,point)>1 and flatDir(origin,point) or u:GetForwardVector()
 log("prepare",atk.id,origin,point,time)
 u:Stop()
 u.wcDestination=nil
 u.wcBusy=true
 u:SetForwardVector(dir)
 u:AddNewModifier(u,nil,"modifier_wc_ogre_action_lock",{})
 atk.locked=true
 atk.origin,atk.dir,atk.gesture=origin,dir,gesture
 u:StartGestureWithPlaybackRate(gesture,math.min(1,0.65/time))
 log("lock",atk.id,origin,dir,point)
 return atk
end

local function execute(boss,atk)
 if not atk or boss.activeAttack~=atk or not isAlive(boss.entity) then return false end
 log("drift",atk.id,dist2D(atk.origin,boss.entity:GetAbsOrigin()),atk.dir:Dot(boss.entity:GetForwardVector()))
 atk.locked=false
 log("execute",atk.id,boss.entity:GetAbsOrigin(),boss.entity:GetForwardVector())
 return true
end

local function release(boss)
 local u=boss.entity
 if not isValid(u) then return end
 u.wcBusy=nil
 u:RemoveModifierByName("modifier_wc_ogre_action_lock")
end

local function recover(ctx,boss)
 local atk=boss.activeAttack
 if not atk or atk.recovering then return end
 atk.recovering=true
 log("recover",atk.id)
 boss.busyUntil=now()+C.encounter.recovery+1
 runTimer(ctx,C.encounter.recovery,function()
  if boss.activeAttack~=atk then return end
  release(boss)
  log("finish",atk.id)
  ctx.manager.bosses:finishAttack(boss.id,atk.id)
 end)
end

local function applyBruteFriendlyHit(ctx,impactPos,radius,damage,sourceKind)
 local brute,mage=ctx.brute,ctx.mage
 if not isAlive(brute) or not isAlive(mage) then return false end
 local mp=mage:GetAbsOrigin()
 if dist2D(impactPos,mp)>radius then return false end
 local dealt=damage or 0
 if dealt>0 and ApplyDamage then
  hit(mage,brute,dealt,DAMAGE_TYPE_PHYSICAL,sourceKind)
 end
 ctx.manager.events:emit("ogre_friendly_hit",{
  source=brute,target=mage,kind=sourceKind,damage=dealt,pos=mp,
 })
 if ctx.healBeam and OgreDuo.shouldInterruptHeal("brute_friendly_hit",ctx.healBeam.damageAccum,C.mage) then
  ctx.manager:interruptBossAttack("ogre_frostmage","brute_friendly_hit",brute)
 end
 return true
end

local function damageHeroesInCircle(attacker,center,radius,damage,stunDur,slowDur)
 if not FindUnitsInRadius then return 0 end
 local hitCount=0
 local targets=FindUnitsInRadius(attacker:GetTeamNumber(),center,nil,radius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_NONE,FIND_ANY_ORDER,false)
 for _,u in ipairs(targets) do
  if isAlive(u) and dist2D(u:GetAbsOrigin(),center)<=radius then
   hitCount=hitCount+1
   if damage and damage>0 then
    hit(u,attacker,damage,DAMAGE_TYPE_MAGICAL,"circle")
   end
   if isAlive(u) and stunDur and stunDur>0 then
    u:AddNewModifier(attacker,nil,"modifier_stunned",{duration=stunDur})
   end
   if isAlive(u) and slowDur and slowDur>0 then
    u:AddNewModifier(attacker,nil,"modifier_wc_ogre_frost_slow",{duration=slowDur})
   end
  end
 end
 return hitCount
end

-- Enforces §2.4.1 strict single-holder invariant: at most ONE boss holds Frost Shield at any time.
function OgreDuo.applySingleShield(ctx,targetBossId)
 local brute,mage=ctx.brute,ctx.mage
 if isValid(brute) and brute.RemoveModifierByName then
  brute:RemoveModifierByName("modifier_wc_ogre_frost_shield")
 end
 if isValid(mage) and mage.RemoveModifierByName then
  mage:RemoveModifierByName("modifier_wc_ogre_frost_shield")
 end
 ctx.shieldHolder=nil
 local holderUnit=(targetBossId=="ogre_brute") and brute or (targetBossId=="ogre_frostmage" and mage or nil)
 if isAlive(holderUnit) then
  if holderUnit.AddNewModifier then
   holderUnit:AddNewModifier(mage or holderUnit,nil,"modifier_wc_ogre_frost_shield",{})
  end
  if holderUnit.EmitSound then holderUnit:EmitSound(C.assets.shieldSound) end
  ctx.shieldHolder=targetBossId
  ctx.manager.events:emit("ogre_shield_transferred",{
   holder=targetBossId,
   unit=holderUnit,
   source=mage,
  })
  return true
 end
 return false
end

local function smash(ctx,boss,hint,world)
 local b=ctx.brute
 local origin=b:GetAbsOrigin()
 local target=pickHeroTarget(origin,aliveHeroesFromWorld(world,ctx.manager.team),hint,0,C.brute.smashReach)
 local B=C.brute
 local dir=target and flatDir(origin,target:GetAbsOrigin()) or b:GetForwardVector()
 local p=GetGroundPosition(origin+dir*math.min(B.smashReach,target and dist2D(origin,target:GetAbsOrigin()) or B.smashReach),b)
 local atk=prepare(ctx,boss,p,B.smashWindup,ACT_DOTA_ATTACK)
 local ring=mark(ctx,p,B.basicAoeRadius,B.smashWindup)
 runTimer(ctx,B.smashWindup,function()
  if not execute(boss,atk) then return end
  if isAlive(target) then
   local d=dist2D(p,target:GetAbsOrigin())
   log("smash_distance",d,B.basicAoeRadius,d<=B.basicAoeRadius and "inside" or "outside")
  end
  local units=FindUnitsInRadius(b:GetTeamNumber(),p,nil,B.basicAoeRadius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_ANY_ORDER,false)
  local base=b:GetAverageTrueAttackDamage(isAlive(target) and target or nil)
  popParticle(C.assets.slam,p,nil,B.basicAoeRadius)
  popParticle(POLISH_FX.groundImpact,p,nil,B.basicAoeRadius)
  b:EmitSound(C.assets.smashSound)
  for _,u in ipairs(units) do
   if isAlive(u) and dist2D(p,u:GetAbsOrigin())<=B.basicAoeRadius then
    if u==target then
     local hp=u:GetHealth()
     b:PerformAttack(u,true,true,true,false,false,false,false)
     log("primary",u:GetUnitName(),hp-(isAlive(u) and u:GetHealth() or 0))
    else
     hit(u,b,base*B.basicAoeDamagePct,DAMAGE_TYPE_PHYSICAL,"smash")
    end
    if isAlive(u) and u:IsHero() and not u:IsMagicImmune() then
     u:AddNewModifier(b,nil,"modifier_stunned",{duration=B.basicStunDuration})
     log("smash_stun",u:GetUnitName(),u:IsStunned())
    end
   end
  end
  applyBruteFriendlyHit(ctx,p,B.basicAoeRadius,base*B.friendlyDamageFactor,"basic_aoe")
  recover(ctx,boss)
 end,function()
  if ring then cutParticle(ctx.manager,ring) ring=nil end
 end)
end

-- Ogre Brute Patterns
-- =========================================================================

-- Brute Attack #2: Slow Leap to chosen area -> 2 arcing rocks per alive hero
local function executeBruteLeap(ctx,boss,hint,world)
 local brute=ctx.brute
 if not isAlive(brute) then return end
 local B=C.brute
 local startPos=brute:GetAbsOrigin()
 local heroes=aliveHeroesFromWorld(world,ctx.manager.team)
 local targetPos
 if hint and hint.pos then
  targetPos=Vector(hint.pos.x,hint.pos.y,hint.pos.z or startPos.z)
 else
  local target=pickHeroTarget(startPos,heroes,hint,B.leapMinRange,B.leapMaxRange)
  if target then
   targetPos=target:GetAbsOrigin()
  else
   targetPos=startPos+brute:GetForwardVector()*B.leapMinRange
  end
 end
 local delta=targetPos-startPos delta.z=0
 local len=delta:Length2D()
 local dir=len>1 and delta:Normalized() or brute:GetForwardVector()
 local clampedDist=math.max(B.leapMinRange,math.min(B.leapMaxRange,len))
 local dest=safeGround(brute,startPos,startPos+dir*clampedDist,ctx.manager)

 local atk=prepare(ctx,boss,dest,B.leapWindup,ACT_DOTA_CAST_ABILITY_1)

 local teleFx=mark(ctx,dest,B.leapRadius,B.leapWindup+B.leapDuration)

 local hzId="ogre_leap_"..tostring(ctx.seq+1) ctx.seq=ctx.seq+1
 ctx.manager:registerHazard({
  id=hzId,kind="ogre_leap",shape="circle",pos=dest,radius=B.leapRadius,
  owner=brute,expiresAt=now()+B.leapWindup+B.leapDuration,telegraph=true,severity=4,
  tags={"boss_ogre","leap"},
 })

 local cancelled=false
 local flightStarted=false
 local hzRemoved=false
 local function clearLeapTelegraph(reason)
  if teleFx then
   cutParticle(ctx.manager,teleFx)
   teleFx=nil
  end
  if not hzRemoved then
   hzRemoved=true
   if not ctx.cleaned then ctx.manager:removeHazard(hzId,reason or "aborted") end
  end
 end

 local function cancelLeap()
  cancelled=true
  clearLeapTelegraph("cancelled")
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   brute:FadeGesture(ACT_DOTA_FLAIL)
   brute.wcBusy=nil
  end
 end
 boss.meta.cancelLeap=cancelLeap

 -- Windup -> Airborne Arc -> Landing Impact + 2 Rocks per Hero
 runTimer(ctx,B.leapWindup,function()
  if cancelled or not execute(boss,atk) then return end
  brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
  brute:StartGesture(ACT_DOTA_FLAIL)
  local arcStart=brute:GetAbsOrigin()
  local flightStart=now()
  flightStarted=true
  runTimer(ctx,0,function()
   if cancelled or not isAlive(brute) then return end
   local f=math.min(1,(now()-flightStart)/B.leapDuration)
   local pos=arcStart+(dest-arcStart)*f
   local groundZ=GetGroundHeight and GetGroundHeight(pos,brute) or pos.z
   pos.z=groundZ+4*B.leapHeight*f*(1-f)
   brute:SetAbsOrigin(pos)
   if f<1 then return 0.02 end
  end,function(aborted)
   clearLeapTelegraph((aborted or cancelled) and "aborted" or "landed")
   if boss.meta.cancelLeap==cancelLeap then boss.meta.cancelLeap=nil end
   if isValid(brute) then
    brute:FadeGesture(ACT_DOTA_FLAIL)
    if cancelled or aborted then return end
    if isAlive(brute) then FindClearSpaceForUnit(brute,GetGroundPosition(dest,brute),true) end
   end
   if aborted or cancelled or not isAlive(brute) then return end

   brute:StartGesture(ACT_DOTA_ATTACK)
   -- Landing smash (heroes + friendly fire to Frostmage)
   local landPos=GetGroundPosition(dest,brute)
   log("landing",landPos,brute:GetAbsOrigin(),B.leapRadius)
   recover(ctx,boss)
   popParticle(C.assets.slam,landPos,nil,B.leapRadius)
   popParticle(C.assets.rockImpact,landPos,nil,B.leapRadius)
   popParticle(POLISH_FX.groundImpact,landPos,nil,B.leapRadius)
   brute:EmitSound(C.assets.smashSound)
   damageHeroesInCircle(brute,landPos,B.leapRadius,B.leapDamage,B.leapStun)
   applyBruteFriendlyHit(ctx,landPos,B.leapRadius,B.leapDamage*B.friendlyDamageFactor,"leap_impact")

   -- Spawn 2 arcing rocks per alive hero from impact point
   local currentHeroes=aliveHeroesFromWorld(ctx.manager:getWorldSnapshot(true),ctx.manager.team)
   local heroPositions={}
   for _,h in ipairs(currentHeroes) do heroPositions[#heroPositions+1]=h:GetAbsOrigin() end
   local rockSpecs=OgreDuo.computeRocksForHeroes(landPos,heroPositions,B)
   for _,rs in ipairs(rockSpecs) do
    local targetPt=safeGround(brute,landPos,Vector(rs.to.x,rs.to.y,rs.to.z),ctx.manager)
    local rockRing=mark(ctx,targetPt,B.rockRadius,B.rockTravelTime)

    local rHzId="ogre_rock_"..tostring(ctx.seq+1) ctx.seq=ctx.seq+1
    ctx.manager:registerHazard({
     id=rHzId,kind="ogre_rock",shape="circle",pos=targetPt,radius=B.rockRadius,
     owner=brute,expiresAt=now()+B.rockTravelTime,telegraph=true,severity=3,
     tags={"boss_ogre","rock"},
    })
    local rockProp=SpawnEntityFromTableSynchronous("prop_dynamic",{
     model=C.assets.rockModel,solid=0,origin=landPos+Vector(0,0,120),modelscale=1.15,
    })

    local rockFx=createParticle(ctx.manager,C.assets.rockTrail,landPos+Vector(0,0,120))

    local rStart=now()
    runTimer(ctx,0,function()
     local f=math.min(1,(now()-rStart)/B.rockTravelTime)
     local p=landPos+(targetPt-landPos)*f
     p.z=(GetGroundHeight and GetGroundHeight(p,brute) or p.z)+4*B.rockHeight*f*(1-f)
     if isValid(rockProp) then rockProp:SetAbsOrigin(p) rockProp:SetAngles(540*f,270*f,0) end
     if rockFx and ParticleManager then ParticleManager:SetParticleControl(rockFx,0,p) end
     if f<1 then return 0.025 end
    end,function(rockAborted)
     if rockRing then cutParticle(ctx.manager,rockRing) rockRing=nil end
     if rockFx then cutParticle(ctx.manager,rockFx) rockFx=nil end
     if isValid(rockProp) then UTIL_Remove(rockProp) rockProp=nil end
     if not ctx.cleaned then ctx.manager:removeHazard(rHzId,rockAborted and "aborted" or "impact") end
     if rockAborted or ctx.cleaned then return end
     popParticle(C.assets.rockImpact,targetPt,nil,B.rockRadius)
     EmitSoundOnLocationWithCaster(targetPt,C.assets.rockImpactSound,brute)
     if isValid(brute) then
      damageHeroesInCircle(brute,targetPt,B.rockRadius,B.rockDamage,B.rockStun)
     end
    end)
   end
  end)
 end,function(aborted)
  if not flightStarted then
   clearLeapTelegraph(aborted and "aborted" or "cancelled")
   if boss.meta.cancelLeap==cancelLeap then boss.meta.cancelLeap=nil end
   if isValid(brute) then
    brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
    if aborted or cancelled then brute.wcBusy=nil end
   end
  end
 end)
end

-- Brute Attack #3: Four sequential slams, each creating a PROGRESSIVELY GROWING physical Fissure
local function spawnGrowingFissure(ctx,brute,startPos,dir)
 local B=C.brute
 local segs=OgreDuo.computeFissureSegments(startPos,dir,B)
 local fisId="ogre_fissure_"..tostring(ctx.seq+1) ctx.seq=ctx.seq+1
 local lastSeg=segs[#segs]
 local endPos=Vector(lastSeg.x,lastSeg.y,lastSeg.z)
 local totalGrowTime=#segs*B.fissureStepTime

 ctx.manager:registerHazard({
  id=fisId.."_hz",kind="ogre_fissure",shape="line",
  pos=startPos,endPos=endPos,radius=B.fissureWidth,width=B.fissureWidth,
  owner=brute,expiresAt=now()+totalGrowTime+B.fissureLife,telegraph=false,severity=4,
  tags={"boss_ogre","fissure","wall"},
 })

 local wallBlockers={}
 local wallProps={}
 local wallFx={}
 local hitUnits={}
 local mageHit=false

 local fisObj=ctx.manager:registerObject({
  id=fisId,kind="ogre_fissure_wall",tag="fissure",
  pos=startPos,radius=B.fissureWidth,destructible=false,targetable=false,
  meta={endPos=endPos,segments=#segs},
  onDestroy=function()
   for _,b in ipairs(wallBlockers) do if isValid(b) then UTIL_Remove(b) end end
   for _,p in ipairs(wallProps) do if isValid(p) then UTIL_Remove(p) end end
   for _,fx in ipairs(wallFx) do cutParticle(ctx.manager,fx) end
   wallBlockers={} wallProps={} wallFx={}
   ctx.manager:removeHazard(fisId.."_hz","fissure_expired")
  end,
 })

 -- Instantiate native Earthshaker Fissure VFX along the full rock ridge (tracked for clean abort).
 local fisLineFx=createParticle(ctx.manager,C.assets.fissure,startPos)
 if fisLineFx and ParticleManager then
  ParticleManager:SetParticleControl(fisLineFx,0,startPos)
  ParticleManager:SetParticleControl(fisLineFx,1,endPos)
  ParticleManager:SetParticleControl(fisLineFx,2,Vector(totalGrowTime+B.fissureLife,0,0))
  wallFx[#wallFx+1]=fisLineFx
 end

 brute:EmitSound(C.assets.fissureSound)
 local idx=0
 runTimer(ctx,0,function()
  if ctx.cleaned or not fisObj.alive then return nil end
  idx=idx+1
  local seg=segs[idx]
  if not seg then return nil end
  local q=GetGroundPosition and GetGroundPosition(Vector(seg.x,seg.y,seg.z),brute) or Vector(seg.x,seg.y,seg.z)
  local blocked=GridNav and (GridNav:IsBlocked(q) or not GridNav:IsTraversable(q))
  if not blocked then
   -- A nav cell intersecting the caster hull ejects the locked ogre.
   local clear=not isAlive(brute) or dist2D(q,brute:GetAbsOrigin())>brute:GetHullRadius()+46
   local blocker=clear and SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=q,block_fow=0,enabled=1,BlockNav=1})
   if blocker then
    DoEntFireByInstanceHandle(blocker,"Enable","",0,nil,nil)
    wallBlockers[#wallBlockers+1]=blocker
    -- The wall object owns its blockers and props.
   end
   local prop=SpawnEntityFromTableSynchronous("prop_dynamic",{
    model=C.assets.fissureModel,solid=0,origin=q,angles=Vector(0,VectorToAngles(dir).y,0),modelscale=1.25,
   })
   if prop then
    wallProps[#wallProps+1]=prop

   end
   local fx=createParticle(ctx.manager,C.assets.fissureHit,q,nil,B.fissureWidth)
   if fx then wallFx[#wallFx+1]=fx end
  end

  -- Damage, stun & safely push units out of the emerging wall segment
  if FindUnitsInRadius and isValid(brute) then
   local near=FindUnitsInRadius(brute:GetTeamNumber(),q,nil,B.fissureWidth,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_NONE,FIND_ANY_ORDER,false)
   for _,u in ipairs(near) do
    if isAlive(u) and dist2D(q,u:GetAbsOrigin())<=B.fissureWidth then

     if not hitUnits[u] then
      hitUnits[u]=true
      hit(u,brute,B.fissureDamage,DAMAGE_TYPE_MAGICAL,"fissure")
      if isAlive(u) then FindClearSpaceForUnit(u,u:GetAbsOrigin(),true) end
      if isAlive(u) then u:AddNewModifier(brute,nil,"modifier_stunned",{duration=B.fissureStun}) end
     end
    end
   end
  end
  if not mageHit and applyBruteFriendlyHit(ctx,q,B.fissureWidth,B.fissureDamage*B.friendlyDamageFactor,"fissure_segment") then
   mageHit=true
  end

  if idx<#segs then return B.fissureStepTime end
  -- Schedule wall expiry after full growth completes
  runTimer(ctx,B.fissureLife,function()
   ctx.manager:destroyObject(fisObj.id,"expired")
  end)
  return nil
 end)
end

local function executeBruteFourFissures(ctx,boss,hint,world)
 local brute=ctx.brute
 if not isAlive(brute) then return end
 local B=C.brute
 brute.wcBusy=true
 local slamIdx=0
 local lastAngle=nil
 local cancelled=false
 local activeMarks=nil
 local function clearMarks(tbl)
  if not tbl then return end
  for i=#tbl,1,-1 do
   cutParticle(ctx.manager,tbl[i])
   tbl[i]=nil
  end
 end
 local function cancelFissures()
  cancelled=true
  clearMarks(activeMarks)
  activeMarks=nil
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   brute:FadeGesture(ACT_DOTA_FLAIL)
   brute.wcBusy=nil
  end
 end
 boss.meta.cancelFissures=cancelFissures

 local function isHardCC(u)
  return isValid(u) and ((u.IsStunned and u:IsStunned()) or (u.IsHexed and u:IsHexed()))
 end
 local function stopForHardCC()
  clearMarks(activeMarks)
  activeMarks=nil
  if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
  local reason=(isValid(brute) and brute.IsHexed and brute:IsHexed()) and "hex" or "stun"
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   brute:FadeGesture(ACT_DOTA_FLAIL)
   brute.wcBusy=nil
  end
  if ctx.manager and ctx.manager.interruptBossAttack and boss.activeAttack then
   ctx.manager:interruptBossAttack("ogre_brute",reason)
  end
 end

 local function doOneSlam()
  if cancelled or ctx.cleaned or not isAlive(brute) then
   if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
   if isValid(brute) then brute:FadeGesture(ACT_DOTA_FLAIL) brute.wcBusy=nil end
   return
  end
  if isHardCC(brute) then
   stopForHardCC()
   return
  end
  slamIdx=slamIdx+1
  local origin=brute:GetAbsOrigin()
  local heroes=aliveHeroesFromWorld(ctx.manager:getWorldSnapshot(false),ctx.manager.team)
  local target=pickHeroTarget(origin,heroes,slamIdx==1 and hint or nil)
  local dir=target and flatDir(origin,target:GetAbsOrigin()) or brute:GetForwardVector()
  local ang=math.atan2(dir.y,dir.x)
  -- Spread consecutive angles slightly so 4 fissures don't trivially stack or trap all exits
  local minRad=math.rad(B.fissureMinAngleDeg or 32)
  if lastAngle and math.abs(math.atan2(math.sin(ang-lastAngle),math.cos(ang-lastAngle)))<minRad then
   ang=lastAngle+((slamIdx%2==0) and minRad or -minRad)
   dir=Vector(math.cos(ang),math.sin(ang),0)
  end
  lastAngle=ang

  local atk=prepare(ctx,boss,origin+dir*300,B.fissureWindup,ACT_DOTA_CAST_ABILITY_1)
  local marks={}
  for i,q in ipairs(OgreDuo.computeFissureSegments(origin,dir,B)) do
   marks[i]=mark(ctx,Vector(q.x,q.y,q.z),B.fissureWidth,B.fissureWindup+(i-1)*B.fissureStepTime)
  end
  activeMarks=marks

  runTimer(ctx,B.fissureWindup,function()
   if not execute(boss,atk) then return end
   if cancelled or ctx.cleaned or not isAlive(brute) then return end
   if isHardCC(brute) then
    stopForHardCC()
    return
   end
   spawnGrowingFissure(ctx,brute,origin,dir)
   if slamIdx<B.fissureCount then
    runTimer(ctx,B.fissurePause,doOneSlam)
   else
    if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
    recover(ctx,boss)

   end
  end,function(aborted)
   clearMarks(marks)
   if activeMarks==marks then activeMarks=nil end
   if aborted then
    if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
    if isValid(brute) then brute.wcBusy=nil end
   end
  end)
 end

 doOneSlam()
end

-- =========================================================================
-- Ogre Frostmage Patterns
-- =========================================================================

-- Frostmage Ability #1: Interruptible Channeled Heal Beam to Ogre Brute (no self-HP cost)
local function stopHealBeam(ctx,reason)
 local beam=ctx.healBeam
 if not beam then return end
 ctx.healBeam=nil
 if beam.fx then cutParticle(ctx.manager,beam.fx) beam.fx=nil end
 if isValid(ctx.mage) then

  ctx.mage:FadeGesture(ACT_DOTA_CAST_ABILITY_2)
  ctx.mage:RemoveModifierByName("modifier_wc_ogre_channel")
  ctx.mage:StopSound(C.assets.healLoopSound)
 end
 if reason=="brute_friendly_hit" or reason=="stun" or reason=="hero_damage" then
  ctx.manager.bosses:setWindow("ogre_frostmage",{kind="heal_interrupted",duration=C.mage.interruptStaggerWindow})
 end
end

local function executeMageHealBeam(ctx,boss,hint,world)
 local mage,brute=ctx.mage,ctx.brute
 if not isAlive(mage) or not isAlive(brute) then return end
 local M=C.mage
 local atk=prepare(ctx,boss,brute:GetAbsOrigin(),M.supportWindup,ACT_DOTA_CAST_ABILITY_2)
 runTimer(ctx,M.supportWindup,function()
  if not execute(boss,atk) then return end
  if not isAlive(brute) then recover(ctx,boss) return end

  mage:AddNewModifier(mage,nil,"modifier_wc_ogre_channel",{duration=M.healDuration+0.2})
  mage:EmitSound(C.assets.healStartSound)
  mage:EmitSound(C.assets.healLoopSound)

  local fx=createParticle(ctx.manager,C.assets.healBeam,mage:GetAbsOrigin(),mage)
  if fx and ParticleManager then
   ParticleManager:SetParticleControlEnt(fx,0,mage,PATTACH_POINT_FOLLOW,"attach_hitloc",mage:GetAbsOrigin(),true)
   ParticleManager:SetParticleControlEnt(fx,1,brute,PATTACH_POINT_FOLLOW,"attach_hitloc",brute:GetAbsOrigin(),true)
   ParticleManager:SetParticleControl(fx,11,Vector(1,0,0))
  end

  local beam={
   fx=fx,
   startedAt=now(),
   endsAt=now()+M.healDuration,
   damageAccum=0,
  }
  ctx.healBeam=beam
  beam.lastDir=atk.dir
  beam.nextAnimAt=now()+1.45

  runTimer(ctx,M.healTickInterval,function()
   if ctx.healBeam~=beam or ctx.cleaned then return nil end
   if not isAlive(mage) then
    ctx.manager:interruptBossAttack("ogre_frostmage","boss_died")
    return nil
   end
   if not isAlive(brute) then
    ctx.manager:interruptBossAttack("ogre_frostmage","target_dead")
    return nil
   end
   local dir=flatDir(mage:GetAbsOrigin(),brute:GetAbsOrigin())
   if beam.lastDir:Dot(dir)<math.cos(math.rad(M.healTurnThresholdDeg)) then
    mage:SetForwardVector(dir)
    beam.lastDir=dir
   end
   if now()>=beam.nextAnimAt then
    mage:StartGesture(ACT_DOTA_CAST_ABILITY_2)
    beam.nextAnimAt=now()+1.45
   end
   if (mage:IsStunned() or mage:IsHexed() or mage:IsSilenced()) and OgreDuo.shouldInterruptHeal("stun",beam.damageAccum,M) then
    ctx.manager:interruptBossAttack("ogre_frostmage","stun")
    return nil
   end
   if dist2D(mage:GetAbsOrigin(),brute:GetAbsOrigin())>M.healBreakRange then
    ctx.manager:interruptBossAttack("ogre_frostmage","range_break")
    return nil
   end
   local hp=brute:GetHealth()
   brute:Heal(M.healPerSec*M.healTickInterval,mage)
   log("heal",brute:GetHealth()-hp)
   if now()>=beam.endsAt then
    stopHealBeam(ctx,"completed")
    recover(ctx,boss)
    return nil
   end
   return M.healTickInterval
  end,function(aborted)
   if aborted and ctx.healBeam==beam then stopHealBeam(ctx,"aborted") end
  end)
 end)
end

-- Frostmage Ability #2: Single Transferable Frost Shield (no mana cost)
local function executeMageFrostShield(ctx,boss,hint,world)
 local brute,mage=ctx.brute,ctx.mage
 if not isAlive(mage) then return end
 local bruteAlive=isAlive(brute)
 local bruteHp=bruteAlive and brute:GetHealthPercent() or 0
 local mageHp=mage:GetHealthPercent()
 local chosen=OgreDuo.chooseShieldRecipient(ctx.shieldHolder,bruteAlive,bruteHp,true,mageHp,ctx.healBeam~=nil,hint,C.mage)
 local recipient=chosen=="ogre_brute" and brute or mage
 local atk=prepare(ctx,boss,recipient:GetAbsOrigin(),C.mage.supportWindup,ACT_DOTA_CAST_ABILITY_2)
 runTimer(ctx,C.mage.supportWindup,function()
  if not execute(boss,atk) then return end
  if chosen and isAlive(recipient) then log("shield",chosen,OgreDuo.applySingleShield(ctx,chosen)) end
  recover(ctx,boss)
 end)

end

function OgreDuo.inPushZone(along,lateral)
 return along>=0 and along<=C.mage.pushLength and math.abs(lateral)<=C.mage.pushWidth
end

-- Frostmage Ability #3: Frontal Knockback Strike (can push hero into Brute's danger zone)
local function executeMageFrostPush(ctx,boss,hint,world)
 local mage=ctx.mage
 if not isAlive(mage) then return end
 local M=C.mage
 local origin=mage:GetAbsOrigin()
 local heroes=aliveHeroesFromWorld(world,ctx.manager.team)
 local target=pickHeroTarget(origin,heroes,hint,0,M.pushRange)
 if not target then
  ctx.manager.bosses:finishAttack("ogre_frostmage","frost_push")
  return
 end
 local dir=flatDir(origin,target:GetAbsOrigin())

 local atk=prepare(ctx,boss,origin+dir*M.pushLength,M.pushWindup,ACT_DOTA_CAST_ABILITY_1)
 local side=Vector(-dir.y,dir.x,0)
 local warn={}
 -- Native Ogre Bruiser ground telegraph debris & rocks along the frontal knockback lane.
 local steps={M.pushLength*0.28,M.pushLength*0.62,M.pushLength*0.92}
 for idx,d in ipairs(steps) do
  local pt=GetGroundPosition(origin+dir*d,mage)
  local fxDebris=createParticle(ctx.manager,POLISH_FX.telegraphDebris,pt,nil,M.pushWidth)
  if fxDebris then warn[#warn+1]=fxDebris end
  if idx<=2 then
   local fxRocks=createParticle(ctx.manager,POLISH_FX.telegraphRocks,pt,nil,M.pushWidth)
   if fxRocks then warn[#warn+1]=fxRocks end
  end
 end
 log("push_bounds",origin,origin+dir*M.pushLength,M.pushWidth)
 local hzId="ogre_push_"..tostring(ctx.seq+1) ctx.seq=ctx.seq+1
 ctx.manager:registerHazard({
  id=hzId,kind="ogre_frost_push",shape="line",
  pos=origin,endPos=origin+dir*M.pushLength,radius=M.pushWidth,width=M.pushWidth,
  owner=mage,expiresAt=now()+M.pushWindup,telegraph=true,severity=3,
  tags={"boss_ogre","knockback"},
 })

 runTimer(ctx,M.pushWindup,function()
  if not execute(boss,atk) then return end
  ctx.manager:removeHazard(hzId,"executed")

  if ctx.cleaned or not isAlive(mage) then return end

  local castOrigin=origin
  local hitPos=castOrigin+dir*(M.pushLength*0.5)
  popParticle(C.assets.frostNova,hitPos,nil,M.pushWidth)
  popParticle(POLISH_FX.groundImpact,hitPos,nil,M.pushWidth)
  local waveFx=createParticle(ctx.manager,C.assets.pushWave,castOrigin)
  if waveFx and ParticleManager then
   ParticleManager:SetParticleControl(waveFx,1,dir*1100)
   ParticleManager:SetParticleControlForward(waveFx,0,dir)
   runTimer(ctx,0.45,function() end,function()
    if waveFx then cutParticle(ctx.manager,waveFx) waveFx=nil end
   end)
  end
  mage:EmitSound(C.assets.pushSound)

  local hitUnits=FindUnitsInLine(mage:GetTeamNumber(),castOrigin,castOrigin+dir*M.pushLength,nil,M.pushWidth,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_NONE)
  local X=require("winter.pack_common")
  for _,u in ipairs(hitUnits) do
   local delta=u:GetAbsOrigin()-origin
   local along=delta:Dot(dir)
   if isAlive(u) and OgreDuo.inPushZone(along,delta:Dot(side)) then
    hit(u,mage,M.pushDamage,DAMAGE_TYPE_MAGICAL,"push")
    if isAlive(u) then
     u:AddNewModifier(mage,nil,"modifier_wc_ogre_frost_slow",{duration=M.pushSlowDuration})
     local from=u:GetAbsOrigin()
     local pushedTo=safeGround(u,from,from+dir*M.pushDistance,ctx.manager)
     X.arc(mage,nil,u,pushedTo,M.pushDuration,M.pushHeight,function() end)
    end
   end
  end
  recover(ctx,boss)
 end,function(aborted)
  for i=#warn,1,-1 do cutParticle(ctx.manager,warn[i]) warn[i]=nil end
  if aborted and not ctx.cleaned then ctx.manager:removeHazard(hzId,"aborted") end
  if aborted and isValid(mage) then mage.wcBusy=nil end
 end)
end

-- =========================================================================
-- Encounter Definition, Precache & Registration
-- =========================================================================

function OgreDuo.precache(ctx)
 PrecacheUnitByNameSync("npc_winter_ogre_brute",ctx)
 PrecacheUnitByNameSync("npc_winter_ogre_frostmage",ctx)
 for _,m in ipairs({C.assets.bruteModel,C.assets.mageModel,C.assets.rockModel,C.assets.fissureModel}) do
  PrecacheModel(m,ctx)
 end
 for _,p in ipairs({POLISH_FX.telegraphDebris,POLISH_FX.telegraphRocks,POLISH_FX.groundImpact,C.assets.pushEdge,C.assets.ring,C.assets.slam,C.assets.rockTrail,C.assets.rockImpact,C.assets.fissureHit,C.assets.fissure,C.assets.healBeam,C.assets.frostShield,C.assets.armorStatus,C.assets.frostNova,C.assets.pushWave}) do
  PrecacheResource("particle",p,ctx)
 end
 for _,s in ipairs(C.assets.soundFiles) do
  PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..s..".vsndevts",ctx)
 end
end

local commands={
 smash={"ogre_brute","smash"},leap={"ogre_brute","leap_rocks"},fissure={"ogre_brute","four_fissures"},
 heal={"ogre_frostmage","heal_beam"},shield={"ogre_frostmage","frost_shield"},push={"ogre_frostmage","frost_push"}
}

function OgreDuo.debugCommand(manager,arg,h)
 local state=manager and manager:getState()
 local ctx=state and state.ogreCtx
 if not ctx or ctx.cleaned then return "Start: -wc boss ogre_duo" end
 if arg=="off" or arg=="on" then
  ctx.manual=arg=="off"
  for _,u in ipairs({ctx.brute,ctx.mage}) do
   if isAlive(u) and not u.wcBusy then u:Stop() u.wcDestination=nil end
  end
  log("auto",arg)
  return "Ogre auto: "..arg
 end
 local c=commands[arg]
 if not c then return "-wc ogre off/on/smash/leap/fissure/heal/shield/push" end
 local boss=manager.bosses:getBoss(c[1])
 if not boss or not isAlive(boss.entity) then return "Boss dead" end
 if boss.activeAttack or boss.entity:IsStunned() or boss.entity:IsHexed() then return "Busy: "..c[1] end
 if arg=="heal" and not isAlive(ctx.brute) then return "Brute dead" end
 local hint={target=h}
 if arg=="shield" then hint.targetBoss=ctx.shieldHolder=="ogre_brute" and "ogre_frostmage" or "ogre_brute" end
 local ok,err=manager.bosses:executeAttack(c[1],c[2],hint,manager:getWorldSnapshot(true))
 return ok and c[2] or tostring(err)
end

local function setupOrders(ctx)
 local b,m=ctx.brute,ctx.mage
 local function setup(u,hull,id)
  u.wcDuo=true
  u:SetIdleAcquire(false)
  u:SetAcquisitionRange(0)
  u:Stop()
  u:SetHullRadius(hull)
  log("spawn",id,u:GetModelName(),u:GetModelScale(),u:GetHullRadius(),u:GetBaseMoveSpeed())
  local boss=ctx.manager.bosses:getBoss(id)
  for _,pat in pairs(boss.patterns) do
   local can,interrupt=pat.canExecute,pat.onInterrupt
   pat.canExecute=function(actor,world)
    return not ctx.manual and (not can or can(actor,world))
   end
   pat.onInterrupt=function(actor,why)
    release(actor)
    if interrupt then interrupt(actor,why) end
    log("interrupt",id,why)
   end
  end
 end
 setup(b,C.encounter.bruteHull,"ogre_brute")
 setup(m,C.encounter.mageHull,"ogre_frostmage")
 -- Preserve the current path until the destination actually changes.
 local function travel(u,goal)
  if u.wcDestination and dist2D(u.wcDestination,goal)<64 and u:IsMoving() then return end
  if dist2D(u:GetAbsOrigin(),goal)<16 then return end
  u.wcDestination=goal
  u:MoveToPosition(goal)
 end
 local function halt(u)
  if u.wcDestination then u:Stop() u.wcDestination=nil end
 end
 local nextOrder,nextMelee=0,0
 runTimer(ctx,0.1,function()
  for _,u in ipairs({b,m}) do
   if isAlive(u) and u.wcBusy then
    local actor=ctx.manager.bosses:getBoss(u==b and "ogre_brute" or "ogre_frostmage")
    local atk=actor.activeAttack
    if not atk then release(actor)
    end
   end
  end
  if ctx.manual or now()<nextOrder then return 0.1 end
  nextOrder=now()+0.4
  local heroes=aliveHeroesFromWorld(nil,ctx.manager.team)
  local anchor=isAlive(b) and b or m
  if not isAlive(anchor) then return nil end
  local p=anchor:GetAbsOrigin()
  local target,best=nil,math.huge
  for _,hero in ipairs(heroes) do
   local d=dist2D(p,hero:GetAbsOrigin())
   if d<best then target,best=hero,d end
  end
  if not target then return 0.05 end
  local q=target:GetAbsOrigin()
  if anchor==b and not b.wcBusy and not b:IsStunned() then
   if dist2D(p,q)>C.brute.smashReach then travel(b,q) else halt(b) end
  end
  if isAlive(m) and not m.wcBusy and not m:IsStunned() then
   local mp=m:GetAbsOrigin()
   local goal=anchor==b and p+flatDir(q,p)*C.encounter.supportDistance or q+flatDir(q,mp)*380
   if dist2D(mp,q)<150 then
    halt(m)
    if not m:IsDisarmed() and now()>=nextMelee then
     m:FaceTowards(q)
     nextMelee=now()+m:GetSecondsPerAttack(false)
     m:PerformAttack(target,true,true,false,false,false,false,false)
    end
   elseif dist2D(mp,goal)>(m.wcDestination and 110 or 150) then
    travel(m,safeGround(m,mp,goal,ctx.manager))
   else
    halt(m)
   end
  end
  return 0.05
 end)
end

function OgreDuo.buildDefinition()
 return {
  id=C.encounter.id,
  title=C.encounter.title,
  kind="boss",
  duration=300,
  limits={maxTotalEnemies=16},
  onStart=function(manager,state)
   local center=(manager.arena and manager.arena.center) or Vector(0,0,0)
   local bs=ArenaCfg.active().bossSpawns
   local offX=(bs and bs.ogreOffsetX) or C.encounter.spawnOffset
   local offY=(bs and bs.ogreOffsetY) or 120
   local brutePos=GetGroundPosition and GetGroundPosition(center+Vector(-offX,offY,0),nil) or {x=-offX,y=offY,z=0}
   local magePos=GetGroundPosition and GetGroundPosition(center+Vector(offX,offY,0),nil) or {x=offX,y=offY,z=0}

   local ctx={
    manager=manager,
    state=state,
    brute=nil,
    mage=nil,
    shieldHolder=nil,
    healBeam=nil,
    seq=0,
    cleaned=false,
    eventTokens={},
   }
   state.ogreCtx=ctx

   local brute=manager:spawnUnit("ogre_brute",brutePos,{
    unitName="npc_winter_ogre_brute",
    boss=true,category="boss",role="bruiser",groupId="ogre_duo",
    bypassLimits=true,
   })
   local mage=manager:spawnUnit("ogre_frostmage",magePos,{
    unitName="npc_winter_ogre_frostmage",
    boss=true,category="boss",role="support_caster",groupId="ogre_duo",
    bypassLimits=true,
   })
   BossImmunity.apply(brute)
   BossImmunity.apply(mage)
   ctx.brute=brute
   ctx.mage=mage

   -- Register Ogre Brute in BossPhase
   ctx.bruteBoss=manager:registerBoss({
    id="ogre_brute",kind="ogre_brute",entity=brute,
    initialPhase="duo_active",globalAttackGap=C.brute.globalAttackGap,
    phases={{id="duo_active",mandatory=false}},
    patterns={
     {
      id="smash",cooldown=2.8,duration=C.brute.smashWindup+3,priority=4,
      canExecute=function(boss,world)
       for _,h in ipairs(aliveHeroesFromWorld(world,manager.team)) do
        if dist2D(brute:GetAbsOrigin(),h:GetAbsOrigin())<=C.brute.smashReach then return true end
       end
       return false
      end,
      execute=function(boss,hint,world) smash(ctx,boss,hint,world) end,
     },
     {
      id="leap_rocks",phases={"duo_active"},
      cooldown=C.brute.leapCooldown,initialDelay=C.brute.leapInitialDelay,
      duration=C.brute.leapWindup+C.brute.leapDuration+3,priority=10,
      tags={"leap","aoe","rocks","telegraph"},
      canExecute=function(boss,world) return world.aliveHeroCount>0 end,
      execute=function(boss,hint,world) executeBruteLeap(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelLeap then boss.meta.cancelLeap() end end,
     },
     {
      id="four_fissures",phases={"duo_active"},
      cooldown=C.brute.fissureCooldown,initialDelay=C.brute.fissureInitialDelay,
      duration=C.brute.fissureCount*(C.brute.fissureWindup+C.brute.fissurePause)+1.0,priority=8,
      tags={"fissure","wall","zone_split"},
      canExecute=function(boss,world) return world.aliveHeroCount>0 end,
      execute=function(boss,hint,world) executeBruteFourFissures(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelFissures then boss.meta.cancelFissures() end end,
     },
    },
   })

   -- Register Ogre Frostmage in BossPhase
   manager:registerBoss({
    id="ogre_frostmage",kind="ogre_frostmage",entity=mage,
    initialPhase="duo_active",globalAttackGap=C.mage.globalAttackGap,
    phases={{id="duo_active",mandatory=false}},
    patterns={
     {
      id="heal_beam",phases={"duo_active"},
      cooldown=C.mage.healCooldown,initialDelay=C.mage.healInitialDelay,
      duration=C.mage.supportWindup+C.mage.healDuration+3,priority=12,
      tags={"heal","channel","interruptible"},
      canExecute=function(boss,world)
       if not isAlive(ctx.brute) or not isAlive(ctx.mage) then return false end
       if ctx.brute:GetHealthPercent()>C.mage.healTriggerHpPct then return false end
       return dist2D(ctx.mage:GetAbsOrigin(),ctx.brute:GetAbsOrigin())<=C.mage.healCastRange
      end,
      execute=function(boss,hint,world) executeMageHealBeam(ctx,boss,hint,world) end,
      onInterrupt=function(boss,reason) stopHealBeam(ctx,reason) end,
     },
     {
      id="frost_push",phases={"duo_active"},
      cooldown=C.mage.pushCooldown,initialDelay=C.mage.pushInitialDelay,
      duration=C.mage.pushWindup+3,priority=9,
      tags={"knockback","frontal","synergy"},
      canExecute=function(boss,world)
       if not isAlive(ctx.mage) or world.aliveHeroCount==0 then return false end
       local mp=ctx.mage:GetAbsOrigin()
       for _,hs in ipairs(world.heroes or {}) do
        if hs.alive and dist2D(mp,hs.pos)<=C.mage.pushRange then return true end
       end
       return false
      end,
      execute=function(boss,hint,world) executeMageFrostPush(ctx,boss,hint,world) end,
     },
     {
      id="frost_shield",phases={"duo_active"},
      cooldown=C.mage.shieldCooldown,initialDelay=C.mage.shieldInitialDelay,
      duration=C.mage.supportWindup+3,priority=7,
      tags={"shield","armor","transferable"},
      canExecute=function(boss,world) return isAlive(ctx.mage) end,
      execute=function(boss,hint,world) executeMageFrostShield(ctx,boss,hint,world) end,
     },
    },
   })

   -- Listen to unit_damaged for configurable hero damage interruption threshold during Heal Beam
   local dmgToken=manager.events:on("unit_damaged",function(ev)
    if ctx.cleaned or not ctx.healBeam or ev.data.unit~=ctx.mage then return end
    if ev.data.source==ctx.brute then
     if OgreDuo.shouldInterruptHeal("brute_friendly_hit",ctx.healBeam.damageAccum,C.mage) then
      manager:interruptBossAttack("ogre_frostmage","brute_friendly_hit",ctx.brute)
     end
     return
    end
    ctx.healBeam.damageAccum=ctx.healBeam.damageAccum+(ev.data.amount or 0)
    if OgreDuo.shouldInterruptHeal("hero_damage",ctx.healBeam.damageAccum,C.mage) then
     manager:interruptBossAttack("ogre_frostmage","hero_damage",ev.data.source)
    end
   end)
   ctx.eventTokens[#ctx.eventTokens+1]={"unit_damaged",dmgToken}

   -- Clean up shield state if the shielded partner dies
   local deathToken=manager.events:on("boss_died",function(ev)
    if ctx.cleaned then return end
    if ev.data.bossId==ctx.shieldHolder then ctx.shieldHolder=nil end
    if ev.data.bossId=="ogre_brute" and ctx.healBeam then
     manager:interruptBossAttack("ogre_frostmage","target_dead")
    elseif ev.data.bossId=="ogre_frostmage" and ctx.healBeam then
     stopHealBeam(ctx,"boss_died")
    end
   end)
   ctx.eventTokens[#ctx.eventTokens+1]={"boss_died",deathToken}

   -- Initial single Frost Shield on Brute
   setupOrders(ctx)
   OgreDuo.applySingleShield(ctx,"ogre_brute")
  end,
  onCleanup=function(manager,state,reason)
   local ctx=state and state.ogreCtx
   if not ctx or ctx.cleaned then return end
   ctx.cleaned=true
   local bruteBoss=ctx.bruteBoss or (manager.bosses and manager.bosses:getBoss("ogre_brute"))
   if bruteBoss and bruteBoss.meta then
    if bruteBoss.meta.cancelLeap then bruteBoss.meta.cancelLeap() end
    if bruteBoss.meta.cancelFissures then bruteBoss.meta.cancelFissures() end
   end
   stopHealBeam(ctx,reason or "cleanup")
   for _,pair in ipairs(ctx.eventTokens or {}) do
    manager.events:off(pair[1],pair[2])
   end
   ctx.eventTokens={}
   if isValid(ctx.brute) then
    ctx.brute.wcBusy=nil
    ctx.brute.wcDuo=nil
    if ctx.brute.RemoveModifierByName then
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_frost_shield")
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_action_lock")
    end
   end
   if isValid(ctx.mage) then
    ctx.mage.wcBusy=nil ctx.mage.wcDuo=nil
    if ctx.mage.RemoveModifierByName then
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_action_lock")
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_frost_shield")
     if ctx.mage.FadeGesture then ctx.mage:FadeGesture(ACT_DOTA_CAST_ABILITY_2) end
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_channel")
    end
   end
  end,
 }
end

function OgreDuo.init()
 Mods.init()
 Registry.register(OgreDuo.buildDefinition())
end

return OgreDuo
