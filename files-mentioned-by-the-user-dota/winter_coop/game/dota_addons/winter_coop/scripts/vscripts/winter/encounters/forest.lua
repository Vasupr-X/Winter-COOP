-- Normal Encounter #9: Forest Encounter (Лесное столкновение — latest approved composition in task §8).
-- NO spruces and NO ents (reserved for Boss Treant!).
-- Composition:
--   1. Pinecones (Шишки, Warpine Raider): normal melee attacks + ONCE per lifetime launches a bouncing pinecone
--      projectile that performs 3 bounces between heroes.
--   2. Mushrooms (Грибы, fungal_lord_shroomthing): larger & stronger than pinecones; on death leaves a 2.0s
--      gas cloud dealing damage and slow like Pudge Rot with exact visual radius match.
--   3. Hoodwink (Captain): launches a bouncing HEALING acorn between allied enemies (NOT damaging Acorn Shot).
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Forest={
 cfg={
  encounter={
   id="forest",title="Лесная чаща",duration=180,maxTotalEnemies=52,
   initialWaveCount=8,captainAt=15,reinforceBase=4,reinforceInterval=13,reinforceMinInterval=9,
   pool={"pinecone","pinecone","mushroom"},
  },
  pinecone={
   castRange=680,         -- П/В
   bounces=3,             -- Утверждено заданием §8: 3 отскока между героями (1 раз за жизнь)
   bounceRadius=620,      -- П/В
   projSpeed=760,         -- П/В
   damage=95,             -- П/В
   slowDuration=1.5,      -- П/В
  },
  mushroom={
   cloudDuration=2.0,     -- Утверждено заданием §8: газовое облако ровно 2 секунды после смерти
   cloudRadius=235,       -- П/В: небольшое газовое облако, визуал == фактический радиус
   cloudDps=65,           -- П/В: урон и замедление по принципу Pudge Rot
   tickInterval=0.25,
  },
  hoodwink={
   acornCooldown=8.5,     -- П/В
   acornCastRange=850,    -- П/В
   acornBounces=4,        -- П/В: отскакивающий между союзными врагами лечащий жёлудь
   acornBounceRadius=600, -- П/В
   acornSpeed=840,        -- П/В
   acornHeal=185,         -- П/В: лечение союзного врага (не атакующий Acorn Shot!)
  },
  assets={
   units={"npc_winter_pinecone","npc_winter_mushroom","npc_winter_hoodwink"},
   particles={
    -- Patch-7052 VPK paths verified by Coordinator; exact CP/visual layout remains L3-unverified.
    pineconeProj="particles/neutral_fx/pine_cone_seed_shot_tracking.vpcf",
    pineconeImpact="particles/neutral_fx/pine_cone_seed_shot.vpcf",
    rotCloud="particles/units/heroes/hero_pudge/pudge_rot.vpcf",
    acornProj="particles/units/heroes/hero_hoodwink/hoodwink_acorn_shot_tracking.vpcf",
    healBurst="particles/generic_gameplay/generic_lifesteal.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_hoodwink.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_pudge.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    pineconeCast="n_creep_warpine.SeedShot.Cast",
    rotLoop="Hero_Pudge.Rot",
    acornCast="Hero_Hoodwink.AcornShot.Cast",
    acornBounce="Hero_Hoodwink.AcornShot.Bounce",
   },
  },
 },
 runtime={timers={},activeClouds={},activeProjectiles={},hoodNext={},eventTokens={}},
}

local C=Forest.cfg
local SESSION="forest"

local function cleanupCloud(rec,reason)
 if not rec or rec.cleaned then return false end
 rec.cleaned=true
 rec.cleanReason=reason or "cleanup"
 Forest.runtime.activeClouds[rec]=nil
 if rec.cancel then pcall(rec.cancel) rec.cancel=nil end
 -- Stop looping rot sound BEFORE removing soundHost so StopSoundOn receives a live entity handle.
 if rec.soundRec then
  E.stopTrackedSound(rec.soundRec)
  rec.soundRec=nil
 elseif rec.soundHost then
  E.stopSound(C.assets.sounds.rotLoop,rec.soundHost)
 end
 if rec.fx then E.cutParticle(rec.fx,true) rec.fx=nil end
 local EM=rec.manager or E.getEM()
 if rec.hzId and EM and EM.objects then
  EM:removeHazard(rec.hzId,reason or "cloud_expired")
  rec.hzId=nil
 end
 if rec.ownsHost and E.isValid(rec.soundHost) and UTIL_Remove then
  pcall(UTIL_Remove,rec.soundHost)
 end
 rec.soundHost=nil
 return true
