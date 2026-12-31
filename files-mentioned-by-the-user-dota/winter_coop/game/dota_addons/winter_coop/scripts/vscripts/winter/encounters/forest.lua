-- Normal Encounter #9: Forest Encounter (Лесная чаща — Dec 28 Design Delta §2.9).
-- NO spruces and NO ents (reserved for Boss Treant!).
-- Composition:
--   1. Pinecones (Шишки, Warpine Raider): normal melee attacks + ONCE per lifetime launches a non-homing
--      fixed-direction linear bouncing pinecone that continues until the first miss (NO 3-bounce cap!).
--   2. Mushrooms (Грибы, fungal_lord_shroomthing): ordinary melee creeps with ZERO abilities, visually smaller
--      than Pinecones (ModelScale 0.78 vs 1.0). EXCLUDED [И]: NO death gas cloud, NO Bushwhack mushroom anchor!
--   3. Hoodwink (Captain): Acorn Shot bounces heal allied enemies (never heroes) and point-cast spawns a REAL
--      temporary tree (destroyable by heroes for counterplay). Bushwhack targets heroes near REAL trees only.
local ArenaCfg=require("winter.arena_cfg")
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
   castRange=680,          -- П/В
   windup=0.55,            -- [TRIAL_PARAM] видимая подготовка и телеграф направления перед броском шишки
   bounceRadius=650,       -- [TRIAL_PARAM] поиск следующего героя при отскоке
   maxLineDistance=1200,   -- [TRIAL_PARAM] предел прямой линии до промаха
   hitRadius=75,           -- [TRIAL_PARAM] радиус перехвата линейного снаряда героем
   maxSafetyBounces=32,    -- [TRIAL_PARAM] защита от бесконечного цикла при наложении героев (не лимит 3!)
   projSpeed=760,          -- П/В
   damage=95,              -- П/В
   slowDuration=1.5,       -- П/В
  },
  hoodwink={
   acornCooldown=8.5,      -- П/В
   acornCastRange=850,     -- П/В
   acornBounces=4,         -- П/В: отскакивающий между союзными врагами лечащий жёлудь
   acornBounceRadius=600,  -- П/В
   acornSpeed=840,         -- П/В
   acornHeal=185,          -- П/В: лечение союзного врага (не атакующий Acorn Shot!)
   treeDuration=20.0,      -- [TRIAL_PARAM] длительность временного настоящего дерева от point-cast Acorn Shot
   maxTempTrees=4,         -- [TRIAL_PARAM] ограничение временных деревьев от Hoodwink
   treeModel="models/props_tree/tree_pine_01_heavysnow.vmdl",
   bushwhackCooldown=11.0, -- [TRIAL_PARAM]
   bushwhackWindup=0.35,   -- [TRIAL_PARAM]
   bushwhackCastRange=850, -- [TRIAL_PARAM]
   bushwhackTreeSearchRadius=275, -- [TRIAL_PARAM]
   bushwhackRadius=265,    -- [TRIAL_PARAM]
   bushwhackDamage=110,    -- [TRIAL_PARAM]
   bushwhackStun=1.6,      -- [TRIAL_PARAM]
  },
  assets={
   units={"npc_winter_pinecone","npc_winter_mushroom","npc_winter_hoodwink"},
   models={
    "models/props_tree/tree_pine_01_heavysnow.vmdl",
   },
   particles={
    -- Patch-7052 VPK paths verified by Coordinator; exact CP/visual layout remains L3-unverified.
    pineconeProj="particles/neutral_fx/pine_cone_seed_shot.vpcf",
    pineconeImpact="particles/neutral_fx/pine_cone_seed_shot.vpcf",
    acornProj="particles/units/heroes/hero_hoodwink/hoodwink_acorn_shot_tracking.vpcf",
    healBurst="particles/generic_gameplay/generic_lifesteal.vpcf",
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    -- UNVERIFIED_L3: verify bushwhack VPCF path & CP bindings in local VPK.
    bushwhack="particles/units/heroes/hero_hoodwink/hoodwink_bushwhack.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_hoodwink.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    pineconeCast="n_creep_warpine.SeedShot.Cast",
    acornCast="Hero_Hoodwink.AcornShot.Cast",
    acornBounce="Hero_Hoodwink.AcornShot.Bounce",
    -- UNVERIFIED_L3: verify soundevents exist in game_sounds_hoodwink.vsndevts.
    bushwhackCast="Hero_Hoodwink.Bushwhack.Cast",
    bushwhackTarget="Hero_Hoodwink.Bushwhack.Target",
   },
  },
 },
 runtime={timers={},activeProjectiles={},activeWindups={},activeBushwhacks={},tempTrees={},hoodNext={},bushwhackNext={},eventTokens={}},
}

