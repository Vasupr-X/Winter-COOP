-- Normal Encounter #5: Winged Flock (Крылатая стая — §2.3.5, NO Harpies).
-- Small Wildwing (melee), Large Wildwing Ripper (channels slowly pursuing Tornado that lifts/damages like Invoker Tornado;
-- killing Ripper immediately destroys Tornado), Main Hawk (moves without attacking; surrounded by orbiting diving hawks
-- that swoop for damage + 50% slow instead of stun; killing Main Hawk destroys the flock).
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")
local ArenaCfg=require("winter.arena_cfg")

local Winged={
 cfg={
  encounter={
   id="winged",title="Крылатая стая",duration=180,maxTotalEnemies=48,
   initialWaveCount=7,captainAt=15,reinforceBase=4,reinforceInterval=14,reinforceMinInterval=9,
   pool={"wildwing_small","wildwing_small","wildwing_ripper"},
  },
  tornado={
   cooldown=13.0,         -- П/В
   duration=7.0,          -- П/В: длительность поддержания торнадо
   speed=225,             -- П/В: медленно преследует героев
   turnRate=5.5,          -- П/В: плавный доворот (рад/с) к ближайшему живому герою
   radius=155,            -- П/В
   liftDuration=1.7,      -- П/В: подъём в воздух как Tornado Invoker
   damage=135,            -- П/В: урон при приземлении
   heroRehitCd=3.2,       -- П/В: защита от перма-подъёма одним торнадо
   interruptByControl=true, -- П/В (нерешённый вопрос §2.3.5: прерывание контролем)
  },
  hawk={
   orbitCount=3,          -- П/В: число кружащих дополнительных ястребов вокруг основного
   orbitRadius=260,       -- П/В
   orbitSpeed=2.0,        -- П/В: рад/с
   diveInterval=3.5,      -- П/В: частота пикирования
   diveRange=680,         -- П/В
   diveDuration=0.55,     -- П/В
   diveDamage=95,         -- П/В
   slowDuration=2.0,      -- П/В: замедление 50% вместо стана (утверждено §2.3.5)
   wanderRadius=720,      -- П/В: патрулирование основного ястреба без автоатак
  },
  assets={
   units={"npc_winter_wildwing_small","npc_winter_wildwing_ripper","npc_winter_hawk_main","npc_winter_hawk_minion"},
   particles={
    tornado="particles/neutral_fx/tornado_ambient.vpcf",
    cyclone="particles/units/heroes/hero_invoker/invoker_tornado_child.vpcf",
    diveImpact="particles/units/heroes/hero_beastmaster/beastmaster_call_bird.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_invoker.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_beastmaster.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    tornadoCast="Hero_Invoker.Tornado.Cast",
    tornadoLand="Hero_Invoker.Tornado.LandDamage",
    hawkDive="Hero_Beastmaster.Call.Hawk",
   },
  },
 },
 runtime={timers={},tornadoes={},flocks={},ripperNext={},eventTokens={}},
}

local C=Winged.cfg
local SESSION="winged"

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

-- Tornado must terminate immediately when its channeling Wildwing Ripper dies (§2.3.5).
function Winged.isTornadoOwnerValid(ownerAlive,ownerStunned)
 if not ownerAlive then return false,"ripper_dead" end
 if C.tornado.interruptByControl and ownerStunned then return false,"ripper_controlled" end
 return true,nil
end

-- =========================================================================
-- Runtime Abilities: Wildwing Ripper Tornado & Main Hawk Orbiting Flock
-- =========================================================================

local function findNearestHeroToPoint(teamNum,pos)
 local best,bestD=nil,math.huge
 for _,h in ipairs(E.findOpposingHeroes(teamNum,pos,nil)) do
  local d=E.dist2D(pos,E.getPos(h))
  if d<bestD then bestD=d best=h end
 end
 return best,bestD
end

