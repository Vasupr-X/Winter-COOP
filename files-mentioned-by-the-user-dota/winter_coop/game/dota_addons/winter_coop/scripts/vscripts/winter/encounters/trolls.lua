-- Normal Encounter #3: Trolls (Тролли — §2.3.3).
-- Ordinary Troll (MELEE, not ranged), Troll Healer (Voodoo Restoration at 50% radius + scaled VFX),
-- Troll Caster (Dark Troll Summoner model, NO skeletons; slow ground-targeted linear net -> AoE root),
-- Troll Thief (Shifty/Contrabandit model; Jinada hit-and-run gold steal, always rewards gold on kill).
local ArenaCfg=require("winter.arena_cfg")
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Trolls={
 cfg={
  encounter={
   id="trolls",title="Лагерь троллей",duration=180,maxTotalEnemies=52,
   initialWaveCount=8,captainAt=15,reinforceBase=4,reinforceInterval=13,reinforceMinInterval=9,
   pool={"troll_melee","troll_melee","troll_healer","troll_net"},
  },
  -- Все числовые значения ниже (кроме 50% радиуса Voodoo) — предварительные (П/В)
  healer={
   originalRadius=500,
   radiusScale=0.50,      -- Утверждено §2.3.3: радиус 50% оригинала + уменьшенный визуал
   healPerSec=38,         -- П/В
   manaPerSec=18,         -- П/В
   tickInterval=0.5,
  },
  net={
   cooldown=10.0,         -- П/В
   windup=0.55,           -- П/В: видимая подготовка броска
   speed=620,             -- П/В: медленно летящая сетка в фиксированную область
   aoeRadius=210,         -- П/В
   rootDuration=2.4,      -- П/В
   missGroundDuration=0.6,-- П/В: если сетка никого не поймала, убирается быстро
   damage=60,             -- П/В
   maxRange=900,          -- П/В
  },
  thief={
   jinadaCooldown=9.0,    -- П/В: убегает до восстановления способности, затем повторяет
   stealGold=65,          -- П/В: золото, украденное при атаке
   killGoldReward=120,    -- П/В: гарантированная награда золотом при убийстве (§2.3.3)
   fleeDistance=650,      -- П/В
   hitRange=175,
  },
  assets={
   units={"npc_winter_troll_melee","npc_winter_troll_healer","npc_winter_troll_net","npc_winter_troll_thief"},
   particles={
    voodoo="particles/units/heroes/hero_witchdoctor/witchdoctor_voodoo_restoration.vpcf",
    -- Patch-7052 VPK path verified by Coordinator; exact CP/visual layout remains unverified at L3.
    heal="particles/neutral_fx/troll_heal.vpcf",
    netProj="particles/units/heroes/hero_troll_warlord/troll_warlord_net_projectile.vpcf",
    netRoot="particles/units/heroes/hero_meepo/meepo_earthbind.vpcf",
    jinada="particles/units/heroes/hero_bounty_hunter/bounty_hunter_jinada.vpcf",
    goldDrop="particles/generic_gameplay/lasthit_coins.vpcf",
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_witchdoctor.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_bounty_hunter.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_meepo.vsndevts",
    "soundevents/game_sounds_ui_imported.vsndevts",
   },
   sounds={
    voodoo="Hero_WitchDoctor.Voodoo_Restoration.Loop",
    netCast="Hero_Meepo.Earthbind.Cast",
    netLand="Hero_Meepo.Earthbind.Target",
    jinada="Hero_BountyHunter.Jinada",
    gold="General.Coins",
   },
  },
 },
 runtime={timers={},healerFx={},activeNets={},netSeq=0,thiefState={},netNext={},eventTokens={}},
}

local C=Trolls.cfg

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

function Trolls.getVoodooRadius()
 return math.floor((C.healer.originalRadius or 500)*(C.healer.radiusScale or 0.5))
end