end

local function cleanupProjectile(projRec)
 if not projRec or projRec.cleaned then return false end
 projRec.cleaned=true
 Forest.runtime.activeProjectiles[projRec]=nil
 if projRec.cancel then pcall(projRec.cancel) projRec.cancel=nil end
 if projRec.fx then E.cutParticle(projRec.fx,true) projRec.fx=nil end
 return true
end

local function spawnCloudSoundHost(gp,teamNum,owner)
 local host=nil
 local owns=false
 if CreateUnitByName then
  local ok,ent=pcall(CreateUnitByName,"npc_dota_thinker",gp,false,nil,nil,teamNum)
  if ok and E.isValid(ent) then host=ent owns=true end
 end
 if not host and SpawnEntityFromTableSynchronous then
  local ok,ent=pcall(SpawnEntityFromTableSynchronous,"info_target",{origin=gp})
  if ok and E.isValid(ent) then host=ent owns=true end
 end
 if not host and E.isValid(owner) then
  host=owner
  owns=false
 end
 return host,owns
end

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

-- Compute bouncing targets sequence (up to maxBounces hops after initial target, avoiding immediate self-rebounce).
function Forest.pickNextBounceTarget(currentTarget,candidates,bounceRadius)
 local origin=E.getPos(currentTarget)
 local best,bestD=nil,bounceRadius or 600
 for _,u in ipairs(candidates or {}) do
  if u~=currentTarget and E.isAlive(u) then
   local d=E.dist2D(origin,E.getPos(u))
   if d<=bestD then bestD=d best=u end
  end
 end
 return best
end

-- =========================================================================
-- Runtime Abilities: Pinecone 3-Bounce Shot, Mushroom 2s Rot Cloud, Hoodwink Healing Acorn
-- =========================================================================

local function launchBouncingVisual(fromPos,targetUnit,speed,particlePath,onArrive)
 local startPos=E.toVector({x=fromPos.x or 0,y=fromPos.y or 0,z=(fromPos.z or 0)+65})
 local tpInit=E.getPos(targetUnit)
 local initDst=E.toVector({x=tpInit.x or 0,y=tpInit.y or 0,z=(tpInit.z or 0)+65})
 local fx=E.createParticle(particlePath,startPos,nil,nil,SESSION)
 -- vpcf_raw_meta_s2v.json confirms CP1 uses C_OP_AttractToControlPoint on both pinecone & acorn tracking VPCFs.
 -- Exact CP2/CP3/CP7 semantics remain L3-unverified.
 if fx and ParticleManager then
  ParticleManager:SetParticleControl(fx,1,initDst)
  ParticleManager:SetParticleControl(fx,2,E.toVector({x=speed,y=0,z=0}))
 end
 local projRec={fx=fx,cleaned=false,cancel=nil}
 Forest.runtime.activeProjectiles[projRec]=true
 local t0=E.now()
 local cur=startPos
 projRec.cancel=E.scheduleTimer(Forest.runtime.timers,0.03,function()
  if projRec.cleaned then return nil end
  if not E.isAlive(targetUnit) then cleanupProjectile(projRec) return nil end
  local tp=E.getPos(targetUnit)
  local dst=E.toVector({x=tp.x or 0,y=tp.y or 0,z=(tp.z or 0)+65})
  local d=E.dist2D(cur,dst)
  local step=speed*0.03
  if d<=step+24 or (E.now()-t0)>2.5 then
   cleanupProjectile(projRec)
   if onArrive then pcall(onArrive,targetUnit,dst) end
   return nil
  end
  local dir=E.flatDir(cur,dst)
  cur=E.toVector({x=cur.x+dir.x*step,y=cur.y+dir.y*step,z=cur.z+(dst.z-cur.z)*0.2})
  if projRec.fx and ParticleManager then
   ParticleManager:SetParticleControl(projRec.fx,0,cur)
   ParticleManager:SetParticleControl(projRec.fx,1,dst)
  end
  return 0.03
 end,function()
  cleanupProjectile(projRec)
 end,SESSION)
end