local function steerHeading(cur,desired,maxTurn)
 local a0=math.atan2(cur.y or 0,cur.x or 1)
 local a1=math.atan2(desired.y or 0,desired.x or 1)
 local diff=a1-a0
 while diff>math.pi do diff=diff-math.pi*2 end
 while diff<-math.pi do diff=diff+math.pi*2 end
 local nextA=(math.abs(diff)<=maxTurn) and a1 or (a0+(diff>0 and maxTurn or -maxTurn))
 return {x=math.cos(nextA),y=math.sin(nextA),z=0}
end

local function abortCyclone(h)
 if not E.isValid(h) then return end
 if h.FindModifierByName then
  local m=h:FindModifierByName("modifier_wc_tornado_cyclone")
  if m and (not m.IsNull or not m:IsNull()) then
   m._aborted=true
   if m.Destroy then m:Destroy() elseif h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_tornado_cyclone") end
  end
 elseif h.RemoveModifierByName then
  h:RemoveModifierByName("modifier_wc_tornado_cyclone")
 end
end

local function destroyTornado(rec,reason)
 if not rec or rec.dead then return end
 rec.dead=true
 if rec.cancel then pcall(rec.cancel) rec.cancel=nil end
 if reason=="clear_all" or reason=="stopped" or reason=="abort" then
  for h in pairs(rec.liftedHeroes or {}) do abortCyclone(h) end
 end
 rec.liftedHeroes={}
 if rec.soundRec then
  E.stopTrackedSound(rec.soundRec)
  rec.soundRec=nil
 else
  E.stopSound(C.assets.sounds.tornadoCast,rec.dummy or rec.owner)
 end
 if E.isValid(rec.owner) then E.stopSound(C.assets.sounds.tornadoCast,rec.owner) end
 local hardCut=(reason=="clear_all" or reason=="stopped" or reason=="abort" or reason=="ripper_dead")
 E.cutParticle(rec.fx,hardCut)
 rec.fx=nil
 if E.isValid(rec.dummy) and UTIL_Remove then pcall(UTIL_Remove,rec.dummy) end
 rec.dummy=nil
 local EM=E.getEM()
 if rec.hazardId and EM and EM.objects then EM:removeHazard(rec.hazardId,reason or "tornado_ended") end
 if E.isValid(rec.owner) then rec.owner.wcBusy=false end
 Winged.runtime.tornadoes[rec.owner]=nil
end