-- Pure thief Jinada state step: ready -> steals gold & enters fleeing until cooldown expires -> returns to hunt.
function Trolls.stepThiefState(state,nowTime,inMeleeRange)
 if nowTime<(state.jinadaReadyAt or 0) then
  state.mode="flee"
  return "flee"
 end
 if inMeleeRange then
  state.jinadaReadyAt=nowTime+(C.thief.jinadaCooldown or 9)
  state.stolenTotal=(state.stolenTotal or 0)+(C.thief.stealGold or 65)
  state.mode="flee"
  return "steal"
 end
 state.mode="hunt"
 return "hunt"
end

-- =========================================================================
-- Runtime Abilities: Voodoo Restoration (50% R), Ground Net, Thief Jinada
-- =========================================================================

local SESSION="trolls"

local function isCasterIncapacitated(u)
 if not E.isAlive(u) then return true end
 if u.IsStunned and u:IsStunned() then return true end
 if u.IsHexed and u:IsHexed() then return true end
 if u.IsSilenced and u:IsSilenced() then return true end
 return false
end

local function cleanupHealerFx(healer,immediate)
 local rec=Trolls.runtime.healerFx[healer]
 Trolls.runtime.healerFx[healer]=nil
 if rec then
  if rec.watchCancel then pcall(rec.watchCancel) rec.watchCancel=nil end
  if rec.voodoo then E.cutParticle(rec.voodoo,immediate~=false) rec.voodoo=nil end
  if rec.heal then E.cutParticle(rec.heal,immediate~=false) rec.heal=nil end
  if rec.soundRec then
   E.stopTrackedSound(rec.soundRec)
   rec.soundRec=nil
  else
   E.stopSound(C.assets.sounds.voodoo,healer)
  end
 else
  E.stopSound(C.assets.sounds.voodoo,healer)
 end
 if E.isValid(healer) then healer.wcVoodooOn=false end
end

local function removeRootFromVictim(rec)
 if not rec then return end
 local h=rec.hero
 local mod=rec.mod
 if E.isValid(mod) and mod.Destroy then
  pcall(function() mod:Destroy() end)
 elseif E.isValid(h) and h.RemoveModifierByName then
  pcall(function() h:RemoveModifierByName("modifier_wc_troll_net_root") end)
 end
end

local function cleanupNet(netRec,reason,immediate)
 if not netRec or netRec.cleaned then return false end
 netRec.cleaned=true
 netRec.state="cleaned"
 netRec.cleanReason=reason or "cleanup"
 Trolls.runtime.activeNets[netRec]=nil
 E.cancelBucket(netRec.timers)
 if netRec.busyToken then
  E.releaseBusy(netRec.caster,netRec.busyToken)
  netRec.busyToken=nil
 end
 local imm=(immediate~=false)
 if netRec.teleFx then E.cutParticle(netRec.teleFx,imm) netRec.teleFx=nil end
 if netRec.projFx then E.cutParticle(netRec.projFx,imm) netRec.projFx=nil end
 if netRec.groundFx then E.cutParticle(netRec.groundFx,imm) netRec.groundFx=nil end
 local EM=netRec.manager or E.getEM()
 if netRec.hzId and EM and EM.objects then
  EM:removeHazard(netRec.hzId,reason or "net_cleaned")
  netRec.hzId=nil
 end
 for i=1,#(netRec.rootedVictims or {}) do
  removeRootFromVictim(netRec.rootedVictims[i])
 end
 netRec.rootedVictims={}
 return true
end