local C=Forest.cfg
local SESSION="forest"

local function cleanupWindup(wRec)
 if not wRec or wRec.cleaned then return false end
 wRec.cleaned=true
 Forest.runtime.activeWindups[wRec]=nil
 if wRec.cancel then pcall(wRec.cancel) wRec.cancel=nil end
 if wRec.teleFx then E.cutParticle(wRec.teleFx,true) wRec.teleFx=nil end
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

local function cleanupBushwhack(rec)
 if not rec or rec.cleaned then return false end
 rec.cleaned=true
 Forest.runtime.activeBushwhacks[rec]=nil
 if rec.cancel then pcall(rec.cancel) rec.cancel=nil end
 if rec.teleFx then E.cutParticle(rec.teleFx,true) rec.teleFx=nil end
end

local function isTreeAlive(tree)
 if not tree then return false end
 if tree.IsNull and tree:IsNull() then return false end
 if tree.IsStanding then
  local ok,st=pcall(tree.IsStanding,tree)
  if ok and st==false then return false end
 end
 if tree.alive==false or tree.cut==true then return false end
 return true
end

local function removeTreeRec(rec)
 if not rec or rec.removed then return end
 rec.removed=true
 if rec.entity and isTreeAlive(rec.entity) then
  if rec.entity.CutDown then pcall(rec.entity.CutDown,rec.entity,-1)
  elseif UTIL_Remove then pcall(UTIL_Remove,rec.entity) end
 end
 rec.entity=nil
end

local function pruneTempTrees(now)
 local list=Forest.runtime.tempTrees
 for i=#list,1,-1 do
  local rec=list[i]
  if not rec or rec.removed or not isTreeAlive(rec.entity) or (rec.expiresAt and now>=rec.expiresAt) then
   removeTreeRec(rec)
   table.remove(list,i)
  end
 end
end

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

-- Compute nearest next target (avoiding immediate self-rebounce).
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

-- §2.9: Lock a fixed non-homing linear direction toward another living hero at bounce time.
-- Returns { x = dx, y = dy, target = hero } or nil if no other hero is in bounceRadius.
function Forest.pickLinearBounceDirection(fromPos,currentHitHero,candidates,bounceRadius)
 local best,bestD=nil,bounceRadius or (C.pinecone.bounceRadius or 650)
 for _,u in ipairs(candidates or {}) do
  if u~=currentHitHero and E.isAlive(u) then
   local d=E.dist2D(fromPos,E.getPos(u))
   if d<=bestD and d>=1 then
    bestD=d
    best=u
   end
  end
 end
 if not best then return nil end
 local dir=E.flatDir(fromPos,E.getPos(best))
 return {x=dir.x,y=dir.y,target=best}
end

-- §2.9: Locate a REAL living tree near hero (NEVER uses mushrooms as anchors!).
function Forest.findRealTreeNearHero(hero,searchRadius,tempTreesOverride)
 if not E.isAlive(hero) then return nil,nil end
 local hPos=E.getPos(hero)
 local r=searchRadius or (C.hoodwink.bushwhackTreeSearchRadius or 275)
 local bestTree,bestPos,bestD=nil,nil,r
 local tempList=tempTreesOverride or Forest.runtime.tempTrees or {}
 for _,rec in ipairs(tempList) do
  local tEnt=rec and (rec.entity or rec)
  if isTreeAlive(tEnt) then
   local tp=rec.pos or E.getPos(tEnt)
   local d=E.dist2D(hPos,tp)
   if d<=bestD then
    bestD=d
    bestTree=tEnt
    bestPos=tp
   end
  end
 end
 if not bestTree and GridNav and GridNav.GetAllTreesAroundPoint then
  local ok,trees=pcall(GridNav.GetAllTreesAroundPoint,GridNav,E.toVector(hPos),r,false)
  if ok and type(trees)=="table" then
   for _,tEnt in ipairs(trees) do
    if isTreeAlive(tEnt) then
     local tp=E.getPos(tEnt)
     local d=E.dist2D(hPos,tp)
     if d<=bestD then
      bestD=d
      bestTree=tEnt
      bestPos=tp
     end
    end
   end
  end
 end
 return bestTree,bestPos