function Winged.castTornado(ripper)
 if not E.isAlive(ripper) then return false,"Большой крылан мёртв" end
 if Winged.runtime.tornadoes[ripper] then destroyTornado(Winged.runtime.tornadoes[ripper],"recast") end
 ripper.wcBusy=true
 if ripper.Stop then ripper:Stop() end
 if ripper.StartGesture then pcall(function() ripper:StartGesture(ACT_DOTA_CHANNEL_ABILITY_1) end) end

 local teamNum=ripper.GetTeamNumber and ripper:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local pos=E.groundPos(E.getPos(ripper),ripper)
 local initTarget=findNearestHeroToPoint(teamNum,pos)
 local initHeading=initTarget and E.flatDir(pos,E.getPos(initTarget)) or {x=1,y=0,z=0}

 -- Note: native npc_dota_enraged_wildkin_tornado scale & tornado_ambient.vpcf attach behavior require L3/L4 verification.
 local dummy=CreateUnitByName and CreateUnitByName("npc_dota_enraged_wildkin_tornado",E.toVector(pos),false,ripper,ripper,teamNum) or nil
 if E.isValid(dummy) then
  if dummy.RemoveAbility and dummy.HasAbility and dummy:HasAbility("tornado_tempest") then
   pcall(dummy.RemoveAbility,dummy,"tornado_tempest")
  elseif dummy.FindAbilityByName then
   local ta=dummy:FindAbilityByName("tornado_tempest")
   if ta and ta.SetLevel then pcall(ta.SetLevel,ta,0) end
  end
  if dummy.AddNewModifier then dummy:AddNewModifier(ripper,nil,"modifier_wc_enc_helper_fly",{}) end
  if dummy.SetForwardVector then dummy:SetForwardVector(E.toVector(initHeading)) end
 else
  dummy=nil
 end

 local fx=E.createParticle(C.assets.particles.tornado,pos,dummy,nil,SESSION)
 local soundRec=E.playSound(C.assets.sounds.tornadoCast,dummy or ripper,pos,SESSION,true)

 local rec={owner=ripper,dummy=dummy,hadDummy=(dummy~=nil),soundRec=soundRec,pos={x=pos.x or 0,y=pos.y or 0,z=pos.z or 0},
  heading=initHeading,target=initTarget,fx=fx,hits={},liftedHeroes={},dead=false,endsAt=E.now()+C.tornado.duration}
 local EM=E.getEM()
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="wildwing_tornado",shape="circle",pos=rec.pos,radius=C.tornado.radius,
   owner=ripper,expiresAt=rec.endsAt,severity=3,telegraph=false,tags={"winged","tornado"},
  })
  if hz then rec.hazardId=hz.id end
 end
 Winged.runtime.tornadoes[ripper]=rec

 local lastT=E.now()
 rec.cancel=E.scheduleTimer(Winged.runtime.timers,0.05,function()
  if rec.dead then return nil end
  local t=E.now()
  local stunned=E.isAlive(ripper) and ((ripper.IsStunned and ripper:IsStunned()) or (ripper.IsHexed and ripper:IsHexed()))
  local okOwner,why=Winged.isTornadoOwnerValid(E.isAlive(ripper),stunned)
  if rec.hadDummy and not E.isValid(rec.dummy) then
   destroyTornado(rec,"dummy_removed")
   return nil
  end
  if not okOwner or t>=rec.endsAt then
   destroyTornado(rec,why or "expired")
   return nil
  end
  local dt=math.max(0.01,math.min(0.15,t-lastT))
  lastT=t
  local target,targetDist=findNearestHeroToPoint(teamNum,rec.pos)
  rec.target=target
  if target then
   if targetDist>1 then
    local desired=E.flatDir(rec.pos,E.getPos(target))
    rec.heading=steerHeading(rec.heading,desired,(C.tornado.turnRate or 5.5)*dt)
   end
   local curEM=E.getEM()
   local center=(curEM and curEM.arena and curEM.arena.center) or {x=0,y=0,z=0}
   local rawNext={x=rec.pos.x+rec.heading.x*C.tornado.speed*dt,y=rec.pos.y+rec.heading.y*C.tornado.speed*dt,z=rec.pos.z}
   local clamped=ArenaCfg.clampPointToCourt(center,rawNext)
   local nextP=E.groundPos(clamped,nil)
   rec.pos={x=nextP.x or clamped.x or rec.pos.x,y=nextP.y or clamped.y or rec.pos.y,z=nextP.z or rec.pos.z or 0}
   if E.isValid(rec.dummy) then
    if rec.dummy.SetAbsOrigin then rec.dummy:SetAbsOrigin(E.toVector(rec.pos)) end
    if rec.dummy.SetForwardVector then rec.dummy:SetForwardVector(E.toVector(rec.heading)) end
   elseif rec.fx and ParticleManager then
    ParticleManager:SetParticleControl(rec.fx,0,E.toVector(rec.pos))
   end
   if rec.hazardId and curEM and curEM.objects then curEM.objects:updateHazard(rec.hazardId,{pos=rec.pos}) end
  end
  for _,h in ipairs(E.findOpposingHeroes(teamNum,rec.pos,C.tornado.radius)) do
   if (rec.hits[h] or 0)<=t and not (h.HasModifier and h:HasModifier("modifier_wc_tornado_cyclone")) then
    rec.hits[h]=t+C.tornado.heroRehitCd
    rec.liftedHeroes[h]=true
    if h.AddNewModifier then
     h:AddNewModifier(ripper,nil,"modifier_wc_tornado_cyclone",{duration=C.tornado.liftDuration,damage=C.tornado.damage})
    end
    E.playSound(C.assets.sounds.tornadoLand,h,E.getPos(h))
   end
  end
  return 0.05
 end,function() destroyTornado(rec,"stopped") end,SESSION)
 return true,"Большой крылан поддерживает торнадо"
