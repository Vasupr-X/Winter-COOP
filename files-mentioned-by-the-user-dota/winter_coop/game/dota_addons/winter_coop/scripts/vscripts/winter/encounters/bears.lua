-- Normal Encounter #6: Bear Den (Медвежья берлога — §2.3.6).
-- Units: Hellbear (small), Hellbear Smasher (large + frontal Thunder Clap), Captain Ursa (Fury Swipes, Enrage@50% -> leap Earthshock).
-- Shared Bear Hibernation: once per lifetime at <=15% HP, natural HP regen (NOT heal, NOT invulnerable),
-- wakes up when accumulated damage reaches per-tier threshold (small < large < Ursa).
local ArenaCfg=require("winter.arena_cfg")
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Bears={
 cfg={
  encounter={
   id="bears",title="Медвежья берлога",duration=180,maxTotalEnemies=48,
   initialWaveCount=7,captainAt=16,reinforceBase=4,reinforceInterval=14,reinforceMinInterval=9,
   pool={"bear_small","bear_small","bear_large"},
  },
  -- Все числовые значения ниже — предварительные (П/В)
  hibernation={
   triggerHpPct=15,       -- Утверждено §2.3.6: однократно при 15% HP
   duration=10.0,         -- П/В: максимальная длительность спячки
   smallRegen=40,smallWakeDmg=180,  -- П/В: малый медведь
   largeRegen=85,largeWakeDmg=340,  -- П/В: большой медведь
   ursaRegen=160,ursaWakeDmg=620,   -- П/В: капитан Ursa (малый < большой < Ursa)
  },
  clap={
   cooldown=8.0,          -- П/В
   windup=0.75,           -- П/В: читаемый замах с предупреждающей зоной перед собой
   forwardOffset=180,     -- П/В: центр зоны перед большим медведем
   radius=240,            -- П/В
   damage=125,            -- П/В
   slowDuration=3.0,      -- П/В
  },
  ursa={
   furyPerStack=18,       -- П/В: дополнительный физ. урон за стак Fury Swipes
   enrageHpPct=50,        -- Утверждено §2.3.6: при 50% HP Enrage -> прыжок Earthshock
   enrageDuration=5.0,    -- П/В
   enrageAnimTime=0.55,   -- П/В: пауза анимации Enrage до немедленного прыжка Earthshock
   leapDist=360,          -- П/В: дальность прыжка вперёд Earthshock
   leapDuration=0.40,     -- П/В
   leapHeight=130,        -- П/В
   earthshockRadius=360,  -- П/В
   earthshockDamage=180,  -- П/В
   earthshockSlowDur=3.5, -- П/В
   earthshockCooldown=11.0, -- П/В
  },
  assets={
   units={"npc_winter_bear_small","npc_winter_bear_large","npc_winter_ursa"},
   particles={
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    clap="particles/neutral_fx/ursa_thunderclap.vpcf",
    earthshock="particles/units/heroes/hero_ursa/ursa_earthshock.vpcf",
    enrage="particles/units/heroes/hero_ursa/ursa_enrage_buff.vpcf",
    fury="particles/units/heroes/hero_ursa/ursa_fury_swipes_debuff.vpcf",
    sleep="particles/generic_gameplay/generic_sleep.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_ursa.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    clap="n_creep_Ursa.Clap",
    enrage="Hero_Ursa.Enrage",
    earthshock="Hero_Ursa.Earthshock",
   },
  },
 },
 runtime={timers={},states={},activeCasts={},unitFx={},eventTokens={}},
}

local C=Bears.cfg
local SESSION="bears"

local function isBearAlive(u)
 if not E.isAlive(u) then return false end
 if u.GetHealth and u:GetHealth()<=0 then return false end
 return true
end

local function setUnitFx(u,slot,fx)
 if not u then return end
 local bag=Bears.runtime.unitFx[u]
 if not bag then bag={} Bears.runtime.unitFx[u]=bag end
 if bag[slot] and bag[slot]~=fx then E.cutParticle(bag[slot],true) end
 bag[slot]=fx
end

local function cleanupUnitFx(u,immediate)
 local bag=Bears.runtime.unitFx[u]
 if not bag then return end
 Bears.runtime.unitFx[u]=nil
 for slot,fx in pairs(bag) do
  if fx then E.cutParticle(fx,immediate~=false) end
  bag[slot]=nil
 end