end

-- =========================================================================
-- Runtime Abilities: Pinecone Linear Non-Homing Bounce, Hoodwink Temp Tree + Healing Acorn + Bushwhack
-- =========================================================================

function Forest.spawnTempTree(pos,duration)
 local EM=E.getEM()
 local center=(EM and EM.arena and EM.arena.center) or nil
 local gp=E.groundPos(ArenaCfg.clampPointToCourt(center,pos),nil)
 local dur=duration or (C.hoodwink.treeDuration or 20.0)
 local now=E.now()
 pruneTempTrees(now)
 while #Forest.runtime.tempTrees>=(C.hoodwink.maxTempTrees or 4) do
  local oldest=table.remove(Forest.runtime.tempTrees,1)
  removeTreeRec(oldest)
 end
 local ent=nil
 if CreateTempTreeWithModel then
  local ok,t=pcall(CreateTempTreeWithModel,gp,dur,C.hoodwink.treeModel)
  if ok and t then ent=t end
 end
 if not ent and CreateTempTree then
  local ok,t=pcall(CreateTempTree,gp,dur)
  if ok and t then ent=t end
 end
 if not ent then return nil end
 local rec={entity=ent,pos={x=gp.x or 0,y=gp.y or 0,z=gp.z or 0},createdAt=now,expiresAt=now+dur,removed=false}
 Forest.runtime.tempTrees[#Forest.runtime.tempTrees+1]=rec
 return rec
end

-- Non-homing fixed-direction linear projectile for Pinecone (§2.9: continues straight until first miss).
local function launchLinearPinecone(fromPos,dirX,dirY,ignoreHero,caster,teamNum,bounceCount,onChainEnd)
 local startPos=E.toVector({x=fromPos.x or 0,y=fromPos.y or 0,z=(fromPos.z or 0)+65})
 local speed=C.pinecone.projSpeed or 760
 local maxDist=C.pinecone.maxLineDistance or 1200
 local hitR=C.pinecone.hitRadius or 75
 local EM=E.getEM()
 local center=(EM and EM.arena and EM.arena.center) or {x=0,y=0}
 local courtLim=ArenaCfg.courtLimit()
 local fx=E.createParticle(C.assets.particles.pineconeProj,startPos,nil,nil,SESSION)
 local projRec={
  fx=fx,
  dir={x=dirX,y=dirY},
  pos={x=startPos.x or 0,y=startPos.y or 0,z=startPos.z or 0},
  traveled=0,
  bounceCount=bounceCount or 0,
  cleaned=false,
  cancel=nil,
 }
 Forest.runtime.activeProjectiles[projRec]=true
 if fx and ParticleManager then
  ParticleManager:SetParticleControl(fx,0,startPos)
  ParticleManager:SetParticleControl(fx,1,E.toVector({x=startPos.x+dirX*maxDist,y=startPos.y+dirY*maxDist,z=startPos.z}))
 end

 projRec.cancel=E.scheduleTimer(Forest.runtime.timers,0.03,function()
  if projRec.cleaned then return nil end
  local step=speed*0.03
  local nx=projRec.pos.x+dirX*step
  local ny=projRec.pos.y+dirY*step
  projRec.pos={x=nx,y=ny,z=projRec.pos.z}
  projRec.traveled=projRec.traveled+step
  if projRec.fx and ParticleManager then
   ParticleManager:SetParticleControl(projRec.fx,0,E.toVector(projRec.pos))
  end
  -- Check linear interception against opposing heroes (direction NEVER changes mid-flight!).
  local heroes=E.findOpposingHeroes(teamNum,E.toVector(projRec.pos),hitR)
  local hitHero=nil
  local bestD=hitR
  for _,h in ipairs(heroes) do
   if h~=ignoreHero and E.isAlive(h) then
    local d=E.dist2D(projRec.pos,E.getPos(h))
    if d<=bestD then bestD=d hitHero=h end
   end
  end
  if hitHero then
   local hitPos=E.getPos(hitHero)
   cleanupProjectile(projRec)
   E.popParticle(C.assets.particles.pineconeImpact,hitPos,hitHero,90)
   E.playSound(C.assets.sounds.acornBounce,hitHero,hitPos)
   local attacker=(E.isValid(caster) and caster) or hitHero
   if ApplyDamage then
    ApplyDamage({victim=hitHero,attacker=attacker,damage=C.pinecone.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if E.isAlive(hitHero) and hitHero.AddNewModifier then
    -- Reuse existing linked slow modifier (modifier_wc_mushroom_rot_slow is linked in normal_modifiers.lua).
    hitHero:AddNewModifier((E.isValid(caster) and caster) or nil,nil,"modifier_wc_mushroom_rot_slow",{duration=C.pinecone.slowDuration})
   end
   -- Chain continues until first miss (no 3-bounce cap; safety limit guards stacked-hero infinite loops).
   if (bounceCount or 0)<(C.pinecone.maxSafetyBounces or 32) then
    local allHeroes=E.findOpposingHeroes(teamNum,E.toVector(hitPos),C.pinecone.bounceRadius)
    local nextDir=Forest.pickLinearBounceDirection(hitPos,hitHero,allHeroes,C.pinecone.bounceRadius)
    if nextDir then
     launchLinearPinecone(hitPos,nextDir.x,nextDir.y,hitHero,caster,teamNum,(bounceCount or 0)+1,onChainEnd)
     return nil
    end
   end
   if onChainEnd then pcall(onChainEnd,"no_next_target",bounceCount or 0) end
   return nil
  end
  -- Miss condition: exceeded max linear travel distance or left arena court bounds.
  local outOfCourt=math.abs(nx-(center.x or 0))>courtLim or math.abs(ny-(center.y or 0))>courtLim
  if projRec.traveled>=maxDist or outOfCourt then
   cleanupProjectile(projRec)
   if onChainEnd then pcall(onChainEnd,outOfCourt and "out_of_court" or "miss",bounceCount or 0) end
   return nil
  end
  return 0.03
 end,function()
  cleanupProjectile(projRec)
 end,SESSION)
 return projRec
end

-- Tracking visual helper solely for Hoodwink healing acorn bounces between allied enemies.
local function launchBouncingVisual(fromPos,targetUnit,speed,particlePath,onArrive)
 local startPos=E.toVector({x=fromPos.x or 0,y=fromPos.y or 0,z=(fromPos.z or 0)+65})
 local tpInit=E.getPos(targetUnit)
 local initDst=E.toVector({x=tpInit.x or 0,y=tpInit.y or 0,z=(tpInit.z or 0)+65})
 local fx=E.createParticle(particlePath,startPos,nil,nil,SESSION)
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

-- Pinecone (§2.9): ONCE per lifetime launches a non-homing fixed-direction linear pinecone bouncing until first miss.
function Forest.castPineconeBounce(caster,initialHero,ignoreOnceFlag)
 if not E.isAlive(caster) then return false,"Шишка мертва" end
 if (caster.IsStunned and caster:IsStunned()) or (caster.IsHexed and caster:IsHexed()) or (caster.IsSilenced and caster:IsSilenced()) then
  return false,"Шишка под контролем"
 end
 if caster.wcPineconeShotUsed and not ignoreOnceFlag then
  return false,"Шишка уже использовала свой одноразовый бросок"
 end
 local teamNum=caster.GetTeamNumber and caster:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local target=E.isAlive(initialHero) and initialHero or E.findNearestHero(caster,C.pinecone.castRange)
 if not target then return false,"Нет героя в радиусе броска шишки" end

 caster.wcPineconeShotUsed=true
 local origin=E.getPos(caster)
 local targetPos=E.getPos(target)
 local dir=E.flatDir(origin,targetPos)
 if caster.FaceTowards then caster:FaceTowards(E.toVector(targetPos)) end
 if caster.StartGesture then pcall(function() caster:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 E.playSound(C.assets.sounds.pineconeCast,caster,origin)

 local windup=C.pinecone.windup or 0.55
 local previewDist=math.min(C.pinecone.maxLineDistance or 1200,math.max(120,E.dist2D(origin,targetPos)))
 local teleEnd=E.toVector({x=origin.x+dir.x*previewDist,y=origin.y+dir.y*previewDist,z=origin.z})
 -- UNVERIFIED_L3: darkmoon_generic_aoe.vpcf CP0/CP1 semantics for directional windup telegraph require live check.
 local teleFx=E.createParticle(C.assets.particles.telegraph,origin,nil,C.pinecone.hitRadius or 75,SESSION)
 if teleFx and ParticleManager then
  ParticleManager:SetParticleControl(teleFx,0,E.toVector(origin))
  ParticleManager:SetParticleControl(teleFx,1,teleEnd)
 end
 local wRec={
  owner=caster,
  teleFx=teleFx,
  dir=dir,
  origin=origin,
  cleaned=false,
  cancel=nil,
  projRec=nil,
 }
 Forest.runtime.activeWindups[wRec]=true
 local launchAt=E.now()+windup
 wRec.cancel=E.scheduleTimer(Forest.runtime.timers,0.05,function()
  if wRec.cleaned then return nil end
  local stunned=(caster.IsStunned and caster:IsStunned()) or (caster.IsHexed and caster:IsHexed())
  if not E.isAlive(caster) or stunned then
   cleanupWindup(wRec)
   return nil
  end
  if E.now()<launchAt then return 0.05 end
  local launchOrigin=E.getPos(caster)
  cleanupWindup(wRec)
  wRec.projRec=launchLinearPinecone(launchOrigin,dir.x,dir.y,nil,caster,teamNum,0)
  return nil
 end,function()
  cleanupWindup(wRec)
 end,SESSION)
 return true,"Шишка готовит линейный отскакивающий снаряд (до первого промаха)",wRec
end

function Forest.onUnitDied(u)
 if not u then return end
 Forest.runtime.hoodNext[u]=nil
 Forest.runtime.bushwhackNext[u]=nil
 local ws={}
 for wRec in pairs(Forest.runtime.activeWindups) do
  if wRec.owner==u then ws[#ws+1]=wRec end
 end
 for i=1,#ws do cleanupWindup(ws[i]) end
end

-- Captain Hoodwink (§2.9): Acorn Shot bounces heal allied enemies (never heroes);
-- point-cast spawns a real temporary tree (destroyable by heroes).
function Forest.castHealingAcorn(hoodwink,pointPos)
 if not E.isAlive(hoodwink) then return false,"Hoodwink мертва" end
 local teamNum=hoodwink.GetTeamNumber and hoodwink:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local origin=E.getPos(hoodwink)
 local spawnedTree=nil
 if pointPos and pointPos.x then
  spawnedTree=Forest.spawnTempTree(pointPos,C.hoodwink.treeDuration)
 end

 local function findAllies(center,radius)
  local out={}
  if FindUnitsInRadius then
   local list=FindUnitsInRadius(teamNum,E.toVector(center),nil,radius,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_NONE,FIND_CLOSEST,false)
   for _,u in ipairs(list or {}) do if E.isAlive(u) then out[#out+1]=u end end
  end
  return out
 end

 local searchOrigin=(pointPos and pointPos.x) and pointPos or origin
 local allies=findAllies(searchOrigin,C.hoodwink.acornCastRange)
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
 return true,spawnedTree and "Hoodwink создала дерево и запустила лечащий жёлудь" or ("Hoodwink запустила лечащий жёлудь (до "..C.hoodwink.acornBounces.." отскоков)"),spawnedTree
end

-- Captain Hoodwink (§2.9): Bushwhack targets heroes near REAL trees only (never mushrooms).
function Forest.castBushwhack(hoodwink,targetHero)
 if not E.isAlive(hoodwink) then return false,"Hoodwink мертва" end
 pruneTempTrees(E.now())
 local hero=E.isAlive(targetHero) and targetHero or E.findNearestHero(hoodwink,C.hoodwink.bushwhackCastRange)
 if not hero then return false,"Нет цели для Bushwhack" end
 local tree,treePos=Forest.findRealTreeNearHero(hero,C.hoodwink.bushwhackTreeSearchRadius)
 if not tree then return false,"Рядом с героем нет настоящего дерева для Bushwhack" end

 if hoodwink.FaceTowards then hoodwink:FaceTowards(E.toVector(treePos)) end
 if hoodwink.StartGesture then pcall(function() hoodwink:StartGesture(ACT_DOTA_CAST_ABILITY_2) end) end
 E.playSound(C.assets.sounds.bushwhackCast,hoodwink,treePos)
 local rec={
  owner=hoodwink,
  tree=tree,
  pos=treePos,
  teleFx=E.createParticle(C.assets.particles.telegraph,treePos,nil,C.hoodwink.bushwhackRadius,SESSION),
  cleaned=false,
  cancel=nil,
 }
 Forest.runtime.activeBushwhacks[rec]=true
 local triggerAt=E.now()+(C.hoodwink.bushwhackWindup or 0.35)
 local teamNum=hoodwink.GetTeamNumber and hoodwink:GetTeamNumber() or DOTA_TEAM_BADGUYS
 rec.cancel=E.scheduleTimer(Forest.runtime.timers,0.05,function()
  if rec.cleaned then return nil end
  if not E.isAlive(hoodwink) or not isTreeAlive(tree) then
   cleanupBushwhack(rec)
   return nil
  end
  if E.now()<triggerAt then return 0.05 end
  cleanupBushwhack(rec)
  E.popParticle(C.assets.particles.bushwhack,treePos,nil,C.hoodwink.bushwhackRadius)
  E.playSound(C.assets.sounds.bushwhackTarget,nil,treePos)
  for _,h in ipairs(E.findOpposingHeroes(teamNum,E.toVector(treePos),C.hoodwink.bushwhackRadius)) do
   if ApplyDamage then ApplyDamage({victim=h,attacker=hoodwink,damage=C.hoodwink.bushwhackDamage,damage_type=DAMAGE_TYPE_MAGICAL}) end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier(hoodwink,nil,"modifier_stunned",{duration=C.hoodwink.bushwhackStun})
   end
  end
  return nil
 end,function()
  cleanupBushwhack(rec)
 end,SESSION)
 return true,"Hoodwink применила Bushwhack у настоящего дерева",rec
end

function Forest.clearAll()
 local ws={}
 for wRec in pairs(Forest.runtime.activeWindups) do ws[#ws+1]=wRec end
 for i=1,#ws do cleanupWindup(ws[i]) end
 Forest.runtime.activeWindups={}
 local projs={}
 for rec in pairs(Forest.runtime.activeProjectiles) do projs[#projs+1]=rec end
 for i=1,#projs do cleanupProjectile(projs[i]) end
 Forest.runtime.activeProjectiles={}
 local bws={}
 for rec in pairs(Forest.runtime.activeBushwhacks) do bws[#bws+1]=rec end
 for i=1,#bws do cleanupBushwhack(bws[i]) end
 Forest.runtime.activeBushwhacks={}
 for i=#Forest.runtime.tempTrees,1,-1 do
  removeTreeRec(Forest.runtime.tempTrees[i])
 end
 Forest.runtime.tempTrees={}
 E.cancelBucket(Forest.runtime.timers)
 E.clearSession(SESSION,true)
 Forest.runtime.hoodNext={}
 Forest.runtime.bushwhackNext={}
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
  id=C.encounter.id,title=C.encounter.title,kind="normal",useActDensity=true,
  duration=C.encounter.duration,pool=C.encounter.pool,captain="hoodwink",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={hoodwink=2}},
  onStart=function(manager,state)
   Forest.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit then
     Forest.onUnitDied(d.unit)
    end
    -- §2.9 [И]: Mushroom death cloud is EXCLUDED — mushrooms are plain melee creeps with zero abilities.
   end)
   Forest.runtime.eventTokens[#Forest.runtime.eventTokens+1]={kind="unit_died",token=tok}

   manager:queueGroup({groupId="forest_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("hoodwink",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,useActDensity=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=state.liveCap or C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   pruneTempTrees(t)
   local deadHoods={}
   for hu in pairs(Forest.runtime.hoodNext) do
    if not E.isAlive(hu) then deadHoods[#deadHoods+1]=hu end
   end
   for i=1,#deadHoods do
    Forest.runtime.hoodNext[deadHoods[i]]=nil
    Forest.runtime.bushwhackNext[deadHoods[i]]=nil
   end
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) and not E.isAiPaused(u) then
     if u.wc=="pinecone" and not u.wcPineconeShotUsed then
      local h,d=E.findNearestHero(u,C.pinecone.castRange)
      if h and d<=C.pinecone.castRange then Forest.castPineconeBounce(u,h,false) end
     elseif u.wc=="hoodwink" then
      if t>=(Forest.runtime.hoodNext[u] or 0) then
       Forest.runtime.hoodNext[u]=t+C.hoodwink.acornCooldown
       local targetHero=E.findNearestHero(u,C.hoodwink.acornCastRange)
       local pointPos=targetHero and (#Forest.runtime.tempTrees<(C.hoodwink.maxTempTrees or 4)) and E.getPos(targetHero) or nil
       Forest.castHealingAcorn(u,pointPos)
      elseif t>=(Forest.runtime.bushwhackNext[u] or 0) then
       local h=E.findNearestHero(u,C.hoodwink.bushwhackCastRange)
       if h and Forest.findRealTreeNearHero(h,C.hoodwink.bushwhackTreeSearchRadius) then
        Forest.runtime.bushwhackNext[u]=t+C.hoodwink.bushwhackCooldown
        Forest.castBushwhack(u,h)
       end
      end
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
  abilities={{id="seed_bounce",label="Линейная шишка (до промаха)",run=function(u,ctx) return Forest.castPineconeBounce(u,ctx.hero,true) end}},
 })
 TT:registerUnit({
  kind="mushroom",unitName="npc_winter_mushroom",title="Гриб (обычный крип без способностей)",encounterId="forest",category="ordinary",
 })
 TT:registerUnit({
  kind="hoodwink",unitName="npc_winter_hoodwink",title="Капитан Hoodwink (Жёлудь + дерево + Bushwhack)",encounterId="forest",category="captain",
  abilities={
   {id="heal_acorn",label="Лечащий жёлудь (с деревом)",run=function(u,ctx) return Forest.castHealingAcorn(u,ctx.hero and E.getPos(ctx.hero)) end},
   {id="bushwhack",label="Bushwhack (возле дерева)",run=function(u,ctx) return Forest.castBushwhack(u,ctx.hero) end},
  },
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
   {id="forest.cast_pinecone_shot",label="Шишка: линейный бросок до промаха",isAvailable=function(ctx) return E.findUnitByKind(ctx,"pinecone")~=nil end,run=function(ctx) return Forest.castPineconeBounce(E.findUnitByKind(ctx,"pinecone"),ctx.hero,true) end},
   {id="forest.cast_healing_acorn",label="Hoodwink: лечащий жёлудь + дерево",isAvailable=function(ctx) return E.findUnitByKind(ctx,"hoodwink")~=nil end,run=function(ctx) return Forest.castHealingAcorn(E.findUnitByKind(ctx,"hoodwink"),ctx.hero and E.getPos(ctx.hero)) end},
   {id="forest.cast_bushwhack",label="Hoodwink: Bushwhack у дерева",isAvailable=function(ctx) return E.findUnitByKind(ctx,"hoodwink")~=nil end,run=function(ctx) return Forest.castBushwhack(E.findUnitByKind(ctx,"hoodwink"),ctx.hero) end},
   {id="forest.clear_all",label="Очистить Лесное столкновение",run=function(ctx) Forest.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Forest.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,m in ipairs(C.assets.models) do PrecacheResource("model",m,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Forest.init(TT)
 Registry.register(Forest.buildDefinition())
 Forest.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Forest