end

local function destroyFlock(mainHawk)
 local fl=Winged.runtime.flocks[mainHawk]
 if not fl then return end
 if fl.cancel then pcall(fl.cancel) fl.cancel=nil end
 for _,m in ipairs(fl.minions or {}) do
  if E.isValid(m.unit) and UTIL_Remove then pcall(UTIL_Remove,m.unit) end
 end
 fl.minions={}
 Winged.runtime.flocks[mainHawk]=nil
end

function Winged.forceHawkDive(mainHawk,targetHero)
 local fl=Winged.runtime.flocks[mainHawk]
 if not fl or not E.isAlive(mainHawk) then return false,"Основной ястреб не найден" end
 local target=E.isAlive(targetHero) and targetHero or E.findNearestHero(mainHawk,C.hawk.diveRange+300)
 if not target then return false,"Нет живой цели для пикирования" end
 local diver=nil
 for _,m in ipairs(fl.minions or {}) do
  if E.isValid(m.unit) and not m.diving then diver=m break end
 end
 if not diver then return false,"Все ястребы стаи уже пикируют" end

 diver.diving=true
 local startPos=E.getPos(diver.unit)
 local t0=E.now()
 E.playSound(C.assets.sounds.hawkDive,diver.unit,startPos)
 E.scheduleTimer(Winged.runtime.timers,0.03,function()
  if not E.isAlive(mainHawk) or not E.isValid(diver.unit) then diver.diving=false return nil end
  local f=math.min(1,(E.now()-t0)/C.hawk.diveDuration)
  local dst=E.isAlive(target) and E.getPos(target) or startPos
  local cur={
   x=startPos.x+(dst.x-startPos.x)*f,
   y=startPos.y+(dst.y-startPos.y)*f,
   z=(startPos.z+(dst.z-startPos.z)*f)+(1-f)*140,
  }
  if diver.unit.SetAbsOrigin then diver.unit:SetAbsOrigin(E.toVector(cur)) end
  if diver.unit.SetForwardVector then diver.unit:SetForwardVector(E.toVector(E.flatDir(startPos,dst))) end
  if f<1 then return 0.03 end
  diver.diving=false
  if E.isAlive(target) and E.dist2D(cur,E.getPos(target))<=150 then
   E.popParticle(C.assets.particles.diveImpact,E.getPos(target),target,110)
   if ApplyDamage then ApplyDamage({victim=target,attacker=mainHawk,damage=C.hawk.diveDamage,damage_type=DAMAGE_TYPE_MAGICAL}) end
   if E.isAlive(target) and target.AddNewModifier then
    target:AddNewModifier(mainHawk,nil,"modifier_wc_hawk_slow",{duration=C.hawk.slowDuration})
   end
  end
  return nil
 end,function() diver.diving=false end,SESSION)
 return true,"Ястреб стаи пикирует на героя (замедление 50%)"
end