end

local function cleanupCast(castRec,reason)
 if not castRec or castRec.cleaned then return false end
 castRec.cleaned=true
 castRec.cleanReason=reason or "cleanup"
 Bears.runtime.activeCasts[castRec]=nil
 E.cancelBucket(castRec.timers)
 if castRec.teleFx then E.cutParticle(castRec.teleFx,true) castRec.teleFx=nil end
 local EM=castRec.manager or E.getEM()
 if castRec.hzId and EM and EM.objects then
  EM:removeHazard(castRec.hzId,reason or "cast_cancelled")
  castRec.hzId=nil
 end
 if castRec.busyToken then
  E.releaseBusy(castRec.owner,castRec.busyToken)
  castRec.busyToken=nil
 end
 return true
end

local function hasActiveCastFor(u)
 for rec in pairs(Bears.runtime.activeCasts) do
  if not rec.cleaned and rec.owner==u then return true end
 end
 return false
end

function Bears.onUnitDied(u)
 if not u then return end
 local casts={}
 for rec in pairs(Bears.runtime.activeCasts) do
  if rec.owner==u then casts[#casts+1]=rec end
 end
 for i=1,#casts do cleanupCast(casts[i],"bear_dead") end
 cleanupUnitFx(u,true)
 if E.isValid(u) then
  if u.RemoveModifierByName then
   if not u.HasModifier or u:HasModifier("modifier_wc_bear_hibernation") then
    pcall(function() u:RemoveModifierByName("modifier_wc_bear_hibernation") end)
   end
   if not u.HasModifier or u:HasModifier("modifier_wc_ursa_enrage") then
    pcall(function() u:RemoveModifierByName("modifier_wc_ursa_enrage") end)
   end
  end
  E.releaseBusy(u,u.wcBusyToken)
 end
 Bears.runtime.states[u]=nil
end

-- =========================================================================
-- Pure / Testable Core Mechanics (exercised by check_all_encounters.lua)
-- =========================================================================

function Bears.getHibernationProfile(kind)
 local H=C.hibernation
 if kind=="ursa" then return H.ursaRegen,H.ursaWakeDmg
 elseif kind=="bear_large" then return H.largeRegen,H.largeWakeDmg
 else return H.smallRegen,H.smallWakeDmg end
end

-- §2.6: Compute the maximum HP a sleeping bear may restore via normal hibernation regen.
function Bears.computeSleepHealCap(bear,kind)
 local regen=Bears.getHibernationProfile(kind or (bear and bear.wc))
 local maxHp=(bear and bear.GetMaxHealth and bear:GetMaxHealth()) or 0
 local startHp=(bear and bear.wcSleepStartHp) or math.floor(maxHp*(C.hibernation.triggerHpPct/100))
 local maxGain=regen*(C.hibernation.duration or 10.0)
 return math.min(maxHp,startHp+maxGain)
end

-- §2.6: Large Bear Clap wakes sleeping allied bears inside radius and restores their HP up to
-- (never exceeding) their normal sleep regen cap; NEVER heals awake bears.
function Bears.wakeSleepingAlliesInClap(caster,clapCenter,radius,foes)
 local woken=0
 local list=foes or (E.getEM() and E.getEM().arena and E.getEM().arena.foes) or {}
 for _,ally in ipairs(list) do
  if ally~=caster and isBearAlive(ally) and (ally.wc=="bear_small" or ally.wc=="bear_large" or ally.wc=="ursa") then
   local sleeping=(ally.HasModifier and ally:HasModifier("modifier_wc_bear_hibernation")) or (ally.wcSleeping==true)
   if sleeping and E.dist2D(clapCenter,E.getPos(ally))<=radius then
    local capHp=Bears.computeSleepHealCap(ally,ally.wc)
    local curHp=ally.GetHealth and ally:GetHealth() or 0
    if curHp<capHp and ally.SetHealth then
     ally:SetHealth(capHp)
    end
    ally.wcSleepHealCap=capHp
    ally.wcSleeping=false
    if ally.RemoveModifierByName then
     pcall(ally.RemoveModifierByName,ally,"modifier_wc_bear_hibernation")
    end
    woken=woken+1
   end
  end
 end
 return woken
end

-- Pure hibernation state transition check: triggers ONCE at <=15% HP, wakes only on accumulated dmg >= wakeDmg.
-- Optional 4th arg curHealth guards dead bears (curHealth <= 0 never hibernates, heals, or wakes).
function Bears.evaluateHibernation(state,hpPct,incomingDmg,curHealth)
 if curHealth~=nil and curHealth<=0 then
  if state then state.sleeping=false end
  return "none"
 end
 if not state.sleeping then
  if not state.hibernated and hpPct<=C.hibernation.triggerHpPct and hpPct>0 then
   local regen,wake=Bears.getHibernationProfile(state.kind)
   state.hibernated=true
   state.sleeping=true
   state.regen=regen
   state.wakeThreshold=wake
   state.accumDamage=0
   return "entered_hibernation"
  end
  return "none"
 end
 state.accumDamage=(state.accumDamage or 0)+(incomingDmg or 0)
 if state.accumDamage>=(state.wakeThreshold or 180) then
  state.sleeping=false
  return "woke_up"
 end
 return "sleeping"
end

function Bears.triggerHibernation(u,attacker)
 if not isBearAlive(u) then return false,"Медведь мёртв" end
 local hp15=math.max(1,math.floor((u.GetMaxHealth and u:GetMaxHealth() or 100)*0.14))
 if u.SetHealth then u:SetHealth(hp15) end
 if ApplyDamage then ApplyDamage({victim=u,attacker=attacker or u,damage=1,damage_type=DAMAGE_TYPE_PURE}) end
 return true,"HP снижено до <=15% для проверки спячки"
end

-- =========================================================================
-- Runtime Unit Setup & Abilities
-- =========================================================================

function Bears.setupBear(u,kind)
 if not E.isValid(u) then return end
 local regen,wake=Bears.getHibernationProfile(kind)
 u.wcHibernateRegen=regen
 u.wcHibernateWakeDmg=wake
 u.wcHibernateDur=C.hibernation.duration
 if u.AddNewModifier then
  if not u:HasModifier("modifier_wc_bear_hibernation_watch") then
   u:AddNewModifier(u,nil,"modifier_wc_bear_hibernation_watch",{})
  end
  if kind=="ursa" and not u:HasModifier("modifier_wc_ursa_fury_attacker") then
   u.wcFuryPerStack=C.ursa.furyPerStack
   u:AddNewModifier(u,nil,"modifier_wc_ursa_fury_attacker",{})
  end
 end
 Bears.runtime.states[u]=Bears.runtime.states[u] or {nextClap=0,enraged=false,nextShock=0}
end

-- Hellbear Smasher: directional frontal Thunder Clap with readable telegraph (§2.3.6).
function Bears.castFrontalClap(u,target)
 if not isBearAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
  return false,"Медведь мёртв или в спячке"
 end
 local busyToken=E.acquireBusy(u,"bear_clap")
 local origin=E.getPos(u)
 local aimPos=isBearAlive(target) and E.getPos(target) or nil
 if not aimPos then
  local h=E.findNearestHero(u,900)
  aimPos=h and E.getPos(h) or {x=origin.x+200,y=origin.y,z=origin.z}
 end
 local dir=E.flatDir(origin,aimPos)
 local EM=E.getEM()
 local clapRaw={
  x=origin.x+dir.x*C.clap.forwardOffset,
  y=origin.y+dir.y*C.clap.forwardOffset,
  z=origin.z,
 }
 local clapCenter=E.groundPos(ArenaCfg.clampPointToCourt(EM and EM.arena and EM.arena.center,clapRaw),nil)

 if u.Stop then u:Stop() end
 if u.FaceTowards then u:FaceTowards(clapCenter) end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 local castRec={
  owner=u,
  manager=EM,
  busyToken=busyToken,
  teleFx=E.createParticle(C.assets.particles.telegraph,clapCenter,nil,C.clap.radius,SESSION),
  hzId=nil,
  cleaned=false,
  timers={},
 }
 Bears.runtime.activeCasts[castRec]=true
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="bear_frontal_clap",shape="circle",pos=clapCenter,radius=C.clap.radius,
   owner=u,expiresAt=E.now()+C.clap.windup+0.15,severity=3,telegraph=true,tags={"bears","clap"},
  })
  if hz then castRec.hzId=hz.id end
 end

 local windupEndsAt=E.now()+C.clap.windup
 E.scheduleTimer(castRec.timers,0.05,function()
  if castRec.cleaned then return nil end
  if not isBearAlive(u) or (u.IsStunned and u:IsStunned()) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
   cleanupCast(castRec,"clap_interrupted")
   return nil
  end
  if E.now()<windupEndsAt then return 0.05 end
  cleanupCast(castRec,"clap_done")
  E.popParticle(C.assets.particles.clap,clapCenter,nil,C.clap.radius)
  E.playSound(C.assets.sounds.clap,u,clapCenter)
  local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
  for _,h in ipairs(E.findOpposingHeroes(teamNum,clapCenter,C.clap.radius)) do
   if ApplyDamage then
    ApplyDamage({victim=h,attacker=u,damage=C.clap.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier(u,nil,"modifier_wc_bear_clap_slow",{duration=C.clap.slowDuration})
   end
  end
  -- §2.6: Wake sleeping allied bears inside Clap radius (healing capped to sleep regen limit; never heals awake bears).
  Bears.wakeSleepingAlliesInClap(u,clapCenter,C.clap.radius,EM and EM.arena and EM.arena.foes)
  return nil
 end,function(wasCancelled)
  if wasCancelled and not castRec.cleaned then
   cleanupCast(castRec,"clap_cancelled")
  end
 end,SESSION)
 return true,"Большой медведь выполняет направленный хлопок"
end

-- Captain Ursa: Enrage animation -> immediate forward leap Earthshock (§2.3.6).
function Bears.castEnrageEarthshock(u,target)
 if not isBearAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
  return false,"Ursa мёртв или в спячке"
 end
 local busyToken=E.acquireBusy(u,"ursa_enrage")
 local origin=E.getPos(u)
 local aimPos=E.isAlive(target) and E.getPos(target) or nil
 if not aimPos then
  local h=E.findNearestHero(u,1200)
  aimPos=h and E.getPos(h) or {x=origin.x+300,y=origin.y,z=origin.z}
 end
 local dir=E.flatDir(origin,aimPos)
 if u.Stop then u:Stop() end
 if u.FaceTowards then u:FaceTowards(E.toVector(aimPos)) end
 local enrageMod=nil
 if u.AddNewModifier then
  enrageMod=u:AddNewModifier(u,nil,"modifier_wc_ursa_enrage",{duration=C.ursa.enrageDuration})
 end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_4) end) end
 local roarFx=E.createParticle(C.assets.particles.enrage,origin,u,nil,SESSION)
 setUnitFx(u,"roar",roarFx)
 E.playSound(C.assets.sounds.enrage,u,origin)

 local enrageEndsAt=E.now()+C.ursa.enrageDuration
 E.scheduleTimer(Bears.runtime.timers,0.1,function()
  local cur=Bears.runtime.unitFx[u]
  if not cur or cur.roar~=roarFx then return nil end
  local modGone=(enrageMod~=nil and u.HasModifier and not u:HasModifier("modifier_wc_ursa_enrage"))
  if not isBearAlive(u) or modGone or E.now()>=enrageEndsAt then
   if cur.roar==roarFx then cur.roar=nil end
   E.cutParticle(roarFx,true)
   return nil
  end
  return 0.1
 end,function()
  local cur=Bears.runtime.unitFx[u]
  if cur and cur.roar==roarFx then cur.roar=nil end
  E.cutParticle(roarFx,true)
 end,SESSION)

 local castRec={
  owner=u,
  manager=E.getEM(),
  busyToken=busyToken,
  teleFx=nil,
  hzId=nil,
  cleaned=false,
  timers={},
 }
 Bears.runtime.activeCasts[castRec]=true

 -- After Enrage animation ends, immediately leap forward and slam Earthshock!
 local animEndsAt=E.now()+C.ursa.enrageAnimTime
 E.scheduleTimer(castRec.timers,0.05,function()
  if castRec.cleaned then return nil end
  if not isBearAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
   cleanupCast(castRec,"ursa_interrupted_anim")
   return nil
  end
  if E.now()<animEndsAt then return 0.05 end

  local p0=E.getPos(u)
  local dest={x=p0.x+dir.x*C.ursa.leapDist,y=p0.y+dir.y*C.ursa.leapDist,z=p0.z}
  local em=castRec.manager or E.getEM()
  dest=ArenaCfg.clampPointToCourt(em and em.arena and em.arena.center,dest)
  local okX,X=pcall(require,"winter.pack_common")
  local landPos=E.groundPos(dest,u)
  if okX and X and X.safe then landPos=X.safe(u,E.toVector(p0),landPos) end

  castRec.teleFx=E.createParticle(C.assets.particles.telegraph,landPos,nil,C.ursa.earthshockRadius,SESSION)
  if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
  local startT=E.now()
  local startVec=E.toVector(p0)
  E.scheduleTimer(castRec.timers,0,function()
   if castRec.cleaned then return nil end
   if not isBearAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
    cleanupCast(castRec,"ursa_interrupted_leap")
    return nil
   end
   local f=math.min(1,(E.now()-startT)/C.ursa.leapDuration)
   local cur=startVec+(landPos-startVec)*f
   cur.z=math.max(cur.z,(GetGroundHeight and GetGroundHeight(cur,u) or cur.z))+4*C.ursa.leapHeight*f*(1-f)
   if u.SetAbsOrigin then u:SetAbsOrigin(cur) end
   if f<1 then return 0.03 end
   cleanupCast(castRec,"earthshock_impact")
   if FindClearSpaceForUnit and isBearAlive(u) then FindClearSpaceForUnit(u,E.groundPos(E.getPos(u),u),true) end
   local impact=E.groundPos(E.getPos(u),u)
   E.popParticle(C.assets.particles.earthshock,impact,nil,C.ursa.earthshockRadius)
   E.playSound(C.assets.sounds.earthshock,u,impact)
   local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
   for _,h in ipairs(E.findOpposingHeroes(teamNum,impact,C.ursa.earthshockRadius)) do
    if ApplyDamage then
     ApplyDamage({victim=h,attacker=u,damage=C.ursa.earthshockDamage,damage_type=DAMAGE_TYPE_MAGICAL})
    end
    if E.isAlive(h) and h.AddNewModifier then
     h:AddNewModifier(u,nil,"modifier_wc_bear_clap_slow",{duration=C.ursa.earthshockSlowDur})
    end
   end
   return nil
  end,function(wasCancelled)
   if wasCancelled and not castRec.cleaned then
    cleanupCast(castRec,"leap_cancelled")
   end
  end,SESSION)
  return nil
 end,function(wasCancelled)
  if wasCancelled and not castRec.cleaned then
   cleanupCast(castRec,"enrage_cancelled")
  end
 end,SESSION)
 return true,"Ursa: Enrage -> прыжок Earthshock"
