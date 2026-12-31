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

local function isHardCC(u)
 return isValid(u) and ((u.IsStunned and u:IsStunned()) or (u.IsHexed and u:IsHexed()) or (u.HasModifier and u:HasModifier("modifier_wc_ogre_duo_stun")))
end

local function isDebuffImmune(u)
 if not isValid(u) then return false end
 if u.IsDebuffImmune then return u:IsDebuffImmune() end
 if u.IsMagicImmune then return u:IsMagicImmune() end
 return false
end

local function stopSoundSafe(u,snd)
 if not isValid(u) or not snd then return end
 if StopSoundOn then pcall(StopSoundOn,snd,u) end
 if u.StopSound then pcall(u.StopSound,u,snd) end
end

local function linkOgreMotionModifiers()
 local link=rawget(_G,"LinkLuaModifier") or LinkLuaModifier
 if type(link)~="function" then return end
 local motionBoth=rawget(_G,"LUA_MODIFIER_MOTION_BOTH")
 if motionBoth==nil then motionBoth=3 end
 link("modifier_wc_ogre_leap_motion","winter/bosses/modifier_wc_ogre_motion",motionBoth)
 link("modifier_wc_ogre_push_motion","winter/bosses/modifier_wc_ogre_motion",motionBoth)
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
 local center=(mgr and mgr.arena and mgr.arena.center) or Vector(0,0,0)
 local clamped=ArenaCfg.clampPointToCourt(center,to)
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
  if finish then
   local okF,errF=pcall(finish,aborted)
   if not okF then print("[WC][Duo] ERROR timer finish: "..tostring(errF)) end
  end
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
-- Optional pressure table ({ogre_brute=number, ogre_frostmage=number}) tracks recent damage taken
-- so the shield reacts to real focus-fire instead of mechanically ping-ponging every cooldown.
function OgreDuo.chooseShieldRecipient(currentHolder,bruteAlive,bruteHpPct,mageAlive,mageHpPct,mageChanneling,hint,cfg,pressure)
 if not bruteAlive or not mageAlive then return nil end
 local M=cfg or C.mage
 if hint and (hint.targetBoss=="ogre_brute" or hint.targetBoss=="ogre_frostmage") then
  return hint.targetBoss
 end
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
 if pressure then
  local pThresh=M.shieldDamagePressureThreshold or 350
  local bp=pressure.ogre_brute or 0
  local mp=pressure.ogre_frostmage or 0
  if currentHolder=="ogre_brute" and mp>0 and mp>=bp+pThresh then
   return "ogre_frostmage"
  elseif currentHolder=="ogre_frostmage" and bp>0 and bp>=mp+pThresh then
   return "ogre_brute"
  end
 end
 -- Hold current recipient when neither low-HP nor damage-pressure warrants switching.
 return currentHolder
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

-- Real patch-7052 vmdl_meta.json clip durations (seconds).
local function gestureDuration(bossId,gesture)
 if bossId=="ogre_frostmage" then
  if gesture==ACT_DOTA_CAST_ABILITY_1 then return 1.1 end
  if gesture==ACT_DOTA_ATTACK then return 0.7 end
 elseif bossId=="ogre_brute" then
  if gesture==ACT_DOTA_CAST_ABILITY_1 then return 2.4 end
  if gesture==ACT_DOTA_CAST_ABILITY_2 then return 3.7 end
  if gesture==ACT_DOTA_ATTACK then return 0.7667 end
 end
 return 0.65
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
 local clipDur=gestureDuration(boss.id,gesture)
 local rate=math.max(0.5,math.min(2.0,clipDur/math.max(0.05,time)))
 u:StartGestureWithPlaybackRate(gesture,rate)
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

local function applyBruteFriendlyHit(ctx,impactPos,radius,damage,sourceKind,damageType)
 local brute,mage=ctx.brute,ctx.mage
 if not isAlive(brute) or not isAlive(mage) then return false end
 local mp=mage:GetAbsOrigin()
 if dist2D(impactPos,mp)>radius then return false end
 local dealt=damage or 0
 if dealt>0 and ApplyDamage then
  hit(mage,brute,dealt,damageType or DAMAGE_TYPE_PHYSICAL,sourceKind)
 end
 if sourceKind=="basic_aoe" and isAlive(mage) and mage.AddNewModifier then
  local stunDur=(C.brute and C.brute.friendlyStunDuration) or 1.5
  mage:AddNewModifier(brute,nil,"modifier_wc_ogre_duo_stun",{duration=stunDur})
  log("friendly_stun",mage:GetUnitName(),stunDur)
 end
 ctx.manager.events:emit("ogre_friendly_hit",{
  source=brute,target=mage,kind=sourceKind,damage=dealt,pos=mp,
 })
 if ctx.healBeam and OgreDuo.shouldInterruptHeal("brute_friendly_hit",ctx.healBeam.damageAccum,C.mage) then
  ctx.manager:interruptBossAttack("ogre_frostmage","brute_friendly_hit",brute)
 end
 return true
end

local function triggerFrostbitePulse(ctx,center,sourceTag)
 if ctx.cleaned or not center then return 0 end
 local M=C.mage
 local radius=M.frostbitePulseRadius or 380
 local dmg=M.frostbitePulseDamage or 110
 local dur=M.frostbitePulseDuration or 2.0
 local caster=isValid(ctx.mage) and ctx.mage or ctx.brute
 popParticle(C.assets.frostNova,center,nil,radius)
 if caster and caster.EmitSound then caster:EmitSound(C.assets.pushSound) end
 local hitCount=0
 if FindUnitsInRadius and caster then
  local targets=FindUnitsInRadius(caster:GetTeamNumber(),center,nil,radius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_ANY_ORDER,false)
  for _,u in ipairs(targets) do
   if isAlive(u) and dist2D(u:GetAbsOrigin(),center)<=radius then
    hitCount=hitCount+1
    if dmg>0 then hit(u,caster,dmg,DAMAGE_TYPE_MAGICAL,sourceTag or "frostbite_pulse") end
    if isAlive(u) and not isDebuffImmune(u) and u.AddNewModifier then
     u:AddNewModifier(caster,nil,"modifier_wc_ogre_frostbite",{duration=dur})
    end
   end
  end
 end
 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("ogre_frostbite_pulse",{
   source=sourceTag or "frostbite_pulse",
   pos=center,
   radius=radius,
   hits=hitCount,
  })
 end
 return hitCount
end

local damageHeroesInCircle

local function spawnArcingRocks(ctx,brute,landPos,rockSpecs)
 local B=C.brute
 if not rockSpecs or #rockSpecs==0 then return 0 end
 if brute and brute.EmitSound then brute:EmitSound(C.assets.rockLaunchSound) end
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
 return #rockSpecs
end