function Winged.setupHawkFlock(mainHawk)
 if not E.isAlive(mainHawk) or Winged.runtime.flocks[mainHawk] then return end
 local teamNum=mainHawk.GetTeamNumber and mainHawk:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local origin=E.getPos(mainHawk)
 local minions={}
 for i=1,C.hawk.orbitCount do
  local ang=(i-1)*(math.pi*2/C.hawk.orbitCount)
  local p=E.toVector({x=origin.x+math.cos(ang)*C.hawk.orbitRadius,y=origin.y+math.sin(ang)*C.hawk.orbitRadius,z=origin.z+140})
  local u=CreateUnitByName and CreateUnitByName("npc_winter_hawk_minion",p,false,mainHawk,mainHawk,teamNum) or nil
  if E.isValid(u) and u.AddNewModifier then u:AddNewModifier(mainHawk,nil,"modifier_wc_enc_helper_fly",{}) end
  minions[#minions+1]={unit=u,phase=ang,diving=false}
 end
 local fl={main=mainHawk,minions=minions,nextDive=E.now()+C.hawk.diveInterval,nextMove=0}
 Winged.runtime.flocks[mainHawk]=fl

 fl.cancel=E.scheduleTimer(Winged.runtime.timers,0.05,function()
  if not E.isAlive(mainHawk) then
   destroyFlock(mainHawk)
   return nil
  end
  local t=E.now()
  local mPos=E.getPos(mainHawk)
  for _,m in ipairs(fl.minions) do
   if E.isValid(m.unit) and not m.diving then
    local a=t*C.hawk.orbitSpeed+m.phase
    local op=E.toVector({x=mPos.x+math.cos(a)*C.hawk.orbitRadius,y=mPos.y+math.sin(a)*C.hawk.orbitRadius,z=mPos.z+130})
    if m.unit.SetAbsOrigin then m.unit:SetAbsOrigin(op) end
    if m.unit.SetForwardVector then m.unit:SetForwardVector(E.toVector({x=-math.sin(a),y=math.cos(a),z=0})) end
   end
  end
  if not E.isAiPaused(mainHawk) then
   -- Main Hawk flies around autonomously without attacking (§2.3.5)
   if t>=fl.nextMove then
    fl.nextMove=t+2.5
    local EM=E.getEM()
    local center=(EM and EM.arena and EM.arena.center) or mPos
    local ang=t*0.7
    local rawDst={x=(center.x or 0)+math.cos(ang)*C.hawk.wanderRadius,y=(center.y or 0)+math.sin(ang)*C.hawk.wanderRadius,z=center.z or 0}
    local dst=E.groundPos(ArenaCfg.clampPointToCourt(center,rawDst),mainHawk)
    if mainHawk.MoveToPosition then mainHawk:MoveToPosition(dst) end
   end
   if t>=fl.nextDive then
    fl.nextDive=t+C.hawk.diveInterval
    local h=E.findNearestHero(mainHawk,C.hawk.diveRange)
    if h then Winged.forceHawkDive(mainHawk,h) end
   end
  end
  return 0.05
 end,function() destroyFlock(mainHawk) end,SESSION)
end

function Winged.clearAll()
 local tOwners={}
 for o in pairs(Winged.runtime.tornadoes) do tOwners[#tOwners+1]=o end
 for i=1,#tOwners do destroyTornado(Winged.runtime.tornadoes[tOwners[i]],"clear_all") end
 local hMains={}
 for m in pairs(Winged.runtime.flocks) do hMains[#hMains+1]=m end
 for i=1,#hMains do destroyFlock(hMains[i]) end
 E.cancelBucket(Winged.runtime.timers)
 E.clearSession(SESSION,true)
 Winged.runtime.ripperNext={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Winged.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Winged.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Winged.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",useActDensity=true,
  duration=C.encounter.duration,pool=C.encounter.pool,captain="hawk_main",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={hawk_main=2,wildwing_ripper=5}},
  onStart=function(manager,state)
   Winged.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    local u=d.unit
    if u then
     Winged.runtime.ripperNext[u]=nil
     if manager and manager.hordeAI and manager.hordeAI.releaseAttackToken then
      manager.hordeAI:releaseAttackToken(u,"dangerous_ability")
     end
     if Winged.runtime.tornadoes[u] then destroyTornado(Winged.runtime.tornadoes[u],"ripper_dead") end
     if Winged.runtime.flocks[u] then destroyFlock(u) end
    end
   end)
   Winged.runtime.eventTokens[#Winged.runtime.eventTokens+1]={kind="unit_died",token=tok}
   manager:queueGroup({groupId="winged_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("hawk_main",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,useActDensity=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=state.liveCap or C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   local deadRippers={}
   for u in pairs(Winged.runtime.ripperNext) do
    if not E.isAlive(u) then deadRippers[#deadRippers+1]=u end
   end
   for i=1,#deadRippers do Winged.runtime.ripperNext[deadRippers[i]]=nil end
   local deadFlocks={}
   for m in pairs(Winged.runtime.flocks) do
    if not E.isAlive(m) then deadFlocks[#deadFlocks+1]=m end
   end
   for i=1,#deadFlocks do destroyFlock(deadFlocks[i]) end
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) then
     if u.wc=="hawk_main" then
      u.wcBusy=true -- Managed by flock wander AI; never basic-attacks (§2.3.5)
      Winged.setupHawkFlock(u)
     elseif u.wc=="wildwing_ripper" and not E.isAiPaused(u) and not u.wcBusy and t>=(Winged.runtime.ripperNext[u] or 0) then
      local h,d=E.findNearestHero(u,950)
      if h and d<=950 then
       local allowed=true
       if manager and manager.hordeAI and manager.hordeAI.requestAttackToken then
        allowed=manager.hordeAI:requestAttackToken(u,"dangerous_ability",t)
       end
       if allowed then
        Winged.runtime.ripperNext[u]=t+C.tornado.cooldown
        Winged.castTornado(u)
       end
      end
     end
    end
   end
  end,
  onCleanup=function() Winged.clearAll() end,
 }
end

function Winged.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="wildwing_small",unitName="npc_winter_wildwing_small",title="Малый крылан (Wildwing)",encounterId="winged",category="ordinary"})
 TT:registerUnit({
  kind="wildwing_ripper",unitName="npc_winter_wildwing_ripper",title="Большой крылан (Торнадо)",encounterId="winged",category="medium",
  abilities={{id="tornado",label="Создать преследующее торнадо",run=function(u) return Winged.castTornado(u) end}},
 })
 TT:registerUnit({
  kind="hawk_main",unitName="npc_winter_hawk_main",title="Стая ястребов (Основной)",encounterId="winged",category="captain",
  onSpawn=function(u) u.wcBusy=true Winged.setupHawkFlock(u) end,
  abilities={{id="dive",label="Пикирование ястреба (50% slow)",run=function(u,ctx) return Winged.forceHawkDive(u,ctx.hero) end}},
 })
 TT:registerProvider({
  id="winged",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="winged.start",label="Запустить Крылатую стаю",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="winged"}) end},
   {id="winged.stop",label="Остановить Крылатых",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="winged.restart",label="Перезапустить Крылатых",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="winged" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="winged.spawn_small",label="Создать малого крылана",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="wildwing_small",side="enemy",count=p.count or 1}) end},
   {id="winged.spawn_ripper",label="Создать большого крылана",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="wildwing_ripper",side="enemy",count=p.count or 1}) end},
   {id="winged.spawn_hawk",label="Создать стаю ястребов",params={{name="count",type="number",default=1,min=1,max=2}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="hawk_main",side="enemy",count=p.count or 1}) end},
   {id="winged.cast_tornado",label="Крылан: запустить торнадо",isAvailable=function(ctx) return E.findUnitByKind(ctx,"wildwing_ripper")~=nil end,run=function(ctx) return Winged.castTornado(E.findUnitByKind(ctx,"wildwing_ripper")) end},
   {id="winged.force_dive",label="Стая: пикирование ястреба",isAvailable=function(ctx) return E.findUnitByKind(ctx,"hawk_main")~=nil end,run=function(ctx) return Winged.forceHawkDive(E.findUnitByKind(ctx,"hawk_main"),ctx.hero) end},
   {id="winged.clear_all",label="Очистить Крылатую стаю",run=function(ctx) Winged.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Winged.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 PrecacheUnitByNameSync("npc_dota_enraged_wildkin_tornado",ctx)
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Winged.init(TT)
 Registry.register(Winged.buildDefinition())
 Winged.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Winged