function Trolls.onUnitDied(unit)
 if not unit then return end
 if Trolls.runtime.healerFx[unit] then
  cleanupHealerFx(unit,true)
 end
 local nets={}
 for rec in pairs(Trolls.runtime.activeNets) do nets[#nets+1]=rec end
 for i=1,#nets do
  local rec=nets[i]
  if not rec.cleaned then
   if rec.caster==unit then
    cleanupNet(rec,"caster_dead",true)
   elseif rec.state=="rooted" and #(rec.rootedVictims or {})>0 then
    local kept={}
    local removedAny=false
    for j=1,#rec.rootedVictims do
     local vr=rec.rootedVictims[j]
     if vr.hero==unit then
      removedAny=true
      removeRootFromVictim(vr)
     elseif E.isAlive(vr.hero) then
      kept[#kept+1]=vr
     else
      removedAny=true
      removeRootFromVictim(vr)
     end
    end
    rec.rootedVictims=kept
    if removedAny and rec.hadVictims and #kept==0 then
     cleanupNet(rec,"victims_cleared",true)
    end
   end
  end
 end
 Trolls.runtime.thiefState[unit]=nil
 Trolls.runtime.netNext[unit]=nil
 if E.isValid(unit) then E.releaseBusy(unit,unit.wcBusyToken) end
end

function Trolls.setVoodooActive(healer,active)
 if not E.isValid(healer) then return false,"Лекарь не найден" end
 if not active then
  cleanupHealerFx(healer,true)
  return true,"Voodoo Restoration выключено"
 end
 if isCasterIncapacitated(healer) then
  cleanupHealerFx(healer,true)
  return false,"Лекарь мёртв или в контроле"
 end
 local cur=Trolls.runtime.healerFx[healer]
 if not cur then
  local r=Trolls.getVoodooRadius()
  local pos=E.getPos(healer)
  local voodooFx=E.createParticle(C.assets.particles.voodoo,pos,healer,r,SESSION)
  if voodooFx and ParticleManager then ParticleManager:SetParticleControl(voodooFx,1,Vector(r,r,r)) end
  local healFx=E.createParticle(C.assets.particles.heal,pos,healer,r,SESSION)
  local soundRec=E.playSound(C.assets.sounds.voodoo,healer,pos,SESSION,true)
  local rec={voodoo=voodooFx,heal=healFx,soundRec=soundRec,watchCancel=nil}
  Trolls.runtime.healerFx[healer]=rec
  -- Guard standalone TestTools spawns: cancel FX/sound immediately on death or control without waiting for onTick.
  rec.watchCancel=E.scheduleTimer(Trolls.runtime.timers,0.1,function()
   if Trolls.runtime.healerFx[healer]~=rec then return nil end
   if isCasterIncapacitated(healer) then
    cleanupHealerFx(healer,true)
    return nil
   end
   return 0.1
  end,function(wasCancelled)
   if wasCancelled and Trolls.runtime.healerFx[healer]==rec then
    cleanupHealerFx(healer,true)
   end
  end,SESSION)
 end
 healer.wcVoodooOn=true
 return true,"Voodoo Restoration включено (R="..Trolls.getVoodooRadius()..")"
end

-- Slow linear ground-targeted net to fixed AoE (NOT unit-targeted, §2.3.3).
-- Tracks telegraph, projectile, persistent ground net FX, and applied root modifiers so zero nets linger.
function Trolls.castGroundNet(caster,targetPosOrHero)
 if not E.isAlive(caster) then return false,"Тролль-заклинатель мёртв" end
 local busyToken=E.acquireBusy(caster,"troll_net")
 local origin=E.getPos(caster)
 local dst=nil
 if targetPosOrHero and targetPosOrHero.GetAbsOrigin then dst=E.getPos(targetPosOrHero)
 elseif targetPosOrHero and targetPosOrHero.x then dst=targetPosOrHero
 else
  local h=E.findNearestHero(caster,C.net.maxRange)
  dst=h and E.getPos(h) or {x=origin.x+450,y=origin.y,z=origin.z}
 end
 local d=E.dist2D(origin,dst)
 if d>C.net.maxRange then
  local dir=E.flatDir(origin,dst)
  dst={x=origin.x+dir.x*C.net.maxRange,y=origin.y+dir.y*C.net.maxRange,z=origin.z}
 end
 local EM=E.getEM()
 local arenaCenter=(EM and EM.arena and EM.arena.center) or nil
 local clampedDst=ArenaCfg.clampPointToCourt(arenaCenter,dst)
 local fixedDest=E.groundPos(clampedDst,nil)
 if caster.Stop then caster:Stop() end
 if caster.FaceTowards then caster:FaceTowards(fixedDest) end
 if caster.StartGesture then pcall(function() caster:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end

 local travelTime=math.max(0.35,E.dist2D(origin,fixedDest)/C.net.speed)
 Trolls.runtime.netSeq=(Trolls.runtime.netSeq or 0)+1
 local netRec={
  id="troll_net_"..Trolls.runtime.netSeq,
  caster=caster,
  manager=EM,
  teleFx=E.createParticle(C.assets.particles.telegraph,fixedDest,nil,C.net.aoeRadius,SESSION),
  projFx=nil,
  groundFx=nil,
  hzId=nil,
  rootedVictims={},
  hadVictims=false,
  state="windup",
  cleaned=false,
  busyToken=busyToken,
  endsAt=nil,
  timers={},
 }
 Trolls.runtime.activeNets[netRec]=true
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="troll_ground_net",shape="circle",pos=fixedDest,radius=C.net.aoeRadius,
   owner=caster,expiresAt=E.now()+C.net.windup+travelTime+0.2,severity=3,telegraph=true,tags={"trolls","net"},
  })
  if hz then netRec.hzId=hz.id end
 end

 local windupEndsAt=E.now()+C.net.windup
 E.scheduleTimer(netRec.timers,0.05,function()
  if netRec.cleaned then return nil end
  if isCasterIncapacitated(caster) then
   cleanupNet(netRec,"caster_interrupted_windup",true)
   return nil
  end
  if E.now()<windupEndsAt then return 0.05 end

  -- Launch projectile; caster finishes cast lock now.
  if netRec.busyToken then
   E.releaseBusy(caster,netRec.busyToken)
   netRec.busyToken=nil
  end
  netRec.state="flight"
  E.playSound(C.assets.sounds.netCast,caster,origin)
  -- CP0/CP1/CP2 follow projectile layout; vpcf_raw_meta_s2v.json confirms CP4 uses C_OP_AttractToControlPoint.
  -- Exact CP4/CP5..9 mapping for troll_warlord_net_projectile.vpcf remains L3-unverified.
  local projFx=E.createParticle(C.assets.particles.netProj,origin,nil,nil,SESSION)
  netRec.projFx=projFx
  if projFx and ParticleManager then
   ParticleManager:SetParticleControl(projFx,0,E.toVector({x=origin.x or 0,y=origin.y or 0,z=(origin.z or 0)+70}))
   ParticleManager:SetParticleControl(projFx,1,fixedDest)
   ParticleManager:SetParticleControl(projFx,2,E.toVector({x=C.net.speed,y=0,z=0}))
   ParticleManager:SetParticleControl(projFx,4,fixedDest)
  end

  local landAt=E.now()+travelTime
  E.scheduleTimer(netRec.timers,0.05,function()
   if netRec.cleaned then return nil end
   if not E.isAlive(caster) then
    cleanupNet(netRec,"caster_dead_flight",true)
    return nil
   end
   if E.now()<landAt then return 0.05 end

   -- Net landed: cut telegraph & projectile FX, create TRACKED ground net FX (never popParticle!).
   if netRec.projFx then E.cutParticle(netRec.projFx,true) netRec.projFx=nil end
   if netRec.teleFx then E.cutParticle(netRec.teleFx,true) netRec.teleFx=nil end
   if netRec.hzId and EM and EM.objects then
    EM:removeHazard(netRec.hzId,"net_landed")
    netRec.hzId=nil
   end
   E.playSound(C.assets.sounds.netLand,nil,fixedDest)
   netRec.groundFx=E.createParticle(C.assets.particles.netRoot,fixedDest,nil,C.net.aoeRadius,SESSION)
   netRec.state="rooted"

   local teamNum=caster.GetTeamNumber and caster:GetTeamNumber() or DOTA_TEAM_BADGUYS
   local victims={}
   for _,h in ipairs(E.findOpposingHeroes(teamNum,fixedDest,C.net.aoeRadius)) do
    if ApplyDamage then ApplyDamage({victim=h,attacker=caster,damage=C.net.damage,damage_type=DAMAGE_TYPE_MAGICAL}) end
    if E.isAlive(h) and h.AddNewModifier then
     local mod=h:AddNewModifier(caster,nil,"modifier_wc_troll_net_root",{duration=C.net.rootDuration})
     victims[#victims+1]={hero=h,mod=mod}
    end
   end
   netRec.rootedVictims=victims
   netRec.hadVictims=(#victims>0)
   local rootDur=netRec.hadVictims and C.net.rootDuration or (C.net.missGroundDuration or 0.6)
   netRec.endsAt=E.now()+rootDur

   E.scheduleTimer(netRec.timers,0.1,function()
    if netRec.cleaned then return nil end
    if not E.isAlive(caster) then
     cleanupNet(netRec,"caster_dead_root",true)
     return nil
    end
    if netRec.hadVictims then
     local kept={}
     for i=1,#netRec.rootedVictims do
      local vr=netRec.rootedVictims[i]
      local h=vr.hero
      local stillRooted=E.isAlive(h)
      if stillRooted and h.HasModifier then
       stillRooted=h:HasModifier("modifier_wc_troll_net_root")
      end
      if stillRooted then
       kept[#kept+1]=vr
      else
       removeRootFromVictim(vr)
      end
     end
     netRec.rootedVictims=kept
     if #kept==0 then
      cleanupNet(netRec,"victims_cleared",true)
      return nil
     end
    end
    if E.now()>=netRec.endsAt then
     cleanupNet(netRec,"natural_end",true)
     return nil
    end
    return 0.1
   end,function(wasCancelled)
    if wasCancelled and not netRec.cleaned then
     cleanupNet(netRec,"root_cancelled",true)
    end
   end,SESSION)
   return nil
  end,function(wasCancelled)
   if wasCancelled and not netRec.cleaned then
    cleanupNet(netRec,"flight_cancelled",true)
   end
  end,SESSION)
  return nil
 end,function(wasCancelled)
  if wasCancelled and not netRec.cleaned then
   cleanupNet(netRec,"windup_cancelled",true)
  end
 end,SESSION)
 return true,"Тролль бросил медленную сетку в область",netRec
end

function Trolls.triggerThiefSteal(thief,hero)
 if not E.isAlive(thief) or not E.isAlive(hero) then return false,"Нет цели для кражи" end
 local st=Trolls.runtime.thiefState[thief] or {jinadaReadyAt=0,stolenTotal=0}
 Trolls.runtime.thiefState[thief]=st
 local steal=C.thief.stealGold
 if hero.GetGold and hero.ModifyGold then
  local actual=math.min(steal,hero:GetGold())
  if actual>0 then hero:ModifyGold(-actual,false,DOTA_ModifyGold_Unspecified) end
  st.stolenTotal=(st.stolenTotal or 0)+actual
 end
 st.jinadaReadyAt=E.now()+C.thief.jinadaCooldown
 E.popParticle(C.assets.particles.jinada,E.getPos(hero),hero,120)
 E.playSound(C.assets.sounds.jinada,thief,E.getPos(hero))
 if thief.AddNewModifier then
  thief:AddNewModifier(thief,nil,"modifier_wc_troll_thief_flee",{duration=C.thief.jinadaCooldown})
 end
 local EM=E.getEM()
 if EM and EM.events then EM.events:emit("troll_thief_stole_gold",{thief=thief,hero=hero,gold=steal}) end
 return true,"Тролль-вор украл золото и отступает"
end

function Trolls.clearAll()
 local nets={}
 for rec in pairs(Trolls.runtime.activeNets) do nets[#nets+1]=rec end
 for i=1,#nets do cleanupNet(nets[i],"clear_all",true) end
 Trolls.runtime.activeNets={}
 local healers={}
 for h in pairs(Trolls.runtime.healerFx) do healers[#healers+1]=h end
 for i=1,#healers do cleanupHealerFx(healers[i],true) end
 Trolls.runtime.healerFx={}
 E.cancelBucket(Trolls.runtime.timers)
 E.clearSession(SESSION,true)
 Trolls.runtime.thiefState={}
 Trolls.runtime.netNext={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Trolls.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Trolls.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

local function indexFoesForHeal(foes,cellSize)
 local size=math.max(64,tonumber(cellSize) or 250)
 local aliveList={}
 local injuredCount=0
 local lowestInjured=nil
 local cells={}
 for i=1,#(foes or {}) do
  local ally=foes[i]
  if E.isAlive(ally) then
   local pos=E.getPos(ally)
   local px=pos and pos.x or 0
   local py=pos and pos.y or 0
   local hp=ally.GetHealth and ally:GetHealth() or nil
   local maxHp=ally.GetMaxHealth and ally:GetMaxHealth() or nil
   local injured=(hp~=nil and maxHp~=nil and maxHp>0 and hp<maxHp)
   local ratio=injured and (hp/maxHp) or 1.0
   local rec={ent=ally,x=px,y=py,injured=injured,ratio=ratio}
   aliveList[#aliveList+1]=rec
   if injured then
    injuredCount=injuredCount+1
    if not lowestInjured or ratio<lowestInjured.ratio then
     lowestInjured=rec
    end
   end
   local cx=math.floor(px/size)
   local cy=math.floor(py/size)
   local col=cells[cx]
   if not col then col={} cells[cx]=col end
   local cell=col[cy]
   if not cell then cell={} col[cy]=cell end
   cell[#cell+1]=rec
  end
 end
 return {
  alive=aliveList,
  injuredCount=injuredCount,
  lowestInjured=lowestInjured,
  cells=cells,
  cellSize=size,
 }
end
Trolls.indexFoesForHeal=indexFoesForHeal

function Trolls.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="troll_thief",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={troll_thief=2,troll_healer=6}},
  onStart=function(manager,state)
   Trolls.clearAll()
   -- Always reward gold when Troll Thief is killed (§2.3.3) & immediately clean nets/healer channels on death.
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit then
     Trolls.onUnitDied(d.unit)
     if manager and manager.hordeAI and manager.hordeAI.releaseAttackToken then
      manager.hordeAI:releaseAttackToken(d.unit,"dangerous_ability")
     end
    end
    if d.kind=="troll_thief" then
     local pos=E.getPos(d.unit)
     -- vpcf_raw_meta_s2v.json confirms lasthit_coins.vpcf binds CP1 via CreateWithinSphere/AttractToControlPoint (position, not radius).
     -- Exact CP1 coin-target behavior remains L3-unverified.
     if ParticleManager then
      local coinFx=ParticleManager:CreateParticle(C.assets.particles.goldDrop,PATTACH_WORLDORIGIN,nil)
      if coinFx~=nil and coinFx~=false then
       local pVec=E.toVector(pos)
       ParticleManager:SetParticleControl(coinFx,0,pVec)
       ParticleManager:SetParticleControl(coinFx,1,pVec)
       ParticleManager:ReleaseParticleIndex(coinFx)
      end
     end
     E.playSound(C.assets.sounds.gold,nil,pos)
     for _,hero in pairs(manager.team or {}) do
      if E.isValid(hero) and hero.ModifyGold then
       hero:ModifyGold(C.thief.killGoldReward,true,DOTA_ModifyGold_CreepKill)
      end
     end
    end
   end)
   Trolls.runtime.eventTokens[#Trolls.runtime.eventTokens+1]={kind="unit_died",token=tok}

   manager:queueGroup({groupId="trolls_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("troll_thief",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   local foes=(manager.arena and manager.arena.foes) or {}
   local voodooR=Trolls.getVoodooRadius()

   -- Clean up dead or stunned/silenced/hexed healer VFX and sounds immediately
   local healers={}
   for h in pairs(Trolls.runtime.healerFx) do healers[#healers+1]=h end
   for i=1,#healers do
    local h=healers[i]
    if isCasterIncapacitated(h) then cleanupHealerFx(h,true) end
   end
   -- Prune nets whose casters died without emitting unit_died
   local nets={}
   for rec in pairs(Trolls.runtime.activeNets) do nets[#nets+1]=rec end
   for i=1,#nets do
    if not E.isAlive(nets[i].caster) then cleanupNet(nets[i],"caster_dead_tick",true) end
   end
   -- Prune dead thiefState / netNext entries in case unit_died was skipped
   for u in pairs(Trolls.runtime.thiefState) do
    if not E.isAlive(u) then Trolls.runtime.thiefState[u]=nil end
   end
   for u in pairs(Trolls.runtime.netNext) do
    if not E.isAlive(u) then Trolls.runtime.netNext[u]=nil end
   end

   local healIndex=indexFoesForHeal(foes,voodooR)
   local voodooR2=voodooR*voodooR
   for _,u in ipairs(foes) do
    if E.isAlive(u) and not E.isAiPaused(u) then
     if u.wc=="troll_healer" then
      local mana=u.GetMana and u:GetMana() or 100
      if healIndex.injuredCount>0 and not isCasterIncapacitated(u) and mana>=C.healer.manaPerSec*dt then
       local uPos=E.getPos(u)
       local ux,uy=uPos and uPos.x or 0,uPos and uPos.y or 0
       local cx=math.floor(ux/healIndex.cellSize)
       local cy=math.floor(uy/healIndex.cellSize)
       local hasInjured=false
       local nearby={}
       for dx=-1,1 do
        local col=healIndex.cells[cx+dx]
        if col then
         for dy=-1,1 do
          local cell=col[cy+dy]
          if cell then
           for j=1,#cell do
            local rec=cell[j]
            local rx,ry=rec.x-ux,rec.y-uy
            if rx*rx+ry*ry<=voodooR2 then
             nearby[#nearby+1]=rec
             if rec.injured then hasInjured=true end
            end
           end
          end
         end
        end
       end
       if hasInjured then
        Trolls.setVoodooActive(u,true)
        if u.ReduceMana then pcall(function() u:ReduceMana(C.healer.manaPerSec*dt,nil) end) end
        for j=1,#nearby do
         local ally=nearby[j].ent
         if ally.Heal then ally:Heal(C.healer.healPerSec*dt,u) end
        end
       elseif u.wcVoodooOn then
        Trolls.setVoodooActive(u,false)
       end
      elseif u.wcVoodooOn then
       Trolls.setVoodooActive(u,false)
      end
     elseif u.wc=="troll_net" and not u.wcBusy and t>=(Trolls.runtime.netNext[u] or 0) then
      local h,d=E.findNearestHero(u,C.net.maxRange)
      if h and d<=C.net.maxRange then
       local allowed=true
       if manager and manager.hordeAI and manager.hordeAI.requestAttackToken then
        allowed=manager.hordeAI:requestAttackToken(u,"dangerous_ability",t)
       end
       if allowed then
        Trolls.runtime.netNext[u]=t+C.net.cooldown
        Trolls.castGroundNet(u,h)
       end
      end
     elseif u.wc=="troll_thief" then
      local st=Trolls.runtime.thiefState[u] or {jinadaReadyAt=0,stolenTotal=0}
      Trolls.runtime.thiefState[u]=st
      local h,d=E.findNearestHero(u,2000)
      if h then
       local action=Trolls.stepThiefState(st,t,d<=C.thief.hitRange)
       if action=="steal" then
        Trolls.triggerThiefSteal(u,h)
       elseif action=="flee" then
        u.wcBusy=true
        local away=E.flatDir(E.getPos(h),E.getPos(u))
        local uPos=E.getPos(u)
        local rawFlee={x=uPos.x+away.x*C.thief.fleeDistance,y=uPos.y+away.y*C.thief.fleeDistance,z=uPos.z}
        local fleePos=E.groundPos(ArenaCfg.clampPointToCourt(manager.arena and manager.arena.center,rawFlee),u)
        if u.MoveToPosition then u:MoveToPosition(fleePos) end
       else
        u.wcBusy=false
       end
      elseif t>=(st.jinadaReadyAt or 0) then
       u.wcBusy=false
      end
     end
    end
   end
  end,
  onCleanup=function() Trolls.clearAll() end,
 }
end

function Trolls.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="troll_melee",unitName="npc_winter_troll_melee",title="Обычный тролль (ближний бой)",encounterId="trolls",category="ordinary"})
 TT:registerUnit({
  kind="troll_healer",unitName="npc_winter_troll_healer",title="Тролль-лекарь (Voodoo 50% R)",encounterId="trolls",category="medium",
  abilities={
   {id="voodoo_on",label="Включить Voodoo Restoration",run=function(u) return Trolls.setVoodooActive(u,true) end},
   {id="voodoo_off",label="Выключить Voodoo Restoration",run=function(u) return Trolls.setVoodooActive(u,false) end},
  },
 })
 TT:registerUnit({
  kind="troll_net",unitName="npc_winter_troll_net",title="Тролль-заклинатель (Сетка)",encounterId="trolls",category="medium",
  abilities={{id="net",label="Бросить сетку в область",run=function(u,ctx) return Trolls.castGroundNet(u,ctx.hero) end}},
 })
 TT:registerUnit({
  kind="troll_thief",unitName="npc_winter_troll_thief",title="Тролль-вор (Jinada)",encounterId="trolls",category="captain",
  abilities={{id="jinada",label="Украсть золото и убежать",run=function(u,ctx) return Trolls.triggerThiefSteal(u,ctx.hero) end}},
 })
 TT:registerProvider({
  id="trolls",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="trolls.start",label="Запустить Троллей",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="trolls"}) end},
   {id="trolls.stop",label="Остановить Троллей",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="trolls.restart",label="Перезапустить Троллей",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="trolls" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="trolls.spawn_melee",label="Создать обычного тролля",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_melee",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_healer",label="Создать тролля-лекаря",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_healer",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_net",label="Создать тролля-заклинателя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_net",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_thief",label="Создать тролля-вора",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_thief",side="enemy",count=p.count or 1}) end},
   {id="trolls.cast_net",label="Заклинатель: бросить сетку",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_net")~=nil end,run=function(ctx) return Trolls.castGroundNet(E.findUnitByKind(ctx,"troll_net"),ctx.hero) end},
   {id="trolls.toggle_voodoo",label="Лекарь: вкл/выкл Voodoo",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_healer")~=nil end,run=function(ctx) local u=E.findUnitByKind(ctx,"troll_healer") return Trolls.setVoodooActive(u,not u.wcVoodooOn) end},
   {id="trolls.trigger_steal",label="Вор: Jinada кража золота",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_thief")~=nil end,run=function(ctx) return Trolls.triggerThiefSteal(E.findUnitByKind(ctx,"troll_thief"),ctx.hero) end},
   {id="trolls.clear_all",label="Очистить Троллей",run=function(ctx) Trolls.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Trolls.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Trolls.init(TT)
 Registry.register(Trolls.buildDefinition())
 Trolls.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Trolls