end

function Bears.clearAll()
 local casts={}
 for rec in pairs(Bears.runtime.activeCasts) do casts[#casts+1]=rec end
 for i=1,#casts do cleanupCast(casts[i],"clear_all") end
 Bears.runtime.activeCasts={}
 local units={}
 for u in pairs(Bears.runtime.unitFx) do units[#units+1]=u end
 for i=1,#units do cleanupUnitFx(units[i],true) end
 Bears.runtime.unitFx={}
 E.cancelBucket(Bears.runtime.timers)
 E.clearSession(SESSION,true)
 Bears.runtime.states={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Bears.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Bears.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Bears.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",useActDensity=true,
  duration=C.encounter.duration,pool=C.encounter.pool,captain="ursa",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={ursa=2}},
  onStart=function(manager,state)
   Bears.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit then Bears.onUnitDied(d.unit) end
   end)
   Bears.runtime.eventTokens[#Bears.runtime.eventTokens+1]={kind="unit_died",token=tok}
   manager:queueGroup({groupId="bears_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("ursa",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,useActDensity=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=state.liveCap or C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   -- Clean any dead bear FX/casts/states that missed unit_died
   local tracked={}
   for u in pairs(Bears.runtime.unitFx) do tracked[#tracked+1]=u end
   for u in pairs(Bears.runtime.states) do
    if not Bears.runtime.unitFx[u] then tracked[#tracked+1]=u end
   end
   for i=1,#tracked do
    if not isBearAlive(tracked[i]) then Bears.onUnitDied(tracked[i]) end
   end
   local casts={}
   for rec in pairs(Bears.runtime.activeCasts) do casts[#casts+1]=rec end
   for i=1,#casts do
    if not isBearAlive(casts[i].owner) then cleanupCast(casts[i],"bear_dead_tick") end
   end
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if isBearAlive(u) and (u.wc=="bear_small" or u.wc=="bear_large" or u.wc=="ursa") then
     Bears.setupBear(u,u.wc)
     local st=Bears.runtime.states[u]
     local sleeping=u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")
     if sleeping then
      if not u.wcSleepStartHp and u.GetHealth then
       u.wcSleepStartHp=u:GetHealth()
       u.wcSleepHealCap=Bears.computeSleepHealCap(u,u.wc)
      elseif u.wcSleepHealCap and u.GetHealth and u.SetHealth and u:GetHealth()>u.wcSleepHealCap then
       -- Prevent sleep-heal abuse beyond the configured hibernation cap
       u:SetHealth(u.wcSleepHealCap)
      end
     elseif not sleeping and u.wcBusy and not hasActiveCastFor(u) then
      E.releaseBusy(u,u.wcBusyToken)
     end
     if not E.isAiPaused(u) and not u.wcBusy and not sleeping then
      if u.wc=="bear_large" and t>=(st.nextClap or 0) then
       local h,d=E.findNearestHero(u,340)
       if h and d<=340 then
        st.nextClap=t+C.clap.cooldown
        Bears.castFrontalClap(u,h)
       end
      elseif u.wc=="ursa" and not st.enraged and u.GetHealthPercent and u:GetHealthPercent()<=C.ursa.enrageHpPct then
       st.enraged=true
       local h=E.findNearestHero(u,900)
       Bears.castEnrageEarthshock(u,h)
      end
     end
    elseif (u.wc=="bear_small" or u.wc=="bear_large" or u.wc=="ursa") and not isBearAlive(u) then
     Bears.onUnitDied(u)
    end
   end
  end,
  onCleanup=function() Bears.clearAll() end,
 }
end

function Bears.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="bear_small",unitName="npc_winter_bear_small",title="Малый медведь (Hellbear)",encounterId="bears",category="ordinary",onSpawn=function(u) Bears.setupBear(u,"bear_small") end})
 TT:registerUnit({
  kind="bear_large",unitName="npc_winter_bear_large",title="Большой медведь (Smasher)",encounterId="bears",category="medium",
  onSpawn=function(u) Bears.setupBear(u,"bear_large") end,
  abilities={{id="clap",label="Направленный Thunder Clap",run=function(u,ctx) return Bears.castFrontalClap(u,ctx.hero) end}},
 })
 TT:registerUnit({
  kind="ursa",unitName="npc_winter_ursa",title="Капитан Ursa",encounterId="bears",category="captain",
  onSpawn=function(u) Bears.setupBear(u,"ursa") end,
  abilities={{id="enrage_earthshock",label="Enrage -> прыжок Earthshock",run=function(u,ctx) return Bears.castEnrageEarthshock(u,ctx.hero) end}},
 })
 TT:registerProvider({
  id="bears",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="bears.start",label="Запустить Медвежью берлогу",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="bears"}) end},
   {id="bears.stop",label="Остановить Берлогу",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="bears.restart",label="Перезапустить Берлогу",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="bears" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="bears.spawn_small",label="Создать малого медведя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="bear_small",side="enemy",count=p.count or 1}) end},
   {id="bears.spawn_large",label="Создать большого медведя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="bear_large",side="enemy",count=p.count or 1}) end},
   {id="bears.spawn_ursa",label="Создать капитана Ursa",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="ursa",side="enemy",count=p.count or 1}) end},
   {id="bears.cast_clap",label="Smasher: направленный хлопок",isAvailable=function(ctx) return E.findUnitByKind(ctx,"bear_large")~=nil end,run=function(ctx) return Bears.castFrontalClap(E.findUnitByKind(ctx,"bear_large"),ctx.hero) end},
   {id="bears.cast_enrage",label="Ursa: Enrage + Earthshock",isAvailable=function(ctx) return E.findUnitByKind(ctx,"ursa")~=nil end,run=function(ctx) return Bears.castEnrageEarthshock(E.findUnitByKind(ctx,"ursa"),ctx.hero) end},
   {id="bears.trigger_hibernation",label="Проверить спячку (15% HP)",requiresTarget="unit",run=function(ctx)
    return Bears.triggerHibernation(ctx.targetUnit,ctx.hero)
   end},
   {id="bears.clear_all",label="Очистить Медвежью берлогу",run=function(ctx) Bears.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Bears.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Bears.init(TT)
 Registry.register(Bears.buildDefinition())
 Bears.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Bears