local function computeEnrageSmashRocks(origin,heroes,cfg)
 local B=cfg or C.brute
 local count=B.enrageRockCount or 2
 if not heroes or #heroes==0 or count<=0 then return {} end
 local ranked={}
 for i,h in ipairs(heroes) do
  local hp=h.GetAbsOrigin and h:GetAbsOrigin() or h.pos
  if hp then
   ranked[#ranked+1]={ pos=hp, dist=dist2D(origin,hp), idx=i }
  end
 end
 table.sort(ranked,function(a,b)
  if math.abs(a.dist-b.dist)>1e-4 then return a.dist<b.dist end
  return a.idx<b.idx
 end)
 if #ranked==0 then return {} end
 local specs={}
 local scatter=B.rockScatter or 210
 for k=1,count do
  local pick=ranked[math.min(k,#ranked)]
  local hp=pick.pos
  local ox,oy=0,0
  if k>#ranked then
   local ang=k*2.39996
   ox=math.cos(ang)*scatter
   oy=math.sin(ang)*scatter
  end
  specs[#specs+1]={
   heroIndex=pick.idx,
   rockIndex=k,
   from={x=origin.x or 0,y=origin.y or 0,z=origin.z or 0},
   to={x=(hp.x or 0)+ox,y=(hp.y or 0)+oy,z=hp.z or origin.z or 0},
  }
 end
 return specs
end

local function tryCheckColdEmbrace(ctx,bossId,unit)
 if not ctx or ctx.cleaned or ctx.shieldDisabled or not isAlive(unit) then return false end
 if not isAlive(ctx.brute) or not isAlive(ctx.mage) then return false end
 ctx.coldEmbraceArmed=ctx.coldEmbraceArmed or {ogre_brute=true,ogre_frostmage=true}
 local M=C.mage
 local triggerPct=M.coldEmbraceHpPct or 5.0
 local resetPct=M.coldEmbraceResetHpPct or 10.0
 local hpPct=100
 if unit.GetHealth and unit.GetMaxHealth and unit:GetMaxHealth()>0 then
  hpPct=(unit:GetHealth()/unit:GetMaxHealth())*100
 elseif unit.GetHealthPercent then
  hpPct=unit:GetHealthPercent()
 end
 local active=unit.HasModifier and unit:HasModifier("modifier_wc_ogre_cold_embrace")
 if hpPct>=resetPct and not active then
  ctx.coldEmbraceArmed[bossId]=true
  return false
 end
 if ctx.shieldHolder~=bossId then return false end
 if active or not ctx.coldEmbraceArmed[bossId] then return false end
 if hpPct>0 and hpPct<triggerPct then
  ctx.coldEmbraceArmed[bossId]=false
  local dur=M.coldEmbraceDuration or 3.0
  local mod=nil
  if unit.AddNewModifier then
   mod=unit:AddNewModifier(unit,nil,"modifier_wc_ogre_cold_embrace",{
    duration=dur,
    total_heal_pct=M.coldEmbraceTotalHealPct or 25.0,
    tick_interval=M.coldEmbraceTickInterval or 0.25,
   })
  end
  if unit.EmitSound then unit:EmitSound(C.assets.shieldSound) end
  log("cold_embrace",bossId,string.format("%.2f%%",hpPct),dur)
  if ctx.manager and ctx.manager.events then
   ctx.manager.events:emit("ogre_cold_embrace",{
    bossId=bossId,unit=unit,hpPct=hpPct,duration=dur,
   })
  end
  return true
 end
 return false
end

local function startSoloMagePulseLoop(ctx)
 if ctx.soloPulseStarted or ctx.cleaned or not isAlive(ctx.mage) then return end
 ctx.soloPulseStarted=true
 local interval=(C.mage and C.mage.soloPulseInterval) or 2.5
 runTimer(ctx,interval,function()
  if ctx.cleaned or not isAlive(ctx.mage) then return nil end
  triggerFrostbitePulse(ctx,ctx.mage:GetAbsOrigin(),"solo_mage_pulse")
  return interval
 end)
end

local function removeSharedShield(ctx)
 local brute,mage=ctx.brute,ctx.mage
 if isValid(brute) and brute.RemoveModifierByName then
  brute:RemoveModifierByName("modifier_wc_ogre_frost_shield")
 end
 if isValid(mage) and mage.RemoveModifierByName then
  mage:RemoveModifierByName("modifier_wc_ogre_frost_shield")
 end
 ctx.shieldHolder=nil
end

damageHeroesInCircle=function(attacker,center,radius,damage,stunDur,slowDur)
 if not FindUnitsInRadius then return 0 end
 local hitCount=0
 local targets=FindUnitsInRadius(attacker:GetTeamNumber(),center,nil,radius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_ANY_ORDER,false)
 for _,u in ipairs(targets) do
  if isAlive(u) and dist2D(u:GetAbsOrigin(),center)<=radius then
   hitCount=hitCount+1
   if damage and damage>0 then
    hit(u,attacker,damage,DAMAGE_TYPE_MAGICAL,"circle")
   end
   if isAlive(u) and stunDur and stunDur>0 and not isDebuffImmune(u) then
    u:AddNewModifier(attacker,nil,"modifier_stunned",{duration=stunDur})
   end
   if isAlive(u) and slowDur and slowDur>0 then
    u:AddNewModifier(attacker,nil,"modifier_wc_ogre_frost_slow",{duration=slowDur})
   end
  end
 end
 return hitCount
end

-- Launch a tracked frost-shard orb between ogres when transferring Frost Shield.
local function launchShieldShard(ctx,fromUnit,toUnit)
 if not ctx or ctx.cleaned or not ParticleManager then return end
 if not isValid(fromUnit) or not isValid(toUnit) then return end
 if not fromUnit.GetAbsOrigin or not toUnit.GetAbsOrigin then return end
 local startPos=fromUnit:GetAbsOrigin()+Vector(0,0,100)
 local targetPos=toUnit:GetAbsOrigin()+Vector(0,0,100)
 local shardFx=createParticle(ctx.manager,C.assets.shieldShardFx,startPos)
 if not shardFx then return end
 ParticleManager:SetParticleControl(shardFx,0,startPos)
 ParticleManager:SetParticleControl(shardFx,1,targetPos)
 ParticleManager:SetParticleControl(shardFx,2,Vector(1200,0,0))
 ParticleManager:SetParticleControl(shardFx,3,targetPos)
 if not ctx.manager or not ctx.manager.trackTimer or not GameRules or not GameRules.GetGameModeEntity then
  cutParticle(ctx.manager,shardFx)
  return
 end
 local started=now()
 local travel=0.35
 runTimer(ctx,0,function()
  if ctx.cleaned then return nil end
  local f=math.min(1,(now()-started)/travel)
  local dst=isValid(toUnit) and (toUnit:GetAbsOrigin()+Vector(0,0,100)) or targetPos
  local p=startPos+(dst-startPos)*f
  p.z=p.z+4*85*f*(1-f)
  ParticleManager:SetParticleControl(shardFx,0,p)
  ParticleManager:SetParticleControl(shardFx,1,dst)
  ParticleManager:SetParticleControl(shardFx,3,dst)
  if f<1 then return 0.03 end
  return nil
 end,function()
  cutParticle(ctx.manager,shardFx)
  shardFx=nil
 end)
end

-- Enforces §2.4.1 strict single-holder invariant: at most ONE boss holds Frost Shield at any time.
function OgreDuo.applySingleShield(ctx,targetBossId)
 local brute,mage=ctx.brute,ctx.mage
 local prevHolder=ctx.shieldHolder
 local prevUnit=(prevHolder=="ogre_brute") and brute or (prevHolder=="ogre_frostmage" and mage or nil)
 removeSharedShield(ctx)
 if ctx.shieldDisabled or not isAlive(brute) or not isAlive(mage) then
  return false
 end
 local holderUnit=(targetBossId=="ogre_brute") and brute or (targetBossId=="ogre_frostmage" and mage or nil)
 if isAlive(holderUnit) then
  if holderUnit.AddNewModifier then
   holderUnit:AddNewModifier(mage or holderUnit,nil,"modifier_wc_ogre_frost_shield",{})
  end
  if holderUnit.EmitSound then holderUnit:EmitSound(C.assets.shieldSound) end
  if prevHolder and prevHolder~=targetBossId then
   local originUnit=isValid(prevUnit) and prevUnit or mage
   launchShieldShard(ctx,originUnit,holderUnit)
  end
  if ParticleManager and holderUnit.GetAbsOrigin then
   popParticle(C.assets.frostNova,holderUnit:GetAbsOrigin(),nil,160)
  end
  if ctx.shieldPressure then
   ctx.shieldPressure.ogre_brute=0
   ctx.shieldPressure.ogre_frostmage=0
  end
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
 local speedScale=ctx.bruteEnraged and (100/(100+(B.enrageAttackSpeed or 60))) or 1.0
 local windup=B.smashWindup*speedScale
 local dir=target and flatDir(origin,target:GetAbsOrigin()) or b:GetForwardVector()
 local p=GetGroundPosition(origin+dir*math.min(B.smashReach,target and dist2D(origin,target:GetAbsOrigin()) or B.smashReach),b)
 local atk=prepare(ctx,boss,p,windup,ACT_DOTA_ATTACK)
 local ring=mark(ctx,p,B.basicAoeRadius,windup)
 local cancelled=false
 local function cancelSmash()
  cancelled=true
  if ring then cutParticle(ctx.manager,ring) ring=nil end
  if isValid(b) then
   if b.FadeGesture then b:FadeGesture(ACT_DOTA_ATTACK) end
   b.wcBusy=nil
  end
  if boss.meta.cancelSmash==cancelSmash then boss.meta.cancelSmash=nil end
 end
 boss.meta.cancelSmash=cancelSmash
 runTimer(ctx,windup,function()
  if cancelled or not execute(boss,atk) then return end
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
    if isAlive(u) and u:IsHero() and not isDebuffImmune(u) then
     u:AddNewModifier(b,nil,"modifier_stunned",{duration=B.basicStunDuration})
     log("smash_stun",u:GetUnitName(),u:IsStunned())
    end
   end
  end
  applyBruteFriendlyHit(ctx,p,B.basicAoeRadius,base*B.friendlyDamageFactor,"basic_aoe",DAMAGE_TYPE_PHYSICAL)
  -- Dec 28 Delta §3.1: when enraged (Frostmage dead), hurl 2 rocks AFTER basic AoE smash impact (never during windup).
  if ctx.bruteEnraged and isAlive(b) then
   local liveHeroes=aliveHeroesFromWorld(ctx.manager:getWorldSnapshot(true),ctx.manager.team)
   local rockSpecs=computeEnrageSmashRocks(p,liveHeroes,B)
   spawnArcingRocks(ctx,b,p,rockSpecs)
  end
  if boss.meta.cancelSmash==cancelSmash then boss.meta.cancelSmash=nil end
  recover(ctx,boss)
 end,function(aborted)
  if ring then cutParticle(ctx.manager,ring) ring=nil end
  if boss.meta.cancelSmash==cancelSmash then boss.meta.cancelSmash=nil end
  if (aborted or cancelled) and isValid(b) then
   if b.FadeGesture then b:FadeGesture(ACT_DOTA_ATTACK) end
   b.wcBusy=nil
  end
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
 local leapFinished=false
 local activeLeapMod=nil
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

 local function onLeapFinished(aborted,settledByMotion)
  if leapFinished then return end
  leapFinished=true
  activeLeapMod=nil
  clearLeapTelegraph((aborted or cancelled) and "aborted" or "landed")
  if boss.meta.cancelLeap then boss.meta.cancelLeap=nil end
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_FLAIL)
  end
  if aborted or cancelled or ctx.cleaned or not isAlive(brute) then
   if not ctx.cleaned and (boss.activeAttack==atk or (isValid(brute) and (brute.wcBusy or (brute.HasModifier and brute:HasModifier("modifier_wc_ogre_action_lock"))))) then
    if not boss.activeAttack or boss.activeAttack==atk then
     release(boss)
    end
    if boss.activeAttack==atk and ctx.manager and ctx.manager.bosses and ctx.manager.bosses.finishAttack then
     ctx.manager.bosses:finishAttack(boss.id,atk.id)
    end
   end
   return
  end
  if isValid(brute) and not settledByMotion and FindClearSpaceForUnit then
   FindClearSpaceForUnit(brute,GetGroundPosition(dest,brute),true)
  end

  brute:StartGesture(ACT_DOTA_ATTACK)
  -- Landing smash (heroes + friendly fire to Frostmage)
  local landPos=settledByMotion and GetGroundPosition(brute:GetAbsOrigin(),brute) or GetGroundPosition(dest,brute)
  log("landing",landPos,brute:GetAbsOrigin(),B.leapRadius)
  recover(ctx,boss)
  popParticle(C.assets.slam,landPos,nil,B.leapRadius)
  popParticle(C.assets.rockImpact,landPos,nil,B.leapRadius)
  popParticle(POLISH_FX.groundImpact,landPos,nil,B.leapRadius)
  brute:EmitSound(C.assets.smashSound)
  damageHeroesInCircle(brute,landPos,B.leapRadius,B.leapDamage,B.leapStun)
  applyBruteFriendlyHit(ctx,landPos,B.leapRadius,B.leapDamage*B.friendlyDamageFactor,"leap_impact",DAMAGE_TYPE_MAGICAL)

  -- Spawn 2 arcing rocks per alive hero from impact point
  local currentHeroes=aliveHeroesFromWorld(ctx.manager:getWorldSnapshot(true),ctx.manager.team)
  local heroPositions={}
  for _,h in ipairs(currentHeroes) do heroPositions[#heroPositions+1]=h:GetAbsOrigin() end
  local rockSpecs=OgreDuo.computeRocksForHeroes(landPos,heroPositions,B)
  spawnArcingRocks(ctx,brute,landPos,rockSpecs)
 end

 local function cancelLeap()
  cancelled=true
  local mod=activeLeapMod
  activeLeapMod=nil
  if mod and (not mod.IsNull or not mod:IsNull()) and mod.Destroy then
   mod._interrupted=true
   mod:Destroy()
  end
  clearLeapTelegraph("cancelled")
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   brute:FadeGesture(ACT_DOTA_FLAIL)
   brute.wcBusy=nil
  end
  if boss.meta.cancelLeap==cancelLeap then boss.meta.cancelLeap=nil end
 end
 boss.meta.cancelLeap=cancelLeap

 -- Windup -> Airborne Arc (LUA_MODIFIER_MOTION_BOTH with safe mock fallback) -> Landing Impact + 2 Rocks per Hero
 runTimer(ctx,B.leapWindup,function()
  if cancelled or not execute(boss,atk) then return end
  brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
  brute:StartGesture(ACT_DOTA_FLAIL)
  if brute.EmitSound then brute:EmitSound(C.assets.leapTakeoffSound) end
  local arcStart=brute:GetAbsOrigin()
  local center=(ctx.manager and ctx.manager.arena and ctx.manager.arena.center) or Vector(0,0,0)
  flightStarted=true

  local leapMod=brute.AddNewModifier and brute:AddNewModifier(brute,nil,"modifier_wc_ogre_leap_motion",{
   duration=B.leapDuration+0.25,
   leap_duration=B.leapDuration,
   arc_height=B.leapHeight,
   dest_x=dest.x,dest_y=dest.y,dest_z=dest.z,
   center_x=center.x or 0,center_y=center.y or 0,
   court_limit=ArenaCfg.courtLimit(),
  }) or nil
  local useMotion=leapMod and (not leapMod.IsNull or not leapMod:IsNull()) and leapMod._hActive==true and leapMod._vActive==true
  if useMotion then
   activeLeapMod=leapMod
   leapMod.wcOnLand=function(landed)
    onLeapFinished(not landed,landed==true)
   end
   return
  end
  -- Safe fallback ONLY when mock/engine rejects motion controller so L2 tests & runtime never freeze.
  if leapMod and (not leapMod.IsNull or not leapMod:IsNull()) and leapMod.Destroy then
   leapMod._rejected=true
   leapMod._interrupted=true
   leapMod:Destroy()
  end
  local flightStart=now()
  runTimer(ctx,0,function()
   if cancelled or not isAlive(brute) then return end
   local f=math.min(1,(now()-flightStart)/B.leapDuration)
   local pos=arcStart+(dest-arcStart)*f
   local groundZ=GetGroundHeight and GetGroundHeight(pos,brute) or pos.z
   pos.z=groundZ+4*B.leapHeight*f*(1-f)
   brute:SetAbsOrigin(pos)
   if f<1 then return 0.02 end
  end,function(aborted)
   onLeapFinished(aborted,false)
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
  meta={endPos=endPos,segments=#segs,grownSegments=0},
  onDestroy=function()
   for _,b in ipairs(wallBlockers) do if isValid(b) then UTIL_Remove(b) end end
   for _,p in ipairs(wallProps) do if isValid(p) then UTIL_Remove(p) end end
   for _,fx in ipairs(wallFx) do cutParticle(ctx.manager,fx) end
   wallBlockers={} wallProps={} wallFx={}
   ctx.manager:removeHazard(fisId.."_hz","fissure_expired")
  end,
 })

 -- No premature full-920u earthshaker_fissure.vpcf on step 0: grow segment-by-segment per KB §2.4.1.
 brute:EmitSound(C.assets.fissureSound)
 local idx=0
 runTimer(ctx,0,function()
  if ctx.cleaned or not fisObj.alive then return nil end
  idx=idx+1
  local seg=segs[idx]
  if not seg then return nil end
  local prevRaw=(idx==1) and startPos or Vector(segs[idx-1].x,segs[idx-1].y,segs[idx-1].z)
  local segStart=GetGroundPosition and GetGroundPosition(prevRaw,brute) or prevRaw
  local q=GetGroundPosition and GetGroundPosition(Vector(seg.x,seg.y,seg.z),brute) or Vector(seg.x,seg.y,seg.z)
  fisObj.meta.grownSegments=idx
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
    model=C.assets.fissureModel,solid=0,origin=q,angles=Vector(0,VectorToAngles(dir).y,0),modelscale=1.15,
   })
   if prop then
    wallProps[#wallProps+1]=prop
   end
   -- Per-segment fissure ridge growing outward step-by-step (tracked for clean expiry/abort).
   local remainingLife=(#segs-idx)*B.fissureStepTime+B.fissureLife
   local segFx=createParticle(ctx.manager,C.assets.fissure,segStart)
   if segFx and ParticleManager then
    ParticleManager:SetParticleControl(segFx,0,segStart)
    ParticleManager:SetParticleControl(segFx,1,q)
    ParticleManager:SetParticleControl(segFx,2,Vector(remainingLife,0,0))
    wallFx[#wallFx+1]=segFx
   end
   -- Single one-shot impact burst per emerging segment (released immediately).
   popParticle(C.assets.fissureHit,q,nil,B.fissureWidth)

   -- Damage, stun & safely push units out of the emerging wall segment
   if FindUnitsInRadius and isValid(brute) then
    local near=FindUnitsInRadius(brute:GetTeamNumber(),q,nil,B.fissureWidth,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_ANY_ORDER,false)
    for _,u in ipairs(near) do
     if isAlive(u) and dist2D(q,u:GetAbsOrigin())<=B.fissureWidth then
      if not hitUnits[u] then
       hitUnits[u]=true
       hit(u,brute,B.fissureDamage,DAMAGE_TYPE_MAGICAL,"fissure")
       if isAlive(u) then FindClearSpaceForUnit(u,u:GetAbsOrigin(),true) end
       if isAlive(u) and not isDebuffImmune(u) then u:AddNewModifier(brute,nil,"modifier_stunned",{duration=B.fissureStun}) end
      end
     end
    end
   end
   if not mageHit and applyBruteFriendlyHit(ctx,q,B.fissureWidth,B.fissureDamage*B.friendlyDamageFactor,"fissure_segment",DAMAGE_TYPE_MAGICAL) then
    mageHit=true
   end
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
 local fissureAtk=boss.activeAttack
 local function clearMarks(tbl)
  if not tbl then return end
  for i=#tbl,1,-1 do
   cutParticle(ctx.manager,tbl[i])
   tbl[i]=nil
  end
 end
 local cleaned=false
 local function cancelFissures(reason)
  cancelled=true
  clearMarks(activeMarks)
  activeMarks=nil
  if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
  if cleaned then return end
  cleaned=true
  if isValid(brute) then
   brute:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
   brute:FadeGesture(ACT_DOTA_FLAIL)
   brute.wcBusy=nil
  end
 end
 boss.meta.cancelFissures=cancelFissures

 local function releaseIfStale()
  if not ctx.cleaned and fissureAtk and boss.activeAttack==fissureAtk then
   if isAlive(brute) then
    recover(ctx,boss)
   else
    release(boss)
    ctx.manager.bosses:finishAttack(boss.id,fissureAtk.id)
   end
  end
 end

 local function stopForHardCC()
  cancelled=true
  cleaned=true
  clearMarks(activeMarks)
  activeMarks=nil
  if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
  local reason=(isValid(brute) and brute.IsHexed and brute:IsHexed()) and "hex" or "stun"
  if isValid(brute) and (not boss.activeAttack or boss.activeAttack==fissureAtk) then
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
   cancelFissures()
   releaseIfStale()
   return
  end
  if fissureAtk and boss.activeAttack~=fissureAtk then
   cancelFissures()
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
  fissureAtk=atk
  local marks={}
  for i,q in ipairs(OgreDuo.computeFissureSegments(origin,dir,B)) do
   marks[i]=mark(ctx,Vector(q.x,q.y,q.z),B.fissureWidth,B.fissureWindup+(i-1)*B.fissureStepTime)
  end
  activeMarks=marks

  runTimer(ctx,B.fissureWindup,function()
   if cancelled or ctx.cleaned or not isAlive(brute) then
    cancelFissures()
    releaseIfStale()
    return
   end
   if not execute(boss,atk) then
    cancelFissures()
    releaseIfStale()
    return
   end
   if isHardCC(brute) then
    stopForHardCC()
    return
   end
   spawnGrowingFissure(ctx,brute,origin,dir)
   if slamIdx<B.fissureCount then
    runTimer(ctx,B.fissurePause,doOneSlam,function(pauseAborted)
     if pauseAborted then
      cancelFissures()
      releaseIfStale()
     end
    end)
   else
    if boss.meta.cancelFissures==cancelFissures then boss.meta.cancelFissures=nil end
    recover(ctx,boss)
   end
  end,function(aborted)
   clearMarks(marks)
   if activeMarks==marks then activeMarks=nil end
   if aborted then
    cancelFissures()
    releaseIfStale()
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
 local mageBoss=ctx.mageBoss or (ctx.manager and ctx.manager.bosses and ctx.manager.bosses:getBoss("ogre_frostmage"))
 if not beam then
  if isValid(ctx.mage) then
   if ctx.mage.FadeGesture then ctx.mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   stopSoundSafe(ctx.mage,C.assets.healLoopSound)
  end
  return
 end
 beam.cancelled=true
 ctx.healBeam=nil
 if mageBoss and mageBoss.meta and beam.cancelHeal and mageBoss.meta.cancelHeal==beam.cancelHeal then
  mageBoss.meta.cancelHeal=nil
 end
 if beam.fx then cutParticle(ctx.manager,beam.fx) beam.fx=nil end
 if isValid(ctx.mage) then
  ctx.mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
  ctx.mage:RemoveModifierByName("modifier_wc_ogre_channel")
  stopSoundSafe(ctx.mage,C.assets.healLoopSound)
 end
 if reason=="brute_friendly_hit" or reason=="stun" or reason=="cc_stun" or reason=="cc_hex" or reason=="cc_silence" or reason=="hero_damage" then
  ctx.manager.bosses:setWindow("ogre_frostmage",{kind="heal_interrupted",duration=C.mage.interruptStaggerWindow})
 end
end

local function executeMageHealBeam(ctx,boss,hint,world)
 local mage,brute=ctx.mage,ctx.brute
 if not isAlive(mage) or not isAlive(brute) then return end
 local M=C.mage
 local atk=prepare(ctx,boss,brute:GetAbsOrigin(),M.supportWindup,ACT_DOTA_CAST_ABILITY_1)
 local beam={
  fx=nil,
  channeling=false,
  cancelled=false,
  startedAt=nil,
  endsAt=nil,
  damageAccum=0,
 }
 ctx.healBeam=beam
 local function cancelHeal()
  beam.cancelled=true
  if ctx.healBeam==beam then ctx.healBeam=nil end
  if beam.fx then cutParticle(ctx.manager,beam.fx) beam.fx=nil end
  if isValid(mage) then
   if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   mage:RemoveModifierByName("modifier_wc_ogre_channel")
   stopSoundSafe(mage,C.assets.healLoopSound)
   mage.wcBusy=nil
  end
  if boss.meta.cancelHeal==cancelHeal then boss.meta.cancelHeal=nil end
 end
 beam.cancelHeal=cancelHeal
 boss.meta.cancelHeal=cancelHeal

 runTimer(ctx,M.supportWindup,function()
  if beam.cancelled or ctx.healBeam~=beam then return end
  if not execute(boss,atk) then
   stopHealBeam(ctx,"aborted")
   return
  end
  if not isAlive(brute) then
   stopHealBeam(ctx,"target_dead")
   recover(ctx,boss)
   return
  end

  beam.channeling=true
  beam.startedAt=now()
  beam.endsAt=now()+M.healDuration
  beam.lastDir=atk.dir
  beam.nextAnimAt=now()+1.45

  mage:AddNewModifier(mage,nil,"modifier_wc_ogre_channel",{duration=M.healDuration+0.2})
  mage:EmitSound(C.assets.healStartSound)
  mage:EmitSound(C.assets.healLoopSound)

  local fx=createParticle(ctx.manager,C.assets.healBeam,mage:GetAbsOrigin(),mage)
  if fx and ParticleManager then
   ParticleManager:SetParticleControlEnt(fx,0,mage,PATTACH_POINT_FOLLOW,"attach_hitloc",mage:GetAbsOrigin(),true)
   ParticleManager:SetParticleControlEnt(fx,1,brute,PATTACH_POINT_FOLLOW,"attach_hitloc",brute:GetAbsOrigin(),true)
   ParticleManager:SetParticleControl(fx,11,Vector(1,0,0))
  end
  beam.fx=fx

  runTimer(ctx,M.healTickInterval,function()
   if ctx.healBeam~=beam or beam.cancelled or ctx.cleaned then return nil end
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
    mage:StartGesture(ACT_DOTA_CAST_ABILITY_1)
    beam.nextAnimAt=now()+1.45
   end
   if mage:IsStunned() or mage:IsHexed() or mage:IsSilenced() then
    local ccWhy=mage:IsHexed() and "hex" or (mage:IsSilenced() and "silence" or "stun")
    if OgreDuo.shouldInterruptHeal(ccWhy,beam.damageAccum,M) then
     ctx.manager:interruptBossAttack("ogre_frostmage",ccWhy)
     return nil
    end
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
 end,function(aborted)
  if not beam.channeling then
   local ownsBeam=(ctx.healBeam==beam)
   if ownsBeam then stopHealBeam(ctx,aborted and "aborted" or "cancelled") end
   if boss.meta.cancelHeal==cancelHeal then boss.meta.cancelHeal=nil end
   if (aborted or beam.cancelled) and isValid(mage) and (ownsBeam or not boss.activeAttack or boss.activeAttack==atk) then
    if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
    mage.wcBusy=nil
   end
  end
 end)
end

-- Frostmage Ability #2: Single Transferable Frost Shield (no mana cost)
local function executeMageFrostShield(ctx,boss,hint,world)
 local brute,mage=ctx.brute,ctx.mage
 if not isAlive(mage) then return end
 local bruteAlive=isAlive(brute)
 local bruteHp=bruteAlive and brute:GetHealthPercent() or 0
 local mageHp=mage:GetHealthPercent()
 local chosen=OgreDuo.chooseShieldRecipient(ctx.shieldHolder,bruteAlive,bruteHp,true,mageHp,ctx.healBeam~=nil,hint,C.mage,ctx.shieldPressure)
 if not chosen or (chosen==ctx.shieldHolder and not (hint and hint.force)) then
  ctx.manager.bosses:finishAttack("ogre_frostmage","frost_shield")
  return
 end
 local recipient=chosen=="ogre_brute" and brute or mage
 local atk=prepare(ctx,boss,recipient:GetAbsOrigin(),C.mage.supportWindup,ACT_DOTA_CAST_ABILITY_1)
 local cancelled=false
 local function cancelShield()
  cancelled=true
  if isValid(mage) then
   if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   mage.wcBusy=nil
  end
  if boss.meta.cancelShield==cancelShield then boss.meta.cancelShield=nil end
 end
 boss.meta.cancelShield=cancelShield
 runTimer(ctx,C.mage.supportWindup,function()
  if cancelled or not execute(boss,atk) then return end
  if chosen and isAlive(recipient) then log("shield",chosen,OgreDuo.applySingleShield(ctx,chosen)) end
  if boss.meta.cancelShield==cancelShield then boss.meta.cancelShield=nil end
  recover(ctx,boss)
 end,function(aborted)
  if boss.meta.cancelShield==cancelShield then boss.meta.cancelShield=nil end
  if (aborted or cancelled) and isValid(mage) then
   if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   mage.wcBusy=nil
  end
 end)
end

function OgreDuo.inPushZone(along,lateral)
 return along>=0 and along<=C.mage.pushLength and math.abs(lateral)<=C.mage.pushWidth
end

function OgreDuo.inPushWaveFront(along,lateral,prevDist,curDist,cfg)
 local M=cfg or C.mage
 local L=M.pushLength or C.mage.pushLength
 local W=M.pushWidth or C.mage.pushWidth
 if along<0 or along>L or math.abs(lateral)>W then return false end
 local minSlab=math.max(0,(prevDist or 0)-40)
 return along<=curDist and along>=minSlab
end

-- Frostmage Ability #3: Frontal Knockback Strike (swept shockwave front synced with magnataur_shockwave.vpcf)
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
 local side=Vector(-dir.y,dir.x,0)
 local waveSpeed=M.pushWaveSpeed or 1100
 local waveDuration=M.pushLength/waveSpeed
 local tickInterval=M.pushTickInterval or 0.03

 local atk=prepare(ctx,boss,origin+dir*M.pushLength,M.pushWindup,ACT_DOTA_CAST_ABILITY_1)
 local warn={}
 -- Readable 520x420 frontal rectangle telegraph using native neutral ogre debris/rocks (NO wisp_tether!):
 -- Side edge markers frame both lateral boundaries; center rocks + tip chevron show travel direction.
 for _,frac in ipairs({0.20,0.60,1.00}) do
  for _,sSign in ipairs({-1,1}) do
   local edgePt=GetGroundPosition(origin+dir*(M.pushLength*frac)+side*(sSign*M.pushWidth),mage)
   local fxEdge=createParticle(ctx.manager,POLISH_FX.telegraphDebris,edgePt,nil,72)
   if fxEdge then warn[#warn+1]=fxEdge end
  end
 end
 for _,frac in ipairs({0.30,0.65}) do
  local lanePt=GetGroundPosition(origin+dir*(M.pushLength*frac),mage)
  local fxRocks=createParticle(ctx.manager,POLISH_FX.telegraphRocks,lanePt,nil,M.pushWidth*0.75)
  if fxRocks then warn[#warn+1]=fxRocks end
 end
 for _,ptOffset in ipairs({
  dir*(M.pushLength*0.88)+side*(M.pushWidth*0.45),
  dir*(M.pushLength*0.88)-side*(M.pushWidth*0.45),
  dir*M.pushLength,
 }) do
  local tipPt=GetGroundPosition(origin+ptOffset,mage)
  local fxTip=createParticle(ctx.manager,POLISH_FX.telegraphDebris,tipPt,nil,90)
  if fxTip then warn[#warn+1]=fxTip end
 end
 log("push_bounds",origin,origin+dir*M.pushLength,M.pushWidth)
 local hzId="ogre_push_"..tostring(ctx.seq+1) ctx.seq=ctx.seq+1
 ctx.manager:registerHazard({
  id=hzId,kind="ogre_frost_push",shape="line",
  pos=origin,endPos=origin+dir*M.pushLength,radius=M.pushWidth,width=M.pushWidth,
  owner=mage,expiresAt=now()+M.pushWindup+waveDuration,telegraph=true,severity=3,
  tags={"boss_ogre","knockback"},
 })

 local cancelled=false
 local waveStarted=false
 local waveFx=nil
 local hzRemoved=false
 local function clearWarn()
  for i=#warn,1,-1 do cutParticle(ctx.manager,warn[i]) warn[i]=nil end
 end
 local function clearPushHazard(reason)
  if not hzRemoved then
   hzRemoved=true
   if not ctx.cleaned then ctx.manager:removeHazard(hzId,reason or "aborted") end
  end
 end
 local function cancelPush()
  cancelled=true
  clearWarn()
  if waveFx then cutParticle(ctx.manager,waveFx) waveFx=nil end
  clearPushHazard("cancelled")
  if isValid(mage) then
   if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   mage.wcBusy=nil
  end
  if boss.meta.cancelPush==cancelPush then boss.meta.cancelPush=nil end
 end
 boss.meta.cancelPush=cancelPush

 local function applyPushKnockback(u,isDuoBrute)
  if not isDuoBrute and BossImmunity.isBoss(u) then return end
  if u.HasModifier and (u:HasModifier("modifier_pudge_meat_hook") or u:HasModifier("modifier_wc_flight")) then return end
  local center=(ctx.manager and ctx.manager.arena and ctx.manager.arena.center) or Vector(0,0,0)
  local pushMod=u.AddNewModifier and u:AddNewModifier(mage,nil,"modifier_wc_ogre_push_motion",{
   duration=M.pushDuration+0.2,
   push_duration=M.pushDuration,
   distance=M.pushDistance,
   arc_height=M.pushHeight,
   dir_x=dir.x,dir_y=dir.y,
   center_x=center.x or 0,center_y=center.y or 0,
   court_limit=ArenaCfg.courtLimit(),
   impact_fx=C.assets.frostNova,
   impact_sound=C.assets.pushHitSound,
   impact_radius=M.pushImpactRadius or 140,
  }) or nil
  local useMotion=pushMod and (not pushMod.IsNull or not pushMod:IsNull()) and pushMod._hActive==true and pushMod._vActive==true
  if useMotion then return end
  if pushMod and (not pushMod.IsNull or not pushMod:IsNull()) and pushMod.Destroy then
   pushMod._rejected=true
   pushMod._interrupted=true
   pushMod:Destroy()
  end
  -- Safe fallback ONLY when mock/engine rejects motion controller.
  local X=require("winter.pack_common")
  local from=u:GetAbsOrigin()
  local pushedTo=safeGround(u,from,from+dir*M.pushDistance,ctx.manager)
  X.arc(mage,nil,u,pushedTo,M.pushDuration,M.pushHeight,function(landPos)
   popParticle(C.assets.frostNova,landPos,nil,M.pushImpactRadius or 140)
   if isValid(u) and u.EmitSound then u:EmitSound(C.assets.pushHitSound) end
  end)
 end

 runTimer(ctx,M.pushWindup,function()
  if cancelled or not execute(boss,atk) then return end
  clearWarn()
  if ctx.cleaned or not isAlive(mage) then
   clearPushHazard("aborted")
   return
  end

  local castOrigin=origin
  local releasePos=castOrigin+dir*90
  popParticle(C.assets.frostNova,releasePos,nil,M.pushWidth)
  popParticle(POLISH_FX.groundImpact,releasePos,nil,M.pushWidth)
  waveFx=createParticle(ctx.manager,C.assets.pushWave,castOrigin)
  if waveFx and ParticleManager then
   ParticleManager:SetParticleControl(waveFx,1,dir*waveSpeed)
   ParticleManager:SetParticleControlForward(waveFx,0,dir)
  end
  mage:EmitSound(C.assets.pushSound)

  waveStarted=true
  local hitSet={}
  local prevDist=0
  local waveStart=now()
  runTimer(ctx,0,function()
   if cancelled or ctx.cleaned or not isAlive(mage) then return nil end
   local elapsed=math.max(0,now()-waveStart)
   local curDist=math.min(M.pushLength,elapsed*waveSpeed)
   if FindUnitsInLine then
    local hitUnits=FindUnitsInLine(mage:GetTeamNumber(),castOrigin,castOrigin+dir*curDist,nil,M.pushWidth,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES)
    for _,u in ipairs(hitUnits) do
     if not hitSet[u] and isAlive(u) then
      local delta=u:GetAbsOrigin()-castOrigin
      local along=delta:Dot(dir)
      local lateral=delta:Dot(side)
      if OgreDuo.inPushWaveFront(along,lateral,prevDist,curDist,M) then
       hitSet[u]=true
       hit(u,mage,M.pushDamage,DAMAGE_TYPE_MAGICAL,"push")
       if isAlive(u) then
        popParticle(C.assets.frostNova,u:GetAbsOrigin(),nil,M.pushImpactRadius or 140)
        if u.EmitSound then u:EmitSound(C.assets.pushHitSound) end
        if not isDebuffImmune(u) then
         u:AddNewModifier(mage,nil,"modifier_wc_ogre_frost_slow",{duration=M.pushSlowDuration})
         applyPushKnockback(u,false)
        end
       end
      end
     end
    end
   end
   -- Dec 28 Delta §3.1: intentional friendly boss-duo interaction allowing Frost Push to knock back Brute.
   if isAlive(ctx.brute) and not hitSet[ctx.brute] then
    local bDelta=ctx.brute:GetAbsOrigin()-castOrigin
    local bAlong=bDelta:Dot(dir)
    local bLat=bDelta:Dot(side)
    if OgreDuo.inPushWaveFront(bAlong,bLat,prevDist,curDist,M) then
     hitSet[ctx.brute]=true
     popParticle(C.assets.frostNova,ctx.brute:GetAbsOrigin(),nil,M.pushImpactRadius or 140)
     if ctx.brute.EmitSound then ctx.brute:EmitSound(C.assets.pushHitSound) end
     applyPushKnockback(ctx.brute,true)
     if ctx.manager and ctx.manager.events then
      ctx.manager.events:emit("ogre_friendly_hit",{
       source=mage,target=ctx.brute,kind="frost_push",damage=0,pos=ctx.brute:GetAbsOrigin(),
      })
     end
    end
   end
   prevDist=curDist
   if curDist<M.pushLength then return tickInterval end
   return nil
  end,function(waveAborted)
   if waveFx then cutParticle(ctx.manager,waveFx) waveFx=nil end
   clearPushHazard((waveAborted or cancelled) and "aborted" or "executed")
   if boss.meta.cancelPush==cancelPush then boss.meta.cancelPush=nil end
   if waveAborted or cancelled or ctx.cleaned then
    if isValid(mage) then
     if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
     mage.wcBusy=nil
    end
    return
   end
   if isAlive(mage) then recover(ctx,boss) end
  end)
 end,function(aborted)
  clearWarn()
  if not waveStarted then
   if waveFx then cutParticle(ctx.manager,waveFx) waveFx=nil end
   clearPushHazard(aborted and "aborted" or "cancelled")
   if boss.meta.cancelPush==cancelPush then boss.meta.cancelPush=nil end
   if (aborted or cancelled) and isValid(mage) then
    if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
    mage.wcBusy=nil
   end
  end
 end)
end

-- Frostmage Ability #4: Slow dodgeable linear ice projectile (Frostbite 2.0s on hero; Frostbite pulse on Brute hit).
local function executeMageIceProjectile(ctx,boss,hint,world)
 local mage=ctx.mage
 if not isAlive(mage) then return end
 local M=C.mage
 local origin=mage:GetAbsOrigin()
 local heroes=aliveHeroesFromWorld(world,ctx.manager.team)
 local target=pickHeroTarget(origin,heroes,hint,0,M.iceProjRange or 1100)
 if not target then
  ctx.manager.bosses:finishAttack("ogre_frostmage","ice_projectile")
  return
 end
 local dir=flatDir(origin,target:GetAbsOrigin())
 local speed=M.iceProjSpeed or 450
 local travelTime=M.iceProjTravelTime or 2.6
 local hitR=M.iceProjHitRadius or 85
 local atk=prepare(ctx,boss,origin+dir*400,M.iceProjWindup or 0.75,ACT_DOTA_CAST_ABILITY_1)
 local cancelled=false
 local projFx=nil
 local function clearProjFx()
  if projFx then cutParticle(ctx.manager,projFx) projFx=nil end
 end
 local function cancelIceProj()
  cancelled=true
  clearProjFx()
  if isValid(mage) then
   if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
   mage.wcBusy=nil
  end
  if boss.meta.cancelIceProj==cancelIceProj then boss.meta.cancelIceProj=nil end
 end
 boss.meta.cancelIceProj=cancelIceProj

 runTimer(ctx,M.iceProjWindup or 0.75,function()
  if cancelled or not execute(boss,atk) then return end
  if ctx.cleaned or not isAlive(mage) then return end
  recover(ctx,boss)
  local startPos=mage:GetAbsOrigin()+Vector(0,0,90)
  local cur=startPos
  local endPt=startPos+dir*(speed*travelTime)
  projFx=createParticle(ctx.manager,C.assets.iceProjFx,startPos)
  if projFx and ParticleManager then
   ParticleManager:SetParticleControl(projFx,0,startPos)
   ParticleManager:SetParticleControl(projFx,1,endPt)
   ParticleManager:SetParticleControl(projFx,2,Vector(speed,0,0))
   ParticleManager:SetParticleControl(projFx,3,startPos)
  end
  if mage.EmitSound then mage:EmitSound(C.assets.pushSound) end
  local startedAt=now()
  local dt=0.03
  runTimer(ctx,0,function()
   if cancelled or ctx.cleaned or not isAlive(mage) then
    return nil
   end
   local rawElapsed=now()-startedAt
   if rawElapsed>=travelTime then
    return nil
   end
   local elapsed=math.max(0,math.min(travelTime,rawElapsed))
   cur=startPos+dir*(speed*elapsed)
   if projFx and ParticleManager then
    ParticleManager:SetParticleControl(projFx,0,cur)
    ParticleManager:SetParticleControl(projFx,3,cur)
   end
   -- Check collision against living heroes (dodgeable linear path, zero homing).
   for _,h in pairs(ctx.manager.team or {}) do
    if isAlive(h) and dist2D(h:GetAbsOrigin(),cur)<=hitR then
     popParticle(C.assets.frostNova,h:GetAbsOrigin(),nil,140)
     if h.EmitSound then h:EmitSound(C.assets.pushHitSound) end
     hit(h,mage,M.iceProjDamage or 135,DAMAGE_TYPE_MAGICAL,"ice_proj")
     if isAlive(h) and not isDebuffImmune(h) and h.AddNewModifier then
      h:AddNewModifier(mage,nil,"modifier_wc_ogre_frostbite",{duration=M.iceProjFrostbiteDuration or 2.0})
     end
     return nil
    end
   end
   -- Check collision against Brute: triggers Frostbite pulse around Brute affecting nearby heroes!
   if isAlive(ctx.brute) and dist2D(ctx.brute:GetAbsOrigin(),cur)<=hitR then
    triggerFrostbitePulse(ctx,ctx.brute:GetAbsOrigin(),"brute_orb_pulse")
    return nil
   end
   return dt
  end,function()
   clearProjFx()
   if boss.meta.cancelIceProj==cancelIceProj then boss.meta.cancelIceProj=nil end
  end)
 end,function(aborted)
  if aborted or cancelled then
   clearProjFx()
   if boss.meta.cancelIceProj==cancelIceProj then boss.meta.cancelIceProj=nil end
   if isValid(mage) then
    if mage.FadeGesture then mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
    mage.wcBusy=nil
   end
  end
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
 for _,p in ipairs({POLISH_FX.telegraphDebris,POLISH_FX.telegraphRocks,POLISH_FX.groundImpact,C.assets.ring,C.assets.slam,C.assets.rockTrail,C.assets.rockImpact,C.assets.fissureHit,C.assets.fissure,C.assets.healBeam,C.assets.frostShield,C.assets.shieldShardFx,C.assets.armorStatus,C.assets.frostNova,C.assets.pushWave,C.assets.frostbiteFx,C.assets.coldEmbraceFx,C.assets.iceProjFx}) do
  PrecacheResource("particle",p,ctx)
 end
 for _,s in ipairs(C.assets.soundFiles) do
  PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..s..".vsndevts",ctx)
 end
 PrecacheResource("soundfile","soundevents/game_sounds_creeps.vsndevts",ctx)
 for _,sf in ipairs(C.assets.extraSoundFiles or {}) do
  if sf~="soundevents/game_sounds_creeps.vsndevts" then
   PrecacheResource("soundfile",sf,ctx)
  end
 end
end

local commands={
 smash={"ogre_brute","smash"},leap={"ogre_brute","leap_rocks"},fissure={"ogre_brute","four_fissures"},
 heal={"ogre_frostmage","heal_beam"},shield={"ogre_frostmage","frost_shield"},push={"ogre_frostmage","frost_push"},
 ice={"ogre_frostmage","ice_projectile"},
}

local function cancelAllActive(ctx)
 local manager=ctx.manager
 local bruteBoss=ctx.bruteBoss or (manager and manager.bosses and manager.bosses:getBoss("ogre_brute"))
 local mageBoss=ctx.mageBoss or (manager and manager.bosses and manager.bosses:getBoss("ogre_frostmage"))
 if bruteBoss and bruteBoss.meta then
  if bruteBoss.meta.cancelSmash then bruteBoss.meta.cancelSmash() end
  if bruteBoss.meta.cancelLeap then bruteBoss.meta.cancelLeap() end
  if bruteBoss.meta.cancelFissures then bruteBoss.meta.cancelFissures() end
 end
 if mageBoss and mageBoss.meta then
  if mageBoss.meta.cancelPush then mageBoss.meta.cancelPush() end
  if mageBoss.meta.cancelShield then mageBoss.meta.cancelShield() end
  if mageBoss.meta.cancelHeal then mageBoss.meta.cancelHeal() end
  if mageBoss.meta.cancelIceProj then mageBoss.meta.cancelIceProj() end
 end
 stopHealBeam(ctx,"cancelled")
 if manager and manager.interruptBossAttack then
  if bruteBoss and bruteBoss.activeAttack then manager:interruptBossAttack("ogre_brute","debug_cancel") end
  if mageBoss and mageBoss.activeAttack then manager:interruptBossAttack("ogre_frostmage","debug_cancel") end
 end
 if bruteBoss then release(bruteBoss) end
 if mageBoss then release(mageBoss) end
end

function OgreDuo.debugCommand(manager,arg,h)
 local state=manager and manager:getState()
 local ctx=state and state.ogreCtx
 if not ctx or ctx.cleaned then return "Start: -wc boss ogre_duo" end
 if arg=="cancel" then
  cancelAllActive(ctx)
  log("cancel","all")
  return "cancelled"
 end
 if arg=="off" or arg=="on" then
  ctx.manual=arg=="off"
  for _,u in ipairs({ctx.brute,ctx.mage}) do
   if isAlive(u) and not u.wcBusy then u:Stop() u.wcDestination=nil end
  end
  log("auto",arg)
  return "Ogre auto: "..arg
 end
 local c=commands[arg]
 if not c then return "-wc ogre off/on/cancel/smash/leap/fissure/heal/shield/push" end
 local boss=manager.bosses:getBoss(c[1])
 if not boss or not isAlive(boss.entity) then return "Boss dead" end
 if boss.activeAttack or isHardCC(boss.entity) then return "Busy: "..c[1] end
 if arg=="heal" and not isAlive(ctx.brute) then return "Brute dead" end
 local hint={target=h}
 if arg=="shield" then
  hint.targetBoss=ctx.shieldHolder=="ogre_brute" and "ogre_frostmage" or "ogre_brute"
  hint.force=true
 end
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
    if actor then
     if not actor.activeAttack then release(actor) end
    else
     u.wcBusy=nil
    end
   end
  end
  if not ctx.cleaned and not ctx.shieldDisabled and ctx.coldEmbraceArmed then
   local resetPct=(C.mage and C.mage.coldEmbraceResetHpPct) or 10.0
   for _,pair in ipairs({{"ogre_brute",b},{"ogre_frostmage",m}}) do
    local bid,unit=pair[1],pair[2]
    if isAlive(unit) then
     local act=unit.HasModifier and unit:HasModifier("modifier_wc_ogre_cold_embrace")
     local hpPct=unit.GetHealthPercent and unit:GetHealthPercent() or (unit.GetMaxHealth and unit:GetMaxHealth()>0 and (unit:GetHealth()/unit:GetMaxHealth()*100) or 100)
     if not act and hpPct>=resetPct then
      ctx.coldEmbraceArmed[bid]=true
     end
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
  local center=(ctx.manager and ctx.manager.arena and ctx.manager.arena.center) or Vector(0,0,0)
  local q=target:GetAbsOrigin()
  local qClamped=ArenaCfg.clampPointToCourt(center,q)
  if anchor==b and not b.wcBusy and not isHardCC(b) then
   if dist2D(p,q)>C.brute.smashReach then travel(b,qClamped) else halt(b) end
  end
  if isAlive(m) and not m.wcBusy and not isHardCC(m) then
   local mp=m:GetAbsOrigin()
   local goal=anchor==b and p+flatDir(qClamped,p)*C.encounter.supportDistance or qClamped+flatDir(qClamped,mp)*380
   if dist2D(mp,q)<150 then
    halt(m)
    if (not m.IsDisarmed or not m:IsDisarmed()) and not m.wcSwingPending and now()>=nextMelee then
     m:FaceTowards(q)
     if m.StartGesture then m:StartGesture(ACT_DOTA_ATTACK) end
     m.wcSwingPending=true
     nextMelee=now()+m:GetSecondsPerAttack(false)
     local swingTarget=target
     runTimer(ctx,0.42,function()
      if ctx.manual or ctx.cleaned or not isAlive(m) or m.wcBusy or isHardCC(m) then return end
      if m.IsDisarmed and m:IsDisarmed() then return end
      if not isAlive(swingTarget) or dist2D(m:GetAbsOrigin(),swingTarget:GetAbsOrigin())>260 then return end
      m:FaceTowards(swingTarget:GetAbsOrigin())
      m:PerformAttack(swingTarget,true,true,false,false,false,false,false)
     end,function()
      if isValid(m) then m.wcSwingPending=nil end
     end)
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
    shieldDisabled=false,
    bruteEnraged=false,
    mageSolo=false,
    soloPulseStarted=false,
    coldEmbraceArmed={ogre_brute=true,ogre_frostmage=true},
    shieldPressure={ogre_brute=0,ogre_frostmage=0},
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
      prefersMelee=true,prefersCluster=true,major=false,phaseTag="duo_active",
      canExecute=function(boss,world)
       for _,h in ipairs(aliveHeroesFromWorld(world,manager.team)) do
        if dist2D(brute:GetAbsOrigin(),h:GetAbsOrigin())<=C.brute.smashReach then return true end
       end
       return false
      end,
      execute=function(boss,hint,world) smash(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelSmash then boss.meta.cancelSmash() end end,
     },
     {
      id="leap_rocks",phases={"duo_active"},
      cooldown=C.brute.leapCooldown,initialDelay=C.brute.leapInitialDelay,
      duration=C.brute.leapWindup+C.brute.leapDuration+3,priority=10,
      prefersCluster=true,prefersRanged=true,major=true,phaseTag="duo_active",
      tags={"leap","aoe","rocks","telegraph"},
      canExecute=function(boss,world) return world.aliveHeroCount>0 end,
      execute=function(boss,hint,world) executeBruteLeap(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelLeap then boss.meta.cancelLeap() end end,
     },
     {
      id="four_fissures",phases={"duo_active"},
      cooldown=C.brute.fissureCooldown,initialDelay=C.brute.fissureInitialDelay,
      duration=C.brute.fissureCount*(C.brute.fissureWindup+C.brute.fissurePause)+1.0,priority=8,
      prefersRanged=true,major=true,phaseTag="duo_active",
      tags={"fissure","wall","zone_split"},
      canExecute=function(boss,world) return world.aliveHeroCount>0 end,
      execute=function(boss,hint,world) executeBruteFourFissures(ctx,boss,hint,world) end,
      onInterrupt=function(boss,reason) if boss.meta.cancelFissures then boss.meta.cancelFissures(reason) end end,
     },
    },
   })

   -- Register Ogre Frostmage in BossPhase
   ctx.mageBoss=manager:registerBoss({
    id="ogre_frostmage",kind="ogre_frostmage",entity=mage,
    initialPhase="duo_active",globalAttackGap=C.mage.globalAttackGap,
    phases={{id="duo_active",mandatory=false}},
    patterns={
     {
      id="heal_beam",phases={"duo_active"},
      cooldown=C.mage.healCooldown,initialDelay=C.mage.healInitialDelay,
      duration=C.mage.supportWindup+C.mage.healDuration+3,priority=12,
      major=false,phaseTag="duo_active",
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
      duration=C.mage.pushWindup+C.mage.pushLength/(C.mage.pushWaveSpeed or 1100)+3,priority=9,
      prefersMelee=true,prefersCluster=true,major=false,phaseTag="duo_active",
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
      onInterrupt=function(boss) if boss.meta.cancelPush then boss.meta.cancelPush() end end,
     },
     {
      id="frost_shield",phases={"duo_active"},
      cooldown=C.mage.shieldCooldown,initialDelay=C.mage.shieldInitialDelay,
      duration=C.mage.supportWindup+3,priority=7,
      major=false,phaseTag="duo_active",
      tags={"shield","armor","transferable"},
      canExecute=function(boss,world)
       if not isAlive(ctx.mage) then return false end
       local bruteAlive=isAlive(ctx.brute)
       local chosen=OgreDuo.chooseShieldRecipient(
        ctx.shieldHolder,bruteAlive,bruteAlive and ctx.brute:GetHealthPercent() or 0,
        true,ctx.mage:GetHealthPercent(),ctx.healBeam~=nil,nil,C.mage,ctx.shieldPressure
       )
       return chosen~=nil and chosen~=ctx.shieldHolder
      end,
      execute=function(boss,hint,world) executeMageFrostShield(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelShield then boss.meta.cancelShield() end end,
     },
     {
      id="ice_projectile",phases={"duo_active"},
      cooldown=C.mage.iceProjCooldown,initialDelay=C.mage.iceProjInitialDelay,
      duration=C.mage.iceProjWindup+C.mage.iceProjTravelTime+2.0,priority=8,
      prefersRanged=true,major=false,phaseTag="duo_active",
      tags={"projectile","dodgeable","frostbite","synergy"},
      canExecute=function(boss,world)
       if not isAlive(ctx.mage) or world.aliveHeroCount==0 then return false end
       return true
      end,
      execute=function(boss,hint,world) executeMageIceProjectile(ctx,boss,hint,world) end,
      onInterrupt=function(boss) if boss.meta.cancelIceProj then boss.meta.cancelIceProj() end end,
     },
    },
   })

   -- Option A (Owner Ruling #4): selective interrupt on blocked CC without disabling either ogre.
   if isValid(brute) then
    brute.wcOnBlockedInterruptCC=function(u,ccKind,modName,caster,ability)
     if ctx.cleaned or not isAlive(u) then return false end
     if ccKind~="stun" and ccKind~="hex" then return false end
     local bruteBoss=ctx.bruteBoss or (ctx.manager and ctx.manager.bosses and ctx.manager.bosses:getBoss("ogre_brute"))
     if not bruteBoss or not bruteBoss.activeAttack or bruteBoss.activeAttack.id~="four_fissures" or bruteBoss.activeAttack.recovering then
      return false
     end
     if not bruteBoss.meta or type(bruteBoss.meta.cancelFissures)~="function" then return false end
     local reason="cc_"..ccKind
     local interrupted=false
     if ctx.manager and ctx.manager.interruptBossAttack then
      interrupted=ctx.manager:interruptBossAttack("ogre_brute",reason,caster)==true
     else
      bruteBoss.meta.cancelFissures(reason)
      bruteBoss.activeAttack=nil
      bruteBoss.busyUntil=0
      release(bruteBoss)
      log("interrupt","ogre_brute",reason,modName)
      interrupted=true
     end
     if interrupted then
      if u.GetAbsOrigin then popParticle(C.assets.fissureHit,u:GetAbsOrigin(),nil,150) end
      if u.EmitSound then u:EmitSound(C.assets.rockImpactSound) end
      return true
     end
     return false
    end
   end
   if isValid(mage) then
    mage.wcOnBlockedInterruptCC=function(u,ccKind,modName,caster,ability)
     if ctx.cleaned or not isAlive(u) then return false end
     if ccKind~="stun" and ccKind~="hex" and ccKind~="silence" then return false end
     if not ctx.healBeam or ctx.healBeam.cancelled then return false end
     local mageBoss=ctx.mageBoss or (ctx.manager and ctx.manager.bosses and ctx.manager.bosses:getBoss("ogre_frostmage"))
     if not mageBoss or not mageBoss.activeAttack or mageBoss.activeAttack.id~="heal_beam" or mageBoss.activeAttack.recovering then
      return false
     end
     if not OgreDuo.shouldInterruptHeal(ccKind,ctx.healBeam.damageAccum,C.mage) then return false end
     local reason="cc_"..ccKind
     local interrupted=false
     if ctx.manager and ctx.manager.interruptBossAttack then
      interrupted=ctx.manager:interruptBossAttack("ogre_frostmage",reason,caster)==true
     else
      stopHealBeam(ctx,reason)
      mageBoss.activeAttack=nil
      mageBoss.busyUntil=0
      release(mageBoss)
      log("interrupt","ogre_frostmage",reason,modName)
      interrupted=true
     end
     if interrupted then
      if u.GetAbsOrigin then popParticle(C.assets.frostNova,u:GetAbsOrigin(),nil,150) end
      if u.EmitSound then u:EmitSound(C.assets.shieldHitSound) end
      return true
     end
     return false
    end
   end

   -- Listen to unit_damaged for shield pressure tracking & Heal Beam interruption threshold
   local dmgToken=manager.events:on("unit_damaged",function(ev)
    if ctx.cleaned or not ev.data then return end
    local unit=ev.data.unit
    local amt=ev.data.amount or 0
    if ctx.shieldPressure and amt>0 then
     if unit==ctx.brute then
      ctx.shieldPressure.ogre_brute=(ctx.shieldPressure.ogre_brute or 0)+amt
     elseif unit==ctx.mage then
      ctx.shieldPressure.ogre_frostmage=(ctx.shieldPressure.ogre_frostmage or 0)+amt
     end
    end
    if unit==ctx.brute then
     tryCheckColdEmbrace(ctx,"ogre_brute",ctx.brute)
    elseif unit==ctx.mage then
     tryCheckColdEmbrace(ctx,"ogre_frostmage",ctx.mage)
    end
    if not ctx.healBeam or unit~=ctx.mage then return end
    if ev.data.source==ctx.brute then
     if OgreDuo.shouldInterruptHeal("brute_friendly_hit",ctx.healBeam.damageAccum,C.mage) then
      manager:interruptBossAttack("ogre_frostmage","brute_friendly_hit",ctx.brute)
     end
     return
    end
    ctx.healBeam.damageAccum=ctx.healBeam.damageAccum+amt
    if OgreDuo.shouldInterruptHeal("hero_damage",ctx.healBeam.damageAccum,C.mage) then
     manager:interruptBossAttack("ogre_frostmage","hero_damage",ev.data.source)
    end
   end)
   ctx.eventTokens[#ctx.eventTokens+1]={"unit_damaged",dmgToken}

   -- Dec 28 Delta §3.1: death of EITHER ogre permanently disables the shared shield and further Cold Embraces.
   local deathToken=manager.events:on("boss_died",function(ev)
    if ctx.cleaned then return end
    ctx.shieldDisabled=true
    removeSharedShield(ctx)
    local mageBoss=ctx.mageBoss or (manager.bosses and manager.bosses:getBoss("ogre_frostmage"))
    if mageBoss and mageBoss.meta and mageBoss.meta.cancelShield then mageBoss.meta.cancelShield() end
    if ev.data.bossId=="ogre_brute" then
     if ctx.healBeam or (mageBoss and mageBoss.activeAttack and mageBoss.activeAttack.id=="frost_shield") then
      manager:interruptBossAttack("ogre_frostmage","target_dead")
     end
     if isAlive(ctx.mage) then
      ctx.mageSolo=true
      startSoloMagePulseLoop(ctx)
     end
    elseif ev.data.bossId=="ogre_frostmage" then
     if ctx.healBeam then stopHealBeam(ctx,"boss_died") end
     if isAlive(ctx.brute) and not ctx.bruteEnraged then
      ctx.bruteEnraged=true
      local speedScale=100/(100+(C.brute.enrageAttackSpeed or 60))
      if ctx.bruteBoss then
       ctx.bruteBoss.globalAttackGap=(C.brute.globalAttackGap or 2.6)*speedScale
       if ctx.bruteBoss.patterns and ctx.bruteBoss.patterns.smash then
        ctx.bruteBoss.patterns.smash.cooldown=2.8*speedScale
       end
      end
      if ctx.brute.AddNewModifier then
       ctx.brute:AddNewModifier(ctx.brute,nil,"modifier_wc_ogre_enrage",{})
      end
      log("brute_enrage",ctx.brute:GetUnitName(),C.brute.enrageAttackSpeed or 60)
      manager.events:emit("ogre_brute_enraged",{unit=ctx.brute,attackSpeed=C.brute.enrageAttackSpeed or 60})
     end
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
    if bruteBoss.meta.cancelSmash then bruteBoss.meta.cancelSmash() end
    if bruteBoss.meta.cancelLeap then bruteBoss.meta.cancelLeap() end
    if bruteBoss.meta.cancelFissures then bruteBoss.meta.cancelFissures() end
   end
   local mageBoss=ctx.mageBoss or (manager.bosses and manager.bosses:getBoss("ogre_frostmage"))
   if mageBoss and mageBoss.meta then
    if mageBoss.meta.cancelPush then mageBoss.meta.cancelPush() end
    if mageBoss.meta.cancelShield then mageBoss.meta.cancelShield() end
    if mageBoss.meta.cancelHeal then mageBoss.meta.cancelHeal() end
    if mageBoss.meta.cancelIceProj then mageBoss.meta.cancelIceProj() end
   end
   stopHealBeam(ctx,reason or "cleanup")
   stopSoundSafe(ctx.mage,C.assets.healLoopSound)
   for _,pair in ipairs(ctx.eventTokens or {}) do
    manager.events:off(pair[1],pair[2])
   end
   ctx.eventTokens={}
   if isValid(ctx.brute) then
    ctx.brute.wcOnBlockedInterruptCC=nil
    ctx.brute.wcBusy=nil
    ctx.brute.wcDuo=nil
    if ctx.brute.RemoveModifierByName then
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_frost_shield")
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_action_lock")
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_leap_motion")
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_enrage")
     ctx.brute:RemoveModifierByName("modifier_wc_ogre_cold_embrace")
    end
   end
   if isValid(ctx.mage) then
    ctx.mage.wcOnBlockedInterruptCC=nil
    ctx.mage.wcBusy=nil ctx.mage.wcDuo=nil ctx.mage.wcSwingPending=nil
    if ctx.mage.RemoveModifierByName then
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_action_lock")
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_frost_shield")
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_duo_stun")
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_cold_embrace")
     if ctx.mage.FadeGesture then ctx.mage:FadeGesture(ACT_DOTA_CAST_ABILITY_1) end
     ctx.mage:RemoveModifierByName("modifier_wc_ogre_channel")
    end
   end
  end,
 }
end

function OgreDuo.init()
 Mods.init()
 linkOgreMotionModifiers()
 Registry.register(OgreDuo.buildDefinition())
end

return OgreDuo