-- Pinecone: ONCE per lifetime launches bouncing pinecone that does 3 bounces between heroes (task §8).
function Forest.castPineconeBounce(caster,initialHero,ignoreOnceFlag)
 if not E.isAlive(caster) then return false,"Шишка мертва" end
 if caster.wcPineconeShotUsed and not ignoreOnceFlag then
  return false,"Шишка уже использовала свой одноразовый бросок"
 end
 local teamNum=caster.GetTeamNumber and caster:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local target=E.isAlive(initialHero) and initialHero or E.findNearestHero(caster,C.pinecone.castRange)
 if not target then return false,"Нет героя в радиусе броска шишки" end

 caster.wcPineconeShotUsed=true
 if caster.FaceTowards then caster:FaceTowards(E.toVector(E.getPos(target))) end
 if caster.StartGesture then pcall(function() caster:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 E.playSound(C.assets.sounds.pineconeCast,caster,E.getPos(caster))

 local function hop(fromPos,curTarget,bouncesLeft)
  launchBouncingVisual(fromPos,curTarget,C.pinecone.projSpeed,C.assets.particles.pineconeProj,function(hitHero,hitPos)
   if not E.isAlive(hitHero) then return end
   E.popParticle(C.assets.particles.pineconeImpact,hitPos,hitHero,90)
   E.playSound(C.assets.sounds.acornBounce,hitHero,hitPos)
   if ApplyDamage then
    ApplyDamage({victim=hitHero,attacker=(E.isValid(caster) and caster) or hitHero,damage=C.pinecone.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if E.isAlive(hitHero) and hitHero.AddNewModifier then
    hitHero:AddNewModifier((E.isValid(caster) and caster) or nil,nil,"modifier_wc_mushroom_rot_slow",{duration=C.pinecone.slowDuration})
   end
   if bouncesLeft>0 then
    local heroes=E.findOpposingHeroes(teamNum,hitPos,C.pinecone.bounceRadius)
    local nextTarget=Forest.pickNextBounceTarget(hitHero,heroes,C.pinecone.bounceRadius)
    if nextTarget then
     hop(hitPos,nextTarget,bouncesLeft-1)
    end
   end
  end)
 end
 hop(E.getPos(caster),target,C.pinecone.bounces)
 return true,"Шишка выпустила отскакивающий снаряд (3 отскока)"
end

-- Mushroom: 2.0-second Pudge-Rot-like gas cloud on death (task §8).
-- Looping Hero_Pudge.Rot sound is ALWAYS bound to a thinker/unit host (NEVER unstopped world audio!)
-- and explicitly stopped via StopSoundOn on expiry, caster death (if spawned from living caster), and cleanup.
function Forest.spawnMushroomCloud(pos,owner)
 local gp=E.groundPos(pos,nil)
 local r=C.mushroom.cloudRadius
 local dur=C.mushroom.cloudDuration
 local endsAt=E.now()+dur
 local teamNum=(E.isValid(owner) and owner.GetTeamNumber and owner:GetTeamNumber()) or DOTA_TEAM_BADGUYS
 local ownerWasAlive=E.isAlive(owner)
 local soundHost,ownsHost=spawnCloudSoundHost(gp,teamNum,owner)
 local fx=E.createParticle(C.assets.particles.rotCloud,gp,ownsHost and soundHost or nil,r,SESSION)
 if fx and ParticleManager then ParticleManager:SetParticleControl(fx,1,Vector(r,1,r)) end
 local soundRec=nil
 if soundHost then
  soundRec=E.playSound(C.assets.sounds.rotLoop,soundHost,nil,SESSION,true)
 end

 local EM=E.getEM()
 local hzId=nil
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="mushroom_rot_cloud",shape="circle",pos=gp,radius=r,owner=owner,
   expiresAt=endsAt,dps=C.mushroom.cloudDps,severity=2,telegraph=false,tags={"forest","mushroom_rot"},
  })
  if hz then hzId=hz.id end
 end
 local tickDmg=C.mushroom.cloudDps*C.mushroom.tickInterval
 local cloudRec={
  owner=owner,
  ownerWasAlive=ownerWasAlive,
  soundHost=soundHost,
  ownsHost=ownsHost,
  soundRec=soundRec,
  fx=fx,
  hzId=hzId,
  manager=EM,
  endsAt=endsAt,
  cleaned=false,
  cancel=nil,
 }
 Forest.runtime.activeClouds[cloudRec]=true

 cloudRec.cancel=E.scheduleTimer(Forest.runtime.timers,C.mushroom.tickInterval,function()
  if cloudRec.cleaned then return nil end
  if (cloudRec.soundHost and not E.isValid(cloudRec.soundHost))
   or (cloudRec.ownerWasAlive and not E.isAlive(cloudRec.owner))
   or E.now()>=endsAt then
   cleanupCloud(cloudRec,cloudRec.ownerWasAlive and not E.isAlive(cloudRec.owner) and "caster_dead" or "cloud_expired")
   return nil
  end
  for _,h in ipairs(E.findOpposingHeroes(teamNum,gp,r)) do
   if ApplyDamage then ApplyDamage({victim=h,attacker=(E.isValid(owner) and owner) or h,damage=tickDmg,damage_type=DAMAGE_TYPE_MAGICAL}) end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier((E.isValid(owner) and owner) or nil,nil,"modifier_wc_mushroom_rot_slow",{duration=C.mushroom.tickInterval+0.25})
   end
  end
  return C.mushroom.tickInterval
 end,function(wasCancelled)
  if wasCancelled and not cloudRec.cleaned then
   cleanupCloud(cloudRec,"cloud_cancelled")
  end
 end,SESSION)
 return true,"Создано газовое облако гриба (2.0 с, R="..r..")",cloudRec
end

-- Captain Hoodwink: bouncing HEALING acorn between allied enemies (NOT damaging Acorn Shot, task §8).
function Forest.castHealingAcorn(hoodwink)
 if not E.isAlive(hoodwink) then return false,"Hoodwink мертва" end
 local teamNum=hoodwink.GetTeamNumber and hoodwink:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local origin=E.getPos(hoodwink)

 local function findAllies(center,radius)
  local out={}
  if FindUnitsInRadius then
   local list=FindUnitsInRadius(teamNum,E.toVector(center),nil,radius,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_NONE,FIND_CLOSEST,false)
   for _,u in ipairs(list or {}) do if E.isAlive(u) then out[#out+1]=u end end
  end
  return out
 end

 local allies=findAllies(origin,C.hoodwink.acornCastRange)
 local firstTarget=nil
 local lowestPct=101
 for _,a in ipairs(allies) do
  local pct=a.GetHealthPercent and a:GetHealthPercent() or 100
  if pct<lowestPct then lowestPct=pct firstTarget=a end
 end
 firstTarget=firstTarget or hoodwink

 if hoodwink.FaceTowards then hoodwink:FaceTowards(E.toVector(E.getPos(firstTarget))) end
 if hoodwink.StartGesture then pcall(function() hoodwink:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 E.playSound(C.assets.sounds.acornCast,hoodwink,origin)

 local function hopHeal(fromPos,curTarget,bouncesLeft)
  launchBouncingVisual(fromPos,curTarget,C.hoodwink.acornSpeed,C.assets.particles.acornProj,function(ally,hitPos)
   if not E.isAlive(ally) then return end
   if ally.Heal then ally:Heal(C.hoodwink.acornHeal,hoodwink)
   elseif ally.SetHealth and ally.GetMaxHealth then ally:SetHealth(math.min(ally:GetMaxHealth(),ally:GetHealth()+C.hoodwink.acornHeal)) end
   E.popParticle(C.assets.particles.healBurst,hitPos,ally,110)
   E.playSound(C.assets.sounds.acornBounce,ally,hitPos)
   if bouncesLeft>0 then
    local nextAlly=Forest.pickNextBounceTarget(ally,findAllies(hitPos,C.hoodwink.acornBounceRadius),C.hoodwink.acornBounceRadius)
    if nextAlly then hopHeal(hitPos,nextAlly,bouncesLeft-1) end
   end
  end)
 end
 hopHeal(origin,firstTarget,C.hoodwink.acornBounces)
 return true,"Hoodwink запустила лечащий жёлудь (до "..C.hoodwink.acornBounces.." отскоков)"
end

function Forest.clearAll()
 local clouds={}
 for rec in pairs(Forest.runtime.activeClouds) do clouds[#clouds+1]=rec end
 for i=1,#clouds do cleanupCloud(clouds[i],"clear_all") end
 Forest.runtime.activeClouds={}
 local projs={}
 for rec in pairs(Forest.runtime.activeProjectiles) do projs[#projs+1]=rec end
 for i=1,#projs do cleanupProjectile(projs[i]) end
 Forest.runtime.activeProjectiles={}
 E.cancelBucket(Forest.runtime.timers)
 E.clearSession(SESSION,true)
 Forest.runtime.hoodNext={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Forest.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Forest.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Forest.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="hoodwink",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={hoodwink=2}},
  onStart=function(manager,state)
   Forest.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit then
     Forest.runtime.hoodNext[d.unit]=nil
     local clouds={}
     for rec in pairs(Forest.runtime.activeClouds) do
      if rec.ownerWasAlive and rec.owner==d.unit then clouds[#clouds+1]=rec end
     end
     for i=1,#clouds do cleanupCloud(clouds[i],"caster_dead") end
    end
    if d.kind=="mushroom" and d.unit then
     Forest.spawnMushroomCloud(E.getPos(d.unit),d.unit)
    end
   end)
   Forest.runtime.eventTokens[#Forest.runtime.eventTokens+1]={kind="unit_died",token=tok}

   manager:queueGroup({groupId="forest_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("hoodwink",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   local clouds={}
   for rec in pairs(Forest.runtime.activeClouds) do clouds[#clouds+1]=rec end
   for i=1,#clouds do
    local rec=clouds[i]
    if (rec.ownerWasAlive and not E.isAlive(rec.owner)) or t>=rec.endsAt then
     cleanupCloud(rec,rec.ownerWasAlive and not E.isAlive(rec.owner) and "caster_dead_tick" or "cloud_expired_tick")
    end
   end
   local deadHoods={}
   for hu in pairs(Forest.runtime.hoodNext) do
    if not E.isAlive(hu) then deadHoods[#deadHoods+1]=hu end
   end
   for i=1,#deadHoods do Forest.runtime.hoodNext[deadHoods[i]]=nil end
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) and not E.isAiPaused(u) then
     if u.wc=="pinecone" and not u.wcPineconeShotUsed then
      local h,d=E.findNearestHero(u,C.pinecone.castRange)
      if h and d<=C.pinecone.castRange then Forest.castPineconeBounce(u,h,false) end
     elseif u.wc=="hoodwink" and t>=(Forest.runtime.hoodNext[u] or 0) then
      Forest.runtime.hoodNext[u]=t+C.hoodwink.acornCooldown
      Forest.castHealingAcorn(u)
     end
    end
   end
  end,
  onCleanup=function() Forest.clearAll() end,
 }
end

function Forest.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({
  kind="pinecone",unitName="npc_winter_pinecone",title="Шишка (Warpine)",encounterId="forest",category="ordinary",
  abilities={{id="seed_bounce",label="Отскакивающая шишка (3 отскока)",run=function(u,ctx) return Forest.castPineconeBounce(u,ctx.hero,true) end}},
 })
 TT:registerUnit({
  kind="mushroom",unitName="npc_winter_mushroom",title="Гриб (облако после смерти)",encounterId="forest",category="medium",
  abilities={{id="rot_cloud",label="Вызвать газовое облако (2 с)",run=function(u) return Forest.spawnMushroomCloud(E.getPos(u),u) end}},
 })
 TT:registerUnit({
  kind="hoodwink",unitName="npc_winter_hoodwink",title="Капитан Hoodwink (Лечащий жёлудь)",encounterId="forest",category="captain",
  abilities={{id="heal_acorn",label="Лечащий жёлудь (отскоки по союзникам)",run=function(u) return Forest.castHealingAcorn(u) end}},
 })
 TT:registerProvider({
  id="forest",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="forest.start",label="Запустить Лесное столкновение",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="forest"}) end},
   {id="forest.stop",label="Остановить Лес",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="forest.restart",label="Перезапустить Лес",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="forest" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="forest.spawn_pinecone",label="Создать шишку",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="pinecone",side="enemy",count=p.count or 1}) end},
   {id="forest.spawn_mushroom",label="Создать гриб",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="mushroom",side="enemy",count=p.count or 1}) end},
   {id="forest.spawn_hoodwink",label="Создать капитана Hoodwink",params={{name="count",type="number",default=1,min=1,max=2}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="hoodwink",side="enemy",count=p.count or 1}) end},
   {id="forest.cast_pinecone_shot",label="Шишка: бросок с 3 отскоками",isAvailable=function(ctx) return E.findUnitByKind(ctx,"pinecone")~=nil end,run=function(ctx) return Forest.castPineconeBounce(E.findUnitByKind(ctx,"pinecone"),ctx.hero,true) end},
   {id="forest.trigger_mushroom_cloud",label="Гриб: газовое облако (2 с)",isAvailable=function(ctx) return E.findUnitByKind(ctx,"mushroom")~=nil end,run=function(ctx) local m=E.findUnitByKind(ctx,"mushroom") return Forest.spawnMushroomCloud(E.getPos(m),m) end},
   {id="forest.cast_healing_acorn",label="Hoodwink: лечащий жёлудь",isAvailable=function(ctx) return E.findUnitByKind(ctx,"hoodwink")~=nil end,run=function(ctx) return Forest.castHealingAcorn(E.findUnitByKind(ctx,"hoodwink")) end},
   {id="forest.clear_all",label="Очистить Лесное столкновение",run=function(ctx) Forest.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Forest.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Forest.init(TT)
 Registry.register(Forest.buildDefinition())
 Forest.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Forest
